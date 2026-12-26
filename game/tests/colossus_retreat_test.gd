extends SceneTree
## The Colossus's street scene and the run into the stock room, played whole from the game shop's door (2026-12-24):
##   the officer is taken DURING the scene, before the eye turns to the player; the eye is a real, lidded eye the mist cannot hide; control comes back facing the way in and nothing takes it
##   away again; in the shop everybody goes through the middle of the stock-room doorway, Marcus sits down on the chair that was there from the start, nobody jumps.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/colossus_retreat_test.gd
var fails := 0


func ok(n: String, c: bool, extra := "") -> void:
	if not c:
		fails += 1
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", extra])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = root.get_node("Game")
	game.new_game()
	for f in ["intro_seen", "washed_face", "fridge_checked", "entered_car", "reached_town", "parked", "groceries_done", "deer_scare_done"]:
		game.flags[f] = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 90:
		await process_frame
	var X: Transform3D = w.game_shop.global_transform
	var p = w.player
	var chair: Node3D = w.game_shop.get_node_or_null("StockRoomChair")
	ok("chair_there_from_the_start", chair != null)
	var d_out: Vector3 = (w.game_shop.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var d_in: Vector3 = (w.game_shop.get_node("Doorways/Entrance_Inside") as Node3D).global_position
	var n := ((d_out - d_in) * Vector3(1, 0, 1)).normalized()
	p.visible = true
	p.controls_enabled = true
	p.global_position = d_in - n * 1.5
	for i in 5:
		await process_frame
	game.flags["game_bought"] = true               # (only now: the Veil comes the moment both errands are done)
	if not game.has_flag("p3_mist"):
		w._p3_start_mist()
	for i in 60 * 6:
		await process_frame
	ok("not_begun_inside", not w._encounter_running and not game.has_flag("p3_stepped_out"))
	p.global_position = d_out + n * 1.5
	# ---- the street scene
	var t := 0.0
	var dt := 1.0 / 60.0
	var started := -1.0
	var lids_shut := false
	var seen_open := false
	var over_fog := false
	var max_reveal := 0.0
	while t < 60.0:
		await process_frame
		t += dt
		if w._encounter_running and started < 0.0:
			started = t
		var tc = w.get_node_or_null("Colossus_Encounter")
		if tc:
			var e = tc.eye
			max_reveal = maxf(max_reveal, e.reveal)
			if e.reveal > 0.95 and e.lids < 0.05:
				lids_shut = true
			if e.reveal > 0.95 and e.lids > 0.9:
				seen_open = true
				over_fog = e.through_fog and e.stare.visible
		if started >= 0.0 and not w._encounter_running:
			break
	var r: Dictionary = w.enc_report
	ok("scene_is_quick", started >= 0.0 and t - started < 14.0, "%.1f s from the step outside to control" % (t - started))
	ok("officer_taken_before_the_eye_turns", r.get("snatched_before_lock", false), "run at %.1f, lock at %.1f, states %s" % [r.get("snatch_at", -1.0), r.get("lock_at", -1.0), w.living.frank_report.get("states")])
	ok("eye_shut_then_open", lids_shut and seen_open)
	ok("eye_over_the_mist", over_fog)
	ok("eye_fills_the_view", float(r.get("eye_fill", 0.0)) > 0.6 and float(r.get("eye_fill", 0.0)) < 1.0, "%.2f of the height" % float(r.get("eye_fill", 0.0)))
	ok("eye_looks_at_us", float(r.get("eye_faces", -1.0)) > 0.99, "%.3f" % float(r.get("eye_faces", -1.0)))
	ok("hud_back_with_the_control", w.hud.dot.visibility_layer == 1 and w.hud.surv.visibility_layer == 1)
	print("STATE cine %s busy %s cam %s outdoors %s flags %s" % [w._cine, w.living._busy, root.get_viewport().get_camera_3d().name, w._outdoors(), game.has_flag("p3_back_inside")])
	ok("control_back", p.controls_enabled and p.camera.current)
	var look: Vector3 = -p.camera.global_basis.z
	var to_in: Vector3 = ((d_in - p.global_position) * Vector3(1, 0, 1)).normalized()
	ok("facing_the_way_in", (look * Vector3(1, 0, 1)).normalized().dot(to_in) > 0.95, "%s, the way in %s, from %s" % [look, to_in, X.affine_inverse() * p.global_position])
	# ---- three seconds in the street: nothing takes the player in hand
	var held := 0
	for i in 180:
		await process_frame
		if not p.controls_enabled or w.get("_cine") != null:
			held += 1
	ok("never_held_after_get_inside", held == 0, "%d frames" % held)
	# ---- back in
	p.global_position = d_in - n * 0.8
	var rep: Dictionary = w.seated_report
	var worst := {"Eddie": 0.0, "Marcus": 0.0}
	var jump := {"Eddie": 0.0, "Marcus": 0.0, "view": 0.0}
	var last := {"view": p.camera.global_position}
	var who_jump := {}
	t = 0.0
	while t < 40.0 and not rep.get("seated", false):
		await process_frame
		if fmod(t, 0.5) < dt and OS.has_environment("WHERE"):
			print("WHERE %.1f E %s M %s P %s" % [t, w.game_shop.to_local(w.eddie.global_position), w.game_shop.to_local(w.marcus.global_position) if w.marcus else null, w.game_shop.to_local(p.global_position)])
		t += dt
		if not w.game_shop.get_node_or_null("StockRoomChair"):
			ok("chair_stays", false)
		for k in ["Eddie", "Marcus"]:
			if not w.animators.has(k) or w.animators[k].root.get_parent() != w.game_shop:
				continue
			var l: Vector3 = X.affine_inverse() * w.animators[k].root.global_position
			if l.z > 8.15 and l.z < 8.7:
				worst[k] = maxf(worst[k], absf(l.x + 1.98))
			if last.has(k):
				var m := (l - (last[k] as Vector3)).length()
				if m > jump[k]:
					jump[k] = m
					who_jump[k] = [t, last[k], l]
			last[k] = l
		var cam := root.get_viewport().get_camera_3d()
		if last.has("view"):
			var vm := cam.global_position.distance_to(last["view"])
			if vm > jump["view"]:
				jump["view"] = vm
				who_jump["view"] = [t, X.affine_inverse() * (last["view"] as Vector3), X.affine_inverse() * cam.global_position]
		last["view"] = cam.global_position
	print("REPORT ", rep, "  seated after %.1f s" % t)
	ok("middle_of_the_doorway", worst["Marcus"] < 0.2 and worst["Eddie"] < 0.2, str(worst))
	ok("nobody_jumps", jump["Eddie"] < 0.2 and jump["Marcus"] < 0.2 and jump["view"] < 0.25, "%s %s" % [jump, who_jump])
	ok("nobody_put_inside", not rep.has("snapped_inside"))
	ok("retreat_is_quick", t < 16.0, "%.1f s from the shop door to everybody sitting" % t)
	for i in 90:
		await process_frame
	var a = w.animators["Marcus"]
	var hip := -1
	for b in ["Hips", "mixamorig_Hips", "mixamorig:Hips", "Pelvis"]:
		if a.skel.find_bone(b) >= 0:
			hip = a.skel.find_bone(b)
	var h: Vector3 = X.affine_inverse() * (a.skel.global_transform * a.skel.get_bone_global_pose(hip)).origin
	var off: Vector3 = h - w.SEAT_DOCS
	ok("marcus_on_the_chair", hip >= 0 and Vector2(off.x, off.z).length() < 0.16 and off.y > 0.4 and off.y < 0.72, "hips %s from the chair's middle" % off)
	ok("clear_of_the_boxes", w.SEAT_DOCS.x - 0.3 > -4.76 + 0.1)
	# ---- the talk, the dark, 2 HOURS LATER, the lights across the street: all the way through (the game used to close here on some machines: town_destruction.gd)
	t = 0.0
	var slow := 0
	root.get_node("Dialogue").auto_confirm = true
	while t < 150.0 and not rep.get("lights_talk", false):
		var t0 := Time.get_ticks_msec()
		await process_frame
		t += dt
		if game.has_flag("p3_two_hours_later"):
			slow = maxi(slow, Time.get_ticks_msec() - t0)
	ok("through_the_two_hours", rep.get("lights_talk", false) and rep.get("time_skip", false), "%.0f s, longest frame after the skip %d ms" % [t, slow])
	for i in 60:
		await process_frame
	ok("control_after_the_skip", p.controls_enabled)
	print("PRINTS ", JSON.stringify(root.get_node("Game").world_state.get("colossus_prints", [])))
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
