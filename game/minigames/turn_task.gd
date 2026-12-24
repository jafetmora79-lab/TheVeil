extends Node
class_name VeilTurnTask
## THE VEIL - a crank, a wheel, a winch the player turns with their own hand (owner's notes #152, #156): the view goes to it, and the mouse is moved round and round (either way). Each full circle
## of the hand is a turn of the thing; let go and its weight takes some of it back. Holding [E] turns it too, slowly (a pad, a sore wrist). S lets go of it.
##   var done: bool = await VeilTurnTask.run(world, {"look": Vector3, "turns": 5.0, "title": "...", "on_turn": Callable(share 0..1), "sound": ..., "back": 0.06, "from": 0.0})
static var auto := false                 ## tests: it turns by itself
const RADIUS := 62.0
var _o := {}
var _world: Node
var _share := 0.0
var _heading := INF
var _sign := 0.0
var _acc := Vector2.ZERO
var _hand := 0.0
var _speed := 0.0
var _idle := 0.0
var _tick_at := 0.0
var _ring: Control
var _end := 0


static func run(world: Node, o: Dictionary) -> bool:
	var t := VeilTurnTask.new()
	t.name = "TurnTask"
	t._world = world
	t._o = o
	world.add_child(t)
	var r: bool = await t._go()
	t.queue_free()
	return r


func _go() -> bool:
	var p: Node3D = _world.player
	_share = float(_o.get("from", 0.0))
	p.controls_enabled = false
	p.velocity = Vector3.ZERO
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_ring = Control.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	layer.add_child(_ring)
	var l := VeilUI.label(String(_o.get("title", "TURN IT")) + "\nMOVE THE MOUSE ROUND AND ROUND      [S] let go", 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = 0.86
	l.anchor_bottom = 0.86
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(l)
	var cam: Camera3D = p.camera
	var fov0 := cam.fov
	var on: Callable = _o.get("on_turn", Callable())
	var turns := float(_o.get("turns", 4.0))
	var age := 0.0
	while _end == 0 and is_inside_tree() and p.health > 0.0:
		await get_tree().process_frame
		var dt := minf(get_process_delta_time(), 0.05)
		age += dt
		var v: Vector3 = ((_o["look"] as Vector3) - cam.global_position).normalized()
		var k := 1.0 - exp(-6.0 * dt)
		p.set_yaw_pitch(lerp_angle(p.rotation.y, atan2(-v.x, -v.z), k), lerpf(p.head.rotation.x, clampf(asin(v.y), -0.9, 0.5), k))
		cam.fov = lerpf(cam.fov, fov0 * 0.86, k)
		_idle += dt
		if auto:
			_add(TAU * 3.0 * dt)
		elif Input.is_action_pressed("interact") and age > 0.5:
			_add(TAU * 0.55 * dt)
		elif _idle > 0.35 and _share > 0.0 and _share < 1.0:
			_share = maxf(_share - float(_o.get("back", 0.05)) * dt, 0.0)      # its own weight takes some back
		if Input.is_action_just_pressed("move_back") and age > 0.4 and not auto:
			_end = -1
		if on.is_valid():
			on.call(_share)
		if _share * turns * 2.0 >= _tick_at + 1.0:                       # a clank every half turn
			_tick_at = floorf(_share * turns * 2.0)
			Sfx.play(String(_o.get("sound", "door_close")), _o["look"], -6.0, float(_o.get("pitch", 1.5)) + randf_range(-0.08, 0.08))
		elif _share * turns * 2.0 < _tick_at:
			_tick_at = floorf(_share * turns * 2.0)
		_ring.queue_redraw()
		if _share >= 1.0:
			_end = 1
	cam.fov = fov0
	p.controls_enabled = p.health > 0.0
	return _end == 1


func _add(a: float) -> void:
	_idle = 0.0
	_hand += a * (1.0 if _sign >= 0.0 else -1.0)
	_share = minf(_share + a / TAU / float(_o.get("turns", 4.0)), 1.0)


func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseMotion) or _end != 0:
		return
	_acc += (e as InputEventMouseMotion).relative
	if _acc.length() < 9.0:
		return
	var h := _acc.angle()
	_acc = Vector2.ZERO
	if _heading != INF:
		var d := wrapf(h - _heading, -PI, PI)
		if absf(d) < 1.7 and absf(d) > 0.02:
			if _sign == 0.0 or signf(d) == _sign:
				_sign = signf(d)
				_add(absf(d))
			else:
				_sign = signf(d)                     # turned about: it starts to count from here
	_heading = h


func _draw_ring() -> void:
	var c := _ring.size * Vector2(0.5, 0.66)
	_ring.draw_arc(c, RADIUS, 0.0, TAU, 48, Color(0, 0, 0, 0.55), 12.0)
	_ring.draw_arc(c, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * _share, 48, Color(0.9, 0.82, 0.55), 6.0)
	_ring.draw_circle(c + Vector2(cos(_hand), sin(_hand)) * RADIUS, 9.0, Color(1, 1, 1))
