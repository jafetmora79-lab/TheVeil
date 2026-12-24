extends SceneTree
## The pallets of the first night, pushed with the real keys: [W] moves them, letting go stops them, where the floor catches it wants clicks; they end square in their place and the player is free again.
## Then the same breaker box as Chapter 9 leaves it (a cable off): worked to the end, everything on but the dead one.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/push_task_test.gd      (overwrites user://veil_save.json)
var fails := 0


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _click() -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = d
		Input.parse_input_event(e)


func _run() -> void:
	var g := root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter5.gd").prepare(g)
	g.load_requested = true
	var w: Node = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	await frames(120)
	var p4 = w.phase4
	var p: Node3D = w.player
	for f in ["p4_loading_secured", "p4_exits_secured"]:
		g.flags.erase(f)
	var pal: Node3D = p4._pallets["loading"]
	pal.position = p4.LOADING_PALLET[0]
	var goal: Vector3 = w.market.global_transform * (p4.LOADING_PALLET[1] as Vector3)
	p.global_position = goal + Vector3(0, 0.1, 0) + (pal.global_position - goal) * 2.2
	await frames(5)
	p4._push_pallet(null, "loading")
	var task: Node = null
	for i in 600:
		await process_frame
		task = w.get_node_or_null("PushTask")
		if task != null and task._sheet != null:
			break
	ok("task_opens", task != null)
	await frames(60)
	ok("stands_when_not_pushed", task.share < 0.01, "%.3f" % task.share)
	Input.action_press("move_forward")
	var stuck := false
	var clicks := 0
	var t := 0
	while is_instance_valid(task) and t < 60 * 40:
		await process_frame
		t += 1
		if is_instance_valid(task) and task._stuck > 0:
			if not stuck:
				stuck = true
				var s0: float = task.share
				await frames(60)
				ok("caught_by_the_floor", absf(task.share - s0) < 0.02, "%.3f" % (task.share - s0))
			if t % 15 == 0:
				_click()
				clicks += 1
	Input.action_release("move_forward")
	ok("it_caught_and_wanted_clicks", stuck and clicks > 0, str(clicks))
	await frames(60)
	ok("in_its_place", pal.global_position.distance_to(goal) < 0.02, "%.3f m, %.1f s" % [pal.global_position.distance_to(goal), t / 60.0])
	ok("free_again", p.controls_enabled and p.is_physics_processing())
	var bx = p4._bx
	bx.trip([0, 3, 4, 7, 11], 3, true)
	ok("breakers_to_do", bx.todo().size() >= 5 and bx.cable, str(bx.todo()))
	load("res://game/minigames/hand_task.gd").auto = "good"
	p.controls_enabled = false
	var done: Array = []
	(func(): done.append(await bx.run(w, func(): pass))).call()
	for i in 60 * 50:
		await process_frame
		if not done.is_empty():
			break
	ok("breakers_done", done == [true] and bx.todo().is_empty() and not bx.cable and bx.up, "%s %s" % [done, bx.report])
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
