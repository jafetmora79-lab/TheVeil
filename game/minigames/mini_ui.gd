extends RefCounted
class_name VeilMiniUI
## THE VEIL - how everything that is worked by hand looks on the screen (the breakers, the cranks, "now!", the struggle, the claws): a worn steel plate with screws, brass lettering, lamps and dials,
## in the game's own pixel font. All of it is drawn, on a grid of 2 px, so it sits with the rest of the picture. No artwork, no other colours than these.
const INK := Color(0.035, 0.04, 0.045)
const STEEL := Color(0.115, 0.13, 0.14)
const STEEL_HI := Color(0.27, 0.295, 0.3)
const STEEL_LO := Color(0.055, 0.062, 0.068)
const BRASS := Color(0.88, 0.76, 0.47)
const BRASS_LO := Color(0.46, 0.38, 0.22)
const BONE := Color(0.93, 0.91, 0.84)
const DIM := Color(0.62, 0.62, 0.58)
const GREEN := Color(0.36, 0.86, 0.42)
const RED := Color(0.86, 0.25, 0.19)
static var words := 0                       ## (tests) how many have been drawn
static var tight: Array = []               ## (tests) words that did not fit where they were put


static func snap(p: Vector2) -> Vector2:
	return (p * 0.5).round() * 2.0


static func box(c: Control, r: Rect2, col: Color) -> void:
	c.draw_rect(Rect2(snap(r.position), snap(r.size)), col)


## A plate of steel: shadow, bevel, a groove round the edge, a screw in every corner.
static func plate(c: Control, r: Rect2, screws := true) -> void:
	box(c, Rect2(r.position + Vector2(4, 6), r.size), Color(0, 0, 0, 0.45))
	box(c, r, INK)
	box(c, r.grow(-2), STEEL)
	box(c, Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 2)), STEEL_HI)
	box(c, Rect2(r.position + Vector2(2, 2), Vector2(2, r.size.y - 4)), STEEL_HI)
	box(c, Rect2(r.position + Vector2(2, r.size.y - 4), Vector2(r.size.x - 4, 2)), STEEL_LO)
	box(c, Rect2(r.position + Vector2(r.size.x - 4, 2), Vector2(2, r.size.y - 4)), STEEL_LO)
	for i in 3:                                                                                  # (brushed: a few long scratches)
		box(c, Rect2(r.position + Vector2(24 + 60 * i, r.size.y * (0.22 + 0.27 * i)), Vector2(r.size.x * 0.4, 2)), Color(1, 1, 1, 0.018))
	if screws:
		for q in [Vector2(12, 12), Vector2(r.size.x - 12, 12), Vector2(12, r.size.y - 12), r.size - Vector2(12, 12)]:
			screw(c, r.position + q, 0.6 + q.x)


static func screw(c: Control, at: Vector2, turned := 0.6) -> void:
	c.draw_circle(at, 6.0, INK)
	c.draw_circle(at, 4.5, STEEL_HI)
	var d := Vector2(cos(turned), sin(turned)) * 4.0
	c.draw_line(at - d, at + d, STEEL_LO, 2.0)


## One line of pixel text, its middle at `at`. `room`: the width it has.
static func text(c: Control, at: Vector2, s: String, col := BONE, room := 9999.0, size := 26) -> void:
	var f := VeilUI.font()
	if f == null:
		return
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	words += 1
	if w > room and not tight.has(s):
		tight.append(s)
	var p := snap(at + Vector2(-w * 0.5, size * 0.36))
	c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, INK)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## A brass name plate with a word stamped in it.
static func badge(c: Control, at: Vector2, s: String, width: float) -> void:
	var r := Rect2(at - Vector2(width * 0.5, 17), Vector2(width, 34))
	box(c, r, INK)
	box(c, r.grow(-2), BRASS_LO)
	box(c, r.grow(-4), Color(0.2, 0.165, 0.1))
	text(c, at, s, BRASS, width - 12)


static func lamp(c: Control, at: Vector2, col: Color, on: bool, r := 7.0) -> void:
	if on:
		c.draw_circle(at, r * 2.2, Color(col, 0.16))
	c.draw_circle(at, r + 2.0, INK)
	c.draw_circle(at, r, col if on else col.darkened(0.78))
	if on:
		box(c, Rect2(at - Vector2(r * 0.4, r * 0.5), Vector2(4, 2)), Color(1, 1, 1, 0.75))


## A key of the keyboard: `down` presses it in.
static func key(c: Control, at: Vector2, s: String, down := false) -> void:
	var w := maxf(36.0, 16.0 + 16.0 * s.length())
	var o := Vector2(0, 4 if down else 0)
	box(c, Rect2(at - Vector2(w * 0.5, 16), Vector2(w, 38)), INK)
	box(c, Rect2(at - Vector2(w * 0.5 - 2, 14) + o, Vector2(w - 4, 30)), DIM)
	box(c, Rect2(at - Vector2(w * 0.5 - 4, 14) + o, Vector2(w - 8, 26)), BONE)
	var f := VeilUI.font()
	if f:
		var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		c.draw_string(f, snap(at + o + Vector2(-tw * 0.5, 8)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)


## A mouse, its left button lit; `down`: pressed; `drift`: moved about on the desk.
static func mouse(c: Control, at: Vector2, left := true, down := false, drift := Vector2.ZERO) -> void:
	var p := snap(at + drift) - Vector2(15, 20)
	for row in [[6, 0, 18, 2], [2, 2, 26, 4], [0, 6, 30, 26], [2, 32, 26, 4], [6, 36, 18, 4]]:                       # its outline, filled dark
		box(c, Rect2(p + Vector2(row[0], row[1]), Vector2(row[2], row[3])), INK)
	for row in [[6, 2, 18, 4], [2, 6, 26, 26], [6, 32, 18, 4]]:
		box(c, Rect2(p + Vector2(row[0], row[1]), Vector2(row[2], row[3])), BONE)
	box(c, Rect2(p + Vector2(2, 16), Vector2(26, 2)), INK)
	box(c, Rect2(p + Vector2(14, 2), Vector2(2, 14)), INK)
	if left:
		box(c, Rect2(p + Vector2(2, 6), Vector2(12, 10)), RED if down else BRASS)
		box(c, Rect2(p + Vector2(6, 2), Vector2(8, 4)), RED if down else BRASS)


## A dial, half a circle: `share` 0..1 of its scale, the green part between `lo` and `hi`.
static func dial(c: Control, at: Vector2, r: float, share: float, lo: float, hi: float) -> void:
	var good := share >= lo and share <= hi
	c.draw_circle(at, r + 10.0, INK)
	c.draw_circle(at, r + 8.0, BRASS_LO)
	c.draw_circle(at, r + 4.0, Color(0.09, 0.085, 0.07))
	c.draw_circle(at, r + 2.0, Color(0.8, 0.76, 0.64) if good else Color(0.6, 0.57, 0.48))        # the face
	for i in 13:
		var k := i / 12.0
		var d := Vector2.from_angle(PI + PI * k)
		var on: bool = k >= lo - 0.01 and k <= hi + 0.01
		c.draw_line(at + d * (r - (12.0 if i % 2 == 0 else 6.0)), at + d * r, INK, 2.0)
		if on:
			c.draw_circle(at + d * (r - 5.0), 4.0, Color(0.14, 0.5, 0.2))
	c.draw_arc(at, r - 5.0, PI + PI * lo, PI + PI * hi, 10, Color(0.16, 0.56, 0.22), 9.0)
	c.draw_arc(at, r - 5.0, PI + PI * (hi + 0.09), TAU, 14, Color(0.62, 0.16, 0.1), 5.0)           # too much
	var n := Vector2.from_angle(PI + PI * clampf(share, -0.03, 1.03))
	c.draw_line(at + Vector2(2, 3), at + n * (r - 8.0) + Vector2(2, 3), Color(0, 0, 0, 0.35), 4.0)
	c.draw_line(at - n * 8.0, at + n * (r - 8.0), Color(0.55, 0.08, 0.05), 4.0)
	c.draw_circle(at, 7.0, INK)
	c.draw_circle(at, 4.0, STEEL_HI)


## A bar of blocks in a frame.
static func meter(c: Control, r: Rect2, share: float, col := RED) -> void:
	box(c, r, INK)
	box(c, r.grow(-2), STEEL_HI)
	box(c, r.grow(-4), Color(0.05, 0.05, 0.055))
	var n := maxi(4, int((r.size.x - 10) / 12.0))
	var w := (r.size.x - 10) / n
	for i in n:
		var on := share * n > i + 0.05
		box(c, Rect2(r.position + Vector2(5 + i * w, 6), Vector2(w - 2, r.size.y - 12)), (col.lightened(0.18) if share * n < i + 1.05 else col) if on else Color(0.13, 0.14, 0.145))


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


## A mouse that is clicked, over and over (where the button has to be hammered).
static func click_icon() -> Control:
	var f := Control.new()
	f.custom_minimum_size = Vector2(64, 48)
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.draw.connect(func():
		var down := fmod(Time.get_ticks_msec() * 0.001, 0.22) < 0.11
		mouse(f, Vector2(32, 24 + (2 if down else 0)), true, down)
		if down:
			for a in [-2.5, -1.9, -1.3]:
				f.draw_line(Vector2(26, 6) + Vector2.from_angle(a) * 8.0, Vector2(26, 6) + Vector2.from_angle(a) * 15.0, BRASS, 2.0))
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
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(paint)
	layer.add_child(c)
	return c
