extends Node
class_name VeilDeerScare
## THE VEIL - the deer on the drive into town. The first one is only there to be looked at: it trots out in good time, the car stops well short of it, it stares, looks back at the trees it came from
## and is gone. The road is clear, the car rolls on, the view is still following it to the left - and the SECOND one comes out of the right-hand trees and lands on the bonnet, against the glass. Nothing
## announces it: the hit, the crack and the sound are one and the same frame. Then the rest of them go past the car, all the same way. They were not running from the car.
## One stretch, about 20 s, in straight lines ahead of the car as it stands; the car is driven by the scene (drive_script) and handed back at the end with the engine running.
const GAP := 9.0                              ## from the bumper to the first deer
const BONNET := Vector3(-0.2, 0.9, -1.62)     ## (car) where the second one comes down
const HEAD := Vector3(-0.22, 1.20, -0.77)     ## (car) and where its head ends up: against the glass, right before the driver
const COME := 0.30                            ## s from the edge of the view to the glass
var world: Node
var life: Node                                ## wildlife.gd: its report, and `_scare`
var car: Node3D
var first: VeilAnimal
var second: VeilAnimal
var herd: Array = []
var fwd := Vector3.FORWARD
var right := Vector3.RIGHT
var _hold_speed := 0.0
var report := {"hit_view_deg": -1.0, "quiet": 0.0, "herd": 0, "first_gap": -1.0, "seconds": 0.0}


func _t(s: float) -> void:
	await world.get_tree().create_timer(s, false).timeout


func _g(p: Vector3) -> Vector3:
	var g: Vector3 = life._ground(p)
	return g if g.is_finite() else Vector3(p.x, car.global_position.y, p.z)


func _look(yaw: float) -> void:
	car._look_yaw = yaw


func start() -> void:
	fwd = (-car.global_basis.z * Vector3(1, 0, 1)).normalized()
	right = (car.global_basis.x * Vector3(1, 0, 1)).normalized()
	var v := maxf(float(car.speed), 6.0)
	var room := clampf(v * v / 9.0, 9.0, 34.0)                                 # a firm stop, not an emergency
	var at := _g(car.global_position + fwd * (room + 2.35 + GAP))
	first = VeilAnimal.spawn(world, "deer", _g(at + right * 15.0), atan2(-right.x, -right.z))
	_go(v, room, at)


func _go(v: float, room: float, at: Vector3) -> void:
	var t0 := Time.get_ticks_msec()
	var old_decel: float = car.script_decel
	var old_accel: float = car.script_accel
	car.script_decel = v * v / (2.0 * room) + 0.15
	car.drive_script = func(_d): return Vector2(_hold_speed, 0.0)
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
	first.rotation.y = atan2(-fwd.x, -fwd.z) - 0.5
	first._yaw = first.rotation.y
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


## It is spawned out of the view, comes over the wing in COME seconds and is against the glass: the sound is on the frame it lands.
func _hit() -> void:
	var c := car.global_transform
	var from := c * Vector3(5.6, 0.0, -2.9)
	second = VeilAnimal.spawn(world, "deer", _g(from), atan2(-right.x, -right.z))
	second.set_process(false)                                                 # (driven from here)
	second._play("leap", 1.6)
	var start: Vector3 = second.global_position
	await Game.clock.frame
	var t := 0.0
	while t < COME:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / COME, 0.0, 1.0)
		var to: Vector3 = car.global_transform * BONNET
		second.global_position = start.lerp(to, k) + Vector3(0, sin(k * PI) * 0.55, 0)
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
	world._shake(cam, 0.9, 0.045)
	_look(-0.12)
	life.report["scare_hit"] = true
	# down across the bonnet, its head against the glass; it kicks, and its eye is right there
	var lie := Transform3D(Basis(Vector3.UP, car.global_rotation.y - deg_to_rad(30.0)) * Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.BACK, -1.4), Vector3.ZERO)      # its back to the glass: the other way round its legs kicked 60 cm into the car
	var hb: Vector3 = (second.global_transform.affine_inverse() * second.skel.global_transform * second.skel.get_bone_global_pose(second.skel.find_bone("head"))).origin
	lie.origin = car.global_transform * HEAD - lie.basis * hb
	var tw := second.create_tween()
	tw.tween_property(second, "global_transform", lie, 0.12)
	second._play("run", 2.6)
	var beat := 0.0
	var i := 0
	t = 0.0
	while t < 1.2:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		beat += dt
		if t > 0.12:                                                             # it slides about on the paint, its head stays at the glass
			var off_by: Vector3 = car.global_transform * HEAD - _head(second)
			second.global_position += off_by * minf(1.0, dt * 14.0)
		report["head_off"] = _head(second).distance_to(car.global_transform * HEAD)
		if beat > 0.24:
			beat = 0.0
			VeilCarSounds.play("thud", car.global_transform * BONNET, 2.0, randf_range(0.8, 1.2))
			world._shake(cam, 0.16, 0.025)
			if i == 1 or i == 3:
				_lamps(i == 1)
			i += 1
	# off the far side, on to its feet and away with the first
	var out := _g(car.global_transform * Vector3(-3.0, 0.0, -3.4))
	var off := second.create_tween()
	off.tween_property(second, "global_transform", Transform3D(Basis(Vector3.UP, atan2(-right.x, -right.z)), out), 0.42).set_ease(Tween.EASE_IN)
	VeilCarSounds.play("metal", car.global_transform * BONNET, 2.0)
	await _t(0.45)
	second._yaw = atan2(-right.x, -right.z)
	second.set_process(true)
	second.run_to(out - right * 45.0)
	_look(0.35)
	Dialogue.say("deer_hit", false, true)


## Four more, all the same way, in front of the bumper and behind; none of them looks at the car.
func _herd() -> void:
	for d in [[-6.5, 11.0, 0.0], [-9.5, 13.0, 0.35], [-5.2, 12.0, 0.8], [-13.0, 11.0, 1.1]]:
		var from := _g(car.global_transform * Vector3(float(d[1]) + 5.0, 0.0, float(d[0])))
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
