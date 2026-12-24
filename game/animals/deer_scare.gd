extends Node
class_name VeilDeerScare
## THE VEIL - the deer on the drive into town. The first one is only there to be looked at: it trots out in good time, the car stops well short of it, it stares, looks back at the trees it came from
## and is gone. The road is clear, the car rolls on, the view is still following it to the left - and the SECOND one comes out of the right-hand trees and lands on the bonnet, against the glass. Nothing
## announces it: the hit, the crack and the sound are one and the same frame. Then the rest of them go past the car, all the same way. They were not running from the car.
## One stretch, about 20 s, in straight lines ahead of the car as it stands; the car is driven by the scene (drive_script) and handed back at the end with the engine running.
const GAP := 9.0                              ## from the bumper to the first deer
const BONNET := Vector3(-0.2, 0.9, -1.62)     ## (car) where the second one comes down
const HEAD := Vector3(-0.20, 1.36, -0.62)     ## (car) and where its head ends up: against the glass, right before the driver
const COME := 0.32                            ## s from the edge of the view to the glass
const GLASS := Vector3(0.0, 0.79, -0.61)      ## (car) the way the windscreen faces, and a point of it
const GLASS_AT := Vector3(0.0, 0.9, -0.76)
## The outermost points of the model's head, muzzle and antlers, in the space of its head bone: none of them may come through the glass.
const HEAD_HULL := [Vector3(-0.108, 0.127, 0.111), Vector3(-0.161, 0.055, 0.006), Vector3(-0.133, 0.143, -0.014), Vector3(-0.119, 0.124, -0.055), Vector3(0.112, 0.132, -0.028), Vector3(0.142, 0.096, -0.054), Vector3(0.122, 0.083, 0.012), Vector3(0.109, 0.060, -0.132), Vector3(0.062, 0.151, -0.125), Vector3(0.062, 0.150, -0.128), Vector3(0.059, 0.095, -0.149), Vector3(0.087, 0.117, -0.138), Vector3(-0.109, 0.073, 0.134), Vector3(-0.098, 0.072, 0.135), Vector3(-0.111, -0.088, 0.058), Vector3(0.094, -0.086, -0.069), Vector3(0.072, -0.156, 0.130), Vector3(0.077, -0.165, 0.118), Vector3(0.043, -0.187, 0.113), Vector3(0.068, -0.187, 0.095), Vector3(0.017, -0.193, 0.011), Vector3(-0.032, -0.180, 0.025), Vector3(0.002, -0.195, 0.027)]
const LEAN := 0.10                            ## (rad) nose down against the glass
const STRUGGLE := 0.95                        ## s on the bonnet
const JUMP := 0.5                             ## s in the air on the way off it
var world: Node
var life: Node                                ## wildlife.gd: its report, and `_scare`
var car: Node3D
var road: Dictionary = {}                     ## wildlife.road_ahead: the middle of the road and the way it runs; everything is staged along it
var first: VeilAnimal
var second: VeilAnimal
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
	_hold_speed = 2.2
	await _t(1.9)
	_look(0.22)
	report["quiet"] = 1.9
	# ---- the one you are not
	await _hit()
	# ---- and the rest of them
	await _t(0.5)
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
	for a in [first, second] + herd:
		if is_instance_valid(a):
			a.queue_free()
	queue_free()


func _head(a: VeilAnimal) -> Vector3:
	return (a.skel.global_transform * a.skel.get_bone_global_pose(a.skel.find_bone("head"))).origin


func _turn(a: VeilAnimal, yaw: float, secs: float) -> void:
	a._yaw = yaw
	var tw := a.create_tween()
	tw.tween_property(a, "rotation:y", a.rotation.y + angle_difference(a.rotation.y, yaw), secs).set_trans(Tween.TRANS_SINE)


## It is spawned out of the view, comes at the car from ahead and to the right in COME seconds, and its head is against the glass: the sound is on the frame it lands. It stays on its legs all the time:
## belly on the bonnet, head and neck at the glass, legs running on the paint; its hind end swings round until it points off the car, and then it jumps. (It used to be laid on its side: it looked stuck.)
func _hit() -> void:
	var from := car.global_transform * Vector3(4.6, 0.0, -5.6)
	var yaw_in := car.global_rotation.y + atan2(-0.62, 0.78)                   # (the model faces +Z: at the driver, from the right)
	second = VeilAnimal.spawn(world, "deer", _g(from), yaw_in)
	second.set_process(false)                                                 # (driven from here)
	second._play("run", 1.7)
	var start: Vector3 = second.global_position
	await Game.clock.frame
	var t := 0.0
	while t < COME:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / COME, 0.0, 1.0)
		second.global_basis = Basis(Vector3.UP, yaw_in) * Basis(Vector3.RIGHT, LEAN * k)
		second.global_position = start.lerp(_with_head_at(HEAD), k) + Vector3(0, sin(k * PI) * 0.35, 0)
	var cam: Camera3D = car.driver_cam
	report["hit_view_deg"] = rad_to_deg((-cam.global_basis.z).angle_to(car.global_transform * BONNET + Vector3(0, 0.4, 0) - cam.global_position))
	# all of it, now
	Sfx.jumpscare("burst")
	Sfx.play_stream_at(load("res://game/audio/library/scare_shriek.wav"), cam.global_position, -8.0)
	VeilCarSounds.play("slam", car.global_transform * BONNET, 8.0)
	VeilCarSounds.play("glass", cam.global_position - cam.global_basis.z * 0.6, 4.0)
	VeilCarSounds.play("skid", car.global_position, -4.0)
	car.speed = 0.0
	_hold_speed = 0.0
	car.stalled = true
	car.crack_glass(true)
	Game.set_flag("deer_hit")
	_lamps(false)
	var glow := OmniLight3D.new()                                             # what the headlamps throw back off it: its face is there to be seen
	glow.light_color = Color(1.0, 0.86, 0.66)
	glow.omni_range = 2.3
	glow.light_energy = 0.85
	car.add_child(glow)
	glow.position = Vector3(-0.45, 1.45, -0.25)
	world._shake(cam, 0.9, 0.045)
	_look(-0.05)
	life.report["scare_hit"] = true
	var turn := deg_to_rad(-38.0)                                              # how far its hind end comes round while it struggles
	var beat := 0.0
	var i := 0
	t = 0.0
	while t < STRUGGLE:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		beat += dt
		var k := clampf(t / STRUGGLE, 0.0, 1.0)
		var kick := sin(t * 21.0) * 0.05 * (1.0 - 0.5 * k)
		second.global_basis = Basis(Vector3.UP, yaw_in + turn * k * k + kick) * Basis(Vector3.RIGHT, LEAN + kick * 0.6) * Basis(Vector3.BACK, 0.10 * sin(t * 13.0))
		var spot := HEAD + Vector3(-0.16 * k, 0.03 * sin(t * 17.0), 0.0)         # its face slides along the glass
		second.global_position = _with_head_at(spot)
		glow.light_energy = 0.85 * (0.35 if fmod(t, 0.31) < 0.07 else 1.0)
		report["outside"] = minf(float(report.get("outside", INF)), _outside())
		report["head_off"] = _head(second).distance_to(car.global_transform * HEAD)
		if beat > 0.24:
			beat = 0.0
			VeilCarSounds.play("thud", car.global_transform * BONNET, 2.0, randf_range(0.8, 1.2))
			world._shake(cam, 0.16, 0.025)
			if i == 1 or i == 3:
				_lamps(i == 1)
			i += 1
	# it gets its feet under it and jumps, off the far side and straight into its run after the first
	var q0 := second.global_basis.get_rotation_quaternion()
	var p0 := second.global_position
	var yaw_out := atan2(-right.x, -right.z)
	var q1 := Basis(Vector3.UP, yaw_out).get_rotation_quaternion()
	var out := _g(car.global_transform * Vector3(-4.6, 0.0, -3.0))
	second._play("leap", 1.3)
	VeilCarSounds.play("metal", car.global_transform * BONNET, 2.0)
	_look(0.35)
	glow.create_tween().tween_property(glow, "light_energy", 0.0, 0.4)
	t = 0.0
	while t < JUMP:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / JUMP, 0.0, 1.0)
		second.global_basis = Basis(q0.slerp(q1, smoothstep(0.0, 0.7, k)))
		second.global_position = p0.lerp(out, k) + Vector3(0, sin(k * PI) * 0.5, 0)
	glow.queue_free()
	second._yaw = yaw_out
	second.set_process(true)
	second.run_to(out - right * 45.0)
	Dialogue.say("deer_hit", false, true)


## Where the deer has to stand, turned as it is now, for its head to be at `spot` (car), with all of the head outside the glass: what would stick through pushes it back off.
func _with_head_at(spot: Vector3) -> Vector3:
	var p := car.global_transform * spot - (_head(second) - second.global_position)
	return p + car.global_basis * GLASS.normalized() * maxf(0.03 - _outside(p - second.global_position), 0.0)


## How far the nearest point of its head is in front of the windscreen (< 0: through it), if the deer stood `by` from where it is.
func _outside(by := Vector3.ZERO) -> float:
	var to := car.global_transform.affine_inverse() * Transform3D(Basis(), by) * second.skel.global_transform * second.skel.get_bone_global_pose(second.skel.find_bone("head"))
	var least := INF
	for q in HEAD_HULL:
		least = minf(least, (to * (q as Vector3) - GLASS_AT).dot(GLASS.normalized()))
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
