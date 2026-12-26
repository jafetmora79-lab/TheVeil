extends Node
class_name VeilMoments
## THE VEIL - single moments that go for the player where the story used to be only quiet (each runs once, inside a scene that is only ever played once, so none needs a flag of its own):
##   window(...)    Chapter 6: the radio in the cottage has gone dead; something slams on to the kitchen window, feels for them, and comes in through the glass
##   on_the_car(...) Chapter 8: leaning into the car for the backpack; when the head comes up, there is one on the roof, face to face
##   ceiling(...)   Chapter 11: "it's empty"; it was on the ceiling, right over the head
##   charge(n)      one that is in the open and has seen the player: it comes, and is on them
## THE OWNER'S RULE (2026-12-25): what shows itself ATTACKS. These creatures are aggressive through and through: none of them turns up within reach of the player and then runs off. All of these end in `on_you`
## (clicked off; it dies where it is flung). What only passes stays far off, or behind a wall that holds.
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
		VeilCreatureLook.leave(n)


# ------------------------------------------------------------------ Chapter 6: the kitchen window
## How it hangs on a pane: belly to the glass, head up, legs round it. glass: the middle of the pane; out: away from the room.
func at_pane(glass: Vector3, out: Vector3) -> Transform3D:
	var up := Vector3.UP
	var b := Basis(out.cross(up).normalized(), out, up).orthonormalized()
	return Transform3D(Basis(b.y.cross(b.z), b.y, b.z), glass + out * 0.05 - up * 0.2)


## `n` hits the pane (from wherever it is), in `secs`.
func slam(n: Node3D, glass: Vector3, out: Vector3, secs := 0.09) -> void:
	var stand := at_pane(glass, out)
	VeilCreatureLook.skitter_anim(n, "attack")
	var from := n.global_transform
	var t := 0.0
	while t < secs:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / secs, 0.0, 1.0)
		n.global_transform = Transform3D(from.basis.orthonormalized().slerp(stand.basis.orthonormalized(), k).scaled(from.basis.get_scale()), from.origin.lerp(stand.origin, k))
	Sfx.jumpscare("skitter")
	VeilCarSounds.play("glass", glass, 0.0)
	Sfx.play("impact", glass, 6.0)
	_lamp(glass - out * 0.7)
	report["deg"] = deg_to(glass)
	world._shake(player.camera, 0.7, 0.05)


## roof: points the steps of the others go over, afterwards; broken: called as the pane goes.
func window(glass: Vector3, out: Vector3, roof: Array, broken := Callable()) -> void:
	report["window"] += 1
	Sfx.hush(7.0)
	await look(glass - Vector3(0, 0.25, 0), 1.6)                                     # the eyes go to the only light there is
	await _t(1.5)
	var stand := at_pane(glass, out)
	var n := _make(stand.translated(Vector3.DOWN * 2.6 + out * 1.2))                 # below the sill, outside
	await slam(n, glass, out)
	await _t(0.6)
	VeilCreatureLook.skitter_anim(n, "crawl", 1.0)                                   # it feels over the pane: there is somebody in there
	Sfx.bank_at("sk_stalk", glass, 2.0, 6.0)
	await _t(1.1)
	# it draws back, and it comes in
	var t := 0.0
	while t < 0.2:
		await Game.clock.frame
		t += get_process_delta_time()
		n.global_position = stand.origin + out * 0.55 * smoothstep(0.0, 0.2, t)
	if broken.is_valid():
		broken.call()
	Sfx.jumpscare("skitter")
	VeilCarSounds.play("glass", glass, 5.0)
	Sfx.bank_at("sk_fury", glass, 4.0, 6.0)
	await on_you(n)
	# and it was not alone
	for i in roof.size():
		Sfx.bank_at("ev_roof", roof[i], 2.0 - i * 0.6, 7.0)
		look(roof[i], 0.45)
		await _t(0.5)
	await _t(0.6)


## The glass near `at` out of a house's windows, for good (the house keeps its frames).
static func break_pane(house: Node, at: Vector3, r := 0.8, what := "*_Exterior") -> int:
	var cut := 0
	for m in house.find_children(what, "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var src := mi.mesh as ArrayMesh
		if src == null:
			continue
		var hit := false
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var mat := src.surface_get_material(s)
			var shown := mi.get_active_material(s)
			if shown != null and (shown.resource_name + shown.resource_path).contains("WindowGlass") and arr[Mesh.ARRAY_INDEX] != null:
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var keep := PackedInt32Array()
				for i in range(0, ix.size(), 3):
					if (mi.global_transform * ((v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0)).distance_to(at) < r:
						cut += 1
						hit = true
					else:
						keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
				if keep.is_empty():
					continue
				arr[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr)
			out.surface_set_material(out.get_surface_count() - 1, mat)
		if hit and mi.get_surface_override_material_count() == out.get_surface_count():
			var over: Array = range(out.get_surface_count()).map(func(i): return mi.get_surface_override_material(i))
			mi.mesh = out
			for i in over.size():
				mi.set_surface_override_material(i, over[i])
		elif hit:
			mi.mesh = out
	return cut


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
	# and on them: down on the road with it on top, clicked off
	await on_you(n)


# ------------------------------------------------------------------ Chapter 11: the ceiling of the empty house
## ceil_y: the height of the ceiling; lie: where it ends up (INF: wherever there is room). It hangs right behind the head: something shifts up there, the eyes go round and up to it, and as they get there it lets go.
func ceiling(ceil_y: float, lie := Vector3.INF) -> void:
	report["ceiling"] += 1
	Sfx.hush(5.0)
	await _t(0.9)
	var cam: Camera3D = player.camera
	var back := (cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.7, -1.7]:                                  # (where there is room for its legs)
		var e := back.rotated(Vector3.UP, a)
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + e * 1.9, 1, [player.get_rid()])).is_empty():
			back = e
			break
	var above := Vector3(player.global_position.x, ceil_y, player.global_position.z) + back * 0.95
	var n := _make(Transform3D(Basis(Vector3.UP, atan2(-back.x, -back.z)) * Basis(Vector3.BACK, PI), above))
	report["ceiling_unseen"] = not cam.is_position_in_frustum(above - Vector3(0, 0.4, 0))
	VeilCreatureLook.skitter_anim(n, "crawl", 0.6)
	Sfx.bank_at("sk_stalk", above, 0.0, 4.0)                                         # over the head
	await _t(0.35)
	await look(above - Vector3(0, 0.4, 0), 0.42)
	report["deg"] = deg_to(above - Vector3(0, 0.4, 0))
	Sfx.jumpscare("skitter")
	await on_you(n, lie)


# ------------------------------------------------------------------ out in the open: it has seen them, and it comes
## `n` stands or runs somewhere in sight with a clear way to the player: straight at them, and on them.
func charge(n: Node3D, speed := 8.5, lie := Vector3.INF) -> void:
	report["charge"] = int(report.get("charge", 0)) + 1
	var there := {"no": false}
	look(func() -> Vector3: return n.global_position + Vector3(0, 0.45, 0) if is_instance_valid(n) and not there["no"] else Vector3.INF, 0.35, 6.0)
	Sfx.bank_at("sk_fury", n.global_position + Vector3(0, 0.5, 0), 4.0, 9.0)
	VeilCreatureLook.skitter_anim(n, "scuttle", speed)
	var t := 0.0
	while t < 5.0:
		var d: Vector3 = (player.global_position - n.global_position) * Vector3(1, 0, 1)
		if d.length() < 2.7:
			break
		var dt := get_process_delta_time()
		t += dt
		var p := n.global_position + d.normalized() * minf(speed * dt, d.length() - 2.6)
		p.y = lerpf(n.global_position.y, _floor(p).y, 0.35)
		n.global_position = p
		n.global_basis = Basis(Vector3.UP, lerp_angle(n.global_rotation.y, atan2(d.x, d.z), 0.35)).scaled(n.global_basis.get_scale())
		await Game.clock.frame
	there["no"] = true
	report["deg"] = deg_to(n.global_position + Vector3(0, 0.45, 0))
	Sfx.jumpscare("skitter")
	await on_you(n, lie)


## Where it can be flung to: clear floor two or three steps off, as near to the way `d` as there is room.
func _land(d: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	for m in [2.6, 2.1, 1.6]:
		for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, 2.8]:
			var at := _floor(player.global_position + d.rotated(Vector3.UP, a) * m)
			if absf(at.y - player.global_position.y) > 0.5:
				continue
			var up := Vector3(0, 0.7, 0)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.9, 0), at + up, 1, [player.get_rid()])).is_empty():
				continue
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = at + up
			q.collision_mask = 1
			q.exclude = [player.get_rid()]
			if space.intersect_shape(q, 1).is_empty():
				return at
	return _floor(player.global_position + d * 1.2)


## It is dead, and lies there until nobody is looking any more.
func _dead(n: Node3D) -> void:
	n.name = "MomentSkitterDead"
	VeilCreatureLook.skitter_anim(n, "death", 0.0, 0.08)
	while is_instance_valid(n) and n.is_inside_tree():
		await _t(0.5)
		if not is_instance_valid(n) or not is_inside_tree():
			return
		var c := get_viewport().get_camera_3d()
		if c == null:
			continue
		var v := n.global_position - c.global_position
		if world.screen_dark() or (v.length() > 9.0 and v.normalized().dot(-c.global_basis.z) < 0.1):
			n.queue_free()
			return
		if v.length() > 34.0:
			VeilCreatureLook.leave(n)
			return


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
		VeilCreatureLook.close_up(n, cam.global_position, k)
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


# ------------------------------------------------------------------ the gas station: the pump was too loud
static var auto_on_you := ""                 ## (tests) "good" clicks it off, "bad" does not


## It comes from where the player is not looking: made behind their back, already in the air, it hits them as the view is torn round. On the ground with it on top: click it off. Too slow: it bites, and it does not
## let go (a second go, easier); it costs health, never the life. Then it is flung off and dies where it lands: it never just leaves. The caller has the hold. `sk`: one that is already there and looked at (the roof
## of the car): it jumps from where it is. `lie`: where it ends up (INF: wherever there is room).
## `then`: what it does where it lands (land) in place of dying there (roof_skitter.gd).
func on_you(sk: Node3D = null, lie := Vector3.INF, then := Callable()) -> void:
	report["on_you"] = int(report.get("on_you", 0)) + 1
	var cam: Camera3D = player.camera
	var eye0 := cam.global_position
	var ahead := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var open := func(dir: Vector3, m: float) -> bool:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(eye0 - Vector3(0, 0.8, 0), eye0 - Vector3(0, 0.8, 0) + dir * m, 1, [player.get_rid()])).is_empty()
	var d := -ahead
	for k in [0.0, 0.35, -0.35, 0.7, -0.7, 1.0, -1.0]:
		if open.call((-ahead).rotated(Vector3.UP, k), 3.2):
			d = (-ahead).rotated(Vector3.UP, k)
			break
	if sk != null:
		d = ((sk.global_position - eye0) * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(-d.x, -d.z)
	if sk == null:
		Sfx.hush(4.0)
		Sfx.bank_at("sk_stalk", eye0 + d * 5.0 + Vector3(0, 1.6, 0), 0.0, 5.0)
		await _t(0.5)
	var born := eye0 + d * 4.2 + Vector3(0, 0.7, 0)
	var n := sk if sk != null else _make(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), born))
	report["on_you_unseen"] = not cam.is_position_in_frustum(born) and rad_to_deg(ahead.angle_to(d)) > 100.0
	var size := n.global_basis.get_scale()
	var from := n.global_transform
	var ap := VeilCreatureLook.skitter_anim(n, "attack", 0.0, 0.05) as AnimationPlayer
	var clip := ap.get_animation(ap.current_animation) if ap and ap.current_animation != "" else null
	var loop0 := clip.loop_mode if clip else Animation.LOOP_NONE
	if clip:
		clip.loop_mode = Animation.LOOP_LINEAR
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	if sk == null:
		Sfx.jumpscare("skitter")
	else:
		Sfx.bank_at("ss_rush", n.global_position, 3.0, 6.0)
	VeilYells.player("fear", -1.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.86, 0.9, 1.0)
	lamp.light_energy = 1.8
	lamp.omni_range = 4.5
	world.add_child(lamp)
	var res := {"over": false, "won": false}
	var begun := false
	var yaw0: float = player.rotation.y
	var pitch0: float = player.head.rotation.x
	var t := 0.0
	var jolt := 0.0
	var bitten := false
	while true:
		if res["over"]:
			if res["won"] or bitten:
				break
			bitten = true                                                             # it has its teeth in, and hangs on
			player.hurt_in_scene(20.0 * (VeilTrips.bite() if world.get("trips") and world.trips.running() else 1.0), n.global_position)
			player.velocity = Vector3.ZERO                                          # (it holds them down: no shove)
			Sfx.play("hurt", player.global_position, 3.0)
			world._shake(cam, 0.4, 0.06)
			res["over"] = false
			_click(sg, res, 0.13)
		var k := smoothstep(0.0, 1.0, minf(t / 0.3, 1.0))
		var prog: float = sg.rescue_progress() if begun else 0.0
		player.set_yaw_pitch(lerp_angle(yaw0, yaw, smoothstep(0.0, 1.0, minf(t / 0.16, 1.0))) + sin(t * 7.3) * 0.035 * k, lerpf(pitch0, 1.0 + sin(t * 9.1) * 0.03, smoothstep(0.15, 0.55, t)))
		cam.v_offset = -1.0 * smoothstep(0.12, 0.55, t)
		cam.rotation.z = sin(t * 5.7) * 0.05 * k
		if jolt <= 0.0:
			jolt = randf_range(0.45, 0.85)
			world._shake(cam, 0.22, 0.03)
		var bite := maxf(0.0, 1.0 - absf(jolt - 0.2) * 7.0)
		var eye := cam.global_position + cam.global_basis.orthonormalized().y * cam.v_offset
		var back := smoothstep(0.15, 0.55, t)                                       # the hold tips back round the eyes as they go down
		var tip := Basis(d.cross(Vector3.UP).normalized(), 1.18 * back)
		var off := d * (0.42 + 0.3 * prog - 0.12 * bite) + Vector3(randf_range(-0.012, 0.012), -0.5 + randf_range(-0.012, 0.012), 0)
		var pose := tip * Basis.from_euler(Vector3(-1.05, yaw, sin(t * 23.0) * 0.12))
		n.global_transform = Transform3D(from.basis.orthonormalized().slerp(pose, k).scaled(size), from.origin.lerp(eye + tip * off, k) + Vector3(0, sin(PI * k) * 0.2, 0))
		lamp.global_position = eye - d * 0.25 + Vector3(0, 0.35, 0)
		VeilCreatureLook.close_up(n, eye, k)
		if not begun and t >= 0.3:                                                    # it has hold of them
			begun = true
			Sfx.bank_at("ss_impact", player.global_position + Vector3(0, 1, 0), 5.0, 6.0)
			report["on_you_deg"] = 180.0
			_click(sg, res)
		if begun:
			report["on_you_deg"] = minf(report["on_you_deg"], rad_to_deg((-cam.global_basis.z).angle_to(n.global_position + n.global_basis.y.normalized() * 0.4 - eye)))
		if begun and auto_on_you == "good":
			sg._prog = minf(sg._prog + 0.4 * get_process_delta_time(), 1.0)
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		jolt -= dt
	if clip:
		clip.loop_mode = loop0
	report["on_you_won"] = not bitten
	if not res["won"]:
		player.hurt_in_scene(10.0, n.global_position)
		player.velocity = Vector3.ZERO
		Sfx.play("hurt", player.global_position, 3.0)
		world._shake(cam, 0.4, 0.06)
	Sfx.bank_at("ss_thrown", n.global_position, 4.0, 6.0)
	var b0 := n.global_transform
	var land := _land(d.rotated(Vector3.UP, 1.75) if sk != null else d)               # (what it came from may stand there: off to the side)
	var gap: float = ((lie - player.global_position) * Vector3(1, 0, 1)).length() if lie.is_finite() else 0.0
	if gap > 1.3 and gap < 4.5:
		land = _floor(lie)
	d = ((land - player.global_position) * Vector3(1, 0, 1)).normalized()
	look(func() -> Vector3: return n.global_position + Vector3(0, 0.3, 0) if is_instance_valid(n) else Vector3.INF, 0.3, 0.85)
	var b1 := Basis(Vector3.UP, atan2(-d.x, -d.z)).scaled(size)
	t = 0.0
	while t < 0.36:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.36, 1.0)
		n.global_transform = Transform3D(b0.basis.orthonormalized().slerp(b1.orthonormalized(), k).scaled(size), b0.origin.lerp(land, k) + Vector3(0, sin(PI * k) * 0.5, 0))
		VeilCreatureLook.close_up(n, cam.global_position, 1.0 - 0.75 * k)
	Sfx.bank_at("ss_ground", land, 4.0, 6.0)
	Sfx.play("impact", land, 2.0)
	report["lies_at"] = land
	if then.is_valid():
		then.call(land)
	else:
		Sfx.bank_at("sk_fury", land + Vector3(0, 0.6, 0), 2.0, 6.0)
		_dead(n)
	await _t(0.85)
	var lt := lamp.create_tween()
	lt.tween_property(lamp, "light_energy", 0.0, 1.0)
	lt.tween_callback(lamp.queue_free)
	# up off the ground, the view level
	var v0 := cam.v_offset
	var z0 := cam.rotation.z
	var p0: float = player.head.rotation.x
	t = 0.0
	while t < 1.1:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / 1.1, 1.0))
		cam.v_offset = lerpf(v0, 0.0, k)
		cam.rotation.z = lerpf(z0, 0.0, k)
		player.set_yaw_pitch(player.rotation.y, lerpf(p0, 0.0, k))
	cam.v_offset = 0.0
	cam.rotation.z = 0.0


func _click(sg: Node, res: Dictionary, per_click := 0.085) -> void:
	res["won"] = await sg.rescue("IT'S ON YOU!  GET IT OFF!", "LEFT CLICK, AGAIN AND AGAIN", 6.0, "sp_on_you", per_click)
	res["over"] = true
