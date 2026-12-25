extends SceneTree
## The dashboard and the radio of the player's car (game/vehicles/car_dash.gd): the instruments can be seen from the driver's seat through the wheel, the radio's controls can be reached with the pointer (real mouse
## events), the background music stands still while it is on, nothing but noise under the Veil, and it is all the same before and after the repair.
var fails := 0
var w: Node
var game: Node
func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1
func _initialize() -> void:
	_run.call_deferred()
	create_timer(100.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))
func secs(s: float) -> void:
	for i in int(s * 60):
		await process_frame
## What is drawn between two points ("" when nothing is).
func _behind(a: Vector3, b: Vector3) -> String:
	for m: MeshInstance3D in w.sedan.find_children("*", "MeshInstance3D", true, false):
		if not m.is_visible_in_tree() or m.mesh == null or not (m.global_transform * m.get_aabb()).grow(0.01).intersects_segment(a, b):
			continue
		var inv := m.global_transform.affine_inverse()
		var f := m.mesh.get_faces()
		for i in range(0, f.size(), 3):
			if Geometry3D.segment_intersects_triangle(inv * a, inv * b, f[i], f[i + 1], f[i + 2]) != null:
				return String(m.name)
	return ""
func _btn(at: Vector2, down: bool, which := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = at
	e.button_index = which
	e.pressed = down
	w.sedan.dash._input(e)
func _drag(at: Vector2, by: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = by
	w.sedan.dash._input(e)
func _click(id: String) -> void:
	var at: Vector2 = w.sedan.dash.px(id)
	_btn(at, true)
	await process_frame
	_btn(at, false)
	await secs(0.2)
func _faces(car: Node3D, tag: String) -> void:
	var D: Dictionary = car.dash.CLUSTER
	var eye: Vector3 = car.driver_cam.global_position
	var bas := Basis(Vector3.RIGHT, -float(D["tilt"]))
	var hid := {}
	var n := 0
	var rows: Array = ["", "", "", "", "", "", ""]
	for i in 16:
		for j in 7:
			var q := Vector3(lerpf(-0.44, 0.44, i / 15.0) * D["size"].x, lerpf(-0.40, 0.40, j / 6.0) * D["size"].y, 0.0)
			var p: Vector3 = car.to_global(D["c"] + bas * q)
			var b := _behind(eye, eye.lerp(p, 0.995))
			n += 1
			rows[6 - j] += "#" if b != "" else "."
			if b != "":
				hid[b] = hid.get(b, 0) + 1
	var c := 0
	for k in hid:
		c += hid[k]
	print("   ", "\n    ".join(rows))
	ok(tag + "_instruments_in_sight", c <= n * 0.25 and hid.keys().all(func(k): return k == "SteeringWheel") and rows.slice(2).all(func(r): return r.substr(3, 10) == ".........."), "%d of %d points hidden %s" % [c, n, hid])
	var s: Vector2 = car.driver_cam.unproject_position(car.to_global(D["c"])) / root.get_visible_rect().size
	ok(tag + "_instruments_on_screen", s.x > 0.2 and s.x < 0.8 and s.y < 0.95, str(s))
func _music() -> AudioStreamPlayer:
	return root.get_node("Sfx")._music
func _run() -> void:
	game = root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter5.gd").prepare(game)
	game.flags.erase("p3_mist")
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await secs(1.0)
	game.flags.erase("p3_mist")
	var car = w.sedan
	w.set_process(false)
	w.set_physics_process(false)
	car.survival = false
	print("  faces of the body and dash ", car.car.get_node("Dash").mesh.get_faces().size() / 3)
	# ---- the first drive
	w.in_car = true
	w.player.activate(false)
	car.set_driven(true)
	await secs(0.4)
	ok("lamps_at_start", car.dash.lamps().all(func(l): return l[1]) and car.stalled)
	await secs(2.4)
	ok("runs", not car.stalled and car.dash.gear() in ["D", "P"], car.dash.gear())
	_faces(car, "first")
	car.speed = 10.0
	car.autopilot = func(_d): return Vector3(0.6, 0, 0)
	await secs(1.2)
	print("  speed %.1f shown %.1f revs %.1f fuel %.2f" % [car.speed * 2.237, car.dash._speed, car.dash._revs, car.dash._fuel])
	ok("speedo_follows", absf(car.dash._speed - absf(car.speed) * 2.237) < 4.0)
	ok("fuel_low_but_there", car.gauge_fuel() > 0.1 and car.gauge_fuel() < 0.35)
	car.autopilot = func(_d): return Vector3(0, 1, 0) if car.speed > 0.1 else Vector3.ZERO
	await secs(1.0)
	# ---- the radio
	ok("music_before", _music() != null and _music().playing and not _music().stream_paused)
	car.dash.toggle()
	await secs(0.6)
	ok("leans", car.dash.open and car.driver_cam.position.distance_to(Vector3(-0.37, 1.18, 0.15)) > 0.1)
	var size: Vector2 = root.get_visible_rect().size
	var least := 9999.0
	var ids: Array = car.dash.CTRL.keys()
	for id in ids:
		var at: Vector2 = car.dash.px(id)
		var b := _behind(car.driver_cam.global_position, car.driver_cam.global_position.lerp(car.to_global(car.dash.CTRL[id] + Vector3(0, 0, 0.004)), 0.99))
		ok("reach_" + id, Rect2(Vector2(20, 20), size - Vector2(40, 70)).has_point(at) and b == "" and car.dash._at(at) == id, "%s %s" % [at, b])
	for q in [["down", "1"], ["1", "2"], ["2", "3"], ["3", "up"]]:
		least = minf(least, car.dash.px(q[0]).distance_to(car.dash.px(q[1])))
	ok("buttons_apart", least > 24.0 * size.y / 1080.0, "%.0f px of %.0f" % [least, size.y])
	await _click("vol")
	ok("radio_on", car.radio_station > 0 and car.radio_playing_path().begins_with("res://game/audio/radio/"), car.radio_playing_path())
	await secs(0.9)
	ok("music_stands_still", _music().stream_paused)
	w.get_node("/root/Sfx").play_music("res://game/audio/library/music_exploration_tension_LOOP.wav", true, -10.0, 0.2)
	await secs(0.6)
	ok("no_new_music_either", _music().stream_paused)
	await _click("2")
	ok("preset", car.radio_label().begins_with("NEON") and is_equal_approx(car.radio_freq, 98.7), "%s %.1f" % [car.radio_label(), car.radio_freq])
	var f0: float = car.radio_freq
	var at: Vector2 = car.dash.px("tune")
	_btn(at, true)
	for i in 10:
		_drag(at, Vector2(12, 0))
		await process_frame
	_btn(at, false)
	ok("tunes_between", car.radio_freq > f0 + 1.0 and car.radio_tuned() < 0.05 and car._hiss.playing, "%.1f tuned %.2f" % [car.radio_freq, car.radio_tuned()])
	_btn(at, true, MOUSE_BUTTON_WHEEL_UP)
	ok("wheel_tunes", car.radio_freq > f0 + 1.1)
	await _click("up")
	await secs(1.5)
	ok("search_finds", car.radio_label().begins_with("MIDNIGHT") and car.radio_tuned() > 0.98 and not car._hiss.playing, "%s %.1f" % [car.radio_label(), car.radio_freq])
	await _click("vol")
	await secs(1.0)
	ok("radio_off_music_back", car.radio_station == 0 and not _music().stream_paused and car.radio_playing_path() == "")
	car.dash.toggle()
	await secs(0.6)
	ok("eyes_back", car.driver_cam.position.distance_to(Vector3(-0.37, 1.18, 0.15)) < 0.001 and absf(car._look_yaw) < 0.001 and not car.dash.open)
	# ---- the Veil, and the repaired car
	car.set_driven(false)
	await secs(0.3)
	game.flags["p3_mist"] = true
	game.flags["vehicle_repaired"] = true
	car.survival = true
	car.fuel = 0.6
	car.condition = 0.9
	car.hot_start = false
	car.set_driven(true)
	await secs(2.6)
	_faces(car, "repaired")
	ok("same_start", not car.stalled and absf(car.dash._fuel - 0.6) < 0.2, "%.2f" % car.dash._fuel)
	ok("no_box_on_the_screen", w.hud.find_child("CarGauge", true, false) == null and w.hud.speed_l.self_modulate.a == 0.0)
	car.dash.toggle()
	await secs(0.5)
	await _click("vol")
	await secs(0.2)
	ok("only_noise", car.radio_playing_path() == "static" and car.radio_label() == "NO SIGNAL")
	car.dash._turn("tune", car.HAUNT - car.radio_freq)
	ok("haunted", car.radio_haunted())
	await _click("up")
	await secs(4.0)
	ok("search_gives_up", car.dash._seek == 0.0 and car.radio_label() == "NO SIGNAL")
	# the air in the cabin: no mist between the eyes and the dashboard, and the mist outside comes back when one gets out
	var env: Environment = w.fog_zones._env()
	env.fog_density = 0.055
	env.fog_height = 4.0
	env.fog_height_density = 0.08
	await secs(0.4)
	ok("no_mist_in_the_cabin", w.fog_zones.cabin and env.fog_height_density == 0.0 and env.fog_density > 0.05, "height %.2f distance %.3f" % [env.fog_height_density, env.fog_density])
	var cards: BaseMaterial3D = w.get_node("VeilAtmosphere/Mist/FogCards").mesh.material
	ok("no_sheet_of_mist_in_the_cabin", cards.distance_fade_min_distance >= 2.5)
	ok("the_dash_glows", car.dash._glow.visible)
	car.set_driven(false)
	w.player.camera.current = true
	w.player.global_position = car.to_global(Vector3(-3.0, 0.1, 0))
	await secs(0.4)
	ok("the_mist_outside_is_back", not w.fog_zones.cabin and absf(env.fog_height_density - 0.08) < 0.001 and cards.distance_fade_min_distance < 0.1 and not car.dash._glow.visible, "%.3f" % env.fog_height_density)
	await secs(0.4)
	ok("all_off", not car.dash.open and car.radio_playing_path() == "" and not _music().stream_paused and not car.dash._key.visible)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
