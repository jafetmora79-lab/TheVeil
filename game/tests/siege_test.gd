extends SceneTree
## The dogs in the supermarket (Chapters 9 and 10), watched frame by frame: nobody jumps, nothing appears or goes while it is looked at, no dog slides on still legs, stands in a wall, or stands about
## next to somebody it could bite. Run: ... --script res://game/tests/siege_test.gd -- 9 [ignore|lose]   |   -- 10 [leave|lose] [david]
var VeilWho_ = load("res://game/world/who.gd")
var fails := 0
var w: Node
var game: Node
var c8: Node
var c9: Node
var args: PackedStringArray
var hand: Node
var close := {}
var close_worst := {}
var last := {}
var seen := {}
var jumps := {}
var pops: Array = []
var turns: Array = []
var slide := {}
var idle := {}
var idle_worst := {}
var walls := {}
var where_wall := {}
var yaw := INF
var pitch := 0.0
var t := 0.0
var phase := ""
var log_phase: Array = []
var where := {}
var said: Array = []
var held := 0.0
var free := 0.0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	args = "_".join(OS.get_cmdline_user_args()).split("_")
	_run.call_deferred()
	create_timer(400.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func dogs() -> Array:
	var out: Array = []
	for h in w.market.get_children():
		if h is Node3D and ("Hound" in String(h.name)) and not h.is_queued_for_deletion():
			out.append(h)
	return out


func in_view(p: Vector3) -> bool:
	var cam := root.get_viewport().get_camera_3d()
	if cam == null or w.screen_dark() or cam.global_position.distance_to(p) > 40.0:
		return false
	for h in [0.4, 1.1]:
		var q := p + Vector3(0, h, 0)
		if cam.is_position_in_frustum(q) and w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, q, 1, [w.player.get_rid()])).is_empty():
			return true
	return false


func _ap(h: Node3D) -> AnimationPlayer:
	return h.get_node_or_null(String(h.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer


func note(d: Dictionary, k: String, txt: String) -> void:
	if not d.has(k):
		d[k] = []
	d[k].append("%.1fs %s" % [t, txt])


func watch(dt: float) -> void:
	t += dt
	if dt <= 0.0 or paused:
		return
	if w.player.controls_enabled: free += dt
	else: held += dt
	var first := last.is_empty()
	var things := {"Player": w.player}
	for k in ["Eddie", "Marcus", "Ruth", "Sarah", "Survivor"]:
		things[k] = w.animators[k].root
	for h in dogs():
		things[String(h.name)] = h
	for k in things:
		var n: Node3D = things[k]
		var p: Vector3 = n.global_position
		var vis: bool = n.is_visible_in_tree() or k == "Player"
		var iv: bool = vis and (k == "Player" or in_view(p))
		if last.has(k) and where.get(k) == n:
			var v: float = ((p - last[k]) * Vector3(1, 0, 1)).length() / dt
			if v > (13.5 if "Hound" in k else 9.5) and vis and not w.screen_dark():
				note(jumps, k, "%.2f m in a frame%s" % [v * dt, " IN VIEW" if iv else ""])
			var was: Array = seen[k]
			if was[0] != vis and (iv or was[1]):
				pops.append("%.1fs %s %s in view" % [t, k, "appears" if vis else "vanishes"])
			if "Hound" in k and vis:
				var ap := _ap(n)
				var clip := ap.current_animation if ap else ""
				if v > 0.5 and v < 9.5 and (clip in ["Alert", "Detect", "Idle", "", "Hit_React"] or (ap and ap.speed_scale < 0.05)):
					slide[k] = float(slide.get(k, 0.0)) + v * dt
				# standing about: not moving, not biting, with somebody it can see within 5 m
				var near := false
				if v < 0.4 and not "Bite" in clip and not "Snap" in clip and not "Tug" in clip:
					for q in things:
						if q == k or "Hound" in q or not (things[q] as Node3D).is_visible_in_tree():
							continue
						var o: Vector3 = (things[q] as Node3D).global_position
						if absf(o.y - p.y) < 1.5 and o.distance_to(p) < 5.0 and w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), o + Vector3(0, 0.6, 0), 1, [w.player.get_rid()])).is_empty():
							near = true
				var sq := PhysicsShapeQueryParameters3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 0.16
				sq.shape = ball
				sq.collision_mask = 1
				sq.exclude = [w.player.get_rid()]
				sq.transform = Transform3D(Basis(), p + Vector3(0, 0.75, 0))
				var in_it: Array = w.get_world_3d().direct_space_state.intersect_shape(sq, 1)
				if not in_it.is_empty() and not in_it[0]["collider"] is VeilSurvivorBody and in_it[0]["collider"] != c8._blocker:
					walls[k] = float(walls.get(k, 0.0)) + dt
					var l: Vector3 = w.market.to_local(p)
					where_wall["%.0fs %s %.1f %.1f %s" % [t, k.right(1), snappedf(l.x, 0.5), snappedf(l.z, 0.5), String(in_it[0]["collider"].name).left(22)]] = true
				idle[k] = float(idle.get(k, 0.0)) + dt if near else 0.0
				if idle[k] > 1.5 and idle[k] - dt <= 1.5: print("IDLE %s %.1f %s %s" % [k, t, phase, w.market.to_local(p).snapped(Vector3.ONE * 0.1)])
				idle_worst[k] = maxf(float(idle_worst.get(k, 0.0)), idle[k])
		elif iv and k != "Player" and not first:
			pops.append("%.1fs %s is made in view" % [t, k])
		last[k] = p
		where[k] = n
		seen[k] = [vis, iv]
	for k in seen.keys():
		if not things.has(k):
			if seen[k][1]:
				pops.append("%.1fs %s is taken away in view" % [t, k])
			seen.erase(k)
			last.erase(k)
	# nobody stands in anybody: two people, both at rest, nearer than their shoulders are wide
	var ppl := things.keys().filter(func(k): return not "Hound" in k and (things[k] as Node3D).is_visible_in_tree())
	for i in ppl.size():
		for j in range(i + 1, ppl.size()):
			var a2: Vector3 = (things[ppl[i]] as Node3D).global_position
			var b2: Vector3 = (things[ppl[j]] as Node3D).global_position
			var k2 := "%s+%s" % [ppl[i], ppl[j]]
			var still: bool = ["Player", "Eddie", "Marcus", "Ruth", "Sarah", "Survivor"].all(func(_x): return true) and _rest(ppl[i], a2, dt) and _rest(ppl[j], b2, dt)
			if still and absf(a2.y - b2.y) < 1.0 and ((a2 - b2) * Vector3(1, 0, 1)).length() < 0.5:
				close[k2] = float(close.get(k2, 0.0)) + dt
				if close[k2] > float(close_worst.get(k2, [0.0])[0]):
					close_worst[k2] = [snappedf(close[k2], 0.1), snappedf(((a2 - b2) * Vector3(1, 0, 1)).length(), 0.01), "%.0fs" % t, w.market.to_local(a2).snapped(Vector3.ONE * 0.1)]
			else:
				close[k2] = 0.0
	for k in ppl:
		rest_p[k] = (things[k] as Node3D).global_position
	var cam := root.get_viewport().get_camera_3d()
	if w.player.controls_enabled:
		yaw = INF                                 # (the robot's own turning)
	elif cam and not w.screen_dark():
		var e := cam.global_rotation
		if yaw != INF:
			var a := rad_to_deg(absf(angle_difference(e.y, yaw))) / dt
			if a > 520.0:
				turns.append("%.1fs %.0f deg/s" % [t, a])
		yaw = e.y


var rest_p := {}
func _rest(k: String, p: Vector3, dt: float) -> bool:
	return rest_p.has(k) and (p - rest_p[k]).length() / dt < 0.3


var _was_push := false
var _click := 0.0
func shove() -> void:
	var live = load("res://game/minigames/push_task.gd").live
	var on: bool = live != null and is_instance_valid(live)
	if on:
		var act := "move_back" if live.o.get("key", "W") == "S" else "move_forward"
		Input.action_press(act)
		_click -= 1.0 / 60.0
		if live._stuck > 0 and _click <= 0.0:
			_click = 0.25
			live._heave()
	elif _was_push:
		Input.action_release("move_back")
		Input.action_release("move_forward")
	_was_push = on


func until(c: Callable, secs: float) -> bool:
	var n := 0.0
	while n < secs:
		shove()
		run_free()
		if c.call():
			return true
		await process_frame
		n += 1.0 / 60.0
		watch(1.0 / 60.0)
		var ph := ""
		if c9 != null and is_instance_valid(c9) and c9.evac != null:
			ph = c9.EVAC.Phase.keys()[c9.evac.phase]
		if ph != phase:
			phase = ph
			log_phase.append("%.1f %s" % [t, ph])
	return c.call()


func verdict() -> void:
	await until(func(): return w.player.controls_enabled, 20.0)
	ok("hands_free", w.player.controls_enabled and w.player.look_enabled, "controls %s, mouse %s" % [w.player.controls_enabled, w.player.look_enabled])
	ok("only_who_is_here_speaks", root.get_node("Dialogue").missed.is_empty(), str(root.get_node("Dialogue").missed))
	print("phases: ", log_phase)
	print("held %.0f s, free %.0f s" % [held, free])
	print("lines: ", said)
	ok("nobody_jumps", jumps.is_empty(), "")
	for k in jumps:
		print("   MOVE ", k, " x", jumps[k].size(), " ", jumps[k].slice(0, 6))
	ok("nothing_pops", pops.is_empty(), str(pops.slice(0, 12)))
	ok("no_dog_slides", slide.values().all(func(v): return v < 0.6), str(slide))
	ok("no_dog_in_a_wall", walls.values().all(func(v): return v < 0.35), "%s %s" % [walls, where_wall.keys().slice(0, 30)])
	ok("no_dog_stands_about", idle_worst.values().all(func(v): return v < 1.6), str(idle_worst))
	ok("nobody_stands_in_anybody", close_worst.values().all(func(v): return v[0] < 1.0), str(close_worst))
	var gz: Array = load("res://game/world/scene_gaze.gd").log
	ok("the_player_sees_it", not gz.is_empty() and gz.all(func(g): return g["seen"]), str(gz.map(func(g): return g["id"] + ("" if g["seen"] else " NOT SEEN: " + g["why"]))))
	ok("the_view_turns_smoothly", turns.is_empty(), str(turns.slice(0, 8)))


func _run() -> void:
	hand = load("res://game/tests/choice_hand.gd").new()
	root.add_child(hand)
	game = root.get_node("Game")
	var dlg = root.get_node("Dialogue")
	dlg.auto_confirm = true
	dlg.line_started.connect(func(s, x, _d): said.append("%.0f %s: %s" % [t, s, x]))
	if "10" in args:
		await _ten()
	else:
		await _nine()
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(fails)


## The player's own runs of the evacuation: to where the diamond stands, round what is in the way.
var _way: Array = []
var _way_t := 0.0
func run_free() -> void:
	var b: Node3D = w._beacons.get("evac")
	if c9 == null or c9.evac == null or not c9.evac._player_free or b == null or "stand" in args:
		if not _way.is_empty():
			_way = []
			Input.action_release("move_forward"); Input.action_release("sprint")
		return
	_way_t -= 1.0 / 60.0
	if _way_t <= 0.0:
		_way_t = 0.5
		var to: Vector3 = b.global_position
		if "HIM" in String(w.hud.hint_l.text if w.hud.get("hint_l") else "") or c9.evac.phase == c9.EVAC.Phase.SAVED:
			to = c9.marcus.global_position + w.animators["Marcus"].body_forward() * 1.3
		if c9.evac.phase == c9.EVAC.Phase.STAFF_EXIT: to = c8.ml(Vector3(15.6, 0.04, 16.1))
		if c9.evac.phase == c9.EVAC.Phase.REAR_EXIT: to = c8.ml(Vector3(8.0, 0.04, 19.0))
		_way = c9.evac._route(w.market.to_local(w.player.global_position) * Vector3(1, 0, 1) + Vector3(0, 0.04, 0), w.market.to_local(to) * Vector3(1, 0, 1) + Vector3(0, 0.04, 0), 0.32, [0.5, 1.3])
		if _way.is_empty(): _way = [w.market.to_local(to)]
	if _way.is_empty(): return
	while _way.size() > 1 and (c8.ml(_way[0]) - w.player.global_position).length() < 0.4: _way.pop_front()
	if fmod(t, 2.0) < 0.017: if false: print("   run %.1f %s" % [t, w.market.to_local(w.player.global_position)], " > ", _way)
	var d: Vector3 = (c8.ml(_way[0]) - w.player.global_position) * Vector3(1, 0, 1)
	w.player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
	Input.action_press("move_forward"); Input.action_press("sprint")


func dlg_busy() -> bool:
	return root.get_node("Dialogue").is_busy()


func _bind() -> void:
	c8 = w.phase4.chapter5.chapter6.chapter7.chapter8
	c9 = c8.chapter9


func _load() -> void:
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 60: await process_frame
	_bind()


func _nine() -> void:
	load("res://game/chapters/setups/dev_chapter8.gd").prepare(game)
	for f in ["ch8_started", "ch8_eddie_talked", "ch8_barricade_inspected", "ch8_got_boards", "ch8_got_tape", "ch8_got_hammer", "ch8_materials_collected", "ch8_barricade_repaired", "ch8_power_failed", "ch8_panel_inspected", "ch8_power_restored"]:
		game.flags[f] = true
	game.world_state["ch8"] = {"barricade": "repaired", "power": "partial", "injured": "", "ruth_sarah_arrived": false}
	await _load()
	for i in 1200:
		if w.player.controls_enabled and not w.screen_dark() and not dlg_busy() and i > 120: break
		await process_frame
	# (anywhere in the store: `9_at_-9_9` = from there)
	var at := Vector3(11.6, 0.1, 12.4)
	if "at" in args:
		at = Vector3(float(args[args.find("at") + 1]), 0.1, float(args[args.find("at") + 2]))
	w.player.global_position = c8.ml(at)
	hand.clicking = not "ignore" in args and not "lose" in args
	for i in 5: await process_frame
	# down the aisle, as anybody would
	Input.action_press("move_forward")
	await until(func():
		w.player.set_yaw_pitch(PI if false else w.market.global_rotation.y, 0.0)
		return game.has_flag("ch8_attack_started"), 12.0)
	Input.action_release("move_forward")
	ok("begins", game.has_flag("ch8_attack_started"))
	var steer := func():                          # after David, by the shortest way, when the player is free
		var d: Vector3 = (c8.temp.global_position - w.player.global_position) * Vector3(1, 0, 1)
		if w.player.controls_enabled and not "ignore" in args and not c8._resolved() and d.length() > 0.8:
			w.player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
			Input.action_press("move_forward"); Input.action_press("sprint")
		else:
			Input.action_release("move_forward"); Input.action_release("sprint")
		return c8._resolved()
	await until(steer, 60.0)
	Input.action_release("move_forward"); Input.action_release("sprint")
	hand.clicking = true
	if VeilWho_.david(): ok("david", game.has_flag("ch8_temp_survivor_died") == ("ignore" in args or "lose" in args), "saved %s, tried %s" % [game.has_flag("ch8_temp_survivor_saved"), c8.st().get("cashier_tried")])
	ok("the_entrance_holds", await until(func(): return game.has_flag("ch8_entrance_secured") and w.player.controls_enabled, 90.0))
	await until(func(): return false, 6.0)
	ok("the_dog_is_gone", c8.hound == null and dogs().is_empty(), str(dogs().map(func(h): return [h.name, h.position])))
	verdict()


func _ten() -> void:
	load("res://game/chapters/setups/dev_chapter9.gd").prepare(game)
	if "david" in args:
		game.flags["ch8_temp_survivor_saved"] = true
		game.flags.erase("ch8_temp_survivor_died")
	await _load()
	for f in ["ch9_marcus_talked", "ch9_medical_done", "ch9_food_done"]:
		game.flags[f] = true
	for i in 1200:
		if w.player.controls_enabled and not w.screen_dark() and not dlg_busy() and i > 120: break
		await process_frame
	w.player.global_position = c8.ml(Vector3(3.8, 0.1, 5.4))
	for i in 5: await process_frame
	c9.st()["talked"] = {"Eddie": true, "Ruth": true, "Sarah": true}
	if "leave" in args: hand.answers["MARCUS"] = 1
	c9._check_prepared()
	await until(func(): return c9.evac != null and c9.evac.phase >= c9.EVAC.Phase.MARCUS_ATTACK, 90.0)
	ok("marcus_shot_at_them", (func(): var g = w.animators["Marcus"].root.get_node_or_null("NpcGun"); return g != null and g.shots >= 3).call())
	hand.clicking = not "lose" in args
	ok("marcus", await until(func(): return game.has_flag("ch9_marcus_saved") or game.has_flag("ch9_marcus_lost"), 60.0) and game.has_flag("ch9_marcus_lost") == ("leave" in args or "lose" in args or "stand" in args))
	hand.clicking = true
	if "die" in args:                          # struck down on the run to the staff door: the last save, and all of it again
		await until(func(): return c9.evac.phase == c9.EVAC.Phase.STAFF_EXIT and c9.evac._player_free, 60.0)
		w.player.damage(500.0, w.player.global_position + Vector3.RIGHT)
		ok("dead", w.player.health <= 0.0 and w.death != null)
		await until(func(): return false, 1.5)
		Input.action_release("move_forward"); Input.action_release("sprint")
		var saved := FileAccess.file_exists(game.SAVE_PATH)
		w.free()
		last.clear(); yaw = INF; _way = []
		ok("a_save", saved and game.load_game())
		game.load_requested = true
		await _load()
		ok("begins_again", await until(func(): return c9.evac != null and c9.evac.phase >= c9.EVAC.Phase.PULL and c9.evac.phase < c9.EVAC.Phase.DONE, 60.0))
		ok("all_of_them", dogs().size() == 3, str(dogs().size()))
	ok("out", await until(func(): return game.has_flag("ch9_lookback_done") and w.player.controls_enabled, 130.0), "health %.0f at %s free %s" % [w.player.health, w.market.to_local(w.player.global_position), c9.evac._player_free])
	ok("nothing_went_wrong", c9.report.get("failures", []).is_empty(), str(c9.report.get("failures", [])))
	await until(func(): return false, 4.0)
	verdict()
