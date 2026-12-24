extends Node
class_name VeilMoments
## THE VEIL - three single moments that go for the player where the story used to be only quiet (each runs once, inside a scene that is only ever played once, so none needs a flag of its own):
##   window(...)    Chapter 6: the radio in the cottage has gone dead; something slams on to the kitchen window, looks in, and goes up over the roof
##   on_the_car(...) Chapter 8: leaning into the car for the backpack; when the head comes up, there is one on the roof, face to face
##   ceiling(...)   Chapter 11: "it's empty"; it was on the ceiling. It comes down, straight past the player and out of the door
## The rules of all of them: a quiet first (Sfx.hush), never a sound that gives it away, the hit on the very frame it is seen (Sfx.jumpscare), the view goes to it by itself, nothing appears or is
## taken away in plain sight, it never kills. The caller holds the player before and after.
const SKITTER := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
var world: Node
var player: Node3D
var report := {"window": 0, "car": 0, "ceiling": 0, "deg": -1.0, "near": INF}
var _lean := Vector3.ZERO


static func of(w: Node) -> VeilMoments:
	var m := w.get_node_or_null("Moments") as VeilMoments
	if m == null:
		m = VeilMoments.new()
		m.name = "Moments"
		w.add_child(m)
		m.world = w
		m.player = w.player
	return m


func _t(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func hold(on: bool) -> void:
	player.set("controls_enabled", not on)
	player.set("look_enabled", not on)
	if on:
		player.set("velocity", Vector3.ZERO)


func _make(at: Transform3D) -> Node3D:
	var n := (load(VeilMeshyNpcs.monster_scene(SKITTER)) as PackedScene).instantiate() as Node3D
	n.name = "MomentSkitter"
	world.add_child(n)
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	n.set_physics_process(false)
	n.global_transform = at
	VeilCreatureLook.apply_skitter(n, at.origin.y)
	return n


## The view to `at` (a point, or a Callable that gives one), in `secs`; held on it for `stay` more.
func look(at: Variant, secs: float, stay := 0.0) -> void:
	var yaw0: float = player.rotation.y
	var pit0: float = player.head.rotation.x
	var t := 0.0
	while t < secs + stay:
		t += get_process_delta_time()
		var p: Vector3 = (at as Callable).call() if at is Callable else at
		if not p.is_finite():
			return
		var v: Vector3 = (p - (player.camera as Camera3D).global_position).normalized()
		var k := smoothstep(0.0, 1.0, clampf(t / maxf(secs, 0.01), 0.0, 1.0))
		player.set_yaw_pitch(lerp_angle(yaw0, atan2(-v.x, -v.z), k), lerpf(pit0, clampf(asin(clampf(v.y, -1.0, 1.0)), -1.1, 0.9), k))
		await Game.clock.frame


func deg_to(p: Vector3) -> float:
	var c: Camera3D = player.camera
	return rad_to_deg((-c.global_basis.z).angle_to(p - c.global_position))


## The eyes lean `by` (in the camera's parent) from where they are; added to the camera's own place and taken back, never held in the world.
func lean(by: Vector3, secs: float) -> void:
	var c: Camera3D = player.camera
	var from := _lean
	var t := 0.0
	while t < secs:
		t += get_process_delta_time()
		var now := from.lerp(by, smoothstep(0.0, 1.0, clampf(t / secs, 0.0, 1.0)))
		c.position += now - _lean
		_lean = now
		await Game.clock.frame


func _lamp(at: Vector3, energy := 1.5) -> OmniLight3D:
	var l := OmniLight3D.new()                              # (the torch in the hand jumps to it)
	l.light_color = Color(0.86, 0.9, 1.0)
	l.light_energy = energy
	l.omni_range = 4.5
	world.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "light_energy", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
	return l


func _floor(p: Vector3) -> Vector3:
	var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.2, 0), p - Vector3(0, 3.0, 0), 1, [player.get_rid()]))
	return h["position"] if h else p


## It scuttles along `pts` and is taken away at the end of them once it cannot be seen (or is 40 m off).
func _run_off(n: Node3D, pts: Array, speed: float) -> void:
	VeilCreatureLook.skitter_anim(n, "scuttle", speed)
	for q in pts:
		while is_instance_valid(n):
			var d: Vector3 = (q - n.global_position) * Vector3(1, 0, 1)
			if d.length() < 0.25:
				break
			var s := minf(speed * get_process_delta_time(), d.length())
			var p := n.global_position + d.normalized() * s
			p.y = lerpf(n.global_position.y, _floor(p).y, 0.35)
			n.global_position = p
			n.global_basis = Basis(Vector3.UP, lerp_angle(n.global_rotation.y, atan2(d.x, d.z), 0.3))
			report["near"] = minf(report["near"], ((n.global_position - player.global_position) * Vector3(1, 0, 1)).length())
			await Game.clock.frame
	var t := 0.0
	while is_instance_valid(n) and t < 6.0:                                          # (still going, until nobody can see it)
		t += get_process_delta_time()
		var on := n.global_position + n.global_basis.z.normalized() * speed * get_process_delta_time()
		n.global_position = Vector3(on.x, lerpf(on.y, _floor(on).y, 0.35), on.z)
		var c := get_viewport().get_camera_3d()
		if c == null or not c.is_position_in_frustum(n.global_position + Vector3(0, 0.5, 0)) or n.global_position.distance_to(c.global_position) > 36.0:
			break
		await Game.clock.frame
	if is_instance_valid(n):
		n.queue_free()


# ------------------------------------------------------------------ Chapter 6: the kitchen window
## glass: the middle of the pane; out: away from the room; roof: points the steps go over, inside -> front of the house.
func window(glass: Vector3, out: Vector3, roof: Array) -> void:
	report["window"] += 1
	Sfx.hush(7.0)
	await look(glass - Vector3(0, 0.25, 0), 1.6)                                     # the eyes go to the only light there is
	await _t(1.5)
	# belly to the glass, head up, legs round it
	var up := Vector3.UP
	var stand := Transform3D(Basis(out.cross(up).normalized(), out, up).orthonormalized(), glass + out * 0.05 - up * 0.2)
	stand.basis = Basis(stand.basis.y.cross(stand.basis.z), stand.basis.y, stand.basis.z)
	var n := _make(stand.translated(Vector3.DOWN * 2.6 + out * 1.2))                 # below the sill, outside
	VeilCreatureLook.skitter_anim(n, "attack")
	await Game.clock.frame
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", stand.origin, 0.09)
	await _t(0.08)
	Sfx.jumpscare("skitter")
	VeilCarSounds.play("glass", glass, 0.0)
	Sfx.play("impact", glass, 6.0)
	_lamp(glass - out * 0.7)
	report["deg"] = deg_to(glass)
	world._shake(player.camera, 0.7, 0.05)
	await _t(0.6)
	VeilCreatureLook.skitter_anim(n, "crawl", 1.0)                                   # it feels over the pane: there is somebody in there
	Sfx.bank_at("sk_stalk", glass, 2.0, 6.0)
	await _t(1.5)
	# and up, over the edge of the roof
	VeilCreatureLook.skitter_anim(n, "scuttle", 9.0)
	Sfx.bank_at("sk_chitter", glass, 0.0, 6.0)
	var go := n.create_tween()
	go.tween_property(n, "global_position", stand.origin + up * 3.4 + out * 0.3, 0.55)
	go.tween_callback(n.queue_free)
	await _t(0.6)
	for i in roof.size():
		Sfx.bank_at("ev_roof", roof[i], 2.0 - i * 1.2, 7.0)
		look(roof[i], 0.45)
		await _t(0.55)
	await _t(1.0)


# ------------------------------------------------------------------ Chapter 8: on the roof of the car
## The player is at the open rear door. `take` is called at the bottom of the lean (the bag comes off the seat).
func on_the_car(car: Node3D, seat: Vector3, take: Callable) -> void:
	report["car"] += 1
	var out := ((player.global_position - car.global_position) * Vector3(1, 0, 1)).normalized()
	Sfx.hush(6.0)
	await look(seat, 0.5)
	var c: Camera3D = player.camera
	var to: Vector3 = c.global_position.move_toward(seat + Vector3(0, 0.25, 0), 0.75)
	await lean((c.get_parent_node_3d().global_basis.inverse() * (to - c.global_position)), 0.7)
	# it lets itself down on to the roof while the eyes are in the car
	var top := car.global_position + Vector3(0, 1.36, 0) + out * 0.05
	var n := _make(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), top))
	VeilCreatureLook.skitter_anim(n, "idle")
	take.call()
	await _t(0.7)
	VeilCarSounds.play("metal", top, -10.0, 0.7)                                     # the roof gives a little. That is all
	await _t(0.9)
	var face := func() -> Vector3: return n.global_position + Vector3(0, 0.5, 0) + out * 0.35 if is_instance_valid(n) else Vector3.INF
	lean(Vector3.ZERO, 0.3)
	await look(face, 0.32)
	VeilCreatureLook.skitter_anim(n, "attack")
	Sfx.jumpscare("skitter")
	report["deg"] = deg_to(face.call())
	_lamp(c.global_position + Vector3(0, 0.2, 0))
	world._shake(c, 0.6, 0.06)
	await _t(0.42)
	# over the head and away
	var from := n.global_position
	var side := out.cross(Vector3.UP)
	var land := _floor(player.global_position + out * 2.6 + side * 0.9)
	var t := 0.0
	while t < 0.45:
		t += get_process_delta_time()
		var k := clampf(t / 0.45, 0.0, 1.0)
		n.global_position = from.lerp(land, k) + Vector3(0, sin(k * PI) * 1.25, 0)
		await Game.clock.frame
	VeilCarSounds.play("thud", land, 0.0, 1.3)
	_run_off(n, [land + out * 12.0 + side * 4.0, land + out * 40.0 + side * 12.0], 8.5)
	await look(func() -> Vector3: return n.global_position + Vector3(0, 0.4, 0) if is_instance_valid(n) else Vector3.INF, 0.35, 1.4)


# ------------------------------------------------------------------ Chapter 11: the ceiling of the empty house
## above: under the ceiling, in front of the player; way: the floor points of its way out (past the player, through the door, off).
func ceiling(above: Vector3, way: Array) -> void:
	report["ceiling"] += 1
	Sfx.hush(6.0)
	await _t(1.1)
	var gr := _floor(above - Vector3(0, 1.2, 0))
	var toward := ((player.global_position - gr) * Vector3(1, 0, 1)).normalized()
	# plaster dust, and a drop of something, on the boards in front. One looks down at it, not up
	Sfx.play("splash", gr, -10.0, 1.9)
	await look(gr + Vector3(0, 0.1, 0), 0.6, 0.5)
	Sfx.play("splash", gr, -8.0, 1.8)
	var n := _make(Transform3D(Basis(Vector3.UP, atan2(toward.x, toward.z)) * Basis(Vector3.BACK, PI), above))     # on its back up there, over the view
	VeilCreatureLook.skitter_anim(n, "idle")
	await _t(0.9)
	Sfx.bank_at("sk_stalk", above, -4.0, 4.0)
	look(above - Vector3(0, 0.4, 0), 0.55)
	await _t(0.5)
	var b0 := n.global_basis
	var b1 := Basis(Vector3.UP, atan2(toward.x, toward.z))
	Sfx.jumpscare("skitter")                                                         # (it lets go as the eyes get there)
	report["deg"] = deg_to(n.global_position)
	_lamp((player.camera as Camera3D).global_position + Vector3(0, 0.1, 0))
	VeilCreatureLook.skitter_anim(n, "attack")
	var t := 0.0
	var qa := b0.get_rotation_quaternion()
	var qb := b1.get_rotation_quaternion()
	look(func() -> Vector3: return n.global_position + Vector3(0, 0.45, 0) if is_instance_valid(n) else Vector3.INF, 0.12, 3.0)
	while t < 0.3:
		t += get_process_delta_time()
		var k := clampf(t / 0.3, 0.0, 1.0)
		n.global_transform = Transform3D(Basis(qa.slerp(qb, k)).scaled(b0.get_scale()), above.lerp(gr, k * k))
		await Game.clock.frame
	Sfx.play("impact", gr, 4.0)
	world._shake(player.camera, 0.6, 0.06)
	await _t(0.5)                                                                    # it screams at the light. And then it goes, right past
	Sfx.bank_at("sk_fury", gr, 4.0, 6.0)
	_run_off(n, way, 7.5)
	await _t(2.7)


# ------------------------------------------------------------------ Chapter 6: back into the house that heard the radio
## The door falls to behind them, nothing moves, and then it comes down off the ceiling on to the face. This one is not to be shaken off: YOU DIED. `ceil_y`: the height of the ceiling.
func taken(ceil_y: float) -> void:
	report["taken"] = int(report.get("taken", 0)) + 1
	hold(true)
	Sfx.hush(5.0)
	Sfx.play("door_close", player.global_position + player.global_basis.z * 1.5 + Vector3(0, 1, 0), 4.0, 0.7)
	var cam: Camera3D = player.camera
	var d := (-player.global_basis.z * Vector3(1, 0, 1)).normalized()
	for k in 8:                                                                     # where there is room before the eyes
		var e := d.rotated(Vector3.UP, [0, 1, -1, 2, -2, 3, -3, 4][k] * PI * 0.25)
		if world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + e * 1.7, 1, [player.get_rid()])).is_empty():
			d = e
			break
	await _t(0.75)
	var above := Vector3(player.global_position.x, ceil_y, player.global_position.z) + d * 1.25
	Sfx.bank_at("sk_stalk", above, 2.0, 4.0)
	var n := _make(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.BACK, PI), above))
	VeilCreatureLook.skitter_anim(n, "idle")
	await look(above - Vector3(0, 0.35, 0), 0.6, 0.25)
	report["taken_deg"] = deg_to(above - Vector3(0, 0.35, 0))
	Sfx.jumpscare("skitter")
	Sfx.bank_at("ss_impact", player.global_position + Vector3(0, 1, 0), 5.0, 6.0)
	var size := n.global_basis.get_scale()
	var from := n.global_transform
	VeilCreatureLook.skitter_anim(n, "attack")
	var l := _lamp(cam.global_position - d * 0.25 + Vector3(0, 0.35, 0), 2.0)
	var yaw := atan2(-d.x, -d.z)
	var pitch0: float = player.head.rotation.x
	var right := d.cross(Vector3.UP).normalized()
	var t := 0.0
	var jolt := 0.0
	while t < 1.5:
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		jolt -= dt
		if jolt <= 0.0:
			jolt = 0.24
			world._shake(cam, 0.2, 0.07)
			if t > 0.3:
				Sfx.bank_at("sk_fury", n.global_position, 3.0, 6.0)
		var k := smoothstep(0.0, 1.0, minf(t / 0.2, 1.0))
		var fall := smoothstep(0.25, 0.85, t)                                       # over on to the back, with it on top
		player.set_yaw_pitch(yaw + sin(t * 9.0) * 0.05, lerpf(pitch0, 0.75, fall))
		cam.v_offset = -0.75 * fall
		cam.rotation.z = sin(t * 7.0) * 0.08 * k
		var eye := cam.global_position + cam.global_basis.orthonormalized().y * cam.v_offset
		var tip := Basis(right, lerpf(0.1, 0.93, fall))
		var bite := maxf(0.0, 1.0 - absf(jolt - 0.12) * 12.0)
		var pose := tip * Basis.from_euler(Vector3(-1.05, yaw, sin(t * 27.0) * 0.12))
		var want := eye + tip * (d * (0.42 - 0.16 * bite) + Vector3(0, -0.5, 0))
		n.global_transform = Transform3D(from.basis.orthonormalized().slerp(pose, k).scaled(size), from.origin.lerp(want, k))
		if is_instance_valid(l):
			l.global_position = eye - d * 0.25 + Vector3(0, 0.35, 0)
	world.hud.fade_to(1.0, 0.12)
	await _t(0.35)
	n.queue_free()
	cam.v_offset = 0.0
	cam.rotation.z = 0.0
	player.set_survival(true)
	player.damage(9999.0, player.global_position + d)                                # YOU DIED; RETRY is outside the house (or by the radio)
	report["killed"] = player.health <= 0.0


# ------------------------------------------------------------------ the gas station: the back of the pump
## top: the middle of the pump's top; half: half its size (x, z); ground: the floor's height; way: where it goes afterwards. It comes up the far side of the pump (one hears it, then sees its legs feel over the edge),
## its head comes over the top a metre and a half from the player's; then down the near side and off along the ground. It never leaves what it walks on.
func pump(top: Vector3, half: Vector2, ground: float, way: Array) -> void:
	report["pump"] = int(report.get("pump", 0)) + 1
	var toward := ((player.global_position - top) * Vector3(1, 0, 1)).normalized()
	var out := Vector3(signf(toward.x), 0, 0)                                        # (over the long edge)
	Sfx.hush(5.0)
	var back := top - out * (half.x + 0.1)
	Sfx.bank_at("sk_stalk", Vector3(back.x, ground + 0.4, back.z), -2.0, 5.0)
	await look(Vector3(top.x, ground + 0.9, top.z), 0.6, 0.35)
	var up := Basis(Vector3.RIGHT, -out, Vector3.UP)      # climbing: its head up, its back away from the pump
	up.x = up.y.cross(up.z).normalized()
	var flat := Basis(Vector3.UP, atan2(out.x, out.z))
	var down := Basis(Vector3.RIGHT, out, Vector3.DOWN)
	down.x = down.y.cross(down.z).normalized()
	var n := _make(Transform3D(up, Vector3(back.x, ground + 0.45, back.z)))
	var size := n.global_basis.get_scale()
	VeilCreatureLook.skitter_anim(n, "scuttle", 2.0)
	# up the back of it: scratching, metal ticking, and then legs over the edge
	var a := n.global_position
	var b := Vector3(back.x, top.y - 0.12, back.z)
	look(top + Vector3(0, 0.05, 0), 0.7, 0.0)
	var t := 0.0
	var tick := 0.0
	while t < 1.25:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		tick -= dt
		n.global_transform = Transform3D(up.scaled(size), a.lerp(b, smoothstep(0.0, 1.0, t / 1.25)))
		if tick <= 0.0:
			tick = randf_range(0.12, 0.24)
			VeilCarSounds.play("tick", n.global_position, -2.0, randf_range(0.7, 1.4))
	VeilCreatureLook.skitter_anim(n, "idle")
	await _t(0.55)                                                                   # nothing
	# over the top, and there is its face
	Sfx.jumpscare("skitter")
	_lamp((player.camera as Camera3D).global_position + Vector3(0, 0.1, 0), 2.0)
	look(func() -> Vector3: return n.global_position + n.global_basis.z.normalized() * 0.3 if is_instance_valid(n) else Vector3.INF, 0.1, 2.4)
	VeilCreatureLook.skitter_anim(n, "attack")
	var over := flat * Basis(Vector3.RIGHT, 0.32)
	var c := top + out * (half.x * 0.2) - Vector3(0, 0.08, 0)
	await _crawl_to(n, up, over, b, c, size, 0.22)
	world._shake(player.camera, 0.5, 0.06)
	report["pump_deg"] = deg_to(n.global_position)
	await _t(0.75)
	Sfx.bank_at("sk_fury", n.global_position, 4.0, 6.0)
	# head first down the near side, along its corner, and off
	VeilCreatureLook.skitter_anim(n, "scuttle", 6.0)
	var side := Vector3(0, 0, signf((way[0] as Vector3).z - top.z) * (half.y - 0.12))
	var d := Vector3(top.x, top.y - 0.35, top.z) + out * (half.x + 0.1) + side
	var e := Vector3(d.x, ground + 0.55, d.z)
	await _crawl_to(n, over, down, c, d, size, 0.2)
	await _crawl_to(n, down, down, d, e, size, 0.26)
	var foot := _floor(Vector3(d.x + out.x * 0.35, ground + 0.3, d.z))
	await _crawl_to(n, down, flat, e, foot, size, 0.14)
	_run_off(n, way, 7.5)
	await _t(1.8)


## From one hold to the next.
func _crawl_to(n: Node3D, from: Basis, to: Basis, a: Vector3, b: Vector3, size: Vector3, secs: float) -> void:
	var qa := from.get_rotation_quaternion()
	var qb := to.get_rotation_quaternion()
	var t := 0.0
	while t < secs and is_instance_valid(n):
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / secs, 0.0, 1.0)
		n.global_transform = Transform3D(Basis(qa.slerp(qb, k)).scaled(size), a.lerp(b, k))
