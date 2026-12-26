extends SceneTree
## The Skitter on the roof (game/encounters/roof_skitter.gd): unseen at first, its feet on the shingles, reared up at the player, on them, flung on its back, and away behind the house. `-- lose`: not clicked off in time; `-- x=4`: from there in the passage.
var fails := 0


func ok(n: String, c: bool, d: Variant = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := root.get_node("Game")
	var lose := "lose" in OS.get_cmdline_user_args()
	load("res://game/chapters/setups/dev_chapter7.gd").prepare(game)
	game.no_save = true
	game.flags.erase("egg_roof_skitter_seen")
	var w: Node = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	for i in 90: await physics_frame
	var p = w.player
	var e = w.get_node("OptionalRoofSkitterEncounter")
	e.set_process(false)
	w.set_process(false)
	load("res://game/encounters/moments.gd").auto_on_you = "bad" if lose else "good"
	p.global_position = e.house.to_global(Vector3(0.0, 0.3, 19))
	for i in 5: await physics_frame
	ok("never_from_inside_the_house_behind", not e.near_porch())
	var x := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("x="): x = float(a.get_slice("=", 1))
	p.global_position = e.house.to_global(Vector3(x, 0.3, 14.4))
	p.controls_enabled = true
	p.look_enabled = true
	w.conversing = false
	for i in 10: await physics_frame
	game.flags.erase("p3_mist")
	ok("not_before_veil", not e.eligible())
	game.flags["p3_mist"] = true
	ok("there_after_it", e.eligible() and e.near_porch())
	e.set_process(true)
	var hp: float = p.health
	var t := 0.0
	var was := Vector3.INF
	var jump := 0.0
	while (t < 1.0 or e.running) and t < 60.0:
		await process_frame
		t += 1.0 / 60.0
		if is_instance_valid(e.creature):
			var at: Vector3 = e.creature.global_position
			if was.is_finite():
				jump = maxf(jump, at.distance_to(was))
				if at.distance_to(was) > 0.6:
					print("JUMP %.2f at %.2f s, %s > %s grounded %s over %.1f" % [at.distance_to(was), t, e.house.to_local(was), e.house.to_local(at), e.grounded, e.over])
			was = at
	var r: Dictionary = e.report
	print("REPORT %.1f s %s" % [t, r])
	ok("comes_over_the_roof_unseen_at_first", r.get("unseen_at_first", false) and float(r.get("way_m", 0)) > 1.6)
	ok("feet_on_the_shingles", int(r.get("roof_contact_frames", 0)) > 60 and int(r.get("roof_miss_frames", 0)) <= 2)
	ok("rears_up", float(r.get("reared", 0)) > 0.75, r.get("reared", 0))
	ok("in_the_middle_of_the_view", float(r.get("seen_deg", 99)) < 6.0 and float(r.get("screech_deg", 99)) < 12.0)
	ok("on_them", int(w.get_node("Moments").report.get("on_you", 0)) == 1 if w.has_node("Moments") else r.has("won"))
	ok("costs_what_it_should", bool(r.get("won", false)) == not lose and (p.health == hp) == not lose and p.health > 0.0, "%.0f > %.0f" % [hp, p.health])
	ok("nothing_between_them", not r.get("fence_between", true), r.get("nearest_before_leap", 0))
	ok("thrown_on_its_back", float(r.get("on_its_back", 0)) > 0.85, r.get("on_its_back", 0))
	ok("screeches_at_them_then_away", float(r.get("faces_them", 0)) > 0.95)
	ok("no_jumps", jump < 0.9, "%.2f m in a frame" % jump)
	for i in 240: await process_frame
	ok("gone_out_of_sight", r.get("hidden_at_end", false) and not is_instance_valid(e.creature))
	ok("control_restored", p.controls_enabled and p.look_enabled and absf(p.camera.v_offset) < 0.001 and absf(p.camera.rotation.z) < 0.001 and p.global_position.distance_to(e.saved_position) < 0.5)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
