extends Node
## THE VEIL - from cover to cover, bent double, past something big that listens (Chapter 14, the yard with the Shellcrawler). It walks up and down on its side of the yard; the player and the companion crouch
## behind a wreck, look over it, and go when it looks away: a ring closes on a circle (timing_ring.gd), one press at the right moment is a quiet dash to the next cover. A press too early or too late: it has
## heard something, swings round and comes, and they lie still until it loses interest. That is forgiven once; the second time it has them, and they begin again at the first cover, hurt.
##   var r: Dictionary = await run(world, {"beast": Node3D, "covers": [world points], "via": [a point on the way to each cover, and to `last`], "hide": [what to look past, one a cover], "last": world point, "lane": [a, b], "companion": NpcAnimator, "play": Callable(clip),
##   "first": the way to the first cover, "enter": where it comes out along (it waits out of sight until they are down), "out": Callable() as it comes into view, "entered": Callable() once it is out, "late": true = one mistake is used up already})
const FORGIVEN := 1
const EYES := 0.72                     ## how much lower than standing, down behind it
const OVER := 0.46                     ## and to look over it: still on their haunches (they used to stand up to look)
## The beast's body: it goes no nearer to anything solid than this. SOLID_LAYER: what it alone runs into (the wrecks with their doors open: chapter13.gd puts a box round each).
const GIRTH := 1.35
const SOLID_LAYER := 1024
var world: Node
var player: Node3D
var report := {"legs": 0, "misses": 0, "caught": 0, "max_step": 0.0}
var _o := {}
var _beast: Node3D
var _side := 0.0                       ## where it is on its lane, 0..1
var _dir := 1.0
var _mode := "pace"
var _t := 0.0
var _peek := 0.0
var _low := false                      ## (the view comes down from standing as this begins, and stays down)
var _own := true                       ## this script holds the view (not while they move)
var _was := Vector3.INF
var _way: Array = []                   ## (coming out) the points still ahead of it


func run(w: Node, o: Dictionary) -> Dictionary:
	world = w
	player = w.player
	_o = o
	_beast = o["beast"]
	var covers: Array = o["covers"]
	var an: NpcAnimator = o["companion"]
	player.controls_enabled = false
	an.crouch = 1.0
	an.free_walk = true
	_low = true
	var i := 0
	var misses := 0
	var coming: Array = o.get("enter", [])
	if not coming.is_empty():
		_mode = "wait"
	if o.get("late", false):
		misses = FORGIVEN
	await _go(o.get("first", [o["via"][0], covers[0]]), an, 4.2 if o.get("late", false) else 3.0)
	if not coming.is_empty():
		await _enter(coming)
	if o.has("entered"):
		(o["entered"] as Callable).call()
	if o.get("late", false):
		world.hud.location_caption("TOO SLOW.  ONE SOUND AND IT HAS YOU.", 2.6)
	while i < covers.size() and player.health > 0.0:
		# behind it: down, a breath, then the head comes up over the edge
		_own = true
		_mode = "pace"
		await _wait(0.5)
		_peek = 1.0
		await _wait(randf_range(0.8, 1.5))
		# it stops and looks at them; and turns away: that is the moment
		_mode = "look"
		Sfx.bank_at("cr_threat", _beast.global_position + Vector3(0, 1.0, 0), -2.0, 8.0)
		await _wait(randf_range(0.7, 1.4))
		_mode = "away"
		await _wait(0.25)
		var last: bool = i == covers.size() - 1
		var ok: bool = await VeilTimingRing.ask(world, "NOW - THE DOOR!" if last else "NOW - TO THE NEXT COVER!", maxf(1.75 - 0.12 * i, 1.3), maxf(0.36 - 0.025 * i, 0.27))
		if ok:
			report["legs"] += 1
			_peek = 0.0
			await _go([o["via"][i + 1], o["last"] if last else covers[i + 1]], an, 3.6)
			i += 1
			continue
		misses += 1
		report["misses"] += 1
		_peek = 0.0
		if misses <= FORGIVEN:
			await _nearly()
			world.hud.location_caption("IT HEARD YOU.  ONCE MORE AND IT HAS YOU.", 2.6)
			continue
		await _caught()
		if player.health <= 0.0:
			break
		misses = 0
		i = 0
		await world.hud.fade_to(1.0, 0.25)
		player.global_position = covers[0]
		an.root.global_position = _beside(covers[0])
		_side = 0.5
		_beast.global_position = _lane()
		_was = Vector3.INF
		_mode = "pace"
		await get_tree().create_timer(0.6, false).timeout
		await world.hud.fade_to(0.0, 0.6)
	_own = false
	_mode = "done"
	an.free_walk = false                                    # (they are still down: `stand` once nobody sees it)
	if player.health <= 0.0:
		stand(player, an)
	report["died"] = player.health <= 0.0
	return report


## On their feet again, both.
static func stand(p: Node3D, an: NpcAnimator) -> void:
	an.crouch = 0.0
	p.camera.v_offset = 0.0


## How far it gets from `at` toward `to` before something solid is in its way.
func _free_to(at: Vector3, to: Vector3) -> Vector3:
	var d := (to - at) * Vector3(1, 0, 1)
	if d.length() < 0.01:
		return at
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = GIRTH
	q.shape = s
	q.collision_mask = 1 | SOLID_LAYER
	q.exclude = [player.get_rid()]
	q.transform = Transform3D(Basis(), at + Vector3(0, GIRTH + 0.12, 0))
	q.motion = d
	return at + d * maxf(player.get_world_3d().direct_space_state.cast_motion(q)[0] - 0.02, 0.0)


func _lane() -> Vector3:
	return (_o["lane"][0] as Vector3).lerp(_o["lane"][1], _side)


func _beside(p: Vector3) -> Vector3:
	return p + (_o["shift"] as Vector3)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## Bent low, both of them, along the ground to the next cover.
func _go(pts: Array, an: NpcAnimator, speed: float) -> void:
	_own = false
	var par := an.root.get_parent_node_3d()
	var q := pts.slice(0, -1) + [_beside(pts[-1])]          # (the companion a step behind, on the same way)
	an.walk_to(q.map(func(p): return par.to_local(p)) if par else q, speed * 0.94)
	await VeilSceneWalk.lead(world, pts, Vector3.INF, speed, EYES)
	player.set_physics_process(false)                       # (it stays down: the walk gave the body back)
	an.face_towards(_beast.global_position)
	_own = true


## They are down; it comes out from where it was, and past them to its side of the yard.
func _enter(pts: Array) -> void:
	_own = true
	await _wait(0.7)
	_peek = 1.0
	_way = pts.duplicate()
	_mode = "enter"
	(_o["play"] as Callable).call("Crawl_Forward")
	var scrape := 0.0
	var said := false
	while not _way.is_empty() and _beast and is_instance_valid(_beast):
		await _wait(0.2)
		if not said and _way.size() < pts.size():             # (round the corner of what hid it)
			said = true
			if _o.has("out"):
				(_o["out"] as Callable).call()
		scrape -= 0.2
		if scrape <= 0.0:
			scrape = 2.2
			Sfx.bank_at("cr_creak", _beast.global_position + Vector3(0, 0.8, 0), 3.0, 8.0)
	_peek = 0.0                                             # (it is close: heads down)
	(_o["play"] as Callable).call("Idle")
	_mode = "listen"
	Sfx.bank_at("cr_threat", _beast.global_position + Vector3(0, 1.0, 0), 0.0, 8.0)
	await _wait(1.6)
	var a: Vector3 = _o["lane"][0]
	var b: Vector3 = _o["lane"][1]
	_side = clampf((_beast.global_position - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)


## A sound: it swings round and is at the other side of the cover, breathing; and goes away again.
func _nearly() -> void:
	_mode = "come"
	(_o["play"] as Callable).call("Crawl_Forward")
	Sfx.jumpscare("generic")
	world._shake(player.camera, 0.4, 0.02)
	await _wait(1.9)
	_mode = "listen"
	(_o["play"] as Callable).call("Idle")
	Sfx.bank_at("cr_creak", _beast.global_position + Vector3(0, 0.8, 0), 4.0, 8.0)
	await _wait(1.6)
	_mode = "back"
	(_o["play"] as Callable).call("Crawl_Sideways")
	await _wait(1.8)


func _caught() -> void:
	report["caught"] += 1
	_mode = "strike"
	(_o["play"] as Callable).call("Crawl_Forward")
	await _wait(0.75)
	(_o["play"] as Callable).call("Attack_Grasp")
	Sfx.jumpscare("generic")
	Sfx.bank_at("ss_impact", player.global_position + Vector3(0, 1.0, 0), 5.0)
	Sfx.play("hurt", player.global_position, 3.0)
	player.hurt_in_scene(25.0, _beast.global_position)
	await _wait(0.4)


func _process(dt: float) -> void:
	if _mode == "" or _mode == "done" or _beast == null or not is_instance_valid(_beast):
		return
	_t += dt
	var at := _beast.global_position
	var to_p := (player.global_position - at) * Vector3(1, 0, 1)
	var goal := at
	var speed := 0.0
	var yaw := _beast.rotation.y
	match _mode:
		"pace", "away":
			# it keeps level with them, up and down its lane
			var a: Vector3 = _o["lane"][0]
			var b: Vector3 = _o["lane"][1]
			var len := a.distance_to(b)
			_side += _dir * 1.5 * dt / maxf(len, 1.0)
			var mid := clampf((player.global_position - a).dot((b - a).normalized()) / len, 0.0, 1.0)
			if _side > minf(mid + 0.28, 1.0):
				_dir = -1.0
			elif _side < maxf(mid - 0.28, 0.0):
				_dir = 1.0
			goal = _lane()
			speed = 2.0
			yaw = atan2(-to_p.x, -to_p.z) if _mode == "away" else atan2((b - a).x * _dir, (b - a).z * _dir)
			(_o["play"] as Callable).call("Crawl_Sideways" if _mode == "pace" else "Crawl_Forward")
		"enter":
			while not _way.is_empty() and ((_way[0] - at) * Vector3(1, 0, 1)).length() < 0.3:
				_way.pop_front()
			if not _way.is_empty():
				goal = _way[0]
				speed = 3.4
				yaw = atan2((goal - at).x, (goal - at).z)
		"look":
			yaw = atan2(to_p.x, to_p.z)
			(_o["play"] as Callable).call("Idle")
		"come", "strike":
			var stop := 4.0 if _mode == "come" else 2.6
			if to_p.length() > stop:                          # to the far side of what they are behind, and over the top of it; never through it
				goal = _free_to(at, at + to_p.normalized() * (to_p.length() - stop))
			speed = 7.0 if _mode == "come" else 11.0
			yaw = atan2(to_p.x, to_p.z)
		"listen":
			yaw = atan2(to_p.x, to_p.z) + sin(_t * 1.7) * 0.5
		"back":
			goal = _lane()
			speed = 4.0
	var n := at.move_toward(Vector3(goal.x, at.y, goal.z), speed * dt)
	_beast.global_position = n
	_beast.rotation.y = lerp_angle(_beast.rotation.y, yaw, 1.0 - exp(-4.0 * dt))
	if _was.is_finite():
		report["max_step"] = maxf(report["max_step"], n.distance_to(_was) / maxf(dt * 60.0, 1.0))
	_was = n
	if not _own:
		return
	# the player's eyes: over the edge at it, or down behind the wreck
	var cam: Camera3D = player.camera
	if _low:
		if report.has("highest"):
			report["highest"] = maxf(report["highest"], cam.v_offset)
		elif cam.v_offset < -OVER + 0.05:
			report["highest"] = cam.v_offset
	if _peek > 0.9 and cam.v_offset > -OVER - 0.05:
		report["peeks"] = int(report.get("peeks", 0)) + 1
		var h: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position + Vector3(0, cam.v_offset, 0), at + Vector3(0, 1.7, 0), 1))
		if h.is_empty() or (h["position"] as Vector3).distance_to(at) < 2.8:
			report["seen"] = int(report.get("seen", 0)) + 1
	cam.v_offset = lerpf(cam.v_offset, -EYES + (EYES - OVER) * _peek, 1.0 - exp(-6.0 * dt))
	var v := (at + Vector3(0, 1.3, 0) - cam.global_position).normalized()
	var k := 1.0 - exp(-(5.0) * dt)
	player.set_yaw_pitch(lerp_angle(player.rotation.y, atan2(-v.x, -v.z), k), lerpf(player.head.rotation.x, clampf(v.y, -0.4, 0.3), k))
