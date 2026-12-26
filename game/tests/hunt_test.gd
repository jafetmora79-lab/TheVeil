extends SceneTree
## How the creatures of a supply trip hunt (game/world/hunt.gd).
##   (default)  the houses' grids: every room and hiding place can be reached from the front door
##   -- walk=K  a hunter really goes into a third of the houses (K = 0, 1, 2) through a shut door and to the far end
##   -- arts    what each kind is good at: the Hound's nose, holding one's breath, the roof and the window, the torch, the crab, what they learn, Scare intensity
##   -- places  into and out of one hiding place of every kind; nothing solid between the eyes and the room
##   -- windows out of every window of every house
##   -- roofs   a way over the roof of every house for a Skitter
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


var arts_done := false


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
	elif "arts" in args:
		arts_done = false
		await _arts(houses)
		ok("ran_to_the_end", arts_done)
	elif "roofs" in args:
		for s in houses:
			await _roofs(s)
	elif "places" in args:
		await _places(houses)
	elif "windows" in args:
		await _windows(houses.filter(func(h): return not "Cabin" in String(h.house.name)))      # (the hunting cabin is one room)
	elif "hunt" in args:
		await _hunt(houses)
	else:
		for s in houses:
			await _reach(s)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func _places(houses: Array) -> void:
	await built(houses[0])
	await built(houses[1])
	var done := {}
	for h in get_nodes_in_group("veil_hide"):
		if done.get(h.kind, 0) >= (2 if h.kind != "counter" else 4) or (h.scav_house != null and not h.scav_house in [houses[0].house, houses[1].house]):
			continue
		done[h.kind] = done.get(h.kind, 0) + 1
		var at: Vector3 = h.front()
		put(at)
		p.controls_enabled = true
		await frames(30)
		var on: bool = h.kind == "wardrobe" or h.its.all(func(i): return i.collision_layer == 8)
		var was := p.global_position
		if w.player_held():
			print("NOTE a scene holds the player at ", h.kind, at)
			await until(func(): return not w.player_held(), 30.0)
			put(at)
			await frames(5)
			was = p.global_position
		await hu.hide_in(h)
		await frames(20)
		var cam: Vector3 = p.camera.global_position
		var fw: Vector3 = -p.camera.global_basis.z
		var q := PhysicsRayQueryParameters3D.create(cam, cam + fw * 0.9, 1, [p.get_rid()])
		var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(q)
		var own: bool = not hit.is_empty() and (h.piece.is_ancestor_of(hit["collider"]) or h.kind in ["wardrobe", "counter"])
		var inn: bool = p.hiding and not hu.spot.is_empty()
		await hu.come_out()
		await frames(20)
		ok("in_and_out_%s_%d" % [h.kind, done[h.kind]], on and inn and (hit.is_empty() or own) and not p.hiding and p.controls_enabled and p.global_position.distance_to(was) < 0.6, "prompts %s in %s before the eyes: %s, back %.2f m off" % [on, inn, "nothing" if hit.is_empty() else "%s at %.2f" % [hit["collider"].get_parent().name, cam.distance_to(hit["position"])], p.global_position.distance_to(was)])
	ok("every_kind", done.size() == VeilHideSpot.KINDS.size(), str(done))


func _windows(houses: Array) -> void:
	for s in houses:
		var n = await built(s)
		var bad: Array = []
		var out := 0
		for i in n.windows.size():
			var win: Dictionary = n.windows[i]
			var id: int = n.grid.get_closest_point(win["i"])
			put(n.out(n.at(id), id))
			p.controls_enabled = true
			await frames(24)
			if win["it"].collision_layer != 8:
				bad.append("%d no prompt" % i)
				continue
			await hu.climb_out(n, win)
			await frames(30)
			var l: Vector2 = n.local(p.global_position)
			if n.in_rooms(l) or not p.controls_enabled or not win["broken"] or absf(p.global_position.y - n.out(win["o"], n.grid.get_closest_point(win["o"])).y) > 0.3:
				bad.append("%d ends at %s y %.2f" % [i, l, p.global_position.y])
			out += 1
		ok("windows_" + String(s.house.name), bad.is_empty() and out >= 2, "%d ways out %s" % [out, bad])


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
		if hides < (1 if "Cabin" in String(s.house.name) else 2):                       # (the hunting cabin is one room)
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
	while t < 60.0 and (n.local(ai.body.global_position).distance_to(far) > 1.4 or ai.climbing):
		await physics_frame
		t += 1.0 / 60
		still = 0.0 if ai.body.global_position.distance_to(last) > 0.005 else still + 1.0 / 60
		worst = maxf(worst, still)
		last = ai.body.global_position
	var y: float = n.house.to_local(ai.body.global_position).y
	ok("walk_in_" + String(s.house.name), t < 60.0 and absf(y - n.floor_y) < 0.2, "%s %.1f s, longest stop %.1f s, at %s of %s, %s, floor %.2f" % [kind, t, worst, n.local(ai.body.global_position), far, ai.state, y])
	# and out again, over what it left of the doors
	ex._leave(ex.creatures[0], "test")
	var t2 := await until(func(): return not is_instance_valid(ai) or (not ai.climbing) and not n.in_rooms(n.local(ai.body.global_position), 1.5), 30.0)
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


func _roofs(s) -> void:
	var n = await built(s)
	await frames(3)
	var good: Array = n.windows.filter(func(x): return x["eave"] > 0.0)
	var bad: Array = []
	var longest := 0
	for a in good:
		for b in good:
			var way: Array = hu.roof_way(a, b)
			longest = maxi(longest, way.size())
			if way.is_empty():
				bad.append("none")
			for i in range(3, way.size() - 2):
				if (way[i][0] as Vector3).distance_to(way[i - 1][0]) > 2.6:
					bad.append("%.1f m" % (way[i][0] as Vector3).distance_to(way[i - 1][0]))
	var over := 0
	for a in good:
		for b in good:
			over += int(a != b and not hu.roof_way(a, b).is_empty())
	ok("roof_" + String(s.house.name), good.size() >= 2 and longest > 8 and bad.all(func(x): return x == "none"), "%d windows, %d a way in, %d of %d ways over, longest %d, %s" % [n.windows.size(), good.size(), over, good.size() * (good.size() - 1), longest, bad.filter(func(x): return x != "none").slice(0, 4)])


func _arts(houses: Array) -> void:
	var s = houses.filter(func(h): return get_nodes_in_group("veil_hide").any(func(x): return x.scav_house == h.house and x.kind == "wardrobe"))[0]
	var n = await built(s)
	await frames(3)
	shut(n)
	var ward = get_nodes_in_group("veil_hide").filter(func(x): return x.scav_house == s.house and x.kind == "wardrobe")[0]
	var game = root.get_node("Game")
	var hr = load("res://game/world/hunt.gd")
	var door: Dictionary = hu._outer_door(n)
	var porch: Vector2 = hu._porch(n, door)
	var yard: Vector3 = n.out(porch) + (n.out(porch) - n.out(n.rooms[0].get_center())).normalized() * 6.0
	# ---- the Skitter: over the roof, on the pane, in; every frame: no jumps
	p.hiding = true
	p.set_physics_process(false)
	var goal: Vector2 = n.at(n.grid.get_closest_point(n.local(ward.front())))
	put(n.out(goal))
	ex._last_out = n.out(porch)
	var ai = hunter("skitter", yard)
	await frames(5)
	ai.told(n.out(goal), true)
	var high := 0.0
	var wall := ""
	var jump := 0.0
	var last: Vector3 = ai.body.global_position
	var t := 0.0
	while t < 60.0 and is_instance_valid(ai) and (ai.climbing or not n.in_rooms(n.local(ai.body.global_position))):
		await process_frame
		t += 1.0 / 60
		if ai.climbing and wall == "":
			for x in n.windows:
				wall += "%s eave %.1f to: " % [x["o"], x["eave"] - n.house.global_position.y]
				for y in n.windows:
					wall += "%d " % (hu.roof_way(x, y).size() if x["eave"] > 0.0 and y["eave"] > 0.0 else -1)
		jump = maxf(jump, last.distance_to(ai.body.global_position))
		last = ai.body.global_position
		high = maxf(high, n.house.to_local(last).y)
	await frames(60)
	ok("skitter_over_the_roof", t < 60.0 and high > 3.0 and hu.report.get("roof", 0) == 1 and hu.report.get("windows", 0) == 1 and not door["it"].is_open, "%.1f s, %.1f m up, %s" % [t, high, wall])
	ok("skitter_never_jumps", jump < 0.25, "%.2f m in a frame" % jump)
	ok("skitter_on_its_feet", ai.body.global_basis.y.normalized().y > 0.99 and absf(n.house.to_local(ai.body.global_position).y - n.floor_y) < 0.15 and not ai.hold and ai.body.collision_layer != 0, "%.2f" % n.house.to_local(ai.body.global_position).y)
	# shot off the wall
	shut(n)
	ai = hunter("skitter", yard)
	await frames(5)
	ai.told(n.out(goal), true)
	await until(func(): return ai.climbing and ai.body.global_position.y > yard.y + 1.2, 30.0)
	ai.recoil(1.0, "back")
	await frames(60)
	ok("skitter_shot_down", not ai.climbing and not ai.hold and absf(n.house.to_local(ai.body.global_position).y) < 1.0, "%.2f" % n.house.to_local(ai.body.global_position).y)
	p.hiding = false
	p.set_physics_process(true)
	# ---- the torch
	put(yard)
	ai = hunter("skitter", yard + Vector3(5, 0, 0))
	var torch = get_first_node_in_group("veil_flashlight")
	ok("has_torch", torch != null)
	await frames(3)
	p.set_yaw_pitch(-PI * 0.5, -0.12)
	ai._last_seen = p.global_position
	ai.awareness = 1.0
	ai.body.rotation.y = -PI * 0.5
	if torch:
		torch.set_on(true)
		var far0: float = hu.sight(ai)
		ai._start_chase()
		await frames(20)
		ok("torch_stops_it", hu.report.get("dazzled", 0) == 1 and ai.blind_t > 0.0 and ai.body.velocity.length() < 0.1, str(hu.report.get("dazzled", 0)))
		await frames(120)
		ok("not_for_long", ai.blind_t < 0.0 and hu.report["dazzled"] == 1)
		torch.set_on(false)
		ok("torch_seen_from_far", far0 > hu.sight(ai) * 1.3)
	var sg = w.get_node_or_null("Struggle")
	if sg and sg.active:
		sg._finish(true) if sg.has_method("_finish") else null
	# ---- the crab: who stands still is not seen; it hears more; it breaks the door and stays outside
	ai = hunter("crab", yard)
	put(yard + Vector3(5, 0, 0))
	await frames(6)
	ai.body.rotation.y = PI * 0.5
	p.velocity = Vector3.ZERO
	ok("crab_overlooks_still", not ai._can_see(5.0))
	p.velocity = Vector3(2.0, 0, 0)
	ok("crab_sees_moving", ai._can_see(5.0))
	p.velocity = Vector3.ZERO
	shut(n)
	p.hiding = true
	put(n.out(goal))
	ai = hunter("crab", n.out(porch) + (n.out(porch) - n.out(n.rooms[0].get_center())).normalized() * 1.5)
	await frames(3)
	ai.told(n.out(goal), true)
	t = await until(func(): return door["it"].is_open, 40.0)
	ok("crab_breaks_the_door", t >= 0.0, "%.1f s" % t)
	await frames(600)
	ok("crab_stays_outside", not is_instance_valid(ai) or not n.in_rooms(n.local(ai.body.global_position)))
	p.hiding = false
	# ---- the Hound: along the way they walked, into the house, to the wardrobe
	for luck in ["good", "bad"]:
		shut(n)
		for d in n.doors:
			d["it"].set_open(true, true)
		hr.auto_breath = luck
		hu.trail.clear()
		hu.report["nosed"] = 0
		hu.report["dragged"] = 0
		p.health = 100.0
		for c in ex.creatures:
			if is_instance_valid(c["node"]):
				c["node"].queue_free()
		ex.creatures = []
		put(yard)
		var way: Array = hu._route(n, porch, n.local(ward.front()))
		var at: Vector3 = yard
		for q in [n.out(porch)] + way.map(func(x): return n.out(x)):
			while at.distance_to(q) > 0.3:
				at = at.move_toward(q, 0.3)
				put(at + Vector3(0, 0.1, 0))
				await physics_frame
				await process_frame
		put(ward.front())
		await frames(20)
		ward.doors[0].set_open(true, true)
		hu.hide_in(ward)
		await until(func(): return p.hiding and not hu._busy, 3.0)
		ok("trail_laid_" + luck, hu.trail.size() >= 5, "%d" % hu.trail.size())
		ai = hunter("hound", yard)
		await frames(2)
		ai.nose_i = 0
		ai.sure = false
		ai.begin_search(yard)
		t = await until(func(): return hu.report["nosed"] > 0, 45.0)
		ok("hound_follows_" + luck, t >= 0.0, "%.1f s, stands %.1f m off" % [t, ai.body.global_position.distance_to(hu.front)])
		if luck == "good":
			t = await until(func(): return ai.state == "RETURN", 80.0)
			ok("held_breath", hu.report["dragged"] == 0 and p.hiding and t >= 0.0, "%.1f s until it goes" % t)
			hu.come_out()
			await until(func(): return not p.hiding, 3.0)
		else:
			t = await until(func(): return not p.hiding and hu.report["dragged"] == 1, 10.0)
			ok("breathed", t >= 0.0, "%.1f s" % t)
	# ---- the player's own voice in the microphone
	var mic = load("res://game/audio/mic.gd")
	var was_mic = game.settings["microphone"]
	for c in ex.creatures:
		if is_instance_valid(c["node"]):
			c["node"].queue_free()
	ex.creatures = []
	mic.fake = 0.0
	put(yard)
	ai = hunter("hound", yard + Vector3(16, 0, 0))
	ai.body.rotation.y = PI * 0.5
	mic.fake = 0.95
	game.settings["microphone"] = false
	await frames(30)
	ok("mic_off_is_off", int(hu.report.get("voice", 0)) == 0)
	game.settings["microphone"] = true
	await frames(30)
	ok("shout_is_heard", int(hu.report.get("voice", 0)) == 1 and ai.state != "PATROL", str(ai.state))
	mic.fake = 0.0
	await frames(5)
	ok("mic_goes_quiet", mic.level == 0.0)
	mic.fake = -1.0
	game.settings["microphone"] = was_mic
	# ---- the breath with a microphone: nothing to press, only to keep quiet; pulled out in the middle: [SPACE]
	game.settings["microphone"] = true
	hr.auto_breath = ""
	mic.fake_alive = true
	for how in ["quiet", "loud", "unplugged"]:
		for c in ex.creatures:
			if is_instance_valid(c["node"]):
				c["node"].queue_free()
		ex.creatures = []
		mic.fake = 0.05
		mic.fake_alive = true
		p.health = 100.0
		hu.report["dragged"] = 0
		put(ward.front())
		await frames(10)
		ward.doors[0].set_open(true, true)
		hu.hide_in(ward)
		await until(func(): return p.hiding and not hu._busy, 3.0)
		ai = hunter("hound", ward.front())
		await frames(2)
		ai.begin_search(ai.body.global_position)
		hu._nose(ai)
		ok("breath_by_mic_" + how, hu.report["breath_by"] == "microphone")
		await frames(90)
		if how == "loud":
			mic.fake = 0.3
		elif how == "unplugged":
			mic.fake_alive = false
		t = await until(func(): return hu.breath.is_empty(), 9.0)
		await until(func(): return not hu._busy, 3.0)
		ok("mic_" + how, t >= 0.0 and (hu.report["dragged"] == 0) == (how == "quiet"), "%.1f s, dragged %d" % [t, hu.report["dragged"]])
		if p.hiding:
			hu.come_out()
		await until(func(): return not p.hiding, 3.0)
	mic.fake = -1.0
	mic.fake_alive = false
	game.settings["microphone"] = was_mic
	# ---- they cry out, each in their own voice
	var yl = load("res://game/audio/yells.gd")
	yl.cried.clear()
	yl._last.clear()
	put(yard)
	await frames(80)
	root.get_node("Sfx").play("hurt", p.global_position)
	ok("player_cries", yl.cried.size() == 1 and yl.cried[0][0] == yl.PLAYER, str(yl.cried))
	var all := true
	for v in ["youngman", "sheriff", "widow", "craftswoman", "kid", "hiker", "trapper", "mercer", "collector", "drifter", "decorator", "peddler"]:
		for k in ["fear_0", "fear_1", "pain_0", "pain_1"]:
			all = all and ResourceLoader.exists("res://game/audio/yells/%s_%s.wav" % [v, k])
	ok("every_voice_has_yells", all)
	# ---- what they learn, and how hard it is
	var wise: float = hu.wise("hid")
	ok("learned_hiding", wise >= 1.0, str(wise))
	game.world_state["hunt_wise"] = {"hid": 4.0, "threw": 0.0, "night": hu._night()}
	var nights: Dictionary = game.world_state.get("shelter_nights", {})
	nights["t1"] = {}
	game.world_state["shelter_nights"] = nights
	ok("forgets_overnight", hu.wise("hid") == 3.0)
	var was = game.settings["scare"]
	var got := []
	for k in 3:
		game.settings["scare"] = k
		got.append([hu.hearing(ai) if is_instance_valid(ai) else 0.0, ex._lvv("encounter_cooldown_s", 2, [60, 50, 40]), w.fear.often() if w.get("fear") else 0.0])
	game.settings["scare"] = was
	ok("scare_intensity", got[0][1] > got[1][1] and got[1][1] > got[2][1] and got[0][2] < got[2][2], str(got))
	var panel = load("res://game/ui/settings_panel.gd").new()
	root.add_child(panel)
	var btn = panel.find_child("Scare", true, false)
	arts_done = true
	ok("setting_there", btn != null and "Normal" in btn.text)
