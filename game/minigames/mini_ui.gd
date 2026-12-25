extends RefCounted
class_name VeilMiniUI
## THE VEIL - how everything that is worked by hand looks on the screen (the breakers, the cranks, "now!", the struggle, the claws, the car): smoked glass with a hairline round it, one amber accent,
## round and smooth, in a narrow label face (Oswald, OFL). Everything is drawn; no artwork. A job's line at the foot of the screen is `foot`; the ring round what can be taken is `ring`.
const INK := Color(0.02, 0.024, 0.028)
const STEEL := Color(0.075, 0.085, 0.095)
const STEEL_HI := Color(0.3, 0.33, 0.35)
const STEEL_LO := Color(0.045, 0.05, 0.056)
const BRASS := Color(0.98, 0.76, 0.38)
const BRASS_LO := Color(0.5, 0.37, 0.17)
const BONE := Color(0.95, 0.94, 0.9)
const DIM := Color(0.68, 0.7, 0.7)
const GREEN := Color(0.5, 0.86, 0.5)
const RED := Color(0.95, 0.33, 0.25)
const LINE := Color(1, 1, 1, 0.16)
static var words := 0                       ## (tests) how many have been drawn
static var tight: Array = []               ## (tests) words that did not fit where they were put
static var _face: FontVariation
static var _styles := {}


static func label_font() -> Font:
	if _face == null:
		_face = FontVariation.new()
		_face.base_font = load("res://game/ui/fonts/oswald.ttf")
		_face.spacing_glyph = 1
	return _face


static func snap(p: Vector2) -> Vector2:
	return p.round()


static func box(c: Control, r: Rect2, col: Color) -> void:
	c.draw_rect(Rect2(snap(r.position), snap(r.size)), col)


## A box with round corners, a line round it and a soft shadow.
static func round_box(c: Control, r: Rect2, fill: Color, radius := 6, line := Color(0, 0, 0, 0), wide := 0, shadow := 0) -> void:
	var key := [fill, radius, line, wide, shadow]
	var st: StyleBoxFlat = _styles.get(key)
	if st == null:
		if _styles.size() > 160:                         # (colours that fade make many)
			_styles.clear()
		st = StyleBoxFlat.new()
		st.bg_color = fill
		st.set_corner_radius_all(radius)
		st.corner_detail = 6
		st.border_color = line
		st.set_border_width_all(wide)
		st.shadow_size = shadow
		st.shadow_color = Color(0, 0, 0, 0.42)
		st.anti_aliasing = true
		_styles[key] = st
	c.draw_style_box(st, r)


## The pane everything stands on. (`screws`: no longer drawn; kept for those who call it.)
static func plate(c: Control, r: Rect2, _screws := true) -> void:
	round_box(c, r, Color(0.03, 0.036, 0.042, 0.86), 8, LINE, 1, 14)
	round_box(c, Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, r.size.y * 0.45)), Color(1, 1, 1, 0.025), 7)
	round_box(c, Rect2(r.position + Vector2(0, 12), Vector2(3, r.size.y - 24)), BRASS, 1)


static func screw(c: Control, at: Vector2, turned := 0.6) -> void:
	c.draw_circle(at, 5.0, INK, true, -1.0, true)
	c.draw_circle(at, 3.5, STEEL_HI, true, -1.0, true)
	var d := Vector2(cos(turned), sin(turned)) * 3.0
	c.draw_line(at - d, at + d, STEEL_LO, 1.5, true)


## One line of text, its middle at `at`. `room`: the width it has. `left`: `at` is where it begins.
static func text(c: Control, at: Vector2, s: String, col := BONE, room := 9999.0, size := 20, left := false) -> void:
	var f := label_font()
	if f == null:
		return
	size = mini(size, 20) if size == 26 else size
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	words += 1
	if w > room and not tight.has(s):
		tight.append(s)
	var p := snap(at + Vector2(0.0 if left else -w * 0.5, size * 0.36))
	c.draw_string(f, p + Vector2(0, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.6))
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func wide(s: String, size := 20) -> float:
	return label_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A word on a small pane of its own.
static func badge(c: Control, at: Vector2, s: String, width: float) -> void:
	var r := Rect2(at - Vector2(width * 0.5, 16), Vector2(width, 32))
	round_box(c, r, Color(0.03, 0.036, 0.042, 0.88), 16, Color(BRASS, 0.65), 1, 8)
	text(c, at, s, BRASS, width - 20, 18)


static func lamp(c: Control, at: Vector2, col: Color, on: bool, r := 7.0) -> void:
	if on:
		c.draw_circle(at, r * 2.4, Color(col, 0.1), true, -1.0, true)
		c.draw_circle(at, r * 1.6, Color(col, 0.18), true, -1.0, true)
	c.draw_circle(at, r + 1.5, INK, true, -1.0, true)
	c.draw_circle(at, r, col if on else col.darkened(0.8), true, -1.0, true)
	if on:
		c.draw_circle(at - Vector2(r, r) * 0.3, r * 0.28, Color(1, 1, 1, 0.8), true, -1.0, true)


## A key of the keyboard: `down` presses it in.
static func key(c: Control, at: Vector2, s: String, down := false) -> void:
	var w := maxf(32.0, 18.0 + wide(s, 18))
	var o := Vector2(0, 2 if down else 0)
	round_box(c, Rect2(at - Vector2(w * 0.5, 15), Vector2(w, 33)), Color(0, 0, 0, 0.55), 6)
	round_box(c, Rect2(at - Vector2(w * 0.5, 16) + o, Vector2(w, 31)), BRASS if down else Color(0.17, 0.185, 0.2), 6, Color(1, 1, 1, 0.55 if not down else 0.0), 1)
	var f := label_font()
	c.draw_string(f, snap(at + o + Vector2(-wide(s, 18) * 0.5, 6)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK if down else BONE)


## A mouse, its left button lit; `down`: pressed; `drift`: moved about on the desk.
static func mouse(c: Control, at: Vector2, left := true, down := false, drift := Vector2.ZERO) -> void:
	var p := at + drift
	round_box(c, Rect2(p - Vector2(13, 19), Vector2(26, 38)), Color(0.12, 0.13, 0.145, 0.95), 13, Color(BONE, 0.85), 2)
	if left:
		var st := _half_button(RED if down else BRASS)
		c.draw_style_box(st, Rect2(p - Vector2(10, 16), Vector2(9, 14)))
	c.draw_line(p + Vector2(0, -17), p + Vector2(0, -1), Color(BONE, 0.6), 1.5, true)
	c.draw_line(p + Vector2(-11, 0), p + Vector2(11, 0), Color(BONE, 0.35), 1.5, true)


static func _half_button(col: Color) -> StyleBoxFlat:
	var key := ["button", col]
	if not _styles.has(key):
		var st := StyleBoxFlat.new()
		st.bg_color = col
		st.corner_radius_top_left = 9
		st.anti_aliasing = true
		_styles[key] = st
	return _styles[key]


## The ring round something that can be taken; `share` >= 0: how far it is, as an arc round it.
static func ring(c: Control, at: Vector2, r: float, on: bool, breath := 0.0, share := -1.0, col := BRASS) -> void:
	var q := 0.5 + 0.5 * sin(breath * 5.0)
	c.draw_circle(at, r + 3.0 * q, Color(col, 0.13 if on else 0.06), true, -1.0, true)
	c.draw_arc(at, r + 3.0 * q, 0.0, TAU, 48, Color(0, 0, 0, 0.5), 5.0, true)
	c.draw_arc(at, r + 3.0 * q, 0.0, TAU, 48, BONE if on else Color(col, 0.55 + 0.4 * q), 2.0, true)
	if share >= 0.0:
		c.draw_arc(at, r + 9.0, -PI * 0.5, PI * 1.5, 48, Color(0, 0, 0, 0.5), 5.0, true)
		if share > 0.005:
			c.draw_arc(at, r + 9.0, -PI * 0.5, -PI * 0.5 + TAU * minf(share, 1.0), 48, GREEN if share > 0.95 else col, 4.0, true)


## An arrow head at `at`, going `dir`.
static func chevron(c: Control, at: Vector2, dir: Vector2, col := BRASS, size := 8.0) -> void:
	var n := dir.orthogonal()
	var pts := PackedVector2Array([at - dir * size * 0.8 + n * size, at, at - dir * size * 0.8 - n * size])
	c.draw_polyline(pts, Color(0, 0, 0, 0.55 * col.a), 6.0, true)
	c.draw_polyline(pts, col, 2.5, true)


## A dial, half a circle: `share` 0..1 of its scale, the green part between `lo` and `hi`.
static func dial(c: Control, at: Vector2, r: float, share: float, lo: float, hi: float) -> void:
	var good := share >= lo and share <= hi
	c.draw_circle(at, r + 9.0, Color(0.03, 0.036, 0.042, 0.92), true, -1.0, true)
	c.draw_arc(at, r + 9.0, 0, TAU, 64, LINE, 1.0, true)
	c.draw_arc(at, r - 3.0, PI, TAU, 40, Color(1, 1, 1, 0.13), 6.0, true)
	c.draw_arc(at, r - 3.0, PI + PI * lo, PI + PI * hi, 20, GREEN if good else Color(GREEN, 0.62), 6.0, true)
	if hi + 0.06 < 1.0:
		c.draw_arc(at, r - 3.0, PI + PI * (hi + 0.06), TAU, 20, Color(RED, 0.55), 6.0, true)
	for i in 11:
		var d := Vector2.from_angle(PI + PI * i / 10.0)
		c.draw_line(at + d * (r - (15.0 if i % 5 == 0 else 12.0)), at + d * (r - 9.0), Color(1, 1, 1, 0.45), 1.5, true)
	var n := Vector2.from_angle(PI + PI * clampf(share, -0.03, 1.03))
	c.draw_line(at, at + n * (r - 6.0), Color(0, 0, 0, 0.5), 5.0, true)
	c.draw_line(at, at + n * (r - 7.0), GREEN if good else BONE, 2.5, true)
	c.draw_circle(at, 6.0, BONE, true, -1.0, true)
	c.draw_circle(at, 3.0, INK, true, -1.0, true)


## A bar: how far something is.
static func meter(c: Control, r: Rect2, share: float, col := RED) -> void:
	var h := clampf(r.size.y * 0.5, 6.0, 12.0)
	var b := Rect2(r.position + Vector2(0, (r.size.y - h) * 0.5), Vector2(r.size.x, h))
	round_box(c, b, Color(0, 0, 0, 0.6), int(h * 0.5), Color(1, 1, 1, 0.14), 1)
	share = clampf(share, 0.0, 1.0)
	if share > 0.01:
		var w := maxf((b.size.x - 4.0) * share, h - 4.0)
		round_box(c, Rect2(b.position + Vector2(2, 2), Vector2(w, h - 4.0)), col, int(h * 0.5 - 2))
		c.draw_circle(b.position + Vector2(2 + w - (h - 4.0) * 0.5, h * 0.5), h * 0.62, Color(col.lightened(0.45), 0.9), true, -1.0, true)


## The line of a job at the foot of the screen, as wide as what is in it.
## {title, col, bars: [[share, colour, "WORD"]], note: "", verb: "GRAB AND PULL", held: bool, key: "W" (in place of the mouse), key_down, stop: "STOP" or ""}
static func foot(c: Control, o: Dictionary) -> Rect2:
	var title := String(o.get("title", ""))
	var bars: Array = o.get("bars", [])
	var note := String(o.get("note", ""))
	var verb := String(o.get("verb", ""))
	var stop := String(o.get("stop", "STOP"))
	var a := maxf(maxf(wide(title, 22), wide(note, 16)), 230.0)
	var vw := wide(verb, 18)
	var w := 26.0 + a + 26.0 + 24.0 + 30.0 + 12.0 + vw + 26.0
	if stop != "":
		w += 24.0 + 34.0 + 10.0 + wide(stop, 18)
	w = minf(w, c.size.x - 24.0)
	var r := Rect2(snap(Vector2((c.size.x - w) * 0.5, c.size.y - 92.0)), Vector2(roundf(w), 72))
	plate(c, r)
	var x := r.position.x + 26.0
	var y := r.position.y
	var two := not bars.is_empty() or note != ""
	text(c, Vector2(x, y + (24 if two else 36)), title, o.get("col", BRASS), a + 4, 22, true)
	if note != "":
		text(c, Vector2(x, y + 51), note, DIM, a + 4, 16, true)
	var bw := (a - 14.0 * (bars.size() - 1)) / maxi(bars.size(), 1)
	for i in bars.size():
		var bx := x + i * (bw + 14.0)
		if bars.size() > 1 and bars[i].size() > 2:                       # (named, when there are two)
			var name_w := wide(String(bars[i][2]), 13)
			text(c, Vector2(bx, y + 51), String(bars[i][2]), DIM, 60, 13, true)
			meter(c, Rect2(Vector2(bx + name_w + 8, y + 43), Vector2(bw - name_w - 8, 16)), bars[i][0], bars[i][1])
		else:
			meter(c, Rect2(Vector2(bx, y + 43), Vector2(bw, 16)), bars[i][0], bars[i][1])
	x += a + 26.0
	c.draw_line(Vector2(x, y + 16), Vector2(x, y + 56), LINE, 1.0)
	x += 24.0
	if String(o.get("key", "")) != "":
		key(c, Vector2(x + 14, y + 36), String(o["key"]), o.get("key_down", false))
	else:
		mouse(c, Vector2(x + 14, y + 36), true, o.get("held", false))
	x += 42.0
	text(c, Vector2(x, y + 36), verb, BONE, vw + 4, 18, true)
	if stop != "":
		x += vw + 24.0
		key(c, Vector2(x + 16, y + 36), "S")
		text(c, Vector2(x + 44, y + 36), stop, DIM, 90, 18, true)
	return r


## The bar of the struggles: a Control of `width`; what sets `bar.size.x` (0 .. width) needs to know nothing of how it is drawn.
static func meter_bar(width: float, col := RED) -> Array:
	var f := Control.new()
	f.custom_minimum_size = Vector2(width + 10, 24)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0)
	bar.size = Vector2(0, 8)
	f.add_child(bar)
	f.draw.connect(func(): meter(f, Rect2(Vector2.ZERO, Vector2(width + 10, 24)), clampf(bar.size.x / width, 0.0, 1.0), col))
	bar.resized.connect(f.queue_redraw)
	return [f, bar]


## A Label in the same face.
static func words_label(size := 20, col := BONE) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", label_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## The pane as a StyleBox, for boxes that hold Controls.
static func pane() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.036, 0.042, 0.8)
	st.set_corner_radius_all(10)
	st.border_color = LINE
	st.set_border_width_all(1)
	st.shadow_size = 14
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 16
	st.content_margin_bottom = 18
	return st


## A mouse that is clicked, over and over (where the button has to be hammered).
static func click_icon(small := 1.0) -> Control:
	var f := Control.new()
	f.custom_minimum_size = Vector2(64, 48) * small
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.draw.connect(func():
		var down := fmod(Time.get_ticks_msec() * 0.001, 0.22) < 0.11
		f.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * small)
		mouse(f, Vector2(32, 25 + (2 if down else 0)), true, down)
		if down:
			for a in [-2.6, -2.0, -1.4]:
				f.draw_line(Vector2(25, 9) + Vector2.from_angle(a) * 8.0, Vector2(25, 9) + Vector2.from_angle(a) * 14.0, BRASS, 2.0, true))
	var t := Timer.new()                       # (never queue_redraw() from inside a draw: it fills the message queue in one frame and the engine goes down)
	t.wait_time = 0.05
	t.autostart = true
	t.timeout.connect(f.queue_redraw)
	f.add_child(t)
	return f


## The layer everything is drawn on, and a Control over the whole of it.
static func sheet(host: Node, paint: Callable) -> Control:
	host.add_to_group("veil_minigame")
	var layer := CanvasLayer.new()
	layer.layer = 11
	layer.add_to_group("veil_overlay")                           # (out of sight behind the pause menu: frame_clock.gd)
	host.add_child(layer)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(paint)
	layer.add_child(c)
	return c
