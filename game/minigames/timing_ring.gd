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


static func ask(world: Node, word: String, secs := 1.6, band := 0.34) -> bool:
	var r := VeilTimingRing.new()
	r.name = "TimingRing"
	r._secs = secs
	r._band = band
	r._word = word
	world.add_child(r)
	var ok: bool = await r._go()
	r.queue_free()
	return ok


func _go() -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 11
	add_child(layer)
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw_it)
	layer.add_child(_c)
	var l := VeilUI.label(_word + "\nLEFT CLICK when the ring meets the circle", 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = 0.82
	l.anchor_bottom = 0.82
	layer.add_child(l)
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
	var c := _c.size * Vector2(0.5, 0.64)
	var on := _open()
	var wide := 2.2 * R                                            # how far out the ring starts
	_c.draw_circle(c, R, Color(0, 0, 0, 0.45))
	_c.draw_arc(c, R + wide * _band * 0.5, 0.0, TAU, 48, Color(0.95, 0.85, 0.5, 0.75 if on else 0.35), wide * _band)
	_c.draw_arc(c, R + wide * maxf(1.0 - _t / _secs, 0.0), 0.0, TAU, 48, Color(1, 1, 1) if on else Color(0.8, 0.3, 0.26), 4.0)
