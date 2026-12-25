extends Node
class_name VeilLivingTown
## THE VEIL - Greyhaven before and as the Veil arrives: a few people and cars, then panic, then five one-time
## scripted horror moments. Waypoints and tweens only - no traffic or crowd simulation.
##   before the Veil: Frank on the shop sidewalk, Joan at the gas station, a police officer at the corner, two
##     anonymous civilians by the storefronts (max 5 people); 3 cars on the main street (one at a time per lane)
##   the Veil (p3_mist): routines stop, people turn scared, flee into buildings or the fog over ~20 s; traffic ends
##   events (flags lt_*_done, saved; never twice; one at a time; never during a story scene):
##     frank  - Colossus reveal over: Frank runs past, a Skitter leaps from behind a car, pins him, drags him off
##     crash  - right after: a car races off, a second swerves into the roadside and stops; the driver runs
##     police - the run to the supermarket: the officer waves two cars through, a distant sound, he runs with
##              a civilian into the mist
##     joan   - post-Veil, near the gas station: door slam, Joan runs to the trees, a Hound after her, a scream
##     window - on a supply run, by a two-storey house: someone at an upstairs window, the light dies, a thump
## The scripted creatures are not the threat director's: they never hunt, and the director waits while one plays.

const FRANK := "res://THE_VEIL_ASSETS_V2/06_Characters/Commercial_NPCs/CHR_Frank.glb"
const CASHIER := "res://THE_VEIL_ASSETS_V2/06_Characters/Commercial_NPCs/CHR_Cashier.glb"
const POLICE := "res://THE_VEIL_ASSETS_V2/06_Characters/Police/CHR_Police_Officer.glb"
const FACES := "res://THE_VEIL_ASSETS_V2/06_Characters/Facial/Faces/"
const CARS := ["res://THE_VEIL_ASSETS_V2/05_Vehicles/Traffic_Variants/VEH_Sedan_Traffic_Beige.glb",
	"res://THE_VEIL_ASSETS_V2/05_Vehicles/Traffic_Variants/VEH_Sedan_Traffic_Green.glb"]
const SKITTER := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const HOUND := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const ACTIVE_RANGE := 110.0               ## people and cars only move while the player is this close to town
const MAIN_X := Vector2(-110.0, 200.0)    ## the main street's extent (x) used by traffic
const EAST_LANE := 1.8                    ## right-hand traffic: heading +x you drive on the +z side of the centre
const WEST_LANE := -1.8

var world: Node
var people := {}                          ## name -> {"body", "anim", "route", "i", "wait"}
var cars: Array = []                      ## {"node", "path", "s", "speed", "lane", "rest"}
var road_z := 0.0                         ## main street centre line (z), found on the real road surfaces
var report := {"people": 0, "cars_spawned": 0, "events": []}
var _busy := ""                           ## the event playing now ("" = none)
var _car_t := 2.0
var _panic_t := -1.0
var _event_t := 0.0
var _frank_ready_t := -1.0


func setup(w: Node) -> void:
	world = w
	road_z = _find_road_z(14.0)
	if not Game.has_flag("p3_mist"):
		_spawn_people()
	else:
		_restore_after_veil()


# ------------------------------------------------------------------ helpers
func _space() -> PhysicsDirectSpaceState3D:
	return world.get_world_3d().direct_space_state


func _ground(p: Vector3) -> Vector3:
	var h := _space().intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p - Vector3.UP * 6.0, 1, [world.player.get_rid()]))
	return (h["position"] as Vector3) if h else p


func _on_road(p: Vector3) -> bool:
	var h := _space().intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p - Vector3.UP * 3.0, 1, [world.player.get_rid()]))
	if h.is_empty():
		return false
	var n := String((h["collider"] as Node).name)
	return n.begins_with("RD_") and not n.contains("Parking") and not n.contains("Alley") and not n.contains("Lot")


## The main street's centre (z) at `x`: the middle of the road surface between the shop row and the supermarket.
func _find_road_z(x: float) -> float:
	var hits: Array = []
	var z := 6.0
	while z > -26.0:
		if _on_road(Vector3(x, 0.2, z)):
			hits.append(z)
		z -= 0.5
	if hits.is_empty():
		return -4.0
	report["road_span"] = [hits.min(), hits.max()]
	return (float(hits.min()) + float(hits.max())) * 0.5


func _seen(p: Vector3, margin := 1.0) -> bool:
	var cam := world.get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(p + Vector3.UP * margin) and cam.global_position.distance_to(p) < 70.0


func _player_near(p: Vector3, d: float) -> bool:
	return focus().distance_to(p) < d


## Where the player is: the car while driving or seated in it (their body is left where they got in), else the body.
var focus_override := Vector3.INF             ## (the intro cinematic: the town lives round its camera)


func focus() -> Vector3:
	if focus_override.is_finite():
		return focus_override
	return world.sedan.global_position if world.in_car and world.sedan else world.player.global_position


func _story_busy() -> bool:
	return world.get("_encounter_running") == true or world.get("conversing") == true or world.get("_cine") != null \
		or _struggling() or not world.player.visible and not world.in_car


## A struggle actually under way (the controller node itself stays in the world once made).
func _struggling() -> bool:
	var s := world.get_node_or_null("Struggle")
	return s != null and s.get("active") == true


func _say(id: String) -> void:
	if Dialogue.data.has(id):
		Dialogue.say(id, false, false)


func _snd(id: String, at: Vector3, db := 0.0) -> AudioStreamPlayer3D:
	if Sfx.bank(id):
		return Sfx.bank_at(id, at, db, 10.0)
	return Sfx.play(id, at, db)


## A looping sound (a *_LOOP / *_loop file) is stopped by the scene that started it - never left playing.
func _stop(p) -> void:
	if p != null and is_instance_valid(p):
		(p as AudioStreamPlayer3D).stop()
		(p as AudioStreamPlayer3D).queue_free()


func _anim(n: Node) -> AnimationPlayer:
	return n.find_child("AnimationPlayer", true, false) as AnimationPlayer


func _clip(n: Node, clip: String, speed := 1.0) -> void:
	var ap := _anim(n)
	if ap and ap.has_animation(clip):
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip, 0.15, speed)


## A small variation on a reused model, so nobody reads as a second Frank or a second cashier: its clothes, hair and
## badge recoloured (skin and face untouched) and a slightly different height. One look per index, never repeated.
const LOOKS := [
	{"Top": Color(0.55, 0.62, 0.95), "Shirt": Color(0.9, 0.9, 0.95), "Pants": Color(0.45, 0.45, 0.5), "Hair": Color(0.55, 0.42, 0.3), "Badge": Color(0.55, 0.62, 0.95), "h": 1.03},
	{"Top": Color(0.62, 0.8, 0.6), "Shirt": Color(0.95, 0.9, 0.75), "Pants": Color(0.42, 0.42, 0.6), "Hair": Color(0.45, 0.45, 0.45), "Badge": Color(0.62, 0.8, 0.6), "Gear": Color(0.5, 0.5, 0.5), "h": 0.97},
	{"Top": Color(0.95, 0.62, 0.6), "Shirt": Color(0.95, 0.85, 0.85), "Pants": Color(0.35, 0.33, 0.4), "Hair": Color(0.75, 0.55, 0.35), "Badge": Color(0.95, 0.62, 0.6), "h": 0.98},
	{"Top": Color(0.8, 0.7, 0.5), "Shirt": Color(0.8, 0.85, 0.95), "Pants": Color(0.3, 0.32, 0.38), "Hair": Color(0.3, 0.25, 0.22), "Badge": Color(0.8, 0.7, 0.5), "Gear": Color(0.35, 0.35, 0.35), "h": 1.02},
	{"Top": Color(0.5, 0.75, 0.85), "Shirt": Color(0.95, 0.95, 0.85), "Pants": Color(0.55, 0.48, 0.4), "Hair": Color(0.6, 0.6, 0.6), "Badge": Color(0.5, 0.75, 0.85), "h": 0.96},
	{"Top": Color(0.85, 0.55, 0.85), "Shirt": Color(0.9, 0.9, 0.9), "Pants": Color(0.4, 0.4, 0.45), "Hair": Color(0.25, 0.22, 0.2), "Badge": Color(0.85, 0.55, 0.85), "Gear": Color(0.45, 0.4, 0.35), "h": 1.04},
	{"Top": Color(0.7, 0.7, 0.72), "Shirt": Color(0.75, 0.85, 0.75), "Pants": Color(0.5, 0.45, 0.38), "Hair": Color(0.65, 0.5, 0.35), "Badge": Color(0.7, 0.7, 0.72), "h": 0.99},
	{"Top": Color(0.9, 0.8, 0.55), "Shirt": Color(0.95, 0.9, 0.9), "Pants": Color(0.3, 0.35, 0.45), "Hair": Color(0.4, 0.3, 0.25), "Badge": Color(0.9, 0.8, 0.55), "Gear": Color(0.5, 0.45, 0.4), "h": 1.01},
]
const LOOK_OF := {"Civilian_A": 0, "Civilian_B": 1, "Joan": 2, "Res_Walker": 3, "Res_Neighbour": 4, "Res_Driveway": 5, "LT_Driver": 6}
var _look_i := 6                          ## drivers take the remaining looks in turn


func _vary(n: Node, idx := -1) -> void:
	if idx < 0:
		idx = _look_i
		_look_i = 6 + (_look_i - 5) % 2       # (drivers: 6, 7, 6, 7 ...)
	var look: Dictionary = LOOKS[idx % LOOKS.size()]
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for s in m.mesh.get_surface_count():
			var src := m.get_active_material(s) as StandardMaterial3D
			if src == null:
				continue
			var nm := src.resource_name
			var part := nm.get_slice("_", nm.count("_"))       # "Frank_Top" -> "Top", "Police_Officer_Hair" -> "Hair"
			if part == "TopCuff":
				part = "Top"
			elif part == "PantsHem":
				part = "Pants"
			if look.has(part):
				var d := src.duplicate() as StandardMaterial3D
				d.albedo_color = src.albedo_color * (look[part] as Color)
				m.set_surface_override_material(s, d)
	var model := n.get_child(0) as Node3D
	if model:
		model.scale = Vector3.ONE * float(look["h"])


# ------------------------------------------------------------------ people
func _person(nm: String, model: String, face: String, at: Vector3, tint := Color.WHITE) -> Node3D:
	var body: Node3D = world._spawn_npc(load(model), load(FACES + face), world, _ground(at), 0.0, nm)
	if tint != Color.WHITE:
		_vary(body, LOOK_OF.get(nm, -1))             # (a reused model: its own fixed look)
	var a = world.animators[nm]
	people[nm] = {"body": body, "anim": a, "route": [], "i": 0, "wait": 0.0, "state": "routine", "talk_t": 0.0}
	report["people"] = people.size()
	var it := Interactable.attach(body, {"kind": "custom", "label": nm, "prompt_text": ""})
	it.used.connect(func(_b): _talk(nm))
	people[nm]["it"] = it
	return body


## Every house's footprint (the protagonist's home first), grown a little: no townsperson stands or walks in one.
## (Roofs have no collision, so "under a roof" alone let a spot inside the home pass for outdoors.)
var _house_rects: Array = []


func house_rects() -> Array:
	if _house_rects.is_empty():
		var nodes: Array = []
		var h = world.get("home")
		if h is Node3D:
			nodes.append(h)
		var hn := world.get_node_or_null("Residential/Houses")
		if hn:
			nodes.append_array(hn.get_children())
		for n in nodes:
			if not (n is Node3D) or not (n as Node3D).visible:
				continue
			var a: AABB = (n as Node3D).global_transform * Interactable.aabb_of(n as Node3D)
			if a.size.x > 3.0 and a.size.z > 3.0 and a.size.x < 40.0 and a.size.z < 40.0:
				_house_rects.append(Rect2(a.position.x, a.position.z, a.size.x, a.size.z).grow(0.6))
	return _house_rects


func in_house(p: Vector3) -> bool:
	var v := Vector2(p.x, p.z)
	return house_rects().any(func(r): return (r as Rect2).has_point(v))


## A straight walk from a to b that would cut through a house (sampled every half metre).
func _through_house(a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.5))
	for i in n + 1:
		if in_house(a.lerp(b, float(i) / n)):
			return true
	return false


## The nearest spot to `p` a person can stand on: not on the road, nothing solid there (a parked car, a bin, a
## wall), never inside a house. Tries the spot itself, then rings round it out to 2.5 m. INF = none.
func safe_point(p: Vector3, outdoors_only := false) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.5
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [world.player.get_rid()]
	for r in [0.0, 0.6, 1.2, 1.8, 2.5]:
		for k in (1 if r == 0.0 else 8):
			var a := TAU * k / 8.0
			var c: Vector3 = _ground(p + Vector3(cos(a), 0, sin(a)) * r)
			if _on_road(c) or in_house(c):
				continue
			if outdoors_only and world.has_method("point_outdoors") and not world.point_outdoors(c, 0.8):
				continue                                 # (review note #22b: people moved out of a shot were put behind the camera: inside the shop)
			q.transform = Transform3D(Basis(), c + Vector3.UP * 0.95)
			var clear := true
			for h in _space().intersect_shape(q, 4):
				if not (h["collider"] is VeilSurvivorBody):
					clear = false
			if clear:
				return c
	return Vector3.INF


## Off along a route leg: round anything in the way (the world's collision-checked route, the player's car
## included), never through it; if there is no way, they wait and try the other end later.
func _walk_leg(p: Dictionary, to: Vector3, speed: float) -> bool:
	var body: Node3D = p["body"]
	var goal := safe_point(to)
	if not goal.is_finite():
		return false
	var path: Array = world.npc_route(world, body.global_position, goal, body as VeilSurvivorBody, false)
	if path.is_empty():
		if not _segment_clear(body.global_position, goal):
			return false
		path = [goal]
	var from: Vector3 = body.global_position
	for wp in path:
		if _through_house(from, wp):
			return false                                # never through a house (doors, the home): they stay put
		from = wp
	p["anim"].walk_to(path, speed)
	return true


func _segment_clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	q.shape = s
	q.collision_mask = 1
	q.exclude = [world.player.get_rid()]
	q.transform = Transform3D(Basis(), a + Vector3.UP * 0.9)
	q.motion = b - a
	var r := _space().cast_motion(q)
	return r.size() > 0 and r[0] >= 0.999


## [E] Talk: a line, a look at the player, a pause in their walk. Never while fleeing or in a scene.
func can_talk(nm: String) -> bool:
	var p: Dictionary = people.get(nm, {})
	if p.is_empty() or not is_instance_valid(p["body"]) or not p["body"].visible:
		return false
	if _busy != "" or _story_busy() or Dialogue.is_busy():
		return false
	return String(p["state"]) in ["routine", "stay", "freeze"]


func _talk(nm: String) -> void:
	if not can_talk(nm):
		return
	var p: Dictionary = people[nm]
	var veil := Game.has_flag("p3_mist")
	var key := String(nm).to_lower()
	var phase := "post" if veil else "pre"
	var n := int(p.get("talk_n", 0))                  # three lines of their own, one after the other (then round again)
	p["talk_n"] = n + 1
	var id := "lt_talk_%s_%s_%d" % [key, phase, n % 3 + 1]
	if not Dialogue.data.has(id):                       # (no lines of their own for this moment: the older single line)
		var old_key := "resident" if key.begins_with("res_") else ("civilian" if key.begins_with("civilian") else key)
		id = "lt_talk_%s_%s" % [old_key, phase]
		if not Dialogue.data.has(id):
			id = "lt_talk_civilian_%s" % phase
	p["anim"].walk_to([], 0.0)
	p["anim"].face_towards(world.player.global_position)
	p["wait"] = 4.0
	if world.has_method("converse_extern"):
		world.converse_extern([id], nm, p["anim"])        # the gaze and the small zoom, like every conversation
	else:
		Dialogue.say(id, false, true)
	report["talks"] = int(report.get("talks", 0)) + 1


func _update_prompts() -> void:
	for nm in people:
		var p: Dictionary = people[nm]
		if not p.has("it") or not is_instance_valid(p["it"]):
			continue
		var on := can_talk(nm)
		(p["it"] as Interactable).prompt_text = "[E] Talk" if on else ""
		(p["it"] as Interactable).collision_layer = 8 if on else 0


func _spawn_people() -> void:
	var sw := 5.4                                   # the shop-row sidewalk (z), between the doors and the kerb
	if not VeilMeshyNpcs.enabled():                 # (`-- old_npcs`: Frank has no new model, so he is not in the town any more: the owner, 2026-12-23)
		_person("Frank", FRANK, "T_Face_Frank.png", Vector3(8.0, 0.2, sw))
		people["Frank"]["route"] = [Vector3(8.0, 0.2, sw), Vector3(21.0, 0.2, sw)]
	_person("Civilian_A", CASHIER, "T_Face_Cashier.png", Vector3(30.0, 0.2, sw), Color(0.9, 0.9, 0.9))
	people["Civilian_A"]["route"] = [Vector3(30.0, 0.2, sw), Vector3(48.0, 0.2, sw)]
	# the woman who used to pace the car park is shopping inside the supermarket: she browses the aisles (market-local; measured with a sphere sweep of the shop floor: the racks run north-south in pairs, the aisles between them are 1 m wide at x -4 and x 2, the free cross-aisles are z 7-7.5 at the front and z 12.5-13 at the back, the back wall's fridges start at z 13.5)
	var mk := world.get("market") as Node3D
	var shop: Array = [Vector3(24.0, 0.2, -25.4), Vector3(29.0, 0.2, -25.4)] if mk == null else [
		mk.to_global(Vector3(-8.0, 0.04, 7.0)), mk.to_global(Vector3(-2.5, 0.04, 7.0)), mk.to_global(Vector3(-2.5, 0.04, 10.3)), mk.to_global(Vector3(-2.5, 0.04, 7.0)),
		mk.to_global(Vector3(3.5, 0.04, 7.0)), mk.to_global(Vector3(3.5, 0.04, 10.3)), mk.to_global(Vector3(3.5, 0.04, 7.0)),
		mk.to_global(Vector3(9.5, 0.04, 7.0)), mk.to_global(Vector3(9.5, 0.04, 10.3)), mk.to_global(Vector3(9.5, 0.04, 7.0)), mk.to_global(Vector3(13.0, 0.04, 7.0))]
	if mk != null:                                   # the shopper stands in the first aisle, facing the shelf: she has her eye on something (review note #17)
		shop = [mk.to_global(Vector3(2.0, 0.04, 9.5))]
	_person("Civilian_B", FRANK, "T_Face_Frank.png", shop[0], Color(0.85, 0.75, 0.7))
	people["Civilian_B"]["route"] = shop
	if mk != null:
		people["Civilian_B"]["browse"] = mk.to_global(Vector3(3.4, 1.2, 9.5))
	_person("Officer", POLICE, "T_Face_Police_Officer.png", Vector3(60.0, 0.2, sw))
	people["Officer"]["route"] = []                # (stands at the corner, watching the traffic: now only once the Colossus scene stages him, review note #9)
	(people["Officer"]["body"] as Node3D).visible = false
	_person("Joan", CASHIER, "T_Face_Cashier.png", Vector3(147.0, 0.2, -24.5), Color(1.0, 0.85, 0.85))
	people["Joan"]["route"] = [Vector3(147.0, 0.2, -24.5), Vector3(152.0, 0.2, -24.8)]
	for k in people:
		var b: Node3D = people[k]["body"]
		var sp := safe_point(b.global_position)
		b.global_position = sp if sp.is_finite() else _ground(b.global_position)
		var safe: Array = []
		for wp in people[k]["route"]:
			var s := safe_point(wp)
			if s.is_finite():
				safe.append(s)
		people[k]["route"] = safe
	_spawn_neighbours()


## Near the protagonist's home (the opening street): three neighbours on short routes, found on the real ground
## (outdoors, off the road, nothing solid there).
func _spawn_neighbours() -> void:
	var home_n := world.get_node_or_null("Trigger_LeftHouse") as Node3D
	if home_n == null:
		return
	var home := home_n.global_position
	var spots: Array = []
	for i in 48:
		var a := TAU * i / 48.0
		for r in [7.0, 11.0, 15.0, 19.0]:
			var c: Vector3 = home + Vector3(cos(a), 0, sin(a)) * r
			var g := _ground(c)
			if absf(g.y - home.y) > 1.2:
				continue
			if not _space().intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3.UP, g + Vector3.UP * 12.0, 1)).is_empty():
				continue
			var s := safe_point(g)
			if s.is_finite() and s.distance_to(world.player.global_position) < 3.0:
				continue                            # never on the player's own start spot
			if s.is_finite() and s.distance_to(g) < 0.3 and not [Vector3(1.5, 0, 0), Vector3(-1.5, 0, 0), Vector3(0, 0, 1.5), Vector3(0, 0, -1.5)].any(func(o): return _on_road(s + o)):
				spots.append(s)                     # (a clear metre and a half from any kerb)
	report["home_spots"] = spots.size()
	if spots.size() < 4:
		return
	spots.shuffle()
	var used: Array = []
	var pick := func(near: Vector3, dmin: float, dmax: float) -> Vector3:
		for s in spots:
			if near.is_finite() and (s.distance_to(near) < dmin or s.distance_to(near) > dmax or not _segment_clear(near, s)):
				continue
			if used.any(func(u): return (u as Vector3).distance_to(s) < 3.0):
				continue
			if near.is_finite() and _through_house(near, s):
				continue
			used.append(s)
			return s
		return Vector3.INF
	var a0: Vector3 = pick.call(Vector3.INF, 0.0, 0.0)
	var a1: Vector3 = pick.call(a0, 8.0, 15.0)
	if a0.is_finite() and a1.is_finite():
		_person("Res_Walker", CASHIER, "T_Face_Cashier.png", a0, Color(0.8, 0.9, 0.8))
		people["Res_Walker"]["route"] = [a0, a1]
		people["Res_Walker"]["home"] = true
	var b0: Vector3 = pick.call(Vector3.INF, 0.0, 0.0)
	if b0.is_finite():
		_person("Res_Neighbour", FRANK, "T_Face_Frank.png", b0, Color(0.7, 0.8, 0.95))
		people["Res_Neighbour"]["route"] = []
		people["Res_Neighbour"]["home"] = true
	# the third walks to (beside) a parked car and back
	var parked := Vector3.INF
	for n in world.find_children("VEH_*", "Node3D", true, false):
		if n != world.sedan and (n as Node3D).global_position.distance_to(home) < 30.0:
			parked = (n as Node3D).global_position
			break
	var c0: Vector3 = pick.call(Vector3.INF, 0.0, 0.0)
	if c0.is_finite():
		var c1: Vector3 = safe_point(parked + (c0 - parked).normalized() * 2.2) if parked.is_finite() else pick.call(c0, 6.0, 12.0)
		if c1.is_finite() and _through_house(c0, c1):
			c1 = pick.call(c0, 6.0, 12.0)
		if c1.is_finite():
			_person("Res_Driveway", CASHIER, "T_Face_Cashier.png", c0, Color(0.95, 0.85, 0.7))
			people["Res_Driveway"]["route"] = [c0, c1]
			people["Res_Driveway"]["home"] = true


func _restore_after_veil() -> void:
	# after a load past the Veil: only what is still to come is put back (out of the way, hidden until needed)
	if Game.has_flag("lt_joan_done"):
		_joans_rounds.call_deferred(true)
	else:
		_person("Joan", CASHIER, "T_Face_Cashier.png", JOAN_INSIDE, Color(1.0, 0.85, 0.85))      # inside the gas mart, where she has been since it began
	if Game.world_state.has("lt_crash"):
		var c: Array = Game.world_state["lt_crash"]
		var car := _car_node(int(c[4]))
		car.global_transform = Transform3D(Basis(Vector3.UP, float(c[3])) * Basis(Vector3.RIGHT, 0.04), Vector3(c[0], c[1], c[2]))
		car.name = "LT_AbandonedCar"


func _routine(nm: String, p: Dictionary, delta: float) -> void:
	var a = p["anim"]
	var route: Array = p["route"]
	if p.has("browse"):                              # the shopper: one aisle, one shelf, a hand to the chin, deciding what to buy (review note #17)
		a.pondering = true
		a.face_towards(p["browse"])
		return
	if route.is_empty():
		var c := Vector3(60.0, 0.0, road_z)
		a.face_towards(c + Vector3(-8.0 if fmod(Time.get_ticks_msec() / 7000.0, 2.0) < 1.0 else 8.0, 0, 0))
		return
	if a.is_walking():
		return
	p["wait"] = float(p["wait"]) - delta
	if float(p["wait"]) > 0.0:
		return
	var nxt := (int(p["i"]) + 1) % route.size()
	if _walk_leg(p, route[nxt], 1.15):
		p["i"] = nxt
		p["wait"] = randf_range(2.5, 6.0)           # a pause at each end: a look in a window, a phone, the street
	else:
		p["wait"] = 3.0                             # the way is blocked (a car pulled in): wait, try again


## The Veil: routines stop; fear; flight (staggered so the street empties over ~20 s, never at once).
func _panic(delta: float) -> void:
	_panic_t += delta
	var plan := {"Civilian_A": [1.5, "building", Vector3(37.5, 0.2, 6.6)], "Joan": [3.0, "building", Vector3(152.0, 0.2, -26.6)],
		"Civilian_B": [7.0, "hide", Vector3.ZERO], "Frank": [0.5, "freeze", Vector3.ZERO],
		"Officer": [0.0, "stay", Vector3.ZERO], "Res_Walker": [2.0, "hide", Vector3.ZERO],
		"Res_Neighbour": [4.0, "hide", Vector3.ZERO], "Res_Driveway": [6.0, "hide", Vector3.ZERO]}
	for nm in plan:
		if not people.has(nm):
			continue
		var p: Dictionary = people[nm]
		var b = p["body"]
		if not is_instance_valid(b) or not b.visible:
			continue
		var step: Array = plan[nm]
		if p["state"] == "routine" and _panic_t >= float(step[0]):
			p["state"] = String(step[1])
			p["anim"].set_mood("scared")
			p["anim"].walk_to([], 0.0)
			if step[1] in ["building", "fog"]:
				p["anim"].walk_to([step[2]], 3.4)
		elif p["state"] == "hide" and not _seen(b.global_position):
			b.visible = false                      # indoors (far from town when it comes; never in view)
			p["state"] = "inside"
		elif p["state"] == "building" and not p["anim"].is_walking() and not _seen(b.global_position):
			b.visible = false                      # in through the door (never vanishes in view)
			p["state"] = "inside"
		elif p["state"] == "fog" and not p["anim"].is_walking() and (not _seen(b.global_position) or b.global_position.distance_to(world.player.global_position) > 45.0):
			b.visible = false
			p["state"] = "gone"


# ------------------------------------------------------------------ traffic
func _car_node(i: int) -> Node3D:
	var car := (load(CARS[i % CARS.size()]) as PackedScene).instantiate() as Node3D
	world.add_child(car)
	for co in car.find_children("*", "CollisionObject3D", true, false):
		(co as CollisionObject3D).collision_layer = 0   # background traffic: no physics; it brakes for things instead
		(co as CollisionObject3D).collision_mask = 0
	return car


## Someone at the wheel: a reused model on the car's own driver-seat marker, seated, facing the way it drives
## (the cars run along their -Z, a person's model faces its +Z), carried with the car.
const SEAT_DROP := 0.51
var _drivers := 0


func _add_driver(car: Node3D) -> Node3D:
	var seat := car.find_child("Marker_Seat_Driver", true, false) as Node3D
	if seat == null:
		return null
	_drivers += 1
	var nm := "LT_Drv_%d" % _drivers
	var body: Node3D = world._spawn_npc(load(CASHIER if _drivers % 2 == 0 else FRANK), load(FACES + ("T_Face_Cashier.png" if _drivers % 2 == 0 else "T_Face_Frank.png")),
		world, seat.global_position, 0.0, nm)
	_vary(body)
	if body is CollisionObject3D:
		(body as CollisionObject3D).collision_layer = 0
		(body as CollisionObject3D).collision_mask = 0
	body.reparent(seat, false)
	body.global_transform = Transform3D(car.global_basis, seat.global_position - Vector3(0, SEAT_DROP, 0))
	var an = world.animators[nm]
	preload("res://game/world/survivors.gd").face_forward(body, an, car)   # the windscreen, whatever the rig
	an.walk_to([])
	an.hold_facing = true
	an.set_seated(true, 0.45)
	return body


## A lane on the main street from x0 to x1 (all on the road surface), z offset from the centre line.
func _lane(x0: float, x1: float, offset: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var n := int(absf(x1 - x0) / 4.0)
	for k in n + 1:
		var x := lerpf(x0, x1, float(k) / n)
		var p := Vector3(x, 0.2, road_z + offset)
		if not _on_road(p):
			if pts.size() > 2:
				break
			continue
		pts.append(_ground(p))
	return pts


func _spawn_car(path: PackedVector3Array, speed: float, i: int) -> Dictionary:
	if path.size() < 3:
		return {}
	var car := _car_node(i)
	var c := {"node": car, "path": path, "s": 0.0, "speed": speed, "lane": i, "v": speed, "ray_t": 0.0, "block": 99.0,
		"wheels": car.find_children("Wheel_*", "Node3D", true, false)}
	_place_car(c)
	c["driver"] = _add_driver(car)
	cars.append(c)
	report["cars_spawned"] = int(report["cars_spawned"]) + 1
	return c


## The point `s` metres along an evenly spaced path.
func _at(path: PackedVector3Array, s: float) -> Vector3:
	var seg := path[0].distance_to(path[1])
	var total := (path.size() - 1) * seg
	s = clampf(s, 0.0, total)
	var k := mini(int(s / seg), path.size() - 2)
	return path[k].lerp(path[k + 1], (s - k * seg) / seg)


func _place_car(c: Dictionary) -> void:
	var path: PackedVector3Array = c["path"]
	var total := (path.size() - 1) * path[0].distance_to(path[1])
	var s := clampf(float(c["s"]), 0.0, total - 0.01)
	var p := _at(path, s)
	var ahead := _at(path, s + 2.2) - _at(path, s - 0.6)    # heading from a short look-ahead: smooth in the turns
	if ahead.length() < 0.05:
		ahead = path[path.size() - 1] - path[path.size() - 2]
	var car: Node3D = c["node"]
	var yaw := atan2(-ahead.x, -ahead.z)              # the car models' front is their -Z: it points where it goes
	if c.has("swerve"):
		yaw += float(c["swerve"])
	car.global_transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 0.02, 0))
	c["total"] = total


func _traffic(delta: float) -> void:
	var veil := Game.has_flag("p3_mist")
	# a new car now and then (before the Veil), one per lane at a time, entering out of view
	_car_t -= delta
	if not veil and _car_t <= 0.0 and cars.size() < 3:
		_car_t = randf_range(5.0, 10.0)
		var which := int(report["cars_spawned"]) % 3
		var drive := _drive()
		var path: PackedVector3Array = drive.get("pts", PackedVector3Array())
		if path.size() > 2 and not _seen(path[0]) and focus().distance_to(path[0]) > 45.0 \
				and not cars.any(func(c): return (c["node"] as Node3D).global_position.distance_to(path[0]) < 25.0):
			var c := _spawn_car(path, randf_range(9.0, 11.5), which)
			if not c.is_empty():
				c["limit"] = drive["limit"]
	var keep: Array = []
	for c in cars:
		var car: Node3D = c["node"]
		if not is_instance_valid(car):
			continue
		var want: float = float(c["speed"]) * (1.7 if veil and not c.has("scripted") else 1.0)
		if c.has("limit"):
			var lim: PackedFloat32Array = c["limit"]
			var li := clampi(int(float(c["s"]) / 1.0), 0, lim.size() - 1)
			want = minf(want, lim[li])                  # slows for the corners ahead
		var gap := _clear_ahead(c, delta)
		c["gap"] = gap
		want *= clampf((gap - 5.0) / 8.0, 0.0, 1.0)  # slows from 13 m, stopped 5 m short; waits, never clips
		var v: float = c["v"]
		v = move_toward(v, want, (9.0 if want < v else 3.0) * delta)
		c["v"] = v
		c["s"] = float(c["s"]) + v * delta
		_place_car(c)
		for wh in c["wheels"]:
			if is_instance_valid(wh):
				(wh as Node3D).rotation.x -= v * delta / 0.31
		if float(c["s"]) >= float(c["total"]) - 0.1 and not c.has("crash"):
			if not _seen(car.global_position):
				_drop_car(c)                        # gone round the far end, out of view
				continue
			c["s"] = float(c["total"]) - 0.1        # waits at the end of its lane until it is out of view
		keep.append(c)
	cars = keep


## Metres of free road ahead in the car's lane: the cars in front, the player's car, the player on foot, anyone
## walking, and (a ray every 0.2 s) anything solid - a parked car, a bin, a wall.
func _clear_ahead(c: Dictionary, delta: float) -> float:
	var car: Node3D = c["node"]
	var fwd := -car.global_basis.z
	var at := car.global_position
	var best := 99.0
	var obs: Array = []
	for o in cars:
		if o != c and is_instance_valid(o["node"]):
			obs.append((o["node"] as Node3D).global_position)
	if world.sedan:
		obs.append(world.sedan.global_position)
	if world.player.visible:
		obs.append(world.player.global_position)
	for nm in people:
		var b = people[nm]["body"]
		if is_instance_valid(b) and b.visible and b.get_parent() == world:
			obs.append((b as Node3D).global_position)
	for o in obs:
		var rel: Vector3 = (o as Vector3) - at
		rel.y = 0.0
		var along := rel.dot(fwd)
		if along > 0.5 and along < best and (rel - fwd * along).length() < 1.3:
			best = along
	c["ray_t"] = float(c["ray_t"]) - delta
	if float(c["ray_t"]) <= 0.0:
		c["ray_t"] = 0.2
		var from := at + Vector3.UP * 0.8 + fwd * 2.5
		var h := _space().intersect_ray(PhysicsRayQueryParameters3D.create(from, from + fwd * 14.0, 1, [world.player.get_rid()]))
		c["block"] = (from.distance_to(h["position"]) + 2.5) if h else 99.0
	return minf(best, float(c["block"]))


func _drop_car(c: Dictionary) -> void:
	var d = c.get("driver")
	if d and is_instance_valid(d):
		_unregister(d)
	if is_instance_valid(c["node"]):
		(c["node"] as Node).queue_free()


# ------------------------------------------------------------------ the street network
## Junctions = the town's own intersection tiles; a street links two of them when they line up and the road surface
## runs unbroken between them. Built once (a few hundred rays).
var junctions: Array = []                 ## Vector3
var links := {}                           ## index -> [index]
const LANE := 1.8
const JUNCTION_HALF := 7.0                ## a lane starts / ends this far from a junction's centre
const TURN_SPEED := 5.0


func _build_network() -> void:
	junctions.clear()
	links.clear()
	for part in ["Core", "Extension"]:
		var root := world.get_node_or_null(part)
		if root == null:
			continue
		for n in root.find_children("RD_Intersection_*", "Node3D", true, false):
			if n.get_parent() and String(n.get_parent().name).begins_with("RD_"):
				continue
			var p: Vector3 = (n as Node3D).global_position
			if p.x < -130.0 or p.x > 210.0 or p.z < -130.0 or p.z > 60.0:
				continue                              # (the town; not the farm roads far out)
			if junctions.any(func(q): return (q as Vector3).distance_to(p) < 3.0):
				continue
			junctions.append(_ground(p))
	for i in junctions.size():
		links[i] = []
	for i in junctions.size():
		for j in junctions.size():
			if i == j:
				continue
			var a: Vector3 = junctions[i]
			var b: Vector3 = junctions[j]
			var straight := absf(a.x - b.x) < 1.5 or absf(a.z - b.z) < 1.5
			if not straight or a.distance_to(b) > 140.0:
				continue
			# nearest along that line only (no skipping over a junction in between)
			var between := false
			for k in junctions.size():
				if k != i and k != j:
					var q: Vector3 = junctions[k]
					if (absf(q.x - a.x) < 1.5 and absf(a.x - b.x) < 1.5 or absf(q.z - a.z) < 1.5 and absf(a.z - b.z) < 1.5) \
							and q.distance_to(a) < a.distance_to(b) and q.distance_to(b) < a.distance_to(b):
						between = true
			if between:
				continue
			var ok := true
			var n := int(a.distance_to(b) / 3.0)
			for k in range(1, n):
				var d := (b - a).normalized()
				var side := d.cross(Vector3.UP) * LANE
				var m := a.lerp(b, float(k) / n)
				if not _on_road(m + side) or not _on_road(m - side):
					ok = false
					break
			if ok:
				(links[i] as Array).append(j)
	report["junctions"] = junctions.size()
	report["links"] = links.values().reduce(func(acc, l): return acc + (l as Array).size(), 0)


## A drive: from a junction, 3-5 streets, no U-turns. {"pts": 1 m spaced path in the right-hand lane with the
## corners rounded, "limit": speed limit per metre (slow through the turns)}.
func _drive() -> Dictionary:
	if junctions.is_empty():
		_build_network()
	var starts: Array = range(junctions.size()).filter(func(i): return not (links[i] as Array).is_empty())
	if starts.is_empty():
		return {}
	var cur: int = starts[randi() % starts.size()]
	var prev := -1
	var nodes: Array = [cur]
	for step in randi_range(3, 5):
		var options: Array = (links[cur] as Array).filter(func(j): return j != prev)
		if options.is_empty():
			break
		var nxt: int = options[randi() % options.size()]
		prev = cur
		cur = nxt
		nodes.append(cur)
	if nodes.size() < 2:
		return {}
	var raw := PackedVector3Array()
	var turn_at: Array = []                           # raw-path indices of corner arcs
	for i in nodes.size() - 1:
		var a: Vector3 = junctions[nodes[i]]
		var b: Vector3 = junctions[nodes[i + 1]]
		var d := (b - a)
		d.y = 0.0
		d = d.normalized()
		var r := d.cross(Vector3.UP) * LANE           # right-hand lane
		var p0 := a + d * JUNCTION_HALF + r
		var p1 := b - d * JUNCTION_HALF + r
		if i == 0:
			raw.append(p0)
		raw.append(p1)
		if i + 1 < nodes.size() - 1:
			var c: Vector3 = junctions[nodes[i + 2]]
			var d2 := (c - b)
			d2.y = 0.0
			d2 = d2.normalized()
			var r2 := d2.cross(Vector3.UP) * LANE
			var q0 := b + d2 * JUNCTION_HALF + r2
			if d.dot(d2) > 0.9:
				raw.append(q0)                            # straight across
			else:
				var ctrl := b + r + r2                    # where the two lanes cross: a rounded corner through it
				turn_at.append(raw.size())
				for k in range(1, 8):
					var t := k / 8.0
					raw.append(p1.lerp(ctrl, t).lerp(ctrl.lerp(q0, t), t))
				raw.append(q0)
	# resample every metre, ground-snapped; a speed limit per metre (slow from 9 m before a corner to its end)
	var cum: Array = [0.0]
	for i in range(1, raw.size()):
		cum.append(float(cum[i - 1]) + raw[i - 1].distance_to(raw[i]))
	var corner_s: Array = turn_at.map(func(ix): return float(cum[maxi(int(ix) - 1, 0)]))
	var pts := PackedVector3Array()
	var k := 0
	var sd := 0.0
	var total: float = cum[cum.size() - 1]
	while sd <= total:
		while k < raw.size() - 2 and float(cum[k + 1]) < sd:
			k += 1
		var span: float = float(cum[k + 1]) - float(cum[k])
		pts.append(raw[k].lerp(raw[k + 1], (sd - float(cum[k])) / span if span > 0.001 else 0.0))
		sd += 1.0
	for i in pts.size():
		pts[i] = _ground(pts[i])
	var limit := PackedFloat32Array()
	limit.resize(pts.size())
	for i in pts.size():
		var v := 99.0
		for cs in corner_s:
			var dd: float = float(i) - float(cs)
			if dd > -9.0 and dd < 10.0:
				v = minf(v, TURN_SPEED + maxf(-dd - 3.0, 0.0) * 0.8)
		limit[i] = v
	report["turns"] = int(report.get("turns", 0)) + corner_s.size()
	return {"pts": pts, "limit": limit, "nodes": nodes}


# ------------------------------------------------------------------ the loop
func _process(delta: float) -> void:
	if world == null or world.player == null:
		return
	var f := focus()
	var near: bool = f.distance_to(Vector3(40.0, 0.0, -10.0)) < ACTIVE_RANGE + 80.0
	for nm in people:
		var p: Dictionary = people[nm]
		var b = p["body"]
		if not is_instance_valid(b):
			continue
		var on: bool = b.visible and f.distance_to(b.global_position) < ACTIVE_RANGE
		p["anim"].set_process(on)                    # (people out of range cost nothing)
		if on and not Game.has_flag("p3_mist") and p["state"] == "routine":
			_routine(nm, p, delta)
	if near or not cars.is_empty():
		_traffic(delta)
	if Game.has_flag("p3_mist"):
		_panic(delta)
	_prompt_t -= delta
	if _prompt_t <= 0.0:
		_prompt_t = 0.3
		_update_prompts()
	_events(delta)
var _prompt_t := 0.0


func _events(delta: float) -> void:
	_event_t -= delta
	if _busy != "" or _event_t > 0.0:
		return
	_event_t = 0.25
	if _story_busy():
		return
	var outdoors: bool = world.has_method("_outdoors") and world._outdoors()
	if Game.has_flag("p3_stepped_out") and not Game.has_flag("lt_frank_done") and outdoors and Game.has_flag("p3_mist") \
			and not Game.has_flag("p3_back_inside"):
		if _frank_ready_t < 0.0:
			_frank_ready_t = 0.6                  # a breath after the Colossus scene hands control back
		_frank_ready_t -= 0.25
		if _frank_ready_t <= 0.0:
			_frank()
	elif Game.has_flag("lt_frank_done") and not Game.has_flag("lt_crash_done") and outdoors and Game.has_flag("p3_mist"):
		_crash()
	elif Game.has_flag("p3_fled_together") and not Game.has_flag("p3_in_market") and not Game.has_flag("lt_police_done") and outdoors:
		_police()
	elif Game.has_flag("c5_started") and not Game.has_flag("lt_joan_done") and outdoors and _player_near(Vector3(152.0, 0.2, -26.0), 38.0):
		_joan()
	elif Game.has_flag("c5_started") and not Game.has_flag("lt_window_done") and outdoors and world.expedition and world.expedition.active():
		_window()


func _begin(id: String) -> void:
	_busy = id
	(report["events"] as Array).append(id)
	# the threat director waits: no new creature while a scripted one is out
	var ex = world.get("expedition")
	if ex:
		var el := float(ex.st().get("elapsed", 0.0))
		ex._next_hunt = maxf(ex._next_hunt, el + 25.0)
		ex._next_roam = maxf(ex._next_roam, el + 25.0)


func _end(id: String) -> void:
	Game.set_flag("lt_%s_done" % id)
	_busy = ""
	_event_t = 4.0


func _free_when_unseen(n: Node3D, far := 30.0) -> void:
	while is_instance_valid(n) and _seen(n.global_position) and n.global_position.distance_to(world.player.global_position) < far:
		await get_tree().create_timer(0.3, false).timeout
	if is_instance_valid(n):
		_unregister(n)
		n.queue_free()


## A person leaving the game for good: out of the world's NPC tables too (saves walk them).
func _unregister(n: Node) -> void:
	for k in (world.animators as Dictionary).keys():
		var a = world.animators[k]
		if a == null or not is_instance_valid(a) or a.root == n:
			world.animators.erase(k)
			if world.faces.has(k):
				world.faces.erase(k)


func _move(n: Node3D, to: Vector3, secs: float, trans := Tween.TRANS_LINEAR) -> void:
	var tw := create_tween().set_trans(trans)
	tw.tween_property(n, "global_position", to, secs)
	await tw.finished


func _face(n: Node3D, dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		n.global_rotation.y = atan2(dir.x, dir.z)


# ------------------------------------------------------------------ 1. Frank and the Skitter
## One controller, both actors, in the player's view (they have just come out after the Colossus):
##   run   - Frank runs across the street ahead of them, a look back, a stumble
##   hunt  - the Skitter breaks from cover (a parked car, else the mist) at a scuttle and hisses
##   leap  - an arc onto him: he goes down on his back on the pavement, it lands straddling his chest
##   pin   - ~1.5 s: it tears at him, he thrashes, he screams
##   drag  - it grips his shoulders and runs into the mist, dragging him head-first, feet trailing; it speeds up
##   gone  - both removed only once out of sight or deep in the fog
## Every sound fires on its action. The Skitter wears its approved look (VeilCreatureLook.apply_skitter) and its own
## clips (VeilCreatureLook.skitter_anim, speed matched to the motion).
var frank_report := {"states": []}


func _fstate(s: String) -> void:
	(frank_report["states"] as Array).append(s)


## Frank lying on his back: feet at `feet`, head towards `head_dir` (flat), face up. Root slightly lifted so his
## back rests on the ground (the model's depth), never sunk in or floating.
func _lying(feet: Vector3, head_dir: Vector3) -> Transform3D:
	var y := head_dir.normalized()
	var x := y.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x, y, Vector3.UP), feet + Vector3.UP * 0.12)


func _frank() -> void:
	if _busy != "":
		return
	# the one taken: the officer (standing across the street if the Colossus scene put him there, else running into view); Frank only with the old characters
	var staged: bool = people.has("Officer") and people["Officer"].get("keep_in_shot", false) and is_instance_valid(people["Officer"]["body"])
	var victim := "Officer" if staged or not people.has("Frank") else "Frank"
	if not people.has(victim) or not is_instance_valid(people[victim]["body"]):
		Game.set_flag("lt_frank_done")
		return
	_begin("frank")
	world.player.controls_enabled = false                  # nobody wanders off mid-scene (the view stays free)
	world.player.velocity = Vector3.ZERO
	var p: Dictionary = people[victim]
	var body: Node3D = p["body"]
	var a = p["anim"]
	# --- staging, from where the player is looking: the street ahead, ~11 m out
	var cam := world.get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam else world.player.global_position
	var fwd: Vector3 = (-cam.global_basis.z if cam else Vector3.FORWARD) * Vector3(1, 0, 1)
	fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP).normalized()
	# (review note #21: at a shop door the street ahead used to be the shop's inside: Frank was staged in the game store. The scene happens on the street: turn to a direction that is open.)
	if world.has_method("point_outdoors"):
		for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, PI]:
			var f2: Vector3 = fwd.rotated(Vector3.UP, turn)
			var probe: Vector3 = world.player.global_position + f2 * 11.0
			if world.point_outdoors(probe, 2.0) and world.point_outdoors(world.player.global_position + f2 * 5.0, 1.0) and world.point_outdoors(world.player.global_position + f2 * 17.0, 1.0):
				fwd = f2
				side = fwd.cross(Vector3.UP).normalized()
				break
	var pin := safe_point(_ground(world.player.global_position + fwd * 11.0), true)
	if not pin.is_finite():
		pin = _ground(world.player.global_position + fwd * 11.0)
	var start := _ground(pin + side * 13.0)
	var mid := _ground(pin + side * 5.0)
	frank_report["pin"] = pin
	if staged and VeilMeshyNpcs.monsters_enabled():
		await _frank_taken_by_grimtalon(p, body, a, pin, fwd, side, true)
		return
	# --- run: across the view, a look back, a stumble
	_fstate("run")
	body.visible = true
	body.global_transform = Transform3D(Basis(), start)
	a.set_process(true)
	a.set_seated(false)
	a.set_mood("scared")
	p["state"] = "event"
	a.walk_to([mid], 4.4)
	_say("lt_officer_help" if victim == "Officer" else "lt_frank_help")
	while a.is_walking():
		await Game.clock.frame
	a.face_towards(start)                              # a look back over his shoulder
	await get_tree().create_timer(0.3, false).timeout
	a.walk_to([pin], 3.2)                              # the stumble: he loses his pace
	if VeilMeshyNpcs.monsters_enabled():
		await _frank_taken_by_grimtalon(p, body, a, pin, fwd, side, false, victim == "Officer")
		return
	# --- hunt: from cover, a fast scuttle and a hiss
	var cover := _cover_near(pin)
	if cover.distance_to(eye) < 6.0:
		cover = _ground(pin + fwd * 9.0 - side * 3.0)
	var sk := (load(VeilMeshyNpcs.monster_scene(SKITTER)) as PackedScene).instantiate() as Node3D
	sk.name = "LT_Skitter"
	world.add_child(sk)
	VeilCreatureLook.apply_skitter(sk, cover.y)        # its approved look (not the pale raw atlas)
	for co in sk.find_children("*", "CollisionObject3D", true, false):
		(co as CollisionObject3D).collision_layer = 0
	if sk is CollisionObject3D:
		(sk as CollisionObject3D).collision_layer = 0
		(sk as CollisionObject3D).collision_mask = 0
	sk.global_position = cover
	var crouch := _ground(pin - side * 2.6 + fwd * 0.6)    # where it springs from: behind him on his line
	_face(sk, crouch - cover)
	_fstate("hunt")
	var run_d := cover.distance_to(crouch)
	var run_t := clampf(run_d / 7.5, 0.35, 1.4)
	VeilCreatureLook.skitter_anim(sk, "scuttle", run_d / run_t)
	_snd("sk_fury", cover + Vector3.UP * 0.4, 3.0)      # the hiss, as it breaks cover
	if world.has_method("focus_shot"):
		world.focus_shot(pin + Vector3.UP * 0.6, 42.0, 0.7, 3.4)   # the view goes to it (the existing focus)
	var hunt := create_tween()
	hunt.tween_method(func(k: float):
		if is_instance_valid(sk):
			sk.global_position = _ground(cover.lerp(crouch, k)), 0.0, 1.0, run_t)
	await hunt.finished
	# --- leap: an arc onto his back; he goes down face up, head away from it; it lands astride his chest
	_fstate("leap")
	var d := (pin - crouch) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.1 else -side
	a.walk_to([], 0.0)
	var feet := _ground(body.global_position)
	var chest := feet + d * 1.15
	var land := _ground(feet + d * 0.95)
	_face(sk, d)
	VeilCreatureLook.skitter_anim(sk, "attack")
	_snd("ss_rush", crouch + Vector3.UP * 0.5, 3.0)
	var from := sk.global_position
	var leap := create_tween()
	leap.tween_method(func(k: float):
		if is_instance_valid(sk):
			sk.global_position = from.lerp(land, k) + Vector3.UP * (sin(k * PI) * 1.0)
			sk.rotation.x = lerpf(-0.35, 0.25, k), 0.0, 1.0, 0.36)
	await leap.finished
	# impact: both together, now
	_fstate("impact")
	a.set_process(false)                               # (the scene owns his body from here)
	var down := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.tween_property(body, "global_transform", _lying(feet, d), 0.22)
	_snd("ss_impact", chest, 4.0)
	Sfx.play("hurt", chest + Vector3.UP * 0.4, 4.0, 0.85)    # his cry, on the hit
	await down.finished
	sk.rotation.x = 0.0
	sk.global_position = land                                # its legs are on the ground, astride him: body over his chest

	frank_report["skitter_to_chest_m"] = Vector2(sk.global_position.x - chest.x, sk.global_position.z - chest.z).length()
	frank_report["frank_root_above_ground_m"] = body.global_position.y - _ground(feet).y
	# --- pin: ~1.5 s, both moving
	_fstate("pin")
	var hold_snd := _snd("ss_hold", chest, 0.0)
	var lie := _lying(feet, d)
	var t := 0.0
	var next_scream := 0.5
	while t < 1.5:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		body.global_transform = Transform3D(lie.basis.rotated(d, sin(t * 21.0) * 0.09), lie.origin)
		sk.global_position = land + Vector3.UP * (absf(sin(t * 13.0)) * 0.05)
		if fmod(t, 0.45) < dt:
			VeilCreatureLook.skitter_anim(sk, "attack", 0.0, 0.05)    # it tears at him again
		if t >= next_scream:
			next_scream = 99.0
			Sfx.play("hurt", chest + Vector3.UP * 0.4, 2.0, 1.15)
	# --- drag: it turns, grips his shoulders and runs into the mist; he trails feet-first behind it
	_fstate("drag")
	_stop(hold_snd)
	_say("lt_eddie_frank")
	var away := (pin - eye) * Vector3(1, 0, 1)
	away = (away.normalized() + d * 0.4).normalized()
	_face(sk, away)
	_snd("ss_retreat", chest, 2.0)
	var move_snd := _snd("sk_move_loop", chest, -2.0)
	var travelled := 0.0
	var speed := 1.2
	var head_gap := 0.55                               # its rear legs at his shoulders
	var max_sep := 0.0
	var span := 0.0
	var sdir := d.cross(Vector3.UP).normalized()       # it crawls round to his side...
	var grip := _ground(feet + d * 1.7)                # ...to his shoulders, where it takes hold
	var lie0 := _lying(feet, d)
	while travelled < 60.0:
		await Game.clock.frame
		var dt := get_process_delta_time()
		var kb := clampf(span / 1.0, 0.0, 1.0)
		kb = kb * kb * (3.0 - 2.0 * kb)
		speed = minf(speed + 5.5 * dt * kb, 8.0) if kb >= 1.0 else 0.0   # it only runs once it has hold of him
		travelled += speed * dt
		span += dt
		var lead := _ground(land.lerp(grip, kb) + sdir * 0.8 * sin(kb * PI) + away * travelled)
		sk.global_position = lead
		_face(sk, away.lerp(d, 1.0 - kb).normalized())
		VeilCreatureLook.skitter_anim(sk, "crawl" if kb < 1.0 else "scuttle", maxf(speed, 0.6))
		if move_snd and is_instance_valid(move_snd):
			move_snd.global_position = lead + Vector3.UP * 0.4     # the scuttle goes with it
		var head := lead - away * head_gap
		var f := head - away * 1.75
		var lying := _lying(_ground(f), away)
		var end_t := Transform3D(lying.basis.rotated(away, sin(span * 9.0) * 0.06), lying.origin)
		body.global_transform = lie0.interpolate_with(end_t, kb)
		var sep := Vector2(sk.global_position.x - head.x, sk.global_position.z - head.z).length()
		max_sep = maxf(max_sep, absf(sep - head_gap))
		var gone_far := lead.distance_to(world.player.global_position) > 32.0
		if travelled > 22.0 and (gone_far or not _seen(lead, 0.4)):
			break
	frank_report["drag_m"] = travelled
	frank_report["drag_attach_error_m"] = max_sep
	# --- gone: out of sight / deep in the fog; only now are they removed
	_fstate("gone")
	_stop(move_snd)
	frank_report["loops_stopped"] = not (is_instance_valid(move_snd) and move_snd.playing) and not (is_instance_valid(hold_snd) and hold_snd.playing)
	body.visible = false
	p["state"] = "taken"
	_unregister(body)
	VeilCreatureLook.leave(sk)
	report["frank_pin"] = pin
	await _retreat_player()
	_end("frank")


## The Grimtalon version: after the Colossus a winged thing drops out of the mist onto the stumbling man, takes him by the shoulders and climbs into the sky with him.
func _frank_taken_by_grimtalon(p: Dictionary, body: Node3D, a, pin: Vector3, fwd: Vector3, side: Vector3, staged := false, officer := staged) -> void:
	var t := 0.0
	if staged:
		# he walks from where he watched, across the street, to the spot - at the Walking clip's own pace (no sliding) - looking up at the sky
		p["state"] = "event"
		a.set_mood("scared")
		a.walk_to([pin], 3.4)                              # review note #132: at a jog - the taking is immediate once the Colossus is in view
	while a.is_walking() and t < (5.0 if staged else 4.0):
		await Game.clock.frame
		t += get_process_delta_time()
	a.walk_to([], 0.0)
	_fstate("hunt")
	var approach := (fwd * 0.75 + side * 0.65).normalized()
	var exit_dir := (fwd * 0.45 - side * 0.9).normalized()
	var bird := VeilGrimtalon.spawn(world, pin + approach * 75.0 + Vector3(0, 48.0, 0), 0.0)
	Sfx.play("grimtalon", pin + approach * 45.0 + Vector3(0, 40.0, 0), 4.0, 1.03)          # a screech from the sky
	a.face_towards(pin + approach * 30.0 + Vector3(0, 30.0, 0))
	a.set_mood("scared")
	_say("lt_officer_help" if officer else "lt_frank_help")
	if world.has_method("focus_shot"):
		world.focus_shot(pin + Vector3(0, 6.0, 0), 46.0, 0.9, 5.5)
	var state_cb := func(s: String):
		_fstate(s)
		if s == "grab":
			a.set_process(false)
			Sfx.play("hurt", body.global_position + Vector3(0, 1.4, 0), 4.0, 0.9)
			Sfx.play("grimtalon", body.global_position + Vector3(0, 3.0, 0), 2.0, 1.06)
		elif s == "carry":
			Sfx.play("hurt", body.global_position + Vector3(0, 1.4, 0), 2.0, 1.2)
			_say("lt_eddie_officer" if officer else "lt_eddie_frank")
	await bird.abduct(body, exit_dir, state_cb, approach)
	frank_report["carried_to_m"] = body.global_position.y
	if is_instance_valid(bird):
		bird.queue_free()
	body.visible = false
	body.rotation.x = 0.0
	body.rotation.z = 0.0
	p["state"] = "taken"
	_unregister(body)
	report["frank_pin"] = pin
	await _retreat_player()
	_end("frank")


## After Frank is taken the protagonist backs away on his own, straight to the nearest open store door and inside (the supermarket's doors are dead
## by then, so the game shop): he has no chance to wander off, and control returns only once he is under cover.
func _retreat_player() -> void:
	var pl = world.player
	var store: Node3D = world.game_shop
	if not Game.has_flag("p3_market_doors_dead"):
		var m: Node3D = world.market
		if pl.global_position.distance_to(m.global_position) < pl.global_position.distance_to(world.game_shop.global_position):
			store = m
	var d_out := (store.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var d_in := (store.get_node("Doorways/Entrance_Inside") as Node3D).global_position
	frank_report["retreat_to"] = store.name
	pl.controls_enabled = false
	for wp in [d_out, d_in]:
		var guard := 0.0
		while is_instance_valid(pl) and guard < 12.0:
			await Game.clock.frame
			var dt := get_process_delta_time()
			guard += dt
			var to: Vector3 = (wp - pl.global_position) * Vector3(1, 0, 1)
			if to.length() < 0.35:
				break
			var step := minf(3.8 * dt, to.length())
			pl.velocity = Vector3.ZERO
			pl.global_position += to.normalized() * step
			pl.global_position.y = lerpf(pl.global_position.y, wp.y, minf(dt * 6.0, 1.0))
			pl.set_yaw_pitch(lerp_angle(pl.rotation.y, atan2(-to.x, -to.z), minf(dt * 4.0, 1.0)), 0.0)
	frank_report["retreated"] = true
	pl.controls_enabled = true


## Somewhere to hide behind near `at` on the far side of the street from the player: a parked vehicle if any.
func _cover_near(at: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := 14.0
	for n in world.find_children("*", "Node3D", true, false):
		var nm := String(n.name)
		if not (nm.begins_with("VEH_") or nm.contains("Sedan") or nm.contains("Pickup") or nm.contains("Van")) or n == world.sedan:
			continue
		var d := (n as Node3D).global_position.distance_to(at)
		if d < bd and d > 3.0:
			bd = d
			best = (n as Node3D).global_position
	if best.is_finite():
		var away: Vector3 = (best - world.player.global_position) * Vector3(1, 0, 1)
		return _ground(best + away.normalized() * 1.6)   # behind it, as seen from the player
	return _ground(at + Vector3(4.0, 0, -6.0))


# ------------------------------------------------------------------ 2. panic on the road: the crash
func _crash() -> void:
	if _busy != "":
		return
	_begin("crash")
	var pl: Vector3 = world.player.global_position
	var x0 := pl.x - 70.0
	var x1 := pl.x + 70.0
	var first := _spawn_car(_lane(x0, x1, EAST_LANE), 15.0, 0)
	if not first.is_empty():
		first["scripted"] = true
	await get_tree().create_timer(1.2, false).timeout
	var path := _lane(x0, pl.x + 28.0, EAST_LANE)
	var second := _spawn_car(path, 15.0, 1)
	if second.is_empty():
		_end("crash")
		return
	second["scripted"] = true
	second["crash"] = true
	# the swerve: near the end of its run it jinks round something unseen, onto the verge
	var car: Node3D = second["node"]
	var wait := 0.0
	while is_instance_valid(car) and float(second["s"]) < float(second.get("total", 99.0)) - 12.0 and wait < 12.0:
		await Game.clock.frame
		wait += get_process_delta_time()
	if not is_instance_valid(car) or wait >= 12.0:
		second.erase("crash")                       # held up (something in the road): it just drives on
		_end("crash")
		return
	Sfx.play("door_close", car.global_position, 2.0, 0.35)        # tyres / the brakes
	_snd("ev_unknown", car.global_position + Vector3(0, 1, -10), -6.0)
	var tw := create_tween()
	tw.tween_method(func(k: float): second["swerve"] = sin(k * PI * 1.5) * 0.55, 0.0, 1.0, 0.8)
	await tw.finished
	cars.erase(second)
	# into the roadside: a short shove to the kerb side, a jolt, stopped
	var hit := _ground(Vector3(car.global_position.x + 3.0, 0.2, road_z + 4.4))   # off its own (right-hand) kerb
	var stop := create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	stop.tween_property(car, "global_position", hit + Vector3(0, 0.02, 0), 0.35)
	stop.parallel().tween_property(car, "rotation", car.rotation + Vector3(0.05, -0.5, 0.03), 0.35)
	await stop.finished
	_snd("ev_metal", car.global_position, 4.0)
	Sfx.play("door_close", car.global_position, 6.0, 0.5)
	car.name = "LT_AbandonedCar"
	Game.world_state["lt_crash"] = [car.global_position.x, car.global_position.y, car.global_position.z, car.global_rotation.y, 1]
	# the driver gets out and runs (an anonymous civilian), into the mist
	await get_tree().create_timer(0.8, false).timeout
	Sfx.play("door_open", car.global_position, 0.0, 1.2)
	var seated = second.get("driver")
	if seated and is_instance_valid(seated):
		_unregister(seated)
		seated.queue_free()                         # (the one at the wheel is the one who gets out)
	var drv: Node3D = world._spawn_npc(load(CASHIER), load(FACES + "T_Face_Cashier.png"), world,
		_ground(car.global_transform * Vector3(-1.5, 0, -0.3)), 0.0, "LT_Driver")
	_vary(drv)
	var da = world.animators["LT_Driver"]
	da.set_mood("scared")
	da.walk_to([_ground(drv.global_position + Vector3(-18.0, 0, -6.0))], 3.6)
	report["crash_at"] = car.global_position
	_end("crash")
	await get_tree().create_timer(6.0, false).timeout
	_free_when_unseen(drv, 30.0)


# ------------------------------------------------------------------ 3. the officer and the evacuation
func _police() -> void:
	if _busy != "":
		return
	if not people.has("Officer") or not is_instance_valid(people["Officer"]["body"]) or not people["Officer"]["body"].visible:
		Game.set_flag("lt_police_done")
		return
	_begin("police")
	var o: Dictionary = people["Officer"]
	var ob: Node3D = o["body"]
	var oa = o["anim"]
	o["state"] = "event"
	oa.set_mood("scared")
	oa.face_towards(Vector3(ob.global_position.x - 20.0, 0, road_z))
	oa.talk(2.0)
	_say("lt_officer_go")
	var c1 := _spawn_car(_lane(ob.global_position.x - 60.0, MAIN_X.y, EAST_LANE), 13.0, 0)
	await get_tree().create_timer(1.0, false).timeout
	var c2 := _spawn_car(_lane(ob.global_position.x - 60.0, MAIN_X.y, EAST_LANE), 12.0, 1)
	for c in [c1, c2]:
		if not c.is_empty():
			c["scripted"] = true
	# the second brakes hard and swerves as it reaches him; he waves it on
	if not c2.is_empty():
		var car: Node3D = c2["node"]
		while is_instance_valid(car) and car.global_position.x < ob.global_position.x - 8.0:
			await Game.clock.frame
		var sp: float = c2["speed"]
		Sfx.play("door_close", car.global_position, 0.0, 0.4)
		var tw := create_tween()
		tw.tween_method(func(k: float):
			c2["speed"] = lerpf(sp, 3.0, sin(k * PI))
			c2["swerve"] = sin(k * PI * 2.0) * 0.25, 0.0, 1.0, 1.4)
		oa.talk(1.4)
		await tw.finished
		c2.erase("swerve")
	# a sound from the mist: he turns; takes the nearest person with him and runs
	var src := ob.global_position + Vector3(25.0, 2.0, -20.0)
	_snd("ev_unknown", src, 0.0)
	oa.face_towards(src)
	await get_tree().create_timer(1.0, false).timeout
	var flee := _ground(ob.global_position + Vector3(30.0, 0, 0))
	oa.walk_to([flee], 3.8)
	if people.has("Civilian_B") and is_instance_valid(people["Civilian_B"]["body"]):
		var cb: Dictionary = people["Civilian_B"]
		cb["body"].visible = true
		cb["state"] = "event"
		cb["body"].global_position = _ground(ob.global_position + Vector3(-1.5, 0, -1.0))
		cb["anim"].set_mood("scared")
		cb["anim"].walk_to([flee + Vector3(-1.0, 0, 1.0)], 3.6)
		_free_when_unseen(cb["body"], 35.0)
	_free_when_unseen(ob, 35.0)
	_end("police")


# ------------------------------------------------------------------ 4. Joan and the pack
## Cut like a film, six shots: she bursts out of the gas station with a full petrol can and a box of rounds, somebody who had a plan for getting out of here; the pack comes round the corner of the building; she makes it
## to the pumps and goes down on her face, and the can and the box go flying; the two dogs do not stop: they have her by the ankles before she is up, one each, and drag her off, clawing at the concrete, over the road and into the trees.
## What she dropped is what the player finds there: the can (car_quest.gd) and the rounds (_joans_rounds).
const HOUND_GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const JOAN_INSIDE := Vector3(153.6, 0.2, -28.6)
const JOAN_FALL := Vector3(147.7, 0.2, -16.6)
const JOAN_AMMO := Vector3(147.15, 0.2, -14.2)


## The ground under a roof (_ground looks from 6 m up and finds the top of the canopy).
func _under(p: Vector3) -> Vector3:
	var h := _space().intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p - Vector3.UP * 4.0, 1, [world.player.get_rid()]))
	return (h["position"] as Vector3) if h else p


func _shot(cine: Camera3D, at: Vector3, look: Vector3, fov: float) -> void:
	cine.global_position = at
	cine.fov = fov
	cine.look_at(look, Vector3.UP)


## The first of `places` from which nothing solid stands before `look` (nor a hand's breadth beside it).
func _clear_from(places: Array, look: Vector3) -> Vector3:
	for p in places:
		var side: Vector3 = ((p as Vector3) - look).cross(Vector3.UP).normalized() * 0.35
		if [Vector3.ZERO, side, -side].all(func(o): return _space().intersect_ray(PhysicsRayQueryParameters3D.create(look, p + o, 1, [world.player.get_rid()])).is_empty()):
			return p
	return places[0]


## The camera's eye stays on `who` for `secs` (or while `go_on` says so); the camera itself drifts by `drift` m/s.
func _follow(cine: Camera3D, who: Callable, secs: float, drift := Vector3.ZERO, tight := 5.0, go_on := Callable()) -> void:
	var t := 0.0
	var aim: Vector3 = who.call()
	while t < secs and (not go_on.is_valid() or go_on.call()):
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		if cine == null:
			continue
		aim = aim.lerp(who.call(), clampf(dt * tight, 0.0, 1.0))
		cine.global_position += drift * dt
		cine.look_at(aim, Vector3.UP)


func _joan() -> void:
	if _busy != "":
		return
	if not people.has("Joan") or not is_instance_valid(people["Joan"]["body"]):
		_person("Joan", CASHIER, "T_Face_Cashier.png", JOAN_INSIDE, Color(1.0, 0.85, 0.85))
	_begin("joan")
	var p: Dictionary = people["Joan"]
	var jb: Node3D = p["body"]
	var ja = p["anim"]
	var door := _under(Vector3(152.0, 0.2, -25.7))
	var leaf: Interactable = null                                   # the shop's own front door: she is in there, she throws it open and comes out through it
	for d in world.find_children("INT_Door_Entrance", "MeshInstance3D", true, false):
		if (d as Node3D).global_position.distance_to(door) < 3.0:
			leaf = d.get_node_or_null("Interact") as Interactable
	var fall := _under(JOAN_FALL)
	var pl = world.player
	var cine: Camera3D = null
	if pl != null and not world.in_car and pl.controls_enabled:
		pl.controls_enabled = false
		pl.set("look_enabled", false)
		pl.velocity = Vector3.ZERO
		if world.hud:
			await world.hud.fade_to(1.0, 0.18)
			world.hud.film(true)
		cine = Camera3D.new()
		cine.name = "LT_JoanCam"
		world.add_child(cine)
		cine.make_current()
		_shot(cine, Vector3(149.4, 0.75, -18.2), door + Vector3(0, 1.0, 0), 44.0)
	var cq = world.expedition.quest if world.expedition else null
	var quest_can: Node3D = null
	if cq != null and cq.sites.has("fuel_can") and not cq.acquired("fuel_can"):
		quest_can = cq.sites["fuel_can"]["root"]
		quest_can.visible = false
	jb.global_position = _under(JOAN_INSIDE)
	jb.visible = true
	if leaf != null and leaf.is_open:
		leaf.set_open(false, true)
	# 1. the door, from low down by the pumps: somebody behind the glass. Barking, nearer and nearer; the door flies open and she is out
	_snd("hound_bark", door + Vector3(-9, 1, -14), -2.0)
	if world.hud and cine:
		world.hud.fade_to(0.0, 0.25)
	ja.set_process(true)
	ja.free_walk = true
	ja.set_mood("scared")
	p["state"] = "event"
	var sill := _under(Vector3(152.0, 0.2, -27.0))
	ja.walk_to([sill], 3.4)
	await _follow(cine, func() -> Vector3: return door + Vector3(0, 1.0, 0), 0.75, Vector3(0, 0, -0.25))
	if leaf != null:
		leaf.open_deg = -leaf.open_deg                               # (it is hung to swing in; pushed by somebody running for their life it goes out)
		leaf.set_open(true)
	report["joan_from"] = jb.global_position
	Sfx.play("door_close", door + Vector3.UP, 6.0, 0.8)
	var can := (load("res://game/props/car_parts/GasCanister.tscn") as PackedScene).instantiate() as Node3D
	can.name = "LT_JoanCan"
	world.add_child(can)
	var carried := [true]
	var carry := func() -> void:                                   # in her right hand, swinging with the run
		var t := 0.0
		while carried[0] and is_instance_valid(can) and is_instance_valid(jb):
			t += get_process_delta_time()
			var side: Vector3 = (ja.body_forward() as Vector3).cross(Vector3.UP).normalized()
			can.global_transform = Transform3D(Basis(Vector3.UP, atan2(-side.x, -side.z)) * Basis(Vector3.RIGHT, 0.18 * sin(t * 11.0)), jb.global_position + side * 0.36 + Vector3(0, 0.34 + 0.03 * sin(t * 22.0), 0))
			await Game.clock.frame
	carry.call()
	_say("lt_joan_scream")
	ja.walk_to([sill, door, _under(door + Vector3(-0.6, 0, 2.4)), _under(Vector3(149.6, 0.2, -20.2)), fall], 4.3)
	await _follow(cine, func() -> Vector3: return jb.global_position + Vector3(0, 1.1, 0), 1.0, Vector3(0, 0, 0.3))
	# 2. the corner of the building: the pack
	var pack: Array = []
	var starts := [Vector3(147.4, 0.2, -31.0), Vector3(146.0, 0.2, -32.6)]
	for i in 2:
		var h := (load(VeilMeshyNpcs.monster_scene(HOUND)) as PackedScene).instantiate() as Node3D
		h.name = "LT_Hound" if i == 0 else "LT_Hound_%d" % (i + 1)
		world.add_child(h)
		h.set_physics_process(false)
		for co in h.find_children("*", "CollisionObject3D", true, false):
			(co as CollisionObject3D).collision_layer = 0
		if h is CollisionObject3D:
			(h as CollisionObject3D).collision_layer = 0
		h.global_position = _under(starts[i])
		h.scale *= [1.24, 1.16][i]
		_clip(h, "Run", 1.0)
		pack.append(h)
	var st := {"mode": "run", "t": 0.0}
	var track: Array = []                                           # the way they drag her, and how far along it her ankles are
	var gone := [0.0]
	var jaws := [-1.0, -1.0]                                         # since when each has its ankle (-1: not yet)
	var ankle := func(i: int) -> Vector3:
		var bi: int = ja.bone("LeftFoot" if i == 0 else "RightFoot")
		return ja.skel.global_transform * ja.skel.get_bone_global_pose(bi).origin if bi >= 0 else jb.global_position + Vector3(0.12 * (1 - 2 * i), 0.2, 0)
	var hunt := func() -> void:
		while st["mode"] != "over":
			await Game.clock.frame
			var dt := get_process_delta_time()
			var fw: Vector3 = (ja.body_forward() as Vector3).normalized()
			if st["mode"] == "drag":                                            # in jerks, two dogs' worth of them
				st["t"] += dt
				gone[0] += dt * (1.35 + 0.5 * sin(float(st["t"]) * 5.0)) * minf(0.35 + float(st["t"]) * 0.5, 1.25)
				var at := _along(track, gone[0])
				var ahead := _along(track, gone[0] + 0.9) - at
				jb.global_position = _under(at)
				if ahead.length() > 0.05:                                        # she faces back the way she came
					jb.global_rotation.y += fw.signed_angle_to(-ahead, Vector3.UP) * clampf(dt * 2.2, 0.0, 1.0)
				if float(st["t"]) > float(st.get("scrape", 0.0)):               # cloth and nails over the concrete, with every jerk
					st["scrape"] = float(st["t"]) + 1.25
					_snd("te_ground", jb.global_position, -7.0)
					_snd("hound_growl", pack[0].global_position + Vector3.UP * 0.5, 0.0)
			for i in 2:
				var h: Node3D = pack[i] if is_instance_valid(pack[i]) else null
				if h == null:
					continue
				var s := h.scale.x
				var was := h.global_position
				# each on its own side of her, the heads together and the bodies apart
				var o := fw.rotated(Vector3.UP, -0.5 if i == 0 else 0.5)
				var hold: Vector3 = (ankle.call(i) as Vector3) - o * HOUND_GAIT.grip(h.get_child(0).scale.x if h.get_child(0) is Node3D else 2.1) * s
				if jaws[i] >= 0.0:
					jaws[i] += dt
					var in_it := smoothstep(0.0, 0.26, float(jaws[i]))
					var to: Vector3 = (h.get_meta("from") as Vector3).lerp(hold, in_it)
					to.y = _under(Vector3(to.x, jb.global_position.y + 0.3, to.z)).y
					h.global_position = to
					_face(h, h.global_basis.z.normalized().slerp(o, clampf(dt * 9.0, 0.0, 1.0)))
					if float(jaws[i]) > 0.5:
						if h.get_meta("gait", "") != "Tug":
							h.set_meta("gait", "Tug")
							_clip(h, "Tug", 1.0)
						# the paws at the speed of the ground under them
						var v := (h.global_position - was).length() / maxf(dt, 0.001)
						h.set_meta("v", lerpf(float(h.get_meta("v", 0.6)), v, clampf(dt * 8.0, 0.0, 1.0)))
						_anim(h).speed_scale = clampf(float(h.get_meta("v")) / (HOUND_GAIT.pace(true, 2.1) * s), 0.35, 3.0)
					continue
				var to: Vector3 = hold - o * 0.55
				if st["mode"] == "run":
					to = jb.global_position - fw * (2.6 + 0.8 * i) + fw.cross(Vector3.UP) * (0.75 * (2 * i - 1))
				if h.global_position.z < -27.0:
					to = Vector3(147.6 - 1.1 * i, 0.2, -26.2)                    # (round the corner first)
				var d: Vector3 = (to - h.global_position) * Vector3(1, 0, 1)
				if st["mode"] == "bite" and d.length() < 0.3:                     # there: at the ankle
					h.set_meta("from", h.global_position)
					h.set_meta("gait", "Snap")
					var ap := _anim(h)
					if ap and ap.has_animation("Snap"):
						ap.play("Snap", 0.08)
					jaws[i] = 0.0
					st["bitten"] = int(st.get("bitten", 0)) + 1
					continue
				var v := minf(6.9 - 0.3 * i, d.length() * 9.0 + 1.0)
				h.global_position = _under(h.global_position + d.limit_length(v * dt))
				_anim(h).speed_scale = clampf(v / (6.82 * s), 0.45, 1.2)
				if d.length() > 0.05:
					_face(h, h.global_basis.z.normalized().slerp(d.normalized(), clampf(dt * 9.0, 0.0, 1.0)))
	hunt.call()
	var run_snd := _snd("hound_run_loop", pack[0].global_position, 0.0)
	_snd("hound_bark", pack[0].global_position + Vector3.UP, 5.0)
	if cine:
		_shot(cine, Vector3(148.1, 0.55, -23.4), Vector3(146.9, 0.8, -30.0), 52.0)
	await _follow(cine, func() -> Vector3: return pack[0].global_position + Vector3(0, 0.7, 0), 0.95, Vector3.ZERO, 9.0)
	# 3. she is at the pumps, she looks back, and her feet go from under her
	if cine:
		_shot(cine, Vector3(150.6, 0.8, -13.4), jb.global_position + Vector3(0, 0.9, 0), 46.0)
	await _follow(cine, func() -> Vector3: return jb.global_position + Vector3(0, 0.9, 0), 6.0, Vector3(-0.2, 0, 0), 8.0, func() -> bool: return ja.is_walking())
	carried[0] = false
	ja.walk_to([])
	ja.set_downed("drag")
	st["mode"] = "bite"
	Sfx.play("impact", jb.global_position, -6.0, 1.3)
	Sfx.play("hurt", jb.global_position + Vector3.UP, 0.0, 1.5)
	var end_at := quest_can.global_transform if quest_can else Transform3D(Basis(Vector3.UP, 0.35), _under(Vector3(146.35, 0.2, -15.2)))
	_toss(can, end_at, 0.75)
	var box := _joans_rounds(false)
	if box:
		box.global_position = jb.global_position + Vector3(0, 0.7, 0)
		_toss(box, Transform3D(Basis(Vector3.UP, 0.7), _under(JOAN_AMMO)), 0.6)
	await _follow(cine, func() -> Vector3: return jb.global_position + Vector3(0, 0.45, 0), 0.7, Vector3(-0.25, -0.1, 0), 5.0)
	# 4. low behind her: they are on her before she has her hands under her
	var fwd: Vector3 = (ja.body_forward() as Vector3).normalized()
	if cine:
		var l4 := fall + fwd * 0.4 + Vector3(0, 0.35, 0)
		var o4 := func(a: float, m: float) -> Vector3: return fall + fwd.rotated(Vector3.UP, a) * m + Vector3(0, 0.62, 0)
		_shot(cine, _clear_from([o4.call(-1.9, 2.3), o4.call(1.9, 2.3), o4.call(-1.4, 2.4), o4.call(1.4, 2.4), o4.call(-1.0, 2.6)], l4), l4, 52.0)
	var tb := 0.0
	while int(st.get("bitten", 0)) < 1 and tb < 2.0:
		await _follow(cine, func() -> Vector3: return jb.global_position + fwd * 0.3 + Vector3(0, 0.3, 0), 0.05)
		tb += 0.05
	_stop(run_snd)
	Sfx.jumpscare("hound")
	_snd("hound_bite", jb.global_position + Vector3.UP * 0.3, 4.0)
	await _follow(cine, func() -> Vector3: return jb.global_position + fwd * 0.3 + Vector3(0, 0.3, 0), 0.25)      # (the jaws are shut now)
	Sfx.play("hurt", jb.global_position + Vector3.UP, 4.0, 1.6)
	if cine:
		world._shake(cine, 0.35, 0.05)
	while int(st.get("bitten", 0)) < 2 and tb < 3.0:
		await _follow(cine, func() -> Vector3: return jb.global_position + fwd * 0.3 + Vector3(0, 0.3, 0), 0.05)
		tb += 0.05
	await _follow(cine, func() -> Vector3: return jb.global_position + fwd * 0.3 + Vector3(0, 0.3, 0), 0.5)
	report["joan_dogs_m"] = pack.map(func(h): return h.global_position.distance_to(jb.global_position)).min()
	report["joan_jaws_off_m"] = range(2).map(func(i): return snappedf((ankle.call(i) as Vector3).distance_to(pack[i].global_position + pack[i].global_basis.z * HOUND_GAIT.grip(2.1) + Vector3(0, 0.21 * pack[i].scale.x, 0)), 0.01))
	report["joan_bitten"] = int(st.get("bitten", 0))
	report["joan_dogs_apart"] = pack[0].global_position.distance_to(pack[1].global_position)
	# 5. before her face, on the ground: she is pulled away from it
	var trees := _under(Vector3(182.0, 0.2, -13.0))
	var route: Array = world.npc_route(world, jb.global_position, trees, null, true)
	if route.is_empty():
		route = [_under(Vector3(156.0, 0.2, -13.0)), trees]
	report["joan_route"] = route.size()
	track.append(jb.global_position)
	track.append(jb.global_position - fwd * 1.6)                         # first straight back, then round towards the trees
	for q in route:
		if (q as Vector3).distance_to(track[-1]) > 1.8:
			track.append(q)
	if cine:
		var l5 := fall + fwd * 1.0 + Vector3(0, 0.35, 0)
		var o5 := func(a: float, m: float) -> Vector3: return fall + fwd.rotated(Vector3.UP, a) * m + Vector3(0, 0.36, 0)
		var from5 := [o5.call(0.3, 2.9), o5.call(0.55, 2.9), o5.call(-0.75, 2.7), o5.call(0.9, 2.7), o5.call(-1.0, 2.6)]
		from5.sort_custom(func(a, b): return pack[1].global_position.distance_to(a) > pack[1].global_position.distance_to(b))      # (clear of the dogs)
		_shot(cine, _clear_from(from5, l5), l5, 50.0)
	st["mode"] = "drag"
	var head := func() -> Vector3: return jb.global_position + (ja.body_forward() as Vector3).normalized() * 1.2 + Vector3(0, 0.3, 0)
	await _follow(cine, head, 1.5, Vector3.ZERO, 7.0)
	Sfx.play("hurt", jb.global_position + Vector3.UP, 4.0, 1.75)
	_snd("hound_warning_growl", jb.global_position + Vector3(0, 0.5, 0), 5.0)
	await _follow(cine, head, 1.0, Vector3.ZERO, 7.0)
	# 6. from high up: over the road, towards the trees, until the mist has them
	if cine:
		var l6 := jb.global_position + Vector3(0, 0.4, 0)
		var on := ((_along(track, gone[0] + 5.0) - jb.global_position) * Vector3(1, 0, 1)).normalized()
		_shot(cine, _clear_from([0.55, -0.55, 0.9, -0.9, 0.2].map(func(a): return l6 - on.rotated(Vector3.UP, a) * 4.0 + Vector3(0, 1.7, 0)), l6), l6, 48.0)
	_snd("hound_bark", pack[1].global_position + Vector3.UP, 5.0)
	st["t"] = 6.0
	await _follow(cine, func() -> Vector3: return jb.global_position + Vector3(0, 0.4, 0), 3.4, Vector3(0.5, 0.05, 0), 4.0)
	report["joan_dragged_m"] = fall.distance_to(jb.global_position)
	# what is left behind; and out in the mist, a scream that stops
	if cine:
		_shot(cine, Vector3(148.7, 0.62, -13.75), Vector3(146.7, 0.3, -14.75), 42.0)
	await _follow(cine, func() -> Vector3: return Vector3(146.7, 0.3, -14.75), 1.1, Vector3(-0.14, 0, 0))
	Sfx.play("hurt", trees + Vector3.UP * 1.5, 2.0, 1.6)
	_snd("ev_unknown", trees + Vector3.UP * 1.5, 0.0)
	await _follow(cine, func() -> Vector3: return Vector3(146.7, 0.3, -14.75), 1.7, Vector3(-0.14, 0, 0))
	if cine and world.hud:
		await world.hud.fade_to(1.0, 0.35)
	st["mode"] = "over"
	jb.visible = false
	p["state"] = "gone"
	for h in pack:
		if is_instance_valid(h):
			h.queue_free()
	can.queue_free()
	if quest_can and is_instance_valid(quest_can):
		quest_can.visible = true
	if cine:
		cine.queue_free()
		if pl.camera != null:
			pl.camera.make_current()
			var to: Vector3 = Vector3(146.8, 1.0, -15.0) - pl.camera.global_position      # (he is looking at what she left)
			pl.set_yaw_pitch(atan2(-to.x, -to.z), 0.0)
		pl.controls_enabled = true
		pl.set("look_enabled", true)
		if world.hud:
			world.hud.film(false)
			world.hud.fade_to(0.0, 0.6)
	_end("joan")
	_joans_rounds(true)
	_say("lt_joan_after")


## The point `m` metres along a line of points (its end, past the end).
func _along(pts: Array, m: float) -> Vector3:
	for i in pts.size() - 1:
		var l := (pts[i] as Vector3).distance_to(pts[i + 1])
		if m <= l and l > 0.001:
			return (pts[i] as Vector3).lerp(pts[i + 1], m / l)
		m -= l
	return pts[-1]


## A thing let go of: up, over, and down on its place, a bounce and it lies.
func _toss(n: Node3D, to: Transform3D, secs: float) -> void:
	var a := n.global_transform
	var t := 0.0
	while t < secs and is_instance_valid(n):
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / secs, 0.0, 1.0)
		var hop := 0.55 * sin(PI * minf(k / 0.62, 1.0)) if k < 0.62 else 0.09 * sin(PI * (k - 0.62) / 0.38)
		var x := a.interpolate_with(to, minf(k / 0.85, 1.0))
		n.global_transform = Transform3D(x.basis * Basis(Vector3.RIGHT, (1.0 - smoothstep(0.0, 0.9, k)) * 2.6), Vector3(x.origin.x, lerpf(a.origin.y, to.origin.y, minf(k / 0.62, 1.0)) + hop, x.origin.z))
	if is_instance_valid(n):
		n.global_transform = to
		VeilCarSounds.play("metal", to.origin, 0.0, 0.9)


## The box of rounds she had with her, on the ground by the pumps (flag lt_joan_ammo: taken). `live`: it can be taken.
var _rounds: Node3D


func _joans_rounds(live: bool) -> Node3D:
	if Game.has_flag("lt_joan_ammo"):
		return null
	if _rounds == null:
		_rounds = (load(String(Game.item_info("handgun_ammo")["model"])) as PackedScene).instantiate() as Node3D
		_rounds.name = "LT_JoanRounds"
		world.add_child(_rounds)
		_rounds.global_transform = Transform3D(Basis(Vector3.UP, 0.7), _under(JOAN_AMMO))
	if live and _rounds.get_node_or_null("Interact") == null:
		var it := Interactable.attach(_rounds, {"kind": "custom", "label": "Rounds", "prompt_text": "[E] Take the Rounds"})
		it.used.connect(func(_b):
			if Game.has_flag("lt_joan_ammo"):
				return
			Game.set_flag("lt_joan_ammo")
			Game.add_item("handgun_ammo")
			Sfx.play("pickup", _rounds.global_position)
			_rounds.queue_free()
			_rounds = null)
	return _rounds


# ------------------------------------------------------------------ 5. the upstairs window
func _window() -> void:
	var hs := world.get_node_or_null("Residential/Houses")
	if hs == null:
		return
	var pl: Vector3 = world.player.global_position
	for h in hs.get_children():
		var info: Dictionary = (h as Node).get_meta("veil_house", {})
		if not info.has("rooms"):
			continue
		var hn := h as Node3D
		var d := Vector2(hn.global_position.x - pl.x, hn.global_position.z - pl.z).length()
		if d < 12.0 or d > 26.0:
			continue
		for r in info["rooms"]:
			if float(r.get("floor_y", 0.0)) < 2.0:
				continue
			var rc: Array = r["rect"]
			var lp := hn.to_local(pl)
			# the room's wall facing the player; the figure half a metre inside it
			var cx := clampf(lp.x, float(rc[0]) + 0.6, float(rc[2]) - 0.6)
			var cz := clampf(lp.z, float(rc[1]) + 0.6, float(rc[3]) - 0.6)
			var at := hn.to_global(Vector3(cx, float(r["floor_y"]), cz))
			if not _seen(at, 1.6):
				continue
			await _window_scene(at)
			return


func _window_scene(at: Vector3) -> void:
	if _busy != "":
		return
	_begin("window")
	var fig: Node3D = world._spawn_npc(load(CASHIER), load(FACES + "T_Face_Cashier.png"), world, at, 0.0, "LT_Window")
	_vary(fig)                     # half seen, against the light
	fig.global_position = at
	var fa = world.animators["LT_Window"]
	fa.face_towards(world.player.global_position)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.4
	lamp.omni_range = 4.0
	world.add_child(lamp)
	lamp.global_position = at + Vector3.UP * 2.2 - (world.player.global_position - at).normalized() * Vector3(1, 0, 1) * 1.2
	await get_tree().create_timer(1.2, false).timeout
	fa.talk(2.4)                                          # waving, calling (unheard through the glass)
	await get_tree().create_timer(2.0, false).timeout
	# behind them, something: the light stutters, dies; a muffled thump; nothing moves again
	for k in [0.2, 1.4, 0.0, 1.1, 0.0]:
		lamp.light_energy = k
		await get_tree().create_timer(0.09, false).timeout
	Sfx.play("door_close", at + Vector3.UP, -8.0, 0.4)
	fig.visible = false
	await get_tree().create_timer(0.5, false).timeout
	lamp.queue_free()
	report["window_at"] = at
	_end("window")


## A cinematic is about to be shot from `cam` looking along `dirs` (world directions): anyone standing in front of it
## within `radius` (Frank on the shop sidewalk, a neighbour) is moved out of the frame - beside / behind the camera,
## on safe ground - and stops where they are. Returns the names moved (tests).
func clear_shot(cam_pos: Vector3, dirs: Array, radius := 16.0) -> Array:
	var moved: Array = []
	for nm in people:
		var p: Dictionary = people[nm]
		var b = p.get("body")
		if not is_instance_valid(b) or not (b as Node3D).visible:
			continue
		if p.get("keep_in_shot", false):
			continue                                     # staged for this shot (the officer across the street)
		var at: Vector3 = (b as Node3D).global_position
		var to := (at - cam_pos) * Vector3(1, 0, 1)
		if to.length() > radius or to.length() < 0.01:
			continue
		var in_view := false
		for d in dirs:
			var f: Vector3 = (d as Vector3) * Vector3(1, 0, 1)
			if f.length() > 0.01 and f.normalized().dot(to.normalized()) > cos(deg_to_rad(55.0)):
				in_view = true
		if not in_view:
			continue
		var fwd: Vector3 = ((dirs[0] as Vector3) * Vector3(1, 0, 1)).normalized()
		var side := fwd.cross(Vector3.UP).normalized() * (1.0 if fwd.cross(Vector3.UP).dot(to) >= 0.0 else -1.0)
		var spot := Vector3.INF
		for c in [cam_pos - fwd * 3.0 + side * 2.5, cam_pos - fwd * 4.5 - side * 2.5, cam_pos - fwd * 6.0, cam_pos + side * 5.0 - fwd * 2.0]:
			var s := safe_point(_ground(c), true)
			if s.is_finite():
				spot = s
				break
		if not spot.is_finite():
			(b as Node3D).visible = false                # nowhere safe behind: out of sight for the shot
			p["hidden_for_shot"] = true
		else:
			if p.get("anim"):
				p["anim"].walk_to([], 1.0)               # stop where it stands (no walking back into the shot)
			(b as Node3D).global_position = spot
			if p.get("anim") and p["anim"].has_method("face_towards"):
				p["anim"].face_towards(cam_pos + fwd * 10.0)
		if String(p.get("state", "")) == "routine":
			p["state"] = "shot"                          # out of the routine until the shot is over
		moved.append(nm)
	report["shot_cleared"] = moved
	return moved


## The Colossus scene: the officer is on the far side of the street, in the shot, watching the tripod come (he stays there after the scene until he is taken).
func stage_officer(P: Vector3, n: Vector3, look_at_point: Vector3) -> void:
	if not people.has("Officer") or not is_instance_valid(people["Officer"]["body"]):
		return
	var o: Dictionary = people["Officer"]
	var side := n.cross(Vector3.UP).normalized()
	var spot := Vector3.INF
	for d in [16.0, 20.0, 13.0, 24.0]:
		for sd in [5.0, -5.0, 9.0, -9.0, 0.0]:
			var c := _ground(P + n * d + side * sd)
			if not c.is_finite() or _on_road(c) or in_house(c):
				continue
			var sp := safe_point(c)
			if sp.is_finite():
				spot = sp
				break
		if spot.is_finite():
			break
	if not spot.is_finite():
		return
	var b: Node3D = o["body"]
	b.visible = true
	b.global_position = spot
	o["state"] = "event"
	o["keep_in_shot"] = true
	var a = o["anim"]
	a.walk_to([], 0.0)
	a.set_mood("scared")
	a.face_towards(look_at_point)
	report["officer_staged"] = spot


func officer_staged() -> bool:
	return people.has("Officer") and people["Officer"].get("keep_in_shot", false) and is_instance_valid(people["Officer"]["body"]) and VeilMeshyNpcs.monsters_enabled()


## The officer is taken while the Colossus scene is watching (world._tripod_encounter holds the camera and points it at `snatch_state.at`): the light finds him, he bolts for the store,
## and a Grimtalon comes down on him out of the dark, two seconds later. It all happens in front of the player, before the eye turns to them.
var snatch_state := {}                       ## {on, at: Vector3, held, held_s}


func snatch_in_shot(P: Vector3, n: Vector3) -> void:
	if snatch_state.get("on", false) or not officer_staged():
		return
	snatch_state["on"] = true
	Game.set_flag("lt_frank_done")             # (now, not at the end: the encounter saves the game while the bird is still climbing)
	(report["events"] as Array).append("frank")
	_busy = "frank"
	var p: Dictionary = people["Officer"]
	var body: Node3D = p["body"]
	var a = p["anim"]
	snatch_state["at"] = body.global_position
	p["state"] = "event"
	a.set_mood("scared")
	var side := n.cross(Vector3.UP).normalized()
	var s := signf((body.global_position - P).dot(side))
	s = 1.0 if s == 0.0 else s
	var to := _ground(P + n * 6.5 + side * s * 2.2)
	_fstate("run")
	a.walk_to([to], 4.6)
	_say("lt_officer_help")
	await get_tree().create_timer(0.55, false).timeout
	_fstate("hunt")
	var approach := (side * s * 0.85 + n * 0.5).normalized()           # across the view, from his side
	var exit_dir := (n * 0.75 - side * s * 0.55).normalized()          # and away toward the Colossus: the eye that follows them up finds its head
	var bird := VeilGrimtalon.spawn(world, body.global_position + approach * 26.0 + Vector3(0, 17.0, 0), 0.0)
	Sfx.play("grimtalon", body.global_position + approach * 20.0 + Vector3(0, 14.0, 0), 4.0, 1.03)          # a screech from the sky
	var cb := func(st: String):
		_fstate(st)
		if st == "grab":
			a.set_process(false)
			snatch_state["held"] = true
			Sfx.play("hurt", body.global_position + Vector3(0, 1.4, 0), 5.0, 0.9)
			Sfx.play("grimtalon", body.global_position + Vector3(0, 3.0, 0), 2.0, 1.06)
		elif st == "carry":
			Sfx.play("hurt", body.global_position + Vector3(0, 1.4, 0), 3.0, 1.2)
	var follow := func() -> void:
		while snatch_state.get("on", false) and is_instance_valid(body):
			snatch_state["at"] = body.global_position
			if snatch_state.get("held", false):
				snatch_state["held_s"] = float(snatch_state.get("held_s", 0.0)) + get_process_delta_time()
			await Game.clock.frame
	follow.call()
	await bird.abduct(body, exit_dir, cb, approach, 0.34)
	snatch_state["on"] = false
	frank_report["carried_to_m"] = body.global_position.y
	if is_instance_valid(bird):
		bird.queue_free()
	body.visible = false
	body.rotation.x = 0.0
	body.rotation.z = 0.0
	p["state"] = "taken"
	_unregister(body)
	_end("frank")


## The tripod's eye finds the protagonist: the officer flinches and looks up at it.
func officer_react(at: Vector3) -> void:
	if people.has("Officer") and people["Officer"].get("keep_in_shot", false) and is_instance_valid(people["Officer"]["body"]):
		var a = people["Officer"]["anim"]
		a.face_towards(at)
		a.talk(1.4)


func restore_after_shot() -> void:
	for nm in people:
		if String(people[nm].get("state", "")) == "shot":
			people[nm]["state"] = "routine"
		if people[nm].get("hidden_for_shot", false):
			people[nm].erase("hidden_for_shot")
			if is_instance_valid(people[nm]["body"]):
				(people[nm]["body"] as Node3D).visible = true
