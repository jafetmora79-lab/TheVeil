extends SceneTree
## THE VEIL - somebody at the doors (game/world/door_call.gd):  -- david | rs | left   and   in | no   (e.g. -- rs_no)
var fails := 0
var w: Node
var game: Node
var args: Array


func ok(n: String, c: bool, detail := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", detail])
	if not c:
		fails += 1


func until(f: Callable, s: float) -> bool:
	for i in int(s * 60):
		if f.call():
			return true
		await process_frame
	return f.call()


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	game = root.get_node("Game")
	args = "_".join(OS.get_cmdline_user_args()).split("_")
	var who := "david" if "david" in args else "rs"
	var no: bool = "no" in args
	var c := "leave" if "left" in args else "directions"
	load("res://game/chapters/setups/dev_chapter%d.gd" % (6 if who == "david" else (8 if c == "leave" else 7))).prepare(game)
	if who == "david":
		game.flags.erase("david_let_in")
		game.world_state["c5"] = {"eddie": "shelter", "survivor": "house"}
	if who == "rs":
		for f in ["invite", "leave", "directions"]:
			game.flags.erase("ch6_ruth_sarah_choice_" + f)
		game.flags["ch6_ruth_sarah_choice_" + c] = true
		game.world_state["ch6"]["ruth_sarah"] = "house"
		game.world_state["ch6"]["ruth_sarah_choice"] = c
		game.flags["david_let_in"] = true
		game.world_state["c5"]["survivor"] = "shelter"
	root.add_child(load("res://game/tests/choice_hand.gd").new())
	var hand = root.get_node("ChoiceHand")
	hand.answers = {"AT THE DOORS": 1 if no else 0}
	hand.patience = 3.0
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 30: await process_frame
	var dc = w.door_call
	var names: Array = dc._names(who)
	ok("not_there_before", names.all(func(k): return not dc._body(k).visible or dc.live), "")
	ok("they_knock", await until(func(): return dc.live, 60.0))
	var worst := 0.0
	var last := {}
	var popped := [""]
	var through := [""]
	var was := [Vector3.INF]
	var watch := func() -> bool:
		var pp: Vector3 = w.player.global_position + Vector3(0, 0.9, 0)
		if was[0].is_finite() and pp.distance_to(was[0]) > 0.001 and pp.distance_to(was[0]) < 1.0:
			var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(was[0], pp, 1, [w.player.get_rid()]))
			if hit and not hit["collider"] is VeilSurvivorBody:
				through[0] += "%s at %s; " % [hit["collider"].name, w.market.to_local(pp).snapped(Vector3.ONE * 0.1)]
		was[0] = pp
		root.get_node("Dialogue").advance()
		for k in names:
			var b: Node3D = dc._body(k)
			var p := b.global_position
			if last.has(k) and last[k][1] and b.visible and p.distance_to(last[k][0]) > 0.35 and w.on_screen(p):
				popped[0] += "%s jumps %.1f; " % [k, p.distance_to(last[k][0])]
			if last.has(k) and last[k][1] != b.visible and w.on_screen(p) and w.player.camera.global_position.distance_to(p) < 14.0:
				popped[0] += "%s %s in view; " % [k, b.visible]
			last[k] = [p, b.visible]
		return not dc.live
	await until(func(): watch.call(); return w.player.controls_enabled or not dc.live, 20.0)
	w.player.global_position = w.market.to_global(Vector3(0.6, 0.1, 6.4))
	var done: bool = await until(func():
		if w.player.controls_enabled and not w.conversing and dc.live and w.market.to_local(w.player.global_position).z > 5.2 and not dc.report.has("at_the_glass"):
			w.player.set_yaw_pitch(w.market.global_rotation.y, 0.0)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		return watch.call(), 120.0)
	ok("answered", done, str(dc.report))
	ok("seen_at_the_glass", dc.report.get("at_the_glass", false))
	ok("talk_framed", dc.report.get("talked", false))
	ok("player_through_no_wall", through[0] == "", through[0])
	ok("nobody_pops", popped[0] == "", popped[0])
	var who_l = load("res://game/world/who.gd")
	if no:
		await until(func(): return names.all(func(k): return not dc._body(k).visible), 45.0)
		ok("refused", game.has_flag(who + "_refused"))
		ok("gone_from_the_world", names.all(func(k): return not dc._body(k).visible))
		ok("not_in_the_roster", not w.shelter_roster().any(func(k): return k in names), str(w.shelter_roster()))
	else:
		ok("let_in", game.has_flag(who + "_let_in"))
		ok("inside", names.all(func(k): return dc._body(k).visible and w.market.to_local(dc._body(k).global_position).z > 2.0), str(names.map(func(k): return w.market.to_local(dc._body(k).global_position))))
	ok("control", w.player.controls_enabled and w.player.look_enabled)
	ok("nothing_asks_again", dc.due() == "", dc.due())
	await until(func(): return false, 4.0)
	ok("front_doors_shut", w._auto_doors.is_empty() or not dc.live)
	ok("no_lines_of_the_absent", root.get_node("Dialogue").missed.is_empty(), str(root.get_node("Dialogue").missed))
	print("RESULT ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	quit()
