extends SceneTree

const CS := preload("res://game/chapters/chapter_select.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	var bak = FileAccess.get_file_as_string(game.SAVE_PATH) if FileAccess.file_exists(game.SAVE_PATH) else null
	CS.prepare(game, 13)
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 300:
		await process_frame
	var c12 = w.find_child("Chapter12", true, false)
	print("c12 ", c12 != null, " companion ", c12.companion() if c12 else "-")
	var k: String = c12.companion()
	var eddie: Node3D = c12._node(k)
	var c10 = c12.c10
	# coming back: everything before the return done, the companion following
	game.flags["ch12_left_station"] = true
	c12.c9._start_follow(k)
	w.player.global_position = c10.hl(Vector3(0.6, 0.7, 2.0))
	await process_frame
	w.player.global_position = c10.hl(Vector3(0.6, 0.7, 5.2))
	var space = w.get_world_3d().direct_space_state
	var worst := 0.0
	var talk_while_walking := false
	for i in 40:
		for j in 15:
			await process_frame
		var p := eddie.global_position
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p + Vector3(0, -2, 0), 1)
		q.exclude = [(eddie as CollisionObject3D).get_rid()]
		var h = space.intersect_ray(q)
		var an = w.animators.get(k)
		if not h.is_empty():
			worst = minf(worst, p.y - (h.position as Vector3).y)
		if w.get("conversing") and an.is_walking():
			talk_while_walking = true
		if i % 4 == 0: print("t=%.1f %s pos %s local %s ground_gap %s seated %s walking %s returned %s talk %s busy %s" % [i * 0.25, k, p, c10.house.to_local(p),
			("%.2f" % (p.y - (h.position as Vector3).y)) if not h.is_empty() else "none", an.get("seated"), an.is_walking(),
			game.has_flag("ch12_returned"), w.get("conversing"), c12._busy])
	print("SUMMARY worst_ground_gap %.2f talk_while_walking %s route %s walk_s %s" % [worst, talk_while_walking, c12.report.get("return_route"), c12.report.get("return_walk_s")])
	if bak != null:
		var f := FileAccess.open(game.SAVE_PATH, FileAccess.WRITE)
		f.store_string(bak)
		f.close()
	quit()
