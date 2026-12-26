extends Node
class_name VeilPeril
## THE VEIL - whoever comes along on a supply trip is prey like the player (world.peril; supply trips only: a creature with a mind, hunt.gd).
##   choose(ai)     whom it goes for: whoever it sees, the nearer one first; whoever hides is not seen. (hound_ai.gd: `prey`, null = the player)
##   hiding         something is near (`_threat`), or the player hides: they get out of sight BY THEMSELVES, into any of the hiding places (hide_spots.gd) or behind something, and stay there till it is gone. Found like the player is: seen getting in, or by a nose at the door
##   held, dragged  it has them down, then it drags them off, and they bleed: the player pulls it off them (clicks), or a shot does it. They are hurt then and go on limping
##   too late       Ruth or Sarah: dead, and the other one goes out after her and does not come back (who.gd: from then on the story is the one without them).
##                  Eddie or Marcus: the story cannot be told without them: "EDDIE IS DEAD", back to the last save
##   others         a Grimtalon (bird_snatch.gd) and a tentacle out of the road (expedition.gd) take them too: `seize` with a VeilTaker (taker.gd), which moves the two. In the supermarket's nights: nights.gd
## Nothing of this while a scene holds the player, nor in the car.

const HOLD := [9.0, 6.5, 5.0]              ## seconds before it starts to drag (Settings > Scare intensity)
const BLEED := [85.0, 65.0, 50.0]          ## seconds they have in all
const REACH := 2.4
const PACE := 1.75                         ## metres a second it drags them
const FAR := 75.0                          ## it does not drag them further than this
const NEEDED := ["Eddie", "Marcus"]
const GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const HURT_LINE := {"Eddie": "I'm okay. I'm okay. Oh God, I'm not okay. ...Thank you.", "Marcus": "You came back for me. I won't forget that.",
	"Ruth": "Give me a second. It's not as deep as it looks. ...It's deep.", "Sarah": "I thought you'd run. I really thought you'd run."}

const WARN := {"Eddie": "Nope. Nope. Something's out there. Hide!", "Marcus": "Contact. Get out of sight.", "Ruth": "Something's coming. Hide, quickly.", "Sarah": "I hear it. Hide!"}

var world: Node
var ex: Node
var hunt: VeilHunt
var state := ""                            ## "", hiding, hidden, held, dragged
var by: Node = null                        ## the creature that has them
var clock := 0.0                           ## what is left of them
var report := {"seized": 0, "saved": 0, "lost": 0, "hid": 0, "found": 0, "shot": 0}
static var auto := ""                      ## (tests) "good" pulls it off, "bad" does not
var _full := 1.0
var _held_t := 0.0
var _grace := 0.0                          ## after a rescue nothing takes them for a moment
var _busy := false
var _place := {}                           ## {h: a wardrobe or null, at: where they stand or crouch}
var _in := false                           ## inside a wardrobe
var _stay := 0.0
var _t := 0.0
var _walk_t := 0.0
var _start := Vector3.ZERO
var _goal := Vector3.INF
var _ref := Vector3.ZERO
var _ref_t := 0.0
var _cry := 0.0
var _smelled: Array = []
var _sheet: Control
var _low := false
var _pace0 := -1.0


func setup(w: Node) -> void:
	world = w
	ex = w.expedition
	hunt = ex.hunt
	name = "Peril"
	_sheet = VeilMiniUI.sheet(self, _paint)
	remove_from_group("veil_minigame")
	_sheet.visible = false


static func _hard(a: Array) -> float:
	return a[clampi(int(Game.settings.get("scare", 1)), 0, 2)]


# ------------------------------------------------------------------ who it is
func who() -> String:
	return String(world.survivors.st()["companion"]) if world != null and world.survivors and ex != null and ex.active() else ""


func body() -> CharacterBody3D:
	var n := who()
	return world.animators[n].root as CharacterBody3D if n != "" and world.animators.has(n) else null


func _an() -> Node:
	return world.animators.get(who())


func _follow() -> VeilCompanionFollow:
	var f = world.survivors.follow
	return f if f != null and is_instance_valid(f) else null


## Something has them.
func active() -> bool:
	return state in ["held", "dragged"]


## They are busy with their own life: nobody makes them follow, shoot or search.
func busy() -> bool:
	return state != ""


func holds(ai: Node) -> bool:
	return active() and by == ai


# ------------------------------------------------------------------ whom it goes for
func _open_to(ai: Node) -> bool:
	var b := body()
	return b != null and _follow() != null and not active() and not _in and _grace <= 0.0 and not world.in_car and world.survivors.passenger == "" \
			and b.is_visible_in_tree() and not (ai.sound_kind == "crab" and hunt.nav_at(b.global_position) != null)


## Out in the open with the player: somebody the birds and the tentacles can have.
func exposed() -> bool:
	var f := _follow()
	return body() != null and f != null and state == "" and not _busy and not _low and _grace <= 0.0 and not world.in_car and world.survivors.passenger == "" and body().is_visible_in_tree() and ex._outdoors_at(body().global_position, body())


func choose(ai: Node) -> void:
	var was: Node3D = ai.prey
	if not _open_to(ai):
		ai.prey = null
		return
	var b := body()
	var at: Vector3 = ai.body.global_position
	var dp := _flat(at, world.player.global_position)
	var dm := _flat(at, b.global_position) * 1.2                    # (all else equal it is the player)
	ai.prey = null
	var sp: bool = ai.sees_player()
	var hp: bool = ai._can_hear(dp)
	ai.prey = b
	var sm: bool = ai._can_see(_flat(at, b.global_position))
	var hm: bool = ai._can_hear(_flat(at, b.global_position))
	var pick: bool = was == b
	if String(ai.state) == "CHASE":                                  # it stays with the one it is after, unless that one is lost or the other runs right into it
		if pick:
			pick = sm or not sp
			if sp and dp < dm * 0.5:
				pick = false
		else:
			pick = sm and (not sp and hunt.seen_by != ai or dm < dp * 0.5)
	elif sp or sm:
		pick = sm and (not sp or dm < dp)
	else:
		pick = hm and not hp
	ai.prey = b if pick else null


## Is the one who came along seen from there?
func seen_from(ai: Node, dist: float) -> bool:
	if _in:
		return false
	var rng: float = (ai.sight_range_crouch * (0.7 if state == "hidden" else 1.0) if _an().crouch > 0.5 else ai.sight_range) * hunt._hard(VeilHunt.HARD) * (0.65 if ai.sound_kind == "crab" else 1.0)
	if dist > rng or (ai.sound_kind == "crab" and dist > 2.6 and not _an().is_walking()):
		return false
	var b := body()
	var fwd: Vector3 = ai.body.global_transform.basis.z * Vector3(1, 0, 1)
	var to: Vector3 = (b.global_position - ai.body.global_position) * Vector3(1, 0, 1)
	if dist > 2.5 and rad_to_deg(fwd.normalized().angle_to(to.normalized())) > ai.sight_half_angle:
		return false
	return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ai.body.global_position + Vector3(0, 0.9, 0), b.global_position + Vector3(0, 0.6, 0), 1,
			[ai.body.get_rid(), b.get_rid(), world.player.get_rid()])).is_empty()


func heard_from(ai: Node, dist: float) -> bool:
	var an := _an()
	if _in or not an.is_walking():
		return false
	var r: float = 1.8 if an.crouch > 0.5 else (13.0 if float(an.walk_speed) > 3.4 else 4.0)
	return dist < r * hunt.hearing(ai)


# ------------------------------------------------------------------ what they do
func _physics_process(delta: float) -> void:
	if world == null or ex == null or world.survivors == null:
		return
	_grace -= delta
	var b := body()
	if b == null:
		if state != "":
			_reset()
		_sheet.visible = false
		return
	if active():
		_have(delta, b)
		return
	_sheet.visible = false
	if _busy:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.2
	if world.in_car or world.survivors.passenger != "":
		if state != "":
			_come_out()
		return
	if world.in_talk():
		return
	var near := _nearest(b.global_position)
	match state:
		"":
			_stoop()
			_brave -= 0.2
			if near == null and _brave <= 0.0:
				near = _threat(b.global_position)
			if near != null and not _low and not world.survivors._searching:
				var d: float = near.body.global_position.distance_to(b.global_position)
				if near.prey == b and String(near.state) == "CHASE" and d < 9.0 and not world.player.hiding:
					_follow().start()                                 # (it is right behind them: they run to the player)
				elif world.player.hiding or d < (12.0 if _brave > 0.0 else 26.0):
					_hide(near)
		"hiding":
			_walk_t += 0.2
			if _an().free_walk:
				_an()._open_door_ahead(_an().world_forward())
			if near != null and near.prey == b and String(near.state) == "CHASE" and _flat(near.body.global_position, b.global_position) < 6.0 and _place.get("h") != null:
				_place["seen"] = near                                 # (it sees where they go)
			if _flat(b.global_position, _place["at"]) < 0.55 or not _an().is_walking() and _walk_t > 0.6:
				_settle_in(b)
			elif _walk_t > 7.0:
				_settle_in(b)
		"hidden":
			_noses()
			if near == null:
				near = _threat(b.global_position, true)
			_stay = 0.0 if near != null else _stay + 0.2
			# the player has gone on: they come after, once it is not right there
			var left: bool = _flat(world.player.global_position, b.global_position) > 26.0 and (near == null or near.body.global_position.distance_to(b.global_position) > 13.0)
			if left:
				_brave = 10.0
			if not world.player.hiding and (_stay > 2.5 or left):
				_come_out()


## Bent low as long as the player is.
func _stoop() -> void:
	var f := _follow()
	var low: bool = f != null and (f.active and world.player.crouching or _low)
	_an().crouch = 1.0 if low else 0.0
	if f == null:
		return
	if low and _pace0 < 0.0:
		_pace0 = f.run_speed
		f.run_speed = 2.0
	elif not low and _pace0 > 0.0:
		f.run_speed = _pace0
		_pace0 = -1.0


## (the woods have gone quiet: forest_trail.gd) They stand still and bend down.
func freeze(on: bool) -> void:
	_low = on
	var f := _follow()
	if f == null or state != "":
		return
	if on:
		f.stop()
	elif not f.active:
		f.start()


## Nearest creature that is after somebody, within earshot of them.
func _nearest(at: Vector3) -> Node:
	var best: Node = null
	var d := 32.0
	for ai in hunt.hunters():
		if String(ai.state) in ["CHASE", "SEARCH", "SUSPICIOUS", "INVESTIGATE"] and not ai.flee and ai.body.global_position.distance_to(at) < d:
			d = ai.body.global_position.distance_to(at)
			best = ai
	return best


## Something that is not after anybody yet, but near enough to be seen or heard by them.
func _threat(at: Vector3, listening := false) -> Node:
	var best: Node = null
	var d := 28.0 if listening else 24.0
	for ai in hunt.hunters():
		var k: float = ai.body.global_position.distance_to(at)
		if ai.flee or ai.hold or k >= d:
			continue
		if k > 13.0 and not listening and not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), ai.body.global_position + Vector3(0, 0.7, 0), 1,
				[body().get_rid(), ai.body.get_rid(), world.player.get_rid()])).is_empty():
			continue
		d = k
		best = ai
	return best


var _brave := 0.0                          ## (just come out to catch up: nothing far off sends them back in)
var _said := -60000


func _flat(a: Vector3, c: Vector3) -> float:
	return Vector2(a.x - c.x, a.z - c.z).length()


# ------------------------------------------------------------------ hiding
func _hide(near: Node) -> void:
	var b := body()
	_place = _find_place(near, b)
	if _place.is_empty():
		_place = {"h": null, "at": b.global_position}
	state = "hiding"
	_walk_t = 0.0
	_stay = 0.0
	_smelled = []
	report["hid"] += 1
	var f := _follow()
	if f:
		f.stop()
	var an := _an()
	var close: bool = near.body.global_position.distance_to(b.global_position) < 14.0
	an.crouch = 1.0 if close else 0.0
	an.physical = false
	if not world.player.hiding and Time.get_ticks_msec() - _said > 60000 and not world.in_talk():
		_said = Time.get_ticks_msec()
		ex._hint("%s: \"%s\"" % [VeilNights.called(who()), WARN.get(who(), "Hide. Now.")])
	var par := b.get_parent_node_3d()
	var way: Array = world.npc_route(par, b.position, par.to_local(_place["at"]), b as VeilSurvivorBody, false, true)
	var n = hunt.nav_at(b.global_position, 0.6)
	if way.is_empty() and n != null:                                  # (through the rooms and their doors: it opens what is shut before it)
		way = hunt._route(n, n.local(b.global_position), n.local(_place["at"])).map(func(q): return par.to_local(n.out(q)))
		an.free_walk = true                                           # (the grid of the house has cleared this way)
	if way.is_empty():
		_place = {"h": null, "at": b.global_position}
		return
	an.walk_to(way, 2.6 if close else 3.3)


## A hiding place that is nearer to them than to it, else a corner that cannot be seen from where it is (or from the front door).
func _find_place(near: Node, b: Node3D) -> Dictionary:
	var n = hunt.nav_at(b.global_position, 0.6)
	var it_is: Vector3 = near.body.global_position
	var from: Vector3 = it_is + Vector3(0, 0.8, 0)
	var all: Array = []
	for h in get_tree().get_nodes_in_group("veil_hide"):
		if not VeilHideSpot.KINDS[h.kind]["npc"] or h.scav_house != (n.house if n != null else null) or h == hunt.spot.get("h"):
			continue
		var k: float = b.global_position.distance_to(h.piece.global_position)
		if k > (12.0 if n != null else 16.0) or absf(h.piece.global_position.y - b.global_position.y) > 1.2 or it_is.distance_to(h.piece.global_position) < k:
			continue
		if h.kind == "wardrobe" and h.scav_house == null:
			continue
		all.append([k + (3.0 if h.kind == "counter" else 0.0), h])
	all.sort_custom(func(x, y): return x[0] < y[0])
	for e in all.slice(0, 4):
		var at: Vector3 = e[1].front()
		if n != null or not world.npc_route(b.get_parent_node_3d(), b.position, b.get_parent_node_3d().to_local(at), b as VeilSurvivorBody, false, true).is_empty():
			return {"h": e[1], "at": at}
	if n != null:
		var door: Dictionary = hunt._outer_door(n)
		if hunt.nav_at(it_is) != n and not door.is_empty():
			from = n.out(door["at"]) + Vector3(0, 0.8, 0)
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var vb := b as VeilSurvivorBody
	var pick := Vector3.INF
	var score := INF
	for ring in [1.2, 2.4, 3.6, 5.0, 7.0]:
		for i in 10:
			var p := b.global_position + Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0)) * float(ring)
			var fl := VeilSurvivorBody.floor_at(space, p)
			if not fl.is_finite() or not vb.is_clear(fl) or (n != null) != (hunt.nav_at(fl) != null):
				continue
			var hidden: bool = not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, fl + Vector3(0, 0.5, 0), 1, [b.get_rid(), near.body.get_rid(), world.player.get_rid()])).is_empty()
			var s: float = float(ring) - 0.25 * from.distance_to(fl) + (0.0 if hidden else 20.0) + (3.0 if fl.distance_to(world.player.global_position) < 1.2 else 0.0)
			if s < score:
				score = s
				pick = fl
		if score < 0.0:
			break
	return {"h": null, "at": pick} if pick.is_finite() else {}


func _settle_in(b: Node3D) -> void:
	var h = _place.get("h")
	var an := _an()
	an.walk_to([])
	an.free_walk = false
	if h == null or not is_instance_valid(h) or _flat(b.global_position, _place["at"]) > 1.5:
		_place["h"] = null
		state = "hidden"
		an.crouch = 1.0
		return
	if not VeilHideSpot.KINDS[h.kind]["shut"]:                       # (behind a counter: low, and still there to be seen from the side)
		state = "hidden"
		an.crouch = 1.0
		return
	_busy = true
	h.open(1.0, 0.2)
	if h.kind in ["wardrobe", "dumpster"]:
		Sfx.play("door_open", h.front(), -12.0, 1.3)
	b.collision_layer = 0
	an.crouch = 1.0 if h.low() else 0.4
	var from := b.global_position
	var to: Vector3 = h.inside()
	to.y = from.y + (0.35 if h.kind == "dumpster" else 0.0)
	an.face_towards(from + (from - to) * 4.0)
	await _slide(b, from, to, 0.55)
	h.open(0.0, 0.3)
	await get_tree().create_timer(0.32, false).timeout
	_busy = false
	if not is_instance_valid(b) or active():
		return
	b.visible = false                                                # (the doors are shut on them)
	_in = true
	state = "hidden"


func _slide(b: Node3D, from: Vector3, to: Vector3, secs: float) -> void:
	var t := 0.0
	while t < secs and is_instance_valid(b):
		await Game.clock.tick
		t += get_physics_process_delta_time()
		b.global_position = from.lerp(to, smoothstep(0.0, 1.0, minf(t / secs, 1.0)))


## A nose at the door of their wardrobe: the same odds as the player's.
func _noses() -> void:
	if not _in:
		return
	var h = _place["h"]
	if not is_instance_valid(h):
		_come_out()
		return
	var saw = _place.get("seen")
	for ai in hunt.hunters():
		if ai.sound_kind == "crab" or not (_flat(ai.body.global_position, h.front()) < 1.5 or ai.stands_before(h.front())):
			continue
		if ai == saw or (String(ai.state) == "SEARCH" and not ai in _smelled and randf() < 0.22 + 0.12 * hunt.wise("hid")):
			_place.erase("seen")
			report["found"] += 1
			Sfx.play("impact", h.front(), 3.0, 0.9)
			var b := body()
			h.open(1.0, 0.16)
			_out_of(b, h)
			b.global_position = h.front()
			seize(ai)
			return
		_smelled.append(ai)


func _out_of(b: Node3D, h: Node) -> void:
	if is_instance_valid(h):
		h.left()
	b.visible = true
	_in = false
	_an().crouch = 0.0


func _come_out() -> void:
	var b := body()
	var h = _place.get("h")
	if _in and is_instance_valid(h):
		_busy = true
		h.open(1.0, 0.3)
		Sfx.play("door_open", h.front(), -10.0, 1.3)
		_out_of(b, h)
		await _slide(b, b.global_position, Vector3(h.front().x, b.global_position.y, h.front().z), 0.5)
		_busy = false
	_reset()
	var f := _follow()
	if f:
		f.start()


func _reset() -> void:
	var n := who()
	state = ""
	by = null
	_place = {}
	if n != "" and world.animators.has(n):
		var b := world.animators[n].root as CharacterBody3D
		b.visible = true
		b.collision_layer = VeilSurvivorBody.LAYER
		b.collision_mask = VeilSurvivorBody.SOLIDS
		world.animators[n].crouch = 0.0
		world.animators[n].free_walk = false
	_in = false
	world.hud.world_diamond("peril", null)
	_sheet.visible = false


# ------------------------------------------------------------------ it has them
func seize(ai: Node) -> bool:
	var b := body()
	if b == null or active() or _grace > 0.0:
		return false
	var n := who()
	if _in:
		_out_of(b, _place["h"])
	state = "held"
	by = ai
	report["seized"] += 1
	var hurt: String = world.survivors.health(n)
	var taker := ai as VeilTaker
	_full = _hard(BLEED if taker == null else taker.time) * (0.6 if hurt in ["injured", "serious"] else 1.0)
	clock = _full
	_held_t = _hard(HOLD)
	_start = b.global_position
	_goal = Vector3.INF
	_cry = 1.5
	_retry = 0.0
	ai.hold = true
	ai.state = "CHASE"
	ai.voice.bite()
	var f := _follow()
	if f:
		f.stop()
	var an := _an()
	an.crouch = 0.0
	an.free_walk = false
	an.set_mood("scared")
	b.collision_layer = 0
	if taker != null:
		taker.take(world, taker.get_parent() as Node3D, b, an)
		taker.grab()
	else:
		an.set_downed("drag")
	VeilYells.cry(b, "pain", 2.0)
	Sfx.bank_at("ss_impact" if ai.sound_kind == "skitter" else "hs_hold", b.global_position + Vector3(0, 0.6, 0), 2.0, 9.0)
	world.hud.world_diamond("peril", b)
	if taker == null and not Game.has_flag("peril_tip"):
		Game.set_flag("peril_tip")
		ex._hint("It has %s. Get there and pull it off, or shoot it. They won't last long." % n)
	elif taker != null and not Game.has_flag("peril_tip_" + taker.sound_kind):
		Game.set_flag("peril_tip_" + taker.sound_kind)
		ex._hint(taker.tip % VeilNights.called(n))
	return true


var _retry := 0.0


func _have(delta: float, b: CharacterBody3D) -> void:
	if world.in_talk():
		return
	if not is_instance_valid(by) or not is_instance_valid(by.body):
		_free_them(false)
		return
	if String(by.state) != "CHASE" or by.flee:                         # a shot, the shelter's ward: it has let go
		report["shot"] += 1
		_free_them(true)
		return
	clock -= delta
	_retry -= delta
	_cry -= delta
	if _cry <= 0.0:
		_cry = randf_range(3.5, 6.0)
		VeilYells.cry(b, "fear" if randf() < 0.6 else "pain", 0.0)
	_sheet.visible = not world.player_held()
	_sheet.queue_redraw()
	if clock <= 0.0:
		_dies()
		return
	_held_t -= delta
	if by is VeilTaker:
		state = "dragged" if clock < _full * 0.5 else "held"
		by.carry(delta, b, _pulling)
	elif _held_t <= 0.0 and by.sound_kind != "crab" and not _pulling:
		state = "dragged"
		_drag(delta, b)
	else:
		_stand_over(b)
	if not _pulling and _retry <= 0.0 and _flat(world.player.global_position, b.global_position) < REACH and absf(world.player.global_position.y - b.global_position.y) < (1.6 if not by is VeilTaker else 2.2) and world.player.controls_enabled:
		_pull(b)


func _grip() -> float:
	if by.sound_kind == "hound":
		return GAIT.grip(by.body.scale.x)
	return 1.7 if by.sound_kind == "crab" else 0.85


## Its jaws are on an ankle: the body lies away from it.
func _lay(b: CharacterBody3D) -> void:
	var fw: Vector3 = (by.body.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
	var at: Vector3 = by.body.global_position + fw * _grip()
	var fl := ex.hunt.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at - Vector3(0, 1.4, 0), 1, [by.body.get_rid(), b.get_rid(), world.player.get_rid()])) as Dictionary
	if fl:
		at.y = (fl["position"] as Vector3).y
	b.global_position = b.global_position.lerp(at, 0.25)
	var mine: Vector3 = _an().body_forward()
	b.global_rotation.y += (mine * Vector3(1, 0, 1)).signed_angle_to(fw, Vector3.UP) * 0.12


func _stand_over(b: CharacterBody3D) -> void:
	by._play("Tug" if by.sound_kind == "hound" and by.anim and by.anim.has_animation("Tug") else "Attack_Bite", 0.0)
	_lay(b)


func _drag(delta: float, b: CharacterBody3D) -> void:
	var c: CharacterBody3D = by.body
	if _start.distance_to(c.global_position) > FAR:
		_stand_over(b)
		return
	if not _goal.is_finite() or _flat(c.global_position, _goal) < 2.0:
		_goal = _away(c.global_position)
		_ref = c.global_position
		_ref_t = 0.0
	var g: Vector3 = hunt.guide(by, _goal, delta)
	if g.is_finite():
		var d := (g - c.global_position) * Vector3(1, 0, 1)
		var v := d.normalized() * PACE if d.length() > 0.05 else Vector3.ZERO
		if d.length() > 0.05:                                        # backwards, its face to what it drags
			c.rotation.y = lerp_angle(c.rotation.y, atan2(-d.x, -d.z), 0.08)
		c.velocity = v
		c.move_and_slide()
		by._snap_floor()
		if by.sound_kind == "hound":
			by._play("Tug")
			if by.anim:
				by.anim.speed_scale = clampf(PACE / maxf(GAIT.pace(true, c.scale.x), 0.2), 0.5, 2.0)
		else:
			by._play("Walk", PACE)
			if by.anim:
				by.anim.speed_scale = -absf(by.anim.speed_scale)
	_ref_t += delta
	if _ref_t > 2.0:
		if _flat(c.global_position, _ref) < 0.6:
			_goal = Vector3.INF
		_ref = c.global_position
		_ref_t = 0.0
	_lay(b)


## Off with them: open ground, away from the player and from the shelter.
func _away(from: Vector3) -> Vector3:
	var p: Vector3 = world.player.global_position
	var sh: Vector3 = ex.shelter_spot()
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var best := from + ((from - p) * Vector3(1, 0, 1)).normalized() * 14.0
	var score := -INF
	for i in 16:
		var d := Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.7, 0), from + Vector3(0, 0.7, 0) + d * 16.0, 1, [by.body.get_rid(), world.player.get_rid()]))
		var free: float = 16.0 if hit.is_empty() else from.distance_to(hit["position"]) - 1.0
		var at := from + d * free
		var s := free + 0.8 * at.distance_to(p) + (0.0 if not sh.is_finite() or at.distance_to(sh) > ex.ward_radius() + 8.0 else -40.0) + randf() * 3.0
		if s > score and free > 3.0:
			score = s
			best = at
	return best


# ------------------------------------------------------------------ the player gets there
var _pulling := false


func _pull(b: Node3D) -> void:
	_pulling = true
	var pl = world.player
	var n := who()
	var sg := world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	if sg.active:
		_pulling = false
		return
	var m := VeilMoments.of(world)
	m.hold(true)
	var on := [true]
	m.look(func() -> Vector3: return (by.body.global_position + b.global_position) * 0.5 + Vector3(0, 0.5, 0) if on[0] and is_instance_valid(by) and is_instance_valid(by.body) else Vector3.INF, 0.3, 9.0)
	if auto != "":
		_robot(sg)
	var won: bool = await sg.rescue("GET IT OFF %s!" % VeilNights.called(n).to_upper(), "LEFT CLICK, AGAIN AND AGAIN", 7.0, "hs_hold", 0.085 if by != null and is_instance_valid(by) and by.sound_kind == "crab" else 0.1)
	on[0] = false
	m.hold(false)
	_pulling = false
	if not active():
		return
	if won:
		if is_instance_valid(by):
			world._shake(pl.camera, 0.25, 0.03)
		_free_them(true)
	else:
		_retry = 2.5
		if is_instance_valid(by) and pl.health > 0.0:                  # it snaps at whoever pulls
			by.voice.bite()
			pl.damage(12.0 * VeilTrips.bite(), by.body.global_position)


func _robot(sg: Node) -> void:
	while _pulling and is_inside_tree():
		if auto == "good" and sg.active:
			sg._prog = minf(sg._prog + 0.5 * get_process_delta_time(), 1.0)
		await Game.clock.frame


func _free_them(driven: bool) -> void:
	var n := who()
	var b := body()
	var ai := by
	var was_dragged := state == "dragged"
	_reset()
	_grace = 9.0
	report["saved"] += 1
	if is_instance_valid(ai) and is_instance_valid(ai.body):
		ai.prey = null
		if ai.hold:
			ai.hold = false
			if ai is VeilTaker:
				ai.let_go(b)
			elif ai.sound_kind == "crab":
				ai.recoil(1.6, "back")
			else:
				ai.flee = true
				ai.recoil(2.4, "flee")
				ai.voice.pain()
	var an = world.animators[n]
	an.set_downed("side" if ai is VeilTaker.Bird else "")          # (dropped: they lie there a moment)
	an.set_mood("calm")
	an.limp = maxf(an.limp, 0.55)
	_limping = an
	world.survivors.set_health(n, "serious" if was_dragged or world.survivors.health(n) == "injured" else "injured")
	if driven:
		world.survivors.award("pulled_off:%s:%d" % [n, ex._today()], {n: 10}, 4)
		world.survivors.remember(n, "saved_me")
	b.collision_layer = VeilSurvivorBody.LAYER
	if an.downed == "side":
		await get_tree().create_timer(1.3, false).timeout
		an.set_downed("")
	await get_tree().create_timer(2.6, false).timeout
	if not is_instance_valid(b) or who() != n or state != "":
		return
	var f := _follow()
	if f:
		f.start()
	if driven:
		ex._hint("%s: \"%s\"" % [n, HURT_LINE.get(n, "Thank you.")])


var _limping: Node = null
var _carried := false                      ## (lost to a bird or a tentacle: nothing is left lying there)


# ------------------------------------------------------------------ too late
func _dies() -> void:
	lose()


## They are dead (or were left to it). True: the story ends here.
func lose() -> bool:
	var n := who()
	var b := body()
	report["lost"] += 1
	state = ""
	world.hud.world_diamond("peril", null)
	_sheet.visible = false
	_carried = by is VeilTaker
	if is_instance_valid(by):
		by.hold = false
		by.prey = null
		by.leave(by.body.global_position + (by.body.global_position - world.player.global_position).normalized() * 60.0)
	by = null
	var sg := world.get_node_or_null("Struggle")
	if _pulling and sg != null:
		sg.abort_rescue()
	VeilYells.cry(b, "pain", 3.0)
	if n in NEEDED:
		_over(n)
		return true
	_gone(n, b)
	return false


func _over(n: String) -> void:
	if world.death != null:
		return
	world.death = VeilDeathSequence.new()
	world.death.name = "DeathSequence"
	world.death.words = "%s IS DEAD" % n.to_upper()
	Game.no_save = true                                             # (nothing on the way to the dark may save this)
	world.player.controls_enabled = false
	await world.hud.fade_to(1.0, 1.6)
	Game.no_save = false
	world.add_child(world.death)
	world.death.play(world)


## Ruth, or Sarah. The other one does not wait at home: she goes out after her.
func _gone(n: String, b: Node3D) -> void:
	var s = world.survivors
	var other := "Sarah" if n == "Ruth" else "Ruth"
	s._remove_helper()
	if s.follow and is_instance_valid(s.follow):
		s.follow.stop()
	s.follow = null
	s.st()["companion"] = ""
	VeilWho.lose_rs(n)
	s.award("lost:" + n, {"Eddie": -6, "Marcus": -6}, -18)
	for k in ["Eddie", "Marcus"]:
		s.remember(k, "lost_" + n)
	if not _carried:
		_lies(b)
	if world.animators.has(other):
		var o: Node3D = world.animators[other].root
		while is_instance_valid(o) and world.on_screen(o.global_position):
			await Game.clock.tick
		if is_instance_valid(o):
			o.visible = false
	Game.refresh_objective()
	world.save()


## The same in the supermarket, at night (nights.gd): behind black, and the night goes on to the morning.
func lost_at_night(n: String) -> void:
	var s = world.survivors
	report["lost"] += 1
	VeilWho.lose_rs(n)
	s.award("lost:" + n, {"Eddie": -6, "Marcus": -6}, -18)
	for k in ["Eddie", "Marcus"]:
		s.remember(k, "lost_" + n)
	for k in ["Ruth", "Sarah"]:
		if world.animators.has(k):
			world.animators[k].root.visible = false
	Game.set_flag("rs_lost_told")
	Game.refresh_objective()


## What is left of her lies there until nobody looks.
func _lies(b: Node3D) -> void:
	while is_instance_valid(b) and is_inside_tree():
		await get_tree().create_timer(0.5, false).timeout
		if is_instance_valid(b) and (world.screen_dark() or b.global_position.distance_to(world.player.global_position) > 40.0 and not world.on_screen(b.global_position)):
			b.visible = false
			return


## Inside again (expedition.secure): what the summary says, and nobody limps for ever.
func home() -> String:
	if _limping != null and is_instance_valid(_limping):
		_limping.limp = 0.0
	_limping = null
	var n := String(Game.world_state.get("rs_lost", ""))
	if n == "" or Game.has_flag("rs_lost_told"):
		return ""
	Game.set_flag("rs_lost_told")
	return "%s is dead.  %s went out to look for her. She has not come back." % [n, "Sarah" if n == "Ruth" else "Ruth"]


# ------------------------------------------------------------------ on the screen
func _paint() -> void:
	if not active():
		return
	var n := VeilNights.called(who()).to_upper()
	var c := _sheet
	var word: String = by.words % n if by is VeilTaker else "%s IS DOWN" % n if state == "held" else "IT IS DRAGGING %s AWAY" % n
	var w := maxf(VeilMiniUI.wide(word, 22) + 52.0, 300.0)
	var r := Rect2(Vector2(roundf((c.size.x - w) * 0.5), 26), Vector2(w, 74))
	VeilMiniUI.plate(c, r)
	VeilMiniUI.text(c, r.position + Vector2(w * 0.5, 24), word, VeilMiniUI.RED, w, 22)
	VeilMiniUI.meter(c, Rect2(r.position + Vector2(26, 44), Vector2(w - 52, 16)), clampf(clock / _full, 0.0, 1.0))
