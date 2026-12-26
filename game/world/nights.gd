extends Node
class_name VeilNights
## THE VEIL - the nights in the supermarket (world.nights): before bed the player settles who eats, who gets medicine, who keeps watch and how many boards go on the back door (game/ui/evening_panel.gd);
## something tries that door every night, and what was settled decides how it goes: it holds and is only heard; the player has to throw their weight against it; or it gives, one of them is in, and it
## costs from the stores. The morning says what the night cost.
## When it gives and somebody keeps watch beside the player, what comes in may go for THEM (`_it_has_them`): pulled off them (hurt); too slow, it drags them out over the threshold, one more chance (badly hurt); then they
## are gone: Ruth or Sarah for good (peril.gd: lost_at_night), Eddie or Marcus: the story ends there, back to the last save.
## Rules: nobody dies of hunger, the story never waits for it, story scenes are not touched (hunger only shows in free time: survivors.gd). Chapter 9's evening has no visit (the story had its own).
## Hung into the couch by VeilRestPoint.evening / .the_night / .morning.      Tests: nights_test (on = true: without a screen the old plain questions are asked)

const ORDER := ["c5_rested", "ch6_rested", "ch7_rested", "ch8_rested"]     ## the story's nights, in order
const THREAT := [3, 4, 5, 0]                    ## what the door has to stand on each of them
const LOST := {"food": 2, "water": 1}           ## what goes when one gets in
const DOOR := Vector3(8.0, 1.3, 17.45)
const STAND := Vector3(8.0, 0.04, 15.75)        ## the player, behind the pallets
const BESIDE := Vector3(9.35, 0.04, 15.7)       ## whoever keeps watch
static var on := DisplayServer.get_name() != "headless"
static var auto := ""                           ## tests: "good" / "bad" at the door
static var pull := ""                           ## tests: "first" / "second" / "never" when it has them
static var goes_for := ""                       ## tests: "them" / "you"
const THEM := 0.6                               ## how often it is whoever keeps watch
const ASIDE := Vector3(1.3, 0.0, 0.0)           ## how far the pallets are thrown from the door

var world: Node
var plan := {"eat": [], "watch": ""}
var planned := false                            ## a night settled on the sheet is under way (until the morning has been told)
var panel: VeilEveningPanel
var report := {}
var _up: Array = []
var _told: Array = []
var _angry := ""


func setup(w: Node) -> void:
	world = w
	VeilRestPoint.evening = evening
	VeilRestPoint.the_night = the_night
	VeilRestPoint.morning = morning
	if not Game.world_state.has("nights"):
		Game.world_state["nights"] = {"boards": 0, "tired": ""}
	Game.flag_set.connect(func(f): if f == "c5_started" or f == "ch7_rested": _boards_now())
	_boards_now()


func _exit_tree() -> void:
	VeilRestPoint.evening = Callable()
	VeilRestPoint.the_night = Callable()
	VeilRestPoint.morning = Callable()


func st() -> Dictionary:
	return Game.world_state["nights"]


func running() -> bool:
	return on and world.expedition != null and world.survivors != null and world.expedition.shelter() == "supermarket" and Game.has_flag("c5_started") and not Game.has_flag("ch8_rested")


# ------------------------------------------------------------------ what there is
func index() -> int:
	for i in ORDER.size():
		if not Game.has_flag(ORDER[i]):
			return i
	return ORDER.size() - 1


func threat() -> int:
	return THREAT[index()]


func stock() -> Dictionary:
	var s := Game.shelter_stock()
	return {"food": int(s.get("food", 0)), "water": int(s.get("water", 0)), "medical": int(s.get("medical", 0)) + Game.inventory.count("painkillers"), "boards": int(s.get("boards", 0))}


func boards() -> int:
	return int(st().get("boards", 0))


## (David is "Survivor" everywhere in the code)
static func called(n: String) -> String:
	return "David" if n == "Survivor" else n


func people() -> Array:
	var a: Array = world.shelter_roster().duplicate()
	a.append("You")
	return a


## One food and one water each.
func meals() -> int:
	var s := stock()
	return mini(mini(s["food"], s["water"]), people().size())


func portions() -> int:
	return (plan["eat"] as Array).size() if planned else -1


## [text, true when it is bad]
func state_of(n: String) -> Array:
	if n == "You":
		return ["Hurt", true] if world.player.health < 50.0 else ["Well enough", false]
	var sv = world.survivors
	var h: String = sv.health(n)
	if h == "serious":
		return ["Badly hurt", true]
	if h == "injured":
		return ["Hurt", true]
	if sv.hunger(n) > 0:
		return ["Weak from hunger", true]
	if String(st()["tired"]) == n:
		return ["Tired: was up last night", false]
	return ["Recovering" if h == "recovering" else "Well enough", false]


func toggle_meal(n: String) -> String:
	var e: Array = plan["eat"]
	if e.has(n):
		e.erase(n)
	elif e.size() >= meals():
		return "There's nothing left for them. Somebody else has to go without."
	else:
		e.append(n)
	return ""


func cure_cost(n: String) -> int:
	return 0 if n == "You" or world.survivors.can_treat(n) == "" else int(world.survivors.treat_cost(n))


func cure(n: String) -> String:
	if world.survivors.treat(n):
		return "%s gets medicine." % n
	return ""


func can_watch(n: String) -> bool:
	return threat() > 0 and (n == "You" or world.survivors.health(n) != "serious" and n in world.survivors.NAMES)


func toggle_watch(n: String) -> String:
	plan["watch"] = "" if plan["watch"] == n else n
	if plan["watch"] == "You":
		return "You'll be up all night. You won't heal much."
	if plan["watch"] != "" and _watch_worth() < 2:
		return "%s is in no shape to stay awake." % n
	return ""


func board(k: int) -> String:
	var s := Game.shelter_stock()
	if k > 0 and boards() < 3 and int(s.get("boards", 0)) > 0:
		s["boards"] = int(s["boards"]) - 1
		Game.world_state["shelter_stock"] = s
		st()["boards"] = boards() + 1
		_boards_now()
	return ""


func _watch_worth() -> int:
	var w := String(plan["watch"])
	if w == "":
		return 0
	if w == "You":
		return 1 if world.trips and int(world.trips.st()["late_day"]) == world.expedition._today() else 2      # (out twice today)
	var weak: bool = world.survivors.weak(w) or String(st()["tired"]) == w or not (plan["eat"] as Array).has(w)
	return 1 if weak else 2


## 2: it holds, 1: it needs a shoulder, 0: it gives
func holds() -> int:
	var ease: int = 1 - int(Game.settings.get("scare", 1))
	var have := boards() + _watch_worth() + ease + (1 if VeilTrips.gear("want_nails") and boards() > 0 else 0)      # (nailed on, not leaning)
	return clampi(have - threat() + 2, 0, 2)


func warning() -> String:
	var without := people().filter(func(n): return not (plan["eat"] as Array).has(n))
	if without.is_empty():
		var r: Dictionary = world.trips.request() if world.trips else {}
		return "%s is still waiting for %s." % [called(r["by"]), world.trips._words(1)] if not r.is_empty() else ""
	if (plan["eat"] as Array).size() < meals():
		return "There is enough for one more."
	return "Without food tonight: %s." % ", ".join(without.map(func(n): return "you" if n == "You" else called(n)))


# ------------------------------------------------------------------ the evening
## true: to bed. `wait`: "Not Yet" is offered.
func evening(wait: bool) -> bool:
	planned = false
	plan = {"eat": [], "watch": ""}
	if not st().get("first_board", false):             # what was left over from the pallets
		st()["first_board"] = true
		var s := Game.shelter_stock()
		s["boards"] = int(s.get("boards", 0)) + 1
		Game.world_state["shelter_stock"] = s
	# whoever is weak or hurt comes first, the player last
	var line := people()
	line.sort_custom(func(a, b): return _first(a) > _first(b))
	for n in line:
		if (plan["eat"] as Array).size() < meals():
			plan["eat"].append(n)
	panel = VeilEveningPanel.new()
	add_child(panel)
	var go: bool = await panel.ask(self, world.player, wait)
	panel.queue_free()
	panel = null
	planned = go
	return go


func _first(n: String) -> int:
	if n == "You":
		return 0
	return 3 if world.survivors.hunger(n) > 0 else (2 if world.survivors.health(n) != "healthy" else 1)


# ------------------------------------------------------------------ the night (all of it begins and ends on black)
func the_night() -> void:
	var sv = world.survivors
	_told = []
	_angry = ""
	report = {"night": index(), "holds": holds() if threat() > 0 else 2, "got_in": false, "held": true}
	var you_ate: bool = (plan["eat"] as Array).has("You")
	var key := str(int((Game.world_state.get("shelter_nights", {}) as Dictionary).size()))
	var hungry: Array = []
	for n in world.shelter_roster():
		if (plan["eat"] as Array).has(n):
			sv.set_hunger(n, 0)
		else:
			sv.set_hunger(n, sv.hunger(n) + 1)
			sv.award("hungry:%s:%s" % [n, key], {n: -10 if you_ate else -5})
			sv.remember(n, "went_hungry")
			hungry.append(called(n))
			if you_ate and n in sv.NAMES and (_angry == "" or sv.trust(n) < sv.trust(_angry)):
				_angry = n
	if not hungry.is_empty():
		_told.append("Went to bed hungry: %s" % ", ".join(hungry))
	if not you_ate and hungry.size() < world.shelter_roster().size():
		var all := {}
		for n in world.shelter_roster():
			all[n] = 2
		sv.award("you_went_without:" + key, all)
		_told.append("You went without, and they saw it")
	report["before"] = {}
	for n in world.shelter_roster():
		report["before"][n] = sv.health(n)
	if threat() > 0:
		if int(report["holds"]) == 2:
			await _heard()
		else:
			await _at_the_door()
			if report.get("taken", "") != "":
				var n := String(report["taken"])
				if n in VeilPeril.NEEDED:
					world.peril._over(n)
					while true:                                     # (this night has no morning)
						await Game.clock.frame
				world.peril.lost_at_night(n)
				(report["before"] as Dictionary).erase("Ruth")
				(report["before"] as Dictionary).erase("Sarah")
				plan["watch"] = ""
				if _angry in ["Ruth", "Sarah"]:
					_angry = ""
				_told.append("%s is dead. %s went out to look for her, and has not come back" % [n, "Sarah" if n == "Ruth" else "Ruth"])
	var asked: String = world.trips.night() if world.trips else ""
	if asked != "":
		_told.append(asked)
	st()["tired"] = String(plan["watch"]) if plan["watch"] != "You" else ""
	world.player.heal(100.0 if you_ate and plan["watch"] != "You" else 20.0)
	if threat() > 0 and index() == 2 and boards() > 0:
		_told.append("The boards on the back door are finished")


## In the dark, from bed: it tries the door, and goes.
func _heard() -> void:
	for k in 3:
		await get_tree().create_timer([0.7, 1.3, 0.6][k], false).timeout
		_blow(0.6, false)
	Sfx.bank_at("ev_roof", _ml(DOOR + Vector3(0, 0, 1.5)), -4.0, 9.0)
	await get_tree().create_timer(1.2, false).timeout
	_told.append("Something tried the back door. It held")


func _at_the_door() -> void:
	var player: Node3D = world.player
	var bad := int(report["holds"]) == 0
	var w := String(plan["watch"])
	var body: Node3D = null
	var an = null
	var was := {}
	if w != "" and w != "You" and world.animators.has(w):
		an = world.animators[w]
		body = an.root
		was = {"at": body.global_transform, "seated": an.seated, "seat": an.seat_y, "turn": an.turn_to_face}
	var p_at := player.global_transform
	var view := Vector2(player.rotation.y, player.head.rotation.x)
	var hud = world.hud
	player.controls_enabled = false
	player.look_enabled = false
	# the first blow is heard in the dark
	Sfx.hush(3.0)
	await get_tree().create_timer(1.0, false).timeout
	_blow(1.0, false)
	await get_tree().create_timer(0.8, false).timeout
	if body:
		an.walk_to([])
		an.set_seated(false)
		world._place_exact(body, _ml(BESIDE))
		an.set_mood("scared")
		an.face_towards(_ml(DOOR))
	player.velocity = Vector3.ZERO
	player.global_position = _ml(STAND)
	var to := _ml(DOOR) - (_ml(STAND) + Vector3(0, 1.62, 0))
	player.set_yaw_pitch(atan2(-to.x, -to.z), 0.0)
	await get_tree().create_timer(0.4, false).timeout
	_blow(1.0)
	world.phase4._flicker_burst(0.8)
	await hud.fade_to(0.0, 0.35)
	if body:
		Dialogue.say("sv_door_" + w, false, true)
	report["sees_door"] = player.camera.is_position_in_frustum(_ml(DOOR))
	await get_tree().create_timer(1.3, false).timeout
	var won := await _hold(7.0 if bad else 5.5, 0.085 if bad else 0.11)
	report["held"] = won
	if won and bad and boards() < 3 and stock()["boards"] > 0:
		await _nail_one()
	if won:
		_told.append("Something nearly had the back door open. You held it")
		await get_tree().create_timer(0.9, false).timeout
	elif body and goes_for != "you" and (goes_for == "them" or randf() < THEM):
		await _it_has_them(w, body, an)
	else:
		await _it_gets_in(w)
	# into the dark again, and everybody where they were
	player.controls_enabled = false
	await hud.fade_to(1.0, 1.2)
	while Dialogue.is_busy():
		await Game.clock.frame
	if _pal.has("node"):
		(_pal["node"] as Node3D).position = _pal["at"]
		_pal = {}
	if body:
		an.set_downed("")
		if an.getting_up():
			an._stop_getting_up()
		an.set_mood("calm")
		world._place_exact(body, was["at"].origin)
		body.global_transform = was["at"]
		an.turn_to_face = was["turn"]
		if was["seated"]:
			an.set_seated(true, was["seat"])
	player.velocity = Vector3.ZERO
	player.global_transform = p_at
	player.set_yaw_pitch(view.x, view.y)
	player.look_enabled = true
	_leaf(0.0)


func _struggle() -> Node:
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	return sg


func _hold(secs: float, per_click: float) -> bool:
	var sg := _struggle()
	var res := {"over": false, "won": false}
	var go := func():
		res["won"] = await sg.rescue("HOLD THE DOOR!", "LEFT CLICK, AGAIN AND AGAIN", secs, "hs_hold", per_click)
		res["over"] = true
	go.call()
	var hit := 0.4
	while not res["over"]:
		await Game.clock.frame
		var dt := get_process_delta_time()
		hit -= dt
		if auto == "good":
			sg._prog = minf(sg._prog + 0.4 * dt, 1.0)
		if hit <= 0.0:
			hit = randf_range(0.55, 0.95)
			_blow(1.0)
			if randf() < 0.4:
				Sfx.bank_at("ss_hiss", _ml(DOOR), 2.0, 8.0)
	return res["won"]


## The leaf tears open, and what was behind it is on the player; the door is thrown shut behind it. It has been at the stores.
func _it_gets_in(w: String) -> void:
	var player: Node3D = world.player
	report["got_in"] = true
	var mo := VeilMoments.of(world)
	if auto != "":
		VeilMoments.auto_on_you = "good"
	var out: Vector3 = (world.market.global_basis.z * Vector3(1, 0, 1)).normalized()
	var sk: Node3D = mo._make(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), _ml(DOOR + Vector3(0, 0.2, 0.9))))
	_blow(1.6)
	_leaf(48.0, 0.16)
	world.phase4._flicker_burst(0.6)
	await get_tree().create_timer(0.2, false).timeout
	await mo.on_you(sk)
	player.controls_enabled = false
	_blow(1.0, false)
	_leaf(0.0, 0.25)
	var s := Game.shelter_stock()
	var gone: Array = []
	for r in LOST:                                         # never what has been put on the plates for tonight
		var k := mini(int(LOST[r]), maxi(int(s.get(r, 0)) - portions(), 0))
		if k > 0:
			s[r] = int(s[r]) - k
			gone.append("%d %s" % [k, r])
	Game.world_state["shelter_stock"] = s
	report["lost"] = gone
	_told.append("It got in" + ("" if gone.is_empty() else ". Lost: " + ", ".join(gone)))
	if boards() > 0:
		st()["boards"] = boards() - 1
		_boards_now()
	if int(report["holds"]) == 0 and w != "" and w != "You" and world.survivors.health(w) in ["healthy", "recovering"]:
		world.survivors.set_health(w, "injured")
		world.survivors.st()["treated_since_night"][w] = true      # (bound up on the spot: worse only if the next night goes by without medicine)
		report["hurt"] = w


var _pal := {}                                  ## the pallets while they stand thrown aside


## The door is torn open, the pallets with it, and it goes past the player: it is on whoever keeps watch with them.
func _it_has_them(w: String, body: Node3D, an: Node) -> void:
	report["got_in"] = true
	var who := called(w).to_upper()
	var mo := VeilMoments.of(world)
	var out: Vector3 = (world.market.global_basis.z * Vector3(1, 0, 1)).normalized()
	var sk: Node3D = mo._make(Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.z)), _ml(DOOR + Vector3(0, -0.5, 1.4))))
	var size := sk.global_basis.get_scale()
	var pal: Node3D = world.phase4._pallets.get("back")
	_blow(1.6)
	_leaf(92.0, 0.16)
	if pal:
		_pal = {"node": pal, "at": pal.position}
		pal.create_tween().tween_property(pal, "position", pal.position + ASIDE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	world.phase4._flicker_burst(0.6)
	var on := [true]
	var chest := func() -> Vector3: return (an.shoulders() as Vector3).lerp(body.global_position, 0.3)
	mo.look(func() -> Vector3: return chest.call() if on[0] and is_instance_valid(body) else Vector3.INF, 0.3, 30.0)
	Sfx.bank_at("ss_rush", sk.global_position, 3.0, 6.0)
	VeilYells.cry(body, "fear", 3.0)
	var ap := VeilCreatureLook.skitter_anim(sk, "attack", 0.0, 0.05) as AnimationPlayer
	var clip := ap.get_animation(ap.current_animation) if ap and ap.current_animation != "" else null
	var loop0 := clip.loop_mode if clip else Animation.LOOP_NONE
	if clip:
		clip.loop_mode = Animation.LOOP_LINEAR
	# through the doorway and on to them
	var from := sk.global_transform
	var t := 0.0
	while t < 0.5:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.5, 1.0)
		sk.global_transform = Transform3D(from.basis.orthonormalized().slerp(_astride(an, body), k).scaled(size), from.origin.lerp(chest.call(), k) + Vector3(0, sin(PI * k) * 0.35, 0))
	Sfx.jumpscare("skitter")
	Sfx.bank_at("ss_impact", body.global_position + Vector3(0, 0.8, 0), 4.0, 6.0)
	an.set_downed("back")
	VeilYells.cry(body, "pain", 3.0)
	report["them"] = w
	# 1. on their chest
	var won: bool = await _pull_off("GET IT OFF %s!" % who, 6.5, 0.1, "first", func(dt: float, _k: float, prog: float) -> void:
		t += dt
		var at: Vector3 = chest.call() + Vector3(0, 0.3 + 0.25 * prog, 0)
		sk.global_transform = Transform3D((_astride(an, body) * Basis(Vector3.RIGHT, sin(t * 17.0) * 0.12)).scaled(size), sk.global_position.lerp(at, 1.0 - exp(-14.0 * dt)))
		report["on_chest"] = sk.global_position.distance_to(at))
	report["pull"] = 1 if won else 2
	if not won:
		# 2. by the ankles, out over the threshold
		an.set_downed("drag")
		VeilYells.cry(body, "fear", 4.0)
		var path := [body.global_position, _ml(Vector3(8.55, 0.04, 16.5)), _ml(Vector3(8.0, 0.04, 17.5)), _ml(Vector3(8.0, 0.04, 19.2))]
		won = await _pull_off("IT'S TAKING %s! PULL!" % who, 6.0, 0.12, "second", func(dt: float, k: float, _prog: float) -> void:
			var s := clampf(k, 0.0, 1.0) * 2.999
			var p: Vector3 = (path[int(s)] as Vector3).lerp(path[int(s) + 1], s - int(s))
			var d := ((path[int(s) + 1] as Vector3) - (path[int(s)] as Vector3)) * Vector3(1, 0, 1)
			body.global_position = body.global_position.lerp(p, 1.0 - exp(-8.0 * dt))
			var away := -d.normalized()
			body.global_rotation.y += ((an.body_forward() as Vector3) * Vector3(1, 0, 1)).signed_angle_to(away, Vector3.UP) * minf(6.0 * dt, 1.0)
			sk.global_transform = Transform3D(Basis(Vector3.UP, lerp_angle(sk.global_rotation.y, atan2(away.x, away.z), minf(dt * 8.0, 1.0))).scaled(size), sk.global_position.lerp(body.global_position - away * 0.75 + Vector3(0, 0.12, 0), 1.0 - exp(-12.0 * dt)))
			report["jaws"] = sk.global_position.distance_to(body.global_position))
	if clip:
		clip.loop_mode = loop0
	if won:
		await _flung(mo, sk, body)
		var h := "injured" if report["pull"] == 1 else "serious"
		if world.survivors.health(w) != "serious":
			world.survivors.set_health(w, h)
		world.survivors.st()["treated_since_night"][w] = true
		world.survivors.award("pulled_off_night:%s:%d" % [w, index()], {w: 10}, 4)
		world.survivors.remember(w, "saved_me")
		report["hurt"] = w
		_told.append("It got in and went for %s. You pulled it off" % called(w))
		if boards() > 0:
			st()["boards"] = boards() - 1
			_boards_now()
		await get_tree().create_timer(1.0, false).timeout
	else:
		report["taken"] = w
		VeilYells.cry(body, "pain", 4.0)
		await world.hud.fade_to(1.0, 0.5)
		body.visible = false
		sk.queue_free()
		if boards() > 0:
			st()["boards"] = boards() - 1
			_boards_now()
	on[0] = false


## Over whoever lies on their back: its face to theirs.
func _astride(an: Node, body: Node3D) -> Basis:
	var d := (((an.shoulders() as Vector3) - body.global_position) * Vector3(1, 0, 1))
	return Basis(Vector3.UP, atan2(d.x, d.z)) if d.length() > 0.2 else Basis(Vector3.UP, body.global_rotation.y + PI)


## The clicks, with `each`(dt, 0..1 of the time, 0..1 of the bar) every frame meanwhile.
func _pull_off(title: String, secs: float, per_click: float, which: String, each: Callable) -> bool:
	var sg := _struggle()
	var res := {"over": false, "won": false}
	var go := func():
		res["won"] = await sg.rescue(title, "LEFT CLICK, AGAIN AND AGAIN", secs, "hs_hold", per_click)
		res["over"] = true
	go.call()
	var t := 0.0
	var jolt := 0.3
	while not res["over"]:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		jolt -= dt
		if jolt <= 0.0:
			jolt = randf_range(0.5, 0.9)
			world._shake(world.player.camera, 0.2, 0.02)
		if pull == which:
			sg._prog = minf(sg._prog + 0.4 * dt, 1.0)
		each.call(dt, t / secs, sg.rescue_progress())
	return res["won"]


## Torn off them, and it lies dead on the floor of the store.
func _flung(mo: VeilMoments, sk: Node3D, body: Node3D) -> void:
	Sfx.bank_at("ss_thrown", sk.global_position, 4.0, 6.0)
	var d: Vector3 = ((world.player.global_position - body.global_position) * Vector3(1, 0, 1)).normalized()
	var land: Vector3 = mo._land(d)
	var a := sk.global_transform
	var t := 0.0
	while t < 0.36:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.36, 1.0)
		sk.global_transform = Transform3D(a.basis, a.origin.lerp(land, k) + Vector3(0, sin(PI * k) * 0.6, 0))
	Sfx.bank_at("ss_ground", land, 4.0, 6.0)
	mo._dead(sk)


# ------------------------------------------------------------------ the door and its boards
func _ml(p: Vector3) -> Vector3:
	return world.market.global_transform * p


## Something throws itself against it: the leaf jumps in its frame, the boards and the view with it.
func _blow(k: float, felt := true) -> void:
	world.phase4._play("impact", _ml(DOOR), lerpf(-6.0, 4.0, clampf(k, 0.0, 1.0)))
	if felt:
		world._shake(world.player.camera, 0.25, 0.03 * k)
	var bd: Node3D = world.phase4.its.get("back_door")
	if bd == null:
		return
	var base: Transform3D = world.phase4._base["back"]
	var tw := bd.create_tween()
	for a in [-2.2 * k, 1.0 * k, 0.0]:
		tw.tween_property(bd, "transform", Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(a)), base.origin), 0.06)
	for b in _up:
		var t0: Vector3 = b.get_meta("home")
		var tb: Tween = b.create_tween()
		tb.tween_property(b, "position", t0 + Vector3(0, 0, -0.02 * k), 0.05)
		tb.tween_property(b, "position", t0, 0.12)


func _leaf(deg: float, secs := 0.0) -> void:
	var bd: Node3D = world.phase4.its.get("back_door")
	if bd == null:
		return
	var base: Transform3D = world.phase4._base["back"]
	var to := Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(deg)), base.origin)
	if secs <= 0.0:
		bd.transform = to
	else:
		bd.create_tween().tween_property(bd, "transform", to, secs)


func _home(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, deg_to_rad([2.5, -3.0, 2.0][i])), Vector3(8.0, [1.5, 1.77, 2.04][i], 17.481))      # (as chapter8.gd nails them)


func _plank(i: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.55, 0.13, 0.035)
	m.mesh = bm
	m.material_override = load("res://THE_VEIL_ASSETS_V2/Materials_Godot/Architecture/M_Arch_WoodPlanksAged.tres")
	m.name = "NightBoard_%d" % i
	world.market.add_child(m)
	m.transform = _home(i)
	m.set_meta("home", m.position)
	return m


## What hangs there is what was put up. From Chapter 9 on the door is the story's own.
func _boards_now() -> void:
	if world.market == null:
		return
	if Game.has_flag("ch7_rested"):
		st()["boards"] = 0
	while _up.size() > boards():
		(_up.pop_back() as Node).queue_free()
	while _up.size() < boards():
		_up.append(_plank(_up.size()))


## One board by hand, while it draws breath: lifted across the leaf, a nail in either end.
func _nail_one() -> void:
	var i := boards()
	var h := VeilHandTask.open(world, _ml(Vector3(8.0, 1.74, 15.95)), _ml(Vector3(8.0, 1.6, 17.4)))
	await h.ready_()
	if auto != "":
		VeilHandTask.auto = "good"
	var b := _plank(i)
	var z := _home(i)
	var a := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(8.0, 1.4, 16.72))
	b.transform = a
	var way := func(k: float) -> Transform3D:
		return Transform3D(a.basis.slerp(z.basis, smoothstep(0.1, 0.9, k)), a.origin.lerp(z.origin, k) + Vector3(0, 0, -0.12 * sin(k * PI)))
	var ok: bool = await h.slide({"point": func(k: float) -> Vector3: return _ml((way.call(k) as Transform3D).origin), "pose": func(k: float): b.transform = way.call(k), "speed": 1.6, "back": 0.5, "reach": 140.0,
		"title": "A BOARD, BEFORE IT COMES BACK", "verb": "GRAB AND LIFT"})
	if ok:
		var left := [2, 2]
		var at := func(k: int) -> Vector3: return _ml(z * Vector3(-0.67 if k == 0 else 0.67, 0.0, -0.03))
		var hit := func(k: int) -> void:
			if left[k] > 0:
				left[k] -= 1
				world.phase4._play("impact", at.call(k), -9.0)
				h.jolt(0.005)
		ok = await h.work({"points": func() -> Array: return [at.call(0), at.call(1)], "hit": hit, "done": func() -> bool: return left[0] <= 0 and left[1] <= 0,
			"next": func() -> int: return 0 if left[0] > 0 else 1, "verb": "CLICK THE NAIL", "title": "NAIL IT DOWN, BOTH ENDS"})
	if ok:
		b.transform = z
		b.set_meta("home", b.position)
		_up.append(b)
		var s := Game.shelter_stock()
		s["boards"] = int(s["boards"]) - 1
		Game.world_state["shelter_stock"] = s
		st()["boards"] = i + 1
	else:
		b.queue_free()
	report["nailed"] = ok
	await h.close()
	world.player.controls_enabled = false


# ------------------------------------------------------------------ the morning after
func morning(rep: Dictionary) -> void:
	if not planned:
		return
	planned = false
	var sv = world.survivors
	var lines: Array = _told.duplicate()
	for n in report.get("before", {}):
		var h: String = sv.health(n)
		if h == String(report["before"][n]):
			continue
		if h == "serious":
			lines.append(("%s was badly hurt in the night" if report.get("hurt", "") == n else "%s is worse: no medicine") % called(n))
		elif h == "injured":
			lines.append("%s was hurt in the night" % called(n))
		elif h == "healthy":
			lines.append("%s is well again" % called(n))
	if _angry != "":
		lines.append("%s won't look at you" % _angry)
		sv.st()["pending_event"] = "sv_hungry_morning_" + _angry
	var s := stock()
	lines.append("Food left: %d    Water left: %d" % [s["food"], s["water"]])
	report["lines"] = lines
	world.hud.location_caption("THE MORNING AFTER\n" + "\n".join(lines), 5.0 + lines.size() * 0.6)
