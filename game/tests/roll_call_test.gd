extends SceneTree
## Nobody is ever left outside (game/world/roll_call.gd): after a supply run whoever came along comes in too, near or far, told to wait or not; the night finds everybody inside; an old save with somebody out there is put right.
var fails := 0


func ok(n: String, c: bool, d: Variant = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game := root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter7.gd").prepare(game)
	game.no_save = true
	var w: Node = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	root.get_node("Dialogue").auto_confirm = true
	var hand: Node = load("res://game/tests/choice_hand.gd").new()
	hand.patience = 0.5
	root.add_child(hand)
	for i in 240: await physics_frame
	var ex = w.expedition
	var c5 = ex._c5()
	var p = w.player
	var ml := func(v: Vector3) -> Vector3: return w.market.to_global(v)
	p.global_position = ml.call(Vector3(1.6, 0.3, 6.5))
	for i in 120: await physics_frame
	print("ROLL ", game.world_state.get("roll", []))
	var who := "Sarah" if "Sarah" in w.shelter_roster() else "Eddie"
	ok("everybody_is_on_the_roll", who in game.world_state.get("roll", []), who)
	for how in ["near", "far", "waiting"]:
		ex.start("scavenge", false)
		w.survivors.begin_trip(who)
		for i in 5: await physics_frame
		var body = w.animators[who].root
		ex.st()["went_out"] = true
		p.global_position = ml.call(Vector3(1.6, 0.3, 6.5))
		body.place_at(ml.call({"near": Vector3(3.0, 0.1, -4.0), "far": Vector3(-14.0, 0.1, -38.0), "waiting": Vector3(8.0, 0.1, -9.0)}[how]))
		if how == "waiting":
			w.survivors.follow.stop()
		ok(how + "_starts_outside", not w.inside_market(body.global_position))
		ex.secure()
		var t := 0.0
		while t < 40.0 and not (w.inside_market(body.global_position) and not c5._doors_open and not w.roll._busy):
			await physics_frame
			t += 1.0 / 60.0
			if fmod(t, 1.5) < 1.0 / 60.0 and t < 18.0:
				var an = w.animators[who]
				print("  %.1f %s walking %s doors %s busy %s held %s" % [t, w.market.to_local(body.global_position).snapped(Vector3.ONE * 0.1), an.is_walking(), c5._doors_open, w.roll._busy, w.player_held()])
		ok(how + "_comes_in", w.inside_market(body.global_position) and not c5._doors_open, "%.1f s %s %s" % [t, w.market.to_local(body.global_position).snapped(Vector3.ONE * 0.1), w.roll.report])
	# asleep: whatever has happened to them, they are in
	var b2 = w.animators[who].root
	b2.reparent(w, true)
	if b2.has_meta("shelter_feet"):
		b2.remove_meta("shelter_feet")
	b2.global_position = ml.call(Vector3(2.0, 0.1, -12.0))
	w.hud.fade.color.a = 1.0
	get_nodes_in_group("veil_roll")[0].now()
	ok("everybody_in_overnight", w.roll.outside().is_empty() and b2.get_parent() == w.market)
	# Sarah on the roof with the other radio (trips.gd)
	w.hud.fade.color.a = 0.0
	game.world_state["trips_gear"] = {"want_radio": true}
	var far := Node3D.new()
	w.add_child(far)
	p.global_position = ml.call(Vector3(0, 0.3, -30))
	far.global_position = p.global_position + p.global_basis.z * 30.0
	ex.creatures.append({"node": far, "ai": null})
	root.get_node("Dialogue").clear()
	print("RADIO ", [w.trips.gear("want_radio"), w.trips.companion(), w.in_talk(), w.fear.ceiling_over(p.global_position), p.global_position.distance_to(far.global_position)])
	w.trips._radio()
	w.trips._radio()
	ok("on_the_radio", int(w.trips.report.get("radio", 0)) == 1, w.shelter_roster())
	ex.creatures.pop_back()
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
