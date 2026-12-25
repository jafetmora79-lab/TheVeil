extends "res://game/tests/chapter9_test.gd"
## The end of displayed Chapter 10: the player walks into the rendezvous house on their own feet, the others behind them; everybody settles, the door is shut, they talk, the picture
## goes dark, the card, and Chapter 11 goes on in the same room.  `-- lost` without Marcus, `-- block` the player stops right inside the door, `-- alone` / `nors` (who.gd)
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	root.add_child(load("res://game/tests/choice_hand.gd").new())
	game = root.get_node("Game")
	dlg = root.get_node("Dialogue")
	ps = load("res://game/scenes/World.tscn")
	dlg.auto_confirm = true
	dlg.line_started.connect(func(_s, t, _d): said.append(t))
	DEV.prepare(game)
	for f in ["ch9_marcus_talked", "ch9_medical_done", "ch9_prepared", "ch9_warning_started", "ch9_fall_started", "ch9_escaped", "ch9_supermarket_lost", "ch9_lookback_done", "shelter_compromised"]:
		game.flags[f] = true
	if "lost" in a:
		game.flags["ch9_marcus_lost"] = true
	else:
		game.flags["ch9_marcus_saved"] = true
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	await wait_until(func(): return world.player.controls_enabled and world.hud.fade.color.a < 0.05, 60 * 30)
	world.player.global_position = Vector3(40.0, 0.2, -52.0)
	var who: Array = []
	for k in ["Eddie", "Ruth", "Sarah", "Marcus"]:
		if c9.follows.has(k) and not load("res://game/world/who.gd").gone(k):
			who.append(k)
			world.animators[k].root.global_position = Vector3(38.0 + who.size() * 0.9, 0.2, -50.5)
			c9._start_follow(k, true)
	await walk_world([Vector3(51.0, 0.2, -55.0), Vector3(51.0, 0.2, -59.5)])
	var mid: Vector3 = c9.rv_house.to_local(c9.rv_door.focus_point())
	await walk_world([c9.rv_house.to_global(Vector3(-3.0, 0.0, -1.5)), c9.rv_house.to_global(Vector3(-3.0, 0.6, 2.7)), c9.rv_house.to_global(Vector3(mid.x, 0.0, mid.z - 1.3))])
	c9.rv_door.interact(world.player)
	await frames(50)
	var rep := {"held": 0, "turn": 0, "jump": 0.0, "pjump": 0.0, "wall": 0}
	var was := {}
	var deep := 1.9 if "block" in a else 5.0
	Input.action_press("move_forward")
	var t := 0.0
	var talk_at := -1.0
	while t < 60.0 and talk_at < 0.0:
		var pl: Vector3 = c9.rv_house.to_local(world.player.global_position)
		if pl.z > mid.z + deep or t > 6.0:
			Input.action_release("move_forward")
		elif world.player.controls_enabled:
			var d: Vector3 = (c9.rv_house.to_global(Vector3(mid.x, 0, mid.z + 9.0)) - world.player.global_position)
			world.player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
		await process_frame
		t += 1.0 / 60.0
		if world.conversing or dlg.is_busy():
			talk_at = t
			break
		if not world.player.controls_enabled:
			rep["held" if c9.rv_door.is_open else "turn"] += 1            # (once the door is shut the view turns to whoever speaks first)
		for k in who + ["P"]:
			var p: Vector3 = world.player.global_position if k == "P" else world.animators[k].root.global_position
			if was.has(k):
				var j: float = ((p - was[k]) * Vector3(1, 0, 1)).length()
				if k == "P": rep["pjump"] = maxf(rep["pjump"], j)
				else: rep["jump"] = maxf(rep["jump"], j)
			was[k] = p
	Input.action_release("move_forward")
	print("  talk after %.1f s, %s" % [talk_at, rep])
	ok("rv_the_player_keeps_control", rep["held"] == 0 and rep["turn"] < 110, str(rep))
	ok("rv_nobody_jumps", rep["jump"] < 0.13 and rep["pjump"] < 0.12, str(rep))
	ok("rv_talk_begins_soon", talk_at > 2.0 and talk_at < 26.0, "%.1f" % talk_at)
	var out := who.filter(func(k): return c9.rv_house.to_local(world.animators[k].root.global_position).z < mid.z + 0.4)
	ok("rv_everybody_is_in", out.is_empty(), str(out))
	ok("rv_apart", npcs_ok() == "", npcs_ok())
	ok("rv_door_shut", not c9.rv_door.is_open)
	ok("rv_talk_ends_in_the_dark", await wait_until(func(): return world.hud.fade.color.a > 0.98, 60 * 90) and game.has_flag("ch9_rendezvous_reached"))
	ok("rv_card", await wait_until(func(): return world.hud.chapter_l.text == game.chapter_label(10, true) and world.hud.chapter_l.modulate.a > 0.9, 60 * 20)
		and world.hud.chapter_l.get_index() > world.hud.fade.get_index() and world.hud.fade.color.a > 0.98)
	ok("rv_next_chapter", await wait_until(func(): return game.has_flag("ch10_started"), 60 * 20))
	var p0: Vector3 = world.player.global_position
	ok("rv_goes_on_inside", await wait_until(func(): return world.player.controls_enabled and world.hud.fade.color.a < 0.05, 60 * 40) and world.player.global_position.distance_to(p0) < 1.0
		and c9.rv_house.to_local(world.player.global_position).z > mid.z)
	ok("rv_apart_after", npcs_ok() == "", npcs_ok())
	ok("rv_no_stay_left", not world.stay.has("c9_rendezvous"))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
