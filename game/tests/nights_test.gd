extends SceneTree
## The supermarket's nights (game/world/nights.gd): the sheet, who goes hungry, the door, the morning.   -- quiet | hold | lose | nail | story | them (pulled off the guard) | them2 (at the threshold) | them3 (lost: Ruth) | them4 (lost: Eddie) | last (after Chapter 9: straight to bed)
var fails := 0


func ok(n: String, c: bool, d = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func until(f: Callable, secs: float) -> float:
	var t := 0.0
	while t < secs:
		if f.call():
			return t
		await process_frame
		t += 1.0 / 60.0
	return -1.0


func _go() -> void:
	var game := root.get_node("Game")
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() > 0 else "quiet"
	load("res://game/chapters/setups/dev_chapter%d.gd" % (8 if mode == "last" else 7 if mode == "them3" else 6)).prepare(game)
	game.no_save = true
	game.world_state["supply_grace"] = true
	if mode == "story":
		for f in ["ch6_started", "chapter_card_7", "ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready", "ch6_eddie_following", "ch6_left_supermarket", "ch6_walk_said", "ch6_house_found", "ch6_ruth_sarah_heard",
				"ch6_ruth_sarah_choice_directions", "ch6_ruth_sarah_met", "ch6_voice_heard", "ch6_voice_choice_retreat", "ch6_voice_choice_made", "ch6_voice_resolved", "ch6_hound_encounter_started", "ch6_hound_encounter_complete", "ch6_return_said",
				"ch6_returned_to_supermarket", "chapter_6_complete"]:
			game.flags[f] = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 150: await physics_frame
	var N = load("res://game/world/nights.gd")
	N.on = true
	var ns = w.nights
	var sv = w.survivors
	var p = w.player
	var p4 = w.phase4
	p.global_position = w.market.to_global(p4.BEDROLL + Vector3(0, 0.3, -1.2))
	p.controls_enabled = true
	for i in 60: await physics_frame
	ok("running", ns.running(), "index %d threat %d people %s" % [ns.index(), ns.threat(), ns.people()])
	if mode in ["last", "places"]:
		await call("_" + mode, game, w, ns)
		print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
		quit()
		return
	var who: Array = w.shelter_roster()
	var n: int = who.size() + 1
	var guard: String = who[0]
	var them: bool = mode.begins_with("them")
	if mode == "them3": guard = "Ruth"
	if mode == "them4": guard = "Eddie"
	N.goes_for = "them" if them else "you"
	N.pull = {"them": "first", "them2": "second"}.get(mode, "never")
	var last: String = who.filter(func(k): return k in sv.NAMES)[-1]
	game.world_state["shelter_stock"] = {"food": n - 1 if mode == "quiet" else n + 4, "water": n + 4, "medical": 1, "batteries": 0}
	if mode == "quiet":
		game.world_state["shelter_stock"]["boards"] = 1      # (and the one left over from the pallets; the others: an older save: no boards in it)
	p.health = 50.0
	N.auto = "bad" if mode == "lose" or them else "good"
	var spots := {}
	for k in who: spots[k] = w.animators[k].root.global_transform
	var at0: Vector3 = p.global_position
	# "Not Yet" leaves everything as it was
	p4.rest.interactable.used.emit(p)
	ok("sheet_opens", await until(func(): return ns.panel != null and ns.panel.is_open(), 3.0) >= 0.0)
	ok("paused", paused)
	ns.panel.press("wait")
	await until(func(): return ns.panel == null, 1.0)
	ok("not_yet", not paused and p.controls_enabled and not ns.planned and not p4.rest._busy)
	p4.rest.interactable.used.emit(p)
	await until(func(): return ns.panel != null and ns.panel.is_open(), 3.0)
	var pn = ns.panel
	await process_frame
	if mode == "quiet":
		ok("one_goes_without", ns.plan["eat"].size() == n - 1 and not ns.plan["eat"].has("You"))
		pn.press("eat:You")
		ok("no_more_than_there_is", not ns.plan["eat"].has("You") and pn._note.text.contains("nothing left"), pn._note.text)
		pn.press("eat:" + last)
		pn.press("eat:You")
		ok("they_go_without", ns.plan["eat"].has("You") and not ns.plan["eat"].has(last), pn._note.text)
	if mode in ["quiet", "story", "hold", "nail"]:
		pn.press("board+")
	if mode == "quiet":
		pn.press("board+")
	if mode == "story":
		ns.st()["boards"] = 3
	if mode in ["quiet", "lose", "story"] or them:
		pn.press("watch:" + guard)
	if mode == "hold":
		pn.press("watch:You")
		sv.set_health(guard, "injured")
		ns.plan["eat"].erase(guard)
		ns.st()["boards"] = 0
	if mode == "nail":
		game.world_state["shelter_stock"]["boards"] = 1
	print("PLAN ", ns.plan, " boards ", ns.boards(), " holds ", ns.holds(), " | ", pn._door.text, " size ", pn.get_child(0).get_child(0).size)
	var f0: int = ns.stock()["food"]
	var trust0: int = sv.trust(last)
	var nights: int = game.world_state.get("shelter_nights", {}).size()
	pn.press("sleep")
	if mode in ["hold", "lose", "nail"]:
		ok("the_door_is_seen", await until(func(): return ns.report.has("sees_door"), 12.0) >= 0.0 and ns.report["sees_door"])
		if mode == "lose":
			var b: Node3D = w.animators[guard].root
			ok("guard_beside", b.visible and b.global_position.distance_to(p.global_position) < 2.2 and b.global_position.distance_to(p.global_position) > 0.8, b.global_position.distance_to(p.global_position))
	if them:
		ok("it_has_them", await until(func(): return ns.report.get("them", "") == guard, 20.0) >= 0.0, ns.report)
		for i in 60: await process_frame
		var b: Node3D = w.animators[guard].root
		ok("on_their_chest", ns.report["on_chest"] < 0.3 and w.animators[guard].downed == "back", ns.report["on_chest"])
		var chest: Vector3 = w.animators[guard].shoulders()
		ok("in_view", p.camera.is_position_in_frustum(chest), "%s from %s" % [chest, p.camera.global_position])
		if mode != "them":
			await until(func(): return ns.report.get("pull", 0) == 2, 9.0)
			for i in (90 if mode == "them2" else 330): await process_frame
			ok("in_its_jaws", ns.report["jaws"] < 1.0, "%s at %s" % [ns.report["jaws"], w.market.to_local(b.global_position)])
		if mode == "them4":
			ok("the_end", await until(func(): return w.death != null, 15.0) >= 0.0 and w.death.words == "EDDIE IS DEAD")
			ok("on_the_screen", await until(func(): return w.death.is_inside_tree() and w.death.report.get("shown", false), 6.0) >= 0.0)
			print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
			quit()
			return
	var t := await until(func(): return game.world_state.get("shelter_nights", {}).size() > nights and not ns.planned, 60.0)
	ok("morning", t >= 0.0, "%.0f s" % t)
	print("REPORT ", ns.report)
	await until(func(): return p.controls_enabled, 10.0)
	ok("free_again", p.controls_enabled and p.look_enabled and not paused)
	ok("told", w.hud.caption_l.text.begins_with("THE MORNING AFTER"), w.hud.caption_l.text.replace("\n", " / "))
	var ate: int = n - 1 if mode in ["quiet", "hold"] else (n - 2 if mode == "them3" else n)      # (the two who are gone eat nothing)
	var lost := 2 if mode == "lose" else 0
	ok("eaten", ns.stock()["food"] == f0 - ate - lost, "%d -> %d" % [f0, ns.stock()["food"]])
	match mode:
		"quiet":
			ok("held_unseen", ns.report["holds"] == 2 and not ns.report.has("sees_door"))
			ok("hungry", sv.hunger(last) == 1 and sv.weak(last) and not last in sv.companion_options() and sv.trust(last) <= trust0 - 7, "trust %d -> %d" % [trust0, sv.trust(last)])
			ok("health_not_touched", sv.health(last) == "healthy")
			await until(func(): return w.animators[last].limp > 0.0, 4.0)
			ok("it_shows", w.animators[last].limp > 0.3)
			ok("they_say_so", sv.remark_for(last) == "sv_%s_hungry" % last)
			ok("tired_guard", ns.st()["tired"] == guard)
			game.world_state["shelter_stock"] = {"food": 2, "water": 2, "medical": 0, "batteries": 0}
			sv.feed(last)
			await until(func(): return w.animators[last].limp <= 0.0, 4.0)
			ok("fed", not sv.weak(last) and last in sv.companion_options() and w.animators[last].limp <= 0.0 and ns.stock()["food"] == 1)
			ok("board_hangs", ns._up.size() == 2 and ns._up[0].is_visible_in_tree())
		"hold":
			ok("worse_without_medicine", sv.health(guard) == "serious")
			ok("held", ns.report["held"] and not ns.report["got_in"])
			ok("watching_costs_rest", p.health < 90.0, p.health)
		"nail":
			ok("nailed", ns.report.get("nailed", false) and ns.boards() == 2 and ns.stock()["boards"] == 0, "boards %d" % ns.boards())
		"lose":
			ok("got_in", ns.report["got_in"] and p.health > 0.0, "health %.0f" % p.health)
			ok("guard_hurt", ns.report.get("hurt", "") == (guard if ns.report["holds"] == 0 else "") and sv.health(guard) == "injured", ns.report)
		"them", "them2":
			ok("saved_and_hurt", sv.health(guard) == ("injured" if mode == "them" else "serious") and p.health > 40.0, "%s %.0f" % [sv.health(guard), p.health])
			ok("up_again", w.animators[guard].downed == "" and not w.animators[guard].getting_up())
		"them3":
			ok("gone", load("res://game/world/who.gd").gone("Ruth") and load("res://game/world/who.gd").gone("Sarah") and not "Ruth" in w.shelter_roster() and not "Sarah" in w.shelter_roster(), w.shelter_roster())
			ok("not_there", not w.animators["Ruth"].root.visible and not w.animators["Sarah"].root.visible)
		"story":
			ok("next_chapter", game.has_flag("ch6_rested") and ns.index() == 2)
	if mode in ["hold", "lose", "nail"] or them:
		if mode == "them3": who = who.filter(func(k): return not k in ["Ruth", "Sarah"])
		ok("pallets_back", p4._pallets["back"].position.distance_to(p4.BACK_PALLET[1]) < 0.02, p4._pallets["back"].position)
		ok("back_where_they_were", p.global_position.distance_to(at0) < 0.4 and who.all(func(k): return (w.animators[k].root.global_position as Vector3).distance_to(spots[k].origin) < 1.5), who.map(func(k): return "%s %.1f" % [k, (w.animators[k].root.global_position as Vector3).distance_to(spots[k].origin)]))
		var bd: Node3D = p4.its["back_door"]
		ok("door_shut", bd.transform.is_equal_approx(p4._base["back"]))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func _last(game: Node, w: Node, ns: Node) -> void:
	game.world_state["shelter_stock"] = {"food": 3, "water": 9, "medical": 0, "batteries": 0}
	for f in ["ch7_rested"]:
		ok("chapter9", game.has_flag(f) and ns.threat() == 0, "%s threat %d" % [ns.people(), ns.threat()])
	w.phase4.rest.bedtime()
	await until(func(): return ns.panel != null and ns.panel.is_open(), 3.0)
	await process_frame
	var size: Vector2 = ns.panel.get_child(0).get_child(0).size
	ok("fits", size.y < 700.0 and size.x < 1240.0, "%s with %d people" % [size, ns.people().size()])
	ok("no_door_no_wait", not ns.panel.buttons.has("board+") and not ns.panel.buttons.has("wait") and ns.plan["eat"].size() == 3)
	ns.panel.press("sleep")
	var t := await until(func(): return game.has_flag("ch8_rested") and not ns.planned, 75.0)
	ok("last_morning", t >= 0.0 and w.hud.caption_l.text.begins_with("THE MORNING AFTER"), w.hud.caption_l.text.replace("\n", " / "))
	ok("no_visit", not ns.report.has("sees_door"))


## The boards that lie about town: in the open, on the ground, with room to walk up to them (a bad one prints the nearest good place).
func _places(_game: Node, w: Node, _ns: Node) -> void:
	for c in w.expedition.cfg["caches"]:
		if c["item"] != "barricade_boards":
			continue
		var at := Vector3(c["pos"][0], 0.2, c["pos"][2])
		w.player.global_position = at + Vector3(0, 30.0, 0)
		for i in 6: await physics_frame
		var good := _open(w, at)
		var near := at
		var r := 2.0
		while not good and near == at and r < 24.0:
			for k in 16:
				var q := at + Vector3(r, 0, 0).rotated(Vector3.UP, k * PI / 8)
				if _open(w, q):
					near = q
					break
			r += 2.0
		ok("place_" + String(c["id"]), good, "" if good else "try %s" % near)


func _open(w: Node, at: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 12, 0), at - Vector3(0, 3, 0), 1, [w.player.get_rid()]))
	if down.is_empty() or absf(down["position"].y - 0.12) > 0.12:
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CylinderShape3D.new()
	s.radius = 1.7
	s.height = 1.4
	q.shape = s
	q.collision_mask = 1
	q.exclude = [w.player.get_rid()]
	q.transform.origin = at + Vector3(0, 1.0, 0)
	return space.intersect_shape(q, 1).is_empty()
