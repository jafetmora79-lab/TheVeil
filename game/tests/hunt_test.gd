extends SceneTree
## How the creatures of a supply trip hunt (game/world/hunt.gd).
##   (default)  the houses' grids: every room and hiding place can be reached from the front door
##   -- walk=K  a hunter really goes into a third of the houses (K = 0, 1, 2) through a shut door and to the far end
##   -- hunt    not told anything it knows nothing; noises; hiding seen and unseen; coming out; leaving again
const DEV := preload("res://game/chapters/setups/dev_chapter7.gd")
var fails := 0
var w: Node
var ex: Node
var p: CharacterBody3D
var hu: Node


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func until(f: Callable, secs: float) -> float:
	for i in int(secs * 60):
		if f.call():
			return i / 60.0
		await physics_frame
	return -1.0


func _initialize() -> void:
	_run.call_deferred()
	create_timer(500.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func put(at: Vector3) -> void:
	p.global_position = at + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO


func hunter(kind: String, at: Vector3) -> Node:
	for c in ex.creatures:
		if is_instance_valid(c["node"]):
			c["node"].queue_free()
	ex.creatures = []
	if kind == "hound":
		while not ex._spawn_creature("hound", "hunter", at):
			pass
		ex.creatures[0]["node"].global_position = at
		return ex.creatures[0]["ai"]
	var ai: Node = ex.make_hunter(kind, at, [at], 70.0)
	ai.mind = hu
	ex.creatures.append({"node": ai.body, "ai": ai, "kind": kind, "role": "hunter", "exit": at, "born_el": float(ex.st().get("elapsed", 0.0)), "born": 0.0, "ref": at, "ref_t": 0.0})
	return ai


func shut(n) -> void:
	for d in n.doors:
		d["it"].set_open(false, true)
		d["it"].collision_layer = 8
		d["hits"] = 0


func built(s) -> Object:
	put((s.house as Node3D).global_position + Vector3(0, 0.6, 0))
	var n = hu._nav(s)
	await frames(2)
	while not n.ready:
		hu._build(n, 6)
		await physics_frame
	return n


func _run() -> void:
	var game = root.get_node("Game")
	game.no_save = true
	root.get_node("Dialogue").auto_confirm = true
	DEV.prepare(game)
	game.world_state["supply_grace"] = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(100)
	ex = w.expedition
	hu = ex.hunt
	p = w.player
	p.survival_active = false
	w.sidearm.st()["given"] = true
	if w.get("fear"):
		w.fear.process_mode = Node.PROCESS_MODE_DISABLED
	ex.start("scavenge", false)
	ex._next_hunt = INF
	ex._next_roam = INF
	ex._next_birds = INF
	ex._next_tent = INF
	await frames(10)
	var args := OS.get_cmdline_user_args()
	var houses: Array = hu._houses()
	if args.size() and args[0].begins_with("walk"):
		var k := int(args[0].get_slice("=", 1))
		for i in houses.size():
			if i % 3 == k:
				await _walk(houses[i])
	elif "hunt" in args:
		await _hunt(houses)
	else:
		for s in houses:
			await _reach(s)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func _reach(s) -> void:
	var n = await built(s)
	var d: Dictionary = hu._outer_door(n)
	var miss: Array = []
	if d.is_empty():
		miss.append("no front door")
	else:
		var from: Vector2 = hu._porch(n, d)
		var goals := {}
		for r in n.rooms:
			goals["room " + str(r.get_center())] = r.get_center()
		var hides := 0
		for h in get_nodes_in_group("veil_hide"):
			if h.scav_house == s.house:
				hides += 1
				goals["%s %s" % [h.kind, h.piece.name]] = n.local(h.front())
		for g in goals:
			var pts: Array = hu._route(n, from, goals[g])
			if pts.is_empty() or (pts[-1] as Vector2).distance_to(goals[g]) > 1.3:
				miss.append("%s (%s)" % [g, "no way" if pts.is_empty() else "%.1f m short" % (pts[-1] as Vector2).distance_to(goals[g])])
		if hides < 2:
			miss.append("%d places to hide" % hides)
	ok("reach_" + String(s.house.name), miss.is_empty(), str(miss))


func _walk(s) -> void:
	var n = await built(s)
	shut(n)
	p.hiding = true                                       # (nobody to be seen: only the way is looked at)
	p.set_physics_process(false)
	var from: Vector2 = hu._porch(n, hu._outer_door(n))
	var far := from
	for r in n.rooms:
		if r.get_center().distance_to(from) > far.distance_to(from):
			far = r.get_center()
	far = n.at(n.grid.get_closest_point(far))
	var kind := "hound" if String(s.house.name).right(1).to_int() % 2 == 0 else "skitter"
	var out: Vector2 = from + (from - n.rooms[0].get_center()).normalized() * 1.0
	put(n.out(far))
	ex._last_out = n.out(from)
	var ai = hunter(kind, n.out(out) + Vector3(0, 0.2, 0))
	await frames(5)
	ai.told(n.out(far), true)
	var worst := 0.0
	var still := 0.0
	var last: Vector3 = ai.body.global_position
	var t := 0.0
	while t < 45.0 and n.local(ai.body.global_position).distance_to(far) > 1.4:
		await physics_frame
		t += 1.0 / 60
		still = 0.0 if ai.body.global_position.distance_to(last) > 0.005 else still + 1.0 / 60
		worst = maxf(worst, still)
		last = ai.body.global_position
	var y: float = n.house.to_local(ai.body.global_position).y
	ok("walk_in_" + String(s.house.name), t < 45.0 and absf(y - n.floor_y) < 0.2, "%s %.1f s, longest stop %.1f s, at %s of %s, %s, floor %.2f" % [kind, t, worst, n.local(ai.body.global_position), far, ai.state, y])
	# and out again, over what it left of the doors
	ex._leave(ex.creatures[0], "test")
	var t2 := await until(func(): return not is_instance_valid(ai) or not n.in_rooms(n.local(ai.body.global_position), 1.5), 30.0)
	ok("walk_out_" + String(s.house.name), t2 >= 0.0, "%.1f s" % t2)
	p.hiding = false
	p.set_physics_process(true)


func _hunt(houses: Array) -> void:
	var s = houses.filter(func(h): return get_nodes_in_group("veil_hide").any(func(x): return x.scav_house == h.house and x.kind == "wardrobe"))[0]
	var n = await built(s)
	shut(n)
	var ward = get_nodes_in_group("veil_hide").filter(func(x): return x.scav_house == s.house and x.kind == "wardrobe")[0]
	var bed = get_nodes_in_group("veil_hide").filter(func(x): return x.scav_house == s.house and x.kind == "bed")[0]
	var porch: Vector3 = n.out(hu._porch(n, hu._outer_door(n)))
	# it is told nothing: crouched and still in the house, with its door shut, it finds nobody
	put(ward.front())
	var out: Vector3 = porch + (porch - s.house.to_global(Vector3(n.rooms[0].get_center().x, 0.6, n.rooms[0].get_center().y))).normalized() * 5.0
	var ai = hunter("hound", out)
	await frames(5)
	ai.told(out + Vector3(2, 0, 0), false)
	var t := await until(func(): return ai.state in ["RETURN", "CHASE"], 90.0)
	ok("knows_nothing", t > 3.0 and ai.state == "RETURN" and not hu._outer_door(n)["it"].is_open, "%.1f s, %s" % [t, ai.state])
	# a drawer pulled open upright is heard from the yard; crouched it is not
	ai = hunter("skitter", porch)
	await frames(3)
	ai.state = "PATROL"
	ai.awareness = 0.0
	hu.report["heard"] = 0
	hu.heard(ward.front(), 2.5)
	ok("careful_not_heard", hu.report["heard"] == 0)
	hu.heard(ward.front(), 14.0)
	ok("noise_heard", hu.report["heard"] == 1 and ai.state == "SUSPICIOUS" and ai.sure)
	# hidden before it gets in: it breaks the door, looks round the rooms and goes
	p.set_yaw_pitch(0.0, 0.0)
	put(ward.front())
	await frames(3)
	ward.doors[0].set_open(true, true)
	await frames(3)
	ok("wardrobe_offers", ward.its[0].collision_layer == 8)
	ward.its[0].interact(p)
	await until(func(): return p.hiding and not hu._busy, 3.0)
	var eye: Vector3 = p.camera.global_position
	var l: Vector3 = ward.piece.to_local(eye)
	ok("in_the_wardrobe", absf(l.x) < 0.45 and absf(l.z) < 0.27 and l.y > 1.2 and l.y < 1.8, str(l))
	var look: Vector3 = ward.piece.global_basis.inverse() * -p.camera.global_basis.z
	ok("looks_out", look.z > 0.8, str(look))
	ok("not_held", not w.player_held())
	var near := [99.0]
	t = await until(func():
		near[0] = minf(near[0], ai.body.global_position.distance_to(hu.front))
		return ai.state == "RETURN", 100.0)
	ok("breaks_in", hu.report["smashed"] >= 1)
	ok("searches_and_goes", t > 5.0 and hu.report["dragged"] == 0, "%.1f s, came as near as %.1f m" % [t, near[0]])
	ok("comes_near", near[0] < 1.8, "%.1f" % near[0])
	hu.come_out()
	await until(func(): return not p.hiding, 3.0)
	await frames(10)
	ok("comes_out", p.controls_enabled and not p.shape.disabled and p.global_position.distance_to(ward.front()) < 0.4 and p.is_on_floor(), str(p.global_position - ward.front()))
	# seen getting under the bed: dragged out, and a struggle
	for which in [bed, ward]:
		shut(n)
		p.health = 100.0
		put(which.front())
		var fr: Vector2 = n.local(which.front())
		var at := fr
		for a in 16:
			var q: Vector2 = fr + Vector2.from_angle(TAU * a / 16.0) * 1.9
			if n.is_free(q) and n.clear(n.at(n.grid.get_closest_point(fr)), q) and q.distance_to(fr) > at.distance_to(fr):
				at = q
		ai = hunter("skitter", n.out(at))
		await frames(4)
		var to: Vector3 = p.global_position - ai.body.global_position
		ai.body.rotation.y = atan2(to.x, to.z)
		ai._last_seen = p.global_position
		ai.awareness = 1.0
		ai._bite_t = 9.0
		ai._start_chase()
		await frames(2)
		var before: int = hu.report["dragged"]
		hu.hide_in(which)
		await until(func(): return not hu._busy, 3.0)
		ok("saw_" + which.kind, hu.seen_by == ai or hu.report["dragged"] > before)
		t = await until(func(): return hu.report["dragged"] > before and hu.report.has("fought") and not p.hiding, 12.0)
		await frames(3)
		var sg = w.get_node_or_null("Struggle")
		ok("dragged_from_" + which.kind, t >= 0.0 and ((sg and sg.active) or p.health < 100.0), "%.1f s, struggle %s, health %.0f" % [t, sg and sg.active, p.health])
		if sg and sg.active:
			for i in 600:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = i % 6 == 0
				sg._input(e)
				await physics_frame
				if not sg.active:
					break
		await frames(60)
		ok("free_after_" + which.kind, p.controls_enabled and not p.hiding and not p.shape.disabled)
	ok("floor_kept", absf(n.house.to_local(p.global_position).y - n.floor_y) < 0.3)
	# out of its sight a chase is lost: it runs to where they were last seen and looks round there
	ai = hunter("skitter", out)
	put(out + Vector3(3.0, 0.0, 0.0))
	await frames(4)
	ai._last_seen = p.global_position
	ai.awareness = 1.0
	ai._start_chase()
	await frames(2)
	put(out + Vector3(0, 0.4, 28.0))
	t = await until(func(): return ai.state == "SEARCH", 14.0)
	ok("chase_lost", t >= 0.0 and ai._last_seen.distance_to(p.global_position) > 12.0, "%.1f s, thinks %.1f m wrong" % [t, ai._last_seen.distance_to(p.global_position)])
