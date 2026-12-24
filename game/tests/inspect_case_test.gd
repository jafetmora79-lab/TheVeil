extends SceneTree
## The video shop's cases: the E prompt shows wherever the crosshair is on Hollow Hill, a case can be picked up, turned and put back, and the price labels hang.
var fails := 0
func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1
func frames(n: int) -> void:
	for i in n:
		await physics_frame
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var game = root.get_node("Game")
	game.new_game()
	game.flags["intro_seen"] = true
	game.flags["washed_face"] = true                        # (its scene would take the view in the middle of this)
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(60)                                           # (the opening: until it gives the player the control)
	for i in 60 * 30:
		if w.hud.allow_pause:
			break
		await physics_frame
	await frames(10)
	var sm = w.shop_merch
	var player = w.player
	w.set_process(false)
	player.activate(true)
	player.set_physics_process(false)
	await frames(5)
	ok("labels", sm.label_count > 300 and w.market_merch.label_count > 450, "%d + %d" % [sm.label_count, w.market_merch.label_count])
	# the aim: from every spot in front of the rack a person can stand on, at points all over the four cases
	var out: Vector3 = sm.global_basis * sm.groups["horror_game"]["normal"]
	var right := Vector3.UP.cross(out)
	var n := 0
	var hits := 0
	var old := 0
	var missed := []
	for back in [0.62, 0.85, 1.1, 1.4]:                       # from the cases to the eye, along the floor
		for sx in [-0.6, -0.3, 0.0, 0.3, 0.6]:
			for j in 4:
				for q in [Vector2(-0.055, 0.02), Vector2(0.055, 0.02), Vector2(0, 0.09), Vector2(-0.055, 0.15), Vector2(0.055, 0.15)]:
					var xf: Transform3D = sm.global_transform * (sm.groups["horror_game"]["xf"][j] as Transform3D)
					var p := xf * Vector3(q.x, q.y, 0.007)
					var foot: Vector3 = xf.origin + out * back + right * sx
					player.global_position = Vector3(foot.x, sm.to_global(Vector3.ZERO).y + 0.04, foot.z)
					var eye: Vector3 = player.global_position + Vector3(0, 1.62, 0)
					var to := p - eye
					if to.length() > 2.1:
						continue
					player.set_yaw_pitch(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
					player.force_update_transform()
					player.camera.global_transform = Transform3D(Basis.looking_at(to), eye)
					sm._tick = 1.0
					sm._process(0.0)
					player.ray.force_raycast_update()
					n += 1
					old += int(player.ray.is_colliding() and player.ray.get_collider() == sm.groups["horror_game"]["it"])
					player._update_focus()
					if player._focus != null and String(player._focus.get_prompt()).contains("Hollow Hill") or player._focus == sm.groups["horror_game"]["it"]:
						hits += 1
					else:
						missed.append([back, sx, j, q, player._prompt])
	ok("aim_offers_e", n > 150 and hits == n, "%d of %d aims offer it (the ray on the old box alone: %d) %s" % [hits, n, old, missed.slice(0, 3)])
	player.camera.transform = Transform3D()
	# another game: picked up, turned, put back
	var v := "game_kartrally"
	var at: Transform3D = sm.xf_of({"variant": v, "i": 0})
	game.world_state.erase("unpaid")
	sm.inspect({"variant": v, "i": 0})
	await frames(3)
	var c = sm.inspecting
	ok("picked_up", c != null and not player.controls_enabled and not c.can_take)
	await frames(40)
	ok("held", c.state == "held" and c.view.position.length() < 0.3 and w.hud.prompt.text.contains("KART"), str(w.hud.prompt.text))
	ok("text_off_the_case", w.hud.prompt.get_global_rect().position.y > w.hud.root.size.y * 0.85 and not w.hud.hint.visible, "from %.2f of the height" % (w.hud.prompt.get_global_rect().position.y / w.hud.root.size.y))
	var before: Basis = c.view.basis
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(160, 40)
	c._input(mm)
	await frames(2)
	ok("turns", before.x.normalized().dot(c.view.basis.x.normalized()) < 0.5)
	c.close(false)
	await frames(40)
	ok("back_on_the_shelf", sm.inspecting == null and player.controls_enabled and not game.has_item("horror_game") and at.is_equal_approx(sm.xf_of({"variant": v, "i": 0})) and w.unpaid("shop").is_empty())
	# Hollow Hill: put back, then taken
	sm.groups["horror_game"]["it"].interact(player)
	await frames(45)
	ok("hollow_hill_can_be_taken", sm.inspecting != null and sm.inspecting.can_take)
	sm.inspecting.close(false)
	await frames(40)
	ok("not_taken_when_put_back", sm.inspecting == null and not game.has_item("horror_game") and sm.remaining("horror_game") == 4)
	sm.groups["horror_game"]["it"].interact(player)
	await frames(45)
	sm.inspecting.close(true)
	await frames(40)
	ok("taken", game.has_item("horror_game") and sm.remaining("horror_game") == 3 and player.controls_enabled and not w.unpaid("shop").is_empty())
	# a scene that takes the player over while a case is up gets a clean start
	sm.inspect({"variant": v, "i": 1})
	await frames(10)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.current = true
	await frames(5)
	ok("scene_takes_over", sm.inspecting == null and player.camera.get_child_count() <= 4)
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
