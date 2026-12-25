extends Node
class_name VeilHunt
## THE VEIL - how a creature of a supply trip hunts (build 35). It KNOWS NOTHING it has not seen, heard or been told by a noise:
##   - `heard(at, reach)`   something made a noise (doors, drawers, interactable.gd): whatever is near enough goes to look, the further off the less exactly
##   - `plan(ai, at)`       lost them, or found nobody at a noise: the places it looks at, nearest first (behind the corners and cars round there, a house's rooms, the front of its wardrobes and beds)
##   - `guide(ai, goal, d)` the way there, into and through the houses that can be searched: a grid of each house (AStar2D, made over a few frames), so nothing gets wedged on furniture; a shut door is broken in
##   - hiding               a wardrobe or a bed (game/world/hide_spots.gd): safe unless it saw them get in; then it has the doors off and drags them out into a struggle
## The brain itself is game/enemies/hound_ai.gd; what is here only answers it (`ai.mind`). Story creatures have no mind set and are as they were.

const CELL := 0.25
const AROUND := 3.0                  ## metres of yard round a house in its grid
const R := 0.33                      ## half the width of what goes in
const SMASH := {"hound": 4, "skitter": 5}
const HIT_EVERY := 0.75
const TIP := "hunt_tip"

var world: Node
var player: CharacterBody3D
var ex: Node
var navs := {}                       ## house name -> its grid
var report := {"heard": 0, "searches": 0, "smashed": 0, "dragged": 0, "hid": 0, "shut_out": 0}
## Hiding
var spot: Dictionary = {}            ## {piece, kind, half, doors}; empty = not hidden
var front := Vector3.ZERO            ## where they stood before they got in (and come out again)
var seen_by: Node = null             ## whoever saw them get in
var _yaw := 0.0
var _busy := false


static func of(node: Node) -> VeilHunt:
	return node.get_tree().get_first_node_in_group("veil_hunt") as VeilHunt


func setup(w: Node, p_ex: Node) -> void:
	world = w
	ex = p_ex
	player = w.player
	name = "Hunt"
	add_to_group("veil_hunt")


# ------------------------------------------------------------------ what they hear
func hunters() -> Array:
	var out: Array = []
	for c in ex.creatures:
		var ai = c.get("ai")
		if ai != null and is_instance_valid(ai) and is_instance_valid(ai.body) and String(c.get("role", "")) != "leaving":
			out.append(ai)
	return out


## Where a noise seems to come from, that far off.
func fuzz(at: Vector3, dist: float) -> Vector3:
	var r := clampf((dist - 4.0) * 0.16, 0.0, 6.0)
	var a := randf() * TAU
	return at + Vector3(cos(a), 0.0, sin(a)) * r * sqrt(randf())


func heard(at: Vector3, reach: float) -> void:
	if world.in_talk():
		return
	for ai in hunters():
		var d: float = ai.body.global_position.distance_to(at)
		if d > reach or ai.hold or String(ai.state) in ["CHASE", "RECOVER"] or ai.flee:
			continue
		report["heard"] += 1
		var n := nav_at(at)
		ai.told(at if n != null else fuzz(at, d), n != null)


# ------------------------------------------------------------------ the houses
class Nav:
	var house: Node3D
	var rooms: Array = []            ## Rect2, house-local x / z
	var floors: Array = []           ## each room's own (a garage lies lower)
	var floor_y := 0.6
	var region := Rect2()
	var w := 0
	var h := 0
	var grid := AStar2D.new()
	var level := {}
	var ready := false
	var row := 0
	var doors: Array = []            ## {it, at: Vector2, hits, t}
	var rids: Array[RID] = []

	func local(p: Vector3) -> Vector2:
		var l := house.to_local(p)
		return Vector2(l.x, l.z)

	func id_of(c: Vector2i) -> int:
		return c.y * w + c.x

	func at(id: int) -> Vector2:
		return region.position + Vector2(id % w, id / w) * CELL

	func out(p: Vector2, id := -1) -> Vector3:
		return house.to_global(Vector3(p.x, level.get(id, floor_y), p.y))

	func in_rooms(p: Vector2, grow := 0.0) -> bool:
		for r: Rect2 in rooms:
			if r.grow(grow).has_point(p):
				return true
		return false

	func is_free(p: Vector2) -> bool:
		var c := Vector2i(((p - region.position) / CELL).round())
		return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h and grid.has_point(id_of(c))

	func clear(a: Vector2, b: Vector2) -> bool:
		var n := maxi(ceili(a.distance_to(b) / 0.12), 1)
		for i in n + 1:
			if not is_free(a.lerp(b, float(i) / n)):
				return false
		return true


func _houses() -> Array:
	var out: Array = []
	for k in ex.houses:
		if ex.houses[k] is Node and is_instance_valid(ex.houses[k]):
			out.append(ex.houses[k])
	var c5 = ex._c5()
	if c5 and c5.get("scav") and is_instance_valid(c5.scav) and not c5.scav in out:
		out.append(c5.scav)
	return out.filter(func(h): return h.ok)


func _nav(scav: Node) -> Nav:
	var key := String(scav.house.name)
	if navs.has(key):
		return navs[key]
	var n := Nav.new()
	n.house = scav.house
	var box := Rect2()
	for r in (scav.house.get_meta("veil_house", {}) as Dictionary).get("rooms", []):
		var rc: Array = r["rect"]
		var q := Rect2(rc[0], rc[1], float(rc[2]) - float(rc[0]), float(rc[3]) - float(rc[1])).abs()
		box = q if n.rooms.is_empty() else box.merge(q)
		n.rooms.append(q)
		n.floors.append(float(r.get("floor_y", 0.6)))
		n.floor_y = maxf(n.floors[-1], n.floors[0])
	n.region = box.grow(AROUND)
	n.w = int(n.region.size.x / CELL) + 1
	n.h = int(n.region.size.y / CELL) + 1
	for d in scav.house.find_children("INT_Door_*", "Node3D", true, false):
		var it := d.get_node_or_null("Interact") as Interactable
		if it == null or it.kind != "hinge" or it.target == null:
			continue
		var a := Interactable.aabb_of(it.target)
		var shut: Transform3D = (it.target.get_parent() as Node3D).global_transform * it._base
		n.doors.append({"it": it, "at": n.local(shut * a.get_center()), "hits": 0, "t": 0.0})
		for b in it.target.find_children("*", "CollisionObject3D", true, false):
			n.rids.append((b as CollisionObject3D).get_rid())
	navs[key] = n
	return n


## The grid is made when somebody is near: a few rows a frame.
func _build(n: Nav, rows: int) -> void:
	var space := player.get_world_3d().direct_space_state
	var ex_r: Array[RID] = n.rids.duplicate()
	ex_r.append(player.get_rid())
	for c in ex.creatures:
		if is_instance_valid(c["node"]) and c["node"] is CollisionObject3D:
			ex_r.append((c["node"] as CollisionObject3D).get_rid())
	var cap := CapsuleShape3D.new()
	cap.radius = R
	cap.height = 0.95
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = ex_r
	for k in rows:
		if n.row >= n.h:
			_one_piece(n)
			n.ready = true
			return
		for x in n.w:
			var id := n.id_of(Vector2i(x, n.row))
			var p := n.at(id)
			var inside := n.in_rooms(p, 0.1)
			var top := n.house.to_global(Vector3(p.x, n.floor_y + 1.0, p.y))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top - Vector3(0, 2.6, 0), 1, ex_r))
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
				continue
			var y: float = n.house.to_local(hit["position"]).y
			if inside and not _on_floor(n, p, y):
				continue                                  # (a table, a bed)
			q.transform = Transform3D(Basis(), (hit["position"] as Vector3) + Vector3(0, 0.8, 0))
			if not space.intersect_shape(q, 1).is_empty():
				continue
			n.grid.add_point(id, p)
			n.level[id] = y
			for d in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1), Vector2i(1, -1)]:
				var c := Vector2i(x, n.row) + (d as Vector2i)
				var o := n.id_of(c)
				if c.x < 0 or c.y < 0 or c.x >= n.w or not n.grid.has_point(o) or absf(n.level[o] - y) > 0.34:
					continue
				n.grid.connect_points(id, o)
		n.row += 1


## What cannot be reached from the front door (a neighbour's yard behind the fence, the gap behind a wardrobe) is no place to go to.
func _one_piece(n: Nav) -> void:
	var d := _outer_door(n)
	if d.is_empty() or n.grid.get_point_count() == 0:
		return
	var open := [n.grid.get_closest_point(_porch(n, d))]
	var seen := {open[0]: true}
	while not open.is_empty():
		for o in n.grid.get_point_connections(open.pop_back()):
			if not seen.has(o):
				seen[o] = true
				open.append(o)
	for id in n.grid.get_point_ids():
		if not seen.has(id):
			n.grid.remove_point(id)


func _on_floor(n: Nav, p: Vector2, y: float) -> bool:
	for i in n.rooms.size():
		if (n.rooms[i] as Rect2).grow(0.1).has_point(p) and y < float(n.floors[i]) + 0.12:
			return true
	return y > n.floors.min() - 0.1 and y < n.floors.max() + 0.02 and n.floors.max() - n.floors.min() > 0.3 and _steps(n, p, y)


## (the steps between two floors)
func _steps(n: Nav, p: Vector2, y: float) -> bool:
	for i in n.rooms.size():
		if float(n.floors[i]) < y - 0.12 and (n.rooms[i] as Rect2).grow(0.1).has_point(p):
			for k in n.rooms.size():
				if float(n.floors[k]) > y and (n.rooms[k] as Rect2).grow(1.1).has_point(p):
					return true
	return false


## The house (one that can be gone into) this spot is in; with `grow`, or that near to.
func nav_at(p: Vector3, grow := 0.35) -> Nav:
	for s in _houses():
		if (s.house as Node3D).global_position.distance_to(p) > 26.0:
			continue
		var n := _nav(s)
		if n.in_rooms(n.local(p), grow) and absf(n.house.to_local(p).y - n.floor_y) < 2.2:
			return n
	return null


func _nav_round(p: Vector3) -> Nav:
	for s in _houses():
		if (s.house as Node3D).global_position.distance_to(p) < 26.0:
			var n := _nav(s)
			if n.region.has_point(n.local(p)):
				return n
	return null


# ------------------------------------------------------------------ the way
## Where to run right now to get to `goal`; INF = it stands (it works at a door).
func guide(ai: Node, goal: Vector3, delta: float) -> Vector3:
	var b: CharacterBody3D = ai.body
	var n := _nav_round(b.global_position)
	if ai.sound_kind == "crab":                             # too broad for any door: it stays outside, before the one they went in by
		var g := nav_at(goal, 0.0)
		if g != null:
			var d := _outer_door(g)
			if d.is_empty():
				return goal
			var o := g.out(_porch(g, d))
			if b.global_position.distance_to(o) < 2.4 or (n == g and ai._stuck_t > 0.35):
				report["shut_out"] += 1
				ai.shut_out()
				return Vector3.INF
			return o
		return goal
	if n == null:
		return goal
	if not n.ready:
		_build(n, 6)
		return goal if not n.in_rooms(n.local(b.global_position), 1.0) and nav_at(goal) == null else Vector3.INF
	var lb := n.local(b.global_position)
	var lg := n.local(goal)
	var edge := n.region.grow(-CELL)
	if not edge.has_point(lg):
		var c := lg.clamp(edge.position, edge.end)
		if lb.distance_to(c) < 0.6 or not edge.has_point(lb):
			return goal
		lg = c
	var way: Dictionary = ai.way
	if way.get("n") != n or (way["goal"] as Vector2).distance_to(lg) > 0.6 or float(way["t"]) <= 0.0:
		way = {"n": n, "goal": lg, "t": 1.2, "pts": _route(n, lb, lg)}
		ai.way = way
	way["t"] = float(way["t"]) - delta
	var pts: Array = way["pts"]
	while pts.size() > 1 and lb.distance_to(pts[0]) < 0.3:
		pts.pop_front()
	if pts.is_empty():
		return goal
	# a shut door in the way
	for d in n.doors:
		if d["it"].is_open or lb.distance_to(d["at"]) > 1.25:
			continue
		var a := lb
		for p in pts:
			if Geometry2D.get_closest_point_to_segment(d["at"], a, p).distance_to(d["at"]) < 0.45:
				if not n.in_rooms(lb) and not ai.sure:
					report["shut_out"] += 1
					ai.shut_out()                           # (nothing tells it anybody is in there)
				else:
					_smash(ai, n, d, delta)
				return Vector3.INF
			a = p
	b.collision_mask = 0                                     # the way is clear of everything that stands: nothing to get wedged on
	return n.out(pts[0])


func _route(n: Nav, a: Vector2, b: Vector2) -> Array:
	if n.grid.get_point_count() == 0:
		return []
	var ia := n.grid.get_closest_point(a)
	var ib := n.grid.get_closest_point(b)
	var ids := n.grid.get_id_path(ia, ib)
	if ids.is_empty() or n.at(ia).distance_to(a) > 1.2:       # (off the grid itself: straight on, with walls)
		return []
	var raw: Array = []
	for id in ids:
		raw.append(n.at(id))
	var out: Array = []
	var i := 0
	while i < raw.size() - 1:
		var j := mini(raw.size() - 1, i + 24)
		while j > i + 1 and not n.clear(raw[i], raw[j]):
			j -= 1
		out.append(raw[j])
		i = j
	return out if not out.is_empty() else [raw[0]]


func _outer_door(n: Nav) -> Dictionary:
	for d in n.doors:
		if String(d["it"].target.name) == "INT_Door_Front":
			return d
	return {}


## The spot outside a front door.
func _porch(n: Nav, d: Dictionary) -> Vector2:
	var at: Vector2 = d["at"]
	for dir in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		if not n.in_rooms(at + dir * 0.8):
			return at + dir * 1.1
	return at


## A door is no wall: a few blows and it is open. From the inside (on its way out) one is enough.
func _smash(ai: Node, n: Nav, d: Dictionary, delta: float) -> void:
	var it: Interactable = d["it"]
	var at := it.focus_point()
	ai.at_door(at)
	d["t"] = float(d["t"]) - delta
	if float(d["t"]) > 0.0:
		return
	d["t"] = HIT_EVERY
	d["hits"] = int(d["hits"]) + 1
	var last: bool = int(d["hits"]) >= int(SMASH.get(ai.sound_kind, 4)) or nav_at(player.global_position) != n
	Sfx.play("impact", at, 2.0 if last else -3.0, 0.8 if last else 1.15)
	if ai.voice and int(d["hits"]) % 2 == 1:
		ai.voice.say(ai.voice._pick("chase"))
	if last:
		d["hits"] = 0
		it.anim_time = 0.14
		it.set_open(true)
		it.collision_layer = 0                              # off its latch: it does not shut again
		Sfx.play("door_open", at, 3.0, 0.7)
		report["smashed"] += 1
		ai.way = {}
	else:
		var tw := it.create_tween()
		tw.tween_property(it.target, "rotation:y", it.target.rotation.y + 0.035 * signf(it.open_deg), 0.05)
		tw.tween_callback(func(): it.target.transform = it._base if not it.is_open else it.target.transform)
	if player.global_position.distance_to(at) < 9.0 and not world.player_held():
		world._shake(player.camera, 0.18, 0.02 if last else 0.008)


# ------------------------------------------------------------------ looking for them
func plan(ai: Node, at: Vector3, sure: bool) -> Array:
	report["searches"] += 1
	var out: Array = [at]
	var n := nav_at(at, 0.6)
	var small: bool = ai.sound_kind != "crab"
	if n == null and small:                                  # a house right there: its rooms too, when a door stands open or it knows
		n = _nav_round(at)
		if n != null and not sure:
			var d := _outer_door(n)
			if d.is_empty() or not d["it"].is_open or n.local(at).distance_to(d["at"]) > 7.0:
				if not d.is_empty() and n.local(at).distance_to(d["at"]) < 9.0:
					out.append(n.out(_porch(n, d)))         # sniffs at its door
				n = null
	if n != null and small:
		var la := n.local(at)
		var spots: Array = []
		for r: Rect2 in n.rooms:
			if r.size.x * r.size.y > 3.0:
				spots.append(r.get_center())
		for h in get_tree().get_nodes_in_group("veil_hide"):
			if h.scav_house == n.house:
				spots.append(n.local(h.front()))
		spots.sort_custom(func(a, b): return la.distance_to(a) < la.distance_to(b))
		if n.ready and n.grid.get_point_count() > 0:
			spots = spots.map(func(s): return n.at(n.grid.get_closest_point(s)))
		for s: Vector2 in spots:
			if out.all(func(o): return n.local(o).distance_to(s) > 1.4) and out.size() < 7:
				out.append(n.out(s))
		return out
	# outside: round the corners, behind the cars and the hedges, whatever cannot be seen from there
	var space := player.get_world_3d().direct_space_state
	var hidden: Array = []
	var open: Array = []
	var a0 := randf() * TAU
	for i in 14:
		var a := a0 + TAU * i / 14.0
		var p := at + Vector3(cos(a), 0, sin(a)) * randf_range(4.0, 9.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p - Vector3(0, 2.0, 0), 1, [player.get_rid(), ai.body.get_rid()]))
		if hit.is_empty() or absf((hit["position"] as Vector3).y - at.y) > 0.7 or not ex._outdoors_at(hit["position"]):
			continue
		p = hit["position"]
		var los := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.8, 0), p + Vector3(0, 0.5, 0), 1, [player.get_rid(), ai.body.get_rid()]))
		(open if los.is_empty() else hidden).append(p)
	for p in hidden + open:
		if out.size() >= (4 if hidden.is_empty() else 5):
			break
		if out.all(func(o): return (o as Vector3).distance_to(p) > 3.0):
			out.append(p)
	return out


# ------------------------------------------------------------------ hiding
func hide_in(h: Node) -> void:
	if not spot.is_empty() or _busy or not player.controls_enabled or world.player_held():
		return
	_busy = true
	report["hid"] += 1
	front = player.global_position
	seen_by = null
	for ai in hunters():
		if ai.sound_kind != "crab" and (ai.sees_player() or (String(ai.state) == "CHASE" and ai._unseen < 0.9 and ai.body.global_position.distance_to(front) < 9.0)):
			seen_by = ai
	player.controls_enabled = false
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.shape.disabled = true
	player.hiding = true
	player._footsteps(false, false, false)
	player._set_prompt("")
	spot = {"h": h}
	var eye: Transform3D = h.eye(front)
	_yaw = eye.basis.get_euler().y
	var y0: float = player.head.global_position.y - player.global_position.y
	var from := player.global_position
	var yaw0 := player.rotation.y
	var pitch0: float = player._pitch
	h.open(1.0, 0.16)
	Sfx.play("pickup", front, -8.0, 0.7)
	var t := 0.0
	while t < 0.5:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / 0.5, 1.0))
		player.global_position = from.lerp(Vector3(eye.origin.x, from.y, eye.origin.z), k)
		player.head.position.y = lerpf(y0, eye.origin.y - from.y, minf(k * (1.6 if h.kind == "bed" else 1.0), 1.0))
		player.set_yaw_pitch(lerp_angle(yaw0, _yaw, k), lerpf(pitch0, 0.0, k))
	h.open(h.AJAR, 0.3)
	if h.kind == "wardrobe":
		Sfx.play("door_close", front, -10.0, 1.3)
	_busy = false


func _process(delta: float) -> void:
	if ex == null or player == null:
		return
	for s in _houses():                                      # the grid of the house the player is at, before anything needs it
		if ex.active() and (s.house as Node3D).global_position.distance_to(player.global_position) < 24.0:
			var n := _nav(s)
			if not n.ready:
				_build(n, 1)
				break
	if spot.is_empty() or _busy:
		return
	player.set_yaw_pitch(_yaw + clampf(wrapf(player.rotation.y - _yaw, -PI, PI), -spot["h"].WIDE, spot["h"].WIDE), clampf(player._pitch, -0.12, 0.2))
	player._set_prompt("[E] Come Out")
	if world.in_talk() or world.in_car:
		come_out()
	elif seen_by != null:
		if not is_instance_valid(seen_by) or not String(seen_by.state) in ["CHASE", "SUSPICIOUS", "SEARCH"]:
			seen_by = null
		elif seen_by.body.global_position.distance_to(front) < 1.5 or seen_by.stands_before(front):
			_drag_out(seen_by)


func _input(event: InputEvent) -> void:
	if not spot.is_empty() and not _busy and event.is_action_pressed("interact") and not event.is_echo() and not get_tree().paused:
		get_viewport().set_input_as_handled()
		come_out()


func come_out(secs := 0.45) -> void:
	if spot.is_empty() or _busy:
		return
	_busy = true
	var h: Node = spot["h"]
	h.open(1.0, 0.16 if secs < 0.4 else 0.3)
	Sfx.play("door_open", front, -10.0 if secs > 0.4 else 2.0, 1.3)
	var from := player.global_position
	var y0: float = player.head.position.y
	var y1: float = player.EYE_CROUCH if h.kind == "bed" else player.EYE
	var t := 0.0
	while t < secs:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / secs, 1.0))
		player.global_position = from.lerp(front, k)
		player.head.position.y = lerpf(y0, y1, k)
	player.global_position = front + Vector3(0, 0.02, 0)
	player._eye = y1
	player.shape.disabled = false
	player.set_physics_process(true)
	player.hiding = false
	player._set_prompt("")
	spot = {}
	_busy = false
	if not world.in_talk():
		player.controls_enabled = true


## It saw them get in: the doors are off, and it has them.
func _drag_out(ai: Node) -> void:
	seen_by = null
	report["dragged"] += 1
	ai.hold = true
	Sfx.play("impact", front, 3.0, 0.9)
	world._shake(player.camera, 0.35, 0.05)
	await come_out(0.28)
	if not is_instance_valid(ai):
		return
	ai.hold = false
	if world.player_held():
		return
	ai.set_meta("struggle_force", true)
	var taken: bool = ai.on_attack.is_valid() and bool(ai.on_attack.call(ai))
	ai.set_meta("struggle_force", false)
	report["fought"] = taken
	if not taken:                                            # (too weak to be held, or only just let go: a bite)
		ai.voice.bite()
		ai._bite_t = ai.bite_cooldown
		player.damage(minf(ai.bite_damage, maxf(float(player.health) - 5.0, 0.0)), ai.body.global_position)
