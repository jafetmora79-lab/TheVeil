extends Node
## Review note #128: after the supermarket falls the repaired car cannot be used any more, wherever it is. Skitters crawl over it and around it whenever the player is near it outdoors (never when they are
## inside a house); trying to get in says so ("I guess I lost my car now"). It is theirs: whoever comes within a few steps of it has one of them on them (moments.gd; it costs health,
## never the life), and again a while later, as long as there are any.
const SKITTER := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
var world: Node
var _sk: Array = []
var _ang := 0.0
var _t := 0.0
var _rest := 0.0                                 ## until the next one goes for them
const NEAR := 6.5


func setup(w: Node) -> void:
	world = w


func lost() -> bool:
	return Game.has_flag("ch9_supermarket_lost") and not Game.has_flag("ch10_drive_offer")


func _near() -> bool:
	if not lost() or world.sedan == null or not is_instance_valid(world.sedan) or world.player == null:
		return false
	if world.in_car or not world.has_method("_outdoors") or not world._outdoors():
		return false
	return world.player.global_position.distance_to(world.sedan.global_position) < 22.0


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		if _near() and _sk.is_empty():
			_spawn()
		elif not _near() and not _sk.is_empty():
			_free()
	if _sk.is_empty():
		return
	_ang += delta * 0.9
	var car: Node3D = world.sedan
	_rest -= delta
	if _rest <= 0.0 and world.player.global_position.distance_to(car.global_position) < NEAR:
		_go_for_them()
	for i in _sk.size():
		var sk: Node3D = _sk[i]
		if not is_instance_valid(sk):
			continue
		var a := _ang + float(i) * TAU / float(_sk.size())
		var tgt := car.global_position + Vector3(cos(a) * 3.2, 0.0, sin(a) * 3.2)
		var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(tgt + Vector3(0, 1.5, 0), tgt - Vector3(0, 2.0, 0), 1))
		if hit:
			tgt.y = (hit["position"] as Vector3).y
		var d := tgt - sk.global_position
		sk.global_position = tgt
		if d.length() > 0.001:
			sk.rotation.y = atan2(d.x, d.z)


## The nearest one with nothing between it and the player.
func _go_for_them() -> void:
	var p: Node3D = world.player
	if not _near() or not p.controls_enabled or world.in_talk() or world.player_held() or Sfx.struggling or p.health <= 0.0 or world.screen_dark():
		return
	var best: Node3D = null
	for sk in _sk:
		if is_instance_valid(sk) and (best == null or sk.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			var eye: Vector3 = p.global_position + Vector3(0, 1.0, 0)
			if world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, sk.global_position + Vector3(0, 0.6, 0), 1, [p.get_rid()])).is_empty():
				best = sk
	if best == null:
		return
	_rest = 14.0
	_sk.erase(best)
	attacks += 1
	var m := VeilMoments.of(world)
	m.hold(true)
	await m.charge(best)
	m.hold(false)
	_rest = 9.0


var attacks := 0                                 ## tests


func _spawn() -> void:
	var ps := load(VeilMeshyNpcs.monster_scene(SKITTER)) as PackedScene
	if ps == null:
		return
	for i in 3:
		var sk := ps.instantiate() as Node3D
		sk.name = "CarLost_Skitter_%d" % i
		world.add_child(sk)
		if sk is CollisionObject3D:
			(sk as CollisionObject3D).collision_layer = 0
			(sk as CollisionObject3D).collision_mask = 0
		sk.set_physics_process(false)
		var a := _ang + float(i) * TAU / 3.0
		sk.global_position = world.sedan.global_position + Vector3(cos(a) * 3.2, 0.0, sin(a) * 3.2)
		VeilCreatureLook.apply_skitter(sk, sk.global_position.y)
		VeilCreatureLook.skitter_anim(sk, "scuttle", 4.0)
		_sk.append(sk)
	Sfx.bank_at("sk_stalk", world.sedan.global_position + Vector3(0, 0.5, 0), -6.0, 12.0)


func _free() -> void:
	for sk in _sk:
		if is_instance_valid(sk):
			VeilCreatureLook.leave(sk)
	_sk.clear()
