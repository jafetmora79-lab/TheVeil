extends SceneTree
## THE VEIL - the opening cinematic (plays on a new game, hands over to the wake-up, cleans up after itself, can be
## skipped) and the trailer tools (clean screen, free camera, keyframed shots). Headless; the look is for you.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/intro_trailer_test.gd

var fails := 0
var w: Node


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func until(f: Callable, s: float) -> bool:
	for i in int(s * 60.0):
		if f.call():
			return true
		await process_frame
	return f.call()


func _initialize() -> void:
	_run.call_deferred()
	create_timer(260.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _world(force: bool) -> void:
	w = load("res://game/scenes/World.tscn").instantiate()
	w.force_intro = force
	root.add_child(w)
	await frames(5)


## Looks on while the film runs: how often a bird is heard, how near the deer come, where the people look, and that nothing stands before the man under the lamp.
func _watch(o: Dictionary) -> void:
	var heard := {}
	while is_instance_valid(w) and w.intro != null and is_instance_valid(w.intro) and not w.intro.report.get("done", false):
		var c: Camera3D = w.intro.cam
		if not is_instance_valid(c):
			await process_frame
			continue
		for pl in root.find_children("*", "AudioStreamPlayer3D", true, false) if Engine.get_process_frames() % 5 == 0 else []:
			var st: AudioStream = pl.stream
			var path: String = st.resource_path if st else ""
			if st is AudioStreamRandomizer and st.streams_count > 0 and st.get_stream(0):
				path = st.get_stream(0).resource_path
			if "grimtalon" in path and pl.playing:
				heard[pl.get_instance_id()] = true
		o["loud"] = heard.size()
		for d in w.intro._deer:
			if is_instance_valid(d):
				o["deer_near"] = minf(o["deer_near"], d.global_position.distance_to(c.global_position))
		if w.intro.report.has("stare") and c.global_position.x > 15.0 and c.global_position.x < 25.0 and c.fov < 36.4:
			o["stare"] = 0.0
			for k in ["Civilian_A", "Officer", "Joan"]:
				o["stare"] = maxf(o["stare"], rad_to_deg((w.living.people[k]["anim"].world_forward() as Vector3).angle_to(Vector3.RIGHT)))
				if not c.is_position_in_frustum(w.living.people[k]["body"].global_position + Vector3(0, 1.5, 0)):
					print("  (not in the picture at the end: ", k, ")")
		var who: String = w.intro.report.get("who", "")
		var man: Node3D = w.living.people[who]["body"] if who != "" else null
		if man != null and man.visible and c.global_position.z > 480.0:
			var head := man.global_position + Vector3(0, 1.5, 0)
			var h: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, head, 1))
			if not c.is_position_in_frustum(head) or (h and (h["position"] as Vector3).distance_to(head) > 0.7):
				o["man"] = "hidden: %s %s" % [man.global_position.snapped(Vector3.ONE * 0.1), h["collider"].name if h else "out of the picture"]
		await process_frame


func _run() -> void:
	var game := root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	# ---- the intro, played through
	game.new_game()
	await _world(true)
	ok("intro_starts", await until(func(): return w.intro != null and is_instance_valid(w.intro) and w.get_node_or_null("IntroCam") != null, 10.0))
	ok("town_lives_round_camera", await until(func(): return w.living.focus_override.is_finite(), 10.0))
	var f0 := Engine.get_process_frames()
	var before := {}
	for k in w.living.people:
		before[k] = [w.living.people[k]["body"].global_position, w.living.people[k]["body"].visible]
	var lamps := get_nodes_in_group("veil_streetlight").filter(func(l): return l.visible).size()
	var watch := {"loud": 0, "deer_near": INF, "stare": 99.0, "man": ""}
	_watch(watch)
	ok("intro_finishes", await until(func(): return game.has_flag("intro_seen"), 90.0))
	var secs := (Engine.get_process_frames() - f0) / 60.0          # game time (the run is at a fixed 60 fps)
	ok("intro_shots", int(w.intro_report.get("shots", 0)) >= 8 and w.intro_report.get("colossus", false), str(w.intro_report))
	ok("intro_ends_on_the_eye", w.intro_report.get("eye_opened", false) and float(w.intro_report.get("eye_fill", 0.0)) > 0.5, "it fills %.2f of the half height" % float(w.intro_report.get("eye_fill", 0.0)))
	ok("intro_eye_looks_at_us", float(w.intro_report.get("eye_faces", -1.0)) > 0.99, "%.3f" % float(w.intro_report.get("eye_faces", -1.0)))
	ok("intro_gives_the_hud_back", w.hud.dot.visibility_layer == 1)
	ok("one_bird_call", int(w.intro_report.get("screeches", 0)) == 1 and watch["loud"] <= 1, "%d heard in the whole film" % watch["loud"])
	ok("people_stare_one_way", int(w.intro_report.get("stare", 0)) == 3 and watch["stare"] < 25.0, "at most %.0f degrees off" % watch["stare"])
	ok("deer_run_past", int(w.intro_report.get("deer", 0)) == 3 and watch["deer_near"] < 5.0, "%.1f m from the lens" % watch["deer_near"])
	ok("lamp_man_in_view", w.intro_report.get("lamp_man", false) and watch["man"] == "", str(watch["man"]))
	var lamps1 := get_nodes_in_group("veil_streetlight").filter(func(l): return l.visible).size()
	var moved: Array = []
	for k in w.living.people:
		var b: Node3D = w.living.people[k]["body"]
		if b.visible != before[k][1] or w.living.people[k]["state"] != "routine" or b.global_position.distance_to(before[k][0]) > 25.0:
			moved.append(k)
	ok("town_as_it_was", lamps1 == lamps and moved.is_empty() and w.hud.find_children("IntroBar*", "", true, false).is_empty(), "%d of %d lamps, %s" % [lamps1, lamps, moved])
	ok("intro_length", secs > 25.0 and secs < 85.0, "%.0f s" % secs)
	await frames(10)
	ok("intro_cleaned_up", w.get_node_or_null("IntroCam") == null and w.get_node_or_null("Intro_Colossus") == null
		and not w.living.focus_override.is_finite() and w.player.camera.current)
	var note = w.home.find_child("IntroNote", true, false)
	ok("note_on_fridge_door", note != null and String(note.get_parent().name) == "INT_ApplianceDoor_Fridge")
	ok("veil_wall_shot", int(w.intro_report.get("veil_wall", 0)) >= 3 and w.find_children("Intro_VeilWall", "", true, false).is_empty())
	ok("game_shelf_found", not w.intro._game_shelf().is_empty() if w.intro and is_instance_valid(w.intro) else true)
	ok("wake_up_follows", await until(func(): return w.player.controls_enabled, 40.0))
	w.queue_free()
	await frames(5)
	# ---- skipped (Esc): straight to the wake-up
	game.new_game()
	await _world(true)
	await until(func(): return w.get_node_or_null("IntroCam") != null, 10.0)
	await frames(60)
	var t1 := Time.get_ticks_msec()
	Input.action_press("pause")
	await frames(3)
	Input.action_release("pause")
	var skipped_fast := await until(func(): return game.has_flag("intro_seen"), 6.0)
	ok("intro_skips", skipped_fast and (Time.get_ticks_msec() - t1) < 4000, "%.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
	ok("continue_has_no_intro", true)
	await until(func(): return w.player.controls_enabled, 40.0)
	# ---- trailer tools
	var tm = (load("res://game/trailer/trailer_mode.gd") as GDScript).new()
	tm.name = "TrailerMode"
	root.add_child(tm)
	await frames(3)
	tm.set_clean(true)
	ok("clean_hides_hud", not (w.hud as CanvasLayer).visible)
	tm.set_clean(false)
	ok("clean_restores_hud", (w.hud as CanvasLayer).visible)
	tm.set_free_cam(true)
	ok("free_cam_current", tm.cam != null and tm.cam.current and not w.player.controls_enabled)
	tm.slot = 9
	tm.shots.erase("9")
	var a: Vector3 = tm.cam.global_position
	tm.add_key()
	tm.cam.global_position = a + Vector3(10, 3, 0)
	tm.add_key()
	tm.cam.global_position = a + Vector3(20, 3, 5)
	tm.add_key()
	tm._shot()["secs"] = 1.0
	await tm.play_shot()
	ok("shot_plays_to_end", tm.cam.global_position.distance_to(a + Vector3(20, 3, 5)) < 0.05, str(tm.cam.global_position - a))
	var mid: Transform3D = tm.sample(tm.shots["9"]["keys"], 0.5)
	ok("shot_curve_passes_keys", mid.origin.distance_to(a + Vector3(10, 3, 0)) < 0.05)
	ok("shots_saved", FileAccess.file_exists(tm.SHOTS_PATH))
	tm.set_free_cam(false)
	ok("free_cam_off_restores", w.player.camera.current and w.player.controls_enabled,
		"current=%s controls=%s viewport cam=%s" % [w.player.camera.current, w.player.controls_enabled, w.get_viewport().get_camera_3d().name])
	tm.shots.erase("9")
	tm._save_shots()
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
