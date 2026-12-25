extends SceneTree
## The end of Chapter 11 in the mill house, and the first moment of Chapter 12: the others come in without crossing one another or the player, the watch at the window shows something, and nobody walks into
## places afterwards. Every frame: how near anybody comes to anybody, and who moves when nobody should.    -- lost (Marcus is dead), -- nors (no Ruth and Sarah)
var fails := 0
var w: Node
var game: Node
var c10: Node
var said: Array = []
var near := {}
var stray := {}
var was := {}
var still := false
func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1
func _initialize() -> void:
	_run.call_deferred()
	create_timer(400.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))
func _people() -> Dictionary:
	var out := {"Player": w.player}
	for k in c10.group():
		out[k] = c10._node(k)
	return out
func _watch() -> void:
	if w == null or not is_instance_valid(w) or c10 == null or not is_instance_valid(c10):
		return
	var ps := _people()
	var ks := ps.keys()
	for i in ks.size():
		var a: Vector3 = ps[ks[i]].global_position
		for j in range(i + 1, ks.size()):
			var b: Vector3 = ps[ks[j]].global_position
			var d := Vector2(a.x - b.x, a.z - b.z).length()
			var id := "%s-%s" % [ks[i], ks[j]]
			if absf(a.y - b.y) < 1.0 and not w.screen_dark():
				near[id] = minf(near.get(id, 99.0), d)
		if still and was.has(ks[i]) and not w.screen_dark():
			stray[ks[i]] = maxf(stray.get(ks[i], 0.0), a.distance_to(was[ks[i]]))
		if not still or w.screen_dark() or not was.has(ks[i]):
			was[ks[i]] = a
func until(c: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if c.call():
			return true
		await process_frame
	return false
func _run() -> void:
	game = root.get_node("Game")
	var a := OS.get_cmdline_user_args()
	load("res://game/chapters/setups/dev_chapter10.gd").prepare(game)
	for f in ["ch10_started", "ch10_plan_done", "ch10_car_done", "ch10_car_found", "ch10_ground_started", "ch10_ground_done", "ch10_roadblock_seen", "ch10_around_done", "ch10_creature_seen", "ch10_followed_done",
			"ch10_skitter_seen", "ch10_choice_made", "ch10_choice_help", "ch10_sarah_rested", "ch10_building_seen", "chapter_card_11"]:
		game.flags[f] = true
	if a.has("lost"):
		game.flags.erase("ch9_marcus_saved")
		game.flags["ch9_marcus_lost"] = true
	if a.has("nors"):
		game.flags["rs_refused"] = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 90: await physics_frame
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	root.get_node("Dialogue").line_shown.connect(func(sp, t, _s = null): said.append([sp, t])) if root.get_node("Dialogue").has_signal("line_shown") else null
	c10 = w.phase4_chapter10()
	ok("begins", c10 != null and c10.house != null)
	if c10 == null:
		quit(1)
		return
	print("  group ", c10.group())
	process_frame.connect(_watch)
	var i := 0
	for k in c10.group():
		var n: Node3D = c10._node(k)
		(c10.c9.follows[k]).stop()
		n.global_position = c10._hfloor(Vector3([0.6, -0.4, 1.7, 0.4][i], 0.0, [-1.6, -2.4, -2.2, -3.4][i]))
		i += 1
	c10.its["door"].set_open(true, true)
	w.player.global_position = c10._hfloor(Vector3(0.0, 0.61, 6.2))
	w.player.set_yaw_pitch(0.0, 0.0)
	w.player.activate(true)
	ok("ceiling", await until(func(): return game.has_flag("ch10_refuge_checked"), 40.0))
	near.clear()
	var press := func():
		if w.conversing:
			var e := InputEventAction.new()
			e.action = "interact"
			e.pressed = true
			root.get_node("Dialogue")._unhandled_input(e) if root.get_node("Dialogue").has_method("_unhandled_input") else null
	var tick := Timer.new()
	tick.wait_time = 0.6
	tick.autostart = true
	tick.timeout.connect(press)
	root.add_child(tick)
	ok("come_in", await until(func(): return c10.group().all(func(k): return c10.inside_room(c10._node(k)) and not w.animators[k].is_walking()), 40.0))
	print("  nearest while coming in ", near)
	ok("nobody_through_anybody", near.values().all(func(d): return d > 0.5), str(near))
	ok("talk", await until(func(): return game.has_flag("ch10_refuge_talk_done"), 60.0))
	for f in 30: await process_frame
	ok("free_after_talk", w.player.controls_enabled)
	c10._rest(null)
	ok("rested", await until(func(): return game.has_flag("ch10_refuge_rested"), 10.0))
	await until(func(): return c10._giant != null, 10.0)
	near.clear()
	was.clear()
	still = true
	ok("watch_ends", await until(func(): return game.has_flag("chapter_10_complete"), 90.0))
	ok("giant_seen", int(c10.report.get("giant_seen", 0)) >= 4, str(c10.report.get("giant_seen")))
	ok("light_in", float(c10.report.get("light_at", 0.0)) > 5.0)
	var env: Environment = w.player.camera.environment if w.player.camera.environment else w.get_viewport().world_3d.environment
	if env:
		print("  fog %.4f: at 50 m %.2f of it is left" % [env.fog_density, exp(-env.fog_density * 50.0)])
	print("  standing ", near)
	ok("nobody_in_anybodys_face", near.values().all(func(d): return d > 0.85), str(near))
	ok("next_chapter", await until(func(): return game.has_flag("ch11_started") and w.player.controls_enabled and not w.screen_dark(), 40.0))
	for f in 240: await process_frame
	print("  moved ", stray)
	ok("nobody_walks_into_places", stray.values().all(func(d): return d < 0.25), str(stray))
	print("  fog after %.4f" % env.fog_density)
	ok("air_as_before", env.fog_density > 0.03)
	ok("giant_gone", w.find_child("C10_Giant", false, false) == null)
	ok("fov_far_back", w.player.camera.far > 50.0 and w.player.is_physics_processing())
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
