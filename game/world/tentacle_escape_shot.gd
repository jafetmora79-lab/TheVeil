extends Node3D
## THE VEIL - the first street tentacle, outside the game shop: one timeline, every sound on its own action.
##   look    the view turns to the street, a short beat
##   warn    a low rumble (the advance warning); the asphalt cracks at the exact spot, the ground heaves (mound)
##   burst   the tip pierces the surface and thrusts straight up; the body feeds up through the same hole
##   curl    the upper body sweeps round in a circle facing the player, then turns towards them
##   notice  a breath; coil back; LASH across where the player stood - a scripted sidestep with a tilt; the tip hits
##           the ground in the vacated space: impact sound + camera jolt on the hit
##   handoff Eddie: run! The camera goes back to the player; the tentacle stays (the caller gives it to the chase)
## The tentacle is VeilStreetTentacle (one living limb and the road it breaks): this moves only where its tip should be.

const CAMERA_MARGIN := 0.16
const STING := preload("res://game/audio/the_veil_jumpscare_sting.wav")
const DISTANCE := 7.6                     ## from the player (5 m further out than before: seen whole, sudden)

var tentacle: VeilStreetTentacle          ## left in place for the chase
var report := {"cues": []}
var _start_ms := 0


func _cue(id: String) -> void:
	(report["cues"] as Array).append([id, (Time.get_ticks_msec() - _start_ms) / 1000.0])


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func play(world: Node) -> bool:
	_start_ms = Time.get_ticks_msec()
	var player: VeilPlayer = world.player
	var eye := player.camera.global_position
	var feet := player.global_position
	var exit_direction: Vector3 = world.market.to_global(Vector3.ZERO) - feet
	exit_direction.y = 0.0
	exit_direction = exit_direction.normalized()
	if exit_direction.is_zero_approx():
		return false
	var stage := _find_stage(player, feet, eye, exit_direction, DISTANCE)
	if stage.is_empty():
		return false
	var ground: Vector3 = stage.ground
	report["ground"] = ground
	var camera := Camera3D.new()
	camera.near = player.camera.near
	camera.far = player.camera.far
	camera.fov = player.camera.fov
	add_child(camera)
	camera.global_transform = player.camera.global_transform
	camera.make_current()

	# --- look: the view turns naturally to the street, a short beat
	var q0 := camera.global_basis.get_rotation_quaternion()
	var q1 := Basis.looking_at(ground + Vector3.UP * 1.2 - eye).get_rotation_quaternion()
	var look := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look.tween_method(func(k: float): camera.global_basis = Basis(q0.slerp(q1, k)), 0.0, 1.0, 0.25)
	await look.finished

	# --- warn: rumble first, then the asphalt cracks at the exact spot and the ground starts to heave
	_cue("rumble")
	Sfx.play("veil_rumble", ground + Vector3.UP * 0.3, 2.0, 1.2)
	world._shake(camera, 0.35, 0.015)
	var to_feet := (feet - ground) * Vector3(1, 0, 1)
	tentacle = VeilStreetTentacle.make(world, ground, to_feet, "MistTentacle_Street", 1.0)
	_cue("crack")
	await tentacle.rise(1.0, 0.45, false)                        # the road lifts, the cracks run out; at the end of it, it breaks through

	# --- burst: the tip first, straight up; the body feeds through the same hole
	_cue("emerge")
	var sting := AudioStreamPlayer.new()                 # the jumpscare: on the burst itself
	sting.stream = STING
	sting.volume_db = -2.0
	add_child(sting)
	sting.play()
	await _wait(0.55)
	report["root_below_street_m"] = ground.y - (tentacle.limb.to_global(tentacle.limb.points[0]) as Vector3).y

	# --- curl: it sweeps round over the road, then finds them
	var side := to_feet.normalized().cross(Vector3.UP)
	tentacle.quick = 5.5
	tentacle.want = ground + Vector3.UP * 3.6 + side * 1.9
	await _wait(0.35)
	tentacle.want = ground + Vector3.UP * 2.7 - side * 1.7 + to_feet.normalized() * 0.6
	await _wait(0.4)
	tentacle.quick = 4.0
	tentacle.want = ground + Vector3.UP * 3.5 + to_feet.normalized() * 1.5
	await _wait(0.4)
	report["emergence_s"] = (Time.get_ticks_msec() - _start_ms) / 1000.0

	# --- notice, coil back, lash across where the player stood
	var hit_at := Vector3(feet.x, ground.y + 0.12, feet.z)
	tentacle.quick = 6.0
	tentacle.want = ground + Vector3.UP * 4.6 - to_feet.normalized() * 1.6
	await _wait(0.42)
	_cue("dodge")                                        # the sidestep starts as it lets go: out of the way before the tip arrives
	var dodge := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	dodge.tween_property(camera, "global_position", stage.dodge, 0.22)
	dodge.parallel().tween_property(camera, "rotation:z", camera.rotation.z + float(stage.bank), 0.22)
	await _wait(0.06)
	_cue("lash")
	Sfx.bank_at("te_strike", tentacle.global_position + Vector3.UP * 2.0, 0.0, 8.0)
	tentacle.lash(hit_at, 19.0)
	await _wait(0.24)
	_cue("impact")
	var tip := tentacle.tip()
	report["impact_to_spot_m"] = tip.distance_to(hit_at)
	report["camera_to_tip_m"] = camera.global_position.distance_to(tip)
	Sfx.bank_at("te_ground", hit_at, 2.0, 8.0)
	VeilGroundDust.puff(world, hit_at, 0.7)
	world._shake(camera, 0.22, 0.05)
	await _wait(0.3)

	# --- handoff: it rears up again, Eddie shouts, the view goes back to the player
	tentacle.ease_up(4.0)
	_cue("eddie_run")
	Dialogue.say("p3_eddie_run", false, true)
	player.set_yaw_pitch(atan2(-exit_direction.x, -exit_direction.z), 0.0)
	var recover := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	recover.tween_property(camera, "global_transform", player.camera.global_transform, 0.38)
	await recover.finished
	player.camera.make_current()
	camera.queue_free()
	_cue("control")
	return true


func _find_stage(player: VeilPlayer, feet: Vector3, eye: Vector3, forward: Vector3, reach: float) -> Dictionary:
	var space := player.get_world_3d().direct_space_state
	var side := forward.cross(Vector3.UP).normalized()
	var distance := clampf(reach, 1.65, 9.0)
	for sign_value in [1.0, -1.0]:
		var sign_side: float = sign_value
		for angle in [0.35, 0.0, 0.75]:
			var base := feet + forward.rotated(Vector3.UP, angle * sign_side) * distance
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(base + Vector3.UP, base - Vector3.UP, 1))
			if hit.is_empty() or (hit.normal as Vector3).y < 0.75:
				continue
			var ground: Vector3 = hit.position
			var dodge := eye - side * sign_side * 0.70 - Vector3.UP * 0.52
			if not _clear_sweep(space, eye, dodge):
				continue
			if not _clear_sweep(space, eye, ground + Vector3.UP * 1.55):
				continue
			if not _clear_sweep(space, ground + Vector3.UP * 0.22, ground + Vector3.UP * 3.4):
				continue
			return {"ground": ground, "dodge": dodge, "bank": sign_side * 0.16}
	return {}


func _clear_sweep(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = CAMERA_MARGIN
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | 4
	query.transform.origin = from
	if not space.intersect_shape(query, 1).is_empty():
		return false
	query.motion = to - from
	var travel := space.cast_motion(query)
	return travel.size() > 0 and travel[0] >= 0.999
