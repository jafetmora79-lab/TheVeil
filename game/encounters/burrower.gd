extends Node
## THE VEIL - something under the road (Chapter 11, the first stretch on foot). It follows the steps: a furrow of heaving ground comes up BEHIND the player, faster than a walk, slower than a run. Who walks or
## stands has it under their feet. Who runs straight on finds it has gone ahead: the road lifts a few metres in front, and a moment later a tentacle comes up there. So: run, and never in a straight line.
## The ground always lifts first (`WARN`), and what comes up is only where it lifted. It goes for the player alone; the others keep behind.
const WARN := 0.95                           ## from the first crack to the tentacle
const R_HIT := 1.45
const HIT := 14.0
const SPEED := 3.3                           ## the sprint is 4.3, the walk 2.4
const UP := 2.0                              ## how long one stays up
var world: Node
var player: Node3D
var report := {"bursts": 0, "ahead": 0, "under": 0, "hits": 0, "max_up": 0, "refused": 0}
var at := Vector3.ZERO                       ## where it is, down there
var running := false
var _busy := 0.0
var _up := 0
var _next_ahead := 2.5
var _puff := 0.0
var _seed := 0


## begins `from` behind the player; ends when `done` says so.
func run(w: Node, from: Vector3, done: Callable) -> Dictionary:
	world = w
	player = w.player
	at = from
	running = true
	_busy = 1.2
	while is_inside_tree() and player.health > 0.0 and not done.call():
		await get_tree().physics_frame
		if world.player_held():
			continue
		_tick(get_physics_process_delta_time())
	running = false
	return report


func _tick(dt: float) -> void:
	player.stamina = maxf(player.stamina, 40.0)
	_busy -= dt
	_next_ahead -= dt
	_puff -= dt
	var p := player.global_position
	var d := (p - at) * Vector3(1, 0, 1)
	if _busy > 0.0:
		return
	at += d.normalized() * minf(SPEED * (1.7 if d.length() > 12.0 else 1.0) * dt, d.length())
	at.y = p.y
	if _puff <= 0.0 and d.length() > 2.0:
		_puff = 0.34
		_furrow(at)
	if d.length() < 1.0:
		if _burst(p):
			report["under"] += 1
			_busy = 2.6
		else:
			_busy = 0.5
		return
	var v: Vector3 = player.velocity * Vector3(1, 0, 1)
	if v.length() > 3.2 and _next_ahead <= 0.0:
		# in front of somebody who runs straight on: where they will be when it comes up
		if _burst(p + v.normalized() * (v.length() * WARN + 1.1)):
			report["ahead"] += 1
			_next_ahead = randf_range(1.8, 2.6)
		else:
			_next_ahead = 0.4


## Done with: whatever is still up goes down first, and then this goes too.
func retire() -> void:
	while _up > 0 and is_inside_tree():
		await get_tree().process_frame
	queue_free()


## The road heaves up for a moment where it goes along, and sinks again.
func _furrow(p: Vector3) -> void:
	var g := _floor(p)
	if not g.is_finite():
		return
	_seed += 1
	var m := VeilTentacleMound.make(world, g, 700 + _seed, 0.0)
	m.scale = Vector3.ONE * 0.75
	var tw := m.create_tween()
	tw.tween_method(m.grow, 0.0, 0.55, 0.22)
	tw.tween_interval(0.5)
	tw.tween_method(m.grow, 0.55, 0.0, 0.9)
	tw.tween_callback(m.queue_free)
	Sfx.play("veil_rumble", g, -6.0, 1.7)
	world._shake(player.camera, 0.2, 0.012)


func _floor(p: Vector3) -> Vector3:
	var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), p - Vector3(0, 1.6, 0), 1, [player.get_rid()]))
	return h["position"] if h and (h["normal"] as Vector3).y > 0.9 else Vector3.INF


## Is there room for it to come up here (not in a wall, a car or a post)?
func _free(g: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.7
	c.height = 2.4
	q.shape = c
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	q.transform = Transform3D(Basis(), g + Vector3(0, 1.5, 0))
	for h in world.get_world_3d().direct_space_state.intersect_shape(q, 4):
		if not (h["collider"] is VeilSurvivorBody):
			return false
	return true


func _burst(p: Vector3) -> bool:
	var g := _floor(p)
	if _up >= 3 or not g.is_finite() or not _free(g):
		report["refused"] += 1
		return false
	_come_up(g)
	return true


func _come_up(g: Vector3) -> void:
	_up += 1
	report["bursts"] += 1
	report["max_up"] = maxi(report["max_up"], _up)
	_seed += 1
	var m := VeilTentacleMound.make(world, g, 900 + _seed, 0.0)
	var tw := m.create_tween()
	tw.tween_method(m.grow, 0.0, 1.0, WARN)
	Sfx.play("veil_rumble", g, 4.0, 1.25)
	await get_tree().create_timer(WARN).timeout
	if not is_inside_tree() or not is_instance_valid(m):
		return
	world._ground_burst(g)
	world._shake(player.camera, 0.35, 0.04)
	var t := (load(VeilMeshyNpcs.monster_scene(world.TENTACLE_PATH)) as PackedScene).instantiate() as Node3D
	t.name = "BUR_Tentacle%d" % _seed
	world.add_child(t)
	t.global_position = g
	t.rotation.y = atan2(player.global_position.x - g.x, player.global_position.z - g.z)
	if t.has_method("emerge"):
		t.emerge()
	Sfx.bank_at("te_strike", g + Vector3(0, 1, 0), 2.0, 5.0)
	# whoever is on it as it comes up, or runs into it while it is up, once
	var left := UP
	var hit := false
	while left > 0.0 and is_instance_valid(t):
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
		if not hit and not world.player_held() and ((player.global_position - g) * Vector3(1, 0, 1)).length() < R_HIT:
			hit = true
			report["hits"] += 1
			player.damage(HIT, g)
			Sfx.play("hurt", player.global_position, 2.0)
			Sfx.bank_at("te_ground", g, 0.0, 5.0)
	if is_instance_valid(t):
		if t.has_method("play"):
			t.play("Retract", 0.2)
		Sfx.bank_at("te_retreat", g + Vector3(0, 1, 0), -4.0, 6.0)
	await get_tree().create_timer(2.2).timeout
	if is_instance_valid(t):
		t.queue_free()
	_up -= 1
	if is_instance_valid(m):
		var td := m.create_tween()
		td.tween_method(m.grow, 1.0, 0.0, 1.6)
		td.tween_callback(m.queue_free)
