extends Node
class_name VeilCarEscape
## THE VEIL - Chapter 11 in the repaired car (chapter10.gd): out of the back streets, down Oak Street and on to the main road, everybody aboard, the player at the wheel. Skitters run with the car and jump on to
## the bonnet (swerve or brake hard: they fly off), a mist tentacle comes down across Oak Street, wrecks stand in the way. What hits the car costs its condition; when that is gone, or the tank is
## empty, it stops where it is and the rest is on foot. If it gets there, the road itself opens at the end of the run: the car is gone for good, everybody lives.
##   var how: String = await VeilCarEscape.start(world, chapter10)     # "rode", "died" (somewhere on the way) or "left" (never started)
## The car is one nobody has if it was not repaired: then none of this exists and Chapter 11 is on foot.      Test: car_escape_test
const START := Vector3(40.0, 0.15, -52.5)
const START_YAW := PI * 0.5                    ## facing west
const END_X := -12.0
const WAY := [Vector2(20, -53.5), Vector2(6, -53.2), Vector2(0.6, -46), Vector2(2.0, -33), Vector2(-1.4, -18), Vector2(-0.4, -7), Vector2(-3, -0.5), Vector2(-14, 0)]
const WRECKS := [["res://THE_VEIL_ASSETS_V2/05_Vehicles/Abandoned_Variants/VEH_Sedan_Dusty.glb", Vector3(-2.4, 0.2, -33.0), 0.2],
	["res://THE_VEIL_ASSETS_V2/05_Vehicles/Abandoned_Variants/VEH_Pickup_Abandoned.glb", Vector3(2.9, 0.2, -18.0), -0.12]]
const WRECK_AT := Vector3(-13.5, 0.0, -2.2)
const OUT := {"Player": Vector3(-15.6, 0, 1.6), "Eddie": Vector3(-17.2, 0, -0.4), "Ruth": Vector3(-18.6, 0, 1.4), "Sarah": Vector3(-18.0, 0, 2.7), "Marcus": Vector3(-16.6, 0, 3.4)}
const BONNET := Vector3(-0.15, 0.93, -1.35)
const JUMP_GAP := [4.0, 6.5]
const THROW := 1.0
var world: Node
var c10: Node
var car: PlayerSedan
var pack: Array = []                           ## {n, slot, state, t, v}
var rider := {}                                ## the one on the bonnet
var limb: VeilFeeler
var over := ""
var report := {"jumps": 0, "thrown": 0, "hits": 0, "strikes": 0, "secs": 0.0, "pack_near": INF, "way": 0}
var _next := 5.0
var _shaken := 0.0
var _steer := 0.0
var _off := 0.0
var _limb_state := 0


static func start(w: Node, chapter: Node) -> String:
	var e := VeilCarEscape.new()
	e.name = "CarEscape"
	e.world = w
	e.c10 = chapter
	e.car = w.sedan
	w.add_child(e)
	var how: String = await e._run()
	return how


## The car stands by the back of the rendezvous house, where it was pushed (nobody has seen it move: the player was indoors).
static func put_car(w: Node) -> void:
	var c: PlayerSedan = w.sedan
	c.speed = 0.0
	c.velocity = Vector3.ZERO
	c.global_transform = Transform3D(Basis(Vector3.UP, START_YAW), START)
	c.parking_brake = true
	c.survival = true


## After a load: it lies where the road threw it.
static func put_wreck(w: Node) -> void:
	var c: PlayerSedan = w.sedan
	c.set_physics_process(false)
	c.collision_mask = 0
	c.speed = 0.0
	c.condition = 0.0
	c.global_transform = wreck_pose(w)
	c.entry_area.collision_layer = 0
	c.crack_glass(true)
	c._wear_tick()


static func wreck_pose(w: Node) -> Transform3D:
	var y := _floor(w, WRECK_AT).y
	return Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, deg_to_rad(-82.0)) * Basis(Vector3.RIGHT, 0.06), Vector3(WRECK_AT.x, y + 0.86, WRECK_AT.z))


static func _floor(w: Node, p: Vector3) -> Vector3:
	var ex: Array[RID] = [w.sedan.get_rid(), w.player.get_rid()]
	var h: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), p - Vector3(0, 3.0, 0), 1, ex))
	return h["position"] if h else Vector3(p.x, 0.15, p.z)


func _t(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _run() -> String:
	var p: Node3D = world.player
	c10._hold(true)
	await car.swing_door(true, 0.3)
	await _board()
	Sfx.hush(6.0)
	Sfx.bank_at("sk_stalk", car.global_transform * Vector3(-9, 0.5, 12), 2.0, 12.0)
	var ok: bool = await world.expedition.quest.ignite(1, "START IT. QUIETLY", false)
	if not ok:
		world.survivors.leave_car()
		await car.swing_door(false, 0.3)
		c10._hold(false)
		_done()
		return "left"
	Sfx.bank_at("sk_fury", car.global_transform * Vector3(7, 0.5, 20), 6.0, 14.0)                 # and that was heard
	for w in WRECKS:
		_wreck(w)
	world.in_car = true
	p.activate(false)
	car.set_driven(true)
	car.parking_brake = false
	car.over_kerbs = true
	car.swing_door(false, 0.3)
	Dialogue.say("c10_car_go", false, true)
	world.hud.set_hint("DRIVE - west, out of town. If one gets on to the bonnet: SWERVE.")
	Sfx.play_music("res://game/audio/library/music_spider_run_LOOP.wav", true, -8.0, 0.6)
	for i in 3:
		_spawn(i)
	while over == "":
		var dt: float = get_process_delta_time()
		_tick(minf(dt, 0.05))
		await Game.clock.frame
	world.hud.set_hint("")
	for d in pack:
		if d["n"] == rider.get("n"):
			d["state"] = "run"
	if over == "rode":
		await _road_opens()
	else:
		await _stranded()
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)
	_done()
	return over


func _done() -> void:
	car.over_kerbs = false
	if is_instance_valid(limb):
		limb.queue_free()
	queue_free()


# ------------------------------------------------------------------ getting in
func _board() -> void:
	var sv = world.survivors
	var car_n: Node3D = car.car
	if car_n.find_child("Marker_Seat_Rear_M", true, false) == null:                              # five in a car for five
		var l := car_n.find_child("Marker_Seat_Rear_L", true, false) as Node3D
		var r := car_n.find_child("Marker_Seat_Rear_R", true, false) as Node3D
		var m := Node3D.new()
		m.name = "Marker_Seat_Rear_M"
		l.get_parent().add_child(m)
		m.transform = Transform3D(l.transform.basis, (l.position + r.position) * 0.5)
	var seats: Array = sv.SEATS + [["Marker_Seat_Rear_M", Vector3(1.6, 0.0, 1.4)]]
	var walking: Array = []
	for k in c10.group():
		var f: VeilCompanionFollow = c10.c9.follows[k]
		f.stop()
		var body: Node3D = f.npc
		var seat: Array = seats[walking.size()]
		var door: Vector3 = car.global_transform * (seat[1] as Vector3)
		door.y = body.global_position.y
		walking.append([k, body, seat, f, door])
		if body.global_position.distance_to(door) < 40.0:
			world.npc_walk(k, body.get_parent_node_3d().to_local(door), 2.8)
	var t := 0.0
	while t < 9.0 and walking.any(func(x): return (((x[1] as Node3D).global_position - (x[4] as Vector3)) * Vector3(1, 0, 1)).length() > 1.0):
		await Game.clock.frame
		t += get_process_delta_time()
	for x in walking:
		VeilCarSounds.play("thud", x[4], -8.0, 1.2)
		sv._seat(x[0], x[1], x[2], x[3])
		await _t(0.15)


func _wreck(w: Array) -> void:
	if world.get_node_or_null("CE_Wreck_%d" % WRECKS.find(w)) != null:
		return
	var n := (load(w[0]) as PackedScene).instantiate() as Node3D
	n.name = "CE_Wreck_%d" % WRECKS.find(w)
	world.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, w[2]), _floor(world, w[1]))


# ------------------------------------------------------------------ the pack
func _spawn(i: int) -> void:
	var n := (load(VeilMeshyNpcs.monster_scene(VeilMoments.SKITTER)) as PackedScene).instantiate() as Node3D
	n.name = "CE_Skitter_%d" % i
	world.add_child(n)
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	n.set_physics_process(false)
	n.global_position = _floor(world, car.global_transform * Vector3([-2.5, 2.6, 0.4][i], 0, 19.0 + 3.0 * i))        # out of the mist behind
	VeilCreatureLook.apply_skitter(n, n.global_position.y)
	VeilCreatureLook.skitter_anim(n, "scuttle", 9.0)
	pack.append({"n": n, "slot": [Vector3(-2.7, 0, 0.6), Vector3(2.7, 0, 1.4), Vector3(0.6, 0, 5.0)][i], "state": "run", "t": 0.0, "v": 9.0, "from": Vector3.ZERO})


func _tick(dt: float) -> void:
	report["secs"] += dt
	var p := car.global_position
	_steer = lerpf(_steer, car.steer, dt * 3.0)
	for d in pack:
		_one(d, dt)
	_next -= dt
	if _next <= 0.0 and rider.is_empty():
		_leap()
	if not rider.is_empty():
		_ride(dt)
	_limb_tick()
	# where it ends
	if p.x < END_X and absf(p.z) < 9.0:
		over = "rode"
	elif not car.drivable() and absf(car.speed) < 0.4:
		over = "died"
	elif not world.in_car:
		over = "died"                                             # they got out
	# the wrong way: there is more of it there
	var lost := p.x > 50.0 or p.z < -62.0 or p.z > 9.0 or (p.x > 12.0 and p.z > -44.0)
	_off = _off + dt if lost else 0.0
	if _off > 3.0:
		_off = 0.0
		world.hud.set_hint("WEST - the way out is Oak Street and then the road west.")
		car.monster_hit(0.06)
	while report["way"] < WAY.size() - 1 and Vector2(p.x, p.z).distance_to(WAY[report["way"]]) < 5.5:
		report["way"] += 1
	var m: Vector2 = WAY[report["way"]]
	world.hud.set_marker(Vector3(m.x, 1.6, m.y), "OUT OF TOWN")


func _one(d: Dictionary, dt: float) -> void:
	var n: Node3D = d["n"]
	d["t"] += dt
	match String(d["state"]):
		"run":
			var to: Vector3 = car.global_transform * (d["slot"] as Vector3)
			var v := (to - n.global_position) * Vector3(1, 0, 1)
			var want := clampf(absf(car.speed) + v.length() * 0.9 - 0.6, 0.0, 18.0)
			d["v"] = move_toward(d["v"], want, dt * 14.0)
			var s := minf(float(d["v"]) * dt, v.length())
			var dir := v.normalized() if v.length() > 0.3 else -car.global_basis.z
			var q := n.global_position + dir * s
			n.global_position = Vector3(q.x, lerpf(n.global_position.y, _floor(world, q).y, 0.3), q.z)
			n.global_basis = Basis(Vector3.UP, lerp_angle(n.global_rotation.y, atan2(dir.x, dir.z), 0.2))
			report["pack_near"] = minf(report["pack_near"], n.global_position.distance_to(car.global_position))
		"leap":
			var k := clampf(float(d["t"]) / 0.42, 0.0, 1.0)
			var to2: Vector3 = car.global_transform * BONNET
			n.global_position = (d["from"] as Vector3).lerp(to2, k) + Vector3(0, sin(k * PI) * 0.9, 0)
			n.global_basis = car.global_basis * Basis(Vector3.UP, 0.0)
			if k >= 1.0:
				_landed(d)
		"thrown":
			var k2: float = d["t"]
			n.global_position += (d["dir"] as Vector3) * dt * 7.0 * maxf(1.0 - k2, 0.0) + Vector3(0, 3.0 - 9.0 * k2, 0) * dt
			var g := _floor(world, n.global_position).y
			n.global_position.y = maxf(n.global_position.y, g)
			n.rotate(car.global_basis.z.normalized(), dt * 9.0 * maxf(1.0 - k2, 0.0))
			if k2 > 1.3:
				d["state"] = "run"
				d["v"] = 0.0
				d["t"] = 0.0
				n.global_basis = Basis(Vector3.UP, n.global_rotation.y)
				VeilCreatureLook.skitter_anim(n, "scuttle", 9.0)


## The nearest of them jumps.
func _leap() -> void:
	var best := {}
	var far := 7.5
	for d in pack:
		var x: float = (d["n"] as Node3D).global_position.distance_to(car.global_position)
		if d["state"] == "run" and x < far:
			far = x
			best = d
	if best.is_empty():
		_next = 0.4
		return
	report["jumps"] += 1
	best["state"] = "leap"
	best["t"] = 0.0
	best["from"] = (best["n"] as Node3D).global_position
	rider = {"n": best["n"], "d": best, "on": false}
	VeilCreatureLook.skitter_anim(best["n"], "attack")


func _landed(d: Dictionary) -> void:
	d["state"] = "on"
	rider["on"] = true
	rider["t"] = 0.0
	rider["hit"] = 1.4
	_shaken = 0.0
	if report["jumps"] == 1:
		Sfx.jumpscare("skitter")
	else:
		Sfx.bank_at("sk_fury", car.global_transform * BONNET, 6.0, 6.0)
	VeilCarSounds.play("slam", car.global_transform * BONNET, 2.0)
	world._shake(car.driver_cam, 0.5, 0.05)
	car.monster_hit(0.05)
	report["hits"] += 1
	world.hud.set_hint("SWERVE! THROW IT OFF!")


func _ride(dt: float) -> void:
	if not rider.get("on", false):
		return
	var n: Node3D = rider["n"]
	rider["t"] += dt
	rider["hit"] -= dt
	var pull := car.steer - _steer
	n.global_transform = Transform3D(car.global_basis.orthonormalized() * Basis(Vector3.BACK, pull * 0.8), car.global_transform * (BONNET + Vector3(clampf(pull * 1.6, -0.5, 0.5), 0, 0)))
	_shaken += dt * (absf(pull) * 3.6 * clampf(absf(car.speed) / 6.0, 0.0, 1.4))
	if Input.is_action_pressed("move_back") or Input.is_action_pressed("handbrake"):
		_shaken += dt * 0.9 * clampf(absf(car.speed) / 6.0, 0.0, 1.0)
	if rider["hit"] <= 0.0:                                                                         # at the glass
		rider["hit"] = 1.2
		report["hits"] += 1
		car.crack_glass(true)
		VeilCarSounds.play("glass", car.global_transform * BONNET, 0.0)
		world._shake(car.driver_cam, 0.35, 0.035)
		car.monster_hit(0.05)
	if _shaken >= THROW or rider["t"] > 7.0:
		var d: Dictionary = rider["d"]
		d["state"] = "thrown"
		d["t"] = 0.0
		d["dir"] = (car.global_basis.x * signf(pull if pull != 0.0 else 1.0) + Vector3(0, 0.2, 0)).normalized()
		VeilCarSounds.play("thud", n.global_position, 2.0, 1.2)
		Sfx.bank_at("sk_chitter", n.global_position, 2.0, 8.0)
		report["thrown"] += 1
		rider = {}
		_next = randf_range(JUMP_GAP[0], JUMP_GAP[1])
		world.hud.set_hint("")


# ------------------------------------------------------------------ Oak Street
func _limb_tick() -> void:
	var p := car.global_position
	if _limb_state == 0 and p.z > -47.0 and p.x < 12.0:
		_limb_state = 1
		limb = VeilFeeler.out(world, "CE_Limb", Vector3(10.6, 1.4, -13.0), Vector3(-1, 0, 0), 1.7, 0.15, 5.0)
		limb.goal = Vector3(3.0, 3.6, -13.0)
		limb.stray = 0.8
		Sfx.bank_at("te_strike", Vector3(9.0, 1.0, -13.0), 2.0, 14.0)
	elif _limb_state == 1 and p.z > -26.0:
		_limb_state = 2
		report["strikes"] += 1
		limb.strike(func() -> Vector3: return Vector3(clampf(car.global_position.x, -3.5, 4.0), 0.2, clampf(car.global_position.z + 3.0, -19.0, -7.0)), func(at: Vector3) -> void:
			Sfx.play("impact", at, 8.0)
			world._shake(car.driver_cam, 0.6, 0.05)
			if ((at - car.global_position) * Vector3(1, 0, 1)).length() < 2.4 and is_instance_valid(car):
				report["hits"] += 1
				car.monster_hit(0.15)
				car.speed *= 0.35, 0.75)


# ------------------------------------------------------------------ how it ends
func _get_out(at: Callable) -> void:
	var p: Node3D = world.player
	world.in_car = false
	car.set_driven(false)
	world.survivors.leave_car()
	for k in c10.group():
		var f: VeilCompanionFollow = c10.c9.follows[k]
		f.stop()
		var v: Variant = at.call(k)
		if v != null:
			f.npc.global_position = _floor(world, v) + Vector3(0, 0.02, 0)
	p.activate(true)


## The main road. It lets the car come, and then there is no road.
func _road_opens() -> void:
	var p: Node3D = world.player
	Game.set_flag("ch10_drive_opens")
	Sfx.play("veil_rumble", car.global_position + Vector3(-8, 0, 0), 8.0, 1.0)
	world._shake(car.driver_cam, 1.2, 0.04)
	Dialogue.say("c10_car_hole", false, true)
	car.script_decel = 9.0
	car.drive_script = func(_d): return Vector2(2.0, 0.12)
	for d in pack:                                                                                 # they know. They are gone before it
		if is_instance_valid(d["n"]):
			VeilMoments.of(world)._run_off(d["n"], [(d["n"] as Node3D).global_position + Vector3(6.0, 0, 9.0 * signf((d["n"] as Node3D).global_position.z - car.global_position.z + 0.01))], 9.0)
	pack.clear()
	var ahead := car.global_position - car.global_basis.z * 5.5
	limb = VeilFeeler.out(world, "CE_Road", _floor(world, ahead) + Vector3(0, 0.2, 0), -car.global_basis.z * Vector3(1, 0, 1) * -1.0, 2.0, 0.0, 6.0)
	limb.goal = ahead + Vector3(0, 4.2, 0)
	limb.quick = 7.0
	Sfx.jumpscare("hound")
	Sfx.play("impact", ahead, 8.0)
	await _t(0.75)
	# the front goes up, and over
	car.set_physics_process(false)
	car.drive_script = Callable()
	car.speed = 0.0
	var x0 := car.global_transform
	var x1 := Transform3D(x0.basis * Basis(Vector3.RIGHT, 0.62) * Basis(Vector3.BACK, -0.5), x0.origin + Vector3(0, 1.5, 0))
	var t := 0.0
	limb.goal = x0.origin + Vector3(0, 1.8, 0) - x0.basis.z * 1.2
	VeilCarSounds.play("metal", x0.origin, 6.0, 0.5)
	while t < 0.62:
		t += get_process_delta_time()
		car.global_transform = x0.interpolate_with(x1, smoothstep(0.0, 1.0, clampf(t / 0.62, 0.0, 1.0)))
		await Game.clock.frame
	world.hud.fade.color.a = 1.0
	VeilCarSounds.play("slam", x0.origin, 8.0, 0.7)
	VeilCarSounds.play("glass", x0.origin, 6.0, 0.8)
	Sfx.play("impact", x0.origin, 8.0)
	Sfx.hush(9.0)
	limb.queue_free()
	car.global_transform = Transform3D(Basis(Vector3.UP, 0.5), WRECK_AT + Vector3(0, 0.2, 0))
	_get_out(func(k: String) -> Variant: return OUT[k])
	put_wreck(world)
	p.global_position = _floor(world, OUT["Player"]) + Vector3(0, 0.02, 0)
	p.velocity = Vector3.ZERO
	c10._hold(true)
	p.look_enabled = false
	var to := car.global_position - p.global_position
	p.set_yaw_pitch(atan2(-to.x, -to.z), 0.1)
	p.hurt_in_scene(10.0, car.global_position)
	for i in 3:                                                                                    # two wheels still turning, somewhere
		await _t(0.55)
		VeilCarSounds.play("tick", car.global_position, 0.0)
	Dialogue.say("c10_car_names", false, true)
	await _t(1.6)
	var m := VeilMoments.of(world)
	await m.lean(Vector3(0, -1.25, 0), 0.02)                                                       # on the ground
	world.player.camera.rotation.z = 0.35
	await world.hud.fade_to(0.0, 1.6)
	await _t(1.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(world.player.camera, "rotation:z", 0.0, 1.3)
	await m.lean(Vector3.ZERO, 1.4)
	world.player.camera.rotation.z = 0.0
	Dialogue.say("c10_car_wreck", false, true)
	p.look_enabled = true
	c10._hold(false)


## It stops where it is. The nearest of what was running with it has them as they get out; the rest scatter: something bigger is coming.
func _stranded() -> void:
	Game.set_flag("ch10_drive_opens")
	VeilCarSounds.play("hiss", car.global_transform * Vector3(0, 0.9, -1.6), 4.0)
	Dialogue.say("c10_car_died", false, true)
	var spot: Variant = car.exit_spot(world.get_world_3d().direct_space_state, world.player.get_rid()) if world.in_car else null
	await _t(1.2)
	var near: Node3D = null
	for d in pack:
		if is_instance_valid(d["n"]) and (near == null or (d["n"] as Node3D).global_position.distance_to(car.global_position) < near.global_position.distance_to(car.global_position)):
			near = d["n"]
	for d in pack:
		var n: Node3D = d["n"]
		if is_instance_valid(n) and n != near:
			n.global_basis = Basis(Vector3.UP, n.global_rotation.y)
			VeilCreatureLook.skitter_anim(n, "scuttle", 9.0)
			VeilMoments.of(world)._run_off(n, [n.global_position + ((n.global_position - car.global_position) * Vector3(1, 0, 1)).normalized() * 14.0], 8.5)
	pack.clear()
	var was_in: bool = world.in_car
	_get_out(func(_k: String) -> Variant: return null)
	if was_in and spot != null:
		world.player.global_position = spot
		world.player.set_yaw_pitch(car.global_rotation.y, 0.0)
	world.player.velocity = Vector3.ZERO
	if near != null and is_instance_valid(near):
		c10._hold(true)
		near.global_basis = Basis(Vector3.UP, near.global_rotation.y)
		await VeilMoments.of(world).charge(near)
	c10._hold(false)
