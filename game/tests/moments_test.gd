extends SceneTree
## The single scares of game/encounters/moments.gd, each played at its place: the thing is in the middle of the view when the sound comes, nobody is pushed or held afterwards, the eyes are back
## where they belong; it ATTACKS every time (the owner's rule), and lies dead on the floor until nobody looks.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/moments_test.gd
var fails := 0


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var g := root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter10.gd").prepare(g)
	g.load_requested = true
	var w: Node = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	for i in 120:
		await physics_frame
	var p: Node3D = w.player
	var mo = load("res://game/encounters/moments.gd").of(w)
	var cam: Camera3D = p.camera
	var base := cam.position
	for which in ["window", "car", "ceiling", "ceiling_door", "charge", "pump", "pump_lost"]:
		var at := Vector3.ZERO
		var h: Node3D
		if which == "window":
			h = w.get_node("Residential/Houses/HOUSE_04")
			at = h.to_global(Vector3(-2.4, 0.65, 8.2))
		elif which == "car":
			at = Vector3(-58.0, 0.2, 4.2) + Basis(Vector3.UP, 1.71) * Vector3(1.75, 0.0, 0.9)
		elif which == "charge":
			at = Vector3(-58.0, 0.3, 0.0)
		elif which.begins_with("pump"):
			at = Vector3(147.0, 0.25, -15.6)
		else:
			h = w.get_node("Residential/Houses/MILL_HOUSE")
			at = h.to_global(Vector3(0.7, 0.65, 4.6 if which == "ceiling" else 3.9))
			p.set_yaw_pitch(h.global_rotation.y + PI, 0.0)
		p.global_position = at
		p.velocity = Vector3.ZERO
		for i in 20:
			await physics_frame
		mo.report["deg"] = -1.0
		mo.report["near"] = INF
		load("res://game/encounters/moments.gd").auto_on_you = "good"
		var had: int = int(mo.report.get("on_you", 0))
		mo.hold(true)
		var t0 := Engine.get_physics_frames()
		var where: Vector3 = p.global_position
		if which == "window":
			await mo.window(h.to_global(Vector3(-3.0, 2.12, 11.4)), h.global_basis.z.normalized(), [h.to_global(Vector3(-2.6, 3.4, 8.8)), h.to_global(Vector3(-1.6, 3.2, 3.6))], func(): print("  pane: %d triangles out" % load("res://game/encounters/moments.gd").break_pane(h, h.to_global(Vector3(-3.0, 2.12, 11.4)))))
		elif which == "car":
			var bag := [false]
			await mo.on_the_car(w.get_node("C7_AbandonedSedan") if w.has_node("C7_AbandonedSedan") else _car(w), Vector3(-58.0, 0.8, 4.2) + Basis(Vector3.UP, 1.71) * Vector3(0.4, 0.0, 0.8), func(): bag[0] = true)
			ok("car_bag_taken", bag[0])
		elif which.begins_with("pump"):
			load("res://game/encounters/moments.gd").auto_on_you = "good" if which == "pump" else "bad"
			var hp: float = p.health
			p.set_yaw_pitch(1.4, -0.4)
			await mo.on_you()
			mo.report["deg"] = mo.report["on_you_deg"]
			ok(which + "_comes_from_behind", mo.report["on_you_unseen"])
			ok(which + "_costs", bool(mo.report["on_you_won"]) == (which == "pump") and (p.health == hp) == (which == "pump") and p.health > 0.0, "%.0f > %.0f" % [hp, p.health])
		elif which == "charge":
			var n: Node3D = mo._make(Transform3D(Basis(), mo._floor(Vector3(-71.0, 0.5, -1.0))))
			await mo.charge(n)
		else:
			await mo.ceiling(h.to_global(Vector3(0, 3.17, 0)).y, h.to_global(Vector3(-1.85, 0.6, 4.5)))
			ok(which + "_not_seen_before", mo.report["ceiling_unseen"])
		mo.hold(false)
		var secs := (Engine.get_physics_frames() - t0) / 60.0
		ok(which + "_in_the_middle_of_the_view", float(mo.report["deg"]) >= 0.0 and float(mo.report["deg"]) < 22.0, "%.0f deg, %.1f s" % [mo.report["deg"], secs])
		ok(which + "_attacks", int(mo.report.get("on_you", 0)) == had + 1)
		ok(which + "_short", secs < (14.0 if which != "pump_lost" else 20.0), "%.1f s" % secs)
		ok(which + "_stays_put", p.global_position.distance_to(where) < 0.3 and cam.position.distance_to(base) < 0.06, "%.2f m, eyes %.3f" % [p.global_position.distance_to(where), cam.position.distance_to(base)])
		for i in 60:
			await physics_frame
		var dead: Array = w.find_children("MomentSkitter*", "", true, false)
		var lies: Vector3 = mo.report["lies_at"]
		var there: Array = dead.map(func(n): return n.global_position)
		for i in 120:
			await physics_frame
		ok(which + "_lies_dead", dead.size() == 1 and dead[0].global_position.distance_to(there[0]) < 0.01 and there[0].distance_to(lies) < 0.05 and absf(lies.y - p.global_position.y) < 0.5 and lies.distance_to(p.global_position) < 4.6, "%s, player %s" % [lies, p.global_position])
		if which.begins_with("ceiling"):
			print("  lies at ", h.to_local(lies))
		p.set_yaw_pitch(atan2(lies.x - p.global_position.x, lies.z - p.global_position.z), 0.0)      # (off, with the back to it)
		p.global_position += ((p.global_position - lies) * Vector3(1, 0, 1)).normalized() * 14.0
		for i in 60 * 10:
			await physics_frame
			if w.find_children("MomentSkitter*", "", true, false).is_empty():
				break
			p.set_yaw_pitch(atan2(lies.x - p.global_position.x, lies.z - p.global_position.z), 0.0)      # (whatever else goes on here)
			p.camera.current = true
		for n in w.find_children("MomentSkitter*", "", true, false):
			print("  still there: ", n.global_position, " player ", p.global_position, " view ", root.get_camera_3d().global_position, " ", -root.get_camera_3d().global_basis.z)
		ok(which + "_nothing_left", w.find_children("MomentSkitter*", "", true, false).is_empty())
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func _car(w: Node) -> Node3D:
	var c := (load("res://game/world/chapter7.gd").SEDAN as PackedScene).instantiate() as Node3D
	w.add_child(c)
	c.global_transform = Transform3D(Basis(Vector3.UP, 1.71), Vector3(-58.0, 0.15, 4.2))
	return c
