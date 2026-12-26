extends SceneTree
## THE VEIL - supplies step 2 (game/world/trips.gd, door_ambush.gd): what one can carry, what somebody asks for, who comes along, going out late, Skitters over doorways.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/trips_test.gd -- bag | request | late | gun | ruth | seen | caught | places
var fails := 0
var game: Node
var w: Node
var ex: Node
var tr: Node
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
	var mode: String = a[0] if a.size() else "bag"
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	for f in ["vehicle_found", "vehicle_repaired", "map_acquired", "hunt_tip", "ch6_started", "chapter_card_7", "ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready", "ch6_eddie_following", "ch6_left_supermarket", "ch6_walk_said", "ch6_house_found",
			"ch6_ruth_sarah_heard", "ch6_ruth_sarah_choice_directions", "ch6_ruth_sarah_met", "ch6_voice_heard", "ch6_voice_choice_retreat", "ch6_voice_choice_made", "ch6_voice_resolved", "ch6_hound_encounter_started", "ch6_hound_encounter_complete",
			"ch6_return_said", "ch6_returned_to_supermarket", "chapter_6_complete"]: game.flags[f] = true          # (the evening of Chapter 7: the story rests)
	game.world_state["supply_grace"] = true
	game.world_state["shelter_stock"] = {"food": 9, "water": 9, "medical": 0, "batteries": 0}
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(200)
	load("res://game/world/nights.gd").on = true
	ex = w.expedition
	tr = w.trips
	p = w.player
	for i in range(game.inventory.size() - 1, -1, -1):
		if game.shelter_resource(game.inventory[i]) != "": game.inventory.remove_at(i)
	print("NOTE roster ", w.shelter_roster(), " houses ", tr._houses().size(), " today ", ex._today(), " first '", ex.story_first(), "' step ", game.current_step().get("id"), " free ", p.controls_enabled, w.conversing, w.in_car)
	await call("_" + mode)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


## A run, without the menus.
func _out(who := "", at := Vector3(12, 0.4, -26)) -> void:
	ex.start("scavenge", false)
	p.global_position = at
	if who != "":
		w.survivors.begin_trip(who)
		w.animators[who].root.global_position = at + Vector3(1.6, 0, 0)
	await frames(10)


func _pick_up(id: String) -> Node:
	var n := int(game.world_state.get("t_n", 0)) + 1
	game.world_state["t_n"] = n
	ex._cache({"pos": [p.global_position.x + 0.8, p.global_position.y + 0.2, p.global_position.z]}, "exp/t_%d" % n, id, "", "", 1.0)
	var it = ex.its["exp/t_%d" % n]
	it.interact(p)
	await frames(3)
	return it


func _bag() -> void:
	var it = await _pick_up("water_bottle")
	ok("no_limit_at_home", it.taken)
	await _out()
	for i in 7: await _pick_up("water_bottle")
	ok("eight_bottles", absf(tr.used() - 8.0) < 0.01, tr.used())
	it = await _pick_up("canned_food")
	ok("full", not it.taken and w.phase4.choice.is_open() and paused)
	w.phase4.choice.pick(0)
	await frames(5)
	ok("left_it", not it.taken and not paused and p.controls_enabled)
	it.interact(p)
	await frames(5)
	w.phase4.choice.pick(1)
	await frames(8)
	ok("swapped", it.taken and game.has_item("canned_food") and game.inventory.count("water_bottle") == 7, tr.used())
	var e: Dictionary = tr.st()["left"][0]
	var left = ex.its[e["key"]]
	ok("lies_there", is_instance_valid(left) and left.get_parent().visible and left.global_position.distance_to(p.global_position) < 1.2 and absf(left.get_parent().global_position.y - p.global_position.y) < 0.25, left.get_parent().global_position - p.global_position)
	ok("batteries_free", (await _pick_up("batteries")).taken)
	# somebody along: they take it
	w.survivors.begin_trip("Eddie")
	w.animators["Eddie"].root.global_position = p.global_position + Vector3(1.5, 0, 0)
	it = await _pick_up("water_bottle")
	ok("eddie_takes_it", it.taken and w.survivors.pack("Eddie").size() == 1 and not w.phase4.choice.is_open(), w.survivors.pack("Eddie"))
	# the trunk
	var car = w.sedan
	car.global_position = p.global_position + Vector3(3, 0, 0)
	await frames(30)
	ok("trunk_offered", tr._trunk_it.collision_layer == 8, tr._trunk_it.prompt_text)
	tr.load_trunk("in")
	tr.load_trunk("theirs", "Eddie")
	ok("trunk_loaded", tr.trunk().size() == 9 and tr.used() < 0.01 and w.survivors.pack("Eddie").is_empty(), tr.trunk())
	tr._use_trunk(null)
	await frames(4)
	ok("trunk_sheet", w.phase4.choice.is_open())
	w.phase4.choice.pick(1)
	await frames(4)
	# left out in town: it stays in there
	car.global_position = Vector3(150, 0.2, 0)
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 4)
	await frames(5)
	ex.secure()
	await frames(10)
	ok("stays_in_the_car", tr.trunk().size() == 9 and "trunk" in tr.summary(), tr.summary())
	if w.phase4.choice.is_open(): w.phase4.choice.pick(0)
	await frames(4)
	if w.phase4.choice.is_open(): w.phase4.choice.pick(1)
	ex.start("scavenge", true)
	car.global_transform = w._park_lot_xf()
	var f0: int = game.shelter_stock()["water"]
	await frames(5)
	ex.secure()
	ok("unloaded", tr.trunk().is_empty() and game.shelter_stock()["water"] == f0 + 8 and int(ex.st()["collected"].get("water_bottle", 0)) == 8, game.shelter_stock())


func _ask(id: String, answers: Array) -> void:
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 1.2)
	p.controls_enabled = true
	await frames(5)
	ex.its["exit"].interact(p)
	await until(func(): return w.phase4.choice.is_open(), 2.0)
	var i: int = ex.last_menu.find(id)
	ok("menu_has_" + id, i >= 0, ex.last_menu)
	w.phase4.choice.pick(i)
	for x in answers:
		await frames(6)
		print("NOTE sheet: ", w.phase4.choice._title.text.replace("\n", " / "))
		w.phase4.choice.pick(x)
	await frames(10)


func _request() -> void:
	var t0: int = 0
	await _ask("scavenge", [0, 0])
	var r: Dictionary = tr.request()
	ok("asked", not r.is_empty() and ex.active(), r)
	ok("marked", game.world_state.get("map_dest", "") == "part:request" and not w.nav.map_dest_marker().is_empty(), w.nav.map_dest_marker())
	var h = tr._houses().filter(func(x): return x.house.name == r["house"])[0]
	var it = h.loot["request"]
	ok("shut_away", it.collision_layer == 0 and not h._loot_container["request"].is_open)
	var dr = h._loot_container["request"]
	ok("a_hand_open", dr.target.transform.origin.distance_to(dr._base.origin) > 0.03 or not dr.target.transform.basis.is_equal_approx(dr._base.basis))
	ok("the_same_drawer_after_a_load", h.house.get_node(r["at"]) == dr and h.reach(dr) == "", h.reach(dr))
	dr.interact(p)
	await frames(40)
	ok("open_it", it.collision_layer == 8)
	it.interact(p)
	ok("up_in_the_hands", tr.held != null and not p.controls_enabled and not game.has_item(r["item"]) and not it.target.visible, tr.held.view.mesh.get_aabb().size)
	for n in 60:
		await frames(1)
		if tr.held.state == "held": break
	tr.held.close(false)                                       # put back: it lies there still
	await frames(40)
	ok("put_back", tr.held == null and p.controls_enabled and it.target.visible and not it.taken)
	it.interact(p)
	await frames(40)
	tr.held.close(true)
	await frames(40)
	ok("got_it", tr.held == null and p.controls_enabled and game.has_item(r["item"]) and tr.leads().is_empty())
	ok("thinks_of_who_asked", root.get_node("Dialogue").is_busy())
	t0 = w.survivors.trust(r["by"])
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 4)
	await frames(3)
	ex.secure()
	await frames(8)
	ok("handed_over", not game.has_item(r["item"]) and tr.request().is_empty() and (r["by"] == "Survivor" or w.survivors.trust(r["by"]) >= t0 + 8), tr.summary())
	ok("said_so", w.phase4.choice.is_open() and w.phase4.choice._title.text.contains("\""), w.phase4.choice._title.text)
	w.phase4.choice.pick(0)
	await frames(5)
	if w.phase4.choice.is_open(): w.phase4.choice.pick(1)
	ok("what_it_is_good_for", tr.gear(r["item"]) or r["item"] == "want_kit", game.world_state.get("trips_gear"))
	# whoever asked is along: they have it there and then, and the run goes on
	ex.st()["active"] = true
	for who in ["Ruth", "Sarah", "Eddie", "Marcus"]:
		if not w.animators.has(who): continue
		w.survivors.st()["companion"] = who
		var fo = load("res://game/npc/companion_follow.gd").new()
		fo.npc = w.animators[who].root
		w.survivors.follow = fo
		w.animators[who].root.global_position = p.global_position + Vector3(1.5, 0, 0)
		tr.st()["req"] = {"by": who, "for": "", "day": ex._today(), "item": tr.WANTS[who][0]}
		game.add_item(tr.WANTS[who][0])
		tr.found(tr.WANTS[who][0], p)
		ok("given_there_" + who, tr.request().is_empty() and not game.has_item(tr.WANTS[who][0]) and ex.active())
		fo.free()
		w.survivors.follow = null
	w.survivors.st()["companion"] = ""
	ex.st()["active"] = false
	# promised, not brought
	tr.st()["req_day"] = -1
	w.survivors.set_health("Eddie", "injured")
	tr.ask(w.phase4.choice)
	await frames(4)
	print("NOTE sheet: ", w.phase4.choice._title.text)
	w.phase4.choice.pick(0)
	await frames(4)
	r = tr.request()
	ok("the_box_is_narrow", w.phase4.choice._title.size.x <= 690.0, w.phase4.choice._title.size)
	ok("the_hurt_first", r.get("for", "") == "Eddie" and r["item"] == "want_kit", r)
	t0 = w.survivors.trust(r["by"])
	var line: String = tr.night()
	ok("forgotten", line != "" and tr.request().is_empty() and w.survivors.trust(r["by"]) < t0, line)


func _late() -> void:
	ex.st()["scavenged_day"] = ex._today()
	await _ask("late", [0, 0])
	ok("late", tr.late() and ex.level() == 2 and ex.active(), ex.st()["elapsed"])
	ok("finds", tr._late_nodes.size() == 5, tr._late_nodes.map(func(i): return [i.item_id, i.global_position.snapped(Vector3.ONE)]))
	ok("on_the_map", tr.leads().size() >= 5)
	ok("once", not tr.late_available())
	p.global_position = Vector3(12, 0.4, -26)
	await frames(60)
	ok("darker", not w.fog_zones._day.is_empty())
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 4)
	await frames(3)
	ex.secure()
	await frames(8)
	if w.phase4.choice.is_open(): w.phase4.choice.pick(0)
	await frames(8)
	if w.phase4.choice.is_open(): w.phase4.choice.pick(1)
	await frames(30)
	ok("over", not tr.late() and tr._late_nodes.is_empty() and w.fog_zones._day.is_empty() and not "late" in ex.menu_options()["ids"])


func _gun() -> void:
	game.inventory.append("handgun")
	game.inventory_changed.emit()
	await frames(5)
	var sa = w.sidearm
	var n0: int = sa.ammo()
	tr.ask_gun("Marcus", w.phase4.choice)
	await frames(4)
	print("NOTE sheet: ", w.phase4.choice._title.text)
	w.phase4.choice.pick(0)
	await _out("Marcus")
	w.survivors.end_trip({}) if not w.survivors.NAMES.has("Marcus") else null
	ok("lent", tr.lent() and not sa.has_gun() and game.has_item("handgun"))
	var ai = ex.make_hunter("skitter", p.global_position + Vector3(0, 0, -11), [p.global_position], 70.0)
	ai.mind = ex.hunt
	ex.creatures.append({"node": ai.body, "ai": ai, "kind": "skitter", "role": "hunter", "exit": Vector3(0, 0, -60), "born_el": 0.0, "born": 0.0, "ref": Vector3.ZERO, "ref_t": 0.0})
	ai.told(p.global_position, true)
	ai.awareness = 1.0
	ai.state = "CHASE"
	var shot: bool = await until(func(): return tr.report["shots"] >= 2, 12.0)
	ok("marcus_shoots", shot and sa.ammo() == n0 - tr.report["shots"], [tr.report, sa.ammo(), n0, ai.state if is_instance_valid(ai) else "gone"])
	ok("driven_off", await until(func(): return not is_instance_valid(ai) or ai.flee or ai.state == "RETURN" or ai.state == "RECOVER", 6.0))
	ok("player_unhurt", p.health > 60.0, p.health)
	await until(func(): return not tr._stopped, 6.0)
	ok("follows_again", w.survivors.follow.active and not w.animators["Marcus"].aim_at.is_finite())
	ok("stronger_with_him", tr.pull() == 1.5)
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 4)
	await frames(3)
	ex.secure()
	await frames(20)
	ok("gun_back", sa.has_gun() and not tr.lent())
	# how hard they bite
	var b := []
	for k in 3:
		game.settings["scare"] = k
		b.append(tr.bite())
	game.settings["scare"] = 1
	ok("bites", b == [0.6, 1.0, 1.4], b)


func _house_with_door() -> Array:
	for h in tr._houses():
		if tr.ambush.place(h): return [h]
	return []


func _ruth() -> void:
	var h = tr._houses()[0]
	await _out("Ruth", h.house.to_global(Vector3(0, 0.7, 0)))
	var r: Dictionary = h.house.get_meta("veil_house")["rooms"][0]
	var rc: Array = r["rect"]
	p.global_position = h.house.to_global(Vector3((rc[0] + rc[2]) * 0.5, 0.75, (rc[1] + rc[3]) * 0.5))
	w.animators["Ruth"].root.global_position = p.global_position + Vector3(0.6, 0, 0)
	await frames(40)
	ok("medicine", h.loot.has("ruth") and h.loot["ruth"].item_id == "painkillers", h.loot.keys())


## Every house: is there a doorway for it, room round it, and nobody sees it come.
func _places() -> void:
	await _out()
	var n := 0
	for h in tr._houses() + []:
		var am = tr.ambush
		if not am.place(h): 
			print("NOTE none in ", h.house.name)
			continue
		n += 1
		var s := SphereShape3D.new()
		s.radius = 0.22
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = s
		q.transform.origin = am.at - Vector3(0, 0.35, 0)
		q.collision_mask = 1
		var hit = w.get_world_3d().direct_space_state.intersect_shape(q, 2)
		ok("free_" + h.house.name, hit.is_empty() and am.report["unseen"], [am.at.y - am.under.y, Vector2(am.at.x - am.under.x, am.at.z - am.under.z).length(), hit.map(func(x): return x["collider"].get_parent().name)])
		am.node.queue_free()
		am.node = null
	ok("enough", n >= 6, n)


func _ambush_ready() -> Vector3:
	await _out()
	load("res://game/world/door_ambush.gd").force = true
	tr.ambush._busy = true
	var h = _house_with_door()[0]
	tr.ambush._done[h] = true
	for o in tr._houses(): tr.ambush._done[o] = true
	var am = tr.ambush
	for d in ex.hunt._nav(h).doors: d["it"].set_open(true, true)
	var out: Vector3 = ((am.under - am.at) * Vector3(1, 0, 1)).normalized()
	return out


func _stand(at: Vector3, look: Vector3) -> void:
	p.global_position = at + Vector3(0, 0.05, 0)
	var d: Vector3 = look - (at + Vector3(0, 1.6, 0))
	p.set_yaw_pitch(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


func _caught() -> void:
	var out: Vector3 = await _ambush_ready()
	var am = tr.ambush
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	game.settings["scare"] = 1
	var h0: float = p.health
	var sk = am.node
	_stand(am.under + out * 1.1, am.under + Vector3(0, 1.4, 0))
	am._busy = false
	await frames(20)
	ok("waits", am.node == sk and is_instance_valid(sk))
	for i in 40:
		if am.report["caught"]: break
		p.global_position -= out * 0.05
		await frames(1)
	ok("on_them", am.report["caught"] == 1 and not p.controls_enabled)
	ok("over", await until(func(): return not am._busy, 14.0))
	ok("clicked_off", p.controls_enabled and p.health >= h0 - 1.0, [h0, p.health])


func _seen() -> void:
	var out: Vector3 = await _ambush_ready()
	var am = tr.ambush
	_stand(am.at * Vector3(1, 0, 1) + Vector3(0, am.under.y, 0) - out * 2.2, am.at - Vector3(0, 0.3, 0))
	am._busy = false
	var n0: int = ex.creatures.size()
	print("NOTE calm ", am._calm(), " talk ", w.in_talk(), " held ", w.player_held(), " run ", tr.running())
	ok("noticed", await until(func(): return am.report["seen"] == 1, 4.0), [am._sees(0.0), am._look, am.at, p.global_position])
	await until(func(): return not am._busy, 3.0)
	var c: Dictionary = ex.creatures[-1] if ex.creatures.size() > n0 else {}
	ok("hunts", not c.is_empty() and c["kind"] == "skitter", c.get("ai").state if c else "")
	await frames(60)
	ok("comes", not c.is_empty() and is_instance_valid(c["ai"]) and c["ai"].state in ["CHASE", "SEARCH", "SUSPICIOUS", "RECOVER"], c["ai"].state if c and is_instance_valid(c["ai"]) else "gone")
