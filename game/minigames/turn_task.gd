extends Node
class_name VeilTurnTask
## THE VEIL - a crank, a wheel, a winch the player turns by its handle: the view goes to it once and then stands STILL, the cursor comes up, and the red knob is taken hold of (left button) and led round and
## round, either way; the thing itself can be taken hold of too. How far it has turned IS where the handle stands: led back, or let go, it runs back. Holding [E] winds it, slowly (a pad, a sore wrist). S lets go of it.
## (It used to follow every movement of the mouse, with the view swimming along: the owner found it dizzying.)
##   var done: bool = await VeilTurnTask.run(world, {"look": Vector3, "turns": 5.0, "title": "...", "on_turn": Callable(share 0..1), "sound": ..., "back": 0.06, "from": 0.0})
static var auto := false                 ## tests: it turns by itself
const RADIUS := 124.0                    ## of the wheel on the screen
const ARM := 92.0                        ## where the knob sits on it
const REST := -PI * 0.5                  ## it hangs at the top when it has not been turned
const HEAVY := TAU * 1.7                 ## the fastest it goes round, a second
const SETTLE := 0.8                      ## the view is still after this
var _o := {}
var _world: Node
var _share := 0.0
var _sign := 0.0
var _hub := Vector2.INF                  ## what the hand goes round (INF: it holds nothing)
var _grip := 0.0                         ## the hand's angle there, last seen
var _want := 0.0                         ## what the hand has turned and the wheel has not yet
var _mouse := Vector2.ZERO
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
	var looked: bool = p.look_enabled
	p.look_enabled = false
	_ring = VeilMiniUI.sheet(self, _draw_ring)
	var mode0 := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mouse = knob() + Vector2(46, 34)
	Input.warp_mouse(_mouse)
	var cam: Camera3D = p.camera
	var fov0 := cam.fov
	var on: Callable = _o.get("on_turn", Callable())
	var age := 0.0
	while _end == 0 and is_inside_tree() and p.health > 0.0:
		await Game.clock.frame
		if not is_inside_tree():
			return false
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE              # (back from the pause menu)
			_hub = Vector2.INF
		var dt := minf(get_process_delta_time(), 0.05)
		age += dt
		if age < SETTLE:
			var v: Vector3 = ((_o["look"] as Vector3) - cam.global_position).normalized()
			var k := 1.0 - exp(-7.0 * dt)
			p.set_yaw_pitch(lerp_angle(p.rotation.y, atan2(-v.x, -v.z), k), lerpf(p.head.rotation.x, clampf(asin(v.y), -0.9, 0.5), k))
			cam.fov = lerpf(cam.fov, fov0 * 0.9, k)
		_idle += dt
		if auto:
			_wind(TAU * 3.0 * dt * _way())
		elif _hub != Vector2.INF:
			var d := clampf(_want, -HEAVY * dt, HEAVY * dt)
			_want -= d
			if absf(d) > 0.0001:
				_wind(d)
		elif Input.is_action_pressed("interact") and age > 0.5:
			_wind(TAU * 0.55 * dt * _way())
		elif _idle > 0.35 and _share > 0.0 and _share < 1.0:
			_share = maxf(_share - float(_o.get("back", 0.05)) * dt, 0.0)      # its own weight takes some back
		if Input.is_action_just_pressed("move_back") and age > 0.4 and not auto:
			_end = -1
		if on.is_valid():
			on.call(_share)
		var half := _share * _turns() * 2.0
		if half >= _tick_at + 1.0:                                       # a clank every half turn
			_tick_at = floorf(half)
			Sfx.play(String(_o.get("sound", "door_close")), _o["look"], -6.0, float(_o.get("pitch", 1.5)) + randf_range(-0.08, 0.08))
		elif half < _tick_at:
			_tick_at = floorf(half)
		Input.set_default_cursor_shape(Input.CURSOR_DRAG if _hub != Vector2.INF else (Input.CURSOR_POINTING_HAND if _hub_at(_mouse) != Vector2.INF else Input.CURSOR_ARROW))
		_ring.queue_redraw()
		if _share >= 1.0:
			_end = 1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode = mode0
	cam.fov = fov0
	p.look_enabled = looked
	p.controls_enabled = p.health > 0.0
	return _end == 1


func _turns() -> float:
	return float(_o.get("turns", 4.0))


func _way() -> float:
	return _sign if _sign != 0.0 else 1.0


## Turned by `a`: the first way it is led is the way it goes; the other way takes it back.
func _wind(a: float) -> void:
	_idle = 0.0
	if _sign == 0.0 or _share <= 0.0:
		_sign = signf(a)
	_share = clampf(_share + a * _sign / TAU / _turns(), 0.0, 1.0)


## Where the handle stands.
func angle() -> float:
	return REST + _way() * _share * _turns() * TAU


func hub() -> Vector2:
	return VeilMiniUI.snap(_ring.size * Vector2(0.74, 0.42))


func knob() -> Vector2:
	return hub() + Vector2.from_angle(angle()) * ARM


## What a hand at `m` takes hold of: the wheel on the screen, or the thing itself, in the middle of the view. INF: neither.
func _hub_at(m: Vector2) -> Vector2:
	var d := m.distance_to(hub())
	if d > 18.0 and d < RADIUS + 26.0:
		return hub()
	if _world == null:
		return Vector2.INF
	var cam: Camera3D = _world.player.camera
	var it: Vector2 = cam.unproject_position(_o["look"]) if not cam.is_position_behind(_o["look"]) else _ring.size * 0.5
	d = m.distance_to(it)
	return it if d > 12.0 and d < 170.0 else Vector2.INF


func _input(e: InputEvent) -> void:
	if _end != 0 or _ring == null:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_mouse = (e as InputEventMouse).position
		_hub = _hub_at(_mouse) if e.pressed else Vector2.INF
		_want = 0.0
		if _hub != Vector2.INF:
			_grip = (_mouse - _hub).angle()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		_mouse = (e as InputEventMouse).position
		if _hub != Vector2.INF and _mouse.distance_to(_hub) > 10.0:       # (right at the hub a hair is half a turn)
			var h := (_mouse - _hub).angle()
			_want = clampf(_want + wrapf(h - _grip, -PI, PI), -PI, PI)
			_grip = h
		get_viewport().set_input_as_handled()


func _draw_ring() -> void:
	var U := VeilMiniUI
	var w := _ring.size
	# the wheel: a rim of notches that light as it is wound, an arm, and the knob to take hold of
	var c := hub()
	var held := _hub != Vector2.INF
	_ring.draw_circle(c + Vector2(4, 6), RADIUS + 16.0, Color(0, 0, 0, 0.4))
	_ring.draw_circle(c, RADIUS + 14.0, U.INK)
	_ring.draw_circle(c, RADIUS + 11.0, U.BRASS_LO)
	_ring.draw_circle(c, RADIUS + 7.0, Color(0.075, 0.082, 0.088))
	for i in 36:
		var a := -PI * 0.5 + TAU * i / 36.0
		_ring.draw_arc(c, RADIUS, a + 0.025, a + TAU / 36.0 - 0.025, 3, U.BRASS if _share * 36.0 > i + 0.05 else Color(0.2, 0.215, 0.22), 9.0)
	var ang := angle()
	var d := Vector2.from_angle(ang)
	var kn := c + d * ARM
	_ring.draw_line(c - d * 26.0, kn, U.INK, 24.0)
	_ring.draw_line(c - d * 24.0, kn, U.DIM, 16.0)
	_ring.draw_line(c - d * 24.0, kn, U.STEEL_HI, 6.0)
	_ring.draw_circle(c, 20.0, U.INK)
	_ring.draw_circle(c, 16.0, U.STEEL_HI)
	U.screw(_ring, c, ang)
	var near := _hub_at(_mouse) == c
	_ring.draw_circle(kn, 25.0, U.BONE if held or near else U.INK)
	_ring.draw_circle(kn, 21.0, U.INK)
	_ring.draw_circle(kn, 18.0, U.RED if held else U.RED.darkened(0.2))
	_ring.draw_circle(kn + Vector2(-5, -6), 5.0, Color(1, 1, 1, 0.5))
	if not held and _idle > 0.6:                                      # which way: an arrow runs on from the knob until it is taken hold of
		var t := fmod(Time.get_ticks_msec() * 0.0012, 1.0)
		for i in 3:
			var b := ang + _way() * (0.42 + 0.3 * i + 0.3 * t)
			_ring.draw_circle(c + Vector2.from_angle(b) * ARM, 6.0 - i, Color(U.BONE, 0.75 - 0.2 * i))
	var r := Rect2(U.snap(Vector2(w.x * 0.5 - 330, w.y - 152)), Vector2(660, 138))
	U.plate(_ring, r)
	var x := r.position.x + 330
	U.text(_ring, Vector2(x, r.position.y + 28), String(_o.get("title", "TURN IT")), U.BRASS, 600)
	U.meter(_ring, Rect2(Vector2(x - 270, r.position.y + 48), Vector2(540, 24)), _share, U.GREEN if _share > 0.97 else (U.BRASS if _idle < 0.35 else U.RED))
	U.mouse(_ring, Vector2(x - 250, r.position.y + 104), true, held)
	U.text(_ring, Vector2(x - 40, r.position.y + 104), "GRAB THE HANDLE, SPIN IT", U.BONE, 380)
	U.key(_ring, Vector2(x + 186, r.position.y + 104), "S")
	U.text(_ring, Vector2(x + 250, r.position.y + 104), "STOP", U.DIM, 90)
