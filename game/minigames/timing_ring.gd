extends Node
class_name VeilTimingRing
## THE VEIL - "now!": a ring closes on a circle; the click (or [E] / [Space]) has to come while it is on the bright band. Returns true when it did. One press counts; none at all is a miss.
##   var ok: bool = await VeilTimingRing.ask(world, "RUN", 1.6, 0.34)      seconds to close; the share of that time the band is open
static var auto := ""                    ## tests: "good" / "bad"
const R := 44.0
var _t := 0.0
var _secs := 1.6
var _band := 0.34
var _res := 0
var _c: Control
var _word := ""
var _late := 0.0


static func ask(world: Node, word: String, secs := 1.6, band := 0.34) -> bool:
	var r := VeilTimingRing.new()
	r.name = "TimingRing"
	r._secs = secs
	r._band = band
	r._word = word
	world.add_child(r)
	var ok: bool = await r._go()
	r._after()
	return ok


## What came of it stays on the screen for a moment (green, or red and shaking); the game goes on under it.
func _after() -> void:
	name = "TimingRingOver"
	set_process_input(false)
	while _late < 0.4 and is_inside_tree():
		await get_tree().process_frame
		_late += get_process_delta_time()
		_c.queue_redraw()
	queue_free()


func _go() -> bool:
	_c = VeilMiniUI.sheet(self, _draw_it)
	while _res == 0 and is_inside_tree():
		await get_tree().process_frame
		_t += get_process_delta_time()
		if auto == "good" and _open():
			_res = 1
		if _t >= _secs:
			_res = -1
		_c.queue_redraw()
	return _res == 1


func _open() -> bool:
	return _t >= _secs * (1.0 - _band) and _t < _secs


func _input(e: InputEvent) -> void:
	if _res != 0 or _t < 0.15:
		return
	var press: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT or e.is_action_pressed("interact") or e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE
	if press:
		_res = 1 if _open() else -1
		get_viewport().set_input_as_handled()


func _draw_it() -> void:
	var U := VeilMiniUI
	var c := U.snap(_c.size * Vector2(0.5, 0.6))
	var on := _open() and _res == 0
	var wide := 2.2 * R                                            # how far out the ring starts
	if _res != 0:
		_c.modulate.a = clampf(1.0 - _late / 0.4, 0.0, 1.0)
		if _res < 0:
			c += Vector2(randf_range(-5, 5), randf_range(-3, 3)) * _c.modulate.a
	var col := U.GREEN if _res > 0 else (U.RED if _res < 0 else U.BRASS)
	_c.draw_circle(c, R + wide * _band + 8.0, Color(0, 0, 0, 0.4))
	# the band it has to be in: a ring of blocks, lit while it is open
	var mid := R + wide * _band * 0.5
	for i in 32:
		var a := TAU * i / 32.0
		_c.draw_arc(c, mid, a + 0.02, a + TAU / 32.0 - 0.02, 3, Color(col, 1.0 if on or _res != 0 else 0.42), wide * _band - 2.0)
	_c.draw_arc(c, R + wide * _band + 2.0, 0.0, TAU, 48, U.INK, 4.0)
	# the middle: the mouse, to be clicked
	_c.draw_circle(c, R, U.INK)
	_c.draw_circle(c, R - 3.0, U.STEEL_HI)
	_c.draw_circle(c, R - 6.0, U.STEEL)
	U.mouse(_c, c + Vector2(0, 2.0 if on else 0.0), true, on)
	# what closes on it
	if _res == 0:
		var k := maxf(1.0 - _t / _secs, 0.0)
		var rr := R + wide * k
		_c.draw_arc(c, rr, 0.0, TAU, 64, U.INK, 10.0)
		_c.draw_arc(c, rr, 0.0, TAU, 64, Color.WHITE if on else U.RED, 5.0)
		for i in 4:                                                # (four teeth, turning in as it closes)
			var d := Vector2.from_angle(PI * 0.25 + i * PI * 0.5 + k * 1.6)
			_c.draw_line(c + d * (rr + 2.0), c + d * (rr + 14.0), U.INK, 10.0)
			_c.draw_line(c + d * (rr + 2.0), c + d * (rr + 12.0), Color.WHITE if on else U.RED, 5.0)
	var r := Rect2(Vector2(_c.size.x * 0.5 - 270, c.y + 128), Vector2(540, 84))
	if _res == 0:
		U.plate(_c, r)
		U.text(_c, r.position + Vector2(270, 26), _word, U.BRASS, 490)
		U.text(_c, r.position + Vector2(270, 58), "CLICK WHEN THE RING IS ON THE BAND", U.BONE, 510)
