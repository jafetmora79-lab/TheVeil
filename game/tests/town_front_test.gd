extends SceneTree
## Main Street as the player walks it (2026-12-26): signs, paving, traffic lights, tills, music, the car's glass and wheel.
## godot --headless --path . --fixed-fps 60 --script res://game/tests/town_front_test.gd
var fails := 0


func ok(n: String, c: bool, note := "") -> void:
	print("TEST ", n, " ", "PASS" if c else "FAIL", "  ", note)
	if not c: fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	var sfx: Node = root.get_node("Sfx")
	game.new_game()
	game.no_save = true
	for f in ["intro_seen", "washed_face", "fridge_checked", "entered_car", "reached_town", "parked", "deer_scare_done"]:
		game.flags[f] = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 60: await process_frame
	# signs: the new boards hang, the white band and the pixel letters are gone, and the board stands clear of the wall
	for id in ["GAME_SHOP", "SUPERMARKET", "STOREFRONT_C", "STOREFRONT_D"]:
		ok("sign_" + id, w.get_node_or_null("Commercial/%s/ShopSign" % id) != null)
	var S = load("res://game/world/shop_signs.gd")
	for id in S.SPEC:
		var b: Node3D = w.get_node("Commercial/" + id)
		var ext := b.find_child("*_Exterior", true, false) as MeshInstance3D
		var c: Array = S.SPEC[id]["cut"]
		var left := 0
		var wall := 0
		var inv := b.global_transform.affine_inverse() * ext.global_transform
		for s in ext.mesh.get_surface_count():
			var a := ext.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = a[0]
			var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, I.size(), 3):
				var p: Vector3 = inv * ((V[I[t]] + V[I[t + 1]] + V[I[t + 2]]) / 3.0)
				if p.x > c[0] and p.x < c[1] and p.y > c[2] and p.y < c[3] and p.z > c[4] and p.z < c[5]:
					left += 1
				if p.z > 0.05 and p.z < 0.5 and p.y > 3.0:
					wall += 1
		ok("old_sign_gone_" + id, left == 0 and wall > 0, "%d left, %d wall" % [left, wall])
	# paving: the same height from the kerb to the shop, everywhere along the front
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var low := []
	for x in range(-55, 57):
		if x > -6 and x < 6: continue
		for z in [5.0, 6.1, 6.4, 6.9]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x + 0.5, 0.9, z), Vector3(x + 0.5, -1.0, z), 1)
			var h := space.intersect_ray(q)
			if h.is_empty() or h["position"].y < 0.12:
				low.append([x + 0.5, z])
	ok("paved_to_the_shops", low.is_empty(), str(low.slice(0, 6)))
	# traffic lights: over one round every lamp of a crossing is lit, and the two streets never drive together
	var sl = w.get_node_or_null("StreetLife")
	if sl == null:
		for n in w.get_children():
			if n.get_script() and String(n.get_script().resource_path).ends_with("street_life.gd"): sl = n
	var seen := {}
	var both := 0
	for i in 2600:
		await process_frame
		if i % 20: continue
		var green := {}
		for sg in sl._signals:
			for k in 3:
				if sg["mats"][k].emission_enabled and sg["mats"][k].emission_energy_multiplier > 0.5:
					seen[k] = true
					if k == 2: green[sg["off"]] = true
		if green.size() > 1: both += 1
	ok("red_amber_green", seen.size() == 3 and both == 0 and sl._signals.size() > 0, "%s of %d lights, both green %d" % [seen.keys(), sl._signals.size(), both])
	# tills
	var tills = w.get_node("Tills")
	ok("tills", tills.labels.size() == 4 and tills.game_label != null and tills.labels[0].text == "CLOSED" and tills.labels[3].text == "$0.00", str(tills.labels.map(func(l): return l.text)))
	var mm = w.market_merch
	mm.take_product("bag_chips_a", 0)
	mm.take_product("candy_bar_a", 0)
	for i in 30: await process_frame
	var sum: float = mm.price_of("bag_chips_a") + mm.price_of("candy_bar_a")
	ok("till_counts", tills.labels[3].text == "$%.2f" % sum and sum > 2.0, tills.labels[3].text)
	w._paid("market")
	for i in 30: await process_frame
	ok("till_keeps_the_total", tills.labels[3].text == "$%.2f" % sum)
	# music follows the place
	ok("town_music", String(sfx._music.get_meta("path", "")) == sfx.MUSIC_TOWN, String(sfx._music.get_meta("path", "")))
	for p in ["menu", "town", "veil", "shelter", "explore", "nearby", "search", "hound", "skitter", "spider_run", "crab", "grabbed"]:
		if not (load("res://game/audio/score/%s.ogg" % p) as AudioStreamOggVorbis).loop: ok("loops_" + p, false)
	for p in ["colossus", "grab_sting", "escape", "danger_ends"]:
		if (load("res://game/audio/score/%s.ogg" % p) as AudioStreamOggVorbis).loop: ok("once_" + p, false)
	# the car: clear glass, and the wheel turns the way the car goes
	ok("clear_glass", w.sedan.dash.glass > 0, "%d panes" % w.sedan.dash.glass)
	var sw: Node3D = w.sedan._sw
	var top: Vector3 = w.sedan._sw_base * Vector3(0, 0.2, 0)
	var b0: Basis = w.sedan._sw_base * Basis(Vector3.FORWARD, -0.3 * 4.0)          # as player_sedan.gd does for a steer of +0.3
	var out: Basis = Basis(Vector3.UP, 0.3)                                        # and a positive steer yaws the car to the left (counter-clockwise from above)
	ok("wheel_goes_with_the_car", signf((b0 * Vector3(0, 0.2, 0)).x - top.x) == signf((out * Vector3.FORWARD).x), "rim top x %.2f -> %.2f" % [top.x, (b0 * Vector3(0, 0.2, 0)).x])
	# after the Veil: out in the mist and indoors (the world is gone here: only the music is asked)
	w.queue_free()
	for i in 10: await process_frame
	sfx.stop_music(0.05)
	for i in 20: await process_frame
	sfx.play_music(sfx.MUSIC_GAMEPLAY, true, -14.0, 0.1)
	game.flags["p3_mist"] = true
	sfx._amb_bank = "amb_street"
	for i in 900: await process_frame
	ok("veil_music", String(sfx._music.get_meta("path", "")) == sfx.MUSIC_VEIL, String(sfx._music.get_meta("path", "")))
	sfx._amb_bank = "amb_shelter"
	for i in 300: await process_frame
	ok("not_at_once", String(sfx._music.get_meta("path", "")) == sfx.MUSIC_VEIL)
	for i in 600: await process_frame
	ok("shelter_music", String(sfx._music.get_meta("path", "")) == sfx.MUSIC_SHELTER, String(sfx._music.get_meta("path", "")))
	print("RESULT ", "PASS" if fails == 0 else "FAIL", " (%d failures)" % fails)
	quit(1 if fails else 0)
