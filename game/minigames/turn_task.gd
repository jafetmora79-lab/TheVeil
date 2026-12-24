extends Node
class_name VeilTurnTask
## THE VEIL - a crank, a wheel, a winch the player turns by its own handle. They step up to it, the camera stands square before it with the thing in the middle and does not move again; the handle of the MODEL is
## taken hold of with the left button and led round, either way. Nothing is drawn over it but a line at the foot of the screen. (There was a wheel on the screen
## beside the real one: the owner wanted the real one.) How far it has turned IS where the handle stands: led back, or let go, it runs back. Holding [E] winds it, slowly (a pad, a sore wrist). S lets go of it.
##   var done: bool = await VeilTurnTask.run(world, {"part": Node3D, "grip": Vector3, "rim": true, "turns": 5.0, "title": "...", "on_turn": Callable(share 0..1), "sound": ..., "back": 0.06, "from": 0.0})
##   part: what goes round, about its own z, which stands out towards the player; grip: the middle of its handle, in its own space; rim: it can be taken by the rim too. The task turns the part ITSELF: on_turn is for
##   what goes with it (a drum, a gate).
static var auto := false                 ## tests: it turns by itself
const GRIP_WHEEL := Vector3(0.40124, 0.12412, 0.13)       ## of a wheel with radius 0.42 (make_places_b.py `wheel`: the grip stands at 0.3 rad); others in proportion
const GRIP_CRANK := Vector3(0.0, -0.35, 0.195)
const FOV := 60.0
const FILL := 0.64                       ## how much of the half height of the picture the handle's circle takes
const HEAVY := TAU * 1.7                 ## the fastest it goes round, a second
var _o := {}
var _world: Node
var _part: Node3D
var _share := 0.0
var _sign := 0.0
var _held := false
var _grip := 0.0                         ## the hand's angle round the hub, last seen
var _want := 0.0                         ## what the hand has turned and the wheel has not yet
var _mouse := Vector2.ZERO
var _idle := 0.0
var _tick_at := 0.0
var _ready_to := false                   ## the view stands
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


func _axis() -> Vector3:
	return _part.global_basis.z.normalized()


func _at() -> Vector3:
	return _o.get("grip", GRIP_WHEEL)


## Where the camera stands: on the axis, so far off that the handle's circle fills FILL of the picture.
func stand() -> Vector3:
	var g := _at()
	return _part.global_position + _axis() * (Vector2(g.x, g.y).length() / (FILL * tan(deg_to_rad(FOV * 0.5))) + g.z)


func _go() -> bool:
	var p: Node3D = _world.player
	_part = _o["part"]
	_share = float(_o.get("from", 0.0))
	p.controls_enabled = false
	p.velocity = Vector3.ZERO
	var looked: bool = p.look_enabled
	p.look_enabled = false
	var cam: Camera3D = p.camera
	var fov0 := cam.fov
	var eye := stand()
	_make_way(eye)
	# up to it, going down to its height on the way
	var drop := maxf(cam.global_position.y - cam.v_offset - eye.y, 0.01)
	await VeilSceneWalk.lead(_world, [Vector3(eye.x, p.global_position.y, eye.z)], _part.global_position, 1.9, drop)
	if not is_inside_tree() or not is_instance_valid(_part):
		return false
	p.controls_enabled = false
	_ring = VeilMiniUI.sheet(self, _draw_line)
	var on: Callable = _o.get("on_turn", Callable())
	var mode0 := Input.mouse_mode
	var age := 0.0
	var h0 := cam.h_offset
	var yaw := atan2(_axis().x, _axis().z)
	while _end == 0 and is_inside_tree() and p.health > 0.0:
		await Game.clock.frame
		if not is_inside_tree():
			break
		var dt := minf(get_process_delta_time(), 0.05)
		age += dt
		if not _ready_to:                                                # square before it, then still
			var k := smoothstep(0.0, 1.0, minf(age / 0.55, 1.0))
			p.set_yaw_pitch(lerp_angle(p.rotation.y, yaw, k), lerpf(p.head.rotation.x, 0.0, k))
			cam.fov = lerpf(fov0, FOV, k)
			var off := eye - (cam.global_position)
			cam.v_offset = lerpf(cam.v_offset, off.y, k)
			cam.h_offset = lerpf(h0, off.dot(cam.global_basis.x), k)
			if k >= 1.0:
				_ready_to = true
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				_mouse = knob() + Vector2(34, 26)
				Input.warp_mouse(_mouse)
		elif Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE              # (back from the pause menu)
			_held = false
		_idle += dt
		if not _ready_to:
			pass
		elif auto:
			_wind(TAU * 3.0 * dt * _way())
		elif _held:
			var d := clampf(_want, -HEAVY * dt, HEAVY * dt)
			_want -= d
			if absf(d) > 0.0001:
				_wind(d)
		elif Input.is_action_pressed("interact") and age > 0.9:
			_wind(TAU * 0.55 * dt * _way())
		elif _idle > 0.35 and _share > 0.0 and _share < 1.0:
			_set_share(_share - float(_o.get("back", 0.05)) * dt)              # its own weight takes some back
		if Input.is_action_just_pressed("move_back") and _ready_to and not auto:
			_end = -1
		if on.is_valid():
			on.call(_share)
		var half := _share * _turns() * 2.0
		if half >= _tick_at + 1.0:                                       # a clank every half turn
			_tick_at = floorf(half)
			Sfx.play(String(_o.get("sound", "door_close")), _part.global_position, -6.0, float(_o.get("pitch", 1.5)) + randf_range(-0.08, 0.08))
		elif half < _tick_at:
			_tick_at = floorf(half)
		Input.set_default_cursor_shape(Input.CURSOR_DRAG if _held else (Input.CURSOR_POINTING_HAND if _takes(_mouse) else Input.CURSOR_ARROW))
		_ring.queue_redraw()
		if _share >= 1.0:
			_end = 1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode = mode0
	if is_instance_valid(cam) and cam.is_inside_tree():
		var tw := cam.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(cam, "fov", fov0, 0.4)
		tw.tween_property(cam, "v_offset", 0.0, 0.4)
		tw.tween_property(cam, "h_offset", h0, 0.4)
	if is_instance_valid(p):
		p.look_enabled = looked
		p.controls_enabled = p.health > 0.0
	return _end == 1


## Whoever stands where the player has to stand, or before the wheel, goes a step aside.
func _make_way(eye: Vector3) -> void:
	var side := _axis().cross(Vector3.UP).normalized()
	for k in _world.animators:
		var an = _world.animators[k]
		if an == null or not is_instance_valid(an) or not is_instance_valid(an.root) or not an.root.is_visible_in_tree():
			continue
		var at: Vector3 = an.root.global_position
		var near := Geometry3D.get_closest_point_to_segment(at, Vector3(eye.x, at.y, eye.z) + _axis() * 0.4, Vector3(_part.global_position.x, at.y, _part.global_position.z))
		if absf(at.y - _world.player.global_position.y) < 1.0 and at.distance_to(near) < 0.8:
			var s := 1.0 if (at - near).dot(side) >= 0.0 else -1.0
			an.walk_to([near + side * s * 1.4 + _axis() * 0.5], 1.6)


func _turns() -> float:
	return float(_o.get("turns", 4.0))


func _way() -> float:
	return _sign if _sign != 0.0 else 1.0


## Turned by `a` (as seen: clockwise is more): the first way it is led is the way it goes; the other way takes it back.
func _wind(a: float) -> void:
	_idle = 0.0
	if _sign == 0.0 or _share <= 0.0:
		_sign = signf(a)
	_set_share(_share + a * _sign / TAU / _turns())


func _set_share(to: float) -> void:
	to = clampf(to, 0.0, 1.0)
	if _part != null:
		_part.rotation.z = wrapf(_part.rotation.z - (to - _share) * _way() * _turns() * TAU, -PI, PI)
	_share = to


func handle() -> Vector3:
	return _part.to_global(_at())


## On the screen: the middle of the handle's circle, and the handle.
func hub() -> Vector2:
	return _world.player.camera.unproject_position(_part.to_global(Vector3(0, 0, _at().z)))


func knob() -> Vector2:
	return _world.player.camera.unproject_position(handle())


## Where the handle stands, as seen.
func angle() -> float:
	return (knob() - hub()).angle()


## Does a hand at `m` take hold: of the handle, or of the rim.
func _takes(m: Vector2) -> bool:
	if _part == null or not _ready_to:
		return false
	var r := knob().distance_to(hub())
	if m.distance_to(knob()) < maxf(r * 0.34, 44.0):
		return true
	return bool(_o.get("rim", false)) and absf(m.distance_to(hub()) - r) < r * 0.24


func _input(e: InputEvent) -> void:
	if _end != 0 or _ring == null or not _ready_to:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_mouse = (e as InputEventMouse).position
		_held = e.pressed and _takes(_mouse)
		_want = 0.0
		_grip = (_mouse - hub()).angle()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		_mouse = (e as InputEventMouse).position
		if _held and _mouse.distance_to(hub()) > 14.0:                   # (right at the hub a hair is half a turn)
			var h := (_mouse - hub()).angle()
			_want = clampf(_want + wrapf(h - _grip, -PI, PI), -PI, PI)
			_grip = h
		get_viewport().set_input_as_handled()


## One line at the foot of the screen, and, until it is taken hold of, a ring that breathes round the real handle.
func _draw_line() -> void:
	var U := VeilMiniUI
	var w := _ring.size
	if _ready_to and _part != null and not _held and _idle > 0.2:
		var near := _takes(_mouse)
		var q := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		_ring.draw_arc(knob(), 40.0 + 5.0 * q, 0.0, TAU, 28, U.INK, 7.0)
		_ring.draw_arc(knob(), 40.0 + 5.0 * q, 0.0, TAU, 28, U.BONE if near else Color(U.BRASS, 0.55 + 0.45 * q), 3.0)
	var r := Rect2(U.snap(Vector2(w.x * 0.5 - 400, w.y - 84)), Vector2(800, 74))
	U.plate(_ring, r)
	var y := r.position.y
	U.text(_ring, Vector2(r.position.x + 212, y + 22), String(_o.get("title", "TURN IT")), U.BRASS, 370)
	U.meter(_ring, Rect2(Vector2(r.position.x + 30, y + 42), Vector2(364, 16)), _share, U.GREEN if _share > 0.97 else (U.BRASS if _idle < 0.35 else U.RED))
	U.mouse(_ring, Vector2(r.position.x + 434, y + 37), true, _held)
	U.text(_ring, Vector2(r.position.x + 550, y + 37), "GRAB AND SPIN", U.BONE, 196)
	U.key(_ring, Vector2(r.position.x + 684, y + 37), "S")
	U.text(_ring, Vector2(r.position.x + 748, y + 37), "STOP", U.DIM, 84)
