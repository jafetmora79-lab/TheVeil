extends CharacterBody3D
class_name PlayerSedan
## THE VEIL - the protagonist's sedan (Pack 05 Protagonist_Sedan.tscn) with an accessible arcade driving model.
## W accelerate, S brake / reverse, A/D steer, Space handbrake, E exit. Forward is -Z (Pack 05 convention).
## The model's moving parts are reused: wheels spin and the front pair steers, the steering wheel turns, the
## driver's door swings open on entry / exit. The GLB's own convex collision hulls become this body's shapes.

signal entered
signal exited
signal speed_changed(kmh: float)
signal radio_changed(station: String)

const SEDAN_SCENE := preload("res://THE_VEIL_ASSETS_V2/05_Vehicles/Godot_Scenes/Protagonist_Sedan.tscn")
const TOP_SPEED := 15.3          # m/s (55 km/h) - an older everyday sedan on 25 mph town streets
const REVERSE_SPEED := 4.5
const ACCEL := 4.2
const BRAKE := 11.0
const COAST := 1.6
const HANDBRAKE := 14.0
const MAX_STEER := deg_to_rad(33.0)
const WHEELBASE := 2.72
const WHEEL_R := 0.31
const GRAVITY := 14.0

var car: Node3D
var model: Node3D
var driver_cam: Camera3D
var driven := false
var speed := 0.0
## Survival era (after the car is repaired): fuel used by distance driven, condition worn by hard knocks. Before that
## (the opening drives) neither applies. Saved with the car's state.
var survival := false
var fuel := 1.0                    ## 0..1 of a tank
var condition := 1.0               ## 0..1
const FUEL_RANGE_M := 3000.0       ## a full tank, in metres driven
const FUEL_PER_CAN := 0.5          ## one fuel can: half a tank
var _warned := ""
var steer := 0.0
var autopilot: Callable = Callable()     # tests: func(delta) -> Vector3(throttle, brake, steer)
## cinematic assist (arrival shot): while > 0, the car eases down to this forward speed (m/s); steering stays with
## the driver, throttle is cut above the cap and a gentle brake is applied - no stop, no teleport
var speed_cap := -1.0
## scripted manoeuvre (automatic parking): func(delta) -> Vector2(target speed m/s, signed; target steer angle rad).
## The car still moves through move_and_slide (collisions respected, no teleport); speed and the front wheels
## change at realistic rates. Takes precedence over the player's input and the test autopilot.
var drive_script: Callable = Callable()
## parked with the brake on: the car holds still until the player presses throttle / brake
var parking_brake := false:
	set(v):
		parking_brake = v
		_brake_armed = false
var _brake_armed := false
const SCRIPT_ACCEL := 1.6        # m/s^2 for scripted speed changes
## Scripted slowing down may be firmer than speeding up (the automatic parking brakes at up to 5 m/s^2, so a car
## caught at speed stops on the lot instead of rolling past it); other scripted drives keep the gentle rate.
var script_decel := SCRIPT_ACCEL
var script_accel := SCRIPT_ACCEL   ## (the automatic parking pulls away a little more briskly)
const STEER_RATE := 1.3          # rad/s at the front wheels while scripted (a driver turning the wheel)
var _wheels := {}
var _wheel_base := {}
var _spin := 0.0
var _sw: Node3D
var _sw_base: Basis
var _door: Node3D
var _door_base: Basis
var _look_yaw := 0.0
var _engine: AudioStreamPlayer3D
var _gen: AudioStreamGeneratorPlayback
var _phase := 0.0
var entry_area: Interactable
var dash: Node3D                                ## the instruments and the radio (car_dash.gd)
var hot_start := false                          ## it has just been started by hand: no second turn of the key
var early_m := 0.0                              ## metres driven before the Veil: the tank was never full (gauge_fuel)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 64                       # 64: parking wheel stops (the car meets them; people step over)
	floor_max_angle = deg_to_rad(40.0)
	floor_snap_length = 0.5
	wall_min_slide_angle = deg_to_rad(5)
	car = SEDAN_SCENE.instantiate()
	car.name = "Car"
	add_child(car)
	model = car.get_node("Model")
	for part in ["Bay_Sedan", "UnderDash", "DashLid"]:   # (the dashboard: car_dash.gd)             # under its hood and under its wheel
		load("res://game/world/car_insides.gd").fit(car, part)
	driver_cam = car.get_node("DriverCamera")
	dash = load("res://game/vehicles/car_dash.gd").new()
	dash.name = "Dash"
	add_child(dash)
	dash.setup(self)
	_setup_mirrors()
	driver_cam.far = 700.0
	# move the imported convex hulls onto this body, drop their static bodies (they would block the car itself)
	for sb in model.find_children("*", "StaticBody3D", true, false):
		for cs in sb.get_children():
			if cs is CollisionShape3D:
				var n := CollisionShape3D.new()
				n.shape = cs.shape
				n.transform = global_transform.affine_inverse() * cs.global_transform if is_inside_tree() else (model.transform * _rel(sb, cs))
				add_child(n)
		sb.queue_free()
	# low chassis box: the GLB hulls start 0.22 m up (body), this one carries the car at wheel height
	var chassis := CollisionShape3D.new()
	var cb := BoxShape3D.new()
	cb.size = Vector3(1.66, 0.42, 4.5)
	chassis.shape = cb
	chassis.position = Vector3(0, 0.25, 0)
	add_child(chassis)
	for w in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var n := model.find_child(w, true, false) as Node3D
		if n:
			_wheels[w] = n
			_wheel_base[w] = n.transform.basis
	_sw = model.find_child("SteeringWheel", true, false)
	if _sw:
		_sw_base = _sw.transform.basis
	_door = model.find_child("Door_FL", true, false)
	if _door:
		_door_base = _door.transform.basis
	# entry point on the driver's side (Marker_Entry_Driver: x -1.54)
	entry_area = Interactable.new()
	entry_area.name = "DriverDoor"
	entry_area.kind = "custom"
	entry_area.label = "Car"
	entry_area.prompt_text = "[E] Enter Vehicle"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 1.6, 2.0)                          # the whole driver's side of the cabin, standing proud of the body (review note #6)
	cs.shape = bs
	cs.position = Vector3(-1.15, 0.9, -0.3)
	entry_area.add_child(cs)
	add_child(entry_area)
	_setup_audio()


func _rel(sb: Node3D, cs: Node3D) -> Transform3D:
	var t := cs.transform
	var p := sb
	while p and p != model:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t


# ------------------------------------------------------------------ entry / exit
func get_prompt() -> String:
	return entry_area.prompt_text if entry_area else "[E] Enter Vehicle"


func set_driven(on: bool) -> void:
	driven = on
	driver_cam.current = on
	_mirrors_on(on)
	_radio_apply()                                   # the radio plays only while driving (station remembered)
	dash.driven(on)
	_look_yaw = 0.0
	driver_cam.rotation = Vector3.ZERO
	var lights := car.get_node_or_null("Lights")
	if lights:
		for l in lights.get_children():
			l.visible = on and (l.name.begins_with("Taillight") or l.name.begins_with("Headlight"))
	if _engine:
		if on:
			_engine.play()
			_gen = _engine.get_stream_playback()
		else:
			_engine.stop()
			_gen = null
	if on:
		entered.emit()
	else:
		exited.emit()


func swing_door(open: bool, t := 0.35) -> void:
	if not _door:
		return
	var b := _door_base * Basis(Vector3.UP, deg_to_rad(-62.0) if open else 0.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_door, "transform:basis", b, t)
	await tw.finished


## World position for the player to stand after leaving the car (driver side, then passenger side).
func exit_spot(space: PhysicsDirectSpaceState3D, player_rid: RID) -> Variant:
	var capsule := CapsuleShape3D.new()
	capsule.radius = VeilPlayer.RADIUS
	capsule.height = VeilPlayer.HEIGHT
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = capsule
	clearance.collision_mask = 1 | 4
	clearance.exclude = [player_rid]
	# both doors first, then along the sides, then behind and in front: a car that stopped against a wall or between
	# two others (out of fuel, it cannot be moved) must never hold the player inside
	var try_spot := func(p: Vector3) -> Variant:
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p - Vector3.UP * 0.55, 1, [player_rid])
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y < cos(deg_to_rad(46.0)):
			return null
		var feet: Vector3 = ground.position + Vector3.UP * 0.03
		clearance.transform = Transform3D(Basis(), feet + Vector3.UP * capsule.height * 0.5)
		return feet if space.intersect_shape(clearance, 1).is_empty() else null
	for off in [Vector3(-1.6, 0, -0.3), Vector3(1.6, 0, -0.3), Vector3(-1.6, 0, 1.1), Vector3(1.6, 0, 1.1),
			Vector3(-2.2, 0, -0.3), Vector3(2.2, 0, -0.3), Vector3(0, 0, 3.1), Vector3(0, 0, -3.1)]:
		var spot: Variant = try_spot.call(global_transform * off)
		if spot != null:
			return spot
	# last resort (audit VB-003): every usual spot is blocked - widen the search in rings round the car, nearest first,
	# so the player is never left without a way out
	for r in [3.8, 4.6, 5.6, 7.0, 9.0]:
		for k in 16:
			var a := TAU * float(k) / 16.0
			var spot: Variant = try_spot.call(global_position + Vector3(cos(a), 0, sin(a)) * r)
			if spot != null:
				return spot
	return null


# ------------------------------------------------------------------ driving
# ------------------------------------------------------------------ car radio (Q while driving): off -> 3 stations
const STATIONS := [["", "", 0.0], ["LAST EXIT — ROCK", "res://game/audio/radio/last_exit_rock.wav", 92.3],
	["NEON HEARTS — POP", "res://game/audio/radio/neon_hearts_pop.wav", 98.7],
	["MIDNIGHT DRIVE — LO-FI", "res://game/audio/radio/midnight_drive_lofi.wav", 104.1]]
const DIAL := Vector2(88.0, 108.0)              ## MHz
const REACH := 0.55                             ## MHz either side in which a station comes through, weaker towards the edge
const HAUNT := 101.9                            ## under the Veil: something calls there
var radio_station := 0                          ## 0 = off; the station nearest on the dial (car_dash.gd works it)
var radio_freq := 92.3
var radio_vol := 0.75
var _hiss: AudioStreamPlayer
var _haunt_t := 2.0
var _radio: AudioStreamPlayer
const NO_SIGNAL := "NO SIGNAL"
static var _static_loop: AudioStreamWAV


## Once the Veil is here (flag p3_mist, saved) no station comes in: the dial finds only static. Turning the radio
## off and on again, or a load, never brings the old music back - the state follows the saved story flag.
func radio_veiled() -> bool:
	return Game.has_flag("p3_mist")


func next_station() -> void:
	if radio_veiled():
		radio_station = 0 if radio_station > 0 else 1       # off <-> static
	else:
		radio_station = (radio_station + 1) % STATIONS.size()
		if radio_station > 0:
			radio_freq = STATIONS[radio_station][2]
	Sfx.play("static", global_position + Vector3(0, 1, 0), -18.0, 1.6)   # the dial click / static
	_radio_apply()
	radio_changed.emit(radio_label())


func radio_label() -> String:
	if radio_station <= 0:
		return ""
	return NO_SIGNAL if radio_veiled() else String(STATIONS[radio_station][0])


## The dial is turned: which station is nearest, how well it comes in.
func set_freq(f: float) -> void:
	radio_freq = clampf(f, DIAL.x, DIAL.y)
	if radio_station > 0 and not radio_veiled():
		for i in range(1, STATIONS.size()):
			if absf(radio_freq - float(STATIONS[i][2])) < absf(radio_freq - float(STATIONS[radio_station][2])):
				radio_station = i
	_radio_apply()


## 0 = nothing but noise, 1 = right on the station.
func radio_tuned() -> float:
	if radio_station <= 0 or radio_veiled():
		return 0.0
	return clampf(1.25 - absf(radio_freq - float(STATIONS[radio_station][2])) / REACH * 1.25, 0.0, 1.0)


func radio_haunted() -> bool:
	return radio_veiled() and radio_station > 0 and absf(radio_freq - HAUNT) < 0.25


## Under the Veil the noise swells when something is close (car_dash.gd, four times a second); and on one spot of the dial something calls.
func radio_near(k: float) -> void:
	if not (driven and radio_station > 0 and radio_veiled()) or _radio == null:
		return
	_radio.volume_db = _db(-20.0 + 11.0 * k)
	_haunt_t -= 0.25
	if radio_haunted() and _haunt_t <= 0.0:
		_haunt_t = randf_range(7.0, 11.0)
		Sfx.bank_at("co_distant", global_transform * Vector3(0, 0.8, -0.4), linear_to_db(radio_vol) - 6.0, 2.0)


func _db(at_full: float) -> float:
	return at_full + linear_to_db(maxf(radio_vol, 0.03) / 0.75)


## What the fuel gauge shows. Before the Veil the tank was a quarter full, and it goes down as one drives: that is why it needs petrol later.
func gauge_fuel() -> float:
	return fuel if survival else maxf(0.29 - early_m / 6500.0, 0.05)


func radio_playing_path() -> String:
	return String(_radio.get_meta("path", "")) if _radio and _radio.playing else ""


func _radio_apply() -> void:
	if _radio == null:
		_radio = AudioStreamPlayer.new()
		_radio.name = "CarRadio"
		_radio.bus = "Music"
		add_child(_radio)
		_hiss = AudioStreamPlayer.new()                 # what is between the stations
		_hiss.name = "CarRadioHiss"
		_hiss.bus = "Music"
		add_child(_hiss)
	var on := driven and radio_station > 0
	var clear := radio_tuned()
	if on and (radio_veiled() or clear < 0.98) and _static_loop == null:
		_static_loop = Sfx._make(2.4, func(t, i): return Sfx._noise(i) * 0.3 * (0.7 + 0.3 * sin(t * 47.0)) \
			* (0.35 if fmod(t * 1.3, 1.0) < 0.08 else 1.0), true)
	if on and not radio_veiled() and clear < 0.98:
		if not _hiss.playing:
			_hiss.stream = _static_loop
			_hiss.play()
		_hiss.volume_db = _db(-17.0) + linear_to_db(1.0 - clear * 0.9)
	else:
		_hiss.stop()
	if on and radio_veiled():
		if not (_radio.playing and _radio.get_meta("path", "") == "static"):
			_radio.stream = _static_loop
			_radio.set_meta("path", "static")
			_radio.volume_db = _db(-18.0)
			_radio.play()
	elif on:
		var path: String = STATIONS[radio_station][1]
		if not (_radio.playing and _radio.has_meta("path") and _radio.get_meta("path") == path):
			_radio.stream = Sfx._looped(path, true)
			_radio.set_meta("path", path)
			_radio.play(fmod(Time.get_ticks_msec() * 0.001, maxf(_radio.stream.get_length(), 1.0)))      # (it goes on playing while nobody listens)
		_radio.volume_db = _db(-6.0) + linear_to_db(maxf(clear, 0.001))
	else:
		_radio.stop()
		_radio.remove_meta("path")
	Sfx.duck_music(on)


func _unhandled_input(event: InputEvent) -> void:
	if driven and event.is_action_pressed("car_radio"):
		dash.toggle()
		get_viewport().set_input_as_handled()
		return
	if driven and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = Game.settings["mouse_sensitivity"] * 0.01
		_look_yaw = clampf(_look_yaw - event.relative.x * s, deg_to_rad(-110), deg_to_rad(110))
		driver_cam.rotation.x = clampf(driver_cam.rotation.x - event.relative.y * s, deg_to_rad(-50), deg_to_rad(35))


func _physics_process(delta: float) -> void:
	if _radio and _radio.playing and radio_veiled() and _radio.get_meta("path", "") != "static":
		_radio_apply()                                  # the Veil arrived with a station on: only static now
	var throttle := 0.0
	var brake := 0.0
	var steer_in := 0.0
	var hb := false
	if driven:
		if autopilot.is_valid():
			var a: Vector3 = autopilot.call(delta)
			throttle = a.x
			brake = a.y
			steer_in = a.z
		else:
			throttle = Input.get_action_strength("move_forward")
			brake = Input.get_action_strength("move_back")
			steer_in = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
			hb = Input.is_action_pressed("handbrake")
	# arrival assist: a smooth, gentle brake down to the cap (no sudden stop)
	if speed_cap > 0.0 and speed > speed_cap:
		throttle = 0.0
		brake = maxf(brake, clampf((speed - speed_cap) * 0.25, 0.03, 0.3))
	elif speed_cap > 0.0 and speed > speed_cap * 0.85:
		throttle = minf(throttle, 0.15)
	var scripted := drive_script.is_valid()
	var dead := false
	if survival and driven and not scripted:
		if fuel <= 0.0 or condition <= 0.0:
			dead = true                             # out of fuel / wrecked: it rolls to a stop (E still gets out)
			throttle = 0.0
		elif condition < 0.35:
			throttle = minf(throttle, 0.55)         # badly knocked about: it labours
	if scripted:
		var cmd: Vector2 = drive_script.call(delta)
		var slowing := absf(cmd.x) < absf(speed) or signf(cmd.x) * signf(speed) < 0.0
		speed = move_toward(speed, cmd.x, (script_decel if slowing else script_accel) * delta)
		steer = move_toward(steer, clampf(cmd.y, -MAX_STEER, MAX_STEER), STEER_RATE * delta)
		throttle = 0.0
		brake = 0.0
	elif parking_brake:
		# released by a fresh press: input still held from before the brake went on is ignored
		if throttle == 0.0 and brake == 0.0:
			_brake_armed = true
		elif _brake_armed:
			parking_brake = false
		if parking_brake:
			speed = 0.0
	# longitudinal (arcade): S brakes while rolling forward, then reverses
	if scripted or parking_brake:
		pass
	elif throttle > 0.0:
		speed += (ACCEL * throttle * (1.0 - clampf(speed / TOP_SPEED, 0.0, 1.0) * 0.55) if speed >= 0.0 else BRAKE * throttle) * delta
	if brake > 0.0:
		if dead:
			speed = move_toward(speed, 0.0, BRAKE * brake * delta)   # the brakes work; reverse needs the engine
		elif speed > 0.2:
			speed -= BRAKE * brake * delta
		else:
			speed -= ACCEL * 0.8 * brake * delta
	if throttle == 0.0 and brake == 0.0 and not scripted:
		speed = move_toward(speed, 0.0, COAST * delta)
	if hb:
		speed = move_toward(speed, 0.0, HANDBRAKE * delta)
	speed = clampf(speed, -REVERSE_SPEED, TOP_SPEED)
	# steering: full lock at low speed, gentler at speed; returns to centre
	if not scripted:
		var lock := MAX_STEER * lerpf(1.0, 0.42, clampf(absf(speed) / TOP_SPEED, 0.0, 1.0))
		steer = move_toward(steer, steer_in * lock, delta * (2.4 if steer_in != 0.0 else 3.2))
	if absf(speed) > 0.05:
		var yaw_rate := speed / WHEELBASE * tan(steer) * (1.35 if hb else 1.0)
		rotate_y(yaw_rate * delta)
	var fwd := -global_transform.basis.z
	if driven and not scripted and absf(speed) > 0.05 and not can_roll(fwd * signf(speed), absf(speed) * delta):
		if over_kerbs:
			speed = move_toward(speed, 4.0 * signf(speed), 16.0 * delta) if absf(speed) > 4.0 else speed      # up the kerb and on
		else:
			speed = 0.0                                 # the kerb of the playable roads: no further (back out / turn)
	var vy := velocity.y
	velocity = fwd * speed
	velocity.y = vy - GRAVITY * delta if not is_on_floor() else -1.0
	var before := global_position
	move_and_slide()
	# hitting something scrubs speed (no bouncing simulation)
	if get_slide_collision_count() > 0:
		for i in get_slide_collision_count():
			var n := get_slide_collision(i).get_normal()
			if absf(n.y) < 0.6 and n.dot(fwd * signf(speed)) < -0.5:
				if survival and driven and absf(speed) > 4.0:
					condition = maxf(condition - (absf(speed) - 4.0) * 0.025, 0.0)   # a hard knock (~15 km/h and up)
				speed *= 0.4
	var moved := (global_position - before).dot(fwd)
	_spin += moved / WHEEL_R
	if survival and driven and not scripted:
		fuel = maxf(fuel - absf(moved) / FUEL_RANGE_M, 0.0)   # by distance driven (idling uses none)
		_status_warn()
	_animate(delta)
	if driven and not survival:
		early_m += absf(moved)
	if driven:
		driver_cam.rotation.y = lerp_angle(driver_cam.rotation.y, _look_yaw, delta * 10.0)
		dash.lean(delta)
		speed_changed.emit(absf(speed) * 3.6)
	_audio()
	_wear_tick()


func _animate(_delta: float) -> void:
	for w in _wheels:
		var b: Basis = _wheel_base[w]
		var st := steer if w.ends_with("FL") or w.ends_with("FR") else 0.0
		_wheels[w].transform.basis = Basis(Vector3.UP, st) * b * Basis(Vector3.RIGHT, -_spin)
	if _sw:
		_sw.transform.basis = _sw_base * Basis(Vector3.FORWARD, -steer * 4.0)


# ------------------------------------------------------------------ engine sound (procedural, original)
func _setup_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.15
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = gen
	_engine.unit_size = 6.0
	_engine.volume_db = -8.0
	_engine.position = Vector3(0, 0.6, -1.6)
	add_child(_engine)


## Four cylinders: a pulse for each, a little noise from the intake. The revs climb through the gears and lag behind the pedal; a car that is badly knocked about misses beats and knocks.
func _audio() -> void:
	if _gen == null:
		return
	var v := absf(speed)
	var gear := 0
	while gear < GEARS.size() - 1 and v > float(GEARS[gear]):
		gear += 1
	var lo: float = GEARS[gear - 1] * 0.72 if gear > 0 else 0.0
	var want := lerpf(0.16, 0.85, clampf((v - lo) / maxf(float(GEARS[gear]) - lo, 0.1), 0.0, 1.0)) if v > 0.3 else 0.16
	var hurt := survival and condition < 0.35
	var n := _gen.get_frames_available()
	for i in n:
		_rpm = lerpf(_rpm, want, 0.00022)
		_phase += (22.0 + _rpm * 66.0) / 22050.0
		if _phase >= 1.0:
			_phase -= 1.0
			_miss = hurt and randf() < 0.16
		if stalled:
			_gen.push_frame(Vector2.ZERO)
			continue
		var beat := pow(absf(sin(_phase * PI)), 2.5) - 0.42
		_nz = lerpf(_nz, randf() * 2.0 - 1.0, 0.25)
		var s := (beat * 0.7 + sin(_phase * TAU) * 0.3 + _nz * (0.12 + _rpm * 0.25)) * (0.24 + _rpm * 0.2)
		if _miss:
			s = _nz * 0.05
		elif hurt and _phase < 0.12:
			s += _nz * 0.5                                 # (a knock from the bottom end)
		_gen.push_frame(Vector2(s, s))


const GEARS := [5.0, 9.5, 15.0, 40.0]           ## m/s at which it changes up
var over_kerbs := false                         ## running for their lives (car_escape.gd): kerbs slow it, they do not stop it
var stalled := false                            ## the engine has died (it still rolls)
var _rpm := 0.16
var _nz := 0.0
var _miss := false


# ------------------------------------------------------------------ what it has been through, to be seen
var _crack: MeshInstance3D
var _smoke: CPUParticles3D


## The windscreen is starred in front of the driver (the wreck of Chapter 11): thin splinters of light, drawn on the glass.
func crack_glass(on: bool) -> void:
	if _crack != null:
		_crack.visible = on
		return
	if not on:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var line := func(a: Vector2, b: Vector2, w: float) -> void:
		var o := (b - a).orthogonal().normalized() * w
		for p in [a + o, b + o * 0.3, b - o * 0.3, a + o, b - o * 0.3, a - o]:
			st.add_vertex(Vector3(p.x, p.y, 0.0))
	var ends: Array = []
	for i in 15:
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / 15.0
		var p := Vector2.ZERO
		var pts: Array = [p]
		for k in 4:
			a += rng.randf_range(-0.22, 0.22)
			var q := p + Vector2(cos(a) * 1.35, sin(a) * 0.8) * rng.randf_range(0.05, 0.105)
			line.call(p, q, 0.0026 - 0.0005 * k)
			p = q
			pts.append(p)
		ends.append(pts)
	for i in ends.size():                                    # the rings between them
		for k in [1, 2]:
			if rng.randf() < 0.75:
				line.call(ends[i][k], ends[(i + 1) % ends.size()][k], 0.0014)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.82, 0.88, 0.9, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_crack = MeshInstance3D.new()
	_crack.name = "WindscreenCrack"
	_crack.mesh = st.commit()
	_crack.material_override = m
	_crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_crack)
	# on the glass, 3 mm outside it: it leans back from the scuttle (y 0.9, z -0.76) to the roof (y 1.44, z -0.06). (Leaning the other way it stood out of the car like a fan.)
	_crack.transform = Transform3D(Basis(Vector3.RIGHT, atan2(0.70, 0.54)), Vector3(-0.1, 1.18, -0.402))


## The right front window is gone and the door mirror with it (the deer on the drive, flag `deer_hit`): it stays that way. `now`: it happens before our eyes - the glass bursts in, the mirror flies.
var side_broken := false
const SILL := [Vector3(0.88, 0.875, -0.74), Vector3(0.88, 0.90, 0.24), Vector3(0.66, 1.41, 0.24), Vector3(0.66, 1.41, -0.06)]      ## the window opening (car)


func break_side(now: bool) -> void:
	if side_broken:
		return
	side_broken = true
	var door := model.find_child("Door_FR", true, false) as MeshInstance3D
	var to_car := global_transform.affine_inverse() * door.global_transform
	var out := ArrayMesh.new()
	var head := SurfaceTool.new()
	head.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint: Material = null
	var glass: Material = null
	for i in door.mesh.get_surface_count():
		var mat := door.get_active_material(i)
		if mat.resource_name.contains("Glass"):
			glass = mat
			continue
		paint = mat
		var keep := SurfaceTool.new()
		keep.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := door.mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var mirror := true
			for k in 3:
				var p: Vector3 = to_car * v[idx[t + k]]
				mirror = mirror and p.x > 0.905 and p.y > 0.84 and p.z < -0.62
			var st := head if mirror else keep
			for k in 3:
				var j := idx[t + k]
				st.set_normal(a[Mesh.ARRAY_NORMAL][j])
				st.set_uv(a[Mesh.ARRAY_TEX_UV][j])
				if a[Mesh.ARRAY_COLOR] != null:
					st.set_color(a[Mesh.ARRAY_COLOR][j])
				st.add_vertex(v[j])
		keep.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	# what is left in the frame: teeth of glass round the edge
	var teeth := SurfaceTool.new()
	teeth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mid := Vector3(0.77, 1.14, -0.05)
	var from_car := to_car.affine_inverse()
	for i in SILL.size():
		var a: Vector3 = SILL[i]
		var b: Vector3 = SILL[(i + 1) % SILL.size()]
		var n := maxi(2, int(a.distance_to(b) / 0.09))
		for k in n:
			var p := a.lerp(b, k / float(n))
			var q := a.lerp(b, (k + 1) / float(n))
			var m := p.lerp(q, rng.randf_range(0.2, 0.8))
			for x in [p, q, m + (mid - m).normalized() * rng.randf_range(0.015, 0.10)]:
				teeth.set_normal((from_car.basis * Vector3(0.92, 0.39, 0.0)).normalized())
				teeth.add_vertex(from_car * (x as Vector3))
	teeth.commit(out)
	var shard := StandardMaterial3D.new()
	shard.albedo_color = Color(0.62, 0.70, 0.72, 0.6)
	shard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard.cull_mode = BaseMaterial3D.CULL_DISABLED
	shard.roughness = 0.2
	out.surface_set_material(out.get_surface_count() - 1, shard)
	door.mesh = out
	for i in out.get_surface_count():
		door.set_surface_override_material(i, null)
	_dead_mirror()
	if now:
		var hm := head.commit()
		hm.surface_set_material(0, paint)
		_mirror_flies(hm, door.global_transform)
		_glass_bursts(shard)


func _dead_mirror() -> void:
	for e in _mirror_vps:
		if (e[2] as Node3D).name == "Mirror_R":
			(e[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED
			(e[2] as Node3D).visible = false


## Splinters across the front seats, on to the driver.
func _glass_bursts(shard: Material) -> void:
	var tri := SurfaceTool.new()
	tri.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-0.011, -0.008, 0), Vector3(0.013, -0.004, 0), Vector3(-0.002, 0.014, 0)]:
		tri.set_normal(Vector3.BACK)
		tri.add_vertex(p)
	var bits := CPUParticles3D.new()
	bits.name = "WindowGlass"
	bits.mesh = tri.commit()
	bits.material_override = shard
	bits.amount = 130
	bits.one_shot = true
	bits.explosiveness = 0.97
	bits.lifetime = 1.3
	bits.local_coords = true
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bits.emission_box_extents = Vector3(0.03, 0.22, 0.32)
	bits.direction = Vector3(-1.0, 0.12, -0.05)
	bits.spread = 32.0
	bits.initial_velocity_min = 1.5
	bits.initial_velocity_max = 5.5
	bits.angle_min = -180.0
	bits.angle_max = 180.0
	bits.angular_velocity_min = -700.0
	bits.angular_velocity_max = 700.0
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.7
	add_child(bits)
	bits.position = Vector3(0.74, 1.15, -0.1)
	bits.emitting = true
	bits.finished.connect(bits.queue_free)


## The mirror, off its foot and on to the road; it stays lying there.
func _mirror_flies(mesh: Mesh, at: Transform3D) -> void:
	var m := MeshInstance3D.new()
	m.name = "LostMirror"
	m.mesh = mesh
	var hub := Node3D.new()
	get_parent().add_child(hub)
	hub.global_position = global_transform * Vector3(0.98, 0.95, -0.72)
	hub.add_child(m)
	m.global_transform = at
	var v := global_basis * Vector3(0.9, 1.6, -2.4)
	var floor_y := global_position.y + 0.06
	var t := 0.0
	while t < 2.0 and is_instance_valid(hub):
		await Game.clock.frame
		if not is_instance_valid(hub):
			return
		var dt := get_process_delta_time()
		t += dt
		v.y -= 9.8 * dt
		hub.global_position += v * dt
		hub.rotate_object_local(Vector3(0.7, 0.3, 0.6).normalized(), 9.0 * dt * clampf(v.length(), 0.0, 1.0))
		if hub.global_position.y < floor_y and v.y < 0.0:
			hub.global_position.y = floor_y
			v = Vector3(v.x * 0.5, -v.y * 0.3, v.z * 0.5) if v.length() > 0.7 else Vector3.ZERO
			if v == Vector3.ZERO:
				return


## Steam and smoke from under the bonnet once it is badly knocked about.
func _wear_tick() -> void:
	if not side_broken and Game.has_flag("deer_hit"):
		break_side(false)
	if _crack != null:                                         # from outside, at night, only a faint web: it does not shine
		(_crack.material_override as StandardMaterial3D).albedo_color = Color(0.82, 0.88, 0.9, 0.55) if driver_cam.current else Color(0.4, 0.45, 0.48, 0.3)
	var on := survival and condition < 0.35 and is_inside_tree()
	if on and _smoke == null:
		_smoke = CPUParticles3D.new()
		_smoke.name = "Smoke"
		_smoke.amount = 26
		_smoke.lifetime = 2.2
		_smoke.local_coords = false
		_smoke.direction = Vector3.UP
		_smoke.spread = 18.0
		_smoke.initial_velocity_min = 0.6
		_smoke.initial_velocity_max = 1.3
		_smoke.gravity = Vector3(0.3, 0.5, 0.0)
		_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_smoke.emission_box_extents = Vector3(0.6, 0.05, 0.1)
		var q := QuadMesh.new()
		q.size = Vector2(0.55, 0.55)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _puff()
		m.vertex_color_use_as_albedo = true
		q.material = m
		_smoke.mesh = q
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.5, 0.5, 0.5, 0.0), Color(0.45, 0.45, 0.46, 0.42), Color(0.3, 0.3, 0.32, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		_smoke.color_ramp = g
		add_child(_smoke)
		_smoke.position = Vector3(0, 0.92, -1.75)
	if _smoke != null and _smoke.emitting != on:
		_smoke.emitting = on


static func _puff() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	return t


func state() -> Dictionary:
	var p := global_position
	return {"pos": [p.x, p.y, p.z], "yaw": rotation.y, "fuel": fuel, "condition": condition, "early": early_m}


func drivable() -> bool:
	return not survival or (fuel > 0.0 and condition > 0.0)


func status_text() -> String:
	return "FUEL %d%%  ·  CONDITION %d%%" % [roundi(fuel * 100.0), roundi(condition * 100.0)]


## One warning per threshold crossed (not every frame): low fuel, empty, struggling, wrecked.
func _status_warn() -> void:
	var w := ""
	if condition <= 0.0:
		w = "The engine dies with a grinding knock. It won't go any further until it's patched up (duct tape, at the car). E gets out."
	elif fuel <= 0.0:
		w = "Out of fuel - the car rolls to a stop. E gets out; bring a gas canister back to it."
	elif condition < 0.35:
		w = "The car is badly knocked about and labouring. " + status_text()
	elif fuel < 0.2:
		w = "Fuel low. " + status_text()
	if w != "" and w.left(12) != _warned.left(12):
		_warned = w
		var world := get_tree().get_first_node_in_group("veil_world")
		if world and world.expedition:
			world.expedition._hint(w)                    # (clears itself after a few seconds)
		elif world and world.hud and world.hud.has_method("set_hint"):
			world.hud.set_hint(w)
	elif w == "":
		_warned = ""


## A creature got at the car: the condition drops, the body takes the blow. Never below 0; the player stays inside.
func monster_hit(amount: float) -> void:
	if not survival:
		return
	condition = maxf(condition - amount, 0.0)
	Sfx.play("door_close", global_position + Vector3(0, 0.9, 0), -3.0, 0.55)
	_status_warn()


func restore(d: Dictionary) -> void:
	fuel = clampf(float(d.get("fuel", 1.0)), 0.0, 1.0)
	condition = clampf(float(d.get("condition", 1.0)), 0.0, 1.0)
	early_m = float(d.get("early", 0.0))
	if d.has("pos"):
		global_position = Vector3(d["pos"][0], d["pos"][1] + 0.05, d["pos"][2])
		rotation.y = d.get("yaw", rotation.y)


# ------------------------------------------------------------------ mirrors (rear-view + both door mirrors)
## Each mirror glass is a small quad showing a low-res rear-facing camera (its own SubViewport, same world), drawn
## flipped like a real mirror. They only render while the car is driven. Positions are the Pack 05 sedan's mirror
## faces (veh_models.py: door mirror heads at z -0.72, interior mirror at (0, 1.27, -0.12)), in the model frame.
const MIRRORS := [
	# [name, glass centre, glass size (w, h), viewport px, camera fov]
	["Mirror_Rear", Vector3(0.0, 1.27, -0.104), Vector2(0.23, 0.06), Vector2i(256, 68), 40.0],
	["Mirror_L", Vector3(-0.985, 0.952, -0.679), Vector2(0.09, 0.105), Vector2i(96, 112), 45.0],
	["Mirror_R", Vector3(0.985, 0.952, -0.679), Vector2(0.09, 0.105), Vector2i(96, 112), 45.0],
]
var _mirror_vps: Array = []


func _setup_mirrors() -> void:
	for m in MIRRORS:
		var vp := SubViewport.new()
		vp.name = m[0] + "_View"
		vp.size = m[3]
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(vp)                                   # no own world: it renders the game world
		var cam := Camera3D.new()
		cam.fov = m[4]
		cam.near = 0.15
		cam.far = 250.0
		vp.add_child(cam)
		var q := MeshInstance3D.new()
		q.name = m[0]
		var qm := QuadMesh.new()
		qm.size = m[2]
		q.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = vp.get_texture()
		mat.uv1_scale = Vector3(-1, 1, 1)              # mirrored left-right, like a real mirror
		mat.uv1_offset = Vector3(1, 0, 0)
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(q)
		q.position = m[1] + Vector3(0, 0, 0.004)        # just proud of the mirror face; faces +Z (backwards)
		q.visible = false
		_mirror_vps.append([vp, cam, q])


func _mirrors_on(on: bool) -> void:
	for e in _mirror_vps:
		(e[0] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		(e[2] as Node3D).visible = on
	if side_broken:
		_dead_mirror()


func _process(_delta: float) -> void:
	if not driven:
		return
	for e in _mirror_vps:
		var q: Node3D = e[2]
		var cam: Camera3D = e[1]
		# the camera sits at the mirror and looks back along the car (+Z of the model), level with the road
		var back := q.global_transform.basis.z
		back.y = 0.0
		cam.global_transform = Transform3D(Basis(), q.global_position + back.normalized() * 0.05).looking_at(
			q.global_position + back.normalized() * 10.0, Vector3.UP)


# ------------------------------------------------------------------ where the car may go
## The player's car stays on the town's paved surfaces: roads, intersections, driveways, parking lots, the gas
## forecourt, sidewalks and kerb ramps (every RD_ / SW_ / forecourt piece), plus the dirt roads out west (painted
## on the terrain: the nav map's WEST_ROADS corridor). Bare terrain - lawns, fields, the woods - is not driven
## on: the leading bumper stops at its edge, and reversing or turning back is always possible. Buildings, fences
## and trees already stop it by collision. Scripted drives (cinematics, parking) are not limited.
const BUMPER := 2.3                    ## centre to the front / rear bumper (m)
const HALF_W := 0.8
const WEST_HALF := 5.0                 ## half-width of the west dirt-road corridor


func can_roll(dir: Vector3, step: float) -> bool:
	if not paved(global_position):
		return true                                     # already off the paving (an old save, a shove): drive back
	var side := dir.cross(Vector3.UP).normalized() * HALF_W
	var front := global_position + dir * (BUMPER + step)
	for p in [front, front + side, front - side]:
		if not paved(p) and not paved(p + dir * 0.8):     # (a seam between two road tiles is not an edge)
			return false
	return true


func paved(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p - Vector3.UP * 4.0, 1, [get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return _west_road(p)
	var n := String((h["collider"] as Node).name)
	if not n.begins_with("TOWN_Ground"):
		return true                                     # a road piece, a lot - or a solid thing collision handles
	return _west_road(p)


static func _west_road(p: Vector3) -> bool:
	var v := Vector2(p.x, p.z)
	for line in VeilNavMap.WEST_ROADS:
		for i in (line as Array).size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			if Geometry2D.get_closest_point_to_segment(v, a, b).distance_to(v) <= WEST_HALF:
				return true
	return false
