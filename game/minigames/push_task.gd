extends Node
class_name VeilPushTask
## THE VEIL - putting one's weight against something heavy and walking it across the floor: [W] held pushes, step by step; let go and it stands. Where the floor catches it, it wants a heave or two
## (clicks). The player is behind it all the way, low, the view going with every step; it scrapes, it rocks, it is set down square.
##   var ok: bool = await VeilPushTask.run(world, {"thing": node, "to": Vector3, "yaw": 0.0 (world), "behind": [from, to] (where the feet are, world), "title": "...", "catches": [0.45], "look": 0.9})
## More: "key": "S" (it is PULLED: [S], walking backwards), "pose": Callable(share, rock) puts the thing there itself, "feet": Callable(share) -> world place of the feet, "len" (metres it counts as),
##   "tick": Callable(dt, share) for whoever helps, "keep": true = the caller keeps the control, "look_at": Callable. shove_back(share): something hits it from the other side.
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
var _back := 0.0
static var live: VeilPushTask                   ## the one that runs now


static func run(w: Node, opt: Dictionary) -> bool:
	var n := VeilPushTask.new()
	n.name = "PushTask"
	n.world = w
	n.o = opt
	live = n
	w.add_child(n)
	var ok: bool = await n._go()
	live = null
	n.queue_free()
	return ok


## The health bar and the things in hand give way to the line at the foot of the screen.
func _quiet_hud(on: bool) -> void:
	var hud = world.get("hud")
	if hud != null and is_instance_valid(hud) and hud.has_method("at_work"):
		hud.at_work(on)


func _exit_tree() -> void:
	_quiet_hud(false)


func _go() -> bool:
	var p: Node3D = world.player
	_quiet_hud(true)
	var cam: Camera3D = p.camera
	var thing: Node3D = o["thing"]
	var a: Vector3 = thing.global_position
	var b: Vector3 = o.get("to", a)
	var pose: Callable = o.get("pose", Callable())
	var feet_of: Callable = o.get("feet", Callable())
	var pull: bool = o.get("key", "W") == "S"
	var y0: float = thing.global_rotation.y
	var y1: float = o.get("yaw", y0)
	var feet: Array = o["behind"] if o.has("behind") else [feet_of.call(0.0), feet_of.call(1.0)]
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
	var len: float = o.get("len", a.distance_to(b))
	var gait := 0.0
	var foot := 1.0
	while share < 1.0 and is_inside_tree() and p.health > 0.0:
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		_t += dt
		_push = (Input.is_action_pressed("move_back" if pull else "move_forward") or Input.is_action_pressed("interact")) and _t > 0.25 or auto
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
		if _back > 0.0:                                            # knocked back: a smooth slide, whatever is pressed
			var cut := minf(_back, dt * 0.5)
			_back -= cut
			next = maxf(share - cut, 0.0)
			v = 0.0
		share = next
		var rock := sin(gait * 0.5) * 0.02 * clampf(v * 2.0, 0.0, 1.0) + sin(_t * 40.0) * 0.012 * _hot
		if pose.is_valid():
			pose.call(share, rock)
		else:
			thing.global_position = a.lerp(b, share) + Vector3(0, absf(rock) * 0.25, 0)
			thing.global_rotation = Vector3(0, lerp_angle(y0, y1, smoothstep(0.55, 1.0, share)) + rock, 0)
		if o.has("tick"):
			(o["tick"] as Callable).call(dt, share)
		if v > 0.12:
			if sin(gait) > 0.0 and foot < 0.0:
				Sfx.play("step", p.global_position, -5.0, randf_range(0.8, 0.95))
				if world.phase4 != null:
					world.phase4._play("drag", thing.global_position, -3.0)
		foot = sin(gait)
		# the body behind it
		var at: Vector3 = feet_of.call(share) if feet_of.is_valid() else (feet[0] as Vector3).lerp(feet[1], share)
		var step: Vector3 = ((at - p.global_position) * Vector3(1, 0, 1)).limit_length(3.0 * dt)
		p.global_position += step
		var to: Vector3 = ((o["look_at"] as Callable).call() if o.has("look_at") else thing.global_position + Vector3(0, float(o.get("look", 0.95)), 0)) - cam.global_position
		to = to.normalized()
		p.set_yaw_pitch(lerp_angle(p.rotation.y, atan2(-to.x, -to.z), minf(1.0, dt * 6.0)), lerpf(p.head.rotation.x, clampf(to.y, -0.5, 0.2) - 0.04 * drive, minf(1.0, dt * 8.0)))
		cam.v_offset = -0.34 * smoothstep(0.0, 1.0, low) + (0.03 * drive if v > 0.05 else 0.0)
		cam.h_offset = sin(gait * 0.5) * 0.03
		cam.rotation.z = sin(gait * 0.5) * 0.02
		_sheet.queue_redraw()
	var ok := share >= 1.0
	if ok and pose.is_valid():
		pose.call(1.0, 0.0)
		world._shake(cam, 0.3, 0.035)
	elif ok:
		thing.global_position = b
		thing.global_rotation = Vector3(0, y1, 0)
		world._shake(cam, 0.3, 0.035)
	if not o.get("keep", false):
		p.set_physics_process(true)
	var tw := cam.create_tween().set_parallel()
	tw.tween_property(cam, "v_offset", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "h_offset", 0.0, 0.5)
	tw.tween_property(cam, "rotation:z", 0.0, 0.5)
	p.look_enabled = true                              # (always: "keep" left the mouse dead for the rest of Chapter 9)
	if p.health > 0.0 and not o.get("keep", false):
		p.controls_enabled = true
	return ok


## Something throws itself at the other side: it slides back by that much.
func shove_back(much: float) -> void:
	_back = maxf(_back, much)
	_hot = 1.0
	world._shake(world.player.camera, 0.3, 0.04)


func _heave() -> void:
	if _stuck <= 0:
		return
	_stuck -= 1
	_hot = 1.0
	report["heaves"] += 1
	VeilCarSounds.play("heave", (o["thing"] as Node3D).global_position, 1.0, 0.85 + 0.07 * (3 - _stuck))
	world._shake(world.player.camera, 0.12, 0.018)


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and _stuck > 0:
		get_viewport().set_input_as_handled()
		_heave()


func _draw_it() -> void:
	var U := VeilMiniUI
	var caught: bool = _stuck > 0
	U.foot(_sheet, {"title": "IT'S CAUGHT!" if caught else String(o.get("title", "PUSH IT ACROSS")), "col": U.RED if caught else U.BRASS, "bars": [[share, U.BRASS]], "stop": "",
		"verb": "CLICK TO SHOVE" if caught else "HOLD TO %s" % ("PULL" if String(o.get("key", "W")) == "S" else "PUSH"), "held": _hot > 0.5, "key": "" if caught else String(o.get("key", "W")), "key_down": _push})
