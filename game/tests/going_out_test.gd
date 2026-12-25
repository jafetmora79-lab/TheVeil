extends SceneTree
## THE VEIL - build 41: the small map, the road that brings one back, petrol again and again, home, and that the player can always be killed.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/going_out_test.gd -- out | pump | die=<hound|skitter|crab|none|street> | mortal=<n>
var fails := 0
var game: Node
var w: Node


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_go.call_deferred()
	create_timer(260.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _world(flags := []) -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	for f in ["map_acquired"] + flags:
		game.flags[f] = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 1500:
		if i > 100 and w.player.controls_enabled and not w.hud.presenting: break
		await process_frame


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var m := String(a[0]) if a.size() else "out"
	if m == "out": await _out()
	elif m == "pump": await _pump()
	elif m.begins_with("mortal="): await _mortal(int(m.get_slice("=", 1)))
	elif m.begins_with("die="): await _die(m.get_slice("=", 1))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


func _drive(at: Vector3, yaw: float) -> void:
	var car = w.sedan
	car.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	w.player.activate(false)
	w.in_car = true
	car.set_driven(true)


func _out() -> void:
	await _world(["vehicle_found", "vehicle_repaired"])
	var car = w.sedan
	var mm = w.hud.minimap
	car.fuel = 0.5
	var y: float = car.global_position.y
	# ---- the small map
	_drive(Vector3(184, 0.3, 120), 0.0)
	await frames(60)
	ok("map_in_the_car", mm.visible, "%s" % mm.report)
	ok("up_is_ahead", mm.to_sheet(Vector2(184, 90)).y < mm.sheet.size.y * 0.5 - 10 and absf(mm.to_sheet(Vector2(184, 90)).x - mm.sheet.size.x * 0.5) < 1.0)
	ok("east_is_right_going_north", mm.to_sheet(Vector2(204, 120)).x > mm.sheet.size.x * 0.5 + 10)
	var t0 := Time.get_ticks_usec()
	var home: Vector2 = Vector2(w.home.global_position.x, w.home.global_position.z)
	var p: PackedVector2Array = mm.path(Vector2(31, -8), home)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var len := 0.0
	var off := 0
	for i in p.size() - 1:
		len += p[i].distance_to(p[i + 1])
		if i > 1 and i < p.size() - 3 and not w.nav._roads.any(func(r): return (r as Rect2).grow(2.0).has_point(p[i])): off += 1
	ok("the_way_home_goes_by_the_roads", len > 850 and len < 1300 and off == 0, "%.0f m, %d points, %d off the road, %.1f ms" % [len, p.size(), off, ms])
	ok("street_names", mm.street(Vector2(184, 120)) == "COUNTY ROAD" and mm.street(Vector2(68, 500)) == "MAPLE AVE")
	var vs: Vector2 = root.get_visible_rect().size
	ok("on_the_screen", Rect2(Vector2.ZERO, vs).encloses(mm.get_global_rect()), str(mm.get_global_rect()))
	# ---- the big map at the wheel: everything stands still
	game.flags["map_acquired"] = true
	await frames(5)
	ok("note_full_map", mm.report.get("full_map_note") == true)
	var press_m := InputEventKey.new()
	press_m.physical_keycode = KEY_M
	press_m.pressed = true
	w.nav._input(press_m)
	ok("full_map_in_the_car", w.nav.open and paused and w.nav.panel.visible and w.nav.view == "town")
	for i in 5: await process_frame
	w.nav._input(press_m)
	await frames(5)
	ok("folded_up", not w.nav.open and not paused and w.in_car and car.driven and mm.visible)
	# ---- every road out brings one back in
	w.road_loop.find_exits()
	print("NOTE exits ", w.road_loop.exits.size())
	ok("roads_out", w.road_loop.exits.size() >= 10)
	var sp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var bad := []
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.0, 4.4)
	for e in w.road_loop.exits:
		var x: Transform3D = w.road_loop.back_in(e, y)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = Transform3D(x.basis, x.origin + Vector3(0, 0.95, 0))
		q.collision_mask = 1
		q.exclude = [car.get_rid()]
		var hit := sp.intersect_shape(q, 2)
		if not hit.is_empty() or not car.paved(x.origin) or not car.paved(x.origin - x.basis.z * 5.0):
			bad.append([e[0], hit.map(func(h): return h["collider"].name)])
	ok("room_to_come_back_in", bad.is_empty(), str(bad))
	var e: Array = w.road_loop.exits[w.road_loop.exits.size() / 2]
	var s: Vector2 = e[1]
	var at: Vector2 = e[0] - s * 26.0
	car.global_transform = Transform3D(Basis(Vector3.UP, atan2(-s.x, -s.y)), Vector3(at.x, y, at.y))
	car.speed = 0.0
	Input.action_press("move_forward")
	var i := 0
	while w.road_loop.report["loops"] == 0 and i < 1500:
		await physics_frame
		i += 1
	Input.action_release("move_forward")
	ok("driven_out", w.road_loop.report["loops"] == 1, "%d frames, white %.2f" % [i, w.road_loop._white.color.a])
	ok("no_death_out_there", w.world_edge.state != "taken" and w.death == null)
	await frames(330)
	var f: Vector3 = -car.global_basis.z
	ok("back_in_facing_town", Vector2(f.x, f.z).dot(-s) > 0.98 and car.paved(car.global_position), str(car.global_position))
	ok("theirs_again", not car.drive_script.is_valid() and w.road_loop._white.color.a < 0.05 and not w.road_loop.running and car.driven)
	await frames(60)
	ok("no_loop_by_itself", w.road_loop.report["loops"] == 1)
	# ---- home
	var ex = w.expedition
	ok("home_is_worth_it", ex.home_left() == 8, str(ex.home_left()))
	var leads: Array = ex.car_leads().map(func(l): return l[0])
	ok("on_the_map", "part:home" in leads and "part:pump" in leads, str(leads))
	var c := CapsuleShape3D.new()
	c.radius = 0.28
	c.height = 1.5
	for key in ex.its:
		if not String(key).begins_with("exp/cache_home_"): continue
		var n: Node3D = ex.its[key].get_parent()
		var near := INF                                             # a place to stand from which it can be reached and seen
		for k in 32:
			for r in [0.5, 0.8, 1.1, 1.4]:
				var o: Vector3 = n.global_position + Vector3(cos(TAU * k / 32.0), 0, sin(TAU * k / 32.0)) * r
				var g := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.6, 0), o - Vector3(0, 2.4, 0), 1))
				if g.is_empty(): continue
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = c
				q.transform = Transform3D(Basis(), (g["position"] as Vector3) + Vector3(0, 0.85, 0))
				q.collision_mask = 1
				var eye: Vector3 = g["position"] + Vector3(0, 1.6, 0)
				var see := sp.intersect_ray(PhysicsRayQueryParameters3D.create(eye, n.global_position + Vector3(0, 0.12, 0), 1))
				if sp.intersect_shape(q, 1).is_empty() and (see.is_empty() or n.is_ancestor_of(see["collider"])):
					near = minf(near, r)
		ok("reach_" + String(key).get_slice("home_", 1), near < 1.5, "%.1f at %s (house %s)" % [near, n.global_position.snapped(Vector3.ONE * 0.01), w.home.to_local(n.global_position).snapped(Vector3.ONE * 0.01)])


func _pump() -> void:
	await _world(["vehicle_found", "vehicle_repaired"])
	var q = w.expedition.quest
	load("res://game/minigames/hand_task.gd").auto = "good"
	for i in 200:
		if q.ready_sites: break
		await process_frame
	w.expedition.st()["active"] = true
	var car = w.sedan
	car.survival = true
	q.part_state("fuel_can")["taken"] = true
	var can: Node3D = q.sites["fuel_can"]["root"]
	w.player.global_position = Vector3(148.0, 0.3, -15.0)
	for k in 2:
		car.fuel = 0.1
		await frames(40)
		if not can.visible:
			w.player.global_position = Vector3(170.0, 0.3, 2.0)
			w.player.set_yaw_pitch(PI, 0.0)
			await frames(40)
			w.player.global_position = Vector3(148.0, 0.3, -15.0)
			await frames(20)
		ok("a_can_again_%d" % k, can.visible and q.steps["gas/take"].collision_layer == 8)
		await q._take_gas()
		ok("filled_can_%d" % k, game.has_item("fuel_can"), str(q.part_state("fuel_can")))
		await frames(30)
		ok("one_at_a_time_%d" % k, not can.visible and q.steps["gas/take"].collision_layer == 0)
		game.remove_item("fuel_can")
	car.global_transform = Transform3D(Basis(), Vector3(148.4, 0.2, -17.0))          # beside the pump, its filler towards it
	await frames(40)
	var cap: Vector3 = car.global_transform * q.CAP
	print("NOTE cap ", cap, " pump ", cap.distance_to(q.PUMP))
	for k in 2:
		car.fuel = 0.15
		await frames(30)
		ok("tank_offered_%d" % k, q.steps["gas/car"].collision_layer == 8)
		await q._fill_car()
		ok("tank_full_%d" % k, car.fuel > 0.98, "%.2f" % car.fuel)
	await frames(80)
	ok("not_when_full", q.steps["gas/car"].collision_layer == 0 and q._nozzle.global_transform.origin.distance_to(q._nozzle_home.origin) < 0.02)
	ok("control_back", w.player.controls_enabled)


func _die(kind: String) -> void:
	await _world()
	var ex = w.expedition
	var p = w.player
	p.global_position = Vector3(12.0, 0.4, -26.0) if kind == "street" else (w.market.global_transform * Vector3(-4.0, 0.3, 4.2) as Vector3)
	await frames(20)
	if kind != "none":
		var at: Vector3 = p.global_position - p.global_basis.z * 2.4
		var ai
		if kind in ["hound", "street"]:
			var n = load(load("res://game/npc/meshy_npcs.gd").monster_scene(ex.HOUND_PATH)).instantiate()
			w.add_child(n)
			n.global_position = at
			ai = ex.HOUND_AI.new()
			n.add_child(ai)
			ai.setup(n, p, [at])
		else:
			ai = ex.make_hunter(kind, at, [at], 30.0)
		await frames(3)
	p.damage(9999.0, p.global_position + Vector3(0, 0, 1))
	await frames(2)
	var d = w.death
	ok("dies", d != null and d.running)
	var worst := 0.0
	var last: Vector3 = d.cam.global_position
	var n := 0
	var minh := 9.0
	var body_seen := false
	while not d.report.get("fade", false) and n < 60 * 16:
		await process_frame
		n += 1
		if w.hud.fade.color.a < 0.9:
			worst = maxf(worst, d.cam.global_position.distance_to(last))
			var g: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(d.cam.global_position, d.cam.global_position - Vector3(0, 3, 0), 1, [p.get_rid()]))
			if not g.is_empty(): minh = minf(minh, d.cam.global_position.y - g["position"].y)
			var b = w.get_node_or_null("DeathBody")
			if b and b.visible and d.cam.is_position_in_frustum(b.global_position + Vector3(0, 0.3, 0)): body_seen = true
		last = d.cam.global_position
	var r: Dictionary = d.report
	print("NOTE ", r, " %.1f s" % (n / 60.0))
	var want: String = {"none": "skitter", "street": "hound"}.get(kind, kind)
	ok("by_what_had_them", r.get("takedown") == want, str(r.get("takedown")))
	ok("bitten_and_dragged", int(r.get("bites", 0)) == 3 and r.get("dragged", false) and body_seen, "%.1f m" % float(r.get("dragged_m", 0)))
	ok("view_smooth", worst < 0.2, "%.2f" % worst)
	ok("eyes_over_the_floor", minh > 0.1, "%.2f" % minh)
	await frames(90)
	ok("you_died", d.has_node("DeathPanel") and d.get_node("DeathPanel").is_open())


## Chapter `n` from the chapter list, and (even ones) a save that was made with nothing left: ordinary hits kill.
func _mortal(n: int) -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/chapter_select.gd").prepare(game, n)
	game.no_save = true
	game.load_requested = true
	if n % 2 == 0:
		game.player_state["health"] = 0.0
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	var p
	for i in 2400:
		await process_frame
		p = w.player
		if i > 200 and p and p.controls_enabled and not w.hud.presenting and not w.in_talk(): break
	ok("alive_%d" % n, p.health >= 40.0, "%.0f" % p.health)
	ok("can_be_hurt_%d" % n, p.survival_active and not w.in_talk(), "survival %s talk %s" % [p.survival_active, w.in_talk()])
	for k in 12:
		p.damage(12.0, p.global_position + Vector3(1, 0, 0))
	await frames(3)
	ok("dies_%d" % n, p.health <= 0.0 and w.death != null, "%.0f" % p.health)
