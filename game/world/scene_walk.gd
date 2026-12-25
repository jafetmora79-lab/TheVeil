class_name VeilSceneWalk
extends RefCounted
## THE VEIL - a scene walks the player: along `pts` (world points, clear ground), feet on the floor, the head going with the steps, the view on `look` (or, without one, the way ahead). The caller holds
## the player before and after. Every step is short and seen: nothing jumps.
## The way from where the player stands to `to`, round what is in it.
static func way(world: Node, to: Vector3) -> Array:
	var p: Node3D = world.player
	var r: Array = world.npc_route(world, world.to_local(p.global_position), world.to_local(to), null, true)
	return r.map(func(q): return world.to_global(q)) if not r.is_empty() else [to]


static func lead(world: Node, pts: Array, look := Vector3.INF, speed := 1.7, low := 0.0) -> void:
	var p: Node3D = world.player
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	var cam: Camera3D = p.camera
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var t := 0.0
	var v := 0.0
	var step_at := 0.35
	for q in pts:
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
