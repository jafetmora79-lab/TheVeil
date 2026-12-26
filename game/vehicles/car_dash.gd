extends Node3D
## THE VEIL - the dashboard of the player's car, working, the same before and after the car is repaired. The model (game/tools/blender/make_car_dash.py) takes the place of the plain box in the body; the
## instruments and the radio's face are drawn live on two sheets in it.
##   instruments: revs, speed, fuel, water temperature, the gear, the miles, the warning lamps (all of them light up while it starts). Once the Veil is here everything flickers when something is near.
##   the radio: [Q] leans over to it (one can go on driving), the pointer comes out: the left knob is on / off and how loud, the right one tunes (drag, or scroll), < > look for the next station, 1 - 3 are the
##   three stations. What is heard: player_sedan.gd (`set_freq`, `_radio_apply`).
## Test: car_dash_test
const CLUSTER := {"c": Vector3(-0.37, 0.9275, -0.410), "size": Vector2(0.40, 0.118), "tilt": 0.13, "px": Vector2i(800, 236)}      ## (the numbers of make_car_dash.py)
const RADIO := {"c": Vector3(0.0, 0.782, -0.3695), "size": Vector2(0.128, 0.046), "px": Vector2i(512, 184)}
const LEAN := Vector3(0.14, -0.03, -0.10)
const LEAN_YAW := deg_to_rad(-20.0)
const LEAN_PITCH := deg_to_rad(-22.0)
const CTRL := {"vol": Vector3(-0.082, 0.782, -0.355), "tune": Vector3(0.082, 0.782, -0.355), "down": Vector3(-0.052, 0.7665, -0.363), "1": Vector3(-0.026, 0.7665, -0.363),
	"2": Vector3(0.0, 0.7665, -0.363), "3": Vector3(0.026, 0.7665, -0.363), "up": Vector3(0.052, 0.7665, -0.363)}
const SAYS := {"vol": "ON / OFF - VOLUME", "tune": "TUNE", "down": "SEARCH DOWN", "up": "SEARCH UP", "1": "ROCK", "2": "POP", "3": "LO-FI"}
const START_S := 1.15
var car: Node3D
var open := false
var hover := ""
var report := {"drawn": 0}
var _k := 0.0
var _lean := Vector3.ZERO
var _pitch0 := 0.0
var _parts := {}
var _held := ""
var _moved := 0.0
var _seek := 0.0
var _sought := 0.0
var _mouse := Vector2.ZERO
var _sheet: Control
var _face: Control
var _screen: Control
var _views: Array = []
var _start := -1.0                 ## seconds since the key was turned (-1: it runs, or stands)
var _cranked := false
var _crank: AudioStreamPlayer3D
var _speed := 0.0
var _revs := 0.0
var _fuel := 0.0
var _heat := 0.0
var _warm := 0.0
var _near := 0.0
var _near_t := 0.0
var _miles := 48213.4
var _flick := 1.0
var _key: Node3D
var _glow: OmniLight3D


func setup(sedan: Node3D) -> void:
	car = sedan
	var ins = load("res://game/world/car_insides.gd")
	ins.fit(car.car, "Dash")
	_face = _live(CLUSTER, _draw_cluster)
	_screen = _live(RADIO, _draw_radio)
	for id in CTRL:
		var knob: bool = id in ["vol", "tune"]
		var m: MeshInstance3D = ins.part("RadioKnob" if knob else "RadioButton")
		m.name = "Radio_" + id
		m.position = Vector3(CTRL[id].x, CTRL[id].y, -0.370)
		add_child(m)
		_parts[id] = m
	_key = ins.key(car)
	_key.visible = false
	_glow = OmniLight3D.new()                               # what the instruments throw on the wheel and the dash
	_glow.light_color = Color(1.0, 0.82, 0.6)
	_glow.light_energy = 0.35
	_glow.omni_range = 1.1
	_glow.shadow_enabled = false
	_glow.position = Vector3(-0.3, 1.12, -0.3)
	_glow.visible = false
	_glow.light_specular = 0.0
	add_child(_glow)
	_clear_glass()
	_fuel = float(car.gauge_fuel())
	_turn_knobs()


## The windows take no light from inside the car: the lamps of the instruments lay on the whole windscreen as a pale sheen as soon as the engine ran.
func _clear_glass() -> void:
	var clear: StandardMaterial3D = null
	for n in car.car.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as StandardMaterial3D
			if m == null or not String(m.resource_name).contains("Glass"):
				continue
			if clear == null:
				clear = m.duplicate() as StandardMaterial3D
				clear.albedo_texture = null
				clear.albedo_color = Color(0.03, 0.04, 0.045, 0.16)
				clear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				clear.disable_fog = true
			mi.set_surface_override_material(s, clear)
			glass += 1


var glass := 0                         ## panes made clear (test)


func _live(o: Dictionary, paint: Callable) -> Control:
	var vp := SubViewport.new()
	vp.size = o["px"]
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var c := Control.new()
	c.size = Vector2(o["px"])
	c.draw.connect(paint)
	vp.add_child(c)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = o["size"]
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_texture = vp.get_texture()
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.visibility_range_end = 12.0
	q.name = "Face_%d" % _views.size()
	add_child(q)
	q.position = o["c"]
	q.rotation.x = -float(o.get("tilt", 0.0))
	_views.append(vp)
	return c


func driven(on: bool) -> void:
	for v in _views:
		(v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_ONCE
	_key.visible = on
	_glow.visible = on
	if not on:
		close()
		_stop_crank()
		_start = -1.0
		_speed = 0.0
		_revs = 0.0
	elif car.hot_start:                                    # (started by hand just now: car_quest.gd::ignite)
		car.hot_start = false
	else:
		_start = 0.0
		_cranked = true
		car.stalled = true
		_crank = VeilCarSounds.loop(car, "starter", -9.0)
		_crank.position = Vector3(0, 0.8, -1.5)
	_face.queue_redraw()
	_screen.queue_redraw()


func _stop_crank() -> void:
	if is_instance_valid(_crank):
		_crank.queue_free()
	_crank = null
	if _cranked:
		_cranked = false
		car.stalled = false


func _process(dt: float) -> void:
	if car == null or not car.driven:
		return
	if _start >= 0.0:
		_start += dt
		if _cranked and _start > 0.7:
			_stop_crank()
			VeilCarSounds.play("catch", car.global_transform * Vector3(0, 0.8, -1.5), -8.0)
		if _start > START_S + 0.8:
			_start = -1.0
	if is_instance_valid(_key):
		_key.rotation.z = lerpf(_key.rotation.z, -1.35 if _cranked else -0.8, 1.0 - exp(-14.0 * dt))
	_gauges(dt)
	if _seek != 0.0:
		_seek_on(dt)
	if open:
		if car.drive_script.is_valid() or not (car.driver_cam as Camera3D).current:
			close()
		elif Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if open:
		hover = _held if _held != "" else _at(_mouse)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover != "" else Input.CURSOR_ARROW)
		_sheet.queue_redraw()


## The head goes over to the radio and comes back. Only differences are added to the camera's place (so does whatever shakes it).
func lean(dt: float) -> void:
	if _k == 0.0 and not open:
		return
	_k = move_toward(_k, 1.0 if open else 0.0, dt * 3.2)
	var s := smoothstep(0.0, 1.0, _k)
	var cam: Camera3D = car.driver_cam
	var now := LEAN * s
	cam.position += now - _lean
	_lean = now
	cam.rotation.x = lerpf(_pitch0, LEAN_PITCH, s)


func toggle() -> void:
	if open:
		close()
	elif car.driven and not car.drive_script.is_valid() and (car.driver_cam as Camera3D).current:
		open = true
		_pitch0 = clampf(car.driver_cam.rotation.x, -0.2, 0.2) if _k == 0.0 else _pitch0
		car._look_yaw = LEAN_YAW
		_mouse = get_viewport().get_visible_rect().size * Vector2(0.62, 0.7)
		_sheet = VeilMiniUI.sheet(self, _draw_help)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if DisplayServer.get_name() != "headless":
			get_viewport().warp_mouse(_mouse)


func close() -> void:
	if not open:
		return
	open = false
	_held = ""
	hover = ""
	remove_from_group("veil_minigame")
	_sheet.get_parent().queue_free()
	_sheet = null
	car._look_yaw = 0.0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if open:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ------------------------------------------------------------------ the radio, by hand
func px(id: String) -> Vector2:
	return (car.driver_cam as Camera3D).unproject_position(car.to_global(CTRL[id]))


func _at(p: Vector2) -> String:
	var best := ""
	var far := 1.0
	var u := get_viewport().get_visible_rect().size.y / 1080.0
	for id in CTRL:
		var d := px(id).distance_to(p) / ((50.0 if id in ["vol", "tune"] else 26.0) * u)
		if d < far:
			far = d
			best = id
	return best


func _input(e: InputEvent) -> void:
	if not open:
		return
	if e is InputEventMouseMotion:
		_mouse = (e as InputEventMouseMotion).position
		var r := (e as InputEventMouseMotion).relative
		if _held in ["vol", "tune"]:
			_moved += r.length()
			if _moved > 5.0:
				_turn(_held, (r.x - r.y) * (0.018 if _held == "tune" else 0.005))
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton:
		var b := e as InputEventMouseButton
		_mouse = b.position
		if b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if b.pressed:
				var up := 1.0 if b.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				_turn("vol" if _at(_mouse) == "vol" else "tune", up * (0.06 if _at(_mouse) == "vol" else 0.1))
		elif b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_held = _at(_mouse)
				_moved = 0.0
				if _held != "" and not _held in ["vol", "tune"]:
					press(_held)
			else:
				if _held == "vol" and _moved <= 5.0:
					press("vol")
				_held = ""
		get_viewport().set_input_as_handled()


func press(id: String) -> void:
	VeilCarSounds.play("click", car.to_global(CTRL[id]), -10.0, 1.3)
	if id != "vol":
		_dip(_parts[id])
	_seek = 0.0
	match id:
		"vol":
			car.radio_station = 0 if car.radio_station > 0 else 1
			car.set_freq(car.radio_freq)
		"down", "up":
			_on()
			_seek = -1.0 if id == "down" else 1.0
			_sought = 0.0
		"1", "2", "3":
			_on()
			car.set_freq(car.STATIONS[int(id)][2])
	_turn_knobs()


func _on() -> void:
	if car.radio_station == 0:
		car.radio_station = 1


func _turn(id: String, by: float) -> void:
	_seek = 0.0
	if id == "vol":
		car.radio_vol = clampf(car.radio_vol + by, 0.05, 1.0)
		car._radio_apply()
	else:
		_on()
		car.set_freq(car.radio_freq + by)
	_turn_knobs()


func _turn_knobs() -> void:
	(_parts["vol"] as Node3D).rotation.z = -lerpf(-2.3, 2.3, car.radio_vol)
	(_parts["tune"] as Node3D).rotation.z = -(float(car.radio_freq) - 98.0) * 0.9


func _dip(b: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(b, "position:z", -0.3735, 0.05)
	tw.tween_property(b, "position:z", -0.370, 0.09)


## It runs along the dial to the next station. Under the Veil there is none: once round, and it gives up where it began.
func _seek_on(dt: float) -> void:
	var was: float = car.radio_freq
	var by := _seek * 6.5 * dt
	_sought += absf(by)
	var f := was + by
	if not car.radio_veiled() and _sought > 0.6:
		for i in range(1, car.STATIONS.size()):
			var s: float = car.STATIONS[i][2]
			if (was - s) * (f - s) <= 0.0:
				f = s
				_seek = 0.0
	if _sought > 20.0:
		_seek = 0.0
	if f > car.DIAL.y:
		f = car.DIAL.x
	elif f < car.DIAL.x:
		f = car.DIAL.y
	car.set_freq(f)
	_turn_knobs()


# ------------------------------------------------------------------ the instruments
func _gauges(dt: float) -> void:
	_near_t -= dt
	if _near_t <= 0.0:
		_near_t = 0.25
		_near = 0.0
		if car.radio_veiled():
			for h in get_tree().get_nodes_in_group("veil_hunter"):
				var b = h.get("body") if h.get("body") != null else h
				if b is Node3D and is_instance_valid(b) and (b as Node3D).is_visible_in_tree():
					_near = maxf(_near, 1.0 - ((b as Node3D).global_position.distance_to(car.global_position) - 6.0) / 28.0)
			_near = clampf(_near, 0.0, 1.0)
		car.radio_near(_near)
	_flick = lerpf(_flick, 1.0 - _near * randf() * 0.75, 0.4) if _near > 0.05 else move_toward(_flick, 1.0, dt * 3.0)
	var off: bool = car.stalled and not _cranked
	var k := 1.0 - exp(-7.0 * dt)
	_warm = move_toward(_warm, 1.0, dt / 70.0)
	var fuel := float(car.gauge_fuel())
	var heat := 0.0 if off else 0.5 * _warm + (0.4 if car.survival and car.condition < 0.35 else 0.0)
	var v := absf(float(car.speed)) * 2.237
	var revs := 0.0 if car.stalled else 0.5 + float(car._rpm) * 5.2
	if _start >= 0.0:                                          # the needles go all the way up and come back, as it starts
		var up := sin(clampf(_start / START_S, 0.0, 1.0) * PI)
		_speed = up * 100.0
		_revs = up * 7.0
		_fuel = lerpf(fuel, 1.0, up)
		_heat = lerpf(0.0, 1.0, up)
	else:
		_speed = lerpf(_speed, v + (randf_range(-6.0, 6.0) * _near if _near > 0.4 else 0.0), k)
		_revs = lerpf(_revs, revs, k)
		_fuel = lerpf(_fuel, fuel, k * 0.4)
		_heat = lerpf(_heat, heat, k * 0.4)
	_miles += absf(float(car.speed)) * dt / 1609.0
	_face.queue_redraw()
	_screen.queue_redraw()


## [word, lit, colour]
func lamps() -> Array:
	var all := _start >= 0.0 and _start < START_S
	var dead: bool = car.driven and car.stalled and not _cranked
	var U := VeilMiniUI
	var low: bool = float(car.gauge_fuel()) < 0.2
	return [["CHECK", all or (car.survival and car.condition < 0.5), Color(1.0, 0.66, 0.2)], ["OIL", all or dead or (car.survival and car.condition < 0.35), U.RED], ["BATT", all or dead, U.RED],
		["FUEL", all or low, Color(1.0, 0.66, 0.2)], ["TEMP", all or (car.survival and car.condition < 0.35), U.RED],
		["BRAKE", all or car.parking_brake or Input.is_action_pressed("handbrake") and car.driven, U.RED]]


func gear() -> String:
	if car.parking_brake or not car.driven:
		return "P"
	if car.speed < -0.15:
		return "R"
	return "N" if car.stalled else "D"


const INK := Color(0.93, 0.95, 0.90)
const DARK := Color(0.030, 0.032, 0.036)


func _word(c: Control, at: Vector2, s: String, size: int, col: Color) -> void:
	var f := VeilMiniUI.label_font()
	if f == null:
		return
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(f, at + Vector2(-w * 0.5, size * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## A round instrument: `a0`..`a1` its sweep (degrees, clockwise from the right), numbers every `big` of its scale, the red from `red` on.
func _dial(at: Vector2, r: float, share: float, a0: float, a1: float, marks: Array, small: int, red: float, lit: float, size: int, word := "") -> void:
	var c := _face
	var way := func(k: float) -> Vector2: return Vector2.from_angle(deg_to_rad(lerpf(a0, a1, k)))
	c.draw_circle(at, r + 5.0, Color(0.16, 0.165, 0.175), true, -1.0, true)
	c.draw_circle(at, r + 1.5, DARK, true, -1.0, true)
	if red < 1.0:
		c.draw_arc(at, r - 5.0, deg_to_rad(lerpf(a0, a1, red)), deg_to_rad(a1), 24, Color(0.85, 0.16, 0.12) * lit, 6.0, true)
	var n := (marks.size() - 1) * small
	for i in n + 1:
		var d: Vector2 = way.call(i / float(n))
		var main := i % small == 0
		c.draw_line(at + d * (r - 3.0), at + d * (r - (15.0 if main else 8.0)), Color(INK * (lit if main else lit * 0.6), 1.0), 3.0 if main else 1.6, true)
		if main and String(marks[i / small]) != "":
			_word(c, at + d * (r - 15.0 - size * 0.62), String(marks[i / small]), size, Color(INK * lit, 1.0))
	if word != "":
		_word(c, at + Vector2(0, r * 0.36), word, int(size * 0.72), Color(INK * lit * 0.62, 1.0))
	var h: Vector2 = way.call(clampf(share, -0.01, 1.03))
	var s := h.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at - h * r * 0.16 + s * 4.0, at + h * (r - 9.0) + s * 1.2, at + h * (r - 9.0) - s * 1.2, at - h * r * 0.16 - s * 4.0]), Color(Color(1.0, 0.33, 0.12) * maxf(lit, 0.35), 1.0))
	c.draw_circle(at, r * 0.13, Color(0.10, 0.10, 0.11), true, -1.0, true)


func _draw_cluster() -> void:
	report["drawn"] += 1
	var c := _face
	c.draw_rect(Rect2(Vector2.ZERO, c.size), DARK * 0.6)
	var on: bool = car.driven
	var lit := (0.95 if on else 0.30) * _flick
	_dial(Vector2(176, 128), 86.0, _revs / 7.0, 140.0, 400.0, ["0", "1", "2", "3", "4", "5", "6", "7"], 2, 0.857, lit, 20, "x1000")
	_dial(Vector2(380, 120), 108.0, _speed / 100.0, 135.0, 405.0, ["0", "20", "40", "60", "80", "100"], 4, 1.0, lit, 25)
	_word(c, Vector2(380, 78), "MPH", 14, Color(INK * lit * 0.62, 1.0))
	c.draw_rect(Rect2(335, 166, 90, 22), Color(0.0, 0.0, 0.0))
	_word(c, Vector2(380, 177), "%06.1f" % _miles, 18, Color(Color(0.95, 0.72, 0.42) * lit, 1.0))
	c.draw_rect(Rect2(364, 193, 32, 30), Color(0.0, 0.0, 0.0))
	_word(c, Vector2(380, 208), gear(), 24, Color(Color(0.55, 0.95, 0.62) * lit, 1.0))
	_dial(Vector2(552, 92), 52.0, _fuel, 160.0, 380.0, ["E", "", "F"], 4, 1.0, lit, 18, "FUEL")
	_dial(Vector2(664, 104), 50.0, _heat, 160.0, 380.0, ["C", "", "H"], 4, 0.82, lit, 18, "TEMP")
	var i := 0
	for l in lamps():
		var r := Rect2(506.0 + (i % 3) * 78.0, 168.0 + (i / 3) * 32.0, 71, 26)
		var glow: bool = l[1] and on
		c.draw_rect(r, Color(Color(l[2]) * 0.34 * _flick, 1.0) if glow else Color(0.055, 0.057, 0.062))
		c.draw_rect(r, Color(Color(l[2]) * _flick, 1.0) if glow else Color(0.10, 0.105, 0.11), false, 1.5)
		_word(c, r.get_center(), l[0], 17, Color(Color(l[2]).lightened(0.35) * _flick, 1.0) if glow else Color(0.17, 0.175, 0.185))
		i += 1


func _draw_radio() -> void:
	var c := _screen
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.045, 0.047, 0.052))
	var on: bool = car.driven and car.radio_station > 0
	var glass := Rect2(10, 8, 492, 104)
	c.draw_rect(glass, Color(0.075, 0.045, 0.018) if on else Color(0.022, 0.024, 0.026))
	var amber := Color(Color(1.0, 0.62, 0.20) * _flick, 1.0)
	if on:
		var veiled: bool = car.radio_veiled()
		var at: float = 12.0 + (float(car.radio_freq) - car.DIAL.x) / (car.DIAL.y - car.DIAL.x) * 468.0
		for i in 41:
			c.draw_line(Vector2(22 + i * 11.7, 100), Vector2(22 + i * 11.7, 100 - (13 if i % 10 == 0 else 7)), amber * Color(1, 1, 1, 0.55), 1.5)
		c.draw_line(Vector2(at + 10, 82), Vector2(at + 10, 108), Color(1.0, 0.25, 0.12), 4.0)
		_word(c, Vector2(96, 44), "%.1f" % car.radio_freq, 58, amber)
		_word(c, Vector2(184, 58), "FM", 22, amber)
		var name: String = car.NO_SIGNAL if veiled else ("" if car.radio_tuned() < 0.35 else String(car.STATIONS[car.radio_station][0]).get_slice(" — ", 0))
		if veiled and car.radio_haunted():
			name = ["- - -", "·  - -", "- -  ·", " - - "][int(Time.get_ticks_msec() / 180.0) % 4]
		_word(c, Vector2(350, 34), name if _seek == 0.0 else "SEARCHING", 32, amber)
		var bars: int = clampi(roundi((car.radio_tuned() if not veiled else _near) * 5.0), 0, 5)
		for i in 5:
			c.draw_rect(Rect2(312 + i * 16, 74 - i * 3, 10, 6 + i * 3), amber if i < bars else amber * Color(1, 1, 1, 0.18))
	var ink := Color(0.72, 0.74, 0.72)
	for q in [["<", -0.052], ["1", -0.026], ["2", 0.0], ["3", 0.026], [">", 0.052]]:
		_word(c, Vector2(256.0 + float(q[1]) / RADIO["size"].x * 512.0, 130), q[0], 22, ink if car.driven else ink * 0.5)


# ------------------------------------------------------------------ what can be done, on the screen
func _draw_help() -> void:
	var U := VeilMiniUI
	var c := _sheet
	if _k < 0.9:
		return
	var u := c.size.y / 1080.0
	if hover != "":
		var at := px(hover) * (c.size / get_viewport().get_visible_rect().size)
		U.ring(c, at, (44.0 if hover in ["vol", "tune"] else 24.0) * u, _held == hover, Time.get_ticks_msec() * 0.001)
		U.text(c, at + Vector2(0, -66.0 * u), SAYS[hover], U.BONE, 9999.0, 20)
	var s := "Click the buttons    ·    drag or scroll the knobs    ·    Q  eyes back on the road"
	U.text(c, Vector2(c.size.x * 0.5, c.size.y - 34.0), s, U.BONE, 9999.0, 18)
