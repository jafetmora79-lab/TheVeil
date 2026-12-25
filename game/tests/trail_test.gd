extends SceneTree
## THE VEIL - the way through the woods (game/world/forest_trail.gd).
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/trail_test.gd -- walk | cabin | tower | climber | still | run | tree | maps
var fails := 0
var game: Node
var w: Node
var ex: Node
var tr: Node
var pe: Node
var ft: Node
var p: Node


func ok(n: String, c: bool, d = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func until(f: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if f.call(): return true
		await process_frame
	return false


func _initialize() -> void:
	_go.call_deferred()
	create_timer(200.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() else "walk"
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	for f in ["vehicle_found", "vehicle_repaired", "map_acquired", "hunt_tip", "ch6_started", "chapter_card_7", "ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready", "ch6_eddie_following", "ch6_left_supermarket", "ch6_walk_said", "ch6_house_found",
			"ch6_ruth_sarah_heard", "ch6_ruth_sarah_choice_invite", "ch6_ruth_sarah_met", "ch6_voice_heard", "ch6_voice_choice_retreat", "ch6_voice_choice_made", "ch6_voice_resolved", "ch6_hound_encounter_started", "ch6_hound_encounter_complete",
			"ch6_return_said", "ch6_returned_to_supermarket", "chapter_6_complete"]: game.flags[f] = true          # (the evening of Chapter 7: the story rests)
	game.world_state["supply_grace"] = true
	game.world_state["shelter_stock"] = {"food": 9, "water": 9, "medical": 0, "batteries": 0}
	game.world_state["ch6"] = {"eddie": "shelter", "ruth_sarah": "shelter"}
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(200)
	load("res://game/world/nights.gd").on = true
	ex = w.expedition
	tr = w.trips
	p = w.player
	pe = w.peril
	ft = w.forest
	await until(func(): return ft._bed != null, 5.0)
	for i in range(game.inventory.size() - 1, -1, -1):
		if game.shelter_resource(game.inventory[i]) != "": game.inventory.remove_at(i)
	print("NOTE roster ", w.shelter_roster(), " houses ", tr._houses().size(), " today ", ex._today(), " first '", ex.story_first(), "' step ", game.current_step().get("id"), " free ", p.controls_enabled, w.conversing, w.in_car)
	await call("_" + mode)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


## A run, without the menus.
func _out(who := "", at := Vector3(0, 0.4, 30)) -> void:
	ex.start("scavenge", false)
	p.global_position = at
	if who != "":
		w.survivors.begin_trip(who)
		w.animators[who].root.global_position = at + Vector3(1.6, 0, 0)
	await frames(10)




func _at(i: int) -> Vector3:
	return Vector3(ft.pts[i].x, 0.4, ft.pts[i].y)


func _put(at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	await frames(3)


## Along world points with the real body (its collisions on), at a run. False: it got stuck.
func _go_along(way: Array, secs := 60.0, near := 0.6) -> bool:
	var i := 0
	var t := 0.0
	var best := INF
	var since := 0.0
	while i < way.size() and t < secs:
		var d: Vector3 = (way[i] - p.global_position) * Vector3(1, 0, 1)
		if d.length() < near:
			i += 1
			best = INF
			since = 0.0
			continue
		if d.length() < best - 0.05:
			best = d.length()
			since = 0.0
		since += 1.0 / 60.0
		if since > 1.5:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = SphereShape3D.new()
			q.shape.radius = 0.7
			q.transform.origin = p.global_position + Vector3(0, 0.9, 0)
			q.exclude = [p.get_rid()]
			for h in w.get_world_3d().direct_space_state.intersect_shape(q, 4): print("NOTE by it: ", h["collider"].get_path(), " ", h["collider"].global_position)
			print("NOTE stuck at ", p.global_position, " on the way to ", way[i], " (", i, ")")
			Input.action_release("move_forward")
			return false
		p.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
		Input.action_press("move_forward")
		await physics_frame
		t += 1.0 / 60.0
	Input.action_release("move_forward")
	return i >= way.size()


func _walk() -> void:
	ft.on = false
	p.survival_active = false
	var worst := 0.0
	for q in ft.pts:
		worst = maxf(worst, w.get_node("WorldEdge").distance(Vector3(q.x, 0, q.y)) if w.has_node("WorldEdge") else 0.0)
	ok("the_mist_leaves_it_alone", worst < 5.0, worst)
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = 1.5
	var bad: Array = []
	for i in range(0, ft.pts.size()):
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = 1
		q.exclude = [p.get_rid()]
		q.transform.origin = _at(i) + Vector3(0, 0.75, 0)
		var hit := space.intersect_shape(q, 2)
		if not hit.is_empty(): bad.append([i, _at(i), hit[0]["collider"].get_parent().name])
	print("NOTE what stands on it: ", bad)
	ok("nothing_on_it", bad.all(func(b): return b[0] == 8 or b[0] == ft.pts.size() - 15 or b[0] < 2), bad.size())
	Engine.time_scale = 1.0
	# in three pieces, at both poles and between them
	for part in [[2, 24], [84, 100], [174, ft.pts.size() - 2]]:
		await _put(_at(part[0]))
		var way: Array = []
		for i in range(part[0] + 1, part[1]): 
			var a := _at(i)
			if i in [7, 8, 9, ft.pts.size() - 16, ft.pts.size() - 15, ft.pts.size() - 14]:
				var bar: Node3D = ft.spots["trail_bar8" if i < 20 else "trail_bar%d" % (ft.pts.size() - 15)]
				a += bar.global_basis.x * 1.3
			way.append(a)
		ok("walk_%d" % part[0], await _go_along(way, 45.0))


func _cabin() -> void:
	ft.on = true
	await _out("Eddie", _at(93))
	await frames(30)
	var c: Node3D = ft.spots["cabin"]
	ok("laid", ex.its.has("exp/trail_cabin_handgun_ammo") and ex.its.has("exp/trail_box"))
	await _put(c.to_global(Vector3(-1.25, 0.4, 5.0)))
	ok("shut", not await _go_along([c.to_global(Vector3(-1.25, 0, 0.8))], 4.0))
	ft.cabin_door.interact(p)
	await frames(40)
	ok("in_by_the_door", await _go_along([c.to_global(Vector3(-1.25, 0, 3.4)), c.to_global(Vector3(-1.25, 0, 0.6)), c.to_global(Vector3(0.6, 0, -0.6))], 8.0, 0.4) and ft.in_cabin(p.global_position), c.to_local(p.global_position))
	for k in ex.its:
		if String(k).begins_with("exp/trail_"): print("NOTE ", k, " local ", c.to_local(ex.its[k].global_position) if "cabin" in String(k) or "box" in String(k) else ex.its[k].global_position)
	await until(func(): return game.has_flag("trail_inside") and not w.in_talk(), 14.0)
	var n = null
	await until(func(): return ex.hunt.nav_at(p.global_position) != null and ex.hunt.nav_at(p.global_position).ready, 9.0)
	n = ex.hunt.nav_at(p.global_position)
	ok("a_house_to_hunters", n != null and n.grid.get_point_count() > 60 and not ex.hunt._outer_door(n).is_empty(), n.grid.get_point_count() if n else 0)
	var way: Array = ex.hunt._route(n, n.local(c.to_global(Vector3(-1.25, 0, 4.5))), n.local(p.global_position)) if n else []
	ok("they_can_come_in", way.size() > 1, way)
	var hides := get_nodes_in_group("veil_hide").filter(func(h): return h.scav_house == c)
	ok("under_the_cot", hides.size() == 1 and hides[0].kind == "bed")
	if hides.size():
		ex.hunt.hide_in(hides[0])
		await frames(50)
		ok("hidden", p.hiding and not ex.hunt.spot.is_empty(), [c.to_local(p.camera.global_position), pe.state])
		ex.hunt.come_out()
		await frames(60)
		ok("out_again", not p.hiding and p.controls_enabled, c.to_local(p.global_position))


func _tower() -> void:
	ft.force = ""
	await _out("Eddie", _at(138))
	ex.st()["level"] = 0
	var t: Node3D = ft.spots["tower"]
	await _put(t.to_global(Vector3(-1.5, 0.3, 3.2)))
	var up: Array = [t.to_global(Vector3(-1.5, 0, 1.5))]
	for f in range(1, 9): up.append(t.to_global(ft.stair(f) * Vector3(1, 0, 1)))
	up.append(t.to_global(Vector3(0.5, 0, 0.5)))
	ok("up_the_stairs", await _go_along(up, 40.0, 0.3), t.to_local(p.global_position))
	ok("on_the_platform", t.to_local(p.global_position).y > 11.7, t.to_local(p.global_position))
	ok("eddie_waits", ft._waits and not w.survivors.follow.active and pe.body().global_position.y < 2.0, pe.body().global_position.y)
	ok("above_the_mist", ft.above() > 0.9)
	await until(func(): return ft.report["marked"] > 0, 4.0)
	ok("marks", ft.report["marked"] >= 2 and ex.car_leads().any(func(l): return String(l[0]).begins_with("part:seen_")), ex.car_leads())
	# the rails hold
	for q in [Vector3(3.5, 0, 0.5), Vector3(0.5, 0, 3.5), Vector3(0.5, 0, -3)]:
		await _go_along([t.to_global(q)], 1.8)
	ok("rails", t.to_local(p.global_position).y > 11.7, t.to_local(p.global_position))
	ft._climbed = true
	p.global_position = t.to_global(Vector3(-1.5, 12.2, 1.5))
	var down: Array = []
	for f in range(7, -1, -1): down.append(t.to_global(ft.stair(f) * Vector3(1, 0, 1)))
	down.append(t.to_global(Vector3(-1.5, 0, 3.4)))
	ok("down_again", await _go_along(down, 40.0, 0.3) and t.to_local(p.global_position).y < 1.0, t.to_local(p.global_position))
	await frames(40)
	ok("eddie_comes_along", not ft._waits and w.survivors.follow.active)


func _climber() -> void:
	ft.force = "climber"
	await _out("", _at(138))
	var t: Node3D = ft.spots["tower"]
	await _put(t.to_global(Vector3(0.5, 12.2, 0.5)))
	await frames(100)
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	p.global_position = t.to_global(Vector3(-1.5, 12.2, 1.5))
	var down: Array = []
	for f in range(7, 3, -1): down.append(t.to_global(ft.stair(f) * Vector3(1, 0, 1)))
	_go_along(down, 9.0, 0.3)
	ok("comes_up", await until(func(): return ft.report["climbers"] == 1, 9.0), t.to_local(p.global_position))
	ok("not_seen_to_appear", ft.report.get("climber_unseen", false))
	var m = load("res://game/encounters/moments.gd").of(w)
	ok("on_them", await until(func(): return m.report.get("on_you", 0) == 1, 12.0))
	ok("over", await until(func(): return not ft._busy, 14.0) and p.controls_enabled and p.health > 40.0, p.health)
	print("NOTE player at ", t.to_local(p.global_position))


func _quiet_run(still: bool) -> void:
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	await _out("Eddie", _at(60))
	ex.st()["level"] = 0
	await frames(30)
	ft.force = "quiet"
	ok("quiet", await until(func(): return ft.report["quiet"] == 1, 4.0), [ft.at, ft.off, ft._calm()])
	await until(func(): return ft._hushed, 3.0)
	await frames(200)
	ok("eddie_stands_still", pe._low and not w.survivors.follow.active and w.animators["Eddie"].crouch > 0.5)
	if not still:
		var way: Array = []
		for i in range(61, 74): way.append(_at(i))
		_go_along(way, 6.0)
		ok("it_comes", await until(func(): return ft.report["ran"] == 1, 8.0), ft.report)
	ok("over", await until(func(): return not ft._busy, 25.0) and p.controls_enabled and p.health > 40.0, [ft.report, p.health])
	ok("kept" if still else "ran", ft.report["kept" if still else "ran"] == 1, ft.report)
	await frames(30)
	ok("eddie_comes_along", w.survivors.follow.active and w.animators["Eddie"].crouch < 0.5)
	print("NOTE bed ", ft._bed_db, " ", load("res://game/encounters/moments.gd").of(w).report)


func _still() -> void:
	await _quiet_run(true)


func _run() -> void:
	await _quiet_run(false)


func _tree() -> void:
	print("NOTE trees by the way ", ft._trees.size())
	ok("trees", ft._trees.size() > 15)
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	await _out("", _at(60))
	ex.st()["level"] = 1
	ft.force = "tree"
	ft._next = 999.0
	var set := false
	for i in range(60, 170, 6):
		await _put(_at(i))
		p.set_yaw_pitch(atan2(ft.pts[i].x - ft.pts[i + 2].x, ft.pts[i].y - ft.pts[i + 2].y), 0.0)
		await frames(30)
		if ft.tree.node != null:
			set = true
			break
	ok("one_waits", set and ft.tree.report["unseen"], ft.tree.report)
	if not set: return
	var n: Node3D = ft.tree.node
	print("NOTE at ", ft.tree.at, " under ", ft.tree.under, " up ", n.global_basis.y.normalized(), " front ", n.global_basis.z.normalized())
	ok("head_down", n.global_basis.z.normalized().y < -0.95)
	await _put(ft.tree.under + Vector3(0, 0.3, 0))
	ok("on_them", await until(func(): return ft.tree.report["caught"] == 1, 3.0), ft.tree.report)
	ok("over", await until(func(): return not ft.tree._busy, 15.0) and p.controls_enabled, p.health)


func _maps() -> void:
	ok("not_known_yet", ft.found().is_empty() and ft.dashes().is_empty())
	await _out("", _at(40))
	await frames(40)
	ok("found", game.has_flag("trail_found") and ft.dashes().size() > 40 and ft.found().size() >= 1, ft.found())
	w.nav.view = "north"
	ok("own_sheet", w.nav._next_view() == "woods" and w.nav.VIEWS["woods"].has_point(ft.pts[0]) and w.nav.VIEWS["woods"].has_point(ft.pts[-1]))
	ok("inside_the_picture", w.nav.AERIAL.encloses(w.nav.VIEWS["woods"]))


## The cabin as it is drawn: from where a person stands in it one looks out by the two windows only.
func _shell() -> void:
	var c: Node3D = ft.spots["cabin"]
	var sb := StaticBody3D.new()
	sb.collision_layer = 1 << 19
	c.add_child(sb)
	for m in c.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree(): continue
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(m.mesh.get_faces())
		cs.shape = sh
		sb.add_child(cs)
		cs.global_transform = m.global_transform
	await physics_frame
	await physics_frame
	var bad := {}
	var out := 0
	for s in [Vector3(-1.2, 1.8, 0.8), Vector3(0.5, 1.8, 0), Vector3(1.4, 1.2, 0.6)]:
		for i in 3000:
			var y := 1.0 - 2.0 * (i + 0.5) / 3000.0
			var a := i * 2.39996
			var d := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
			if w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.to_global(s), c.to_global(s + d * 9.0), 1 << 19)).is_empty():
				out += 1
				# where it goes through the walls
				var k := INF
				for ax in [[d.x, s.x, 2.85], [d.z, s.z, 2.25], [d.y, s.y - 1.5, 1.45]]:
					if absf(ax[0]) > 0.001: k = minf(k, (signf(ax[0]) * ax[2] - ax[1]) / ax[0])
				var h: Vector3 = s + d * k
				if absf(h.z) > 2.1 and h.x > 0.5 and h.x < 1.85 and h.y > 0.9 and h.y < 2.4: continue
				var key := "%.1f %.1f %.1f" % [h.x, h.y, h.z]
				bad[key] = bad.get(key, 0) + 1
	print("NOTE looks out ", out, " elsewhere ", bad)
	ok("shell_closed", bad.is_empty(), bad.size())
