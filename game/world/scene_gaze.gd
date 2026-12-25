class_name VeilSceneGaze
extends RefCounted
## THE VEIL - the player SEES what a scene is about (owner's note of 2026-12-24: an event began while they stood behind a shelf, and they were turned to face a wall).
##   await VeilSceneGaze.face(world, at, secs, {"id": "c7_pack"})
## `at`: a point or a Callable that gives one. When something stands between the eyes and it (a wall, a shelf, a person), the player first walks to the nearest place it can be seen from, on their own feet;
## then the view goes to it, softly. The caller holds the player before and lets go afterwards. {"still": true}: turn only (what is heard behind a wall, on a roof).
##   VeilSceneGaze.mark(world, id, at)     notes whether it is really seen at this moment: `log` is what the tests read (gaze_test, siege_test). Put one at every beat a scene is made for.
static var log: Array = []                ## [{id, seen, why}]
const MASK := 1


static func _people(world: Node) -> Array:
	var out: Array = []
	for k in world.animators:
		var a = world.animators[k]
		if a != null and is_instance_valid(a) and is_instance_valid(a.root) and a.root.is_inside_tree() and a.root.is_visible_in_tree():
			out.append(a.root)
	return out


## What stands between the eyes and `at` ("" = nothing). `big`: half the size of the thing itself, when it is solid (a car: 2.6).
static func blocked(world: Node, at: Vector3, eye := Vector3.INF, big := 0.45) -> String:
	var p: Node3D = world.player
	if not eye.is_finite():
		eye = p.camera.global_position
	var ex: Array[RID] = [p.get_rid()]
	var ppl := _people(world)
	for n in ppl:
		if n is CollisionObject3D:
			ex.append((n as CollisionObject3D).get_rid())
	var hit := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, MASK, ex))
	if not hit.is_empty() and (hit["position"] as Vector3).distance_to(at) > big:
		return String((hit["collider"] as Node).name)
	var d := (at - eye) * Vector3(1, 0, 1)
	var full := d.length()
	for n in ppl:                                             # (a person hides what is behind them; the one who is looked at does not)
		var to: Vector3 = (n.global_position - eye) * Vector3(1, 0, 1)
		var along := to.dot(d.normalized()) if full > 0.01 else 0.0
		if along < 0.25 or along > full - 0.7 or (to - d.normalized() * along).length() > 0.26:
			continue
		if lerpf(eye.y, at.y, along / full) < n.global_position.y + (1.7 if String(world.animators[String(n.name)].downed if world.animators.has(String(n.name)) else "") == "" else 0.5):
			return String(n.name)
	return ""


static func sees(world: Node, at: Vector3, eye := Vector3.INF, big := 0.45) -> bool:
	return blocked(world, at, eye, big) == ""


## The nearest free spot on this floor with a clear line to `at`, clear of everybody; INF when there is none.
static func find(world: Node, at: Vector3, far := 7.0, big := 0.45) -> Vector3:
	var p: Node3D = world.player
	var space := p.get_world_3d().direct_space_state
	var from := p.global_position
	var up: float = p.camera.global_position.y - from.y
	var ppl := _people(world)
	var sph := SphereShape3D.new()
	sph.radius = 0.34
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sph
	q.collision_mask = MASK
	q.exclude = [p.get_rid()]
	var r := 0.6
	while r <= far:
		for i in 20:
			var s := from + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 20.0) * r
			var fl := space.intersect_ray(PhysicsRayQueryParameters3D.create(s + Vector3(0, 0.7, 0), s - Vector3(0, 0.7, 0), MASK, [p.get_rid()]))
			if fl.is_empty():
				continue
			s.y = (fl["position"] as Vector3).y
			if ((at - s) * Vector3(1, 0, 1)).length() < 1.7 or not ppl.all(func(n): return ((n.global_position - s) * Vector3(1, 0, 1)).length() > 0.8):
				continue
			var room := true
			for h in [0.5, 1.2]:
				q.transform = Transform3D(Basis(), s + Vector3(0, h, 0))
				room = room and space.intersect_shape(q, 1).is_empty()
			if not room:
				continue
			var side := ((at - s) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * 0.16        # (not by a hair past the edge of a door frame)
			if not [Vector3.ZERO, side, -side].all(func(o): return sees(world, at, s + Vector3(0, up, 0) + o, big)):
				continue
			if not (world.npc_route(world, world.to_local(from), world.to_local(s), null, true) as Array).is_empty():
				return s
		r += 0.6
	return Vector3.INF


static func _at(v: Variant) -> Vector3:
	if v is Callable:
		var x: Variant = (v as Callable).call()
		return x if x is Vector3 else Vector3.INF
	return v


## To where `at` is in plain view, when it is not from here.
static func stand(world: Node, at: Vector3, far := 7.0, speed := 2.8, big := 0.45) -> void:
	if sees(world, at, Vector3.INF, big):
		return
	var s := find(world, at, far, big)
	if s.is_finite():
		await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, s), at, speed)


static func face(world: Node, target: Variant, secs := 0.6, o := {}) -> bool:
	var p: Node3D = world.player
	p.velocity = Vector3.ZERO
	var at := _at(target)
	if not at.is_finite():
		return false
	if not o.get("still", false):
		await stand(world, at, float(o.get("far", 7.0)), float(o.get("speed", 2.8)))
	var y0: float = p.rotation.y
	var x0: float = p.head.rotation.x
	at = _at(target)
	var v: Vector3 = (at - p.camera.global_position).normalized() if at.is_finite() else -p.global_basis.z
	secs = maxf(secs, absf(angle_difference(y0, atan2(-v.x, -v.z))) / 3.6)      # (never a jerk round)
	var t := 0.0
	while t < secs and p.is_inside_tree():
		await Game.clock.frame
		t += world.get_process_delta_time()
		at = _at(target)
		if not at.is_finite():
			break
		v = (at - p.camera.global_position).normalized()
		var k := smoothstep(0.0, 1.0, clampf(t / secs, 0.0, 1.0))
		p.set_yaw_pitch(lerp_angle(y0, atan2(-v.x, -v.z), k), lerpf(x0, clampf(asin(clampf(v.y, -1.0, 1.0)), -0.7, 0.5), k))
	if o.has("id") and at.is_finite():
		mark(world, o["id"], at)
	return at.is_finite() and sees(world, at)


static func mark(world: Node, id: String, at: Vector3, big := 0.45) -> void:
	var cam: Camera3D = world.get_viewport().get_camera_3d()
	if cam == null:
		return
	var why := blocked(world, at, cam.global_position, big)
	if why == "" and not cam.is_position_in_frustum(at):
		why = "out of the picture"
	if DisplayServer.get_name() == "headless":
		print("GAZE %s %s" % [id, "seen" if why == "" else "NOT SEEN: " + why])
	log.append({"id": id, "seen": why == "", "why": why})
	if log.size() > 60:
		log.pop_front()
