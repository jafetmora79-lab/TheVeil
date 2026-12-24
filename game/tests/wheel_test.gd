extends "res://game/tests/long_walks_test.gd"
## THE VEIL - the three things turned by hand (the gate's crank, the hoist's wheel, the great wheel of the seal), each where it stands in the story: the camera stops square before it with the thing in the middle,
## its own handle in sight and nothing in between; the handle follows the mouse all the way round, either way; the view does not move; afterwards the view is the player's own again.  `-- gate` / `hoist` / `seal`


func work(n: String, call: Callable, part: Node3D, way: float, also: Callable) -> void:
	var p = world.player
	call.call()
	ok(n + "_begins", await until(func(): return world.has_node("TurnTask") and world.get_node("TurnTask")._ready_to, 60 * 6))
	var k = world.get_node_or_null("TurnTask")
	if k == null:
		return
	var cam: Camera3D = p.camera
	var size: Vector2 = root.get_visible_rect().size
	var hub: Vector2 = k.hub()
	var r: float = k.knob().distance_to(hub)
	ok(n + "_in_the_middle", hub.distance_to(size * 0.5) < size.y * 0.03, "%s of %s" % [hub, size])
	ok(n + "_square_and_whole", r > size.y * 0.27 and r < size.y * 0.36 and (-cam.global_basis.z).dot(-part.global_basis.z.normalized()) > 0.999, "%.2f of the height" % (r / size.y))
	# nothing solid between the eyes and any place the handle comes to; nobody in the way
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var hidden := []
	var g: Vector3 = k._at()
	for i in 24:
		var a := TAU * i / 24.0
		var at: Vector3 = part.global_transform * Vector3(Vector2.from_angle(a).x * Vector2(g.x, g.y).length(), Vector2.from_angle(a).y * Vector2(g.x, g.y).length(), g.z)
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, at, 1 | VeilSurvivorBody.LAYER, [p.get_rid()]))
		if h:
			hidden.append("%d %s" % [i, (h["collider"] as Node).name])
	ok(n + "_nothing_in_between", hidden.is_empty(), str(hidden))
	ok(n + "_feet_on_the_floor", not space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 0.3, 0), p.global_position - Vector3(0, 0.3, 0), 1, [p.get_rid()])).is_empty())
	var send := func(pos: Vector2, press = null) -> void:
		var ev: InputEvent = InputEventMouseMotion.new() if press == null else InputEventMouseButton.new()
		if press != null:
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = press
		elif k._held:
			ev.relative = pos - k._mouse                       # (held, the pointer is caught: only the way it moves counts)
		ev.position = pos
		k._input(ev)
	var eye := cam.global_transform
	send.call(k.knob(), true)
	ok(n + "_taken_hold_of", k._held)
	var a: float = k.angle()
	var off := 0.0
	var moved := 0.0
	var steps := 0
	while is_instance_valid(k) and k._end == 0 and steps < 60 * 12:
		steps += 1
		a += way * 0.13
		send.call(hub + Vector2.from_angle(a) * r * 1.1)
		await process_frame
		if is_instance_valid(k) and k._end == 0:
			off = maxf(off, absf(angle_difference(k.angle(), a)))
			moved = maxf(moved, cam.global_transform.origin.distance_to(eye.origin) + cam.global_basis.z.angle_to(eye.basis.z))
	ok(n + "_handle_under_the_mouse", off < 0.3, "%.2f rad behind at most" % off)
	ok(n + "_view_stands_still", moved < 0.004, "%.4f" % moved)
	ok(n + "_done", await until(also, 60 * 5), "%d frames" % steps)
	await frames(40)
	ok(n + "_view_given_back", cam.v_offset > -0.06 and absf(cam.h_offset) < 0.06, "%.2f %.2f" % [cam.v_offset, cam.h_offset])


func _run() -> void:
	game = root.get_node("Game")
	root.size = Vector2i(1280, 720)
	root.get_node("Dialogue").auto_confirm = true
	var only := Array(OS.get_cmdline_user_args())
	var base := ["ch13_started", "ch13_talk_done", "ch13_set_out", "ch13_district_reached", "ch13_street_seen", "ch13_crank_found"]
	if "gate" in only or only.is_empty() or "skip_reload" in only:
		await start(13, base, Vector3(-124.0, 0.2, 60.0))
		var c13 := ch(13)
		world.player.global_position = c13.D(c13.RELEASE_AT * Vector3(1, 0, 1) + Vector3(0.5, 0.15, -1.6))
		c13.st()["fitted"] = true
		c13.gate_winch.find_child("Crank", true, false).visible = true
		await work("gate", func(): c13._use_release(null), c13.gate_winch.find_child("Crank", true, false), 1.0, func(): return game.has_flag("ch13_gate_open"))
		ok("gate_is_open", absf(rad_to_deg((c13.gate_model.find_child("GateL", true, false) as Node3D).rotation.y)) > 95.0)
	if "hoist" in only or only.is_empty() or "skip_reload" in only:
		await start(13, base + ["ch13_gate_open", "ch13_crab_seen", "ch13_in_passage", "ch13_voice_heard", "ch13_chamber_reached"], Vector3(-117.0, -44.8, 152.0))
		var c13 := ch(13)
		world.player.global_position = c13.UL(c13.WINCH + Vector3(-1.5, 0.15, 0.4))
		await work("hoist", func(): c13._use_winch(null), c13.slab_hoist.find_child("Wheel", true, false), -1.0, func(): return game.has_flag("ch13_winch_turned"))
	if "seal" in only or only.is_empty() or "skip_reload" in only:
		await start(15, ["ch15_started", "ch15_chamber_reached", "ch15_horror"], Vector3(-117.0, -44.8, 190.0))
		var c15 := ch(15)
		world.player.global_position = c15.UL(c15.CTRL_C + Vector3(0.3, 0.15, -1.6))
		c15.st()["controls"] = {"A": true, "B": true}
		await work("seal", func(): c15._control(null, "C"), c15.ctrl_models["C"].find_child("Wheel", true, false), 1.0, func(): return game.has_flag("ch15_mechanism_done"))
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
