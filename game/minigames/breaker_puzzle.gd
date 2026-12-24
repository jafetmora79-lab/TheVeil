extends Node
class_name VeilBreakerPuzzle
## THE VEIL - the power cabinet of the maintenance station (owner's note #141): three breakers with three positions, each feeding more than one of the three lines. The main lever only holds when all
## three needles stand in the green; thrown too early it trips, and every breaker falls back. Everything is worked with the mouse: click a breaker (the right button turns it back), click the lever; on
## the plate, or on the cabinet itself (`spots`). The wires on the plate show which breaker feeds which line.
## Each breaker's part in the three lines (FEED); GOAL is reached by one setting only: 2, 1, 1.
static var auto := false
const FEED := [[1, 0, 1], [1, 1, 0], [0, 2, 1]]
const GOAL := 3
const TOP := 6
const LEVER := 3
const SIZE := Vector2(840, 356)
signal moved(i: int, pos: int, lines: Array)
signal tripped
var pos := [0, 0, 0]
var tries := 0
var spots: Array = []                      ## the cabinet's own three switches and its lever (Node3D): they can be clicked too
var _c: Control
var _done := false
var _lock := 0.0
var _flash := 0.0
var _shown := [0.0, 0.0, 0.0]
var _vel := [0.0, 0.0, 0.0]
var _handle := [0.0, 0.0, 0.0]
var _pull := 0.0                           ## the lever on the plate, 0 up .. 1 down
var _hover := -1
var _pick := -1                            ## (keys or a pad: the arrows choose, [E] works it)
var _mouse := Vector2.ZERO


func lines() -> Array:
	var out := [0, 0, 0]
	for i in 3:
		for k in 3:
			out[k] += int(pos[i]) * int(FEED[i][k])
	return out


func run() -> void:
	_c = VeilMiniUI.sheet(self, _paint)
	var mode0 := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mouse = _c.get_viewport_rect().size * 0.5
	Input.warp_mouse(_mouse)
	var t := 0.0
	while not _done and is_inside_tree():
		await Game.clock.frame
		if not is_inside_tree():
			break
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE              # (back from the pause menu)
		var dt := minf(get_process_delta_time(), 0.05)
		_ease(dt)
		t += dt
		if auto and t > 0.25 and _lock <= 0.0:
			t = 0.0
			if pos != [2, 1, 1]:
				for i in 3:
					if pos[i] != [2, 1, 1][i]:
						turn(i)
						break
			else:
				pull()
	Input.mouse_mode = mode0
	_hover = -1
	# the lever goes down and the plate is seen lit before it leaves
	var s := 0.0
	while s < 0.45 and is_inside_tree():
		await Game.clock.frame
		s += get_process_delta_time()
		_ease(minf(get_process_delta_time(), 0.05))


func _ease(dt: float) -> void:
	_lock = maxf(_lock - dt, 0.0)
	_flash = maxf(_flash - dt, 0.0)
	var ln := lines()
	for k in 3:                                                      # the needles swing past and settle
		_vel[k] += ((float(ln[k]) - _shown[k]) * 130.0 - _vel[k] * 13.0) * dt
		_shown[k] += _vel[k] * dt
		_handle[k] = lerpf(_handle[k], float(pos[k]), 1.0 - exp(-16.0 * dt))
	_pull = move_toward(_pull, 1.0 if _done or _flash > 0.35 else 0.0, dt * 5.0)
	if not _done:
		_hover = at_point(_mouse)
	_c.queue_redraw()


func turn(i: int, by := 1) -> void:
	if _lock > 0.0 or _done:
		return
	pos[i] = posmod(int(pos[i]) + by, 3)
	_lock = 0.18
	moved.emit(i, pos[i], lines())


func pull() -> void:
	if _lock > 0.0 or _done:
		return
	if lines() == [GOAL, GOAL, GOAL]:
		_done = true
		return
	tries += 1
	pos = [0, 0, 0]
	_lock = 1.1
	_flash = 0.7
	tripped.emit()


func use(i: int, by := 1) -> void:
	if i == LEVER:
		pull()
	elif i >= 0:
		turn(i, by)


func _input(e: InputEvent) -> void:
	if _c == null or _done:
		return
	if e is InputEventMouseMotion:
		_mouse = (e as InputEventMouse).position
		_pick = -1
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_mouse = (e as InputEventMouse).position
		if e.pressed:
			use(at_point(_mouse), 1 if e.button_index == MOUSE_BUTTON_LEFT else -1)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("move_left"):
		_pick = posmod(_pick - 1, 4) if _pick >= 0 else LEVER
	elif e.is_action_pressed("move_right"):
		_pick = (_pick + 1) % 4
	elif e.is_action_pressed("interact") and _pick >= 0:
		use(_pick)
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ where things are on the plate
func plate_rect() -> Rect2:
	var w := _c.size
	return Rect2(VeilMiniUI.snap(Vector2((w.x - SIZE.x) * 0.5, w.y - SIZE.y - 14)), SIZE)


func gauge_at(k: int) -> Vector2:
	return plate_rect().position + Vector2(130 + k * 180, 122)


func breaker_rect(i: int) -> Rect2:
	return Rect2(plate_rect().position + Vector2(130 + i * 180 - 62, 206), Vector2(124, 100))


func lever_rect() -> Rect2:
	return Rect2(plate_rect().position + Vector2(630, 62), Vector2(170, 244))


## What is under a point of the screen: 0..2 a breaker, LEVER, -1 nothing.
func at_point(p: Vector2) -> int:
	if _c == null:
		return -1
	for i in 3:
		if breaker_rect(i).grow(4).has_point(p):
			return i
	if lever_rect().has_point(p):
		return LEVER
	if plate_rect().has_point(p):
		return -1
	var cam := get_viewport().get_camera_3d()
	var best := -1
	var near := 46.0
	for i in spots.size():
		var n := spots[i] as Node3D
		if cam and n and is_instance_valid(n) and not cam.is_position_behind(n.global_position):
			var d := cam.unproject_position(n.global_position).distance_to(p)
			if d < near:
				near = d
				best = i
	return best


# ------------------------------------------------------------------ drawn
func _paint() -> void:
	var U := VeilMiniUI
	if _flash > 0.4:
		_c.draw_rect(Rect2(Vector2.ZERO, _c.size), Color(1, 1, 0.9, (_flash - 0.4) * 1.6))
	var shake := Vector2(randf_range(-4, 4), randf_range(-3, 3)) if _flash > 0.35 else Vector2.ZERO
	_c.draw_set_transform(U.snap(shake))
	var pr := plate_rect()
	U.plate(_c, pr)
	U.badge(_c, pr.position + Vector2(310, 30), "LOAD ON THE LINES", 330)
	var ln := lines()
	var on := _hover if _hover >= 0 else _pick
	# the wires first, under everything: a breaker feeds the lines it is wired to
	for i in 3:
		for k in 3:
			var f := int(FEED[i][k])
			if f == 0:
				continue
			var a := Vector2(breaker_rect(i).get_center().x + (k - 1) * 22.0, breaker_rect(i).position.y)
			var b := gauge_at(k) + Vector2((i - 1) * 16.0, 40.0)
			var my := pr.position.y + 176.0 + i * 8.0
			var live: bool = int(pos[i]) > 0
			var col := U.BRASS if live else Color(0.3, 0.32, 0.33)
			if on == i:
				col = col.lightened(0.45)
			var path := PackedVector2Array([a, Vector2(a.x, my), Vector2(b.x, my), b])
			_c.draw_polyline(path, Color(0, 0, 0, 0.6), 3.0 + 3.0 * f, true)
			_c.draw_polyline(path, col, 2.5 * f, true)
	for k in 3:
		var g := gauge_at(k)
		U.dial(_c, g, 50.0, _shown[k] / float(TOP), (GOAL - 0.45) / TOP, (GOAL + 0.45) / TOP)
		U.lamp(_c, g + Vector2(74, -40), U.GREEN if int(ln[k]) <= GOAL else U.RED, int(ln[k]) >= GOAL)
	for i in 3:
		_breaker(i, on == i)
	_lever(on == LEVER, ln == [GOAL, GOAL, GOAL])
	# the one line that says what to do
	var at := pr.position + Vector2(pr.size.x * 0.5, pr.size.y - 26)
	if _flash > 0.0 or _lock > 0.4:
		U.text(_c, at, "IT TRIPPED.  THE LOAD WAS WRONG.", U.RED, pr.size.x - 60)
	elif on == LEVER:
		U.text(_c, at, "MAIN LEVER:  HOLDS WITH ALL NEEDLES IN THE GREEN", U.BONE, pr.size.x - 60)
	else:
		U.mouse(_c, pr.position + Vector2(74, pr.size.y - 27))
		U.text(_c, at + Vector2(24, 0), "CLICK THE BREAKERS:  EVERY NEEDLE IN THE GREEN", U.BONE, pr.size.x - 130)
	# on the cabinet itself, what the mouse is on
	if _hover >= 0 and _hover < spots.size() and not pr.has_point(_mouse):
		var cam := get_viewport().get_camera_3d()
		var q := U.snap(cam.unproject_position((spots[_hover] as Node3D).global_position))
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var e: Vector2 = q + s * 34.0
			_c.draw_line(e, e - Vector2(s.x * 14.0, 0), U.BRASS, 2.5, true)
			_c.draw_line(e, e - Vector2(0, s.y * 14.0), U.BRASS, 2.5, true)


## A breaker: a slot with three notches, a handle that stands in one of them.
func _breaker(i: int, hot: bool) -> void:
	var U := VeilMiniUI
	var r := breaker_rect(i)
	U.round_box(_c, r, Color(0.13, 0.145, 0.16) if hot else Color(0.07, 0.08, 0.09), 8, U.BRASS if hot else Color(1, 1, 1, 0.18), 2 if hot else 1)
	var slot := Rect2(r.position + Vector2(16, 12), Vector2(16, 76))
	U.round_box(_c, slot, U.INK, 8, Color(1, 1, 1, 0.12), 1)
	for n in 3:
		var y := r.position.y + 78 - n * 28
		var here: bool = int(pos[i]) == n
		U.text(_c, Vector2(r.position.x + 80, y), ["OFF", "HALF", "FULL"][n], (U.BRASS if n > 0 else U.BONE) if here else Color(0.42, 0.44, 0.45), 72, 18)
	var hy: float = r.position.y + 78 - _handle[i] * 28.0
	U.round_box(_c, Rect2(r.position.x + 9, hy - 9, 30, 18), U.RED if int(pos[i]) == 0 else U.BRASS, 5, Color(0, 0, 0, 0.6), 1, 4)
	for k in 3:
		U.box(_c, Rect2(r.position.x + 17, hy - 4 + k * 4, 14, 1), Color(0, 0, 0, 0.45))


## The main lever: a quadrant, an arm, a red grip.
func _lever(hot: bool, ready: bool) -> void:
	var U := VeilMiniUI
	var r := lever_rect()
	U.round_box(_c, r, Color(0.13, 0.145, 0.16) if hot else Color(0.07, 0.08, 0.09), 8, U.BRASS if hot else Color(1, 1, 1, 0.18), 2 if hot else 1)
	U.lamp(_c, r.position + Vector2(r.size.x - 22, 22), U.GREEN, ready or _done, 8.0)
	U.lamp(_c, r.position + Vector2(22, 22), U.RED, not (ready or _done), 8.0)
	var hub := r.position + Vector2(r.size.x * 0.5, 134)
	var a := lerpf(-PI * 0.5 - 0.25, PI * 0.5 - 0.35, _pull * _pull)
	var tip := hub + Vector2.from_angle(a) * 78.0
	_c.draw_arc(hub, 78.0, -PI * 0.5 - 0.25, PI * 0.5 - 0.35, 40, Color(1, 1, 1, 0.12), 3.0, true)
	_c.draw_line(hub, tip, Color(0, 0, 0, 0.6), 14.0, true)
	_c.draw_line(hub, tip, U.DIM, 9.0, true)
	_c.draw_circle(hub, 16.0, U.INK, true, -1.0, true)
	_c.draw_circle(hub, 12.0, U.STEEL_HI, true, -1.0, true)
	var side := Vector2.from_angle(a + PI * 0.5)
	for q in [[Color(0, 0, 0, 0.6), 22.0], [U.RED.lightened(0.12 if hot else 0.0), 17.0]]:                # its red grip
		_c.draw_line(tip - side * 24.0, tip + side * 24.0, q[0], q[1], true)
		_c.draw_circle(tip - side * 24.0, float(q[1]) * 0.5, q[0], true, -1.0, true)
		_c.draw_circle(tip + side * 24.0, float(q[1]) * 0.5, q[0], true, -1.0, true)
