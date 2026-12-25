class_name VeilSceneWalk
extends RefCounted
## THE VEIL - a scene walks the player: along `pts` (world points, clear ground), feet on the floor, the head going with the steps, the view on `look` (or, without one, the way ahead). The caller holds
## the player before and after. Every step is short and seen: nothing jumps.
## The way from where the player stands to `to`, round what is in it.
static func way(world: Node, to: Vector3) -> Array:
	var p: Node3D = world.player
	var r: Array = world.npc_route(world, world.to_local(p.global_position), world.to_local(to), null, true)
	return r.map(func(q): return world.to_global(q)) if not r.is_empty() else [to]


## The collisions are off while a scene walks the player: a straight line through a wall is taken round it instead (the wall inside the supermarket's doors: owner's note of 2026-12-25).
static func _round_walls(world: Node, pts: Array) -> Array:
	var out: Array = []
	var from: Vector3 = world.player.global_position
	for q in pts:
		if walled(world, from, q):
			var r: Array = world.npc_route(world, world.to_local(from), world.to_local(q), null, true)
			r = r.map(func(x): return world.to_global(x))
			if r.size() > 1 and ((r[-1] - q) * Vector3(1, 0, 1)).length() < 0.6:
				out.append_array(r)
				from = r[-1]
				continue
		out.append(q)
		from = q
	return out


## Is there something solid (not a person) on the straight line?
static func walled(world: Node, a: Vector3, b: Vector3) -> bool:
	var ex: Array[RID] = [world.player.get_rid()]
	for h in [0.6, 1.2]:
		for i in 6:
			var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, h, 0), Vector3(b.x, a.y, b.z) + Vector3(0, h, 0), 1, ex))
			if hit.is_empty():
				break
			if not (hit["collider"] is VeilSurvivorBody):
				return true
			ex.append(hit["rid"])
	return false


static func lead(world: Node, pts: Array, look := Vector3.INF, speed := 1.7, low := 0.0) -> void:
	var p: Node3D = world.player
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	var cam: Camera3D = p.camera
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var t := 0.0
	var v := 0.0
	var step_at := 0.35
	for q in _round_walls(world, pts):
		while p.is_inside_tree() and p.health > 0.0:
			var d: Vector3 = (q - p.global_position) * Vector3(1, 0, 1)
			if d.length() < 0.06:
				break
			await Game.clock.frame
			var dt := minf(world.get_process_delta_time(), 0.05)
			v = move_toward(v, speed, 5.0 * dt)
			t += dt * v
			var n: Vector3 = p.global_position + d.normalized() * minf(v * dt, d.length())
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(n + Vector3(0, 0.7, 0), n - Vector3(0, 1.2, 0), 1))
			if hit and (hit["normal"] as Vector3).y > 0.6:
				n.y = lerpf(p.global_position.y, (hit["position"] as Vector3).y, minf(1.0, dt * 10.0))
			p.global_position = n
			var to: Vector3 = (look - cam.global_position) if look.is_finite() else d + Vector3(0, -0.05, 0)
			to = to.normalized()
			var k := 1.0 - exp(-5.0 * dt)
			var turn := clampf(angle_difference(p.rotation.y, atan2(-to.x, -to.z)) * k, -4.2 * dt, 4.2 * dt)      # (never a jerk round)
			p.set_yaw_pitch(p.rotation.y + turn, lerpf(p.head.rotation.x, clampf(asin(clampf(to.y, -1.0, 1.0)), -0.6, 0.5), k))
			cam.v_offset = lerpf(cam.v_offset, sin(t * 4.4) * 0.022 - low, minf(1.0, dt * 8.0))
			if t > step_at:
				step_at = t + 0.72
				Sfx.play("step", p.global_position, -8.0, randf_range(0.92, 1.08))
	p.velocity = Vector3.ZERO
	p.set_physics_process(true)
	if low <= 0.0:
		var tw := cam.create_tween()
		tw.tween_property(cam, "v_offset", 0.0, 0.25)
