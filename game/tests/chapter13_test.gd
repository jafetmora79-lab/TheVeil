extends SceneTree
## THE VEIL - displayed CHAPTER 14 "Into the Veil" (chapter13.gd) automated playthrough (headless):
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/chapter13_test.gd
## From the developer entry (game/chapters/setups/dev_chapter13.gd: Chapter 13 complete). The player walks (physics) the road
## to the district (the sign seen twice), stands in a dense mist zone and recovers in clear air (Mist Exposure),
## passes the street Skitter, opens the checkpoint gate, runs from the Shellcrawler (sprinting) into the passage,
## hears the voice, opens the ancient entrance, makes the decision (the evidence), crawls out, escapes the district,
## returns, sees the night scene. Then: loads (no duplicates, no replays), the other decision from its checkpoint,
## and the roster without Marcus.

const DEV := preload("res://game/chapters/setups/dev_chapter13.gd")

var fails := 0
var world: Node
var game: Node
var dlg: Node
var ps: PackedScene
var c8: Node
var c9: Node
var c10: Node
var c11: Node
var c12: Node
var c13: Node
var p4: Node
var said: Array = []


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func wait_talk(cond: Callable, max_seconds := 90.0) -> bool:
	Engine.time_scale = 6.0
	var r := await wait_until(cond, int(max_seconds * 60 / 6.0) + 60)
	Engine.time_scale = 1.0
	return r


## A player waits for a talk or a small scene to let go before walking on (Sarah's six rounds, the map, the supply talks can start by themselves after a load).
func idle(max_s := 40.0) -> void:
	var t := 0.0
	while t < max_s and is_instance_valid(world) and world.player.visible:
		var open := false
		for c in get_nodes_in_group("veil_choice_panel"):
			if c.is_open():
				open = true
		if open or not (world.conversing or not world.player.controls_enabled or paused):
			break
		await process_frame
		t += 1.0 / 60.0


func walk_to(target: Vector3, timeout := 30.0) -> bool:
	await idle()
	var player = world.player
	var t := 0.0
	var last: Vector3 = player.global_position
	var still := 0.0
	var way: Array = []
	var detours := 0
	Input.action_press("move_forward")
	while t < timeout:
		while not way.is_empty() and ((way[0] - player.global_position) * Vector3(1, 0, 1)).length() < 0.35:
			way.pop_front()
		var d: Vector3 = ((target if way.is_empty() else way[0]) - player.global_position) * Vector3(1, 0, 1)
		if way.is_empty() and d.length() < 0.45:
			break
		if player.controls_enabled:
			player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
		await process_frame
		t += 1.0 / 60.0
		if player.global_position.distance_to(last) < 0.01 and player.controls_enabled:
			still += 1.0 / 60.0
			if still > 0.5 and detours < 5 and still < 0.6:
				detours += 1
				load("res://game/tests/walk_aid.gd").open_door(world)
				way = load("res://game/tests/walk_aid.gd").round_it(world, target)
			if still > 4.0:                 # (somebody in the way is passed after 1.5 s)
				break
		else:
			still = 0.0
		last = player.global_position
	Input.action_release("move_forward")
	await frames(6)
	var left: float = ((target - player.global_position) * Vector3(1, 0, 1)).length()
	if left > 0.8:
		print("  walk stuck at %s (target %s, %.1f m left)" % [world.market.to_local(player.global_position), world.market.to_local(target), left])
	return left <= 0.8


func walk_route(pts: Array) -> bool:
	for p in pts:
		if not await walk_to(world.market.global_transform * (p as Vector3)):
			return false
	return true


func blocked(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [world.player.get_rid(), c13.crab.get_rid()]
	return not world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func D_inv(c: Node, p: Vector3) -> Vector3:
	return (Basis(Vector3.UP, c.D_YAW).inverse() * (p - c.D_ORIGIN)).snapped(Vector3.ONE * 0.1)


func walk_world(pts: Array) -> bool:
	for p in pts:
		if not await walk_to(p as Vector3):
			return false
	return true


func aim(it: Node3D, dirs: Array, dist := 1.2) -> bool:
	await idle()
	var player = world.player
	var c: Vector3 = it.global_position
	for cs in it.get_children():
		if cs is CollisionShape3D:
			c = (cs as CollisionShape3D).global_position
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for d in dirs:
		var dir: Vector3 = (world.market.global_transform.basis * (d as Vector3)) * Vector3(1, 0, 1)
		var feet := c + dir.normalized() * dist
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(feet.x, c.y + 0.6, feet.z), Vector3(feet.x, c.y - 3.0, feet.z), 1))
		player.global_position = Vector3(feet.x, ((hit["position"] as Vector3).y if hit else c.y - 1.0) + 0.06, feet.z)
		player.velocity = Vector3.ZERO
		await frames(3)
		var eye: Vector3 = player.camera.global_position
		var v := (c - eye).normalized()
		player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.y, -1.0, 1.0)))
		await frames(4)
		if player._focus == it:
			return true
	return false


func reload() -> void:
	world.save()
	world.free()
	game.load_game()
	game.load_requested = true
	world = ps.instantiate()
	root.add_child(world)
	await frames(40)
	_bind()


func snapshot() -> Dictionary:
	world.save()                                         # the player's position and health go into player_state
	return {"flags": game.flags.duplicate(true), "ws": game.world_state.duplicate(true), "inv": game.inventory.duplicate(),
		"ps": game.player_state.duplicate(true)}


func restore(snap: Dictionary, mutate := Callable()) -> void:
	world.free()
	game.flags = snap["flags"].duplicate(true)
	game.world_state = snap["ws"].duplicate(true)
	game.inventory = snap["inv"].duplicate()
	game.player_state = snap["ps"].duplicate(true)
	if mutate.is_valid():
		mutate.call()
	game.save_game()
	game.load_game()
	game.load_requested = true
	world = ps.instantiate()
	root.add_child(world)
	await frames(40)
	_bind()


func _bind() -> void:
	p4 = world.phase4
	var c5 = p4.chapter5 if p4 else null
	var c6 = c5.chapter6 if c5 else null
	var c7 = c6.chapter7 if c6 else null
	c8 = c7.chapter8 if c7 else null
	c9 = c8.chapter9 if c8 else null
	c10 = c9.chapter10 if c9 else null
	c11 = c10.chapter11 if c10 else null
	c12 = c11.chapter12 if c11 else null
	c13 = c12.chapter13 if c12 else null


func _initialize() -> void:
	_run.call_deferred()
	create_timer(3000.0).timeout.connect(func():
		print("RESULT FAIL (watchdog: test did not finish)")
		quit(1))




## aim() with directions in world space (this chapter happens outside the supermarket).
func aim_w(it: Node3D, dirs: Array, dist := 1.2) -> bool:
	await idle()
	var player = world.player
	var c: Vector3 = it.global_position
	for cs in it.get_children():
		if cs is CollisionShape3D:
			c = (cs as CollisionShape3D).global_position
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for d in dirs:
		var dir: Vector3 = (d as Vector3) * Vector3(1, 0, 1)
		var feet := c + dir.normalized() * dist
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(feet.x, c.y + 0.6, feet.z), Vector3(feet.x, c.y - 3.0, feet.z), 1))
		player.global_position = Vector3(feet.x, ((hit["position"] as Vector3).y if hit else c.y - 1.0) + 0.06, feet.z)
		player.velocity = Vector3.ZERO
		await frames(3)
		var eye: Vector3 = player.camera.global_position
		var v := (c - eye).normalized()
		player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.y, -1.0, 1.0)))
		await frames(4)
		if player._focus == it:
			return true
	return false


## On the way with the partner who was picked, from the mill house and back to it: nobody else is there, and nobody else says a word (`-- with=Sarah`).
var who := "Eddie"
var strange := {}


func _strangers() -> void:
	if c13 == null or not is_instance_valid(c13) or not game.has_flag("ch13_district_reached") or game.has_flag("ch13_returned") or world.hud.fade.color.a > 0.05:
		return
	for k in ["Eddie", "Marcus", "Ruth", "Sarah"]:
		if k == who:
			continue
		var n: Node3D = c13._node(k)
		if n and n.is_visible_in_tree() and n.global_position.distance_to(world.player.global_position) < 40.0 and world.player.global_position.distance_to(c13.c10.hl(c13.c10.PORCH)) > 60.0:
			strange[k + " is there"] = world.player.global_position


func _spoke(sp: String, text: String) -> void:
	if sp in ["Eddie", "Marcus", "Ruth", "Sarah"] and sp != who and c13 and is_instance_valid(c13) and game.has_flag("ch13_set_out") and not game.has_flag("ch13_returned"):
		strange[sp + " speaks"] = text


func npcs_ok() -> String:
	var bodies: Array = []
	for k in ["Eddie", "Marcus", "Ruth", "Sarah"]:
		var a = world.animators.get(k)
		if a and a.root.is_visible_in_tree():
			bodies.append(a.root)
	for i in bodies.size():
		for j in range(i + 1, bodies.size()):
			var d: float = Vector2(bodies[i].global_position.x - bodies[j].global_position.x, bodies[i].global_position.z - bodies[j].global_position.z).length()
			if d < 0.55:
				return "%s/%s %.2f m apart" % [bodies[i].name, bodies[j].name, d]
	return ""


func press_e() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	Input.parse_input_event(ev2)


## A small sideways nudge (< 0.5 m) onto an exact line, e.g. the middle of a narrow staircase.
func align(local: Vector3) -> void:
	var to: Vector3 = c11.fl(local)
	if world.player.global_position.distance_to(to) < 0.8:
		world.player.global_position = to
		world.player.velocity = Vector3.ZERO
	await frames(3)


func read_item(id: String) -> bool:
	if not world.hud.inv_panel.visible:
		world.hud.toggle_inventory()
	await frames(5)
	var inv = world.hud.inv_panel
	var idx: int = inv._ids.find(id)
	if idx < 0:
		world.hud.toggle_inventory()
		return false
	inv.select(idx)
	await frames(100)
	world.hud.toggle_inventory()
	await frames(5)
	return true



func sprint_to(target: Vector3, timeout := 30.0) -> bool:
	Input.action_press("sprint")
	var r := await walk_to(target, timeout)
	Input.action_release("sprint")
	return r


func run_route(pts: Array) -> bool:
	for p in pts:
		if not await sprint_to(p as Vector3):
			return false
	return true


## The same with no pause at the corners or for a talk: something is behind.
func run_steady(pts: Array) -> bool:
	var pl = world.player
	Input.action_press("sprint")
	Input.action_press("move_forward")
	var t := 0
	for q in pts:
		while ((q - pl.global_position) * Vector3(1, 0, 1)).length() > 0.7 and t < 60 * 70 and pl.health > 0.0:
			var d: Vector3 = (q - pl.global_position) * Vector3(1, 0, 1)
			if pl.controls_enabled:
				pl.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
			await physics_frame
			t += 1
	Input.action_release("sprint")
	Input.action_release("move_forward")
	return t < 60 * 70 and pl.health > 0.0


func use(it: Node3D, dirs := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)], dist := 1.1) -> bool:
	var r := await aim_w(it, dirs, dist)
	if r:
		it.interact(world.player)
	return r


func npc_jumps(k: String, n: int) -> float:
	var a = world.animators[k].root
	var prev: Vector3 = a.global_position
	var mx := 0.0
	for i in n:
		await process_frame
		mx = maxf(mx, a.global_position.distance_to(prev))
		prev = a.global_position
	return mx



func D(p: Vector3) -> Vector3:
	return c13.D(p)


func UL(p: Vector3) -> Vector3:
	return c13.UL(p)


var seen := {}


func _run() -> void:
	root.add_child(load("res://game/tests/choice_hand.gd").new())
	load("res://game/minigames/turn_task.gd").auto = true
	load("res://game/minigames/timing_ring.gd").auto = "good"
	load("res://game/minigames/breaker_puzzle.gd").auto = true
	load("res://game/world/chapter13.gd").auto_heave = "good"
	game = root.get_node("Game")
	dlg = root.get_node("Dialogue")
	ps = load("res://game/scenes/World.tscn")
	dlg.line_started.connect(func(_s, t, _d): said.append(t))
	dlg.line_started.connect(func(s, t, _d): _spoke(s, t))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("with="):
			who = a.substr(5)
	dlg.auto_confirm = true
	DEV.prepare(game)
	for cp in ["chapter14_start", "chapter14_district", "chapter14_courtyard", "chapter14_entrance", "chapter14_decision", "chapter14_return", "chapter14_end"]:
		if FileAccess.file_exists(game.checkpoint_path(cp)):
			DirAccess.remove_absolute(game.checkpoint_path(cp))
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	ok("c13_entry", c13 != null and game.has_flag("ch13_started") and game.chapter_number() == 14, str(game.chapter_number()))
	ok("c13_previous_kept", game.has_flag("chapter_12_complete") and game.inventory.count("underground_records") == 1 and game.has_flag("ch12_left_now"))
	ok("c13_title_card", await wait_until(func(): return world.hud.chapter_l.text == "CHAPTER 14  —  INTO THE VEIL", 60 * 8), world.hud.chapter_l.text)
	ok("c13_opening_over", await wait_until(func(): return not c13._busy.get("opening", false), 60 * 20))
	ok("c13_start_checkpoint", FileAccess.file_exists(game.checkpoint_path("chapter14_start")))
	ok("c13_group_home", c13.group().all(func(k): return c13.c10.inside_room(c13._node(k))) and c13._node("Marcus").visible and c12.map_prop != null)

	# ---- scene 1: the map; preparation and the companion
	ok("c13_talk", await wait_talk(func(): return game.has_flag("ch13_talk_done") and p4.choice.is_open(), 90.0)
		and said.has("Great. The creepy road to the creepy place. Love that.") and said.has("If Noah saw that symbol, he might have followed it. Find out where it goes."))
	var labels: Array = []
	for b in p4.choice._box.get_children():
		if b is Button:
			labels.append((b as Button).text)
	ok("c13_companion_options", labels.size() == 5 and "Eddie" in str(labels[0]) and "Marcus" in str(labels) and "INTO THE VEIL" in p4.choice._title.text, str(labels))
	for i in labels.size():
		if who in String(labels[i]):
			p4.choice.pick(i)
			break
	physics_frame.connect(_strangers)
	# as for whoever has played on from Chapter 13: the edge of the world made its list before this chapter's places stood (it used to take the player in the galleries, saves held back)
	var edge: Node = world.world_edge
	var before: Array = Array(edge.points).filter(func(q): return q.distance_to(Vector2(c13.D_ORIGIN.x, c13.D_ORIGIN.z)) > 45.0 and q.y < 45.0)
	edge.points = PackedVector2Array(before)
	ok("c13_edge_as_played_on", edge.distance(c13.U) > 62.0, "%.0f" % edge.distance(c13.U))
	ok("c13_set_out", await wait_until(func(): return game.has_flag("ch13_set_out"), 60) and c13.companion() == who and c13.c9.follows[who].active
		and ["Eddie", "Marcus", "Ruth", "Sarah"].filter(func(n): return c13.c9.follows[n].active) == [who])
	await wait_talk(func(): return not dlg.is_busy(), 10.0)

	# ---- scene 2: the road; the sign twice; the district
	ok("c13_walk_out", await walk_world([c13.c10.hl(Vector3(0.6, 0.7, 4.4)), c13.c10.hl(Vector3(0.6, 0.7, 2.4)), c13.c10.hl(Vector3(0.6, 0.1, 0.0))]),
		str(world.player.global_position))
	ok("c13_walk_road", await walk_world(c13.ROAD), str(world.player.global_position))
	ok("c13_sign1", game.has_flag("ch13_sign1"))
	ok("c13_district", await wait_until(func(): return game.has_flag("ch13_district_reached"), 60) and FileAccess.file_exists(game.checkpoint_path("chapter14_district")))
	ok("c13_walk_sign2", await walk_world([D(Vector3(0.0, 0.2, 5.0))]))
	ok("c13_sign_again", await wait_talk(func(): return said.has("Okay. That's officially not normal."), 20.0))

	# ---- Mist Exposure: it rises in the dense zone, never takes control, falls in clear air
	ok("c13_walk_mist", await walk_world([D(Vector3(-3.5, 0.2, 12.0))]))
	await frames(60 * 7)
	var e1: float = c13.exposure()
	ok("c13_exposure_rises", e1 > 45.0 and c13._heart.playing and c13._overlay.visible and c13._lp_idx >= 0 and world.player.controls_enabled, "%.0f" % e1)
	ok("c13_walk_clear", await walk_world([D(Vector3(-3.5, 0.2, 8.0)), D(Vector3(0.0, 0.2, 2.5))]) or await walk_world([D(Vector3(-5.5, 0.2, 9.0)), D(Vector3(-5.5, 0.2, 2.5)), D(Vector3(0.0, 0.2, 2.5))]))
	await frames(60 * 6)
	ok("c13_exposure_falls", c13.exposure() < 5.0 and not c13._overlay.visible and c13._lp_idx < 0, "%.0f" % c13.exposure())
	ok("c13_health_untouched", world.player.health == 100.0)

	# ---- the street: a Skitter on the roof, a second one patrols; past it on the far side
	ok("c13_walk_street", await walk_world([D(Vector3(4.5, 0.2, 6.0)), D(Vector3(4.5, 0.2, 12.0))]))
	# somebody stands there with their back turned (slow_scares.gd): up to them, and it is over them
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	await walk_world([D(Vector3(2.5, 0.2, 15.6))])
	var slow = load("res://game/encounters/slow_scares.gd").of(world)
	ok("c13_mist_figure", await wait_until(func(): return game.has_flag("slow_mist"), 60 * 6) and await wait_until(func(): return not slow.busy() and slow._step == 0, 60 * 60), str(slow.report))
	ok("c13_partner_comes", c13._comp().global_position.distance_to(world.player.global_position) < 5.5)
	world.player.health = 100.0
	await walk_world([D(Vector3(4.5, 0.2, 12.0))])
	ok("c13_roof_skitter", await wait_talk(func(): return game.has_flag("ch13_street_seen") and said.has("I see it."), 20.0))
	ok("c13_patroller", await wait_until(func(): return c13.skitters.size() == 1, 60 * 6) and world.get_node_or_null("C13_RoofSkitter") == null)
	var hp0: float = world.player.health
	ok("c13_sneak", await walk_world([D(Vector3(4.5, 0.2, 24.0)), D(Vector3(4.5, 0.2, 34.0)), D(Vector3(4.2, 0.2, 36.0)), D(Vector3(4.2, 0.2, 40.0)),
		D(Vector3(7.5, 0.2, 40.0))]), str(world.player.global_position - c13.D_ORIGIN))

	# ---- the checkpoint: note, crank, release
	c13._read_note(null)
	ok("c13_note", game.has_item("checkpoint_note"))
	c13._use_release(null)
	ok("c13_release_needs_crank", not game.has_flag("ch13_gate_open"))
	await wait_talk(func(): return not dlg.is_busy(), 10.0)
	ok("c13_crank_door", await use(c13.its["crank"], [Vector3(-1, 0, 0)], 1.1) and not game.has_flag("ch13_crank_found"))
	await frames(60)
	ok("c13_crank", await use(c13.its["crank"], [Vector3(-1, 0, 0)], 1.1) and await wait_until(func(): return game.has_flag("ch13_crank_found") and not c13._busy.get("crank", false), 90))
	ok("c13_patrol_leaves", await wait_until(func(): return c13.skitters.is_empty(), 60 * 12))
	ok("c13_walk_release", await walk_world([D(Vector3(7.5, 0.2, 40.0)), D(Vector3(4.2, 0.2, 40.0)), D(Vector3(3.2, 0.2, 42.4))]))
	ok("c13_release", await use(c13.its["release"], [Vector3(0, 0, -1)], 1.0) and await wait_until(func(): return game.has_flag("ch13_gate_open"), 60 * 15)
		and c13.crab != null and FileAccess.file_exists(game.checkpoint_path("chapter14_courtyard")))
	if c13.crab == null:
		print("RESULT FAIL (gate not opened)")
		quit(1)
		return
	ok("c13_crab_hidden", c13.crab.get_meta("hidden", false))

	# ---- the Shellcrawler
	for lock in ["Chain", "Padlock"]:
		ok("c13_no_loose_" + lock.to_lower(), c13.gate_model.find_child(lock, true, false) == null)
	# behind the shed nobody on the way in can see it, nor it them; and from its way out the rubble hides who kneels at the first cover
	var body := AABB()
	var first_box := true
	for m in c13.crab.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = m.global_transform * m.get_aabb()
		body = bb if first_box else body.merge(bb)
		first_box = false
	var open := []
	for from_z in [30.0, 40.0, 44.0, 47.0, 49.0]:
		for from_x in [-1.8, 0.0, 1.8]:
			for i in 9:
				var at: Vector3 = body.get_center() if i == 8 else body.get_endpoint(i).lerp(body.get_center(), 0.1)
				if not blocked(D(Vector3(from_x, 1.62, from_z)), at):
					open.append([from_x, from_z, i])
	ok("c13_crab_out_of_sight", open.is_empty(), "%s %s" % [body.size, str(open.slice(0, 4))])
	var bare := []
	for i in c13.CRAB_WAY.size() - 1:
		for k in 11:
			var q: Vector3 = (c13.CRAB_WAY[i] as Vector3).lerp(c13.CRAB_WAY[i + 1], k / 10.0)
			if not blocked(D(q + Vector3(0, 0.9, 0)), D(c13.COVERS[0] + Vector3(0, 0.6, 0))):
				bare.append(q)
	ok("c13_hidden_from_it", bare.is_empty(), str(bare.slice(0, 4)))
	var watch := func():
		var cr: Node = c13.get_node_or_null("CoverRun") if c13 else null
		if cr == null or cr._mode != "enter" or cr._way.size() > 2:
			return
		var c: Vector3 = c13.crab.global_position + Vector3(0, 1.2, 0)
		seen["all"] = seen.get("all", 0) + 1
		var eye: Vector3 = world.player.camera.global_position + Vector3(0, world.player.camera.v_offset, 0)
		if world.player.camera.is_position_in_frustum(c) and not blocked(eye, c):
			seen["crab"] = seen.get("crab", 0) + 1
	physics_frame.connect(watch)
	var late := OS.get_cmdline_user_args().has("late")         # (`-- late`: stands there and does not hide)
	ok("c13_walk_gate", await walk_world([D(Vector3(0.0, 0.2, 42.0)), D(Vector3(0.0, 0.2, 48.0))]), str(world.player.global_position - c13.D_ORIGIN))
	ok("c13_told_to_hide", await wait_until(func(): return c13._busy.get("crab", false) and world.player.controls_enabled, 60 * 8))
	if not late:
		ok("c13_walk_to_hide", await walk_world([D(Vector3(-4.8, 0.2, 50.0)), D(Vector3(-4.8, 0.2, 51.3))]), str(world.player.global_position - c13.D_ORIGIN))
	# all the way through: its body in nothing solid, and nobody on their feet (the owner saw it come through the car doors, and themselves standing up between the wrecks)
	var through := {}
	var stood := {"n": 0, "high": 0, "worst": -9.0, "down": false}
	var body_watch := func():
		var cr: Node = c13.get_node_or_null("CoverRun") if c13 else null
		if cr == null or c13.crab == null or not is_instance_valid(c13.crab):
			return
		var q := PhysicsShapeQueryParameters3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 1.15
		q.shape = sp
		q.collision_mask = 1 | 1024
		q.exclude = [world.player.get_rid()]
		q.transform = Transform3D(Basis(), c13.crab.global_position + Vector3(0, 1.5, 0))
		for h in world.get_world_3d().direct_space_state.intersect_shape(q, 2):
			through[cr._mode + " " + String((h["collider"] as Node).name)] = D_inv(c13, c13.crab.global_position)
		var v: float = world.player.camera.v_offset
		stood["down"] = stood["down"] or v < -0.45
		if stood["down"]:
			stood["n"] += 1
			stood["worst"] = maxf(stood["worst"], v)
			if v > -0.4:
				stood["high"] += 1
	physics_frame.connect(body_watch)
	load("res://game/minigames/timing_ring.gd").auto = "bad"
	var crab_hp: float = world.player.health
	ok("c13_crab_reveal", await wait_until(func(): return game.has_flag("ch13_crab_seen") and c13._busy.get("cover", false), 60 * 40) and said.has("Quiet. It hasn't seen us."))
	ok("c13_hid_in_time", c13.report["hid_in_time"] == not late and world.player.global_position.distance_to(D(c13.COVERS[0])) < 0.6 and world.player.health == crab_hp, str(world.player.global_position - c13.D_ORIGIN))
	physics_frame.disconnect(watch)
	ok("c13_crab_in_plain_view", float(seen.get("crab", 0)) > 0.8 * float(seen.get("all", 1)), str(seen))
	ok("c13_caught_once", await wait_until(func(): return world.player.health < crab_hp, 60 * 60))
	load("res://game/minigames/timing_ring.gd").auto = "good"
	ok("c13_passage", await wait_until(func(): return (game.has_flag("ch13_in_passage") and world.player.global_position.y < -40.0 and c13.crab == null), 60 * 90), str(world.player.global_position - c13.D_ORIGIN))
	ok("c13_cover_run", int(c13.report["crab_hits"]) == 1 and float(c13.report["crab_max_step"]) < 0.3 and int(c13.report["cover"]["legs"]) == c13.COVERS.size() and int(c13.report["cover"]["misses"]) == (1 if late else 2) and world.player.health > 0.0, str(c13.report["cover"]))
	physics_frame.disconnect(body_watch)
	ok("c13_crab_goes_through_nothing", through.is_empty(), str(through))
	ok("c13_stays_down", stood["down"] and stood["high"] == 0 and world.player.camera.v_offset == 0.0 and c13.world.animators[c13.companion()].crouch == 0.0, str(stood))
	var inside := []                                               # nobody goes through a wreck
	var from := Vector3(-1.0, 0, 49.0)
	for i in c13.COVER_VIA.size():
		var to: Vector3 = c13.COVERS[i] if i < c13.COVERS.size() else c13.COVER_END
		for leg in [[from, c13.COVER_VIA[i]], [c13.COVER_VIA[i], to], [c13.COVER_VIA[i], to + Vector3(-0.25, 0, -1.15)]]:
			for k in 21:
				var pq := PhysicsShapeQueryParameters3D.new()
				var cap := CapsuleShape3D.new()
				cap.radius = 0.25
				cap.height = 0.95
				pq.shape = cap
				pq.collision_mask = 1
				pq.transform = Transform3D(Basis(), D((leg[0] as Vector3).lerp(leg[1], k / 20.0) + Vector3(0, 0.75, 0)))
				for h in world.get_world_3d().direct_space_state.intersect_shape(pq, 3):
					if not (h["collider"] is VeilSurvivorBody) and h["collider"] != world.player:
						inside.append("leg %d %s" % [i, h["collider"].get_parent().name])
		from = to
	ok("c13_cover_way_is_free", inside.is_empty(), str(inside.slice(0, 5)))
	ok("c13_sees_it_over_the_cover", float(c13.report["cover"].get("seen", 0)) > 0.5 * float(c13.report["cover"].get("peeks", 1)), str(c13.report["cover"]))
	ok("c13_stands_again", absf(world.player.camera.v_offset) < 0.1 and world.player.is_physics_processing(), "%.2f" % world.player.camera.v_offset)
	await frames(30)
	ok("c13_comp_in_passage", c13._comp().global_position.distance_to(world.player.global_position) < 4.0)

	# ---- the passage of echoes
	ok("c13_voice", await wait_talk(func(): return said.has("Then we don't come back this way. Follow the lamps."), 30.0))
	ok("c13_walk_passage", await walk_world([UL(Vector3(0, 0.2, 12.0)), UL(Vector3(12.0, 0.2, 12.0)), UL(Vector3(12.0, 0.2, 26.0))]),
		str(world.player.global_position - c13.U))
	ok("c13_chamber", await wait_talk(func(): return game.has_flag("ch13_chamber_reached") and said.has("Whatever this place is, it wasn't built by the town."), 20.0))
	c13._examine(null, "plaque")
	await wait_talk(func(): return not dlg.is_busy(), 10.0)
	ok("c13_walk_winch", await walk_world([UL(Vector3(17.5, 0.2, 33.0))]))
	ok("c13_winch", await use(c13.its["winch"], [Vector3(-1, 0, 0)], 1.0) and await wait_until(func(): return game.has_flag("ch13_winch_turned"), 60 * 15) and game.has_flag("ch13_winch_turned"))
	await wait_talk(func(): return not dlg.is_busy(), 10.0)
	ok("c13_walk_beam", await walk_world([UL(Vector3(12.0, 0.2, 35.5))]))
	await wait_until(func(): return c13._comp().global_position.distance_to(world.player.global_position) < 6.0, 60 * 6)
	c13._move_beam(null)
	var feel := {"most": 0, "bend": 0.0, "step": 0.0, "near": INF, "in": 0.0}      # the three that come out to look: no kinks, no jumps, and they keep off
	physics_frame.connect(func():
		if c13 == null or not is_instance_valid(c13):
			return
		feel["most"] = maxi(feel["most"], c13.feelers.size())
		for f in c13.feelers:
			if is_instance_valid(f):
				feel["bend"] = maxf(feel["bend"], float(f.limb.report.get("sharpest_bend", 0.0)))
				feel["step"] = maxf(feel["step"], float(f.report["max_step"]))
				feel["near"] = minf(feel["near"], f.limb.tip().distance_to(world.player.camera.global_position))
				feel["in"] = maxf(feel["in"], f.limb.gate.z - f.limb.tip().z))
	ok("c13_entrance", await wait_talk(func(): return game.has_flag("ch13_entrance_open") and said.has("I don't know what that is."), 60.0)
		and c13.report["mist_runs"] == 1 and FileAccess.file_exists(game.checkpoint_path("chapter14_entrance")))
	ok("c13_decision_panel", await wait_talk(func(): return game.has_flag("ch13_collapsed") and p4.choice.is_open(), 40.0)
		and FileAccess.file_exists(game.checkpoint_path("chapter14_decision")))
	ok("c13_feelers", c13.veil_tentacles == 3 and int(feel["most"]) == 3 and c13.feelers.is_empty() and float(feel["bend"]) < 1.4 and float(feel["step"]) < 0.3 and float(feel["near"]) > 1.2 and float(feel["in"]) > 2.5, str(feel))
	ok("c13_mist_fov", c13.report.get("mist_fov_restored", false))
	var trust0: int = world.survivors.trust(who)
	p4.choice.pick(1)
	ok("c13_evidence", await wait_talk(func(): return game.has_flag("ch13_choice_made") and world.player.controls_enabled and not dlg.is_busy(), 60.0)
		and game.has_flag("ch13_choice_evidence") and game.inventory.count("ancient_rubbing") == 1)
	await frames(20)
	ok("c13_evidence_cost", world.survivors.health(who) == "injured" and world.survivors.trust(who) == trust0 - 10 and c13.c9.follows[who].walk_speed < 1.6,
		"%s %d -> %d" % [world.survivors.health(who), trust0, world.survivors.trust(who)])

	# ---- out through the damaged passage, the district in the mist, home
	ok("c13_walk_crawl", await walk_world([UL(Vector3(12.0, 0.2, 31.0)), UL(Vector3(5.0, 0.2, 30.0)), UL(Vector3(-2.6, 0.2, 30.0))]), str(world.player.global_position - c13.U))
	ok("c13_crawl", await use(c13.its["crawl"], [Vector3(1, 0, 0)], 0.8) and await wait_until(func(): return (game.has_flag("ch13_out_of_passage")
		and world.player.global_position.y > -5.0), 60 * 12))
	await frames(60)
	ok("c13_home_chase", await wait_until(func(): return c13.chase != null and world.player.controls_enabled, 60 * 12) and FileAccess.file_exists(game.checkpoint_path("chapter14_run")))
	ok("c13_comp_out", c13._comp().global_position.distance_to(world.player.global_position) < 5.0)
	var back: Array = c13.ROAD.duplicate()
	back.reverse()
	ok("c13_escape_route", await run_steady([D(Vector3(0.0, 0.2, 46.0)), D(Vector3(0.0, 0.2, 42.0)), D(Vector3(0.0, 0.2, 36.0)),
		D(Vector3(0.0, 0.2, 8.0)), D(Vector3(1.0, 0.2, 1.0))] + back + [c13.c10.hl(Vector3(0.6, 0.1, 0.0)), c13.c10.hl(Vector3(0.6, 0.7, 2.4)), c13.c10.hl(Vector3(0.6, 0.7, 4.6))]),
		str(world.player.global_position))
	ok("c13_not_taken_by_the_edge", not world.world_edge.report.get("taken", false) and world.world_edge.state == "idle", str(world.world_edge.report))
	ok("c13_returned", await wait_until(func(): return game.has_flag("ch13_returned"), 120) and FileAccess.file_exists(game.checkpoint_path("chapter14_return")))
	ok("c13_ending", await wait_talk(func(): return game.has_flag("chapter_13_complete") and not c13._busy.get("night", false), 120.0)
		and said.has("We get ready.") and said.has("And what did it cost?") and c13.report["ending_runs"] == 1)
	ok("c13_end_checkpoint", FileAccess.file_exists(game.checkpoint_path("chapter14_end")))
	# after the card, displayed Chapter 15 begins in the same house (chapter14.gd)
	ok("c13_next_chapter", await wait_until(func(): return game.has_flag("ch14_started") and c13.chapter14 != null, 60 * 10) and game.chapter_number() == 15)
	await wait_until(func(): return not c13.chapter14._busy.get("opening", false), 60 * 30)
	ok("c13_ending_restored", c13.report.get("ending_fov_restored", false) and world.player.controls_enabled and c13._lp_idx < 0
		and root.get_viewport().get_camera_3d() == world.player.camera)

	# ---- loads: nothing duplicated, nothing replayed, the choice kept
	await reload()
	ok("c13_load_complete", c13 != null and game.inventory.count("ancient_rubbing") == 1 and c13.crab == null and c13.skitters.is_empty()
		and c13.report["ending_runs"] == 0 and c13.report["mist_runs"] == 0 and String(c13.st()["choice"]) == "evidence"
		and world.survivors.health(who) == "injured")
	# a save of a build up to 14: gone down, says the story, but the player stands in the yard. They wake below, not before stairs that no longer open
	game.load_checkpoint("chapter14_courtyard")
	for f in ["ch13_crab_seen", "ch13_in_passage"]:
		game.flags[f] = true
	game.save_game()
	game.load_game()
	game.load_requested = true
	world.free()
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	ok("c13_stuck_save_mended", world.player.global_position.y < -40.0 and c13._comp().global_position.distance_to(world.player.global_position) < 4.0 and c13.crab == null, str(world.player.global_position - c13.U))
	# the other decision, from the checkpoint before it
	game.load_checkpoint("chapter14_decision")
	game.save_game()
	game.load_game()
	game.load_requested = true
	world.free()
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	ok("c13_decision_again", await wait_until(func(): return p4.choice.is_open(), 60 * 5) and game.has_flag("ch13_collapsed") and not game.has_flag("ch13_choice_made"))
	ok("c13_pinned_again", c13._comp().global_position.distance_to(c13.UL(c13.PINNED)) < 1.0 and world.animators[who].downed == "back", str(c13._comp().global_position - c13.UL(c13.PINNED)))
	var ex0: float = c13.exposure()
	var food0: int = game.inventory.size()
	var health0: String = world.survivors.health(who)            # (Sarah still has her bite)
	p4.choice.pick(0)
	ok("c13_help", await wait_talk(func(): return game.has_flag("ch13_choice_help") and world.player.controls_enabled and not dlg.is_busy(), 60.0)
		and c13.exposure() > ex0 + 5.0 and world.survivors.health(who) == health0 and not game.has_item("ancient_rubbing"), "%.0f -> %.0f" % [ex0, c13.exposure()])

	print("HELP choice %s controls %s busy %s health %.0f state %s was %s lift %s item %s ex %.0f" % [game.has_flag("ch13_choice_help"), world.player.controls_enabled, dlg.is_busy(), world.player.health, world.survivors.health(who), health0, c13._busy, game.has_item("ancient_rubbing"), c13.exposure()])
	ok("c13_only_%s_comes" % who, strange.is_empty(), str(strange))
	physics_frame.disconnect(_strangers)

	# ---- without Marcus
	world.free()
	said.clear()
	DEV.prepare(game, true)
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	await wait_until(func(): return c13 != null and not c13._busy.get("opening", false), 60 * 6)
	ok("c13_lost_talk", await wait_talk(func(): return game.has_flag("ch13_talk_done") and p4.choice.is_open(), 90.0)
		and not said.has("If Noah saw that symbol, he might have followed it. Find out where it goes.") and not c13._node("Marcus").visible
		and not ("Marcus" in str(c13.companion_options())))
	print("RESULT %s" % ("PASS" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
