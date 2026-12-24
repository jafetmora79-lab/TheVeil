extends SceneTree
## THE VEIL - the run from the game shop to the supermarket (street_run.gd) and the tentacles of the road (street_tentacle.gd). `-- none`: nobody answers the keys.
var fails := 0
var w: Node
var p: Node3D


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	fails += int(not c)


func _initialize() -> void:
	_go.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _go() -> void:
	var none := OS.get_cmdline_user_args().has("none")
	var RUN = load("res://game/encounters/street_run.gd")
	RUN.auto_all = "none" if none else "good"
	var game := root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	for o in game.objectives:
		if String(o["id"]) == "mist_market":
			break
		game.flags[o["flag"]] = true
	for f in ["groceries_done", "game_bought", "phase2_done", "p3_mist", "p3_stepped_out", "p3_back_inside", "p3_in_shop", "p3_two_hours_later", "p3_fled_together"]:
		game.flags[f] = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(60)
	p = w.player
	var out := w.game_shop.get_node("Doorways/Entrance_Outside") as Node3D
	p.global_position = out.global_position + w.game_shop.global_basis * Vector3(0, 0.1, -1.2)
	p.controls_enabled = true
	await _broken_road()
	# a game loaded at its beginning starts it by itself
	w.save()
	w.free()
	game.load_game()
	game.load_requested = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await process_frame
	p = w.player
	for i in 120:
		if w.street_run != null:
			break
		await process_frame
	ok("starts_after_a_load", w.street_run != null)
	if w.street_run == null:
		_end()
		return
	var run: Node = w.street_run
	# the whole way is clear, also a step to either side
	var sp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	await process_frame
	var bad := []
	var u := 1.5
	while u < float(run._cum[-1]):
		var pd: Array = run.at(u)
		for off in [-1.35, 0.0, 1.35]:
			var q := PhysicsShapeQueryParameters3D.new()
			var c := CapsuleShape3D.new()
			c.radius = 0.35
			c.height = 1.4
			q.shape = c
			q.collision_mask = 1
			q.exclude = [p.get_rid()]
			q.transform.origin = pd[0] + Vector3(-pd[1].z, 0, pd[1].x) * off + Vector3(0, 1.1, 0)
			for h in sp.intersect_shape(q, 3):
				if not (h["collider"] is VeilSurvivorBody):
					bad.append("%.0f m %+.1f %s" % [u, off, h["collider"].name])
		u += 0.5
	ok("way_is_clear", bad.is_empty(), "%.0f m %s" % [run._cum[-1], str(bad.slice(0, 6))])
	# watch: nothing pops up or out, nothing goes through the player who got out of the way
	var seen := {}
	var pops := []
	var through := []
	var most := 0
	var secs := 0.0
	var far_ally := 0.0
	var hp: float = p.health
	while w.street_run != null and secs < 60.0:
		await process_frame
		secs += 1.0 / 60.0
		var up := 0
		for t in w.get_children():
			if not (t is VeilStreetTentacle) or t.limb == null:
				continue
			var vis: bool = t.limb.visible
			up += int(vis)
			if seen.has(t) and seen[t] != vis:
				var y: float = t.limb.to_global(t.limb.head).y - t.global_position.y
				if y > 0.6 or t.mound == null or not t.mound.visible:
					pops.append("%s tip %.2f" % [t.name, y])
			seen[t] = vis
			if vis:
				for i in t.limb.points.size():
					var q3: Vector3 = t.limb.to_global(t.limb.points[i])
					var eye: Vector3 = p.camera.global_position + p.camera.global_basis.y * p.camera.v_offset
					if q3.distance_to(eye) < 0.28:
						through.append("%s %.2f at %.1f s" % [t.name, q3.distance_to(eye), secs])
		most = maxi(most, up)
	var r: Dictionary = w.enc_report.get("street_run", {})
	ok("run_ends", not r.is_empty(), "%.1f s %s" % [secs, str(r)])
	ok("nothing_blinks", pops.is_empty() and seen.size() >= 8, "%d tentacles, %d at once %s" % [seen.size(), most, str(pops.slice(0, 4))])
	if none:
		ok("misses_hurt", int(r["hits"]) >= 4 and p.health < hp)
	else:
		ok("all_dodged", int(r["dodged"]) == int(r["dives"]) and int(r["dives"]) >= 5 and p.health >= hp - 0.01)
		ok("nothing_through_the_eyes", through.is_empty(), str(through.slice(0, 4)))
		ok("steady_steps", float(r["max_step"]) < 0.3)
		for i in 300:
			if w.arrival_report.get("started", false):
				break
			await process_frame
		ok("arrives_at_the_doors", w.arrival_report.get("started", false))
	_end()


## One tentacle by itself: the road opens before it is seen, it stands over its hole, it lies on the road when it lashes, it goes back down.
func _broken_road() -> void:
	var at: Vector3 = p.global_position + Vector3(3.0, 0, -9.0)
	at.y = 0.15
	var t := VeilStreetTentacle.make(w, at, Vector3(0, 0, 1), "T_One")
	ok("starts_unseen", not t.limb.visible and not t.mound.visible)
	# every top face of the broken road looks up (a face the wrong way round is not drawn)
	var wrong := 0
	var faces := 0
	for m in t.mound.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("Mound") or String(m.name) == "Cracks":
			var f: PackedVector3Array = (m as MeshInstance3D).mesh.get_faces()
			for i in range(0, f.size(), 3):
				faces += 1
				wrong += int((f[i + 1] - f[i]).cross(f[i + 2] - f[i]).y > 0.0)
	ok("broken_road_drawn", faces > 30 and wrong == 0, "%d of %d the wrong way round" % [wrong, faces])
	t.rise(0.8, 0.45)
	await frames(30)
	ok("road_lifts_first", t.mound.visible and not t.limb.visible)
	await frames(60)
	ok("stands_up", t.state == "up" and t.tip().y - at.y > 2.4, "tip %.1f m up, root %.1f m down" % [t.tip().y - at.y, at.y - t.limb.to_global(t.limb.points[0]).y])
	var spot := at + Vector3(0.5, 0.12, 5.0)
	t.lash(spot)
	await frames(18)
	ok("lash_lands", t.tip().distance_to(spot) < 0.9, "%.2f m off" % t.tip().distance_to(spot))
	var ms := Time.get_ticks_usec()
	for i in 60:
		t.limb.pose(0.016)
	print("[pose] %.2f ms" % ((Time.get_ticks_usec() - ms) / 60000.0))
	await t.sink(1.0)
	ok("sinks", not t.limb.visible and t.state == "under")
	await frames(50)
	ok("road_stays_broken", t.mound.visible)
	ok("no_sharp_bend", float(t.limb.report.get("sharpest_bend", 0.0)) < 1.5, "%.2f %s" % [t.limb.report.get("sharpest_bend", 0.0), t.limb.report.get("sharpest_at", "")])
	t.queue_free()


func _end() -> void:
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
