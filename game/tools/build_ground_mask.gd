extends SceneTree
## Where is open ground? One ray per 0.5 m from above through the finished town: where the first thing it meets is the filler ground (not a floor, a road,
## a porch, a car), a blade of grass can stand. Writes game/tools/ground_open.png (0.5 m a pixel, white = open), read by make_ground_map.py.
##   godot --headless --path . --script res://game/tools/build_ground_mask.gd
const X0 := -160.0
const Z0 := -160.0
const NX := 1120
const NZ := 1520


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 30:
		await physics_frame
	(w.player as Node3D).position.y = -50.0
	await physics_frame
	var space: PhysicsDirectSpaceState3D = (w as Node3D).get_world_3d().direct_space_state
	var img := Image.create(NX, NZ, false, Image.FORMAT_L8)
	var n_open := 0
	var q := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN)
	q.collision_mask = 0xFFFFFFFF
	for z in NZ:
		for x in NX:
			q.from = Vector3(X0 + (x + 0.5) * 0.5, 14.0, Z0 + (z + 0.5) * 0.5)
			q.to = Vector3(q.from.x, -1.0, q.from.z)
			var h := space.intersect_ray(q)
			if not h.is_empty() and String((h["collider"] as Node).name).begins_with("TOWN_Ground"):
				img.set_pixel(x, z, Color.WHITE)
				n_open += 1
	img.save_png("res://game/tools/ground_open.png")
	print("open cells ", n_open, " of ", NX * NZ)
	quit()
