extends Node
class_name VeilCarStory
## THE VEIL - what the player's car means to the story (world.car_story):
##   it dies    the first time the player tries it once the mist is there (Chapter 3 / 4): it starts, the lights come on, there is something in them, and it is pulled out of the car like out of a socket
##   the idea   Eddie, at the shelter doors: four things are wrong with it, and one day they will have to leave in a hurry (first talk of it: Chapter 6; the last reminder: Chapter 9 on)
##   the price  Chapter 11: if it runs, everybody leaves in it (game/encounters/car_escape.gd): Sarah is not worn out, the bags come along; if not, they walk
## `ready_()` is the one question the later chapters ask. Launch with `-- car_ready` and Chapters > any later start has the car repaired (TheVeil_CarTest.bat).
var world: Node
var report := {"dead_scene": 0, "ahead": 0.0}


func setup(w: Node) -> void:
	world = w


## It would go this minute.
static func ready_() -> bool:
	return Game.has_flag("vehicle_repaired")


func runs() -> bool:
	return ready_() and world.sedan.fuel > 0.02 and world.sedan.condition > 0.02


## What Eddie has to say about it when the player stands at the doors ("" for nothing). Once each.
func at_the_doors() -> String:
	if Game.has_flag("ch9_supermarket_lost"):
		return ""
	if ready_() and not Game.has_flag("said_cq_eddie_road"):
		return "cq_eddie_road"                                # what it is good for, and what it is not (road_loop.gd)
	if not Game.has_flag("ch9_started") and Game.has_flag("said_cq_eddie_idea"):
		return ""
	if ready_():
		return "cq_eddie_ready" if Game.has_flag("ch9_started") and not Game.has_flag("said_cq_eddie_ready") else ""
	if not Game.has_flag("said_cq_eddie_idea"):
		return "cq_eddie_idea"
	return "cq_eddie_last" if not Game.has_flag("said_cq_eddie_last") else ""


# ------------------------------------------------------------------ the end of the car (Chapter 3 / 4)
## True once it has been seen to its end.
func dies() -> bool:
	if world.player_held():
		return false
	report["dead_scene"] += 1
	var car: PlayerSedan = world.sedan
	var p: Node3D = world.player
	var q: Node = world.expedition.quest
	await car.swing_door(true, 0.35)
	var ok: bool = await q.ignite(0, "START THE CAR", false)
	if not ok:
		await car.swing_door(false, 0.35)
		return false
	p.controls_enabled = false
	p.look_enabled = false
	p.velocity = Vector3.ZERO
	var m := VeilMoments.of(world)
	var cam: Camera3D = p.camera
	var base := cam.transform
	var fwd := (-car.global_basis.z * Vector3(1, 0, 1)).normalized()
	var eye: Vector3 = car.driver_cam.global_position
	# the lights, and what stands in them
	var ahead := 13.0
	var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye + fwd * 2.4, eye + fwd * 16.0, 1, [car.get_rid(), p.get_rid()]))
	if h:
		ahead = maxf((h["position"] as Vector3).distance_to(eye) - 1.2, 3.4)
	report["ahead"] = ahead
	var n := m._make(Transform3D(Basis(Vector3.UP, atan2(-fwd.x, -fwd.z)), m._floor(car.global_position + fwd * ahead)))
	VeilCreatureLook.skitter_anim(n, "idle")
	_lights(car, 1.0)
	Dialogue.say("car_starts", false, true)
	var t := 0.0
	var from := cam.global_transform
	var to := Transform3D(Basis.looking_at(fwd + Vector3(0, -0.06, 0), Vector3.UP), eye)
	var next := 0.0
	while t < 3.1:                                                               # it shakes itself into a tick-over; the beam finds its feet
		t += get_process_delta_time()
		cam.global_transform = from.interpolate_with(to, smoothstep(0.0, 1.0, clampf(t / 0.8, 0.0, 1.0))).translated(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0012)
		next -= get_process_delta_time()
		if next <= 0.0:
			next = 0.11
			VeilCarSounds.play("thud", car.global_transform * Vector3(0, 0.6, -1.6), -14.0, 1.5)
		if t > 1.9:
			_lights(car, 1.0 if fmod(t, 0.31) > 0.12 else 0.15)                  # the lights sink
		await Game.clock.frame
	Sfx.hush(5.0)
	_lights(car, 0.0)
	Sfx.play("static", car.global_position + Vector3(0, 1, 0), 0.0)
	VeilCarSounds.play("hiss", car.global_transform * Vector3(0, 0.9, -1.6), 0.0, 0.8)
	Dialogue.say("p3_car_dead", false, true)
	var fade: ColorRect = world.hud.fade
	await get_tree().create_timer(2.6, false).timeout
	# a blink: and it is there
	fade.color.a = 1.0
	await get_tree().create_timer(0.12, false).timeout
	n.global_transform = Transform3D(car.global_basis.orthonormalized() * Basis(Vector3.UP, 0.0), car.global_transform * VeilCarEscape.BONNET)
	VeilCreatureLook.skitter_anim(n, "attack")
	fade.color.a = 0.0
	Sfx.jumpscare("skitter")
	VeilCarSounds.play("slam", n.global_position, 4.0)
	m._lamp(eye + fwd * 0.5)
	world._shake(cam, 0.7, 0.05)
	await get_tree().create_timer(0.75, false).timeout
	# up over the glass on to the roof, right above them; they throw themselves out of the seat - and it is on them (moments.gd)
	var p0 := n.global_position
	var out := ((p.global_position - car.global_position) * Vector3(1, 0, 1)).normalized()
	var roof := car.global_transform * Vector3(0.0, 1.36, 0.25) + out * 0.05
	var b0 := n.global_basis.orthonormalized()
	var b1 := Basis(Vector3.UP, atan2(out.x, out.z))
	from = cam.global_transform
	VeilCarSounds.play("metal", car.global_transform * Vector3(0, 1.4, 0.0), 2.0, 0.8)
	t = 0.0
	while t < 0.5:
		t += get_process_delta_time()
		var k := clampf(t / 0.5, 0.0, 1.0)
		n.global_transform = Transform3D(b0.slerp(b1, k), p0.lerp(roof, minf(k * 1.4, 1.0)))
		cam.global_transform = from.interpolate_with((cam.get_parent() as Node3D).global_transform * base, smoothstep(0.0, 1.0, k))
		await Game.clock.frame
	cam.transform = base
	await m.on_you(n)
	p.controls_enabled = true
	p.look_enabled = true
	await car.swing_door(false, 0.35)
	return true


func _lights(car: PlayerSedan, share: float) -> void:
	var l := car.car.get_node_or_null("Lights")
	if l == null:
		return
	for x in l.get_children():
		if x is Light3D and (x.name.begins_with("Headlight") or x.name.begins_with("Taillight")):
			if not x.has_meta("full"):
				x.set_meta("full", (x as Light3D).light_energy)
			(x as Light3D).visible = share > 0.0
			(x as Light3D).light_energy = float(x.get_meta("full")) * (share if share > 0.0 else 1.0)
