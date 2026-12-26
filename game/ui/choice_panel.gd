extends CanvasLayer
class_name VeilChoicePanel
## THE VEIL - small modal choice UI (dialogue choices, "rest until morning?" confirmations).
## ask(title, options) shows buttons, frees the mouse, pauses player control, and returns the picked index
## (await), pausing the game while it is open. Keys 1..9 also pick. pick(i) lets tests answer without input.

signal picked(index: int)

var _panel: PanelContainer
var _box: VBoxContainer
var _title: Label
var _open := false
var _player: Node = null
var _paused_by_me := false                    ## the panel paused the game (monsters, NPCs, timers) and unpauses it


func _ready() -> void:
	add_to_group("veil_choice_panel")             # the world's talk camera holds while any choice is open
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", VeilUI.panel_style())
	_panel.visible = false
	c.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)
	_title = VeilUI.label("", 18, VeilUI.MUTED)
	_box.add_child(_title)
	# the sliding highlight: one frame that glides to whichever option is selected (keys, stick or mouse)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_hl = Panel.new()
	_hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(VeilUI.ACCENT.r, VeilUI.ACCENT.g, VeilUI.ACCENT.b, 0.10)
	sb.border_color = VeilUI.ACCENT
	sb.set_border_width_all(2)
	_hl.add_theme_stylebox_override("panel", sb)
	_hl.visible = false
	_overlay.add_child(_hl)


var _overlay: Control
var _hl: Panel
var _snap := true
const SLIDE_RATE := 25.0                      ## how quickly the frame glides to the selection (per second)


func _process(delta: float) -> void:
	if not _open:
		_hl.visible = false
		_snap = true
		return
	var target: Button = null
	var f := get_viewport().gui_get_focus_owner()
	if f is Button and _box.is_ancestor_of(f):
		target = f
	if target == null:
		for c in _box.get_children():
			if c is Button and (c as Button).is_hovered():
				target = c
				break
	if target == null:
		_hl.visible = false
		return
	var r := target.get_global_rect().grow(3.0)
	if _snap or not _hl.visible:
		_hl.position = r.position
		_hl.size = r.size
		_snap = false
	else:
		var k := 1.0 - exp(-SLIDE_RATE * delta)
		_hl.position = _hl.position.lerp(r.position, k)
		_hl.size = _hl.size.lerp(r.size, k)
	_hl.visible = true


func is_open() -> bool:
	return _open


func ask(title: String, options: Array, player: Node = null, rows: Array = []) -> int:
	for c in _box.get_children():
		if c != _title:
			c.queue_free()
	_title.text = title
	_title.visible = title != ""
	# as wide as its words need, never wider than WIDE: longer lines go on underneath (a long question used to run off the screen)
	var wide := 460.0 if rows.is_empty() else float(CHECK_W)
	for line in title.split("\n"):
		wide = maxf(wide, _wide(_title, line))
	for i in options.size():
		wide = maxf(wide, _wide(_title, "%d.  %s" % [i + 1, options[i]]) + 36.0)
	wide = minf(wide, WIDE)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size = Vector2(wide, 0)
	if not rows.is_empty():
		_box.add_child(_checklist(rows))
	for i in options.size():
		var b := VeilUI.button("%d.  %s" % [i + 1, options[i]])
		b.custom_minimum_size = Vector2(wide, 36 if not rows.is_empty() else 44)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(pick.bind(i))
		_box.add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()            # arrow keys / stick + Enter / A work as well as 1..9 and the mouse
	_player = player
	if _player and "controls_enabled" in _player:
		_player.controls_enabled = false
		_player.look_enabled = false
	_open = true
	_panel.visible = true
	# a decision is modal: the world holds still while it is open (only unpaused again by whoever paused it)
	_paused_by_me = not get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var i: int = await picked
	return i


const WIDE := 680.0                           ## of 1280

static func _wide(l: Control, text: String) -> float:
	return ceilf(l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x) + 4.0


func pick(i: int) -> void:
	if not _open:
		return
	_open = false
	_panel.visible = false
	if _paused_by_me:
		_paused_by_me = false
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _player and is_instance_valid(_player) and "controls_enabled" in _player:
		_player.controls_enabled = true
		_player.look_enabled = true
	picked.emit(i)


func _unhandled_input(e: InputEvent) -> void:
	if _open and e is InputEventKey and e.pressed and not e.echo:
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < _box.get_child_count() - 1:
			get_viewport().set_input_as_handled()
			pick(n)


## A compact checklist (the car repair): rows [done: bool, name, status, carried: bool] or a String (a note).
## Box, name and status line up in fixed columns; long text wraps inside the panel.
const CHECK_W := 380


func _checklist(rows: Array) -> Control:
	var v := VBoxContainer.new()
	v.name = "Checklist"
	v.add_theme_constant_override("separation", 4)
	v.custom_minimum_size = Vector2(CHECK_W, 0)
	var done_c := Color(0.55, 0.78, 0.5)
	var carry_c := Color(0.9, 0.72, 0.3)
	for r in rows:
		if r is String:
			var n := VeilUI.label(r, 12, VeilUI.MUTED)
			n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			n.custom_minimum_size = Vector2(CHECK_W, 0)
			v.add_child(n)
			continue
		var done: bool = r[0]
		var carried: bool = r.size() > 3 and bool(r[3])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var box := Panel.new()
		box.custom_minimum_size = Vector2(14, 14)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var sb := StyleBoxFlat.new()
		sb.bg_color = done_c if done else (carry_c.darkened(0.45) if carried else Color(0, 0, 0, 0))
		sb.border_color = done_c if done else (carry_c if carried else VeilUI.MUTED.darkened(0.3))
		sb.set_border_width_all(2)
		box.add_theme_stylebox_override("panel", sb)
		h.add_child(box)
		var name_l := VeilUI.label(String(r[1]), 15, VeilUI.TEXT if not done else done_c)
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.custom_minimum_size = Vector2(200, 0)
		h.add_child(name_l)
		var st_l := VeilUI.label(String(r[2]).to_upper(), 12, done_c if done else (carry_c if carried else VeilUI.MUTED.darkened(0.25)))
		st_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		st_l.custom_minimum_size = Vector2(110, 0)
		st_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(st_l)
		v.add_child(h)
	return v
