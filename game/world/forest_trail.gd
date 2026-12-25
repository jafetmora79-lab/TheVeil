extends Node
class_name VeilForestTrail
## THE VEIL - the way through the woods (world.forest): on foot from the dead end south of Main Street to behind the player's house, half as far as by road and no petrol. The story never needs it.
## Where it runs: game/data/forest_trail.json (game/tools/make_trail.py). What stands there: game/prototypes/places/{camp,cabin,tower,trail_bar}.glb (make_places_c.py).
##   the camp      what is left of a night out, and the cashier's name badge
##   the cabin     a house like any other for whoever hunts (hunt.gd: `cabin`): its door shuts, and can be broken; a bed to hide under; what became of the cashier
##   the lookout   from the platform one sees over the mist: what is worth going for is marked on the map. Something comes up the stairs when one goes down
##   the quiet     the birds stop: stand still (or go slowly, bent low) until they start again. Whoever runs is what it goes for. Sarah hears it coming, the others stand still too
##   the trees     a Skitter waits up a trunk by the way (door_ambush.gd, `trees`)
## All of that only on a supply trip (expedition.active()); the way and its places are always there. Tests: trail_test.gd

const DATA := "res://game/data/forest_trail.json"
const NEAR := 16.0                         ## this near the way counts as on it
const GAP := Vector2(44.0, 66.0)          ## between two silences: seconds, and every metre of the way counts for 0.42 more (45 - 80 m at a walk)
const WARNING := [3.6, 2.8, 2.1]           ## seconds from the last bird to the moment it listens (Settings > Scare intensity)
const STILL := 1.5                         ## metres a second: slower than this is still enough
const DECK := 12.0                         ## the platform
const LOOT := [["camp", "canned_food", Vector3(-0.7, 0.7, -2.5)], ["camp", "energy_snack", Vector3(1.4, 0.6, 1.98)], ["cabin", "handgun_ammo", Vector3(2.35, 1.2, 0.95)], ["cabin", "barricade_boards", Vector3(0.55, 0.5, 1.75)],
	["cabin", "canned_food", Vector3(2.1, 1.2, 0.1)], ["cabin", "hunters_note", Vector3(2.0, 1.2, 0.62)], ["cabin", "cashiers_note", Vector3(-2.1, 1.0, -0.75)], ["tower", "water_bottle", Vector3(1.55, 12.7, -0.55)]]

## The cabin, as hunt.gd wants a house.
class Cabin:
	extends Node
	var house: Node3D
	var ok := true
	var loot := {}

var world: Node
var pts: PackedVector2Array
var spots := {}                            ## name -> its node
var at := -1                               ## the point of the way the player is nearest to
var off := INF                             ## metres from it
var cabin: Cabin
var cabin_door: Interactable
var tree: VeilDoorAmbush
var report := {"quiet": 0, "kept": 0, "ran": 0, "climbers": 0, "marked": 0}
static var force := ""                     ## (tests) "quiet": at once; "tree": there is one; "climber"
static var on := true
var _bed: AudioStreamPlayer
var _bed_db := -60.0
var _hushed := false
var _next := 40.0
var _t := 0.0
var _busy := false
var _laid := false
var _last := 0                             ## the point of the way the last look found them at
var _trees: Array = []                     ## [trunk, the nearest point of the way (its number)]
var _tree_at := -99
var _tree_n := 0
var _waits := false                        ## whoever came along stands at the foot of the lookout
var _up_t := 0.0
var _climbed := false
var _loot_day := -1


func setup(w: Node) -> void:
	world = w
	name = "ForestTrail"
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for q in d["points"]:
		pts.append(Vector2(q[0], q[1]))
	await Game.clock.tick
	for k in d["places"]:
		var o: Dictionary = d["places"][k]
		_stand(String(k), Vector2(o["at"][0], o["at"][1]), float(o["yaw"]))
	for i in [8, pts.size() - 15]:                              # a pole across it at both ends: nobody drives in
		var v := pts[i + 1] - pts[i - 1]
		_stand("trail_bar%d" % i, pts[i], atan2(v.x, v.y))
	_cabin()
	_lookout()
	_badge()
	tree = VeilDoorAmbush.new()
	tree.trees = true
	tree.name = "TreeAmbush"
	add_child(tree)
	tree.setup(world)
	_find_trees()
	_bed = AudioStreamPlayer.new()
	_bed.stream = load("res://game/audio/woods_LOOP.wav")
	_bed.volume_db = -60.0
	add_child(_bed)
	_dress()


func _ground(p: Vector2) -> Vector3:
	var a := Vector3(p.x, 3.0, p.y)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a - Vector3(0, 6, 0), 1))
	return hit["position"] if hit else Vector3(p.x, 0.0, p.y)


func _stand(key: String, p: Vector2, yaw: float) -> void:
	var n := VeilPlaces.put(world, "trail_bar" if key.begins_with("trail_bar") else key, Transform3D(Basis(Vector3.UP, yaw), _ground(p)))
	n.name = "Trail_" + key.capitalize().replace(" ", "")
	spots[key] = n


## Whatever happened out here had not happened before the Veil.
func _dress() -> void:
	var after := Game.has_flag("p3_mist")
	for k in ["cabin", "camp"]:
		VeilPlaces.show_part(spots[k], "Blood", after)
	VeilPlaces.show_part(spots["cabin"], "Shutter", not after)


# ------------------------------------------------------------------ the cabin
func _cabin() -> void:
	var c: Node3D = spots["cabin"]
	c.set_meta("veil_house", {"rooms": [{"rect": [-2.8, -2.2, 2.8, 2.2], "floor_y": 0.24}]})
	var leaf := VeilPlaces.part(c, "Door")
	leaf.name = "INT_Door_Front"
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.98, 1.99, 0.07)
	cs.shape = bs
	cs.position = Vector3(0.49, 1.0, 0)
	sb.add_child(cs)
	leaf.add_child(sb)
	cabin_door = Interactable.attach(leaf, {"kind": "hinge", "label": "Door", "open_deg": 98.0, "hinge_axis": Vector3.UP, "state_key": "trail/cabin_door"})
	cabin_door.lock_check = func() -> String: return "" if Game.has_flag("p3_mist") else "Locked. Somebody's hunting cabin."
	cabin_door.add_to_group("veil_door")
	var lid := VeilPlaces.part(c, "Lid")
	Interactable.attach(lid, {"kind": "hinge", "label": "Box", "open_deg": -100.0, "hinge_axis": Vector3.RIGHT, "state_key": "trail/box"})
	var piece := Node3D.new()                                    # the cot: something to get under
	piece.name = "Cot"
	c.add_child(piece)
	piece.position = Vector3(-2.2, 0.24, -1.2)
	VeilHideSpot.add(c, piece, "RES_Bed_Single")
	cabin = Cabin.new()
	cabin.name = "CabinHouse"
	cabin.house = c
	add_child(cabin)


func in_cabin(p: Vector3) -> bool:
	var l: Vector3 = (spots["cabin"] as Node3D).to_local(p)
	return absf(l.x) < 2.9 and absf(l.z) < 2.3 and l.y > -0.5 and l.y < 3.0


# ------------------------------------------------------------------ the lookout
const CORNER := [Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, 1.5), Vector3(1.5, 0, -1.5), Vector3(-1.5, 0, -1.5)]

## Along the stairs, `s` in flights (0 = the foot, 8 = the platform), in the lookout's own frame.
static func stair(s: float) -> Vector3:
	s = clampf(s, 0.0, 8.0)
	var f := mini(int(s), 7)
	var k := s - f
	var a: Vector3 = CORNER[f % 4]
	var b: Vector3 = CORNER[(f + 1) % 4]
	return a.lerp(b, k) + Vector3(0, (f + clampf((k * 3.0 - 0.5) / 2.0, 0.0, 1.0)) * 1.5, 0)


func _lookout() -> void:
	var t: Node3D = spots["tower"]
	var body := StaticBody3D.new()
	body.name = "Stairs"
	t.add_child(body)
	var box := func(xf: Transform3D, size: Vector3) -> void:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.transform = xf
		body.add_child(cs)
	var level := func(c: Vector3, size: Vector3) -> void: box.call(Transform3D(Basis(), c), size)
	for f in 8:
		var a: Vector3 = CORNER[f % 4]
		var b: Vector3 = CORNER[(f + 1) % 4]
		var d := (b - a) / 3.0
		var out := d.cross(Vector3.UP)
		if out.dot(a + b) < 0.0:
			out = -out
		var y0 := f * 1.5
		var p0 := a + d * 0.5 + Vector3(0, y0, 0)
		var p1 := p0 + d * 2.0 + Vector3(0, 1.5, 0)
		var fw := (p1 - p0).normalized()
		var side := Vector3.UP.cross(fw).normalized()
		var bas := Basis(side, fw.cross(side), fw)
		box.call(Transform3D(bas, (p0 + p1) * 0.5 - bas.y * 0.06), Vector3(1.0, 0.12, 2.54))
		for k in [1.0, -1.0]:                                     # rails: upright, along the flight, chest high (exact: nothing stands out over the landings)
			var cs := CollisionShape3D.new()
			var cv := ConvexPolygonShape3D.new()
			var pv := PackedVector3Array()
			for e in [p0, p1]:
				for y in [-0.12, 1.15]:
					for x in [0.5, 0.55]:
						pv.append((e as Vector3) + out * x * k + Vector3(0, y, 0))
			cv.points = pv
			cs.shape = cv
			body.add_child(cs)
		if f < 7:
			var y := y0 + 1.5
			level.call(b + Vector3(0, y - 0.06, 0), Vector3(1.0, 0.12, 1.0))
			level.call(b + Vector3(signf(b.x) * 0.52, y + 0.6, 0), Vector3(0.05, 1.2, 1.04))
			level.call(b + Vector3(0, y + 0.6, signf(b.z) * 0.52), Vector3(1.04, 1.2, 0.05))
	level.call(Vector3(0.5, DECK - 0.06, 0.5), Vector3(3.0, 0.12, 3.0))
	level.call(Vector3(-1.5, DECK - 0.06, 1.5), Vector3(1.0, 0.12, 1.0))
	for r in [[Vector3(2.02, 0, 0.5), Vector3(0.05, 1.3, 3.0)], [Vector3(0.5, 0, -1.02), Vector3(3.0, 1.3, 0.05)], [Vector3(-1.02, 0, 0.0), Vector3(0.05, 1.3, 2.0)], [Vector3(0, 0, 2.02), Vector3(4.0, 1.3, 0.05)],
			[Vector3(-2.02, 0, 1.5), Vector3(0.05, 1.3, 1.0)]]:
		level.call(r[0] + Vector3(0, DECK + 0.65, 0), r[1])


## 0 on the ground .. 1 up on the platform (fog_zones.gd: the mist lies below).
func above() -> float:
	if world == null or not spots.has("tower"):
		return 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var l: Vector3 = (spots["tower"] as Node3D).to_local(cam.global_position)
	return clampf((l.y - 5.0) / 7.0, 0.0, 1.0) if Vector2(l.x, l.z).length() < 4.0 else 0.0


func _tower_tick(dt: float) -> void:
	var t: Node3D = spots["tower"]
	var p: Vector3 = world.player.global_position
	var l := t.to_local(p)
	var up := Vector2(l.x, l.z).length() < 3.4 and l.y > 1.0
	var pe: VeilPeril = world.peril
	if up and not _waits and pe != null and pe.who() != "" and not pe.busy():
		var f = world.survivors.follow
		if f != null and is_instance_valid(f) and f.active:
			_waits = true
			f.stop()
			world.expedition._hint("%s: \"Go on up. I'll keep an eye out down here.\"" % pe.who())
	elif _waits and not up:
		_waits = false
		var f = world.survivors.follow
		if f != null and is_instance_valid(f) and not f.active and not pe.busy():
			f.start()
	if not up:
		_up_t = 0.0
		return
	if l.y > DECK - 0.4:
		_up_t += dt
		Game.set_flag("trail_tower")
		if _up_t > 1.2:
			_look_out()
	elif l.y < DECK - 1.0 and l.y > 6.0 and _up_t > 1.2 and not _climbed and not _busy and _calm() and (force == "climber" or randf() < [0.5, 0.8, 1.0][_scare()]):
		_climbed = true
		_climber(l.y / 1.5)
	elif l.y < DECK - 1.0:
		_climbed = _climbed or l.y < 6.0


## From up here: the nearest things worth going for that nobody has taken yet, on the map from now on.
func _look_out() -> void:
	var ex = world.expedition
	if int(Game.world_state.get("trail_look", -1)) == ex._today():
		return
	Game.world_state["trail_look"] = ex._today()
	var from: Vector3 = (spots["tower"] as Node3D).global_position
	var all: Array = []
	for key in ex.its:
		var it = ex.its[key]
		if String(key).begins_with("exp/cache_") and is_instance_valid(it) and not it.taken and (it as Node3D).is_visible_in_tree():
			all.append([from.distance_to((it as Node3D).global_position), String(key)])
	all.sort()
	var keys: Array = []
	for a in all.slice(0, 4):
		keys.append(a[1])
	Game.world_state["trail_seen"] = keys
	report["marked"] = keys.size()
	Sfx.play("pickup", world.player.global_position, -8.0, 1.2)
	ex._hint("You can see over the mist from up here. What's worth going for is on the map now." if not keys.is_empty() else "You can see over the mist from up here. Nothing left out there that you haven't had.")


## Leads for the map (expedition.car_leads).
func leads() -> Array:
	var out: Array = []
	var i := 0
	for key in Game.world_state.get("trail_seen", []):
		var it = world.expedition.its.get(key)
		i += 1
		if it != null and is_instance_valid(it) and not it.taken:
			out.append(["part:seen_%d" % i, "SEEN FROM THE LOOKOUT", (it as Node3D).global_position])
	return out


## On the way down: it comes up the stairs. One hears it below, then it is round the corner.
func _climber(s0: float) -> void:
	_busy = true
	report["climbers"] += 1
	var t: Node3D = spots["tower"]
	var m := VeilMoments.of(world)
	var s := maxf(s0 - 4.6, 0.0)
	var n: Node3D = m._make(Transform3D(t.global_basis, t.to_global(stair(s))))
	report["climber_unseen"] = not _sees(n.global_position + Vector3(0, 0.4, 0))
	n.set_meta("mist", 0.0)
	Sfx.bank_at("sk_stalk", n.global_position, 4.0, 9.0)
	var sound := 0.7
	while is_instance_valid(n):
		await Game.clock.tick
		var dt := get_physics_process_delta_time()
		var p: Vector3 = world.player.global_position
		var l := t.to_local(p)
		if world.player.health <= 0.0 or Vector2(l.x, l.z).length() > 6.0 or l.y < 0.5:      # (gone: it goes after them on the ground)
			break
		if world.player_held():
			continue
		var want := clampf(l.y / 1.5, 0.0, 8.0)
		s = move_toward(s, want, dt * 1.05)
		var here := t.to_global(stair(s))
		var d := t.global_basis * (stair(s + 0.08 * signf(want - s + 0.001)) - stair(s))
		n.global_position = here
		if d.length() > 0.01 and n.global_position.distance_to(p) > 1.5:
			n.global_basis = Basis.looking_at(-d.normalized(), Vector3.UP).scaled(n.global_basis.get_scale())
		VeilCreatureLook.skitter_anim(n, "scuttle", 3.4)
		sound -= dt
		if sound <= 0.0:
			sound = randf_range(1.0, 1.7)
			Sfx.bank_at("sk_stalk", here, 3.0, 9.0)
		if n.global_position.distance_to(p) < 2.3:
			m.hold(true)
			Sfx.jumpscare("skitter")
			await m.on_you(n)
			if world.player.health > 0.0:
				m.hold(false)
			_busy = false
			return
	if is_instance_valid(n):
		_loose(n)
	_busy = false


## What was part of a scene goes on as a hunter that knows where the player is.
func _loose(n: Node3D) -> void:
	var ex = world.expedition
	if ex.active() and world.player.health > 0.0:
		var to := _ground(Vector2(n.global_position.x, n.global_position.z)) if n.global_position.y < 2.0 else n.global_position
		var ai: Node = ex.make_hunter("skitter", to, [to], 70.0)
		if ai != null:
			ai.body.set_meta("mist", 0.0)
			ai.mind = ex.hunt
			ex.creatures.append({"node": ai.body, "ai": ai, "kind": "skitter", "role": "hunter", "exit": to, "born_el": float(ex.st().get("elapsed", 0.0)), "born": Game.play_time, "ref": to, "ref_t": 0.0})
			ai.told(world.player.global_position, true)
			n.queue_free()
			return
	VeilCreatureLook.leave(n)


# ------------------------------------------------------------------ the camp
func _badge() -> void:
	var c: Node3D = spots["camp"]
	var b := VeilPlaces.part(c, "Badge")
	if b == null:
		return
	b.visible = false
	var it := Interactable.attach(b, {"kind": "custom", "label": "Name Badge", "prompt_text": "[E] Look at the Name Badge"})
	((it.get_child(0) as CollisionShape3D).shape as BoxShape3D).size = Vector3(0.5, 0.35, 0.5)
	it.collision_layer = 0
	it.used.connect(func(_by):
		Game.set_flag("trail_badge")
		Dialogue.say("trail_badge", false, true))


func _lay() -> void:
	_laid = true
	var ex = world.expedition
	_dress()
	var b := VeilPlaces.part(spots["camp"], "Badge")
	if b != null:
		b.visible = true
		(b.get_node("Interact") as Interactable).collision_layer = 8
	for i in LOOT.size():
		var l: Array = LOOT[i]
		var key := "exp/trail_%s_%s" % [l[0], l[1]]
		var info: Dictionary = Game.item_info(String(l[1]))
		if ex.its.has(key) or info.is_empty():
			continue
		var p: Vector3 = (spots[l[0]] as Node3D).to_global(l[2])
		ex._cache({"pos": [p.x, p.y, p.z]}, key, String(l[1]), "", "", 1.0)
	var key := "exp/trail_box"                                    # what lies in the box needs its lid open
	if not ex.its.has(key):
		var p: Vector3 = (spots["cabin"] as Node3D).to_global(Vector3(-2.2, 0.3, 0.36))
		ex._cache({"pos": [p.x, p.y, p.z]}, key, "painkillers", "", "", 1.0)
		var it: Interactable = ex.its.get(key)
		if it != null and not it.taken:
			it.container = VeilPlaces.part(spots["cabin"], "Lid").get_node("Interact")
			for i in 4:
				await Game.clock.tick
			if is_instance_valid(it) and not it.taken:
				(it.get_parent() as Node3D).global_position = p
				it._base = (it.get_parent() as Node3D).transform


# ------------------------------------------------------------------ where the player is
func trip() -> bool:
	return on and world.expedition != null and world.expedition.active()


func _scare() -> int:
	return clampi(int(Game.settings.get("scare", 1)), 0, 2)


func _where() -> void:
	var p := Vector2(world.player.global_position.x, world.player.global_position.z)
	off = INF
	for i in pts.size():
		var d := p.distance_squared_to(pts[i])
		if d < off:
			off = d
			at = i
	off = sqrt(off)


## How deep in the woods: 0 at either end .. 1.
func depth() -> float:
	return clampf(minf(at, pts.size() - 1 - at) * 3.0 / 45.0, 0.0, 1.0) * clampf((45.0 - off) / 20.0, 0.0, 1.0)


func _process(delta: float) -> void:
	if world == null or world.player == null or _bed == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		_where()
		_tick()
	var want := -60.0
	if not _hushed and depth() > 0.0 and not world.in_car and world.player.global_position.y > -3.0:
		want = lerpf(-34.0, -13.0, depth()) - (7.0 if in_cabin(world.player.global_position) else 0.0)
	_bed_db = move_toward(_bed_db, want, delta * (40.0 if _hushed else 14.0))
	if _bed_db > -55.0 and not _bed.playing:
		_bed.play(randf() * 8.0)
	elif _bed_db <= -59.0 and _bed.playing:
		_bed.stop()
	_bed.volume_db = _bed_db


func _tick() -> void:
	if not trip():
		_climbed = false
		_tree_n = 0
		_tree_at = -99
		_waits = false
		return
	if not _laid or _loot_day != world.expedition._today():
		_loot_day = world.expedition._today()
		_lay()
	if world.in_car or world.player_held():
		return
	if off < 5.0 and at > 9 and at < pts.size() - 16 and not Game.has_flag("trail_found"):
		Game.set_flag("trail_found")
		world.expedition._hint("A path through the woods. It's on your map now. Keep to it: further in, the mist takes whoever it likes.")
	for k in ["camp", "cabin"]:
		if (spots[k] as Node3D).global_position.distance_to(world.player.global_position) < 7.0:
			Game.set_flag("trail_" + String(k))
	if not Game.has_flag("trail_told") and not Game.has_flag("trail_found") and VeilWho.here(["Marcus"]) and not world.in_talk() and _calm() and world.expedition.shelter_safe(world.player.global_position):
		Game.set_flag("trail_told")                                # (called after them from the doors, the first time out)
		Dialogue.say("trail_told", false, true)
	if in_cabin(world.player.global_position) and not Game.has_flag("trail_inside") and not world.in_talk() and _calm():
		Game.set_flag("trail_inside")
		Dialogue.say("trail_cabin", false, true)
	_tower_tick(0.2)
	_tree_tick()
	if off > NEAR or at < 12 or at > pts.size() - 14 or _busy:
		return
	for k in ["camp", "cabin", "tower"]:                            # (a place is something by itself)
		if (spots[k] as Node3D).global_position.distance_to(world.player.global_position) < 15.0:
			return
	var gone := maxf(absf(at - _last) * 3.0, 0.0)                    # by the metres walked more than by the clock: no 90 m with nothing in them
	_last = at
	_next -= (0.2 + minf(gone, 6.0) * 0.42) * (1.0 if world.fear == null else world.fear.often())
	if (_next <= 0.0 or force == "quiet") and _calm() and not in_cabin(world.player.global_position) and world.player.global_position.y < 1.5:
		_quiet()


func _calm() -> bool:
	for c in world.expedition.creatures:
		var ai = c.get("ai")
		if ai != null and is_instance_valid(ai) and String(ai.state) in ["CHASE", "SEARCH"]:
			return false
	if world.peril != null and world.peril.busy():
		return false
	return world.player.controls_enabled and not world.in_talk() and not world.player.get("hiding") and not (tree != null and tree._busy)


# ------------------------------------------------------------------ the quiet
func _quiet() -> void:
	_busy = true
	force = "" if force == "quiet" else force
	report["quiet"] += 1
	var ex = world.expedition
	var sarah: bool = world.trips != null and world.trips.companion() == "Sarah" and world.trips._near(12.0)
	if sarah:
		ex._hint("Sarah: \"Wait. Listen to the birds... Now. Stand still. Stand still!\"")
		await get_tree().create_timer(2.6, false).timeout
	_hushed = true
	Sfx.hush(12.0)
	var told := int(Game.world_state.get("trail_quiet", 0))
	Game.world_state["trail_quiet"] = told + 1
	await get_tree().create_timer(1.0, false).timeout
	if told < 2 and not sarah:
		ex._hint("The birds have stopped. Stand still until they start again.")
	if world.peril != null:
		world.peril.freeze(true)
	await get_tree().create_timer(WARNING[_scare()] - 1.0, false).timeout
	# it goes by, somewhere behind the trees: what moves is what it finds
	var long := randf_range(5.0, 7.5)
	var t := 0.0
	var ran := 0.0
	var a := randf() * TAU
	var way := 1.0 if randf() < 0.5 else -1.0
	var step := 0.2
	while t < long:
		await Game.clock.tick
		var dt := get_physics_process_delta_time()
		if not trip() or world.in_car or world.player.health <= 0.0:
			break
		if world.player_held():
			continue
		t += dt
		step -= dt
		if step <= 0.0:                                            # heavy, slow, round them
			step = randf_range(1.2, 1.7)
			a += way * 0.7
			Sfx.bank_at("sk_stalk", world.player.global_position + Vector3(cos(a), 0.05, sin(a)) * lerpf(15.0, 8.0, sin(PI * t / long)), 1.0, 8.0)
		var v: Vector3 = world.player.velocity
		ran = ran + dt if Vector2(v.x, v.z).length() > STILL else maxf(ran - dt, 0.0)
		if ran > 0.28:
			break
	if ran > 0.28 and trip() and world.player.health > 0.0 and world.player.controls_enabled:
		report["ran"] += 1
		var m := VeilMoments.of(world)
		var n := _from_the_trees(m)
		m.hold(true)
		if n != null:
			await m.charge(n)
		else:
			await m.on_you()
		if world.player.health > 0.0:
			m.hold(false)
	else:
		report["kept"] += 1
		await get_tree().create_timer(1.2, false).timeout
	_hushed = false
	if world.peril != null:
		world.peril.freeze(false)
	_next = randf_range(GAP.x, GAP.y)
	_busy = false


## A clear run at the player from 9 to 14 m off, out of their sight; null: there is none.
func _from_the_trees(m: Node) -> Node3D:
	var p: Vector3 = world.player.global_position
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var a0 := randf() * TAU
	for i in 24:
		var a := a0 + TAU * i / 24.0
		var g := _ground(Vector2(p.x + cos(a) * 12.0, p.z + sin(a) * 12.0))
		if absf(g.y - p.y) > 1.0 or _sees(g + Vector3(0, 0.5, 0)):
			continue
		var side := Vector3(-sin(a), 0, cos(a)) * 0.4
		if [side, -side].all(func(o): return space.intersect_ray(PhysicsRayQueryParameters3D.create(g + o + Vector3(0, 0.6, 0), p + o + Vector3(0, 0.6, 0), 1, [world.player.get_rid()])).is_empty()):
			var n: Node3D = m._make(Transform3D(Basis(Vector3.UP, atan2(p.x - g.x, p.z - g.z)), g))
			n.set_meta("mist", 0.0)
			return n
	return null


func _sees(c: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(c) and world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, c, 1, [world.player.get_rid()])).is_empty()


# ------------------------------------------------------------------ up a tree
func _find_trees() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/world/scatter.json"))
	for t in d["items"]:
		if not String(t[0]) in ["VG_Tree_Pine", "VG_Tree_DeciduousLarge", "VG_Tree_Dead"]:
			continue
		var c := Vector2(t[1], t[2])
		var best := INF
		var bi := -1
		for i in range(0, pts.size(), 2):
			var k := c.distance_squared_to(pts[i])
			if k < best:
				best = k
				bi = i
		if best > 2.4 * 2.4 and best < 4.4 * 4.4 and bi > 14 and bi < pts.size() - 18:
			_trees.append([c, bi])


func _tree_tick() -> void:
	if tree.node != null or _busy or off > NEAR or absi(at - _tree_at) < 24 or _tree_n >= (3 if world.trips.late() else 2):
		return
	if force != "tree" and (world.expedition.level() < 1 or not _calm()):
		return
	_tree_at = at                                                  # (once every 70 m it is thought about)
	if force != "tree" and randf() > [0.25, 0.5, 0.75][_scare()]:
		return
	var far: Array = _trees.filter(func(q): return absi(int(q[1]) - at) >= 9 and absi(int(q[1]) - at) <= 17)
	far.shuffle()
	for q in far:
		var way: Vector2 = pts[q[1]]
		var o2: Vector2 = (way - (q[0] as Vector2)).normalized()
		var o := Vector3(o2.x, 0, o2.y)
		var g := _ground(q[0] as Vector2 + o2 * 0.9)
		var up := g + Vector3(0, 3.0, 0) - o * 0.62
		if _sees(up):
			continue
		_tree_n += 1
		_next = maxf(_next, 24.0)
		tree.hang(Transform3D(Basis(o.cross(Vector3.DOWN), o, Vector3.DOWN), up), Vector3(way.x, g.y, way.y), g)
		return


## Named on the map once somebody has been there.
func found() -> Array:
	var out: Array = []
	if Game.has_flag("trail_told") or Game.has_flag("trail_found"):
		out.append(["Path into the Woods", pts[0]])
	for k in [["camp", "Old Camp"], ["cabin", "Hunting Cabin"], ["tower", "Lookout"]]:
		if Game.has_flag("trail_" + String(k[0])) and spots.has(k[0]):
			var n: Node3D = spots[k[0]]
			out.append([k[1], Vector2(n.global_position.x, n.global_position.z)])
	return out


## Drawn on both maps once it has been found: the points of every other dash.
func dashes() -> Array:
	var out: Array = []
	if Game.has_flag("trail_found"):
		for i in range(0, pts.size() - 1, 3):
			out.append([pts[i], pts[mini(i + 2, pts.size() - 1)].lerp(pts[i + 1], 0.4)])
	return out
