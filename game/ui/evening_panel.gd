extends CanvasLayer
class_name VeilEveningPanel
## THE VEIL - "TONIGHT": one sheet before the lights go out (game/world/nights.gd). Who eats, who gets medicine, who keeps watch, how many boards go on the back door. Shown over the paused game like
## every other choice; `await ask(...)` gives back true (to bed) or false (not yet).  Tests press the same buttons (`press`).

signal closed(sleep: bool)

var nights: Node
var may_wait := true
var _open := false
var _paused := false
var _player: Node
var _rows: GridContainer
var _head: Label
var _door: Label
var _note: Label
var _boards: HBoxContainer
var _sleep: Button
var buttons := {}                       ## "eat:Ruth", "treat:Sarah", "watch:You", "board+", "board-", "sleep", "wait" -> Button


func _ready() -> void:
	add_to_group("veil_choice_panel")
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _open


func press(id: String) -> void:
	if buttons.has(id) and is_instance_valid(buttons[id]) and not (buttons[id] as Button).disabled:
		(buttons[id] as Button).pressed.emit()


func ask(n: Node, player: Node, wait_too: bool) -> bool:
	nights = n
	may_wait = wait_too
	_player = player
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", VeilUI.panel_style())
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(VeilUI.label("TONIGHT", 22, VeilUI.ACCENT))
	_head = VeilUI.label("", 16, VeilUI.MUTED)
	v.add_child(_head)
	_rows = GridContainer.new()
	_rows.columns = 5
	_rows.add_theme_constant_override("h_separation", 12)
	_rows.add_theme_constant_override("v_separation", 5)
	v.add_child(_rows)
	if nights.threat() > 0:
		_boards = HBoxContainer.new()
		_boards.add_theme_constant_override("separation", 12)
		v.add_child(_boards)
		_door = VeilUI.label("", 16)
		v.add_child(_door)
	_note = VeilUI.label("", 15, Color(0.98, 0.76, 0.38))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART          # (as wide as the table over it, never wider)
	_note.custom_minimum_size.x = 420
	v.add_child(_note)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	v.add_child(foot)
	_sleep = _button("sleep", "Go to Sleep", func(): _close(true))
	foot.add_child(_sleep)
	if may_wait:
		foot.add_child(_button("wait", "Not Yet", func(): _close(false)))
	_fill()
	_open = true
	if _player and "controls_enabled" in _player:
		_player.controls_enabled = false
		_player.look_enabled = false
	_paused = not get_tree().paused
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sleep.grab_focus.call_deferred()
	return await closed


func _close(sleep: bool) -> void:
	if not _open:
		return
	_open = false
	visible = false
	if _paused:
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _player and is_instance_valid(_player) and "controls_enabled" in _player and may_wait:
		_player.controls_enabled = not sleep
		_player.look_enabled = true
	closed.emit(sleep)


func _button(id: String, text: String, what: Callable, on := false) -> Button:
	var b := VeilUI.button(text)
	b.custom_minimum_size = Vector2(150, 30)
	if on:
		b.add_theme_color_override("font_color", VeilUI.ACCENT)
	b.pressed.connect(what)
	buttons[id] = b
	return b


func _again(id: String, why := "") -> void:
	_fill()
	_note.text = why if why != "" else nights.warning()
	if buttons.has(id) and is_instance_valid(buttons[id]):
		(buttons[id] as Button).grab_focus()


func _fill() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var stock: Dictionary = nights.stock()
	_head.text = "Food %d    Water %d    Medicine %d        enough for %d of %d" % [stock["food"], stock["water"], stock["medical"], nights.meals(), nights.people().size()]
	for who in nights.people():
		var n := String(who)
		var l := VeilUI.label(nights.called(n), 18)
		l.custom_minimum_size.x = 90
		_rows.add_child(l)
		var s: Array = nights.state_of(n)
		var sl := VeilUI.label(s[0], 15, Color(0.95, 0.5, 0.4) if s[1] else VeilUI.MUTED)
		sl.custom_minimum_size.x = 170
		_rows.add_child(sl)
		var eats: bool = nights.plan["eat"].has(n)
		_rows.add_child(_button("eat:" + n, "Eats" if eats else "Goes Without", func(): _again("eat:" + n, nights.toggle_meal(n)), eats))
		var cost: int = nights.cure_cost(n)
		if cost > 0:
			_rows.add_child(_button("treat:" + n, "Medicine (%d)" % cost, func(): _again("treat:" + n, nights.cure(n))))
		else:
			_rows.add_child(Control.new())
		if nights.can_watch(n):
			var w: bool = nights.plan["watch"] == n
			_rows.add_child(_button("watch:" + n, "Keeps Watch" if w else "Sleeps", func(): _again("watch:" + n, nights.toggle_watch(n)), w))
		else:
			_rows.add_child(Control.new())
	if _boards:
		for c in _boards.get_children():
			_boards.remove_child(c)
			c.queue_free()
		var bl := VeilUI.label(("Boards on the back door: %d of 3    (%d in the stores)" % [nights.boards(), stock["boards"]]) if stock["boards"] > 0 or nights.boards() >= 3 else "Boards on the back door: %d of 3    (some lie about town)" % nights.boards(), 16)
		bl.custom_minimum_size.x = 400
		_boards.add_child(bl)
		var up := _button("board+", "Put One Up", func(): _again("board+", nights.board(1)))
		up.disabled = nights.boards() >= 3 or stock["boards"] <= 0
		_boards.add_child(up)
		var h: int = nights.holds()
		_door.text = ["The back door won't hold if something comes.", "The back door might not hold.", "The back door should hold."][h]
		var g := String(nights.plan.get("watch", ""))
		if h < 2 and not g in ["", "You"]:                       # (it is them it may go for)
			_door.text += " %s will be standing right behind it." % VeilNights.called(g)
		_door.add_theme_color_override("font_color", [Color(0.95, 0.5, 0.4), Color(0.98, 0.76, 0.38), VeilUI.ACCENT][h])
	_note.text = nights.warning()
