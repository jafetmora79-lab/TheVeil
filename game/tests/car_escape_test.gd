extends SceneTree
## THE VEIL - the player's car in the story: it dies in the mist (`-- dies`), the drive out of town in Chapter 11 (`-- rode`), the car giving out on the way (`-- died`), leaving it (`-- refused`), and having none (`-- none`).
## A robot drives it along the way with throttle, brake and wheel only.
var fails := 0
var w: Node
var game: Node
var p: CharacterBody3D


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _until(c: Callable, secs: float) -> bool:
	for i in int(secs * 60.0):
		if c.call():
			return true
		await physics_frame
	return c.call()


func _end() -> void:
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)


var _wig := 0.0
var _still := 0.0
var _back := 0.0


func _pilot(dt: float) -> Vector3:
	var e := w.get_node_or_null("CarEscape")
	if e == null:
		return Vector3.ZERO
	var car: Node3D = w.sedan
	var i := mini(int(e.report["way"]), e.WAY.size() - 1)
	var m: Vector2 = e.WAY[i]
	var to := car.global_transform.affine_inverse() * Vector3(m.x, car.global_position.y, m.y)
	var a := atan2(-to.x, -to.z)
	var st := clampf(a * 2.2, -1.0, 1.0)
	_wig += dt
	if e.rider.get("on", false):
		st = clampf(st + (0.9 if fmod(_wig, 0.9) < 0.45 else -0.9), -1.0, 1.0)
	if absf(car.speed) < 0.3:
		_still += dt
	else:
		_still = 0.0
	if _still > 0.8:                                             # against something: back, the other way round
		_back = 1.1
		_still = 0.0
	if _back > 0.0:
		_back -= dt
		return Vector3(0.0, 1.0, 1.0 if car.global_position.x > 2.0 else -1.0)
	var want := 9.0 if absf(a) < 0.35 else 4.5
	return Vector3(1.0 if car.speed < want else 0.0, 0.5 if car.speed > want + 1.5 else 0.0, st)


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/minigames/hand_task.gd").auto = "good"
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() > 0 else "rode"
	if mode == "dies":
		await _dies()
		_end()
		return
	load("res://game/chapters/setups/dev_chapter10.gd").prepare(game)
	game.flags["vehicle_found"] = true
	if mode != "none":
		game.flags["vehicle_repaired"] = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 150:
		await physics_frame
	p = w.player
	w.sedan.fuel = 0.4
	w.sedan.condition = 0.9
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	load("res://game/minigames/hand_task.gd").auto = "good"
	var ch: Node = w.phase4_chapter10()
	ok("chapter_11", ch != null)
	ch._talk_eddie(null)
	await _until(func(): return game.has_flag("ch10_plan_done"), 60.0)
	if mode == "none":
		ok("no_car_no_offer", not game.has_flag("ch10_drive_offer") and game.has_flag("said_c10_car_none") or not ch.drive_offered())
		_end()
		return
	ok("offered", ch.drive_offered() and w.sedan.global_position.distance_to(w.get_node("CarLost").world.sedan.global_position) < 0.1)
	ok("car_behind_the_house", w.sedan.global_position.distance_to(Vector3(40, 0.15, -52.5)) < 0.6 and w.sedan.paved(w.sedan.global_position), str(w.sedan.global_position))
	ok("no_spiders_on_it", not w.get_node("CarLost").lost())
	if mode == "refused":
		p.global_position = Vector3(17.0, 0.3, -52.0)
		ok("left_behind", await _until(func(): return game.has_flag("ch10_drive_done"), 3.0) and not game.has_flag("ch10_rode"))
		ok("lost_then", not w.in_car)
		_end()
		return
	p.global_position = w.sedan.exit_spot(w.get_world_3d().direct_space_state, p.get_rid())
	for i in 90:
		await physics_frame
	w.sedan.autopilot = _pilot
	var food: int = game.inventory.count("canned_food")
	w.enter_car()
	ok("at_the_wheel", await _until(func(): return w.in_car, 30.0))
	if mode == "died":
		w.sedan.condition = 0.12
	var e := w.get_node_or_null("CarEscape")
	ok("everybody_aboard", w.survivors._riders.size() == 4, str(w.survivors._riders.size()))
	var rep: Dictionary = e.report if e else {}
	var top := 0.0
	var stuck := 0.0
	var log := 0.0
	for i in 60 * 70:
		await physics_frame
		if game.has_flag("ch10_drive_done"):
			break
		top = maxf(top, w.sedan.speed)
		if w.in_car and absf(w.sedan.speed) < 0.2:
			stuck += 1.0 / 60.0
		log += 1.0 / 60.0
		if log > 4.0:
			log = 0.0
			print("  at %s v %.1f cond %.2f way %d" % [w.sedan.global_position.snappedf(0.1), w.sedan.speed, w.sedan.condition, rep.get("way", 0)])
	ok("over", game.has_flag("ch10_drive_done"), str(rep))
	ok("the_pack_kept_up", rep["pack_near"] < 5.0 and rep["jumps"] >= 1, "%.1f m, %d jumps, %d thrown" % [rep["pack_near"], rep["jumps"], rep["thrown"]])
	for i in 60:
		await physics_frame
	ok("on_foot_free", not w.in_car and p.controls_enabled and p.look_enabled and p.visible and p.is_on_floor(), "%s %s" % [p.controls_enabled, p.global_position])
	ok("view_level", absf(p.camera.rotation.z) < 0.01 and p.camera.position.length() < 0.3, str(p.camera.position))
	ok("picture_back", w.hud.fade.color.a < 0.05)
	var far: Array = []
	for k in ch.group():
		var n: Node3D = ch._node(k)
		if n.global_position.distance_to(p.global_position) > 9.0 or absf(n.global_position.y - p.global_position.y) > 0.6:
			far.append([k, n.global_position])
	ok("everybody_is_there", far.is_empty() and w.survivors._riders.is_empty(), str(far))
	if mode == "rode":
		ok("rode", game.has_flag("ch10_rode") and rep["secs"] > 12.0 and rep["secs"] < 60.0, "%.0f s, top %.1f m/s, stuck %.1f s, condition ended after %d hits" % [rep["secs"], top, stuck, rep["hits"]])
		ok("the_limb", rep["strikes"] == 1)
		ok("bags", game.inventory.count("canned_food") >= food + 2)
		ok("wreck_lies", absf(w.sedan.global_basis.y.y) < 0.3 and w.sedan.global_position.y < 1.4)
		ok("way_free", _way_free())
		w.save()
		game.load_game()
		w.queue_free()
		for i in 5:
			await physics_frame
		w = load("res://game/scenes/World.tscn").instantiate()
		root.add_child(w)
		for i in 150:
			await physics_frame
		ok("wreck_after_a_load", absf(w.sedan.global_basis.y.y) < 0.3 and w.sedan.global_position.distance_to(Vector3(-13.5, 1.0, -2.2)) < 0.5, str(w.sedan.global_position))
		ok("player_after_a_load", w.player.global_position.distance_to(Vector3(-15.6, 0.2, 1.6)) < 2.0 and w.player.controls_enabled, str(w.player.global_position))
		var c2: Node = w.phase4_chapter10()
		w.player.global_position = Vector3(-61.0, 0.3, 0.0)
		for f in ["ch10_car_found", "ch10_car_done", "ch10_roadblock_seen", "ch10_around_done", "ch10_creature_seen", "ch10_followed_done", "ch10_skitter_seen"]:
			game.flags[f] = true
		c2.sarah.global_position = Vector3(-59.0, 0.3, 1.0)
		ok("sarah_rested", await _until(func(): return game.has_flag("ch10_choice_made"), 8.0) and c2.st()["sarah"] == "rested")
	else:
		ok("died_on_the_way", not game.has_flag("ch10_rode") and w.sedan.condition <= 0.0)
	_end()


func _way_free() -> bool:
	var sp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	for z in [0.8, 1.6]:
		if sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-9, 0.9, z), Vector3(-24, 0.9, z), 1 | 4, [p.get_rid()])):
			return false
	return true


func _dies() -> void:
	load("res://game/chapters/setups/dev_chapter7.gd").prepare(game)
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 120:
		await physics_frame
	p = w.player
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	load("res://game/minigames/hand_task.gd").auto = "good"
	game.flags.erase("said_p3_car_dead_once")
	p.global_position = w.sedan.exit_spot(w.get_world_3d().direct_space_state, p.get_rid())
	p.controls_enabled = true
	p.look_enabled = true
	for i in 20:
		await physics_frame
	var c0: Vector3 = p.camera.position
	var t0 := Time.get_ticks_msec()
	w._p3_car_dead()
	ok("car_dies", await _until(func(): return game.flags.get("said_p3_car_dead_once", false), 40.0), "seen %.1f m ahead" % w.car_story.report["ahead"])
	ok("its_lights_are_out", w.sedan.car.get_node("Lights").get_children().all(func(l): return not l is Light3D or not l.visible or not String(l.name).begins_with("Headlight")))
	ok("free_again", p.controls_enabled and p.look_enabled and p.camera.position.distance_to(c0) < 0.01 and w.hud.fade.color.a < 0.05)
	w._p3_car_dead()
	await physics_frame
	ok("once", w.car_story.report["dead_scene"] == 1)
	ok("eddies_idea", w.car_story.at_the_doors() == "cq_eddie_idea")
