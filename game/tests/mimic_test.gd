extends SceneTree
## Chapter 7, the voice in the mist is the Hound (chapter6.gd::_mimic): it is seen with its back to the player, it turns, it comes, it has the leg, it is clicked off, and the run follows. -- lose = not clicked.
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var lose := "lose" in OS.get_cmdline_user_args()
	var game := root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	for f in ["ch6_started", "chapter_card_7", "ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready", "ch6_eddie_following", "ch6_left_supermarket", "ch6_walk_said", "ch6_house_found", "ch6_ruth_sarah_heard",
			"ch6_ruth_sarah_choice_directions", "ch6_ruth_sarah_met", "ch6_voice_heard", "ch6_voice_choice_investigate", "ch6_voice_choice_made"]:
		game.flags[f] = true
	game.world_state["ch6"] = {"eddie": "following", "ruth_sarah": "house", "ruth_sarah_choice": "directions", "voice_choice": "investigate"}
	game.no_save = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	load("res://game/encounters/run_struggle.gd").auto = "good"
	for i in 60: await physics_frame
	var c = w.phase4.chapter5.chapter6
	var p = w.player
	p.global_position = Vector3(48.5, 0.3, -77.0)
	p.controls_enabled = true
	c.eddie.global_position = Vector3(50.5, 0.2, -77.0)
	var said: Array = []
	root.get_node("Dialogue").line_started.connect(func(_s, t, _x = null, _y = null): said.append(t)) if root.get_node("Dialogue").has_signal("line_started") else null
	var t := 0.0
	var step := 0.0
	var was := Vector3.INF
	var most := 0.0
	var scale0 := 0.0
	root.get_node("Dialogue").auto_confirm = true
	while t < 120.0 and not game.has_flag("ch6_hound_encounter_complete"):
		await process_frame
		t += 1.0 / 60.0
		var sg = w.get_node_or_null("Struggle")
		if sg and sg.active and not (lose and not sg._rescue) and fmod(t, 0.22) < 1.0 / 60.0:
			sg._prog = minf(sg._prog + 0.11, 1.0)
		if is_instance_valid(c.hound):
			scale0 = c.hound.scale.x
			if was.is_finite():
				step = c.hound.global_position.distance_to(was)
				if step > 1.2 and p.camera.is_position_in_frustum(c.hound.global_position + Vector3(0, 0.7, 0)):
					most = maxf(most, step)
			was = c.hound.global_position
	for i in 240: await process_frame
	ok("it_ends", game.has_flag("ch6_hound_encounter_complete"), "%.0f s, at %s" % [t, p.global_position])
	ok("it_had_the_leg", c.mimic_report.get("held", false) and c.mimic_report.get("won", null) == not lose, str(c.mimic_report))
	ok("it_never_jumps_in_view", most < 1.2, "%.2f m" % most)
	ok("run_over_hurdles", int(c.run_report.get("jumped", 0)) >= 1 and int(c.run_report.get("through", 1)) == 0, str(c.run_report))
	ok("ends_in_the_store", w.phase4.chapter5._in_store(w.market.to_local(p.global_position)) and not w.phase4.chapter5._doors_open and w.phase4.chapter5._in_store(w.market.to_local(c.eddie.global_position)), "%s eddie %s" % [w.market.to_local(p.global_position), w.market.to_local(c.eddie.global_position)])
	ok("hound_at_the_doors", int(w.get_node("StoreRun").report["hits"]) >= 2 and int(w.get_node("StoreRun").report["seen"]) >= 2, str(w.get_node("StoreRun").report))
	ok("alive_and_free", p.health > 0.0 and (w.conversing or (p.controls_enabled and p.look_enabled)), "%.0f talk %s" % [p.health, w.conversing])
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
