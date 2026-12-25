extends Node
## The end of a run for the supermarket (Chapters 7 and 8): the way in through the front doors, and what was behind the player at the glass: seen, heard, beaten, and gone into the mist.
##   var s := load("res://game/encounters/store_run.gd").of(world)
##   var w := s.way_in(from, gy)      points from the road through the doors and in, {"pts", "door"}: "door" is the index of the doorway (the chasers stop before it)
##   await s.spiders(pack)            or   await s.hound(h)
## The player is inside, held by the caller. The doors are open when it begins. Tests: chapter7_test, mimic_test, store_run_test

const GLASS := 0.62                          ## how far before the panes a thing on them is
var world: Node
var c5: Node
var market: Node3D
var report := {"hits": 0, "seen": 0, "looks": 0, "left": 0}


static func of(w: Node) -> Node:
	var n = w.get_node_or_null("StoreRun")
	if n == null:
		n = load("res://game/encounters/store_run.gd").new()
		n.name = "StoreRun"
		w.add_child(n)
		n.world = w
		n.c5 = w.phase4.chapter5
		n.market = w.phase4.chapter5.market
	return n


func _at(x: float, z: float, y: float) -> Vector3:
	var g: Vector3 = market.to_global(Vector3(x, 0.0, z))
	return Vector3(g.x, y, g.z)


func way_in(gy: float) -> Dictionary:
	var dz: float = c5._door_spot().z
	var iy: float = market.to_global(Vector3(0, 0.04, 0)).y
	# the way through the vestibule wall is on the right; it ends where the doors can be looked at through that opening
	return {"pts": [_at(0.0, dz - 8.0, gy), _at(0.0, dz - 1.5, gy), _at(0.0, dz, iy), _at(1.1, 1.4, iy), _at(1.5, 3.0, iy), _at(1.8, 6.5, iy)], "door": 2}


func _look(p: Vector3, secs: float) -> void:
	var player: Node3D = world.player
	var y0: float = player.rotation.y
	var x0: float = player.head.rotation.x
	var t := 0.0
	while t < secs:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / secs, 1.0))
		var v: Vector3 = p - player.camera.global_position
		player.set_yaw_pitch(lerp_angle(y0, atan2(-v.x, -v.z), k), lerpf(x0, atan2(v.y, Vector2(v.x, v.z).length()), k))


## A pane that is hit: the whole front rattles.
func _hit(p: Vector3, hard: float) -> void:
	report["hits"] += 1
	report["looks"] += 1
	if VeilSceneGaze.sees(world, p):
		report["seen"] += 1
	Sfx.bank_at("ss_impact", p, 2.0 + hard * 3.0, 8.0)
	VeilCarSounds.play("thud", p, -2.0 + hard * 4.0, 0.8)
	Sfx.bank_at("ev_window", p, -2.0, 8.0)
	world._shake(world.player.camera, 0.28, 0.03 + 0.03 * hard)


func _t(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## They come out of the mist at a run, one after the other, and go UP the glass; legs on the pane, again and again; then one after the other they drop off it and scatter.
func spiders(pack: Array) -> void:
	var dz: float = c5._door_spot().z
	var spots := [0.55, 1.75, -0.35]
	var mid: Vector3 = market.to_global(Vector3(0.9, 1.15, dz))
	_look(mid, 0.45)
	c5._set_doors(false)
	var on: Array = []
	for i in pack.size():
		if is_instance_valid(pack[i]):
			on.append(pack[i])
	var left := [on.size()]
	for i in on.size():
		_one_spider(on[i], spots[i % 3], dz, i, left)
	await _t(0.75)
	VeilSceneGaze.mark(world, "spiders_on_the_glass", mid)
	var t := 0.0
	while left[0] > 0 and t < 9.0:
		await Game.clock.frame
		t += get_process_delta_time()
	await _look(market.to_global(Vector3(1.2, 1.1, dz - 6.0)), 0.5)
	await _t(0.5)


func _one_spider(sk: Node3D, x: float, dz: float, i: int, left: Array) -> void:
	var y: float = sk.global_position.y
	var foot := _at(x, dz - 1.7, y)
	var size: Vector3 = sk.global_basis.get_scale()
	var feet := AudioStreamPlayer3D.new()
	feet.stream = Sfx.bank("sk_move_loop")
	feet.unit_size = 9.0
	sk.add_child(feet)
	feet.play()
	# from outside the doors, never through the leaf that is closing
	var from: Vector3 = sk.global_position
	var fl: Vector3 = market.to_local(from)
	if fl.z > dz - 1.7:
		from = _at(fl.x, dz - 1.7, y)
	var t := 0.0
	var secs := maxf(from.distance_to(foot) / 7.5, 0.05) + i * 0.22
	VeilCreatureLook.skitter_anim(sk, "scuttle", 14.0)
	var yaw0: float = sk.global_rotation.y
	var to_glass: Vector3 = (market.global_basis.z * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(to_glass.x, to_glass.z)
	while t < secs and is_instance_valid(sk):
		await Game.clock.frame
		t += get_process_delta_time()
		var k := clampf(t / secs, 0.0, 1.0)
		sk.global_transform = Transform3D(Basis(Vector3.UP, lerp_angle(yaw0, yaw, minf(k * 2.0, 1.0))).scaled(size), sk.global_position.lerp(from.lerp(foot, k), minf(1.0, 0.25 + k)))
	# up the pane: the body stands up along it
	var hits := 3 if i == 0 else 2
	for n in hits:
		if not is_instance_valid(sk):
			break
		var up := _at(x + randf_range(-0.1, 0.1), dz - GLASS, y + 0.75 + randf_range(0.0, 0.25))
		var p0: Vector3 = sk.global_position
		var b0: Basis = sk.global_basis.orthonormalized()
		var b1 := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -1.15)
		VeilCreatureLook.skitter_anim(sk, "attack", 0.0, 0.05)
		if randf() < 0.6:
			Sfx.bank_at("ss_rush", p0 + Vector3(0, 0.6, 0), -2.0, 7.0)
		t = 0.0
		while t < 0.2 and is_instance_valid(sk):
			await Game.clock.frame
			t += get_process_delta_time()
			var k := minf(t / 0.2, 1.0)
			sk.global_transform = Transform3D(b0.slerp(b1, k).scaled(size), p0.lerp(up, k) + Vector3(0, sin(PI * k) * 0.25, 0))
		if not is_instance_valid(sk):
			break
		_hit(up + to_glass * GLASS * 0.8, 1.0 if n == 0 else 0.5)
		# it scrabbles on the pane and slides down it
		Sfx.bank_at("ss_hiss" if n % 2 == 0 else "sk_fury", up, 0.0, 7.0)
		var hold := randf_range(0.45, 0.7)
		t = 0.0
		while t < hold and is_instance_valid(sk):
			await Game.clock.frame
			t += get_process_delta_time()
			var k := t / hold
			sk.global_position = up + Vector3(randf_range(-0.015, 0.015), -0.4 * k * k, 0) - to_glass * 0.04 * k
		if n < hits - 1 and is_instance_valid(sk):
			t = 0.0
			p0 = sk.global_position
			b0 = sk.global_basis.orthonormalized()
			while t < 0.22 and is_instance_valid(sk):                     # off it, for the next
				await Game.clock.frame
				t += get_process_delta_time()
				var k := minf(t / 0.22, 1.0)
				sk.global_transform = Transform3D(b0.slerp(Basis(Vector3.UP, yaw), k).scaled(size), p0.lerp(foot, k))
	# and off: each its own way
	if is_instance_valid(sk):
		Sfx.bank_at("ss_retreat", sk.global_position, 0.0, 9.0)
		var p0: Vector3 = sk.global_position
		var b0: Basis = sk.global_basis.orthonormalized()
		var ways := [Vector3(-16.0, 0, -13.0), Vector3(15.0, 0, -15.0), Vector3(-1.5, 0, -20.0)]
		var d: Vector3 = ((market.global_basis * (ways[i % 3] as Vector3)) * Vector3(1, 0, 1)).normalized()
		var b1 := Basis(Vector3.UP, atan2(d.x, d.z))
		foot = _at(x, dz - 1.9, y)
		t = 0.0
		while t < 0.3 and is_instance_valid(sk):
			await Game.clock.frame
			t += get_process_delta_time()
			var k := minf(t / 0.3, 1.0)
			sk.global_transform = Transform3D(b0.slerp(b1, k).scaled(size), p0.lerp(foot, k) + Vector3(0, sin(PI * k) * 0.15, 0))
		_scatter(sk, d, feet)
	left[0] -= 1


## Along `d` until the mist has it.
func _scatter(sk: Node3D, d: Vector3, feet: AudioStreamPlayer3D) -> void:
	if not is_instance_valid(sk):
		return
	VeilCreatureLook.skitter_anim(sk, "scuttle", 16.0)
	var t := 0.0
	var gone := false
	while t < 7.0 and is_instance_valid(sk):
		await Game.clock.frame
		if not is_instance_valid(sk):
			return
		var dt := get_process_delta_time()
		t += dt
		sk.global_position += d * 8.5 * dt
		if not gone and (t > 3.4 or (t > 1.0 and not world.on_screen(sk.global_position))):
			gone = true
			report["left"] += 1
			VeilCreatureLook.leave(sk)
	if is_instance_valid(sk) and not gone:
		VeilCreatureLook.leave(sk)


## The Hound at the doors: twice into them, the jaws at the gap, a look through the glass; then it hears something else and is off.
func hound(h: Node3D) -> void:
	var dz: float = c5._door_spot().z
	var mid: Vector3 = market.to_global(Vector3(0.8, 1.0, dz))
	_look(mid, 0.45)
	c5._set_doors(false)
	if h == null or not is_instance_valid(h):
		await _t(0.8)
		return
	var gy: float = h.global_position.y
	var dog := VeilSiegeHound.of(world, h)
	var n := [0]
	dog.maul({"at": _at(0.8, dz - 1.05, gy), "to": mid, "from": [_at(-1.6, dz - 3.2, gy), _at(0.6, dz - 4.6, gy)], "speed": 6.6, "snaps": 1, "hit": func():
		n[0] += 1
		report["hits"] += 1
		report["looks"] += 1
		if VeilSceneGaze.sees(world, mid - Vector3(0, 0.2, 0)):
			report["seen"] += 1
		dog.snd("hs_impact", 3.0)
		VeilCarSounds.play("thud", mid, 2.0, 0.7)
		Sfx.bank_at("ev_window", mid, 0.0, 8.0)
		world._shake(world.player.camera, 0.35, 0.06)})
	var t := 0.0
	while n[0] < 2 and t < 7.0:
		await Game.clock.frame
		t += get_process_delta_time()
	VeilSceneGaze.mark(world, "hound_at_the_doors", mid - Vector3(0, 0.2, 0))
	await _t(0.7)
	dog.snd("hs_resume", 0.0)
	dog.leave([_at(5.0, dz - 7.0, gy), _at(22.0, dz - 15.0, gy), _at(46.0, dz - 17.0, gy)], 7.0)
	report["left"] += 1
	await _t(1.3)
