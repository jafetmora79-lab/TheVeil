extends SceneTree
## THE VEIL - the pause menu stops everything: scenes that wait, the click ring, the wheel, the struggle; and what they draw is out of sight behind it. (It all ran on behind the menu: the timers and frame waits
## of the scenes did not stop with the game.)
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(k: int) -> void:
	for i in k:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var game = root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter13.gd").prepare(game)
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(60)
	var p = w.player
	# ---- the ring
	var Ring = load("res://game/minigames/timing_ring.gd")
	var res := [null]
	(func(): res[0] = await Ring.ask(w, "NOW!", 1.0, 0.3)).call()
	await frames(20)
	var ring = w.get_node("TimingRing")
	var layer: CanvasLayer = ring.get_children().filter(func(c): return c is CanvasLayer)[0]
	ok("ring_runs", ring._t > 0.2 and layer.visible)
	w.hud.set_paused(true)
	await frames(2)
	var t0: float = ring._t
	await frames(120)
	ok("ring_stands_still", ring._t == t0 and res[0] == null, "%.2f %.2f" % [t0, ring._t])
	ok("ring_out_of_sight", not layer.visible)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(4, 4)
	root.push_input(e)
	await frames(2)
	ok("ring_takes_no_click", ring._res == 0)
	w.hud.set_paused(false)
	await frames(2)
	ok("ring_back", layer.visible)
	await frames(80)
	ok("ring_ends", res[0] == false)
	(func(): await Ring.ask(w, "NOW!", 1.0, 0.3)).call()          # (and the same click does count while the game runs)
	await frames(14)
	ring = w.get_node("TimingRing")
	root.push_input(e.duplicate())
	await frames(1)
	ok("ring_takes_a_click", not is_instance_valid(ring) or ring._res != 0)
	await frames(60)
	# ---- the wheel: the cursor is back after the menu, the view does not move with the mouse
	p.controls_enabled = true
	p.look_enabled = true
	var done := [null]
	var Turn = load("res://game/minigames/turn_task.gd")
	var wheel := Node3D.new()                                     # (a bare one, a little before them, its axis towards them)
	w.add_child(wheel)
	wheel.global_transform = Transform3D(Basis(Vector3.UP, p.rotation.y), p.global_position - p.global_basis.z * 1.3 + Vector3(0, 1.1, 0))
	(func(): done[0] = await Turn.run(w, {"part": wheel, "rim": true, "turns": 2.0, "title": "TURN"})).call()
	await frames(150)
	var k = w.get_node("TurnTask")
	var yaw: float = p.rotation.y
	var hub: Vector2 = k.hub()
	var send := func(pos: Vector2, press = null) -> void:
		var ev: InputEvent
		if press == null:
			ev = InputEventMouseMotion.new()
			ev.relative = pos - k._mouse if k._held else Vector2(20, 9)       # (held, the pointer is caught: only the way it moves counts)
		else:
			ev = InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = press
		ev.position = pos
		if not paused:
			k._input(ev)
	for i in 40:                                                  # waving the mouse about does nothing
		send.call(hub + Vector2.from_angle(i * 0.3) * 260.0)
		await process_frame
	ok("not_grabbed_not_turned", k._share == 0.0)
	send.call(k.knob(), true)
	ok("grabbed", k._held)
	var a: float = k.angle()
	for i in 90:
		a += 0.09
		send.call(hub + Vector2.from_angle(a) * 200.0)
		await process_frame
	ok("turns_with_the_hand", absf(angle_difference(k.angle(), a)) < 0.35 and k._share > 0.55, "%.2f, hand %.2f, share %.2f" % [k.angle(), a, k._share])
	var s1: float = k._share
	for i in 30:
		a -= 0.09
		send.call(hub + Vector2.from_angle(a) * 200.0)
		await process_frame
	ok("and_back", k._share < s1 - 0.1)
	w.hud.set_paused(true)
	s1 = k._share
	await frames(60)
	ok("wheel_stands_still", k._share == s1)
	w.hud.set_paused(false)
	await frames(4)
	ok("let_go_by_the_menu", not k._held or DisplayServer.get_name() == "headless")
	send.call(hub + Vector2(90, 0), false)
	await frames(60)
	ok("runs_back", k._share < s1)
	ok("view_stands_still", absf(angle_difference(p.rotation.y, yaw)) < 0.001, "%.4f" % angle_difference(p.rotation.y, yaw))
	# by the rim, anywhere on it
	s1 = k._share
	var r: float = k.knob().distance_to(k.hub())
	var a0: float = k.angle() + 2.5
	send.call(hub + Vector2.from_angle(a0) * r, true)
	var dir: float = k._way()
	for i in 30:
		send.call(hub + Vector2.from_angle(a0 + dir * i * 0.1) * r)
		await process_frame
	ok("by_the_rim", k._share > s1 + 0.15, "%.2f" % k._share)
	for i in 200:
		if done[0] != null:
			break
		send.call(hub + Vector2.from_angle(a0 + dir * (3.0 + i * 0.1)) * r)
		await process_frame
	ok("wound", done[0] == true and p.look_enabled and p.health > 0.0, "%s share %s look %s controls %s" % [done, k._share if is_instance_valid(k) else -1, p.look_enabled, p.controls_enabled])
	# ---- a scene that waits, and one that walks the player
	p.controls_enabled = false
	var over := [false]
	(func():
		await w.create_tween().tween_interval(0.01).finished
		await w.get_tree().create_timer(0.5, false).timeout
		over[0] = true).call()
	var from: Vector3 = p.global_position
	load("res://game/world/scene_walk.gd").lead(w, [from + Vector3(0, 0, 1.0)], Vector3.INF, 1.0)
	await frames(10)
	w.hud.set_paused(true)
	await frames(1)
	from = p.global_position
	await frames(90)
	ok("scene_waits", not over[0] and p.global_position == from)
	w.hud.set_paused(false)
	await frames(60)
	ok("scene_goes_on", over[0] and p.global_position.distance_to(from) > 0.2)
	# ---- the struggle
	var sg = load("res://game/encounters/struggle.gd").new()
	sg.name = "Struggle2"
	w.add_child(sg)
	sg.setup(w)
	sg.rescue("LIFT IT", "LEFT CLICK", 6.0, "hs_hold", 0.05)
	await frames(30)
	w.hud.set_paused(true)
	await frames(2)
	var ov: Array = w.get_tree().get_nodes_in_group("veil_overlay").filter(func(o): return o.visible)
	ok("nothing_drawn_behind_the_menu", ov.is_empty(), str(ov))
	var pr: float = sg.rescue_progress()
	await frames(90)
	ok("struggle_stands_still", sg.rescue_progress() == pr)
	w.hud.set_paused(false)
	await frames(3)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
