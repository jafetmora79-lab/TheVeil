extends Node
class_name VeilTaker
## THE VEIL - what takes whoever comes along and is no hunter with a mind of its own: a Grimtalon, a tentacle out of the road. peril.gd holds them, bleeds them, lets the player pull and tells how it ends; this moves
## the two of them meanwhile. It answers what peril.gd asks of a hunter (body, state, flee, hold, prey, voice, leave) and what a shot does (`shot`, sidearm.gd: it is found as the child "AI" of what is hit).
##   carry(dt, b, pulled)   every step while it has them
##   let_go(b)              pulled off it, or shot
##   leave(to)              with them: for good

class Voice:
	func bite() -> void: pass
	func pain() -> void: pass


var world: Node
var body: Node3D
var victim: CharacterBody3D
var an: Node
var sound_kind := ""
var state := "CHASE"
var flee := false
var hold := false
var prey: Node3D = null
var voice := Voice.new()
var time := [11.0, 8.5, 6.5]               ## seconds until it is over (Settings > Scare intensity)
var tip := ""
var words := ""                             ## on the bar, %s = who
var t := 0.0


func take(w: Node, p_body: Node3D, who: CharacterBody3D, p_an: Node) -> void:
	world = w
	body = p_body
	victim = who
	an = p_an


func shot() -> void:
	state = "RETURN"


func grab() -> void:
	pass


func carry(_dt: float, _b: CharacterBody3D, _pulled: bool) -> void:
	pass


func let_go(_b: CharacterBody3D) -> void:
	pass


func leave(_to: Vector3) -> void:
	pass


func _floor(at: Vector3) -> float:
	var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 6, 0), 1, [victim.get_rid(), world.player.get_rid()]))
	return (h["position"] as Vector3).y if h else at.y


## ---------------------------------------------------------------- by the shoulders
## It cannot simply fly off with somebody who fights: it labours along low over the ground, a little higher all the time, and then it has the height.
class Bird:
	extends VeilTaker
	const PACE := 1.15
	var bird: VeilGrimtalon
	var way := Vector3.FORWARD
	var gone := false
	var _up := 0.0
	var _off := Vector3.ZERO
	var _shoulder := 1.36
	var _look := 0.0

	func _init() -> void:
		sound_kind = "bird"
		tip = "It has %s. Get there and pull them down, or shoot it, before it has the height."
		words = "IT IS CARRYING %s OFF"

	func grab() -> void:
		bird = body as VeilGrimtalon
		bird.scripted()
		bird.manual_pose = true
		bird.carrying = true
		bird.flap_rate = 3.2
		bird.amp = 1.0
		bird._pose()
		bird.add_to_group("veil_creature")
		bird.set_meta("veil_creature", "Grimtalon")
		_shoulder = clampf(an.shoulders().y - victim.global_position.y, 0.9, 1.6)
		_off = bird.global_position - victim.global_position
		an.hang = 1.0

	func carry(dt: float, b: CharacterBody3D, pulled: bool) -> void:
		t += dt
		var g := _floor(b.global_position)
		_look -= dt
		if _look <= 0.0:                                              # round what stands in the way
			_look = 0.4
			for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, PI]:
				var d := way.rotated(Vector3.UP, a)
				if world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(b.global_position + Vector3(0, 0.9, 0), b.global_position + Vector3(0, 0.9, 0) + d * 2.6, 1, [b.get_rid(), world.player.get_rid()])).is_empty():
					way = d
					break
		var want := 0.5 + 0.09 * minf(t, 8.0) + sin(t * 5.0) * 0.12 - (0.35 if pulled else 0.0)
		_up = lerpf(_up, want, 1.0 - exp(-3.0 * dt))
		var p := b.global_position + way * PACE * dt * (0.0 if pulled else 1.0)
		p.y = lerpf(b.global_position.y, g + _up, 1.0 - exp(-10.0 * dt))
		b.global_position = p
		_hang(b, dt)

	func _hang(b: Node3D, dt: float) -> void:
		b.rotation.z = sin(t * 9.0) * 0.2 * minf(t * 3.0, 1.0)
		b.rotation.x = sin(t * 7.0 + 1.0) * 0.16 * minf(t * 3.0, 1.0)
		var f := (-bird.global_basis.z * Vector3(-1, 0, -1)).normalized()
		bird._look_along(f.slerp(way, minf(dt * 3.0, 1.0)) if f.length() > 0.5 and f.dot(way) > -0.95 else way, 0.0)
		bird.pitch_angle = 0.35
		bird._pose()
		_off = _off.lerp(Vector3(0, _shoulder, 0) + bird.global_position - bird.grip_point(), 1.0 - exp(-9.0 * dt))      # its talons close on the shoulders
		bird.global_position = b.global_position + _off

	func _free_bird() -> void:
		bird.remove_from_group("veil_creature")
		bird.carrying = false
		bird.manual_pose = false
		bird.retire(way)

	func let_go(b: CharacterBody3D) -> void:
		an.hang = 0.0
		b.rotation.x = 0.0
		b.rotation.z = 0.0
		Sfx.play("grimtalon", bird.global_position, 2.0, 1.1)
		_free_bird()
		var y0 := b.global_position.y
		var g := _floor(b.global_position)
		var s := 0.0
		var secs := maxf(sqrt(2.0 * maxf(y0 - g, 0.0) / 9.8), 0.05)
		while s < secs:
			await Game.clock.tick
			if not is_instance_valid(b):
				return
			s += get_physics_process_delta_time()
			b.global_position.y = lerpf(y0, g, minf(s / secs, 1.0) * minf(s / secs, 1.0))
		Sfx.play("impact", b.global_position, -4.0, 0.9)

	func leave(_to: Vector3) -> void:
		gone = true
		var b := victim
		Sfx.play("grimtalon", bird.global_position, 4.0, 0.96)
		var s := 0.0
		while s < 7.0 and is_instance_valid(b) and is_inside_tree():
			await Game.clock.tick
			var dt := get_physics_process_delta_time()
			s += dt
			t += dt
			b.global_position += (Vector3.UP * minf(2.0 + 7.0 * s, 13.0) + way * minf(1.5 + 5.0 * s, 10.0)) * dt
			_hang(b, dt)
		if is_instance_valid(b):                                       # (sixty metres up in the mist)
			b.visible = false
			b.rotation = Vector3(0, b.rotation.y, 0)
		an.hang = 0.0
		_free_bird()


## ---------------------------------------------------------------- by the ankles, down its hole
class Tentacle:
	extends VeilTaker
	var limb: VeilStreetTentacle
	var mind: Node                             ## street_tentacle_ai.gd: stands aside meanwhile
	var gone := false
	var _far := 0.0
	var _at := -1.0                            ## how far from the hole it has them

	func _init() -> void:
		sound_kind = "tentacle"
		time = [15.0, 11.5, 9.0]
		tip = "It has %s by the legs. Get there and pull them loose, or shoot it, before they are under the road."
		words = "IT IS PULLING %s UNDER"

	func grab() -> void:
		limb = body as VeilStreetTentacle
		mind = limb.get_node_or_null("AI")
		if mind:
			mind.set_process(false)
			mind.taker = self
		_far = maxf(_flat(victim).length(), 1.0)
		an.set_downed("drag")
		limb.quick = 12.0
		limb.limb.hook = 0.8

	func _flat(b: Node3D) -> Vector3:
		return (b.global_position - limb.global_position) * Vector3(1, 0, 1)

	func carry(dt: float, b: CharacterBody3D, pulled: bool) -> void:
		t += dt
		var out := _flat(b)
		var d := out.length()
		if _at < 0.0:
			_at = d
		out = out / d if d > 0.05 else limb.face
		var full: float = VeilPeril._hard(time)
		if not pulled and t > 0.8:                                     # in jerks, and there when the time is up
			_at = maxf(_at - maxf((_far - 0.7) / (full - 1.4), 0.2) * (1.0 + 0.8 * sin(t * 4.2)) * dt, 0.7)
		d = _at
		var p := limb.global_position + out * d
		p.y = _floor(Vector3(p.x, b.global_position.y, p.z)) if d > 1.7 else b.global_position.y
		b.global_position = b.global_position.lerp(p, 1.0 - exp(-12.0 * dt))
		b.global_rotation.y += ((an.body_forward() as Vector3) * Vector3(1, 0, 1)).signed_angle_to(out, Vector3.UP) * minf(7.0 * dt, 1.0)
		_hook_on(b)

	func _hook_on(b: Node3D) -> void:
		var at := b.global_position + Vector3(0, 0.16, 0)
		limb.want = at
		limb.feed_to = clampf(limb.global_position.distance_to(at) * 1.1 + VeilStreetTentacle.DOWN + 0.3, 1.2, limb.limb.length() * 0.95)
		var f := _flat(b)
		if f.length() > 0.1:
			limb.face = f.normalized()

	func let_go(_b: CharacterBody3D) -> void:
		limb.limb.hook = 0.0
		limb.ease_up(9.0)
		Sfx.bank_at("te_retreat", limb.global_position + Vector3(0, 1, 0), 0.0, 6.0)
		_down(0.5)

	func _down(after: float) -> void:
		await get_tree().create_timer(after, false).timeout
		gone = true
		await limb.sink(1.1, true)

	func leave(_to: Vector3) -> void:
		var b := victim
		var from := b.global_position
		_hole_sound()
		var s := 0.0
		while s < 1.1 and is_instance_valid(b) and is_inside_tree():
			await Game.clock.tick
			s += get_physics_process_delta_time()
			var k := minf(s / 1.1, 1.0)
			b.global_position = from.lerp(limb.global_position + Vector3(0, -2.4, 0), k * k)
			_hook_on(b)
		if is_instance_valid(b):
			b.visible = false
			an.set_downed("")
		_down(0.0)

	func _hole_sound() -> void:
		Sfx.bank_at("te_wet", limb.global_position, 3.0, 7.0)
		VeilGroundDust.puff(world, limb.global_position, 0.9)
