extends SceneTree
## The shelters keep the player in while the story is indoors: shut doors at every indoor step, from the inside they answer instead of opening, from the outside they open.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/shelter_doors_test.gd -- 10      (one of: 5 - 14 = the set-up)
var fails := 0
var game: Node
var world: Node


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	var a := OS.get_cmdline_user_args()
	var ch := int(a[0]) if a.size() > 0 else 12
	load("res://game/chapters/setups/dev_chapter%d.gd" % ch).prepare(game)
	world = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(world)
	await frames(60 * 6)
	var t := 0
	while (not world.player.controls_enabled or root.get_node("Dialogue").is_busy()) and t < 60 * 90:
		var ch_ui = world.phase4.choice
		if ch_ui.is_open():
			ch_ui.pick(ch_ui.options.size() - 1 if ch_ui.get("options") is Array else 0)
		await physics_frame
		t += 1
	print("STEP ", ch, " ", game.current_step().get("id", ""), " player ", world.player.global_position.snapped(Vector3.ONE * 0.1))
	if ch <= 9:
		await _store()
	else:
		await _house()
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(0 if fails == 0 else 1)


func _store() -> void:
	var ex = world.expedition
	var c5 = world.phase4.chapter5
	ok("in_store", ex.in_store())
	ok("doors_shut", not c5._doors_open)
	ok("step_is_indoors", not game.current_step().get("away", false), str(game.current_step().get("id", "")))
	ex.continue_story()
	await frames(120)
	ok("continue_story_keeps_them_shut", not c5._doors_open and not ex.story_departure)
	ok("menu_says_not_yet", String(ex.menu_options()["labels"][0]).contains("not yet"), str(ex.menu_options()["labels"]))


func _house() -> void:
	var n := 0
	if game.current_step().get("id", "") == "c10_eddie":          # (the set-up leaves the player on the porch; the story ends the chapter before in the living room)
		for k in world.get_children():
			if is_instance_valid(k) and k is VeilDoorKeeper and String(k.held.call()) != "":
				world.player.global_position = k.house.to_global(Vector3(k.house.to_local(k.door.focus_point()).x, 0.7, k.inside_z + 2.6))
				break
		await frames(30)
	for k in world.get_children():
		if not is_instance_valid(k) or not (k is VeilDoorKeeper) or k.why() == "":
			continue
		n += 1
		var d: Interactable = k.door
		ok("held_%s_shut" % k.name, not d.is_open, str(k.why()))
		d.interact(world.player)
		await frames(90)
		ok("held_%s_answers" % k.name, not d.is_open)
		d.set_open(true)                                # something left it standing open: it is pulled to again
		await frames(60 * 4)
		ok("held_%s_pulled_shut" % k.name, not d.is_open)
		var was: Vector3 = world.player.global_position     # whoever is out there gets in
		var out: Vector3 = k.house.to_global(Vector3(k.house.to_local(d.focus_point()).x, 0.7, k.inside_z + k.out_sign * 1.2))
		world.player.global_position = out
		ok("opens_from_outside_%s" % k.name, k.why() == "")
		world.player.global_position = was
	ok("a_door_is_held", n > 0, "%d at step %s" % [n, game.current_step().get("id", "")])
