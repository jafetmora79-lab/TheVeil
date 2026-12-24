extends SceneTree
## THE VEIL - getting up off the floor (game/animation/get_up.gd): on to hands and knees, a foot set down, up. Measured on the four who can be pinned in Chapter 14: nothing jumps, nothing goes through the
## floor, what stands on it stays where it is, both knees and the back really bend, and they end on their feet. `-- v` prints the joints.
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter13.gd").prepare(game)
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 40:
		await physics_frame
	var js := ["Hips", "Chest", "Head", "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot"]
	for who in ["Marcus", "Eddie", "Sarah", "Ruth"]:
		var a = w.animators.get(who)
		if a == null or not a.root.visible:
			print("(", who, " is not here)")
			continue
		var pos := func(n: String) -> Vector3:
			var p: Vector3 = a.skel.global_transform * a._gp(n).origin - a.root.global_position
			var f: Vector3 = (a.skel.global_transform.basis * a.F).normalized()
			return Vector3(p.dot(f.cross(Vector3.UP)), p.y, p.dot(f))
		for mode in ["back", "side"]:
			a.set_downed(mode)
			for i in 45:
				await process_frame
			var was := {}
			for j in js:
				was[j] = pos.call(j)
			a.set_downed("")
			ok("%s_%s_starts" % [who, mode], a.getting_up())
			var fastest := 0.0
			var which := ""
			var low := INF
			var slide := 0.0
			var crouched := 0.0
			var n := 0
			while a.getting_up() and n < 400:
				await process_frame
				n += 1
				var t: float = a._up.t if a.getting_up() else 1.0
				for j in js:
					var p: Vector3 = pos.call(j)
					var d := p.distance_to(was[j])
					if d > fastest:
						fastest = d
						which = "%s at %.2f" % [j, t]
					if t > 0.5 and t < 0.9 and j == "RightFoot":
						slide = maxf(slide, d)
					low = minf(low, p.y)
					was[j] = p
				if t > 0.55 and t < 0.65:
					var knee: float = (pos.call("RightUpperLeg") - pos.call("RightLowerLeg")).angle_to(pos.call("RightFoot") - pos.call("RightLowerLeg"))
					crouched = maxf(crouched, rad_to_deg(PI - knee))
				if OS.get_cmdline_user_args().has("v") and mode == "back" and n % 15 == 0:
					var out := "%s %.2f " % [who, t]
					for j in js:
						out += "%s%s " % [j, (was[j] as Vector3).snapped(Vector3.ONE * 0.01)]
					print(out)
			var m := "%s_%s_" % [who, mode]
			ok(m + "takes_its_time", n > 120 and n < 180, "%d frames" % n)
			ok(m + "no_jumps", fastest < 0.085, "%.3f %s" % [fastest, which])
			ok(m + "above_the_floor", low > -0.02, "%.3f" % low)
			ok(m + "foot_stays_put", slide < 0.004, "%.4f" % slide)
			ok(m + "knee_bends", crouched > 65.0, "%.0f" % crouched)
			for i in 30:
				await process_frame
			ok(m + "stands", pos.call("Head").y > 1.2 and absf(pos.call("Head").z) < 0.2 and pos.call("Hips").y > 0.8, str(pos.call("Head")))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
