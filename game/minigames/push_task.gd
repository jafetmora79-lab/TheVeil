extends Node
class_name VeilPushTask
## THE VEIL - putting one's weight against something heavy and walking it across the floor: [W] held pushes, step by step; let go and it stands. Where the floor catches it, it wants a heave or two
## (clicks). The player is behind it all the way, low, the view going with every step; it scrapes, it rocks, it is set down square.
##   var ok: bool = await VeilPushTask.run(world, {"thing": node, "to": Vector3, "yaw": 0.0 (world), "behind": [from, to] (where the feet are, world), "title": "...", "catches": [0.45], "look": 0.9})
## The caller holds nothing: the task takes the control and gives it back.     Tests: push_task_test (auto = true pushes by itself)
static var auto := false
var world: Node
var o: Dictionary
var share := 0.0
var report := {"heaves": 0}
var _sheet: Control
var _stuck := 0                                   ## heaves it still wants
var _hot := 0.0
var _push := false
var _t := 0.0


static func run(w: Node, opt: Dictionary) -> bool:
	var n := VeilPushTask.new()
	n.name = "PushTask"
	n.world = w
	n.o = opt
	w.add_child(n)
	var ok: bool = await n._go()
	n.queue_free()
	return ok


func _go() -> bool:
	var p: Node3D = world.player
	var cam: Camera3D = p.camera
	var thing: Node3D = o["thing"]
	var a: Vector3 = thing.global_position
	var b: Vector3 = o["to"]
	var y0: float = thing.global_rotation.y
	var y1: float = o.get("yaw", y0)
	var feet: Array = o["behind"]
	var catches: Array = (o.get("catches", [0.4, 0.75]) as Array).duplicate()
	p.controls_enabled = false
	p.look_enabled = false
	p.velocity = Vector3.ZERO
	var hold: Vector3 = a + Vector3(0, float(o.get("look", 0.95)), 0)
	await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, feet[0]), hold, 1.9, 0.0)
	p.set_physics_process(false)
	_sheet = VeilMiniUI.sheet(self, _draw_it)
	# the shoulder goes down to it
	var low := 0.0
	var v := 0.0
	var len := a.distance_to(b)
	var gait := 0.0
	var foot := 1.0
	while share < 1.0 and is_inside_tree() and p.health > 0.0:
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		_t += dt
		_push = (Input.is_action_pressed("move_forward") or Input.is_action_pressed("interact")) and _t > 0.25 or auto
		if auto and _stuck > 0 and fmod(_t, 0.4) < dt:
			_heave()
		low = move_toward(low, 1.0, dt * 2.5)
		_hot = move_toward(_hot, 0.0, dt * 3.0)
		gait += dt * (5.2 if _push and _stuck == 0 else 0.0)
		var drive := maxf(sin(gait), 0.0)                        # one leg, then the other: it goes in shoves
		v = lerpf(v, (0.85 * drive if _push and _stuck == 0 else 0.0), minf(1.0, dt * 9.0))
		var next := minf(share + v * dt / len, 1.0)
		if not catches.is_empty() and next >= float(catches[0]):
			next = float(catches.pop_front())
			_stuck = 3
			v = 0.0
			VeilCarSounds.play("thud", thing.global_position, 0.0, 0.8)
			world._shake(cam, 0.15, 0.02)
		share = next
		var rock := sin(gait * 0.5) * 0.02 * clampf(v * 2.0, 0.0, 1.0) + sin(_t * 40.0) * 0.012 * _hot
		thing.global_position = a.lerp(b, share) + Vector3(0, absf(rock) * 0.25, 0)
		thing.global_rotation = Vector3(0, lerp_angle(y0, y1, smoothstep(0.55, 1.0, share)) + rock, 0)
		if v > 0.12:
			if sin(gait) > 0.0 and foot < 0.0:
				Sfx.play("step", p.global_position, -5.0, randf_range(0.8, 0.95))
				if world.phase4 != null:
					world.phase4._play("drag", thing.global_position, -3.0)
		foot = sin(gait)
		# the body behind it
		var at: Vector3 = (feet[0] as Vector3).lerp(feet[1], share)
		p.global_position = Vector3(at.x, p.global_position.y, at.z)
		var to: Vector3 = (thing.global_position + Vector3(0, float(o.get("look", 0.95)), 0) - cam.global_position).normalized()
		p.set_yaw_pitch(lerp_angle(p.rotation.y, atan2(-to.x, -to.z), minf(1.0, dt * 6.0)), lerpf(p.head.rotation.x, clampf(to.y, -0.5, 0.2) - 0.04 * drive, minf(1.0, dt * 8.0)))
		cam.v_offset = -0.34 * smoothstep(0.0, 1.0, low) + (0.03 * drive if v > 0.05 else 0.0)
		cam.h_offset = sin(gait * 0.5) * 0.03
		cam.rotation.z = sin(gait * 0.5) * 0.02
		_sheet.queue_redraw()
	var ok := share >= 1.0
	if ok:
		thing.global_position = b
		thing.global_rotation = Vector3(0, y1, 0)
		world._shake(cam, 0.3, 0.035)
	p.set_physics_process(true)
	var tw := cam.create_tween().set_parallel()
	tw.tween_property(cam, "v_offset", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "h_offset", 0.0, 0.5)
	tw.tween_property(cam, "rotation:z", 0.0, 0.5)
	if p.health > 0.0:
		p.controls_enabled = true
		p.look_enabled = true
	return ok


func _heave() -> void:
	if _stuck <= 0:
		return
	_stuck -= 1
	_hot = 1.0
	report["heaves"] += 1
	VeilCarSounds.play("thud", (o["thing"] as Node3D).global_position, 1.0, 0.7 + 0.15 * (3 - _stuck))
	world._shake(world.player.camera, 0.12, 0.018)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and _stuck > 0:
		get_viewport().set_input_as_handled()
		_heave()


func _draw_it() -> void:
	var U := VeilMiniUI
	var w := _sheet.size
	var r := Rect2(U.snap(Vector2(w.x * 0.5 - 300, w.y - 84)), Vector2(600, 74))
	U.plate(_sheet, r)
	var x := r.position.x
	var y := r.position.y
	U.text(_sheet, Vector2(x + 212, y + 22), "IT'S CAUGHT!" if _stuck > 0 else String(o.get("title", "PUSH IT ACROSS")), U.RED if _stuck > 0 else U.BRASS, 370)
	U.meter(_sheet, Rect2(Vector2(x + 30, y + 42), Vector2(368, 16)), share, U.BRASS)
	if _stuck > 0:
		U.mouse(_sheet, Vector2(x + 440, y + 37), true, _hot > 0.5)
		U.text(_sheet, Vector2(x + 522, y + 37), "SHOVE", U.BONE, 130)
	else:
		U.key(_sheet, Vector2(x + 444, y + 37), "W", _push)
		U.text(_sheet, Vector2(x + 522, y + 37), "HOLD", U.BONE, 130)
