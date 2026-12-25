extends SceneTree
## The click-to-run chases of Chapters 7 and 8 in the real town (run_struggle.gd): from wherever the player may be when they begin, the way goes round every wall; the hurdles are jumped with [SPACE];
## missed, they cost time and a bruise. -- 7 | 8 | bad
var fails := 0
var world: Node
var game: Node
var w8 := false


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


## What lies in the way lies ACROSS it, and there is room to get up from one before the next.
var lengthwise := 0
var close := 0


func _across(rs: Node) -> void:
	var us: Array = []
	for h in rs.hurdles:
		us.append(h["u"])
		if h["n"] != null:
			var d: Vector3 = rs._at(h["u"])[1]
			var b: AABB = rs._box(h["n"])
			if rs._reach(b, d) > rs._reach(b, Vector3(-d.z, 0, d.x)):
				lengthwise += 1
	us.sort()
	for i in range(1, us.size()):
		if us[i] - us[i - 1] < 13.0:
			close += 1


func _plan(from: Vector3, pts: Array, cap := -1) -> Dictionary:
	world.player.global_position = from
	world.player.set_yaw_pitch(PI * 0.5, 0.0)
	await physics_frame
	await physics_frame
	var rs = load("res://game/encounters/run_struggle.gd").new()
	world.add_child(rs)
	var full: Array = [from] + pts
	rs.prepare(world, full, cap)
	var r: Dictionary = rs.report.duplicate()
	r["way"] = (rs._planned["pts"] as Array).map(func(p): return Vector2(p.x, p.z).snapped(Vector2(0.1, 0.1)))
	r["u"] = rs.hurdles.map(func(h): return snappedf(h["u"], 0.1))
	_across(rs)
	for h in rs.hurdles:
		if h["n"] != null:
			h["n"].queue_free()
	rs.queue_free()
	return r


func _go() -> void:
	game = root.get_node("Game")
	var a := "_".join(OS.get_cmdline_user_args())
	w8 = a.contains("8")
	var bad := a.contains("bad")
	load("res://game/chapters/setups/dev_chapter%d.gd" % (7 if w8 else 6)).prepare(game)
	game.no_save = true
	world = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(world)
	for i in 90: await physics_frame
	var c5: Node = world.phase4.chapter5
	var RS = load("res://game/encounters/run_struggle.gd")
	RS.auto = "bad" if bad else "good"
	var c: Node
	var starts: Array = []
	if w8:
		c = c5.chapter6.chapter7
		for z in [-6.0, 0.0, 6.0]:
			for x in [-41.0, -34.0]:
				starts.append(Vector3(x, 0.2, z))
	else:
		c = c5.chapter6
		for x in [44.0, 47.0, 50.0]:
			for z in [-75.6, -77.0, -78.4]:
				starts.append(Vector3(x, 0.2, z))
	for s in starts:
		var probe = RS.new()
		probe.world = world
		probe.player = world.player
		world.add_child(probe)
		var free: bool = probe._solid(s) == 0
		probe.queue_free()
		if not free:
			continue
		var r: Dictionary
		if w8:
			world.player.global_position = s
			await physics_frame
			c._plan_run()
			r = c.run_report.duplicate()
			r["way"] = c._run_rs._path.map(func(p): return Vector2(p.x, p.z).snapped(Vector2(0.1, 0.1)))
			r["u"] = c._run_rs.hurdles.map(func(h): return snappedf(h["u"], 0.1))
			_across(c._run_rs)
			for h in c._run_rs.hurdles:
				if h["n"] != null: h["n"].free()
			c._run_rs.free()
		else:
			var rp: Dictionary = c.run_points(s)
			r = await _plan(s, rp["pts"].slice(1), rp["door"] - 1)
		ok("way_%d_%d" % [s.x, s.z], int(r["through"]) == 0, str(r))
	ok("hurdles_lie_across_the_way", lengthwise == 0, str(lengthwise))
	ok("room_between_the_hurdles", close == 0, str(close))
	# one of them run through
	var p: Node3D = world.player
	p.health = 100.0
	p.global_position = Vector3(-38.0, 0.2, 0.0) if w8 else Vector3(44.0, 0.2, -76.6)
	await physics_frame
	var beast := Node3D.new()
	world.add_child(beast)
	beast.global_position = p.global_position + Vector3(-7, 0, 0)
	var rs: Node
	var pts2: Array = []
	var cap := 0
	if w8:
		c._plan_run()
		rs = c._run_rs
		pts2 = c._run_pts
		cap = c._run_door
	else:
		rs = RS.new()
		world.add_child(rs)
		var rp2: Dictionary = c.run_points(p.global_position)
		pts2 = rp2["pts"]
		cap = rp2["door"] - 1
	var res := [{}]
	(func(): res[0] = await rs.run(world, pts2, [beast], {"from_dir": Vector3(-1, 0, 0), "lead": 34.0 if w8 else 7.0, "chase_speed": 5.0 if w8 else 4.6, "cap_index": cap, "cap_gap": 0.9})).call()
	var t := 0.0
	var inside := 0
	var step := 0.0
	var was := p.global_position
	var top := 0.0
	var pane := Rect2()
	while res[0].is_empty() and t < 60.0:
		await process_frame
		t += 1.0 / 60.0
		var sg = world.get_node_or_null("Struggle")
		if sg and sg.active and fmod(t, 0.25) < 1.0 / 60.0:
			sg._prog = minf(sg._prog + 0.07, 1.0)
		if sg and t > 1.0 and pane.size.x == 0.0:
			var pn = sg.find_child("Pane", true, false)
			if pn: pane = pn.get_global_rect()
		step = maxf(step, was.distance_to(p.global_position))
		top = maxf(top, p.global_position.y)
		was = p.global_position
		var g := Vector3(was.x, 0.2, was.z)
		if rs.is_inside_tree() and rs._u < float(rs._cum[-1]) - 9.0 and rs._solid(g, 0.2) == 2:
			inside += 1
	var rep: Dictionary = rs.report
	ok("never_in_a_wall", inside == 0 and step < 0.6, "%d frames, longest step %.2f" % [inside, step])
	var size: Vector2 = root.get_visible_rect().size
	ok("the_bar_covers_no_words", pane.size.x > 60.0 and pane.end.y < size.y * 0.165 and pane.size.y < 56.0 and pane.position.x > 300.0, "%s of %s" % [pane, size])
	if bad:
		ok("missed_costs", rep["tripped"] >= 1 and p.health < 100.0 and p.health > 40.0, "%s health %.0f %s" % [rep, p.health, res[0]])
	else:
		ok("won_over_the_hurdles", res[0].get("won", false) and rep["jumped"] >= 1 and rep["tripped"] == 0 and top > 0.7, "%s %s top %.2f in %.0f s" % [rep, res[0], top, t])
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
