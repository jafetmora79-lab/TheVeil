extends SceneTree
## Nobody walks out of a scene (game/world/scene_stay.gd). Chapter 6: the player starts the radio and then does nothing but run for the back door, the front door and round the house, with the real keys: they stay in
## the kitchen until it is over, both doors stay shut, and when the thing hits the window they are inside, looking at it. Then the way is free. And the plain circle, from inside and from outside.
var fails := 0
var w: Node
var c5: Node


func ok(n: String, c: bool, extra := "") -> void:
	if not c:
		fails += 1
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", extra])


func _initialize() -> void:
	_run.call_deferred()


func head_for(p: Vector3) -> void:
	var d: Vector3 = p - w.player.global_position
	if w.player.controls_enabled:
		w.player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)


func _run() -> void:
	var g := root.get_node("Game")
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter5.gd").prepare(g)
	for f in ["c5_started", "c5_eddie_talked", "c5_marcus_talked", "c5_talked_both", "c5_supplies_checked", "c5_prepared", "c5_left_store", "c5_street_said", "c5_house_reached", "c5_found_said",
			"c5_got_food", "c5_got_batteries", "c5_got_medical", "c5_supplies_done", "map_acquired", "map_tutorial_done", "map_first_loot", "scav_container_tip", "chapter_card_6"]:
		g.flags[f] = true
	g.world_state["c5"] = {"eddie": "following", "survivor": "house"}
	g.player_state = {"in_vehicle": false, "pos": [15.6, 0.95, -68.0], "yaw": PI}
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	for i in 240:
		await physics_frame
	c5 = w.phase4.chapter5
	var pl = w.player
	pl.global_position = c5.hl(Vector3(-2.6, 0.7, 8.2))
	pl.velocity = Vector3.ZERO
	pl.controls_enabled = true
	for i in 30:
		await physics_frame
	var doors: Array = []
	for n in ["Front", "Back"]:
		var d = c5.its.get("c5/%s/INT_Door_%s" % [c5.HOUSE, n])
		ok("door_known_" + n, d != null)
		if d:
			d.set_open(true)                                    # (left standing open on the way in)
			doors.append(d)
	c5.its["radio"].used.emit(pl)
	var goals := [Vector3(-1.3, 0.7, 8.2), Vector3(-1.3, 0.7, 10.2), Vector3(0.6, 0.7, 10.2), Vector3(-1.3, 0.7, 8.0), Vector3(-3.2, 0.7, 7.7), Vector3(-3.2, 0.7, 4.0)]      # out through the arch to the back door; out through the arch to the living room
	var far := 0.0
	var t := 0
	var seen_window := false
	var inside_then := false
	var opened := 0
	var mo = load("res://game/encounters/moments.gd").of(w)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	while not g.has_flag("c5_radio_done") and t < 60 * 120:
		head_for(c5.hl(goals[(t / 90) % goals.size()]))
		await physics_frame
		t += 1
		var l: Vector3 = c5.house.to_local(pl.global_position)
		far = maxf(far, maxf(maxf(-5.2 - l.x, l.x + 0.8), maxf(7.0 - l.z, l.z - 11.4)))
		if t > 90 and doors.any(func(d): return d.is_open):
			opened += 1
		if t % 120 == 0 and pl.controls_enabled:
			for d in doors:
				d.interact(pl)
		if not seen_window and int(mo.report["window"]) > 0:
			seen_window = true
			inside_then = l.x < -0.7 and l.z > 6.9 and l.z < 11.5
	Input.action_release("move_forward")
	Input.action_release("sprint")
	ok("radio_scene_ran", g.has_flag("c5_radio_done") and seen_window, "%.0f s" % (t / 60.0))
	ok("never_out_of_the_kitchen", far < 0.12, "%.2f m past its edge" % far)
	ok("tried_to_leave", w.stay.turned_back > 10, str(w.stay.turned_back))
	ok("doors_stayed_shut", opened == 0, str(opened))
	ok("inside_when_it_hits_the_window", inside_then and float(mo.report.get("deg", 99.0)) < 25.0, "%.0f deg off the glass" % float(mo.report.get("deg", 99.0)))
	ok("over", w.stay._areas.is_empty() and doors.all(func(d): return not d.lock_check.is_valid() or String(d.lock_check.call()) == ""))
	# free again
	var p0: Vector3 = pl.global_position
	pl.global_position = c5.hl(Vector3(-3.2, 0.7, 7.7))
	Input.action_press("move_forward")
	for i in 90:
		head_for(c5.hl(Vector3(-3.2, 0.7, 3.0)))
		await physics_frame
	Input.action_release("move_forward")
	ok("free_afterwards", c5.house.to_local(pl.global_position).z < 6.5, str(c5.house.to_local(pl.global_position)))
	# a circle: from outside one may come nearer, never go further
	pl.global_position = Vector3(6.0, 0.3, -9.0)
	pl.velocity = Vector3.ZERO
	w.stay.here("t", 3.0)
	var c: Vector3 = pl.global_position
	Input.action_press("move_forward")
	for i in 200:
		head_for(c + Vector3(20, 0, 0))
		await physics_frame
	ok("circle_holds", ((pl.global_position - c) * Vector3(1, 0, 1)).length() < 3.1, "%.2f m" % ((pl.global_position - c) * Vector3(1, 0, 1)).length())
	w.stay._areas["t"]["at"] = c - Vector3(4.0, 0, 0)
	for i in 180:
		head_for(c - Vector3(4.0, 0, 0))
		await physics_frame
	ok("way_back_is_free", w.stay.inside("t"))
	Input.action_release("move_forward")
	w.stay.done("t")
	print("RESULT %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
