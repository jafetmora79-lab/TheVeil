extends Node
class_name VeilBreakerPuzzle
## THE VEIL - the power cabinet of the maintenance station (owner's note #141): three breakers with three positions, each feeding more than one of the three lines. The main lever only holds when all
## three needles stand in the green; thrown too early it trips, and every breaker falls back. The needles and the switches are the cabinet's own; the dials on screen repeat them large.
## Each breaker's part in the three lines (FEED); GOAL is reached by one setting only: 2, 1, 1.
static var auto := false
const FEED := [[1, 0, 1], [1, 1, 0], [0, 2, 1]]
const GOAL := 3
const TOP := 6
signal moved(i: int, pos: int, lines: Array)
signal tripped
var pos := [0, 0, 0]
var tries := 0
var _c: Control
var _done := false
var _lock := 0.0
var _flash := 0.0
var _shown := [0.0, 0.0, 0.0]
var _pick := 0


func lines() -> Array:
	var out := [0, 0, 0]
	for i in 3:
		for k in 3:
			out[k] += int(pos[i]) * int(FEED[i][k])
	return out


func run() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_paint)
	layer.add_child(_c)
	var l := VeilUI.label("ALL THREE NEEDLES IN THE GREEN, THEN THE MAIN LEVER\n[1]  [2]  [3]  turn a breaker  (off - half - full)        [E]  pull the main lever", 17)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.05
	l.anchor_right = 0.95
	l.anchor_top = 0.88
	l.anchor_bottom = 0.88
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(l)
	var t := 0.0
	while not _done and is_inside_tree():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		_lock = maxf(_lock - dt, 0.0)
		_flash = maxf(_flash - dt, 0.0)
		var ln := lines()
		for k in 3:
			_shown[k] = lerpf(_shown[k], float(ln[k]), 1.0 - exp(-9.0 * dt))
		_c.queue_redraw()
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


func turn(i: int) -> void:
	if _lock > 0.0 or _done:
		return
	pos[i] = (int(pos[i]) + 1) % 3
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
	_flash = 0.5
	tripped.emit()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		for i in 3:
			if e.physical_keycode in [KEY_1 + i, KEY_KP_1 + i]:
				turn(i)
				get_viewport().set_input_as_handled()
				return
	if e.is_action_pressed("move_left"):
		_pick = posmod(_pick - 1, 3)
	elif e.is_action_pressed("move_right"):
		_pick = posmod(_pick + 1, 3)
	elif e.is_action_pressed("move_forward"):
		turn(_pick)
	elif e.is_action_pressed("interact"):
		pull()


func _paint() -> void:
	var w := _c.size
	if _flash > 0.0:
		_c.draw_rect(Rect2(Vector2.ZERO, w), Color(1, 1, 0.9, _flash * 0.5))
	var font := _c.get_theme_default_font()
	for k in 3:
		var c := Vector2(w.x * 0.5 + (k - 1) * 170.0, w.y * 0.7)
		_c.draw_circle(c, 62.0, Color(0.04, 0.04, 0.04, 0.82))
		var ang := func(v: float) -> float: return PI + PI * v / float(TOP)
		_c.draw_arc(c, 50.0, PI, TAU, 32, Color(0.7, 0.68, 0.6), 3.0)
		_c.draw_arc(c, 50.0, ang.call(GOAL - 0.45), ang.call(GOAL + 0.45), 12, Color(0.25, 0.85, 0.35), 9.0)
		var a: float = ang.call(float(_shown[k]))
		_c.draw_line(c, c + Vector2(cos(a), sin(a)) * 46.0, Color(0.95, 0.35, 0.25), 3.0)
		_c.draw_circle(c, 5.0, Color(0.8, 0.8, 0.8))
		var col := Color(1, 1, 1) if k == _pick else Color(0.75, 0.72, 0.64)
		_c.draw_string(font, c + Vector2(-50, 34), "%d   %s" % [k + 1, ["OFF", "HALF", "FULL"][pos[k]]], HORIZONTAL_ALIGNMENT_CENTER, 100, 17, col)
