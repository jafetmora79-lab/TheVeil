extends Node
## THE VEIL - the Skitter on the roof of the house behind the supermarket (HOUSE_03): once, any time after the mist has come, whenever the player walks past its front.
##   The street goes quiet; something is going over the shingles. The eyes find the ridge, and it comes over it: slowly, foot by foot, down to the edge. It stops, and the head tips over. It rears up and
##   screeches at them; it is off the roof, over the ground and on their chest (moments.gd::on_you: clicked off; too slow = it bites). Flung on to its back it thrashes, throws itself over, rears once more and
##   screeches, and is gone round the house over the fences.
## Its feet are on what is drawn (roof, ground) in every frame; rearing, the tipped head and the thrashing are posed here on top of its own clips (`_pose`).      Test: game/tests/roof_skitter_handoff_test.gd
const GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const HOUSE_ID := "HOUSE_03"
const SEEN := "egg_roof_skitter_seen"
const RUSH := 10.5                       ## m/s over the ground at the player
const FLEE := 9.5
const LEAP_FROM := 3.4
const VIS_LAYER := 1 << 19               ## the house as it is DRAWN, for the feet (its collision is a plain block that stands above the roof)
var world: Node
var house: Node3D
var creature: Node3D
var mo: Node
var running := false
var report := {}
var feet_y := 0.0
var saved_position := Vector3.ZERO
var grounded := false
var on_roof := false
var _vis_bodies: Array = []
var _skel: Skeleton3D
var _g: RefCounted
var _feet: Array = []
var _tip_drop := 0.0
var _t := 0.0
# on top of the clips
var rear := 0.0                          ## 0 - 1: up on its hind legs, the front ones in the air
var cock := 0.0                          ## the head tipped over (radians)
var over := 0.0                          ## PI = on its back
var _fwd := Vector3.FORWARD


func setup(w: Node) -> void:
	world = w
	house = w.get_node_or_null("Residential/Houses/" + HOUSE_ID)
	process_priority = 10                # (after the clips)


func eligible() -> bool:
	if not is_instance_valid(world) or not is_instance_valid(house): return false
	var p = world.player
	# any time after the Veil has rolled in (any chapter), whenever the player walks up to that house on their own:
	# never in a story scene, a conversation, the car, another encounter or the run from the game shop
	var veil: bool = Game.has_flag("p3_mist")
	var story_run: bool = Game.has_flag("p3_fled_together") and not Game.has_flag("p3_in_market")
	return (veil and not story_run and not Game.has_flag(SEEN) and not running
		and p.visible and p.controls_enabled and p.look_enabled and p.health > 0
		and not world.in_car and not world.conversing and not world.get_tree().paused
		and not world.get("_encounter_running")
		and not (world.get("_cine") and is_instance_valid(world.get("_cine"))))


## In the passage behind the house, between its back wall and the wreck of the house behind (which begins at z 16): out of doors, never from inside that one.
func near_porch() -> bool:
	var p: Vector3 = house.to_local(world.player.global_position)
	return absf(p.x) < 8.0 and p.z > 12.6 and p.z < 15.8 and p.y < 2.0 and p.y > -1.0 and not is_finite(world.fear.ceiling_over(world.player.global_position))


func _process(delta: float) -> void:
	if running:
		_t += delta
		_pose()
	elif eligible() and near_porch():
		_encounter()


func _build_visual_roof() -> void:
	for mi in house.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null or "Furnishing" in String(mi.get_path()): continue
		var body:= StaticBody3D.new()
		body.collision_layer = VIS_LAYER
		body.collision_mask = 0
		var cs:= CollisionShape3D.new()
		cs.shape = m.create_trimesh_shape()
		body.add_child(cs)
		world.add_child(body)
		body.global_transform = (mi as MeshInstance3D).global_transform
		_vis_bodies.append(body)
	report["visual_roof_bodies"] = _vis_bodies.size()


func _measure_feet() -> void:
	var rigs:= creature.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty(): return
	_skel = rigs[0]
	_feet.clear()
	for i in _skel.get_bone_count():
		if _skel.get_bone_name(i).ends_with("_Foot"): _feet.append(i)
	# each claw tip: the lowest vertex close (horizontally) to its Foot bone, in the rest pose
	var inv:= creature.global_transform.affine_inverse()
	var verts: Array = []
	for mi in creature.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null: continue
		var xf: Transform3D = inv * (mi as MeshInstance3D).global_transform
		for si in m.get_surface_count():
			for v in m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				verts.append(xf * v)
	var drops: Array = []
	for b in _feet:
		var f: Vector3 = inv * (_skel.global_transform * _skel.get_bone_global_rest(b).origin)
		var low:= f.y
		for v in verts:
			if Vector2(v.x - f.x, v.z - f.z).length() < 0.25 and v.y < low: low = v.y
		drops.append(f.y - low)
	if not drops.is_empty():
		var sum:= 0.0
		for d in drops: sum += d
		_tip_drop = sum / drops.size()
	report["tip_drop"] = _tip_drop


func _lowest_foot() -> float:
	var low:= INF
	for b in _feet:
		low = minf(low, (_skel.global_transform * _skel.get_bone_global_pose(b).origin).y)
	return low - _tip_drop * creature.scale.y


## The body to its ground (tilted to it, the lowest claw on it), and what no clip does.
func _pose() -> void:
	if not is_instance_valid(creature) or _skel == null or not grounded:
		return
	var up := Vector3.UP
	var y := creature.global_position.y
	var mask := VIS_LAYER if on_roof else 1
	var hit := house.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(creature.global_position + Vector3.UP * 1.5, creature.global_position - Vector3.UP * 3.0, mask))
	if on_roof:
		var k := "roof_contact_frames" if not hit.is_empty() else "roof_miss_frames"
		report[k] = int(report.get(k, 0)) + 1
	if not hit.is_empty():
		up = hit.normal
		y = hit.position.y
	var f := (_fwd - up * _fwd.dot(up)).normalized()
	var b := Basis(up.cross(f).normalized(), up, f)
	b = b * Basis(Vector3.RIGHT, -0.62 * rear) * Basis(Vector3.BACK, over)
	creature.global_basis = b.scaled(creature.scale)
	if rear > 0.01:
		for i in 6:                                                   # the front pair high and wide, the next one half way; shaking with it
			var leg: String = ["Leg0_L", "Leg1_R", "Leg2_L", "Leg3_R", "Leg4_L", "Leg5_R"][i]
			var a: float = [1.05, 1.05, 0.55, 0.45, -0.25, -0.25][i] * rear
			var out: Vector3 = (_g._at(leg + "_Foot") - _g._at(leg + "_Up")) * Vector3(1, 0, 1)
			var ax := out.normalized().cross(Vector3.UP)
			_g._turn(leg + "_Up", Quaternion(ax, a + sin(_t * 31.0 + i * 1.9) * 0.05 * rear))
			if a > 0.3:
				_g._turn(leg + "_Lo", Quaternion(ax, a * 0.5 + sin(_t * 23.0 + i) * 0.06 * rear))
	if absf(cock) > 0.01 or rear > 0.01:
		_g._turn("Head", Quaternion(Vector3.BACK, cock) * Quaternion(Vector3.UP, sin(_t * 37.0) * 0.10 * rear))
	if over > 0.4:                                                    # on its back: the shell on the ground, all six going at once
		for i in 6:
			var leg: String = ["Leg0_L", "Leg1_R", "Leg2_L", "Leg3_R", "Leg4_L", "Leg5_R"][i]
			_g._turn(leg + "_Up", Quaternion(Vector3.BACK, sin(_t * 19.0 + i * 2.3) * 0.5) * Quaternion(Vector3.RIGHT, sin(_t * 23.0 + i * 1.7) * 0.5))
		creature.global_position.y = y + 0.62 * sin(over * 0.5) + 0.03 * sin(_t * 21.0)
	else:
		creature.global_position.y += y - _lowest_foot()
	report["grounded_frames"] = int(report.get("grounded_frames", 0)) + 1
	report["reared"] = maxf(float(report.get("reared", 0.0)), (_foot("Leg0_L") + _foot("Leg1_R")) * 0.5 - y) if rear > 0.9 else float(report.get("reared", 0.0))
	report["on_its_back"] = maxf(float(report.get("on_its_back", 0.0)), -creature.global_basis.y.normalized().y)


func _foot(leg: String) -> float:
	return (_skel.global_transform * (_g._at(leg + "_Foot") as Vector3)).y


func _roof_at(z: float, x := 0.0) -> Vector3:
	var at := house.to_global(Vector3(x, 0, z))
	var hit := house.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 25, at + Vector3.UP * 0.5, VIS_LAYER))
	return hit.position if not hit.is_empty() else Vector3.INF


## Is a thing the size of it at `at` out of sight from `eye`?
func _hidden(eye: Vector3, at: Vector3) -> bool:
	for o in [Vector3(0, 0.15, 0), Vector3(0, 0.95, 0), Vector3(0.7, 0.5, 0), Vector3(-0.7, 0.5, 0)]:
		if house.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + o, VIS_LAYER)).is_empty():
			return false
	return true


## Over the roof to its edge: from where it cannot be seen yet to the place above them it looks down from.
func _way_over(eye: Vector3) -> Array:
	var best: Array = []
	for x1 in [2.5, 1.0, 4.0, -1.5, 5.5, -3.5]:
		for z1 in [11.6, 11.0, 10.0, 9.0]:
			var end := _roof_at(z1, x1)
			if not end.is_finite() or _hidden(eye, end) or end.y < house.global_position.y + 2.2:
				continue
			for dir in [Vector2(0, -1), Vector2(0.6, -0.8), Vector2(-0.6, -0.8), Vector2(1, 0), Vector2(-1, 0)]:
				var way: Array = [end]
				for i in range(1, 46):
					var at := _roof_at(z1 + dir.y * i * 0.2, x1 + dir.x * i * 0.2)
					if not at.is_finite() or absf(at.y - (way[0] as Vector3).y) > 0.45:
						break
					way.push_front(at)
					if i > 7 and _hidden(eye, at):
						if best.is_empty() or absf(way.size() - 17.0) < absf(best.size() - 17.0):
							best = way
						break
			if not best.is_empty():
				return best
	return best


func _spawn(at: Vector3) -> void:
	creature = mo._make(Transform3D(Basis(), at))
	creature.name = "OptionalRoofSkitter"
	feet_y = 0.0
	_measure_feet()
	_g = GAIT.rig(_skel)


## Along `pts` at `speed` (m/s); `hop`: over whatever stands between two of them.
func _go(pts: Array, speed: float, gait: String, hop := false, each := Callable()) -> void:
	VeilCreatureLook.skitter_anim(creature, gait, speed)
	for q in pts:
		var from := creature.global_position
		var d: Vector3 = (q - from) * Vector3(1, 0, 1)
		if d.length() < 0.05:
			continue
		var jump := 1.5 if hop and not _open_line(from, q) else 0.0
		var secs := maxf(d.length() / speed, 0.34 if jump > 0.0 else 0.0)
		var t := 0.0
		while t < secs and is_instance_valid(creature):
			var dt := get_process_delta_time()
			t += dt
			var k := clampf(t / secs, 0.0, 1.0)
			_fwd = _fwd.slerp(d.normalized(), minf(1.0, dt * 14.0)).normalized() if _fwd.dot(d.normalized()) > -0.98 else d.normalized()
			grounded = jump == 0.0
			var at := from.lerp(q, k)
			creature.global_position = Vector3(at.x, (creature.global_position.y if grounded else at.y + sin(k * PI) * jump), at.z)
			if not grounded:
				creature.global_basis = Basis(Vector3.UP, atan2(_fwd.x, _fwd.z)).scaled(creature.scale)
			if each.is_valid():
				each.call(dt)
			await Game.clock.frame
	grounded = true


func _secs(s: float, each := Callable()) -> void:
	var t := 0.0
	while t < s:
		var dt := get_process_delta_time()
		t += dt
		if each.is_valid():
			each.call(clampf(t / s, 0.0, 1.0))
		await Game.clock.frame


func _middle() -> Vector3:
	return _skel.global_transform * (_g._at("Head") as Vector3) if is_instance_valid(creature) else Vector3.INF


## Up on its hind legs, and it screeches at them.
func _screech(secs: float, db: float) -> void:
	Sfx.bank_at("ss_prepare", _middle(), db - 4.0, 8.0)
	await _secs(0.26, func(k): rear = -0.22 * sin(k * PI))            # it ducks first
	Sfx.bank_at("sk_fury", _middle(), db, 11.0)
	world._shake(world.player.camera, secs * 0.8, 0.018)
	await _secs(0.16, func(k): rear = smoothstep(0.0, 1.0, k))
	await _secs(secs)
	report["screech_deg"] = mo.deg_to(_middle())
	await _secs(0.14, func(k): rear = 1.0 - smoothstep(0.0, 1.0, k))
	rear = 0.0


func _encounter() -> void:
	running = true
	Game.set_flag(SEEN)
	var p = world.player
	var cam: Camera3D = p.camera
	var fov := cam.fov
	saved_position = p.global_position
	mo = VeilMoments.of(world)
	mo.hold(true)
	Sfx.hush(9.0)
	_build_visual_roof()
	await Game.clock.tick
	await Game.clock.tick
	var way := _way_over(cam.global_position)
	report["way_m"] = way.size() * 0.2
	if way.is_empty():                                                # (nowhere on that roof it could come from: another time)
		_cleanup()
		Game.flags.erase(SEEN)
		await get_tree().create_timer(20.0, false).timeout
		running = false
		return
	on_roof = true
	_fwd = (((way[-1] as Vector3) - (way[0] as Vector3)) * Vector3(1, 0, 1)).normalized()
	_spawn(way[0])
	grounded = true
	report["unseen_at_first"] = _hidden(cam.global_position, way[0]) or not cam.is_position_in_frustum(way[0])
	VeilCreatureLook.close_up(creature, cam.global_position, 0.18)
	var steps := AudioStreamPlayer3D.new()
	steps.stream = Sfx.bank("sk_roof_loop")
	steps.unit_size = 9.0
	steps.volume_db = -3.0
	creature.add_child(steps)
	steps.play()
	# the eyes go to where it is heard, and it comes over
	var ridge: Vector3 = way[mini(6, way.size() - 1)]
	mo.look(ridge + Vector3(0, 0.4, 0), 0.9)
	await _go(way.slice(1, 7), 0.9, "crawl")
	var lens := func(dt: float):
		cam.fov = lerpf(cam.fov, 46.0, minf(1.0, dt * 1.3))
		_eyes(p, cam, minf(1.0, dt * 5.0))
	await _go(way.slice(7), 1.5, "crawl", false, lens)
	steps.stop()
	# it has seen them
	VeilCreatureLook.skitter_anim(creature, "idle")
	var to: Vector3 = ((saved_position - creature.global_position) * Vector3(1, 0, 1)).normalized()
	var f0 := _fwd
	await _secs(0.35, func(k):
		_fwd = f0.slerp(to, k).normalized()
		_eyes(p, cam, 0.2))
	Sfx.bank_at("sk_stalk", _middle(), 0.0, 8.0)
	await _secs(0.22, func(k): cock = 0.75 * smoothstep(0.0, 1.0, k))
	await _secs(0.75, func(_k): _eyes(p, cam, 0.2))
	report["seen_deg"] = mo.deg_to(_middle())
	report["head_tipped"] = cock
	await _secs(0.08, func(k): cock = 0.75 * (1.0 - k))
	cock = 0.0
	await _screech(0.75, 5.0)
	# off the roof
	var edge := creature.global_position
	var flat: Vector3 = (saved_position - edge) * Vector3(1, 0, 1)
	var foot := _ground(edge + to * 2.6)
	var stop := _ground(saved_position - to * LEAP_FROM)
	var open := flat.length() > LEAP_FROM + 3.0 and _clear_run(foot, stop)
	report["open_yard"] = open
	on_roof = false
	grounded = false
	Sfx.bank_at("ss_rush", edge, 2.0, 8.0)
	VeilCreatureLook.skitter_anim(creature, "attack", 0.0, 0.06)
	var near := foot if open else _ground(saved_position - to * 2.6) + Vector3(0, 1.0, 0)
	var to1 := to
	if not open and not _open_line(saved_position, _ground(saved_position - to * 2.6)):      # (a fence between them: over it, and down in the passage beside them)
		var b := _beside()
		if b.is_finite():
			near = b + Vector3(0, 1.0, 0)
			to1 = ((saved_position - b) * Vector3(1, 0, 1)).normalized()
	var secs := 0.34 if open else clampf(edge.distance_to(near) / 15.0, 0.35, 0.6)
	await _secs(secs, func(k):
		creature.global_position = edge.lerp(near, k) + Vector3.UP * sin(k * PI) * (0.7 if open else 1.3)
		creature.global_basis = Basis(Vector3.UP, lerp_angle(atan2(to.x, to.z), atan2(to1.x, to1.z), k)) * Basis(Vector3.RIGHT, 0.5 * sin(k * PI) - 0.25)
		cam.fov = lerpf(46.0, fov, k)
		_eyes(p, cam, 0.35))
	cam.fov = fov
	if open:
		Sfx.bank_at("ss_ground", foot, -2.0, 6.0)
		_fwd = to
		grounded = true
		await _go([stop], RUSH, "scuttle", false, func(_dt): _eyes(p, cam, 0.35))
		report["rush_m"] = foot.distance_to(stop)
	grounded = false
	report["nearest_before_leap"] = ((creature.global_position - saved_position) * Vector3(1, 0, 1)).length()
	report["fence_between"] = not _open_line(saved_position, _ground(creature.global_position))
	Sfx.jumpscare("skitter")
	var hp: float = p.health
	var off := {"gone": false}
	await mo.on_you(creature, _beside(), func(land: Vector3): _screech_off(land, off))
	report["won"] = mo.report["on_you_won"]
	report["cost"] = hp - p.health
	# the player is up again and it is still there: they watch it go
	var t := 0.0
	while not off["gone"] and t < 6.0:
		t += get_process_delta_time()
		if is_instance_valid(creature):
			_eyes(p, cam, minf(1.0, get_process_delta_time() * 9.0))
		await Game.clock.frame
	_cleanup()
	cam.fov = fov
	p.set_yaw_pitch(p.rotation.y, 0.0)
	p.velocity = Vector3.ZERO
	mo.hold(false)
	report["escaped"] = true
	running = false


## On its back, over on to its feet, once more up on its hind legs at them, and away round the house.
func _screech_off(land: Vector3, off: Dictionary) -> void:
	creature.global_position = land
	_fwd = ((saved_position - land) * Vector3(1, 0, 1)).normalized()
	over = PI
	VeilCreatureLook.skitter_anim(creature, "idle", 0.0, 0.05)
	grounded = true
	Sfx.bank_at("sk_injured", land + Vector3(0, 0.4, 0), 2.0, 7.0)
	await _secs(1.15)
	Sfx.bank_at("ss_ground", land, -3.0, 6.0)
	await _secs(0.24, func(k): over = PI * (1.0 - smoothstep(0.0, 1.0, k)))
	over = 0.0
	await _secs(0.95)                                                 # (the player is getting up)
	await _screech(0.9, 6.0)
	report["faces_them"] = _fwd.dot(((saved_position - creature.global_position) * Vector3(1, 0, 1)).normalized())
	var route := _zigzag_home(_ground(land))
	report["clear_way"] = not route.is_empty()
	if route.is_empty():
		route = _direct_home(_ground(land))
	Sfx.bank_at("ss_retreat", land, 3.0, 9.0)
	var eye: Camera3D = world.player.camera
	var run := {"t": 0.0}
	await _go(route, FLEE, "scuttle", true, func(dt: float):
		run["t"] += dt
		if run["t"] > 1.6:
			off["gone"] = true)                                      # (they need not stand there till it is round the corner)
	report["hidden_at_end"] = not is_instance_valid(creature) or not house.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, creature.global_position + Vector3.UP * 0.4, 1)).is_empty()
	off["gone"] = true
	if is_instance_valid(creature):
		VeilCreatureLook.leave(creature)
	creature = null


## Where it is flung: along the passage, not through a wall.
func _beside() -> Vector3:
	var ax := (house.global_basis.x * Vector3(1, 0, 1)).normalized()
	for d in [2.3, 1.9]:
		for s in [-1.0, 1.0]:                                          # (to its way home first)
			var at := _ground(saved_position + ax * float(d) * s)
			if absf(at.y - saved_position.y) < 0.5 and _open_line(saved_position, at) and not is_finite(world.fear.ceiling_over(at + Vector3.UP)):
				return at
	return Vector3.INF


func _direct_home(start: Vector3) -> Array:
	var controls: Array = [start, _ground(house.to_global(Vector3(-8.0, 0, 15.5))), _ground(house.to_global(Vector3(-8.0, 0, -2.0))),
		_ground(house.to_global(Vector3(-3.0, 0, -2.0)))]
	var route: Array = []
	for section in range(1, controls.size()):
		var a: Vector3 = controls[section - 1]
		var b: Vector3 = controls[section]
		var steps := maxi(2, ceili(a.distance_to(b) / 1.8))
		for i in range(1, steps + 1):
			route.append(_ground(a.lerp(b, float(i) / steps)))
	return route


## Nothing solid (a fence, a wall) between two ground points, at knee and chest height.
func _open_line(a: Vector3, b: Vector3) -> bool:
	var space:= house.get_world_3d().direct_space_state
	var ex: Array = [world.player.get_rid()]
	for h in [0.4, 1.0]:
		var q:= PhysicsRayQueryParameters3D.create(Vector3(a.x, _ground(a).y + feet_y + h, a.z), Vector3(b.x, _ground(b).y + feet_y + h, b.z), 1, ex)
		if not space.intersect_ray(q).is_empty(): return false
	return true


func _zigzag_home(start: Vector3) -> Array:
	# Run around the house's left exterior, then behind its far wall. Endpoints
	# remain outside the house footprint (x -5.57..6.45, z 0..12.8).
	for flank in [-8.0,-9.0,-10.0,-7.2]:
		for front_z in [15.5,17.0,14.5,19.0]:
			for amplitude in [0.55,0.3,0.15]:
				var controls: Array = [start, _ground(house.to_global(Vector3(flank,0,front_z))),
					_ground(house.to_global(Vector3(flank,0,-2.0))), _ground(house.to_global(Vector3(-3.0,0,-2.0)))]
				var route: Array = []
				var last := start
				var clear := true
				var zig := 0
				for section in range(1,controls.size()):
					var begin: Vector3 = controls[section-1]
					var end: Vector3 = controls[section]
					var sideways := (end-begin).normalized().cross(Vector3.UP)
					var steps := maxi(2,ceili(begin.distance_to(end)/1.8))
					for i in range(1,steps+1):
						var at := begin.lerp(end,float(i)/steps)
						if i < steps: at += sideways * amplitude * (1.0 if zig%2==0 else -1.0)
						zig += 1
						at = _ground(at)
						if not _clear_run(last,at):
							clear = false
							break
						route.append(at)
						last = at
					if not clear: break
				if clear: return route
	return []


func _ground(at: Vector3) -> Vector3:
	var hit:= house.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at - Vector3.UP * 5.0, 1))
	return Vector3(at.x, float(hit.position.y) - feet_y, at.z) if not hit.is_empty() else Vector3(at.x, saved_position.y, at.z)


func _clear_run(start: Vector3, end: Vector3) -> bool:
	var query:= PhysicsShapeQueryParameters3D.new()
	var sphere:= SphereShape3D.new()
	sphere.radius = 0.95
	query.shape = sphere
	query.transform = Transform3D(Basis(), start + Vector3.UP * 1.0)
	query.motion = end - start
	query.collision_mask = 1
	var space:= house.get_world_3d().direct_space_state
	var motion:= query.motion
	query.motion = Vector3.ZERO
	if not space.intersect_shape(query, 1).is_empty(): return false
	query.motion = motion
	var result:= space.cast_motion(query)
	return result.size() == 2 and result[0] >= 0.99


func _eyes(p: Node, cam: Camera3D, rate: float) -> void:
	var m := _middle()
	if not m.is_finite():
		return
	var aim := (m - cam.global_position).normalized()
	p.set_yaw_pitch(lerp_angle(p.rotation.y, atan2(-aim.x, -aim.z), rate), lerpf(p.head.rotation.x, asin(clampf(aim.y, -1, 1)), rate))


func _cleanup() -> void:
	for b in _vis_bodies:
		if is_instance_valid(b):
			b.queue_free()
	_vis_bodies.clear()
	on_roof = false


func _exit_tree() -> void:
	_cleanup()
