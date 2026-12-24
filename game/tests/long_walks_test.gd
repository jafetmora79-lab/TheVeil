extends SceneTree
## THE VEIL - the three walks of over 90 m that used to be empty: the birds over the road (Chapter 8), what is under the road (Chapter 11), the Shellcrawler behind (Chapter 14).
## Each: it starts by itself, it can be got through unhurt, who does nothing pays for it, a retry begins it again, and afterwards everything is as it was.  `-- birds` / `ground` / `home` for one.
var fails := 0
var world: Node
var game: Node


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(k: int) -> void:
	for i in k:
		await physics_frame


func until(c: Callable, k: int) -> bool:
	for i in k:
		if c.call():
			return true
		await physics_frame
	return c.call()


func start(n: int, flags: Array, at: Vector3, health := 100.0) -> void:
	if world:
		world.free()
		await frames(3)
	load("res://game/chapters/setups/dev_chapter%d.gd" % n).prepare(game)
	for f in flags:
		game.flags[f] = true
	game.player_state = {"in_vehicle": false, "pos": [at.x, at.y, at.z], "yaw": 0.0, "health": health}
	game.load_requested = true
	world = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(world)
	await frames(60)


func ch(n: int) -> Node:
	var c = world.phase4
	for i in range(5, n + 1):
		c = c.get("chapter%d" % i)
	return c


## Steps the player toward `to` at sprint speed with the game's own body.
func steer(to: Vector3) -> void:
	var p = world.player
	var d: Vector3 = (to - p.global_position) * Vector3(1, 0, 1)
	p.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
	Input.action_press("move_forward")
	Input.action_press("sprint")


func stop() -> void:
	Input.action_release("sprint")
	Input.action_release("move_forward")


func birds() -> void:
	await start(7, ["ch6_rested", "ch7_started", "ch7_marcus_briefing_complete", "ch7_eddie_warning_complete", "ch7_departure_complete", "ch7_walk_said"], Vector3(16, 0.3, 0.5))
	var c7 := ch(7)
	ok("birds_not_yet", c7 != null and c7.birds == null)
	world.player.global_position = Vector3(5.0, 0.3, 0.5)
	ok("birds_come", await until(func(): return c7.birds != null and c7.birds.busy, 60 * 14))
	await until(func(): return not c7.birds.busy, 60 * 10)
	ok("birds_missed_hurts", world.player.health < 100.0 and world.player.health > 0.0 and game.has_flag("ch7_birds_1"), "%.0f" % world.player.health)
	load("res://game/world/bird_snatch.gd").auto = "duck"
	var h: float = world.player.health
	world.player.global_position = Vector3(-15.0, 0.3, 0.5)
	ok("birds_again", await until(func(): return game.has_flag("ch7_birds_2"), 60 * 14))
	ok("birds_ducked_unhurt", world.player.health >= h, "%.0f" % world.player.health)
	await frames(200)
	ok("birds_twice_only", c7.birds.report["runs"] == 2 and world.player.controls_enabled, str(c7.birds.report))


func ground() -> void:
	var flags := ["ch10_started", "ch10_plan_done"]
	var c10: Node
	for way in ["still", "straight", "swerve"]:
		await start(10, flags, Vector3(4, 0.3, -46.5))
		c10 = ch(10)
		world.player.global_position = Vector3(4, 0.3, -42.5)
		ok("ground_starts_" + way, await until(func(): return c10.burrower != null and c10.burrower.running and world.player.controls_enabled, 60 * 12) and FileAccess.file_exists(game.checkpoint_path("chapter11_ground")))
		var b = c10.burrower
		var rep: Dictionary = b.report
		var pts := [Vector3(4, 0, -8), Vector3(-4, 0, -2), Vector3(-13, 0, 0)]
		var i := 0
		var t := 0
		while c10.burrower != null and t < 60 * (14 if way == "still" else 40) and world.player.health > 0.0:
			await physics_frame
			t += 1
			if way == "still" or i >= pts.size():
				stop()
				continue
			var p: Vector3 = world.player.global_position
			if ((pts[i] - p) * Vector3(1, 0, 1)).length() < 1.0:
				i += 1
				continue
			var to: Vector3 = pts[i]
			if way == "swerve":                  # round whatever lifts or stands in front, as a player does
				for m in world.get_children().filter(func(q): return q is VeilTentacleMound):
					var d: Vector3 = (m.global_position - p) * Vector3(1, 0, 1)
					var f: Vector3 = ((pts[i] - p) * Vector3(1, 0, 1)).normalized()
					if m.scale.x > 0.9 and d.length() < 5.5 and d.dot(f) > 0.0 and absf(d.dot(f.cross(Vector3.UP))) < 2.2:
						var s := -signf(d.dot(f.cross(Vector3.UP)) + 0.01)
						to = m.global_position + f.cross(Vector3.UP) * s * 2.7 + f * 0.4
						break
			steer(to)
		stop()
		print("GROUND ", way, " ", rep, " health ", world.player.health, " s ", t / 60.0)
		if way == "still":
			ok("ground_standing_hurts", int(rep["hits"]) >= 2 and int(rep["under"]) >= 2)
		elif way == "straight":
			ok("ground_straight_hurts", int(rep["ahead"]) >= 2 and int(rep["hits"]) >= 1)
			ok("ground_done", await until(func(): return game.has_flag("ch10_ground_done"), 60) and world.player.controls_enabled)
		else:
			ok("ground_swerve_gets_through", game.has_flag("ch10_ground_done") and int(rep["hits"]) <= 1 and int(rep["ahead"]) >= 2)
			await frames(60 * 6)
			ok("ground_nothing_left", world.find_children("BUR_Tentacle*", "", true, false).is_empty())
			ok("ground_all_follow", c10.group().all(func(k): return c10.c9.follows[k].active))
		ok("ground_never_more_than_three_" + way, int(rep["max_up"]) <= 3)


func home() -> void:
	var flags := ["ch13_started", "ch13_talk_done", "ch13_set_out", "ch13_district_reached", "ch13_street_seen", "ch13_crank_found", "ch13_gate_open", "ch13_crab_seen", "ch13_in_passage", "ch13_voice_heard", "ch13_chamber_reached",
		"ch13_winch_turned", "ch13_beam_moved", "ch13_entrance_open", "ch13_collapsed", "ch13_choice_made", "ch13_choice_help", "ch13_out_of_passage"]
	var at := Vector3(-133.0, 0.3, 75.6)
	for way in ["still", "run"]:
		await start(13, flags, at, 40.0 if way == "still" else 100.0)
		var c13 := ch(13)
		var seen := {"in": 0, "n": 0}
		var look := func():
			if c13.crab != null and is_instance_valid(c13.crab) and c13.chase == null and c13.crab.global_position.distance_to(world.player.global_position) < 40.0:
				seen["n"] += 1
				var cam: Camera3D = world.player.camera
				var q := PhysicsRayQueryParameters3D.create(cam.global_position, c13.crab.global_position + Vector3(0, 1.0, 0), 1, [world.player.get_rid()])
				if cam.is_position_in_frustum(c13.crab.global_position + Vector3(0, 1, 0)) and world.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					seen["in"] += 1
		physics_frame.connect(look)
		ok("home_starts_" + way, await until(func(): return c13.chase != null and world.player.controls_enabled, 60 * 14) and FileAccess.file_exists(game.checkpoint_path("chapter14_run")))
		physics_frame.disconnect(look)
		ok("home_crab_is_seen_" + way, int(seen["in"]) > 0.6 * int(seen["n"]) and int(seen["in"]) > 40, str(seen))
		if way == "still":
			ok("home_standing_is_death", await until(func(): return world.player.health <= 0.0, 60 * 14), "%.0f" % world.player.health)
			ok("home_not_done", not game.has_flag("ch13_run_done"))
			continue
		var rep: Dictionary = c13.chase.report
		var car0: Vector3 = world.find_child("C13_VEH_Pickup_Abandoned", true, false).global_position
		var D := func(p: Vector3) -> Vector3: return c13.D(p)
		var pts := [D.call(Vector3(0, 0, 45.8)), D.call(Vector3(0, 0, 38)), D.call(Vector3(0, 0, 4)), Vector3(-121, 0, 31), Vector3(-114, 0, 18), Vector3(-104, 0, 2), Vector3(-97.0, 0, 2.4)]
		var i := 0
		var t := 0
		var comp: Node3D = c13._comp()
		var was := comp.global_position
		var mx := 0.0
		var apart := INF
		while not game.has_flag("ch13_run_done") and t < 60 * 45 and world.player.health > 0.0:
			await physics_frame
			t += 1
			mx = maxf(mx, comp.global_position.distance_to(was))
			was = comp.global_position
			apart = minf(apart, 99.0 if not is_instance_valid(c13.crab) else c13.crab.global_position.distance_to(world.player.global_position))
			if i < pts.size() and ((pts[i] - world.player.global_position) * Vector3(1, 0, 1)).length() < 1.0:
				i += 1
			if i < pts.size():
				steer(pts[i])
			else:
				stop()
		stop()
		print("HOME ", rep, " s ", t / 60.0, " nearest ", apart, " comp step ", mx, " comp to player ", comp.global_position.distance_to(world.player.global_position))
		ok("home_running_gets_there", game.has_flag("ch13_run_done") and int(rep["hits"]) == 0 and world.player.health >= 100.0)
		ok("home_it_is_close", apart < 11.0, "%.1f" % apart)
		ok("home_no_jumps", mx < 0.25 and float(rep["max_step"]) < 0.25, "%.2f %.2f" % [mx, rep["max_step"]])
		ok("home_companion_there", comp.global_position.distance_to(world.player.global_position) < 9.0)
		var car: Node3D = world.find_child("C13_VEH_Pickup_Abandoned", true, false)
		ok("home_car_thrown", car.global_position.distance_to(car0) > 12.0 and absf(car.global_position.y - car0.y) < 0.05)
		ok("home_it_leaves", await until(func(): return not is_instance_valid(c13.crab), 60 * 20))
		await until(func(): return c13.c9.follows[c13.companion()].active, 60 * 5)
		ok("home_free_after", world.player.controls_enabled and world.player.is_physics_processing() and c13.c9.follows[c13.companion()].active)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	var only := Array(OS.get_cmdline_user_args())
	for n in ["birds", "ground", "home"]:
		if not only.any(func(a): return a in ["birds", "ground", "home"]) or n in only:
			await call(n)
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
