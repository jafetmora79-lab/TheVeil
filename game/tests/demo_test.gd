extends SceneTree
## THE VEIL - the DEMO build's rules (run with `-- --demo`): the menu has no chapters / preview / trailer, the
## review mode is off, chapter select is locked, and the end after "2 HOURS LATER" shows the end card, clears the
## demo save and goes back to the main menu.  godot --headless --path . --script res://game/tests/demo_test.gd -- --demo
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var game = root.get_node("Game")
	var demo = load("res://game/demo/demo.gd")
	ok("demo_active", demo.active())
	ok("chapters_locked", not load("res://game/chapters/chapter_select.gd").unlocked())
	ok("no_trailer", not load("res://game/trailer/trailer_mode.gd").wanted())
	change_scene_to_file("res://game/scenes/MainMenu.tscn")
	await _frames(30)
	var labels: Array = []
	for b in current_scene.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree():
			labels.append((b as Button).text)
	var up: Array = labels.map(func(t): return String(t).to_upper())
	ok("menu_locked", not up.any(func(t): return t.contains("CHAPTERS") or t.contains("PREVIEW") or t.contains("TRAILER"))
		and up.any(func(t): return t.contains("NEW GAME")), str(labels))
	game.new_game()
	change_scene_to_file("res://game/scenes/World.tscn")
	await _frames(120)
	var w = current_scene
	ok("no_review_mode", w.get_node_or_null("ReviewMode") == null)
	ok("demo_end_node", w.get_node_or_null("DemoEnd") != null)
	game.save_game()
	game.set_flag("p3_two_hours_later")
	var d = w.get_node_or_null("DemoEnd")
	var t := 0
	while t < 600 and not (d and is_instance_valid(d) and d.get_tree().paused):
		await process_frame
		t += 1
	ok("end_card_shown", d != null and is_instance_valid(d) and d.shown and paused)
	var e := InputEventKey.new()
	e.keycode = KEY_SPACE
	e.pressed = true
	d._input(e)
	t = 0
	while t < 300 and (current_scene == w or current_scene == null):
		await process_frame
		t += 1
	ok("back_to_menu", current_scene != null and current_scene.scene_file_path == "res://game/scenes/MainMenu.tscn" and not paused)
	ok("demo_save_cleared", not game.has_save())
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
