extends SceneTree
## THE VEIL - displayed CHAPTER 10 "The Fall of the Supermarket" (chapter9.gd) automated playthrough (headless):
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/chapter9_test.gd
## Also checks the central chapter numbering (game/data/chapters.json): sequential, unique, the right chapter for
## every transition flag, completion labels, save and main-menu labels, an old save without the new fields.
## Then plays the chapter from the developer entry (game/chapters/setups/dev_chapter9.gd): Marcus's talk (talk camera), the
## preparation (real units from the communal stock, a depleted stock, the flashlight check), the warning, the fall,
## the escape on foot through the staff door and the rear exit, Marcus's moment both ways, the rendezvous, loads.

const DEV := preload("res://game/chapters/setups/dev_chapter9.gd")

var fails := 0
var world: Node
var game: Node
var dlg: Node
var ps: PackedScene
var c8: Node
var c9: Node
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
	if world != null and world.conversing:                      # (the story talks take the player in hand; wait them out)
		await wait_until(func(): return not world.conversing, 60 * 60)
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


func walk_world(pts: Array) -> bool:
	for p in pts:
		if not await walk_to(p as Vector3):
			return false
	return true


## Up the porch steps (left of the drive) to the rendezvous house's front door, open it, in through the middle of the doorway.
func through_rv_door() -> void:
	var mid: Vector3 = c9.rv_house.to_local(c9.rv_door.focus_point())
	await walk_world([c9.rv_house.to_global(Vector3(-3.0, 0.0, -1.5)), c9.rv_house.to_global(Vector3(-3.0, 0.6, 2.7)), c9.rv_house.to_global(Vector3(mid.x, 0.0, mid.z - 1.3))])
	if not c9.rv_door.is_open:
		c9.rv_door.interact(world.player)
		await frames(60)
	await walk_to(c9.rv_house.to_global(Vector3(mid.x, 0.6, mid.z + 1.9)))


func aim(it: Node3D, dirs: Array, dist := 1.2) -> bool:
	await idle()
	if world != null and world.conversing:                      # (the story talks take the player in hand; wait them out)
		await wait_until(func(): return not world.conversing, 60 * 60)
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


func _initialize() -> void:
	_run.call_deferred()
	create_timer(1500.0).timeout.connect(func():
		print("RESULT FAIL (watchdog: test did not finish)")
		quit(1))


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


## Chapter numbering: the central mapping and every display that uses it.
func numbering() -> void:
	var nums: Array = []
	for c in game.chapters:
		nums.append(int(c["n"]))
	var seq := true
	for i in nums.size():
		seq = seq and nums[i] == i + 1
	ok("num_sequential_unique", seq and nums.size() >= 12, str(nums))      # later chapters append to the list
	ok("num_titles", game.chapter_title(1) == "An Ordinary Evening" and game.chapter_title(2) == "One Last Stop"
		and game.chapter_title(10) == "The Fall of the Supermarket")
	var cases := [[{}, 1], [{"arrival_shot": true}, 2], [{"arrival_shot": true, "p3_mist": true}, 3],
		[{"p3_mist": true, "p3_fled_together": true}, 4], [{"p3_in_market": true}, 4], [{"p3_doors_shut": true}, 5],
		[{"p3_doors_shut": true, "p4_slept": true}, 6], [{"c5_started": true, "ch6_started": true}, 7], [{"ch7_started": true}, 8],
		[{"ch8_started": true}, 9], [{"ch8_started": true, "ch9_started": true}, 10]]
	var bad := []
	for c in cases:
		if game.chapter_number(c[0]) != c[1]:
			bad.append("%s -> %d (want %d)" % [str(c[0].keys()), game.chapter_number(c[0]), c[1]])
	ok("num_transitions", bad.is_empty(), str(bad))
	ok("num_labels", game.chapter_label(2) == "CHAPTER 2  —  ONE LAST STOP" and game.chapter_label(10, true) == "CHAPTER 10 COMPLETE  —  THE FALL OF THE SUPERMARKET"
		and game.chapter_name(9) == "Chapter 9: Something at the Doors")
	var steps := []
	for o in game.objectives:
		if String(o["text"]).begins_with("Chapter "):
			steps.append(o["text"])
	ok("num_objective_completion_texts", steps.slice(0, 7) == ["Chapter 6 complete - The First Search", "Chapter 7 complete - Voices in the Mist",
		"Chapter 8 complete - A Trace of Noah", "Chapter 9 complete - Something at the Doors",
		"Chapter 10 complete - The Fall of the Supermarket", "Chapter 11 complete - No Safe Road",
		"Chapter 12 complete - The Farm Road"], str(steps))
	# an existing save written before the numbering fix (no "chapter" fields): its label comes from its flags
	var f := FileAccess.open(game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": game.SAVE_VERSION, "flags": {"ch7_started": true, "c5_started": true}, "inventory": [],
		"world_state": {}, "player": {}, "vehicle": {}, "play_time": 1.0}))
	f.close()
	ok("num_old_save_label", game.saved_chapter_name() == "Chapter 8: A Trace of Noah", game.saved_chapter_name())
	var menu = load("res://game/scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	await frames(3)
	var cont: Button = null
	for b in menu.find_children("*", "Button", true, false):
		if String((b as Button).text).to_lower().begins_with("continue"):     # (the menu shows its labels in capitals)
			cont = b
	ok("num_menu_continue_label", cont != null and cont.text.to_lower() == "continue  -  chapter 8: a trace of noah", cont.text if cont else "-")
	menu.free()


func _run() -> void:
	root.add_child(load("res://game/tests/choice_hand.gd").new())
	game = root.get_node("Game")
	load("res://game/world/evacuation.gd").auto = true             # (the runs that are the player's own: siege_test runs them)
	dlg = root.get_node("Dialogue")
	ps = load("res://game/scenes/World.tscn")
	dlg.auto_confirm = true
	dlg.line_started.connect(func(_s, t, _d): said.append(t))
	await numbering()
	DEV.prepare(game)
	var nights0: int = game.world_state.get("shelter_nights", {}).size()
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	ok("c9_entry", c9 != null and game.has_flag("ch9_started") and game.current_step().get("id", "") == "c9_marcus" and game.chapter_number() == 10,
		game.current_step().get("id", ""))
	ok("c9_title_card", await wait_until(func(): return world.hud.chapter_l.text == game.chapter_label(10), 60 * 20), world.hud.chapter_l.text)
	world.save()
	ok("c9_save_has_chapter", game._read_save().get("chapter", 0) == 10 and game.saved_chapter_name() == "Chapter 10: The Fall of the Supermarket")
	ok("c9_night_once", game.world_state.get("shelter_nights", {}).size() == nights0)
	ok("c9_atmosphere", world.market.get_node("Lights/Light_SALES_30").visible == false and c8.st()["barricade"] == "broken"
		and c9.marcus.visible and c9.eddie.visible and c9.ruth.visible and c9.sarah.visible)
	ok("c9_npcs_apart_start", npcs_ok() == "", npcs_ok())
	ok("c9_no_sleep_here", not p4.rest.can_rest.call())
	ok("c9_trust", c9.st()["marcus_trust"] == 2 and c9.pin_window() == 13.0)

	# ---- scene 1: Marcus (the shared talk camera)
	ok("c9_marcus_reach", await aim(c9.its["npc_Marcus"], [-Z, Z, X, -X], 1.4))
	c9.its["npc_Marcus"].interact(world.player)
	await frames(30)
	var vc: Camera3D = root.get_viewport().get_camera_3d()
	ok("c9_talk_camera", vc != null and vc.name == "TalkCam" and not world.player.controls_enabled
		and absf(1.0 - vc.fov / world.player.camera.fov - 0.1) < 0.025 and vc.global_position.distance_to(world.player.camera.global_position) < 0.03,
		vc.name if vc else "-")
	ok("c9_speaker_name", world.hud.speaker_l.text in ["MARCUS", "PROTAGONIST", "EDDIE", "RUTH"], world.hud.speaker_l.text)
	ok("c9_decision", await wait_talk(func(): return game.has_flag("ch9_marcus_talked"), 90.0) and said.has("We won't know until we try.")
		and game.current_step().get("id", "") == "c9_gather")
	ok("c9_talk_released", await wait_until(func(): return world.player.controls_enabled and root.get_viewport().get_camera_3d() == world.player.camera, 120))
	await reload()
	await wait_until(func(): return world.player.controls_enabled, 60 * 10)
	ok("c9_load_after_talk", game.has_flag("ch9_marcus_talked") and c9.its["medical"].prompt_text != "" and world.player.controls_enabled)

	# ---- scene 2: preparation (real units; nothing that is not there)
	var stock0: Dictionary = game.shelter_stock().duplicate()
	ok("c9_medical_reach", await aim(c9.its["medical"], [-Z, Z, X, -X], 0.9))
	c9.its["medical"].interact(world.player)
	await frames(10)
	ok("c9_medical_taken", game.has_flag("ch9_medical_done") and game.inventory.count("painkillers") == int(stock0["medical"])
		and game.shelter_stock()["medical"] == 0)
	c9.its["medical"].interact(world.player)
	await frames(5)
	ok("c9_medical_once", game.inventory.count("painkillers") == int(stock0["medical"]))
	# (the food and water are taken from the shelter's supply bin now, its own page; the step itself is tested here)
	c9.its["food"].interact(world.player)
	await frames(10)
	ok("c9_food_water_real_units", game.inventory.count("canned_food") >= 2 and game.shelter_stock()["food"] == int(stock0["food"]) - 2
		and game.shelter_stock()["water"] == 0 and c9.st()["water_taken"] == 1, str(game.shelter_stock()))
	await reload()
	ok("c9_load_supplies_once", game.inventory.count("painkillers") == int(stock0["medical"]) and game.shelter_stock()["medical"] == 0
		and c9.its["medical"].prompt_text == "" and c9.its["food"].prompt_text == "")
	for k in load("res://game/world/who.gd").here(["Eddie", "Ruth", "Sarah"]):
		var it: Interactable = c9.its["npc_" + k]
		ok("c9_reach_" + k, await aim(it, [-Z, Z, X, -X], 1.3))
		it.interact(world.player)
		ok("c9_talk_" + k, await wait_talk(func(): return c9.st()["talked"].get(k, false), 40.0))
		await wait_until(func(): return world.player.controls_enabled and not world.conversing, 120)
	# (the light may already be on from the chapter before: then the last talk completes the preparation)
	if p4.flashlight.on:
		p4.flashlight.set_on(false)
	p4.flashlight.set_on(true)
	ok("c9_prepared", await wait_until(func(): return game.has_flag("ch9_prepared"), 60 * 20))

	# ---- scenes 3-4: the warning, the fall (first person, then the player keeps control)
	ok("c9_warning", await wait_until(func(): return game.has_flag("ch9_warning_started"), 60 * 20))
	var prep_snap := snapshot()
	ok("c9_warning_lines", await wait_until(func(): return said.has("Get away from the windows."), 60 * 25))
	# (since 2026-11-22 the evacuation is one directed sequence, evacuation.gd: the player clicks for the shelf, decides about Marcus, and has control again outside)
	var hand: Node = root.get_node("ChoiceHand")
	ok("c9_marcus_decision", await wait_until(func(): return game.has_flag("ch9_marcus_saved"), 60 * 150) and not game.has_flag("ch9_marcus_lost")
		and c9.marcus.visible and c9.st()["marcus_outcome"] == "survived")
	ok("c9_escaped", await wait_until(func(): return game.has_flag("ch9_escaped"), 60 * 60) and game.has_flag("ch9_supermarket_lost")
		and game.shelter_stock()["food"] == 0 and c9.st()["abandoned_stock"]["food"] == int(stock0["food"]) - 2)
	ok("c9_no_lost_actor", c9.report.get("failures", []).filter(func(f): return not "Hound" in f).is_empty(), str(c9.report.get("failures", [])))
	ok("c9_lookback", await wait_until(func(): return game.has_flag("ch9_lookback_done"), 60 * 20))
	ok("c9_roll_call_alive", await wait_talk(func(): return said.has("All of us. Barely.") and said.has("We don't have another choice."), 40.0)
		and not said.has("Not Marcus."))
	ok("c9_store_closed", p4.rest.interactable.prompt_text == "" and not p4.rest.can_rest.call())
	await reload()
	ok("c9_load_outside", game.has_flag("ch9_escaped") and c9.follows["Eddie"].active and c9.follows["Marcus"].active and c9.hounds.is_empty()
		and game.current_step().get("id", "") == "c9_rendezvous")
	var rv: Vector3 = c9.c6.hl(c9.RV_LOCAL)
	await walk_world([world.market.global_transform * Vector3(8.0, 0.2, 21.0), Vector3(40.0, 0.2, -52.0),
		Vector3(51.0, 0.2, -55.0), Vector3(51.0, 0.2, -59.5)])
	await through_rv_door()
	ok("c9_walk_to_rendezvous", await wait_until(func(): return game.has_flag("ch9_rendezvous_reached"), 60 * 20), "%s in %s busy %s waits %s talk %s %s" % [world.player.global_position, c9._rv_area.overlaps_body(world.player), dlg.is_busy(), dlg.is_waiting(), world.conversing, world.hud.speaker_l.text])
	ok("c9_rendezvous", await wait_talk(func(): return game.has_flag("chapter_9_complete"), 60.0) and said.has("Together.")
		and game.has_flag("supermarket_evacuated") and game.has_flag("next_destination_farms"))
	ok("c9_complete_card", await wait_until(func(): return world.hud.chapter_l.text == game.chapter_label(10, true), 60 * 20), world.hud.chapter_l.text)
	ok("c9_roster", c9.st()["roster"] == ["Eddie", "Ruth", "Sarah", "Marcus"] and c9.st()["marcus_outcome"] == "survived")
	ok("c9_npcs_apart_rendezvous", npcs_ok() == "", npcs_ok())
	# the road out of town (displayed Chapter 11) starts at the rendezvous right after the completion card
	ok("c9_next_chapter_starts", await wait_until(func(): return game.has_flag("ch10_started"), 60 * 20) and c9.chapter10 != null
		and game.chapter_number() == 11 and not game.has_flag("ch11_started"))
	await reload()
	ok("c9_load_complete", game.has_flag("chapter_9_complete") and c9.marcus.visible and not c9.follows["Eddie"].active
		and c9.eddie.global_position.distance_to(c9._rv_porch()) < 10.0 and game.inventory.count("painkillers") == int(stock0["medical"]),
		"vis %s/%s/%s/%s eddie %.1f m from rv, follow %s, pk %d" % [c9.marcus.visible, c9.eddie.visible, c9.ruth.visible, c9.sarah.visible,
		c9.eddie.global_position.distance_to(rv), c9.follows["Eddie"].active, game.inventory.count("painkillers")])

	# ---- Outcome B: (from the pin) nobody pulls him free in time: he is lost; the others escape
	hand.answers["MARCUS"] = 1
	await restore(prep_snap)
	ok("c9_b_lost", await wait_until(func(): return game.has_flag("ch9_marcus_lost"), 60 * 150) and c9.st()["marcus_outcome"] == "lost" and c9.report["lost_runs"] == 1)
	ok("c9_b_out", await wait_until(func(): return game.has_flag("ch9_escaped") and world.player.controls_enabled, 60 * 60) and not c9.marcus.visible)
	hand.answers.clear()
	ok("c9_b_roll_call", await wait_talk(func(): return said.has("Not Marcus."), 40.0))
	await reload()
	ok("c9_b_load", game.has_flag("ch9_marcus_lost") and not c9.marcus.visible and not c9.follows["Marcus"].active and c9.follows["Eddie"].active)
	var rv2: Vector3 = c9.c6.hl(c9.RV_LOCAL)
	await walk_world([world.market.global_transform * Vector3(8.0, 0.2, 21.0), Vector3(40.0, 0.2, -52.0),
		Vector3(51.0, 0.2, -55.0), Vector3(51.0, 0.2, -59.5)])
	await through_rv_door()
	ok("c9_b_walk_to_rendezvous", await wait_until(func(): return game.has_flag("ch9_rendezvous_reached"), 60 * 20))
	ok("c9_b_complete", await wait_talk(func(): return game.has_flag("chapter_9_complete"), 60.0) and said.has("Then we find him. For Marcus.")
		and c9.st()["roster"] == ["Eddie", "Ruth", "Sarah"])
	ok("c9_b_others_alive", c9.eddie.visible and c9.ruth.visible and c9.sarah.visible, "%s/%s/%s" % [c9.eddie.visible, c9.ruth.visible, c9.sarah.visible])

	# ---- trust from the earlier choices: a shorter (never zero) window without it
	await restore(prep_snap, func(): game.world_state["ch9"]["marcus_trust"] = 0)
	ok("c9_trust_window", c9.pin_window() == 7.0 and c9.st()["marcus_trust"] == 0)

	# ---- a depleted stock: the preparation still completes, with a warning
	DEV.prepare(game, 2, {"food": 0, "water": 0, "medical": 0, "batteries": 0})
	world.free()
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	game.flags["ch9_marcus_talked"] = true
	c9._refresh_prompts()
	var inv0: int = game.inventory.size()
	await wait_until(func(): return world.player.controls_enabled, 60 * 10)
	c9.its["medical"].interact(world.player)
	c9.its["food"].interact(world.player)
	await wait_until(func(): return said.has("Not much left. It'll have to do."), 60 * 10)
	ok("c9_depleted_progresses", game.has_flag("ch9_medical_done") and game.has_flag("ch9_food_done") and game.inventory.size() == inv0
		and said.has("Not much left. It'll have to do."))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
