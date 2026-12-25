extends SceneTree
## The couch in the back office can be slept on after a finished chapter ([E] Sleep) and for a day waited out.
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var game := root.get_node("Game")
	var a := OS.get_cmdline_user_args()
	var n := 6
	for s in a:
		if s.is_valid_int(): n = int(s)
	load("res://game/chapters/setups/dev_chapter%d.gd" % n).prepare(game)
	game.no_save = true
	for f in {6: ["ch6_started", "chapter_card_7", "ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready", "ch6_eddie_following", "ch6_left_supermarket", "ch6_walk_said", "ch6_house_found", "ch6_ruth_sarah_heard",
			"ch6_ruth_sarah_choice_directions", "ch6_ruth_sarah_met", "ch6_voice_heard", "ch6_voice_choice_retreat", "ch6_voice_choice_made", "ch6_voice_resolved", "ch6_hound_encounter_started", "ch6_hound_encounter_complete", "ch6_return_said",
			"ch6_returned_to_supermarket", "chapter_6_complete"]}.get(n, []):
		game.flags[f] = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 150: await physics_frame
	var p4 = w.phase4
	var it = p4.rest.interactable
	w.player.global_position = w.market.to_global(p4.BEDROLL + Vector3(0, 0.3, -1.2))
	w.player.controls_enabled = true
	for i in 90: await physics_frame
	if n == 6:
		ok("couch_offers_sleep", it.prompt_text == "[E] Sleep" and it.collision_layer == 8, "%s layer %d step %s" % [it.prompt_text, it.collision_layer, game.current_step().get("id", "")])
	else:
		ok("couch_offers_rest", it.prompt_text == p4.EXTRA and it.collision_layer == 8, "%s layer %d step %s" % [it.prompt_text, it.collision_layer, game.current_step().get("id", "")])
	var nights: int = (game.world_state.get("shelter_nights", {}) as Dictionary).size()
	it.used.emit(w.player)
	var t := 0.0
	var dark := false
	while t < 40.0:
		await process_frame
		t += 1.0 / 60.0
		if p4.choice.is_open():
			p4.choice.pick(0) if p4.choice.has_method("pick") else p4.choice._choose(0)
		dark = dark or p4.rest.get("_busy") == true or w.hud.presenting
		if n == 6 and game.has_flag("ch6_rested"): break
		if n != 6 and (game.world_state.get("shelter_nights", {}) as Dictionary).size() > nights: break
	ok("sleeps", (game.has_flag("ch6_rested") if n == 6 else (game.world_state.get("shelter_nights", {}) as Dictionary).size() > nights), "%.0f s, busy seen %s" % [t, dark])
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
