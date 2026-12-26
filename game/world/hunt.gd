extends Node
class_name VeilHunt
## THE VEIL - how a creature of a supply trip hunts (build 35). It KNOWS NOTHING it has not seen, heard or been told by a noise:
##   - `heard(at, reach)`   something made a noise (doors, drawers, interactable.gd): whatever is near enough goes to look, the further off the less exactly
##   - `plan(ai, at)`       lost them, or found nobody at a noise: the places it looks at, nearest first (behind the corners and cars round there, a house's rooms, the front of its wardrobes and beds)
##   - `guide(ai, goal, d)` the way there, into and through the houses that can be searched: a grid of each house (AStar2D, made over a few frames), so nothing gets wedged on furniture; a shut door is broken in
##   - smell                a Hound picks up where somebody walked not long ago and follows it (`scent`), as far as a hiding place: then nobody may breathe (`_nose`)
##   - Skitters             come in over the roof and through a window (`_over_the_roof`); the light of the torch gives the player away from further off, but right in the eyes it stops them for a moment (`dazzled`)
##   - the crab             hears best and is nearly blind: who stands still is not seen; it breaks the door in
##   - learning             `wise(k)`: what worked on them too often (hiding, throwing things) works less; every night they forget one
##   - ways out             every window can be climbed out of (`climb_out`): the way out of a corner; a Hound has to go round by the door
##   - hiding               wardrobes, beds, tables, showers, fitting rooms, counters, dumpsters, bushes (game/world/hide_spots.gd): safe unless it saw them get in; then it has the doors off and drags them out into a struggle
## The brain itself is game/enemies/hound_ai.gd; what is here only answers it (`ai.mind`). Story creatures have no mind set and are as they were.

const CELL := 0.25
const AROUND := 3.0                  ## metres of yard round a house in its grid
const R := 0.33                      ## half the width of what goes in
const SMASH := {"hound": 4, "skitter": 5, "crab": 2}
const HIT_EVERY := 0.75
const TIP := "hunt_tip"
const HARD := [0.8, 1.0, 1.2]        ## Settings > Scare intensity (Low, Normal, High): how far they see and hear
const SMELL := [30.0, 55.0, 85.0]    ## seconds a Hound can still smell where somebody walked (bent low: half of it)
const BREATH := [2.2, 3.0, 4.2]      ## seconds without a breath while something has its nose at the door
const ROOF_LAYER := 2048             ## the outside of a house as a solid, for the rays that find a Skitter's way over it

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
var _win_t := 0.0


static func of(node: Node) -> VeilHunt:
	return node.get_tree().get_first_node_in_group("veil_hunt") as VeilHunt


func setup(w: Node, p_ex: Node) -> void:
	world = w
	ex = p_ex
	player = w.player
	name = "Hunt"
	add_to_group("veil_hunt")
	VeilHideSpot.outdoors.call_deferred(w)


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
		if d > reach * hearing(ai) or ai.hold or String(ai.state) in ["CHASE", "RECOVER"] or ai.flee:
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
	var windows: Array = []          ## {glass: Vector3, out: Vector3 (world), o: Vector2, i: Vector2 (cells before it, outside and in), broken}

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
	if world.forest != null and world.forest.cabin != null:
		out.append(world.forest.cabin)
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
			_find_windows(n)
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
	if ai.sound_kind == "crab":                             # too broad for any door: it breaks it in, and stands there with its claws in the hall
		var g := nav_at(goal, 0.0)
		if g != null:
			var d := _outer_door(g)
			if d.is_empty():
				return goal
			var o := g.out(_porch(g, d))
			if b.global_position.distance_to(o) < 2.4 or (n == g and ai._stuck_t > 0.35):
				if ai.sure and not d["it"].is_open and b.global_position.distance_to(o) < 3.2:
					_smash(ai, g, d, delta)
					d["claws"] = 4.0
					return Vector3.INF
				d["claws"] = float(d.get("claws", 0.0)) - delta
				if float(d["claws"]) > 0.0 or (String(ai.state) == "CHASE" and ai._unseen < 3.0):
					ai.at_door(g.out(d["at"]))
					return Vector3.INF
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
	if not ai.over.is_empty():                               # a Skitter on its way to a wall it can climb
		if ai.over["n"] != n or n.in_rooms(lb):
			ai.over = {}
		else:
			lg = ai.over["a"]["o"]
			if lb.distance_to(lg) < 0.45:
				_over_the_roof(ai, n, ai.over["a"], ai.over["b"])
				ai.over = {}
				return Vector3.INF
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
				elif ai.sound_kind == "skitter" and not n.in_rooms(lb) and _pick_windows(ai, n, n.local(goal)):
					ai.way = {}                             # no door for a Skitter: over the roof and in by a window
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
	d["t"] = HIT_EVERY * (1.8 if ai.sound_kind == "crab" else 1.0)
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
	for h in get_tree().get_nodes_in_group("veil_hide"):      # (a bush, a dumpster, a counter right there: it looks behind that, too)
		if h.scav_house == null and out.size() < 3 and h.piece.global_position.distance_to(at) < 8.0:
			out.append(h.front())
	for p in hidden + open:
		if out.size() >= (4 if hidden.is_empty() else 5):
			break
		if out.all(func(o): return (o as Vector3).distance_to(p) > 3.0):
			out.append(p)
	return out


# ------------------------------------------------------------------ hiding
func hide_in(h: Node) -> void:
	if not spot.is_empty() or _busy or not player.controls_enabled or world.player_held() or h.taken():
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
	_smelled = []
	var torch = get_tree().get_first_node_in_group("veil_flashlight")
	_torch = torch != null and torch.on
	if _torch:
		torch.set_on(false)                                  # nobody hides with a light on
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
		player.head.position.y = lerpf(y0, eye.origin.y - from.y, minf(k * (1.6 if h.low() else 1.0), 1.0))
		player.set_yaw_pitch(lerp_angle(yaw0, _yaw, k), lerpf(pitch0, 0.0, k))
	h.open(h.AJAR, 0.3)
	if h.kind in ["wardrobe", "dumpster"]:
		Sfx.play("door_close", front, -10.0, 1.3)
	_busy = false


func _process(delta: float) -> void:
	if ex == null or player == null:
		return
	_t += delta
	_walked()
	_microphone(delta)
	for s in _houses():                                      # the grid of the house the player is at, before anything needs it
		if ex.active() and (s.house as Node3D).global_position.distance_to(player.global_position) < 24.0:
			var n := _nav(s)
			if not n.ready:
				_build(n, 1)
				break
	_win_t -= delta
	if _win_t <= 0.0:
		_win_t = 0.3
		_windows_on()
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
	else:
		for ai in hunters():
			if String(ai.state) == "SEARCH" and not ai in _smelled and ai.sound_kind != "crab" and (ai.body.global_position.distance_to(front) < 1.5 or ai.stands_before(front)):
				_smelled.append(ai)
				if ai.tracking or randf() < clampf(0.3 * (wise("hid") - 1.0), 0.0, 0.8):
					_nose(ai)
					break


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
	if h.kind in ["wardrobe", "dumpster"] or secs < 0.4:
		Sfx.play("door_open", front, -10.0 if secs > 0.4 else 2.0, 1.3)
	var from := player.global_position
	var y0: float = player.head.position.y
	var y1: float = player.EYE_CROUCH if h.low() else player.EYE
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
	h.left()
	spot = {}
	_busy = false
	if _torch:
		var torch = get_tree().get_first_node_in_group("veil_flashlight")
		if torch:
			torch.set_on(true)
	if not world.in_talk():
		player.controls_enabled = true


## It saw them get in: the doors are off, and it has them.
func _drag_out(ai: Node) -> void:
	seen_by = null
	report["dragged"] += 1
	ai.hold = true
	Sfx.play("impact", front, 3.0, 0.9)
	VeilYells.player("fear", 0.0)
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
		player.damage(ai.bite_damage * VeilTrips.bite(), ai.body.global_position)


# ------------------------------------------------------------------ what each of them is good at
static func _hard(a: Array) -> float:
	return a[clampi(int(Game.settings.get("scare", 1)), 0, 2)]


func _torch_on() -> bool:
	var f = get_tree().get_first_node_in_group("veil_flashlight")
	return f != null and f.on and f.spot.visible


## How far it sees, as a share of its own range.
func sight(ai: Node) -> float:
	return _hard(HARD) * (1.4 if _torch_on() else 1.0) * (0.65 if ai.sound_kind == "crab" else 1.0)


func hearing(ai: Node) -> float:
	return _hard(HARD) * (1.6 if ai.sound_kind == "crab" else 1.0)


## The crab: somebody who stands still is a post to it.
func overlooks(ai: Node, dist: float) -> bool:
	return ai.sound_kind == "crab" and dist > 2.6 and Vector2(player.velocity.x, player.velocity.z).length() < 0.3 and not world.in_car


## The torch right in a Skitter's eyes: it stops, for a moment, and not again for a while.
func dazzled(ai: Node, delta: float) -> bool:
	if ai.sound_kind != "skitter":
		return false
	ai.blind_t -= delta
	if ai.blind_t > 0.0:
		return true
	if ai.blind_t > -11.0 or not _torch_on():
		return false
	var cam: Camera3D = player.camera
	var to: Vector3 = ai.body.global_position + Vector3(0, 0.45, 0) - cam.global_position
	if to.length() > 7.5 or rad_to_deg((-cam.global_basis.z).angle_to(to)) > 10.0 or not ai.sees_player():
		return false
	ai.blind_t = 1.5
	report["dazzled"] = int(report.get("dazzled", 0)) + 1
	Sfx.bank_at("sk_fury", ai.body.global_position + Vector3(0, 0.5, 0), 1.0, 7.0)
	return true


# ------------------------------------------------------------------ smell
var trail: Array = []                ## {p, t, low, i}: where the player walked, oldest first
var _t := 0.0
var _trail_i := 0


func _walked() -> void:
	if not ex.active():
		trail.clear()
		return
	while not trail.is_empty() and _t - float(trail[0]["t"]) > _hard(SMELL):
		trail.pop_front()
	if world.in_car or player.hiding or not player.visible:
		return                                                # (the car breaks it off)
	var p := player.global_position
	if trail.is_empty() or (trail[-1]["p"] as Vector3).distance_to(p) > 1.3:
		_trail_i += 1
		trail.append({"p": p, "t": _t, "low": player.crouching, "i": _trail_i})


## The next bit of the trail for a nose that has got as far as number `from`; {} = nothing there.
func scent(at: Vector3, from: int) -> Dictionary:
	var best := {}
	for c in trail:
		if int(c["i"]) <= from or (c["p"] as Vector3).distance_to(at) > 4.5:
			continue
		if c["low"] and _t - float(c["t"]) > _hard(SMELL) * 0.5:
			continue
		best = c
		if from > 0 and int(c["i"]) > from + 2:
			break                                             # (along it, not across the bends)
	return best


# ------------------------------------------------------------------ what they learn
func wise(k: String) -> float:
	var w: Dictionary = Game.world_state.get("hunt_wise", {})
	return maxf(float(w.get(k, 0.0)) - (_night() - int(w.get("night", 0))), 0.0)


func _learn(k: String) -> void:
	var w := {"night": _night()}
	for o in ["hid", "threw"]:
		w[o] = wise(o)
	w[k] = minf(w[k] + 1.0, 5.0)
	Game.world_state["hunt_wise"] = w
	if w[k] == 3.0 and not Game.has_flag("hunt_wise_tip"):
		Game.set_flag("hunt_wise_tip")
		world.hud.set_hint("They are learning. The same trick will not work every time.")
		get_tree().create_timer(6.0, false).timeout.connect(func(): if is_instance_valid(world): world.hud.set_hint(""))


func _night() -> int:
	return (Game.world_state.get("shelter_nights", {}) as Dictionary).size()


## It looked everywhere and goes.
func gave_up(_ai: Node) -> void:
	if player.hiding:
		_learn("hid")


var _threw_t := -9.0


## Something was thrown to draw it away. true = it has seen that before, and looks to where it came from instead.
func fooled_before(ai: Node) -> bool:
	if _t - _threw_t > 1.0:
		_threw_t = _t
		_learn("threw")
	if randf() < clampf(0.3 * (wise("threw") - 2.0), 0.0, 0.75):
		ai.told(fuzz(player.global_position, ai.body.global_position.distance_to(player.global_position)), false)
		return true
	return false


# ------------------------------------------------------------------ the player's own voice (Settings > Microphone; game/audio/mic.gd)
var _mic_rest := 0.0
var _mic_loud := 0.0


## Out scavenging: what is said aloud into the microphone is heard out there, a shout from far off. In a hiding place even a word brings what is searching close by to the door.
func _microphone(delta: float) -> void:
	var on: bool = VeilMic.wanted() and (ex.active() or player.hiding) and not world.in_talk()
	VeilMic.listen(world, on)
	_mic_rest -= delta
	if not on:
		return
	_mic_loud = _mic_loud + delta if VeilMic.level > VeilMic.LOUD else 0.0
	if _mic_loud < 0.12 or _mic_rest > 0.0:                       # (a knock against the table is not a voice)
		return
	_mic_rest = 2.0
	var reach := lerpf(6.0, 26.0, clampf((VeilMic.level - VeilMic.LOUD) / (1.0 - VeilMic.LOUD), 0.0, 1.0))
	report["voice"] = int(report.get("voice", 0)) + 1
	heard(player.global_position, reach)
	if player.hiding and breath.is_empty():
		for ai in hunters():
			if ai.body.global_position.distance_to(front) < minf(reach, 9.0) and not ai in _smelled:
				ai.told(front, false)


# ------------------------------------------------------------------ don't breathe
static var auto_breath := ""         ## tests: "good" | "bad"
var _smelled: Array = []
var _torch := false
var breath := {}                     ## {left, all, down} while something has its nose at the door


func _nose(ai: Node) -> void:
	report["nosed"] = int(report.get("nosed", 0)) + 1
	var secs := _hard(BREATH)
	var by_mic := auto_breath == "" and VeilMic.works()          # with a microphone they really have to keep quiet; without one (off, unplugged, forbidden) it is [SPACE]
	if by_mic:
		secs *= 1.6                                          # (nothing to press: longer)
	report["breath_by"] = "microphone" if by_mic else "space"
	breath = {"left": secs, "all": secs, "down": false, "loud": 0.0, "mic": by_mic}
	ai.stay_put(secs + 2.0)
	Sfx.hush(secs + 2.0)
	Sfx.bank_at("hound_search" if ai.sound_kind == "hound" else "sk_stalk", front + Vector3(0, 0.6, 0), 2.0, 5.0)
	var host := Node.new()
	add_child(host)
	var c := VeilMiniUI.sheet(host, func() -> void: pass)
	c.draw.connect(func() -> void:
		if breath.is_empty():
			return
		if breath["mic"]:
			VeilMiniUI.foot(c, {"title": "DON'T MAKE A SOUND", "bars": [[1.0 - breath["left"] / breath["all"], VeilMiniUI.BRASS, "TIME"], [clampf(breath["loud"] / VeilMic.LOUD, 0.0, 1.0), VeilMiniUI.RED if breath["loud"] > VeilMic.QUIET else VeilMiniUI.BRASS_LO, "YOU"]], "key": "MIC", "verb": "IT LISTENS", "stop": ""})
		else:
			VeilMiniUI.foot(c, {"title": "DON'T BREATHE", "bars": [[1.0 - breath["left"] / breath["all"], VeilMiniUI.BRASS]], "key": "SPACE", "key_down": breath["down"], "verb": "HOLD", "stop": ""}))
	var grace := 1.4
	var slip := 0.0
	var found := false
	while is_instance_valid(ai) and not spot.is_empty() and not _busy:
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		var down := auto_breath == "good" or (auto_breath == "" and Input.is_action_pressed("jump"))
		breath["down"] = down
		breath["loud"] = VeilMic.level
		c.queue_redraw()
		if breath["mic"] and not VeilMic.works():             # (pulled out in the middle of it: [SPACE] from here on)
			breath["mic"] = false
			grace = 1.4
		if breath["mic"]:
			grace -= dt
			breath["left"] -= dt
			if breath["left"] <= 0.0:
				break
			if grace < 0.6 and VeilMic.level > VeilMic.QUIET:    # (a moment to fall silent)
				slip += dt * (2.0 if VeilMic.level > VeilMic.LOUD else 1.0)
			else:
				slip = maxf(slip - dt * 0.5, 0.0)
		elif down:
			breath["left"] -= dt
			if breath["left"] <= 0.0:
				break
		elif grace > 0.0:
			grace -= dt
		else:
			slip += dt
		if not breath["mic"] and VeilMic.level > VeilMic.LOUD:   # they have made a sound of their own, into the microphone
			slip += dt * 3.0
		if slip > 0.3:
			found = true
			break
	breath = {}
	host.queue_free()
	if not is_instance_valid(ai):
		return
	ai.tracking = false
	ai.nose_i = _trail_i                                     # (it has done with this trail)
	if found and not spot.is_empty() and not _busy:
		_drag_out(ai)
	else:
		ai.stay_put(0.4)


# ------------------------------------------------------------------ over the roof
func _find_windows(n: Nav) -> void:
	# the outside of the house as a solid of its own layer: the roofs have no collision otherwise
	var sb := StaticBody3D.new()
	sb.name = "HuntRoof"
	sb.collision_layer = ROOF_LAYER
	sb.collision_mask = 0
	var groups: Array = []
	for m in n.house.find_children("*_Exterior", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var cs := CollisionShape3D.new()
		cs.shape = mi.mesh.create_trimesh_shape()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		sb.add_child(cs)
		cs.transform = n.house.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat == null or not (mat.resource_name + mat.resource_path).contains("WindowGlass"):
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for t in range(0, ix.size(), 3):
				var p := cs.transform * ((v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0)
				var box := AABB(cs.transform * v[ix[t]], Vector3.ZERO).expand(cs.transform * v[ix[t + 1]]).expand(cs.transform * v[ix[t + 2]])
				var into := {}
				for g in groups:
					if (g["box"] as AABB).grow(0.18).has_point(p):
						into = g
						break
				if into.is_empty():
					groups.append({"box": box})
				else:
					into["box"] = (into["box"] as AABB).merge(box)
	n.house.add_child(sb)
	for g in groups:
		var box: AABB = g["box"]
		var c := box.get_center()
		var flat := Vector2(c.x, c.z)
		if box.size.y < 0.5 or maxf(box.size.x, box.size.z) < 0.55 or c.y - box.size.y * 0.5 > n.floor_y + 1.5:
			continue
		var out := Vector2(1, 0) if box.size.x < box.size.z else Vector2(0, 1)
		if n.in_rooms(flat + out * 0.6):
			out = -out
		if n.in_rooms(flat + out * 0.6) or not n.in_rooms(flat - out * 0.6):
			continue
		var o := n.at(n.grid.get_closest_point(flat + out * 0.75))
		var i := n.at(n.grid.get_closest_point(flat - out * 0.85))
		if o.distance_to(flat) > 1.3 or i.distance_to(flat) > 1.7 or not n.in_rooms(i) or n.in_rooms(o):
			continue
		n.windows.append({"glass": n.house.to_global(c), "out": (n.house.global_basis * Vector3(out.x, 0, out.y)).normalized(), "o": o, "i": i, "broken": false, "eave": 0.0})
	_ways_out(n)
	n.house.get_tree().physics_frame.connect(func(): _find_eaves(n), CONNECT_ONE_SHOT)


# ------------------------------------------------------------------ out by the window
## Cornered in a room: the pane is broken and one is out in the yard. It is loud, and what is in the house has to go round by the door (a Skitter comes after them the same way).
func _ways_out(n: Nav) -> void:
	for w in n.windows:
		var it := Interactable.new()
		it.kind = "custom"
		it.label = "Window"
		it.prompt_text = "[E] Break the Window and Climb Out"
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.0, 0.95, 0.06)
		cs.shape = b
		it.add_child(cs)
		it.collision_layer = 0
		it.name = "WayOut"
		n.house.add_child(it)
		var o: Vector3 = w["out"]
		it.global_transform = Transform3D(Basis(Vector3.UP, atan2(o.x, o.z)), (w["glass"] as Vector3) - o * 0.22)
		it._base = it.transform
		it.used.connect(func(_by): climb_out(n, w))
		w["it"] = it


func _windows_on() -> void:
	for k in navs:
		var n: Nav = navs[k]
		if not n.ready or not is_instance_valid(n.house) or n.windows.is_empty():
			continue
		var on: bool = ex.active() and n.in_rooms(n.local(player.global_position), 0.2) and absf(n.house.to_local(player.global_position).y - n.floor_y) < 1.5
		for w in n.windows:
			var it: Interactable = w.get("it")
			if it == null:
				continue
			var want := 8 if on else 0
			if it.collision_layer != want:
				it.collision_layer = want
			if w["broken"]:
				it.prompt_text = "[E] Climb Out"


func climb_out(n: Nav, w: Dictionary) -> void:
	if not spot.is_empty() or _busy or not player.controls_enabled or world.player_held() or not ex.active():
		return
	_busy = true
	report["climbed"] = int(report.get("climbed", 0)) + 1
	var glass: Vector3 = w["glass"]
	var land := n.out(w["o"], n.grid.get_closest_point(w["o"]))
	player.controls_enabled = false
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.shape.disabled = true
	player._footsteps(false, false, false)
	player._set_prompt("")
	if not w["broken"]:
		w["broken"] = true
		VeilMoments.break_pane(n.house, glass)
		VeilCarSounds.play("glass", glass, 3.0)
		heard(glass, 16.0)
	Sfx.play("pickup", glass, -6.0, 0.6)
	var from := player.global_position
	var y0: float = player.head.position.y
	var yaw0 := player.rotation.y
	var pitch0: float = player._pitch
	var out: Vector3 = w["out"]
	var sill := Vector3(glass.x, 0.0, glass.z)
	var t := 0.0
	while t < 0.95:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.95, 1.0)
		var a := smoothstep(0.0, 0.55, k)
		var b := smoothstep(0.5, 1.0, k)
		var at := from.lerp(Vector3(sill.x, from.y, sill.z), a).lerp(Vector3(land.x, land.y, land.z), b)
		player.global_position = at
		# the eyes go through the middle of the opening
		player.head.position.y = lerpf(lerpf(y0, glass.y + 0.1 - at.y, a), player.EYE_CROUCH, b)
		player.set_yaw_pitch(lerp_angle(yaw0, atan2(-out.x, -out.z), minf(k * 2.2, 1.0)), lerpf(pitch0, -0.12, minf(k * 2.0, 1.0)))
	player.global_position = land + Vector3(0, 0.03, 0)
	player._eye = player.EYE_CROUCH
	player.shape.disabled = false
	player.set_physics_process(true)
	Sfx.play("impact", land, -12.0, 0.8)
	_busy = false
	if not world.in_talk():
		player.controls_enabled = true


func _roof_ray(a: Vector3, b: Vector3) -> Dictionary:
	return player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, ROOF_LAYER))


## How high the wall over each window goes; one with a porch roof over it is no way up.
func _find_eaves(n: Nav) -> void:
	if not is_instance_valid(n.house):
		return
	for w in n.windows:
		var at: Vector3 = w["glass"] + w["out"] * 0.3
		var up := _roof_ray(at, at + Vector3(0, 6.0, 0))
		w["eave"] = (up["position"] as Vector3).y if not up.is_empty() else 0.0
		# (out from under a porch: the roof over it reaches further than an eave)
		var far: Vector3 = w["glass"] + w["out"] * 1.0
		if up.is_empty() or not _roof_ray(far, far + Vector3(0, 6.0, 0)).is_empty():
			w["eave"] = 0.0


## Up by one window, in by another (the nearest to what it is after).
func _pick_windows(ai: Node, n: Nav, goal: Vector2) -> bool:
	var ok := n.windows.filter(func(w): return float(w["eave"]) > 0.0)
	if ok.is_empty():
		return false
	var me := n.local(ai.body.global_position)
	var b: Dictionary = ok[0]
	var bd := INF
	for w in ok:
		var ids := n.grid.get_id_path(n.grid.get_closest_point(w["i"]), n.grid.get_closest_point(goal))
		if ids.is_empty():
			continue
		var far: float = ids.size() + (0 if ok.any(func(x): return x != w and not roof_way(x, w).is_empty()) else 40)      # (rather one it gets to from another side of the house: it is heard overhead)
		if far < bd:
			bd = far
			b = w
	if bd == INF:
		return false
	var a: Dictionary = b
	for w in ok:
		if w != b and (a == b or me.distance_to(w["o"]) < me.distance_to(a["o"])) and not roof_way(w, b).is_empty():      # (none: a lower wing or a gap between the two)
			a = w
	ai.over = {"n": n, "a": a, "b": b}
	return true


## Places over the house, each [where, which way is up for its belly], from the foot of one wall to a window in another.
func roof_way(a: Dictionary, b: Dictionary) -> Array:
	var up := Vector3.UP
	var ga: Vector3 = a["glass"]
	var gb: Vector3 = b["glass"]
	var oa: Vector3 = a["out"]
	var ob: Vector3 = b["out"]
	var side := up.cross(oa).normalized()
	var out: Array = [[ga + side * 0.0 + oa * 0.12 - up * 1.0, oa], [Vector3(ga.x, a["eave"] - 0.3, ga.z) + oa * 0.12, oa]]
	if a != b:
		var ea := _edge(a)
		var eb := _edge(b)
		out.append([Vector3(ea.x, a["eave"], ea.z) + oa * 0.12, oa])
		var steps := maxi(ceili(ea.distance_to(eb) / 0.45), 2)
		for i in steps + 1:
			var p := (ea - oa * 0.1).lerp(eb - ob * 0.1, float(i) / steps)
			var h := _roof_ray(Vector3(p.x, a["eave"] + 9.0, p.z), Vector3(p.x, a["eave"] - 1.5, p.z))
			if h.is_empty():
				return []
			var nn: Vector3 = h["normal"]
			var on: Vector3 = h["position"]
			if out.size() > 3 and absf((out[-1][0] as Vector3).y - on.y) > 1.5:      # (a wall between two roofs)
				return []
			out.append([on, nn if nn.y > 0.0 else -nn])
		out.append([Vector3(eb.x, b["eave"], eb.z) + ob * 0.12, ob])
		out.append([Vector3(gb.x, b["eave"] - 0.3, gb.z) + ob * 0.12, ob])
	out.append([gb + ob * 0.06, ob])
	return out


## The edge of the roof over a window.
func _edge(w: Dictionary) -> Vector3:
	var g: Vector3 = w["glass"]
	var d := 0.3
	while d < 1.0:
		var p: Vector3 = g + w["out"] * d
		if _roof_ray(p, p + Vector3(0, 6, 0)).is_empty():
			break
		d += 0.05
	return g + w["out"] * d


func _over_the_roof(ai: Node, n: Nav, a: Dictionary, b: Dictionary) -> void:
	var way := roof_way(a, b)
	var body: CharacterBody3D = ai.body
	if way.is_empty():
		way = roof_way(a, a)
		b = a
	report["roof"] = int(report.get("roof", 0)) + 1
	var layer := body.collision_layer
	var size := body.global_basis.get_scale()
	body.collision_layer = 0
	ai.hold = true
	ai.climbing = true
	var feet := AudioStreamPlayer3D.new()
	feet.stream = Sfx.bank("sk_roof_loop")
	feet.unit_size = 7.0
	feet.volume_db = 2.0
	body.add_child(feet)
	feet.play()
	VeilCreatureLook.skitter_anim(body, "crawl", 2.4)
	ai._anim_cur = ""
	var alive := func() -> bool: return is_instance_valid(ai) and is_instance_valid(body) and not body.is_queued_for_deletion() and ai.hold and is_instance_valid(n.house)
	var up := body.global_basis.y.normalized()
	for q in way:
		var going := true
		while going and alive.call():
			var dt := minf(get_process_delta_time(), 0.05)
			var to: Vector3 = q[0] - body.global_position
			var s := 2.9 * dt
			going = to.length() > s
			body.global_position += to.normalized() * s if going else to
			up = up.slerp(q[1], minf(dt * 9.0, 1.0)).normalized() if up.dot(q[1]) > -0.98 else q[1]
			var f := to - up * to.dot(up)
			if f.length() > 0.02:
				f = f.normalized()
				var want := Basis(up.cross(f).normalized(), up, f).orthonormalized()
				body.global_basis = Basis(body.global_basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), minf(dt * 10.0, 1.0))).scaled(size)
			await Game.clock.frame
	# on the pane: it feels over it, and it is in
	if alive.call():
		var glass: Vector3 = b["glass"]
		var pane: Transform3D = VeilMoments.of(world).at_pane(glass, b["out"])
		feet.stop()
		var from := body.global_transform
		var t := 0.0
		if not b["broken"]:
			Sfx.bank_at("ev_window", glass, 3.0, 6.0)
			while t < 1.5 and alive.call():
				t += get_process_delta_time()
				var k := smoothstep(0.0, 1.0, minf(t / 0.35, 1.0))
				body.global_transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(pane.basis.get_rotation_quaternion(), k)).scaled(size), from.origin.lerp(pane.origin, k))
				await Game.clock.frame
			if alive.call():
				b["broken"] = true
				report["windows"] = int(report.get("windows", 0)) + 1
				VeilMoments.break_pane(n.house, glass)
				VeilCarSounds.play("glass", glass, 5.0)
				Sfx.play("impact", glass, 2.0)
				Sfx.bank_at("sk_fury", glass, 2.0, 7.0)
				if player.global_position.distance_to(glass) < 8.0 and not world.player_held():
					world._shake(player.camera, 0.25, 0.02)
	if is_instance_valid(feet):
		feet.queue_free()
	if not is_instance_valid(ai) or not is_instance_valid(body) or not is_instance_valid(n.house):
		return
	# down on to its feet: inside, or (shot off the wall) out in the yard
	var inside: bool = alive.call()
	var cell: Vector2 = b["i"] if inside else (a["o"] if n.local(body.global_position).distance_to(a["o"]) < n.local(body.global_position).distance_to(b["o"]) else b["o"])
	var land := n.out(cell, n.grid.get_closest_point(cell))
	var f0 := body.global_transform
	var flat := (land - f0.origin) * Vector3(1, 0, 1)
	var b1 := Basis(Vector3.UP, atan2(flat.x, flat.z))
	ai.hold = true
	var t := 0.0
	while t < 0.4 and is_instance_valid(body):
		t += get_process_delta_time()
		var k := minf(t / 0.4, 1.0)
		body.global_transform = Transform3D(Basis(f0.basis.get_rotation_quaternion().slerp(b1.get_rotation_quaternion(), minf(k * 1.4, 1.0))).scaled(size), f0.origin.lerp(land, k) + Vector3(0, sin(PI * k) * 0.25, 0))
		await Game.clock.frame
	if not is_instance_valid(body) or not is_instance_valid(ai):
		return
	Sfx.bank_at("ss_ground", land, 0.0, 6.0)
	body.collision_layer = layer
	ai.climbing = false
	ai.hold = false
	ai.way = {}
	ai._last_pos = body.global_position
