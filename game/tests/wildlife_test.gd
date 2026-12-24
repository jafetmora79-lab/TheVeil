extends SceneTree
## The woodland animals: the deer / rabbit clips play and the feet stay on the ground, the raven flies and beats its wings, and the deer on the road crosses
## in front of a moving car and misses it by a couple of metres.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/wildlife_test.gd
var fails := 0


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()
	create_timer(100.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _run() -> void:
	var game := root.get_node("Game")
	game.new_game()
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 30:
		await process_frame
	ok("wildlife_exists", w.wildlife != null and w.wildlife.is_inside_tree())
	var Animal = load("res://game/animals/veil_animal.gd")
	# the plain ground out in the woods road area
	var base := Vector3(58.0, 0.15, 300.0)
	var deer = Animal.spawn(w, "deer", base, 0.0)
	var rab = Animal.spawn(w, "rabbit", base + Vector3(5, 0, 0), 0.0)
	var rav = Animal.spawn(w, "raven", base + Vector3(-5, 0, 0), 0.0)
	rav.fly_circle(base, 20.0, 18.0, 8.0)
	for i in 30:
		await process_frame
	ok("deer_idle_clip", deer.ap != null and deer.ap.is_playing() and String(deer.ap.current_animation) == "fawn_idle04", str(deer.ap.current_animation))
	ok("rabbit_idle_clip", rab.ap.is_playing() and String(rab.ap.current_animation).contains("Idle"))
	# walk and run: they move, the right clip plays, the feet are on the ground
	var p0: Vector3 = deer.global_position
	deer.run_to(p0 + Vector3(30, 0, 0))
	rab.walk_to(rab.global_position + Vector3(0, 0, 10))
	for i in 60:
		await process_frame
	ok("deer_runs", deer.global_position.distance_to(p0) > 6.0 and String(deer.ap.current_animation) == "fawn_run01", "%.1f m" % deer.global_position.distance_to(p0))
	ok("deer_faces_travel", absf(deer.global_transform.basis.z.dot(Vector3.RIGHT)) > 0.9)
	ok("rabbit_walks", String(rab.ap.current_animation).contains("Walk"))
	var low := 1e9
	for i in deer._toes:
		low = minf(low, deer.skel.get_bone_global_pose(i).origin.y)
	ok("deer_feet_on_ground", absf(deer.model.position.y + low * deer.model.scale.y) < 0.1, "toe %.3f" % (deer.model.position.y + low * deer.model.scale.y))
	# the raven: it moves round its circle, the wings are out and beating, the legs tucked
	var q0: Vector3 = rav.global_position
	var wing_min := 9.0
	var wing_max := -9.0
	var travelled := 0.0
	var last: Vector3 = rav.global_position
	for i in 120:
		await process_frame
		travelled += rav.global_position.distance_to(last)
		last = rav.global_position
		var bi: int = rav._bone_of["Bone_017"]
		var wy: float = (rav.skel.get_bone_global_pose(bi).basis * Vector3.DOWN).x       # the shoulder bone's direction
		wing_min = minf(wing_min, wy)
		wing_max = maxf(wing_max, wy)
	ok("raven_flies", travelled > 8.0, "%.1f m in 2 s" % travelled)
	ok("raven_wings_beat", wing_max - wing_min > 0.3, "range %.2f" % (wing_max - wing_min))
	var tip: Vector3 = rav.skel.get_bone_global_pose(rav._bone_of["Bone_016"]).origin
	ok("raven_wing_spread", tip.x > 0.5 and rav.global_position.y > 10.0, "right tip x %.2f (model units), y %.1f" % [tip.x, rav.global_position.y])
	deer.queue_free()
	rab.queue_free()
	rav.queue_free()
	# the deer on the road: a car at 14 m/s heading north (-z); the deer must cross its line ahead of it and clear it by 1.5-6 m
	var car: Node3D = w.sedan
	car.global_position = Vector3(186.4, 0.15, 246.0)
	car.global_transform.basis = Basis(Vector3.UP, 0.10)                       # as people drive: in the lane, a little askew
	car.speed = 14.0
	w.in_car = true
	car.driven = true
	for i in 75:
		await process_frame
	var d = w.wildlife._scare             # (started by the drive itself: out in the woods, heading to town, at speed)
	ok("scare_deer", d != null)
	var wl = w.wildlife
	ok("scare_only_on_the_road", wl.road_ahead(Vector3(195, 0, 200), Vector3(0, 0, -1)).is_empty() and wl.road_ahead(Vector3(185, 0, 200), Vector3(0.4, 0, -0.9).normalized()).is_empty()
		and wl.road_ahead(Vector3(185, 0, 60), Vector3(0, 0, -1)).is_empty() and not wl.road_ahead(Vector3(185, 0, 200), Vector3(0, 0, -1)).is_empty(), "off it, across it, before a bend, on it")
	var off_road := 0.0
	var deer_at := INF
	var up_least := 1.0
	var sc = w.wildlife.scene
	var seen_first := 0.0
	var before := ""                       # nothing gives the second one away: no jumpscare before it is on the glass
	var gap_t := 0.0
	var inside := 9.0
	while is_instance_valid(sc) and not w.wildlife.report.get("scare_done", false) and gap_t < 60.0:
		await process_frame
		gap_t += 1.0 / 60.0
		off_road = maxf(off_road, absf(car.global_position.x - 184.0))          # (the road runs along x = 184 here, 7 m wide)
		if is_instance_valid(sc.first) and absf(float(car.speed)) < 0.1 and sc.second == null and deer_at == INF:
			deer_at = absf(sc.first.global_position.x - 184.0)
		if is_instance_valid(sc.second):
			up_least = minf(up_least, sc.second.global_basis.y.y)
		if is_instance_valid(sc.second) and sc.second.global_position.distance_to(car.global_position) < 4.0:      # no bone of it on the wrong side of the windscreen (or of the doors)
			var inv: Transform3D = car.global_transform.affine_inverse() * sc.second.skel.global_transform
			for bi in sc.second.skel.get_bone_count():
				var q: Vector3 = inv * sc.second.skel.get_bone_global_pose(bi).origin
				if absf(q.x) < 0.9 and q.z > -1.0 and q.z < 1.4 and q.y > 0.9:      # (lower is the engine and the dashboard: nobody sees its legs in there)
					inside = minf(inside, (q - Vector3(0, 0.9, -0.76)).dot(Vector3(0, 0.79, -0.61)))
		if is_instance_valid(sc.first) and sc.second == null:
			var c: Camera3D = car.driver_cam
			if c.is_position_in_frustum(sc.first.global_position + Vector3(0, 1, 0)):
				seen_first += 1.0 / 60.0
			if w.wildlife.report.get("scare_hit", false):
				before = "hit with nothing there"
	print("TEST scare_numbers INFO %s, first seen %.1f s, all of it %.1f s" % [sc.report, seen_first, gap_t])
	ok("scare_first_is_seen", seen_first > 4.0 and float(sc.report["first_gap"]) > 5.0, "%.1f s" % seen_first)
	ok("scare_second_lands_in_view", w.wildlife.report.get("scare_hit", false) and float(sc.report["hit_view_deg"]) < 40.0 and before == "", "%.0f deg" % float(sc.report["hit_view_deg"]))
	ok("scare_face_at_the_glass", float(sc.report["head_off"]) < 0.45, "%.2f m off" % float(sc.report["head_off"]))
	ok("scare_stays_outside", inside > -0.01 and float(sc.report["outside"]) > 0.0, "nearest the driver: %.2f m from the glass, its nose %.2f" % [inside, float(sc.report["outside"])])
	ok("scare_car_stays_in_its_lane", off_road < 2.6 and absf(car.global_rotation.y) < 0.04, "%.2f m, %.3f rad" % [off_road, car.global_rotation.y])
	ok("scare_deer_in_the_street", deer_at < 2.5, "%.2f m from the middle" % deer_at)
	ok("scare_never_on_its_side", up_least > 0.9, "%.2f" % up_least)
	var up: Vector3 = car._crack.transform.basis.y
	ok("scare_crack_lies_on_the_glass", absf(up.dot(Vector3(0, 0.79, -0.61))) < 0.03 and absf((car._crack.position - Vector3(0, 0.9, -0.76)).dot(Vector3(0, 0.79, -0.61))) < 0.02, str(up))
	ok("scare_glass_cracked", car._crack != null and car._crack.visible and game.has_flag("deer_hit"))
	ok("scare_herd", int(sc.report["herd"]) >= 4)
	ok("scare_gives_the_car_back", w.wildlife.report.get("scare_done", false) and not car.drive_script.is_valid() and not car.stalled and gap_t < 32.0, "%.1f s" % gap_t)
	ok("scare_once", w.wildlife.report["scare"] and game.has_flag("deer_scare_done"))
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
