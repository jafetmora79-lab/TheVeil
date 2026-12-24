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
	_ring = VeilMiniUI.sheet(self, _draw_ring)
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
	var U := VeilMiniUI
	var w := _ring.size
	var r := Rect2(U.snap(Vector2(w.x * 0.5 - 330, w.y - 190)), Vector2(660, 176))
	U.plate(_ring, r)
	# the crank: a wheel of notches that light as it is wound, an arm that goes with the hand
	var c := r.position + Vector2(98, 88)
	_ring.draw_circle(c, RADIUS + 14.0, U.INK)
	_ring.draw_circle(c, RADIUS + 11.0, U.BRASS_LO)
	_ring.draw_circle(c, RADIUS + 7.0, Color(0.075, 0.082, 0.088))
	for i in 24:
		var a := -PI * 0.5 + TAU * i / 24.0
		_ring.draw_arc(c, RADIUS + 1.0, a + 0.03, a + TAU / 24.0 - 0.03, 3, U.BRASS if _share * 24.0 > i + 0.05 else Color(0.2, 0.215, 0.22), 8.0)
	var d := Vector2.from_angle(_hand)
	var knob := c + d * (RADIUS - 20.0)
	_ring.draw_line(c - d * 14.0, knob, U.INK, 16.0)
	_ring.draw_line(c - d * 13.0, knob, U.DIM, 10.0)
	_ring.draw_circle(c, 13.0, U.INK)
	_ring.draw_circle(c, 10.0, U.STEEL_HI)
	U.screw(_ring, c, _hand)
	_ring.draw_circle(knob, 13.0, U.INK)
	_ring.draw_circle(knob, 10.0, U.RED if _idle < 0.3 else U.RED.darkened(0.25))
	_ring.draw_circle(knob + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.5))
	var x := r.position.x + 420
	U.text(_ring, Vector2(x, r.position.y + 32), String(_o.get("title", "TURN IT")), U.BRASS, 430)
	U.meter(_ring, Rect2(Vector2(x - 210, r.position.y + 54), Vector2(420, 24)), _share, U.GREEN if _share > 0.97 else (U.BRASS if _idle < 0.35 else U.RED))
	# the mouse goes round until the hand has found it
	var t := Time.get_ticks_msec() * 0.006
	U.mouse(_ring, Vector2(x - 180, r.position.y + 124), false, false, Vector2(cos(t), sin(t)) * (9.0 if _idle > 0.3 else 0.0))
	U.text(_ring, Vector2(x - 40, r.position.y + 124), "ROUND AND ROUND", U.BONE, 230)
	U.key(_ring, Vector2(x + 106, r.position.y + 124), "S")
	U.text(_ring, Vector2(x + 168, r.position.y + 124), "STOP", U.DIM, 90)
