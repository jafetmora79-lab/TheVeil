extends Control
class_name VeilMinimap
## THE VEIL - the small map in the corner (top right). In the car always; on foot once the town map has been found. It turns with the player, so what is up on it is ahead.
## Under it lies the same picture of the town from above as on the town map (nav_map.gd::AERIAL), with the way to where the yellow diamond points laid along the roads, the shelter, the
## car, home and the petrol pump. Things out of its reach stand on its edge. It never shows creatures: that is what ears are for.
## Settings > Minimap, or [N].

const FOOT := 176.0                       ## pixels a side
const DRIVE := 236.0
const FOOT_LINE := 24.0                    ## the strip under the picture: "[M] Full map"
const CELL := 4.0                         ## metres of a square of the road grid
const ROAD := Color(0.47, 0.49, 0.5)
const HOUSE := Color(0.2, 0.225, 0.24)
const BIG := Color(0.27, 0.3, 0.32)
const WAY := Color(0.98, 0.76, 0.38)
const STREETS := [["MAIN ST", Vector2(-122, 0), Vector2(184, 0)], ["OAK ST", Vector2(-62, -52), Vector2(62, -52)], ["MAPLE AVE", Vector2(68, 438), Vector2(68, 562)],
	["COUNTY ROAD", Vector2(184, 12), Vector2(184, 246)], ["COUNTY ROAD", Vector2(206, 268), Vector2(310, 268)], ["COUNTY ROAD", Vector2(332, 290), Vector2(332, 430)]]

var world: Node
var sheet: Control                        ## what is drawn, cut off at the frame
var over: Control
var grid: AStarGrid2D
var way := PackedVector2Array()
var goal: Variant = null
var report := {}
var _at := Vector2.ZERO
var _ahead := Vector2(0, -1)
var _span := 60.0                         ## metres from the middle to the edge
var _t := 0.0


func setup(w: Node) -> void:
	world = w
	name = "Minimap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	visible = false
	sheet = _layer(_draw_sheet)
	sheet.clip_contents = true
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	over = _layer(_draw_over)
	_size(FOOT)
	for i in 8:                              # (after the town map has collected its roads)
		await get_tree().process_frame
	await _make_grid()


func _layer(f: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(f.bind(c))
	return c


func _size(px: float) -> void:
	offset_left = -px - 26.0
	offset_right = -26.0
	offset_top = 24.0
	offset_bottom = 24.0 + px
	sheet.position = Vector2(3, 3)
	sheet.size = Vector2(px - 6, px - 6)
	over.size = Vector2(px, px)


## The roads as squares, for the way. Spread over frames.
func _make_grid() -> void:
	var nav = world.nav
	var all := Rect2(-140, -124, 1, 1)
	for r in nav._roads:
		all = all.merge(r)
	grid = AStarGrid2D.new()
	grid.region = Rect2i(Vector2i((all.position / CELL).floor()) - Vector2i.ONE, Vector2i((all.size / CELL).ceil()) + Vector2i(3, 3))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region, true)
	var n := 0
	for r in nav._roads:
		_open(r)
		n += 1
		if n % 40 == 0:
			await get_tree().process_frame
	for line in VeilNavMap.WEST_ROADS:
		for i in (line as Array).size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var k := ceili(a.distance_to(b) / 2.0)
			for j in k + 1:
				_open(Rect2(a.lerp(b, float(j) / k) - Vector2(2.5, 2.5), Vector2(5, 5)))
	report["cells"] = true


func _open(r: Rect2) -> void:
	for x in range(floori(r.position.x / CELL), floori((r.end.x - 0.01) / CELL) + 1):
		for y in range(floori(r.position.y / CELL), floori((r.end.y - 0.01) / CELL) + 1):
			var c := Vector2i(x, y)
			if grid.is_in_boundsv(c) and r.grow(0.6).has_point((Vector2(c) + Vector2(0.5, 0.5)) * CELL):
				grid.set_point_solid(c, false)


func _nearest(p: Vector2, far := 14) -> Variant:
	var c := Vector2i((p / CELL).floor())
	var best: Variant = null
	var d0 := INF
	for x in range(-far, far + 1):
		for y in range(-far, far + 1):
			var q := c + Vector2i(x, y)
			var d := Vector2(x, y).length_squared()
			if d < d0 and grid.is_in_boundsv(q) and not grid.is_point_solid(q):
				d0 = d
				best = q
	return best


## The way along the roads from `a` to `b`; empty when there is none or it is only round the corner.
func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	if grid == null or not report.has("cells") or a.distance_to(b) < 18.0:
		return PackedVector2Array()
	var ca: Variant = _nearest(a)
	var cb: Variant = _nearest(b)
	if ca == null or cb == null:
		return PackedVector2Array()
	var raw := grid.get_point_path(ca, cb)
	if raw.size() < 2:
		return PackedVector2Array()
	var out := PackedVector2Array([a])                      # smoothed: a grid's corners are not a road's
	for i in range(1, raw.size()):
		var s := Vector2.ZERO
		var m := 0
		for j in range(maxi(i - 2, 0), mini(i + 2, raw.size() - 1) + 1):
			s += raw[j]
			m += 1
		if i % 2 == 0 or i == raw.size() - 1:
			out.append(s / m)
	out.append(b)
	return out


static func street(p: Vector2) -> String:
	for s in STREETS:
		if Geometry2D.get_closest_point_to_segment(p, s[1], s[2]).distance_to(p) < 11.0:
			return s[0]
	return ""


func driving() -> bool:
	return world.in_car and world.sedan != null and world.sedan.driven


func wanted() -> bool:
	if world == null or not is_instance_valid(world) or world.player == null or not bool(Game.settings.get("minimap", true)):
		return false
	var hud = world.hud
	if hud.is_paused() or hud.inv_panel.visible or hud.presenting or hud._marker_blocked() or (world.nav and world.nav.open) or world.get("death") != null or world.screen_dark():
		return false
	var cam := get_viewport().get_camera_3d()
	if driving():
		return cam == world.sedan.driver_cam and not world.sedan.drive_script.is_valid() or bool(world.get_meta("road_loop", false))
	var p: Vector3 = world.player.global_position
	return Game.has_flag("map_acquired") and world.player.visible and cam == world.player.camera and p.y > -4.0 and world._outdoors() and not world.player.hiding


func _process(delta: float) -> void:
	if world == null or sheet == null:
		return
	var on := wanted()
	visible = on
	if not on:
		return
	var car := driving()
	_size(DRIVE if car else FOOT)
	var who: Node3D = world.sedan if car else world.player
	_at = Vector2(who.global_position.x, who.global_position.z)
	var f := -who.global_basis.z
	_ahead = Vector2(f.x, f.z).normalized()
	_span = lerpf(_span, (74.0 + absf(world.sedan.speed) * 3.2) if car else 48.0, minf(delta * 1.5, 1.0))
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_find_goal()
	sheet.queue_redraw()
	over.queue_redraw()
	queue_redraw()


func _find_goal() -> void:
	goal = null
	var hud = world.hud
	if hud._mk_at is Vector3 and hud.marker_visible:
		goal = Vector2(hud._mk_at.x, hud._mk_at.z)
	way = path(_at, goal) if goal != null else PackedVector2Array()


## A place on the sheet; `edge`: kept inside its frame.
func to_sheet(p: Vector2, edge := 0.0) -> Vector2:
	var h := sheet.size * 0.5
	var d := (p - _at).rotated(-PI * 0.5 - _ahead.angle()) * (h.x / _span)
	if edge > 0.0:
		var m := h.x - edge
		var k := maxf(absf(d.x), absf(d.y)) / m
		if k > 1.0:
			d /= k
	return h + d


func _draw() -> void:
	if over == null:
		return
	var more: bool = world.nav != null and Game.has_flag("map_acquired") and world.nav.can_open()
	report["full_map_note"] = more
	var low := FOOT_LINE if more else 0.0
	VeilMiniUI.round_box(self, Rect2(Vector2.ZERO, over.size + Vector2(0, low)), Color(0.03, 0.036, 0.042, 0.88), 10, VeilMiniUI.LINE, 1, 12)
	if more:
		VeilMiniUI.text(self, Vector2(over.size.x * 0.5, over.size.y + 10.0), "[M]  Full map", Color(VeilMiniUI.BONE, 0.85), over.size.x, 14)
	var words := street(_at)
	if goal != null:
		words += ("  ·  " if words != "" else "") + "%d m" % roundi(_at.distance_to(goal))
	if words != "":
		var c := Vector2(over.size.x * 0.5, over.size.y + low + 18.0)
		VeilMiniUI.text(self, c, words, VeilMiniUI.BONE, over.size.x, 16)


func _draw_sheet(c: Control) -> void:
	var h := c.size * 0.5
	var s := h.x / _span
	var turn := -PI * 0.5 - _ahead.angle()
	c.draw_set_transform_matrix(Transform2D(turn, Vector2(s, s), 0.0, h) * Transform2D(0.0, -_at))
	var see := Rect2(_at, Vector2.ZERO).grow(_span * 1.5)
	var nav = world.nav
	var town: Texture2D = nav.aerial_tex
	if town != null:
		c.draw_texture_rect(town, VeilNavMap.AERIAL, false)
	for r in ([] if town else nav._roads):
		if see.intersects(r):
			c.draw_rect((r as Rect2).grow(0.15), ROAD)
	if Game.has_flag("ch10_started") or driving():
		for line in VeilNavMap.WEST_ROADS:
			c.draw_polyline(PackedVector2Array(line), ROAD, 5.0)
	if world.get("forest") != null:
		for q in world.forest.dashes():
			if see.has_point(q[0]):
				c.draw_line(q[0], q[1], Color(0.93, 0.82, 0.55), 1.1, true)
	for b in ([] if town else nav._blocks):
		if see.intersects(b[0]):
			var r: Rect2 = b[0]
			c.draw_rect(r.grow_individual(-r.size.x * 0.12, -r.size.y * 0.12, -r.size.x * 0.12, -r.size.y * 0.12), BIG)
	for z in ([] if town else nav.houses):
		var r: Rect2 = nav.houses[z]["rect"]
		if see.intersects(r):
			c.draw_rect(r.grow(-1.0), HOUSE)
	if way.size() > 1:
		c.draw_polyline(way, Color(0.05, 0.04, 0.02, 0.85), 4.4)
		c.draw_polyline(way, WAY, 2.4)
	c.draw_set_transform_matrix(Transform2D())


func _mark(c: Control, p: Vector2, letter: String, col: Color) -> void:
	var m := to_sheet(p, 14.0) + sheet.position
	c.draw_circle(m, 9.0, Color(0.03, 0.036, 0.042, 0.95), true, -1.0, true)
	c.draw_circle(m, 9.0, col, false, 1.5, true)
	VeilMiniUI.text(c, m, letter, col, 20.0, 13)


func _draw_over(c: Control) -> void:
	var nav = world.nav
	var pump := Vector2(145.4, -15.5)
	_mark(c, pump, "P", Color(0.62, 0.8, 0.95))
	_mark(c, Vector2(world.home.global_position.x, world.home.global_position.z), "H", Color(0.85, 0.85, 0.8))
	var sh: Array = nav.shelter()
	if not sh.is_empty():
		_mark(c, Vector2(sh[0].x, sh[0].z), "S", Color(0.55, 0.9, 0.6))
	if not driving() and world.sedan and world.sedan.visible and Game.has_flag("vehicle_repaired"):
		_mark(c, Vector2(world.sedan.global_position.x, world.sedan.global_position.z), "C", WAY)
	if goal != null:
		var g := to_sheet(goal, 11.0) + sheet.position
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -8), g + Vector2(7, 0), g + Vector2(0, 8), g + Vector2(-7, 0)]), Color(0.05, 0.04, 0.02))
		c.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -6), g + Vector2(5, 0), g + Vector2(0, 6), g + Vector2(-5, 0)]), Color(1.0, 0.85, 0.2))
	# the player: always the middle, always up
	var o := c.size * 0.5
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -11), o + Vector2(8, 8), o + Vector2(0, 4), o + Vector2(-8, 8)]), Color(0.05, 0.05, 0.05))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(5.5, 5.5), o + Vector2(0, 2.5), o + Vector2(-5.5, 5.5)]), Color.WHITE)
	# north
	var n := to_sheet(_at + Vector2(0, -9999.0), 9.0) + sheet.position
	VeilMiniUI.text(c, n, "N", Color(0.95, 0.45, 0.35), 20.0, 13)


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_N and world != null and (driving() or Game.has_flag("map_acquired")) \
			and not get_tree().paused:
		Game.settings["minimap"] = not bool(Game.settings.get("minimap", true))
		Game.save_settings()
