extends "res://game/tests/long_walks_test.gd"
## THE VEIL - Chapter 14: up the ladder and home, played on from the galleries (long_walks_test starts it from a save). Whatever the player does the moment control is back - runs, runs into the walls, stands on
## somebody, is hit - nobody is thrown about, carried, or goes through a wall. `-- Marcus` for one partner.
const FLAGS := ["ch13_started", "ch13_talk_done", "ch13_set_out", "ch13_district_reached", "ch13_street_seen", "ch13_crank_found", "ch13_gate_open", "ch13_crab_seen", "ch13_in_passage", "ch13_voice_heard", "ch13_chamber_reached",
	"ch13_winch_turned", "ch13_beam_moved", "ch13_entrance_open", "ch13_collapsed", "ch13_choice_made", "ch13_choice_help"]


func in_solid(n: Node3D, r: float) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), n.global_position + Vector3(0, 1.0, 0))
	var h: Array = world.get_world_3d().direct_space_state.intersect_shape(q, 1)
	return "" if h.is_empty() else String((h[0]["collider"] as Node).get_path()).right(70)


func one(who: String, how: String) -> void:
	await start(13, FLAGS, Vector3(-133.0, -44.8, 150.0))
	var c13 := ch(13)
	c13.st()["companion"] = who
	await frames(30)
	var p = world.player
	p.global_position = c13.UL(c13.LADDER + Vector3(0.9, 0.1, 0.3))
	var w: Node3D = c13._comp()
	world.place_survivor(w, c13.UL(c13.LADDER + Vector3(1.8, 0.1, 0.6)))
	await frames(5)
	c13._use_crawl(null)
	var was: Vector3 = p.global_position
	var cwas: Vector3 = w.global_position
	var bad := 0
	var walls := 0
	var astray := 0.0                                             # metres between the eyes and the body: the view was left behind at every step of the crab (world._shake), and went through houses by itself
	var high := 0.0
	var t := 0
	var told := 0
	var i := 0
	var pts: Array = c13._home_way().slice(3)
	var side := 1.0
	var topped := false
	var aloft := 0                                                # frames in a row off the ground: a jump is 40, a ride on somebody's head hundreds
	while t < 60 * 60 and p.health > 0.0 and not game.has_flag("ch13_run_done"):
		await physics_frame
		t += 1
		var out: bool = game.has_flag("ch13_out_of_passage") and p.global_position.y > -5.0 and was.y > -5.0
		var ps: float = p.global_position.distance_to(was)
		astray = maxf(astray, Vector2(p.camera.global_position.x - p.global_position.x, p.camera.global_position.z - p.global_position.z).length())
		if out:
			var g: float = p.global_position.y - c13.D(Vector3.ZERO).y
			high = maxf(high, g)
			var why := ""
			aloft = aloft + 1 if g > 1.0 else 0
			if ps > 0.5:
				why = "step %.2f" % ps
			elif aloft > 50 or g > 3.0:
				why = "height %.2f" % g
			if why != "":
				bad += 1
				if told < 8:
					told += 1
					var c := []
					for k in p.get_slide_collision_count():
						c.append(str((p.get_slide_collision(k).get_collider() as Node).name))
					print("  %s %s t %d player %s %s on %s; %s %s" % [who, how, t, p.global_position, why, c, who, w.global_position])
			var ws := in_solid(w, 0.2)
			if ws != "":
				walls += 1
				if walls < 5:
					print("  %s %s t %d %s in %s at %s, player %s" % [who, how, t, who, ws, w.global_position, p.global_position])
			if w.global_position.distance_to(cwas) > 0.3 and cwas.y > -5.0 and t % 1 == 0 and c13.chase != null:
				print("  %s %s t %d comp step %.2f" % [who, how, t, w.global_position.distance_to(cwas)])
		was = p.global_position
		cwas = w.global_position
		if not p.controls_enabled or c13.chase == null:
			stop()
			continue
		if how == "in" and not topped:               # two bodies in one spot, as the walk from the manhole can leave them
			topped = true
			p.global_position = w.global_position + Vector3(-0.12, 0.0, 0.03)
			was = p.global_position
		if how == "front" and not topped:            # right in their way as they start to run
			topped = true
			p.global_position = w.global_position + (c13.D(Vector3(0.0, 0.0, 48.0)) - w.global_position).normalized() * Vector3(1, 0, 1) * 0.62
			was = p.global_position
		if how == "ride" and not topped and i >= 1:
			topped = true
			p.global_position = w.global_position + Vector3(0.02, 1.80, 0.02)
			was = p.global_position
			i = pts.size() - 1
		if how == "top" and not topped:              # pressed up on to them, as two bodies in one spot are
			topped = true
			p.global_position = w.global_position + Vector3(0.05, 1.82, 0.05)
			was = p.global_position
		match how:
			"top", "in", "front":
				stop()
			"run", "ride":
				if topped:
					stop()
					continue
				if i < pts.size() - 1 and ((pts[i] - p.global_position) * Vector3(1, 0, 1)).length() < 1.0:
					i += 1
				steer(pts[i])
			"comp":                                  # straight into the companion, all the way
				steer(w.global_position)
				if t % 40 == 0:
					Input.action_press("jump")
				elif t % 40 == 3:
					Input.action_release("jump")
			"wild":                                  # from wall to wall
				if t % 90 == 0:
					side = -side
				steer(p.global_position + (pts[mini(i, pts.size() - 1)] - p.global_position).normalized() * 2.0 + Vector3(side * 5.0, 0, side * 2.0))
				if i < pts.size() - 1 and ((pts[i] - p.global_position) * Vector3(1, 0, 1)).length() < 5.0:
					i += 1
				if t % 70 == 0:
					Input.action_press("jump")
				elif t % 70 == 3:
					Input.action_release("jump")
			"still":
				stop()
	stop()
	Input.action_release("jump")
	print("OUT %s %s: %d frames, health %.0f, done %s, thrown %d, highest %.2f, %s in walls %d, at %s, rep %s" % [who, how, t, p.health, game.has_flag("ch13_run_done"), bad, high, who, walls, p.global_position, c13.report.get("home", {})])
	ok("ladder_%s_%s_not_thrown" % [who, how], bad == 0)
	ok("ladder_%s_%s_view_stays_with_the_body" % [who, how], astray < 0.3 and p.camera.position.length() < 0.15, "%.2f m" % astray)
	ok("ladder_%s_%s_no_walls" % [who, how], walls == 0, str(walls))


func _run() -> void:
	game = root.get_node("Game")
	var only := Array(OS.get_cmdline_user_args())
	for who in ["Marcus", "Eddie", "Ruth", "Sarah"]:
		if only.any(func(a): return a in ["Marcus", "Eddie", "Ruth", "Sarah"]) and not who in only:
			continue
		for how in ["run", "comp", "wild", "still", "top", "in", "front", "ride"]:
			if only.any(func(a): return a in ["run", "comp", "wild", "still", "top", "in", "front", "ride"]) and not how in only:
				continue
			await one(who, how)
	print("RESULT ", "PASS" if fails == 0 else "FAIL", " fails=", fails)
	quit(1 if fails else 0)
