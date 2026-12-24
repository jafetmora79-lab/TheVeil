extends Node
## THE VEIL - a pack of Skitters that hunts along a corridor (Chapter 13: out of the vent, through the tunnels, up the ramp).
## They keep to `path` (world points; corners rounded), each in its own lane, bodies tilted with the slope: they can never be in a wall or under the floor. Only in the open room (`room`) do they
## leave it, and there they feel for walls and furniture. They are quick in the tunnels, slow on the ramp (`slow_from`..end), and at the end of the path they are through the door: `reached`.
## Nothing here deletes a creature in view: shut_out() has them throw themselves at the closed door and go back down.
signal reached                              ## the first of them is at the door and it is still open

const PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const FAST := 3.9
const CATCH_UP := 5.4                       ## when it has fallen far behind: they are never simply lost
const ROOM := 3.3
const RAMP := 2.7
const LANES := [0.0, 0.45, -0.2]                ## (the lockers stand on the other side of the tunnel)
var world: Node
var player: Node3D
var members: Array = []                     ## [{n, u, lane, on_path, still, anim_t}]
var active := false
var delay := 0.0
var slow_from := INF
var room := AABB()
var hold_at := INF                          ## they wait here (the companion is not through the door yet)
var cap := INF                              ## where the door is, along the path
var report := {"hits": 0, "max_step": 0.0, "in_wall": 0}
var _pts: PackedVector3Array = []
var _cum: PackedFloat32Array = []
var _cd := 0.0
var _call_t := 1.0
var _out := false


func setup(w: Node, points: Array, corner := 0.9) -> void:
	world = w
	player = w.player
	_pts = PackedVector3Array([points[0]])
	for i in range(1, points.size() - 1):
		var p: Vector3 = points[i]
		var a := p.move_toward(points[i - 1], minf(corner, p.distance_to(points[i - 1]) * 0.45))
		var b := p.move_toward(points[i + 1], minf(corner, p.distance_to(points[i + 1]) * 0.45))
		for k in 7:
			var t := k / 6.0
			_pts.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	_pts.append(points[-1])
	_cum = PackedFloat32Array([0.0])
	for i in range(1, _pts.size()):
		_cum.append(_cum[i - 1] + _pts[i].distance_to(_pts[i - 1]))
	cap = length()


func length() -> float:
	return _cum[_cum.size() - 1]


func at(u: float) -> Array:
	u = clampf(u, 0.0, length())
	for i in range(1, _pts.size()):
		if u <= _cum[i]:
			var seg := maxf(_cum[i] - _cum[i - 1], 0.0001)
			return [_pts[i - 1].lerp(_pts[i], (u - _cum[i - 1]) / seg), (_pts[i] - _pts[i - 1]).normalized()]
	return [_pts[_pts.size() - 1], (_pts[_pts.size() - 1] - _pts[_pts.size() - 2]).normalized()]


func project(p: Vector3) -> float:
	var best := INF
	var u := 0.0
	for i in range(1, _pts.size()):
		var q := Geometry3D.get_closest_point_to_segment(p, _pts[i - 1], _pts[i])
		var d := q.distance_to(p)
		if d < best:
			best = d
			u = _cum[i - 1] + q.distance_to(_pts[i - 1])
	return u


func add(at_point: Vector3, facing: float) -> Node3D:
	var n := (load(VeilMeshyNpcs.monster_scene(PATH)) as PackedScene).instantiate() as Node3D
	n.name = "C12_Skitter%d" % members.size()
	world.add_child(n)
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	n.set_physics_process(false)
	n.global_position = at_point
	n.rotation.y = facing
	VeilCreatureLook.apply_skitter(n, at_point.y)
	VeilCreatureLook.skitter_anim(n, "idle")
	members.append({"n": n, "u": 0.0, "lane": LANES[members.size() % LANES.size()], "on_path": false, "anim_t": 0.0, "v": 0.0})
	return n


func lead() -> Node3D:
	return members[0]["n"] if not members.is_empty() else null


func start(wait: float) -> void:
	delay = wait
	active = true


func _in_room(p: Vector3) -> bool:
	return room.size != Vector3.ZERO and room.has_point(p)


func _physics_process(delta: float) -> void:
	if _out:
		_tick_out(delta)
		return
	if not active or player == null or world.player_held():
		return
	delay -= delta
	_cd -= delta
	if delay > 0.0:
		return
	var pp := player.global_position
	var up := project(pp)
	_call_t -= delta
	if _call_t <= 0.0:
		_call_t = randf_range(1.1, 2.2)
		Sfx.bank_at(["sk_chitter", "sk_fury", "ss_threat"].pick_random(), (members.pick_random()["n"] as Node3D).global_position + Vector3(0, 0.5, 0), 2.0, 9.0)
	for i in members.size():
		var m: Dictionary = members[i]
		var n: Node3D = m["n"]
		var was := n.global_position
		if not m["on_path"] and _in_room(was) and _in_room(pp):
			_room_step(m, pp, i, delta)
		else:
			if not m["on_path"]:
				m["on_path"] = true
				m["u"] = project(was)
			_path_step(m, up, i, delta)
		var step := n.global_position.distance_to(was)
		report["max_step"] = maxf(report["max_step"], step / maxf(delta * 60.0, 1.0))
		_face(m, n.global_position - was, delta)
	var l: Node3D = lead()
	if _cd <= 0.0 and l.global_position.distance_to(pp) < 1.35 and absf(l.global_position.y - pp.y) < 1.3:
		_cd = 1.5
		report["hits"] += 1
		VeilCreatureLook.skitter_anim(l, "attack")
		members[0]["anim_t"] = 0.6
		Sfx.bank_at("ss_impact", l.global_position, 2.0)
		player.damage(24.0, l.global_position)
	if float(members[0]["u"]) >= cap - 0.05 and members[0]["on_path"] and up > cap:
		active = false
		reached.emit()


func _path_step(m: Dictionary, up: float, i: int, delta: float) -> void:
	var u: float = m["u"]
	var goal := minf(minf(up - 0.9, cap), hold_at) - i * 1.15
	var gap := goal - u
	var speed := RAMP if u > slow_from else (CATCH_UP if up - u > 11.0 else FAST)
	if _cd > 0.8:
		speed *= 0.25                                   # (a bite costs it a moment)
	m["u"] = move_toward(u, maxf(goal, 0.0), speed * delta)
	var pd := at(m["u"])
	var side := Vector3(-pd[1].z, 0.0, pd[1].x).normalized() * float(m["lane"])
	var n: Node3D = m["n"]
	n.global_position = n.global_position.move_toward(pd[0] + side, maxf(speed, 2.0) * 1.35 * delta)
	m["v"] = speed if absf(gap) > 0.05 else 0.0
	m["dir"] = pd[1] if gap >= -0.05 else -pd[1]


func _room_step(m: Dictionary, pp: Vector3, i: int, delta: float) -> void:
	var n: Node3D = m["n"]
	var side := (pp - n.global_position).cross(Vector3.UP).normalized() * float(m["lane"]) * 2.4
	var to := (pp + side - n.global_position) * Vector3(1, 0, 1)
	m["v"] = 0.0
	if to.length() < 1.1 + i * 0.5:
		m["dir"] = to.normalized() if to.length() > 0.01 else Vector3.FORWARD
		return
	var step := ROOM * delta
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var d := to.normalized().rotated(Vector3.UP, a)
		var q := n.global_position + d * maxf(step, 0.12)
		if _in_room(q) and _free(q):
			n.global_position += d * step
			m["v"] = ROOM
			m["dir"] = d
			return


func _free(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.4
	q.shape = s
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.55, 0))
	q.collision_mask = 1
	return (world.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D).intersect_shape(q, 1).is_empty()


## Turned along its way, body flat to the slope.
func _face(m: Dictionary, _moved: Vector3, delta: float) -> void:
	var n: Node3D = m["n"]
	var d: Vector3 = m.get("dir", Vector3.ZERO)
	if d.length() > 0.01:
		var want := Basis.looking_at(-d, Vector3.UP)                     # (the model faces +Z)
		var s := n.scale
		n.global_basis = Basis(n.global_basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), minf(delta * 9.0, 1.0))).scaled(s)
	m["anim_t"] = float(m["anim_t"]) - delta
	if float(m["anim_t"]) <= 0.0:
		m["anim_t"] = 0.2
		VeilCreatureLook.skitter_anim(n, "auto", float(m["v"]))


# ------------------------------------------------------------------ the door is shut on them
## They hit it, one after the other, scream, and go back down into the dark; freed far below, behind the steel.
var _out_t := 0.0
var _blows := 0
var on_blow := Callable()


func shut_out() -> void:
	active = false
	_out = true
	_out_t = 0.0
	hold_at = INF


func _tick_out(delta: float) -> void:
	_out_t += delta
	var back := _out_t > 5.0
	for i in members.size():
		var m: Dictionary = members[i]
		var n: Node3D = m["n"]
		if not is_instance_valid(n):
			continue
		if not m["on_path"]:
			m["on_path"] = true
			m["u"] = project(n.global_position)
		var goal: float = (cap - 20.0) if back else cap - 0.1 - i * 0.9
		var gap: float = goal - float(m["u"])
		m["u"] = move_toward(float(m["u"]), goal, FAST * delta)
		m["v"] = FAST if absf(gap) > 0.05 else 0.0
		var pd := at(m["u"])
		m["dir"] = -pd[1] if back else pd[1]
		n.global_position = n.global_position.move_toward(pd[0] + Vector3(-pd[1].z, 0, pd[1].x).normalized() * float(m["lane"]), FAST * 1.35 * delta)
		_face(m, Vector3.ZERO, delta)
	if not back and _blows < 4 and _out_t > 0.5 + _blows * 0.85 and float(members[0]["u"]) > cap - 0.6:
		_blows += 1
		VeilCreatureLook.skitter_anim(members[_blows % members.size()]["n"], "attack")
		members[_blows % members.size()]["anim_t"] = 0.6
		if on_blow.is_valid():
			on_blow.call(_blows)
	if back and float(members[0]["u"]) < cap - 17.0 or _out_t > 16.0:
		for m in members:
			if is_instance_valid(m["n"]):
				m["n"].queue_free()
		queue_free()
