extends SceneTree
## The back door of Chapter 9 worked with real mouse events: the pallets, then board after board, nail after nail; left off half way ([S]) and taken up again. What is worked on is on the screen, in reach, not hidden.
var game: Node
var w: Node
var c8: Node
var fails := 0
var unseen := {}


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()
	create_timer(300.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func mouse(at: Vector2, down: bool, up: bool, rel := Vector2.ZERO) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.relative = rel
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	if task(): task()._input(m)
	if down != up:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.position = at
		b.pressed = down
		if task(): task()._input(b)


func task() -> Node:
	for n in w.get_children():
		if String(n.name).contains("HandTask") and not n.is_queued_for_deletion():
			return n
	return null


## Works the hand task as a player does, until `c`.
func work(c: Callable, secs: float) -> bool:
	var t := 0.0
	var held := false
	while t < secs and not c.call():
		await process_frame
		t += 1.0 / 60.0
		var h := task()
		if h == null or h._job.is_empty():
			held = false
			continue
		var at: Vector3 = h._job.get("at", Vector3.INF)
		if h._job.has("way"):                                    # a board: hold it and draw it up
			if at.is_finite() and not h.cam.is_position_in_frustum(at):
				unseen["board"] = at
			var p: Vector2 = h.px(at)
			if not held:
				mouse(p, true, false)
				held = true
			else:
				mouse(p, true, true, Vector2(0, -9))
		else:
			if held:
				mouse(Vector2.ZERO, false, true)
				held = false
			if int(t * 60.0) % 10 == 0:                              # a nail
				var i: int = c8._nailed
				for k in 2:
					var n: Vector3 = c8.ml(c8._nail_at(i, k, 0.02))
					if not h.cam.is_position_in_frustum(n) or load("res://game/world/scene_gaze.gd").blocked(w, n, h.cam.global_position, 0.1) != "":
						unseen["nail %d %d" % [i, k]] = load("res://game/world/scene_gaze.gd").blocked(w, n, h.cam.global_position, 0.1)
				var q: Vector2 = h.px(c8.ml(c8._nail_at(i, (int(t * 60.0) / 10) % 2, 0.02)))
				mouse(q, false, false)
				mouse(q, true, false)
				mouse(q, false, true)
	if held:
		mouse(Vector2.ZERO, false, true)
	return c.call()


func until(c: Callable, secs: float) -> bool:
	for i in int(secs * 60.0):
		if c.call():
			return true
		await process_frame
	return c.call()


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/minigames/push_task.gd").auto = true
	load("res://game/chapters/setups/dev_chapter8.gd").prepare(game)
	for f in ["ch8_started", "ch8_eddie_talked", "ch8_barricade_inspected", "ch8_got_boards", "ch8_got_tape", "ch8_got_hammer", "ch8_materials_collected"]:
		game.flags[f] = true
	for k in ["repair_boards", "duct_tape", "hammer"]:
		game.add_item(k)
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 180: await process_frame
	c8 = w.phase4.chapter5.chapter6.chapter7.chapter8
	await until(func(): return w.player.controls_enabled and not w.screen_dark() and not w.conversing, 40.0)
	w.player.global_position = c8.ml(Vector3(8.6, 0.1, 15.0))
	for i in 5: await process_frame
	for k in ["boards", "tape", "hammer"]:
		c8.its["mat_" + k].taken = true
	c8.its["barricade"].interact(w.player)
	ok("pallets_against_the_door", await until(func(): return c8._pushed, 25.0) and w.phase4._pallets["back"].position.distance_to(c8.BACK_PALLET_BLOCK) < 0.02)
	ok("first_board_up", await work(func(): return c8._nailed == 1, 40.0), "nailed %d" % c8._nailed)
	ok("marcus_out_of_the_way", w.animators["Marcus"].root.global_position.distance_to(w.player.global_position) > 0.7, str(w.animators["Marcus"].root.position))
	task().quit = true                                             # leaves off
	ok("left_off", await until(func(): return w.player.controls_enabled and task() == null, 8.0) and not game.has_flag("ch8_barricade_repaired"))
	ok("one_board_stays", c8._boards_up[0].visible and not c8._boards_up[1].visible and c8.its["barricade"].prompt_text != "", c8.its["barricade"].prompt_text)
	c8.its["barricade"].interact(w.player)
	ok("taken_up_again", await work(func(): return c8._nailed == 3, 60.0), "nailed %d" % c8._nailed)
	ok("repaired", await until(func(): return game.has_flag("ch8_barricade_repaired"), 30.0) and not game.has_item("hammer") and game.has_item("duct_tape"))
	ok("all_in_sight", unseen.is_empty(), str(unseen))
	# flat on the wall: nothing of a board floats before it or is sunk into the pallets
	for b in c8._boards_up:
		var z: float = b.position.z + 0.0175
		ok("board_on_the_wall", absf(z - 17.5) < 0.01 and b.position.y - 0.09 > 1.37, str(b.position))
	await until(func(): return game.has_flag("ch8_power_failed") and w.player.controls_enabled, 20.0)
	ok("control_back", w.player.controls_enabled)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(fails)
