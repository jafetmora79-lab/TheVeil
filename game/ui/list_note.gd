extends Control
class_name VeilListNote
## A slip of paper on the left of the screen: what is still to get, each line ticked and struck through once it is in the bag. Shown by hud.show_list (the shopping of Chapter 2).

const W := 392.0
const PAD := 20.0
const ROW := 66.0
const PAPER := Color(0.93, 0.90, 0.80)
const INK := Color(0.13, 0.13, 0.17)
const PEN := Color(0.72, 0.13, 0.12)

var wanted := false
var head := ""
var rows: Array = []
var foot := ""
var ready_to_pay := false
var _tick := {}                      ## row -> how far its tick is drawn, 0 .. 1
var _t := 0.0


func write(p_head: String, p_rows: Array, p_foot: String, p_ready: bool) -> void:
	head = p_head
	for i in p_rows.size():
		if not _tick.has(i) or not p_rows[i][0]:
			_tick[i] = 1.0 if p_rows[i][0] and rows.is_empty() else 0.0
	rows = p_rows
	foot = p_foot
	ready_to_pay = p_ready
	position = Vector2(34, 118)
	size = Vector2(W, 54.0 + rows.size() * ROW + 48.0)
	queue_redraw()


func _process(d: float) -> void:
	if not visible:
		return
	_t += d
	for i in rows.size():
		if rows[i][0] and _tick[i] < 1.0:
			_tick[i] = minf(1.0, _tick[i] + d * 2.6)
			queue_redraw()
	if ready_to_pay:
		queue_redraw()


func _draw() -> void:
	var f: Font = VeilUI.font() if VeilUI.font() != null else get_theme_default_font()
	draw_rect(Rect2(Vector2(4, 5), size), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for y in range(1, int((size.y - 48.0) / 33.0)):                   # ruled
		draw_line(Vector2(8, 42 + y * 33.0), Vector2(W - 8, 42 + y * 33.0), Color(0.45, 0.55, 0.7, 0.22), 1.0)
	draw_line(Vector2(PAD, 42), Vector2(W - PAD, 42), Color(INK, 0.6), 2.0)
	draw_string(f, Vector2(PAD, 33), head, HORIZONTAL_ALIGNMENT_LEFT, W - PAD * 2, 26, INK)
	for i in rows.size():
		var y := 52.0 + i * ROW
		var k: float = _tick.get(i, 0.0)
		var ink := INK.lerp(Color(0.5, 0.49, 0.45), k)
		draw_rect(Rect2(PAD, y + 6, 20, 20), INK, false, 2.0)
		draw_string(f, Vector2(PAD + 34, y + 25), String(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, W - PAD * 2 - 34, 26, ink)
		draw_string(f, Vector2(PAD + 34, y + 51), String(rows[i][2]), HORIZONTAL_ALIGNMENT_LEFT, W - PAD * 2 - 34, 26, Color(ink, 0.62))
		if k > 0.0:
			var a := Vector2(PAD + 2, y + 15)
			var b := Vector2(PAD + 9, y + 24)
			var c := Vector2(PAD + 27, y - 2)
			draw_line(a, a.lerp(b, minf(1.0, k * 3.0)), PEN, 4.0)
			if k > 0.33:
				draw_line(b, b.lerp(c, clampf((k - 0.33) * 2.2, 0.0, 1.0)), PEN, 4.0)
			if k > 0.6:
				var w := f.get_string_size(String(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 6.0
				draw_line(Vector2(PAD + 31, y + 17), Vector2(PAD + 31 + w * (k - 0.6) / 0.4, y + 16), Color(PEN, 0.85), 2.0)
	var at := size.y - 42.0
	if ready_to_pay:
		draw_rect(Rect2(0, at, W, 42), Color(0.20, 0.45, 0.24).lerp(Color(0.28, 0.6, 0.32), 0.5 + 0.5 * sin(_t * 4.0)))
	draw_string(f, Vector2(PAD, at + 29), foot, HORIZONTAL_ALIGNMENT_LEFT, W - PAD * 2, 26, Color(1, 1, 1) if ready_to_pay else INK)
