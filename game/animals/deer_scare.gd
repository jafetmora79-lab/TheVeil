extends Node
class_name VeilDeerScare
## THE VEIL - the deer on the drive into town. The first one is only there to be looked at: it trots out in good time, the car stops well short of it, it stares, looks back at the trees it came from
## and is gone. The road is clear, the car rolls on, every eye is on the road ahead - and the SECOND one runs into the RIGHT SIDE of the car, from outside the view: the window bursts in across the
## driver, the door mirror is gone, the view whips round and it stands there, dazed, shaking its head, looking in (the owner's idea: on the windscreen it had no room and its muzzle came into the car).
## It staggers back and is away behind the car, and the eyes are just back on the road when the THIRD leaps across right before the bumper. Then the rest of them. They were not running from the car.
## One stretch, about 22 s, staged along the road; the car is driven by the scene (drive_script) and handed back at the end with the engine running.
const GAP := 9.0                              ## from the bumper to the first deer
const COME := 0.42                            ## s from the trees' edge to the door
const SIDE := Vector3(0.92, 0.39, 0.0)        ## (car) the way the right-hand window faces, and a point of it
const SIDE_AT := Vector3(0.88, 0.9, 0.0)
const HIT_Z := -0.08                          ## (car) where along the side its head comes: the front window
const DAZED := 1.75                           ## s it stands at the window
## The outermost points of the model's head, muzzle and antlers, in the space of its head bone: none of them may come into the car.
const HEAD_HULL := [Vector3(-0.108, 0.127, 0.111), Vector3(-0.161, 0.055, 0.006), Vector3(-0.133, 0.143, -0.014), Vector3(-0.119, 0.124, -0.055), Vector3(0.112, 0.132, -0.028), Vector3(0.142, 0.096, -0.054), Vector3(0.122, 0.083, 0.012), Vector3(0.109, 0.060, -0.132), Vector3(0.062, 0.151, -0.125), Vector3(0.062, 0.150, -0.128), Vector3(0.059, 0.095, -0.149), Vector3(0.087, 0.117, -0.138), Vector3(-0.109, 0.073, 0.134), Vector3(-0.098, 0.072, 0.135), Vector3(-0.111, -0.088, 0.058), Vector3(0.094, -0.086, -0.069), Vector3(0.072, -0.156, 0.130), Vector3(0.077, -0.165, 0.118), Vector3(0.043, -0.187, 0.113), Vector3(0.068, -0.187, 0.095), Vector3(0.017, -0.193, 0.011), Vector3(-0.032, -0.180, 0.025), Vector3(0.002, -0.195, 0.027)]
var world: Node
var life: Node                                ## wildlife.gd: its report, and `_scare`
var car: Node3D
var road: Dictionary = {}                     ## wildlife.road_ahead: the middle of the road and the way it runs; everything is staged along it
var first: VeilAnimal
var second: VeilAnimal
var third: VeilAnimal
var herd: Array = []
var fwd := Vector3.FORWARD
var right := Vector3.RIGHT
var _hold_speed := 0.0
var _lane := 0.0                              ## m to the right of the middle of the road
var report := {"hit_view_deg": -1.0, "quiet": 0.0, "herd": 0, "first_gap": -1.0, "seconds": 0.0}


func _t(s: float) -> void:
	await world.get_tree().create_timer(s, false).timeout


func _g(p: Vector3) -> Vector3:
	var g: Vector3 = life._ground(p)
	return g if g.is_finite() else Vector3(p.x, car.global_position.y, p.z)


## The driver keeps to the lane: towards a point of it a little way ahead.
func _drive(_d: float) -> Vector2:
	var on: Vector3 = road["at"]
	var p := car.global_position
	var to := (on + fwd * ((p - on).dot(fwd) + 9.0) + right * _lane - p) * Vector3(1, 0, 1)
	var nose := (-car.global_basis.z * Vector3(1, 0, 1)).normalized()
	return Vector2(_hold_speed, clampf(nose.signed_angle_to(to.normalized(), Vector3.UP) * 0.9, -0.2, 0.2) if absf(float(car.speed)) > 0.3 else 0.0)


## `p`, moved along the road until no tree stands in the way of something that crosses there.
func _free_line(p: Vector3) -> Vector3:
	for off in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, 3.2]:
		var q: Vector3 = p + fwd * float(off)
		var free := true
		for tr in life._trees:
			var v: Vector3 = Vector3(tr.x, q.y, tr.y) - q
			if absf(v.dot(fwd)) < 0.9 and absf(v.dot(right)) < 50.0:
				free = false
				break
		if free:
			return q
	return p


func _look(yaw: float) -> void:
	car._look_yaw = yaw


func start() -> void:
	fwd = road["dir"]
	right = fwd.cross(Vector3.UP).normalized()
	var v := maxf(float(car.speed), 6.0)
	var room := clampf(v * v / 9.0, 9.0, 34.0)                                 # a firm stop, not an emergency
	_lane = clampf((car.global_position - (road["at"] as Vector3)).dot(right), -2.0, 2.0)
	var on: Vector3 = road["at"]
	on += fwd * (car.global_position - on).dot(fwd)
	var at := _g(_free_line(on + fwd * (room + 2.35 + GAP) + right * _lane * 0.6))       # in the street, in the lights
	first = VeilAnimal.spawn(world, "deer", _g(at + right * 15.0), atan2(-right.x, -right.z))
	_go(v, room, at)


func _go(v: float, room: float, at: Vector3) -> void:
	var t0 := Time.get_ticks_msec()
	var old_decel: float = car.script_decel
	var old_accel: float = car.script_accel
	car.script_decel = v * v / (2.0 * room) + 0.15
	car.drive_script = _drive
	# ---- the one you are meant to see
	first.run_to(at)
	Sfx.hush(16.0)
	if car.radio_station > 0:
		Sfx.play("static", car.global_position + Vector3(0, 1, 0), -14.0, 0.8)
		var tw := create_tween()
		tw.tween_property(car._radio, "volume_db", -50.0, 1.2)
	_look(0.0)
	Dialogue.say("deer_stop", false, true)
	await first.arrived
	_turn(first, atan2(-fwd.x, -fwd.z) - 0.5, 0.3)
	while absf(float(car.speed)) > 0.1:
		await Game.clock.frame
	report["first_gap"] = first.global_position.distance_to(car.global_position) - 2.35
	_turn(first, atan2(-fwd.x, -fwd.z), 0.5)                                  # it looks at the lights
	await _t(1.9)
	_turn(first, atan2(right.x, right.z), 0.45)                                # and then back, at the trees
	await _t(1.0)
	first.run_to(first.global_position - right * 45.0)
	_look(0.5)                                                                # the head goes with it
	await _t(0.9)
	Dialogue.say("deer_go", false, true)
	car.script_accel = 0.9
	_hold_speed = 3.0
	await _t(1.0)
	_look(0.0)                                                                # eyes on the road again: it is over
	await _t(1.1)
	report["quiet"] = 2.1
	# ---- the one you are not
	await _hit()
	# ---- and the rest of them
	await _t(0.2)
	await _herd()
	await _t(1.6)
	for i in 5:                                                               # the engine, cooling
		VeilCarSounds.play("tick", car.global_transform * Vector3(0, 0.8, -1.5), -8.0, randf_range(0.9, 1.1))
		await _t(randf_range(0.18, 0.5))
	await _what_from()
	Dialogue.say("deer_restart", false, true)
	await _t(0.7)
	var st := VeilCarSounds.loop(car, "starter", -4.0)
	await _t(1.5)
	st.queue_free()
	VeilCarSounds.play("catch", car.global_transform * Vector3(0, 0.8, -1.5), -2.0)
	car.stalled = false
	_lamps(true)
	_look(0.0)
	await _t(0.8)
	Dialogue.say("deer_after", false, false)
	car.script_decel = old_decel
	car.script_accel = old_accel
	_hold_speed = 0.0
	car.drive_script = Callable()                                             # the drive is the player's again
	if car._radio != null and car.radio_station > 0:
		car._radio.volume_db = -6.0
	report["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	life.report["scare_done"] = true
	await _t(6.0)
	for a in [first, second, third] + herd:
		if is_instance_valid(a):
			a.queue_free()
	queue_free()


func _head(a: VeilAnimal) -> Vector3:
	return (a.skel.global_transform * a.skel.get_bone_global_pose(a.skel.find_bone("head"))).origin


func _turn(a: VeilAnimal, yaw: float, secs: float) -> void:
	a._yaw = yaw
	var tw := a.create_tween()
	tw.tween_property(a, "rotation:y", a.rotation.y + angle_difference(a.rotation.y, yaw), secs).set_trans(Tween.TRANS_SINE)


## The second one: from the right, out of the view, into the front door. The sound, the glass and the jolt are on the frame it is there.
func _hit() -> void:
	var yaw_in := car.global_rotation.y + atan2(-0.97, 0.24)                   # (the model faces +Z) at the car, a little from ahead
	second = VeilAnimal.spawn(world, "deer", _g(car.global_transform * Vector3(7.0, 0.0, HIT_Z - 1.5)), yaw_in)
	second.set_process(false)                                                 # (posed from here: its clip, then its neck on top of it)
	second.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	second._play("run", 1.5)
	var start: Vector3 = second.global_position
	var t := 0.0
	while t < COME:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		_pose(dt, 0.45, 0.0, 0.0)
		second.global_position = start.lerp(_at_the_door(0.0), clampf(t / COME, 0.0, 1.0))
	var cam: Camera3D = car.driver_cam
	report["hit_from_deg"] = rad_to_deg((-cam.global_basis.z).angle_to(_head(second) - cam.global_position))
	# all of it, now
	var window: Vector3 = car.global_transform * Vector3(0.78, 1.15, HIT_Z)
	Sfx.jumpscare("burst")
	Sfx.play_stream_at(load("res://game/audio/library/scare_shriek.wav"), window, -6.0)
	VeilCarSounds.play("slam", window, 8.0)
	VeilCarSounds.play("glass", window, 6.0)
	VeilCarSounds.play("skid", car.global_position, -4.0)
	car.speed = 0.0
	_hold_speed = 0.0
	car.stalled = true
	car.break_side(true)
	Game.set_flag("deer_hit")
	_lamps(false)
	world._shake(cam, 0.9, 0.05)
	_rock()
	_look(-1.33)                                                              # his head goes round to it
	var fov0: float = cam.fov
	var lens := cam.create_tween()
	lens.tween_property(cam, "fov", fov0 * 0.74, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	life.report["scare_hit"] = true
	var glow := OmniLight3D.new()                                             # the lamp in the roof has come on: its face is there to be seen
	glow.light_color = Color(1.0, 0.88, 0.70)
	glow.omni_range = 2.4
	glow.light_energy = 0.55
	car.add_child(glow)
	glow.position = Vector3(0.2, 0.98, 0.1)
	second._play("idle", 1.6)
	t = 0.0
	var steps := 0
	while t < DAZED:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		# knocked back, then on its feet and swaying; the head rolls and shakes, slower and slower, until it stands still and looks at him
		var daze := clampf(1.0 - t / 1.25, 0.0, 1.0)
		var shake := sin(t * 17.0) * 0.55 * daze - 0.62 * smoothstep(0.85, 1.3, t)        # (the clip looks off to the side: at him)
		var roll := sin(t * 11.0 + 0.6) * 0.40 * daze
		var droop := 0.62 + 0.28 * sin(minf(t * 5.0, PI)) - 0.05 * smoothstep(1.1, 1.5, t)
		_pose(dt, droop, shake, roll)
		second.rotation.y = yaw_in + 0.05 * sin(t * 4.0) * daze
		var back := 0.17 * sin(minf(t / 0.55, 1.0) * PI * 0.72) + 0.05 * sin(t * 5.0) * daze
		second.global_position = _at_the_door(back)
		report["outside"] = minf(float(report.get("outside", INF)), _outside())
		if t > 0.45 and t < 1.6:
			report["hit_view_deg"] = maxf(float(report["hit_view_deg"]), rad_to_deg((-cam.global_basis.z).angle_to(_head(second) - cam.global_position)))
		glow.light_energy = 0.55 * (0.25 if fmod(t, 0.43) < 0.06 and t < 1.0 else 1.0)
		if steps < 3 and t > 0.25 + 0.3 * steps:                                  # hooves, finding the road again
			steps += 1
			VeilCarSounds.play("thud", second.global_position, -4.0, randf_range(1.2, 1.5))
	# it comes to itself, throws round and is off, behind the car
	glow.create_tween().tween_property(glow, "light_energy", 0.0, 0.5)
	Dialogue.say("deer_hit", false, true)
	var yaw_out := atan2(-fwd.x, -fwd.z)
	var p0 := second.global_position
	var p1 := _g(car.global_transform * Vector3(3.3, 0.0, 0.5))
	second._play("run", 1.0)
	_cross.call_deferred()
	t = 0.0
	while t < 0.45:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var k := clampf(t / 0.45, 0.0, 1.0)
		_pose(dt, 0.55 * (1.0 - k), 0.0, 0.0)
		second.global_position = p0.lerp(p1, smoothstep(0.0, 1.0, k))
		second.rotation.y = lerp_angle(yaw_in, yaw_out, smoothstep(0.1, 1.0, k))
	glow.queue_free()
	second.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	second._yaw = yaw_out
	second.set_process(true)
	second.run_to(p1 - fwd * 9.0)
	second.arrived.connect(func(): if is_instance_valid(second): second.run_to(second.global_position - right * 45.0 - fwd * 10.0), CONNECT_ONE_SHOT)
	await _t(0.9)


## The third: his eyes are just back on the road when it goes over it, right before the bumper, in the stuttering headlamps.
func _cross() -> void:
	_look(0.0)
	var cam: Camera3D = car.driver_cam
	cam.create_tween().tween_property(cam, "fov", 72.0, 0.3).set_trans(Tween.TRANS_SINE)
	var from := _g(car.global_transform * Vector3(7.5, 0.0, -4.1))
	third = VeilAnimal.spawn(world, "deer", from, atan2(-right.x, -right.z))
	third._ground_k = 0.76                                                    # (its height over the ground is there from the first frame)
	third.leap_to(from - right * 60.0)
	third.model.position.y = 0.76
	await _t(0.22)
	_lamps(true)                                                              # they come back as it comes
	Sfx.play_stream_at(load("res://game/audio/library/scare_shriek.wav"), car.global_transform * Vector3(0, 1.0, -4.0), -12.0)
	await _t(0.22)
	VeilCarSounds.play("thud", car.global_transform * Vector3(1.5, 0.2, -4.0), 4.0, 1.1)
	world._shake(cam, 0.35, 0.02)
	report["third_ahead"] = -(car.global_transform.affine_inverse() * third.global_position).z - 2.41
	await _t(0.3)
	_lamps(false)
	await _t(0.05)
	_lamps(true)
	VeilCarSounds.play("thud", car.global_transform * Vector3(-1.5, 0.2, -4.0), 2.0, 1.3)
	await _t(0.55)
	_lamps(false)


## The car goes over on its springs and comes back.
func _rock() -> void:
	var body: Node3D = car.car
	var tw := body.create_tween()
	for d in [[0.050, 0.07], [-0.022, 0.16], [0.009, 0.16], [0.0, 0.16]]:
		tw.tween_property(body, "rotation:z", d[0], d[1]).set_trans(Tween.TRANS_SINE)


## Its clip goes on by `dt`; on top of it the neck comes down by `droop` (the face at the height of the window) and the head turns and rolls.
func _pose(dt: float, droop: float, yaw: float, roll: float) -> void:
	second.ap.advance(dt)
	_bend("neck_01", Basis(Vector3.RIGHT, droop * 0.8) * Basis(Vector3.UP, yaw * 0.3))
	_bend("neck2", Basis(Vector3.RIGHT, droop * 0.35) * Basis(Vector3.BACK, roll * 0.4))
	_bend("head", Basis(Vector3.RIGHT, -droop * 0.75) * Basis(Vector3.UP, yaw * 0.7) * Basis(Vector3.BACK, roll * 0.6))
	second._feet(dt)


## A bone turned by `r`, given in the deer's own axes.
func _bend(bone: String, r: Basis) -> void:
	var sk: Skeleton3D = second.skel
	var i := sk.find_bone(bone)
	var c := (second.global_basis.inverse() * sk.global_basis).orthonormalized()
	var par := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(par).basis.orthonormalized()
	var g := sk.get_bone_global_pose(i).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (pg.inverse() * (c.inverse() * r * c) * g).get_rotation_quaternion())


## Where it stands, turned and posed as it is now, with its face `back` metres off the window; all of its head stays outside the car.
func _at_the_door(back: float) -> Vector3:
	var inv := car.global_transform.affine_inverse()
	var off := inv.basis * (_head(second) - second.global_position)
	var stand: Vector3 = inv * second.global_position
	stand.z = HIT_Z - off.z
	var p := car.global_transform * stand
	p = car.global_transform * (stand + Vector3(0.04 + back - _outside(p - second.global_position), 0.0, 0.0) / 0.92)
	p.y = _g(p).y
	return p


## How far the nearest point of its head is from the side of the car (< 0: inside), if the deer stood `by` from where it is: off the window above the sill, off the door (x 0.95) under it.
func _outside(by := Vector3.ZERO) -> float:
	var to := car.global_transform.affine_inverse() * Transform3D(Basis(), by) * second.skel.global_transform * second.skel.get_bone_global_pose(second.skel.find_bone("head"))
	var least := INF
	for q in HEAD_HULL:
		var p: Vector3 = to * (q as Vector3)
		least = minf(least, (p - SIDE_AT).dot(SIDE.normalized()) if p.y > 0.9 else p.x - 0.95)
	return least


## Four more, all the same way, in front of the bumper and behind; none of them looks at the car.
func _herd() -> void:
	for d in [[-6.5, 11.0, 0.0], [-9.5, 13.0, 0.35], [-5.2, 12.0, 0.8], [-13.0, 11.0, 1.1]]:
		var from := _g(_free_line(car.global_position + right * (float(d[1]) + 5.0) - fwd * float(d[0])))
		var a := VeilAnimal.spawn(world, "deer", from, atan2(-right.x, -right.z))
		herd.append(a)
		a.run_to(from - right * 60.0)
	report["herd"] = herd.size()
	for i in 6:
		VeilCarSounds.play("thud", car.global_transform * Vector3(4.0 - i * 1.6, 0.2, -6.0), -8.0, randf_range(1.2, 1.5))
		await _t(0.16)


## Then nothing. And from where they came: something very big puts a foot down, a long way in.
func _what_from() -> void:
	_look(-0.95)
	await _t(1.3)
	var there := car.global_position + right * 60.0 + fwd * 14.0
	for i in 5:
		var r := VeilAnimal.spawn(world, "raven", there + Vector3(randf_range(-9, 9), 9.0, randf_range(-9, 9)))
		r.fly_circle(car.global_position + right * 20.0, 24.0 + i * 3.0, 18.0 + i * 2.0, 11.0)
		herd.append(r)
	Sfx.play("colossus_step", there, 6.0, 0.9)
	world._shake(car.driver_cam, 0.7, 0.012)
	await _t(1.5)
	Sfx.play("colossus_step", there, 3.0, 0.85)
	world._shake(car.driver_cam, 0.5, 0.007)
	await _t(0.5)
	Dialogue.say("deer_from", false, true)
	await _t(2.6)


func _lamps(on: bool) -> void:
	var lights: Node = car.car.get_node_or_null("Lights")
	if lights:
		for l in lights.get_children():
			if l.name.begins_with("Headlight"):
				l.visible = on
