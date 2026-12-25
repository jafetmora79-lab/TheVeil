extends SceneTree
## The story and the supply runs never get in each other's way, and the car stays where it was left (headless):
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/trip_story_test.gd
var fails := 0
var game: Node
var w: Node
var ex: Node
var p4: Node


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func ids() -> Array:
	return ex.menu_options()["ids"]


func pick(id: String) -> bool:
	ex.its["exit"].interact(w.player)
	for i in 120:
		if p4.choice.is_open(): break
		await process_frame
	var i: int = ex.last_menu.find(id) if p4.choice.is_open() else -1
	if i < 0:
		return false
	p4.choice.pick(i)
	await frames(8)
	if p4.choice.is_open():
		p4.choice.pick(0)                                    # alone
	await frames(20)
	return true


func _initialize() -> void:
	_go.call_deferred()
	create_timer(300.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _go() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	game.flags["vehicle_found"] = true
	game.flags["vehicle_repaired"] = true
	game.flags["map_acquired"] = true
	game.world_state["supply_grace"] = true
	game.world_state["shelter_stock"] = {"food": 2, "water": 3, "medical": 0, "batteries": 0}
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(150)
	p4 = w.phase4
	ex = w.expedition
	var p: Node3D = w.player
	var sed: Node3D = w.sedan
	sed.fuel = 0.8
	sed.condition = 1.0
	var c5: Node = p4.chapter5
	for i in 1200:                                              # the card of Chapter 7
		if p.controls_enabled and ex.can_scavenge() and not w.hud.presenting: break
		await process_frame
	sed.global_transform = w._park_lot_xf()
	await frames(10)
	print("NOTE step ", game.current_step().get("id"), " car ", ex.shelter_spot().distance_to(sed.global_position), " ", ex.shelter(), " in ", ex.in_store())

	# ---- every step of Chapters 6 - 10 in the store: a run is offered exactly where the story rests or stands at the doors
	var keep: Dictionary = game.flags.duplicate()
	var may := ["c5_leave", "c5_complete", "c6_leave", "c6_complete", "c7_leave", "c7_complete", "c8_materials", "c9_gather"]
	var bad := []
	for o in game.objectives:
		var id := String(o["id"])
		if not id.substr(0, 3) in ["c5_", "c6_", "c7_", "c8_", "c9_"]:
			continue
		game.flags = keep.duplicate()
		var past := true
		for q in game.objectives:
			if String(q["id"]) == id:
				past = false
			if past:
				game.flags[q["flag"]] = true
			else:
				game.flags.erase(q["flag"])
		if game.current_step().get("id", "") != id:
			bad.append(id + " not reached")
		if (ex.story_first() == "") != (id in may):
			bad.append("%s first=%s" % [id, ex.story_first()])
	game.flags = keep.duplicate()
	ok("a_run_only_where_the_story_rests", bad.is_empty(), str(bad))

	# ---- the owner's case: Chapter 7, before Marcus and Eddie
	ok("chapter_7_starts_with_marcus", game.current_step().get("id") == "c6_marcus")
	ok("no_trip_offered", not ex.scavenge_available() and not "car" in ids() and not "scavenge" in ids(), str(ids()))
	ex.its["exit"].interact(p)
	await frames(10)
	ok("the_doors_say_what_is_first", not p4.choice.is_open() and "Talk to Marcus" in w.hud.hint.text, w.hud.hint.text)
	ex.start("scavenge", true)                                  # an old save, caught between the two
	await frames(90)
	ok("caught_between_ends_by_itself", not ex.active())
	if p4.choice.is_open(): p4.choice.pick(0)
	await frames(10)
	ok("the_objective_is_the_story_again", "Marcus" in w.hud._obj_shown[1] or "Marcus" in str(w.hud._obj_pending), str(w.hud._obj_shown))
	var c6: Node = p4.chapter6 if p4.get("chapter6") else c5.chapter6
	c6._refresh_prompts()
	ok("marcus_can_be_talked_to", c6.its["npc_Marcus"].prompt_text == "[E] Talk")

	# ---- the talks done, the story at the doors: a run may begin, and Eddie's search does not begin with it
	for f in ["ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready"]:
		game.set_flag(f)
	c6._refresh_prompts()
	ex.st()["scavenged_day"] = -1
	await frames(30)
	ok("now_a_run_is_offered", "scavenge" in ids() and "car" in ids(), str(ex.menu_options()["labels"]))
	ok("scavenging_chosen", await pick("scavenge") and ex.active())
	ok("the_objective_is_the_run", w.hud._obj_shown.size() == 2 and w.hud._obj_shown[0] == "Supply run" or str(w.hud._obj_pending).contains("Supply run"), str(w.hud._obj_shown))
	p.global_position = w.market.to_global(Vector3(0, 0.1, -14.0))
	await frames(120)
	ok("eddie_stays_with_the_story", not game.has_flag("ch6_eddie_following") and not game.has_flag("ch6_left_supermarket"))
	ok("still_out", ex.active() and not ex.in_store())
	for i in 9:
		game.add_item("canned_food")
		game.add_item("water_bottle")
	await frames(40)
	ok("enough_means_home", "Get back" in String(ex.trip_words()[1]) or game.inventory.count("canned_food") < 4, str(ex.trip_words()))

	# ---- the car left out in town
	var home := sed.global_transform
	sed.global_position += Vector3(-150, 0, 0)
	await frames(20)
	ok("known_to_be_away", ex.car_away(), ex.car_place())
	p.global_position = w.market.to_global(Vector3(0, 0.1, 6.0))
	await frames(5)
	ex.secure()
	await frames(20)
	ok("told_when_back", "car is still out there" in w.hud.hint.text, w.hud.hint.text)
	for k in 3:
		if p4.choice.is_open(): p4.choice.pick(1 if "sleep" in p4.choice._title.text else 0)       # the summary: on; "Go to sleep?": not yet
		await frames(15)
	ex.st()["scavenged_day"] = -1
	await frames(60)
	var m: Dictionary = ex.menu_options()
	ok("offered_to_be_fetched", "car_fetch" in m["ids"] and not "car" in m["ids"], str(m["labels"]))
	ok("fetch_chosen", await pick("car_fetch") and ex.active())
	var mk: Array = w.nav.map_dest_marker()
	ok("the_marker_leads_to_it", mk.size() == 3 and (mk[0] as Vector3).distance_to(sed.global_position) < 2.0 and mk[2], str(mk))
	ok("the_words_say_so", "Get to your car" in String(ex.trip_words()[1]), str(ex.trip_words()))
	sed.global_transform = home                                 # driven home
	await frames(20)
	ok("home_again_no_marker", w.nav.map_dest_marker().is_empty() and not ex.car_away())
	sed.fuel = 0.0
	ok("an_empty_tank_is_said", "empty" in ex.car_words(), ex.car_words())
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
