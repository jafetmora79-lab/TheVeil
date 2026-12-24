extends CanvasLayer
class_name VeilHUD
## In-game HUD, built in code: crosshair dot, interaction prompt, subtle objective text, subtitles, fade,
## title card, inventory (Tab), pause menu (Esc) with settings, save and quit, and the end-of-opening card.

signal pause_toggled(paused: bool)
signal save_requested
signal quit_to_menu

var root: Control
var fade: ColorRect
var prompt: Label
var dot: ColorRect
var goal_l: Label
var step_l: Label
var obj_box: VBoxContainer
var sub: Label
var confirm_l: Label         ## CLICK / E - CONTINUE  ·  HOLD E - SKIP while a line is up and the player is not free
var speaker_l: Label         ## the speaker's name above every subtitle
var caption_l: Label         ## location caption (arrival shot)
const SPEAKER_NAMES := {"Distant voice": "UNKNOWN VOICE", "Survivor": "DAVID"}
var _hold := 0.0
const SKIP_HOLD := 0.8                  ## seconds E / the mouse button is held to skip the rest of a conversation
var skip_progress := 0.0               ## 0..1 while holding to skip (tests)
var _hold_spent := false
var title: Label
var hint: Label
var speed_l: Label
var inv_panel: VeilInventoryPanel
var quick: VeilQuickSlots
var hide_quick := false                 ## the hotbar stays hidden (the opening cinematic: review note #1)
var pause_panel: Control
var settings: SettingsPanel
var end_panel: PanelContainer
var click_hint: Label
var _obj_tween: Tween


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	dot = ColorRect.new()
	dot.color = Color(1, 1, 1, 0.55)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position = -dot.size / 2
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dot)
	prompt = _centered_label("", 20, 0.5, 0.60)
	obj_box = VBoxContainer.new()
	obj_box.position = Vector2(34, 28)
	obj_box.modulate.a = 0.0
	root.add_child(obj_box)
	goal_l = VeilUI.label("", 15, VeilUI.MUTED)
	step_l = VeilUI.label("", 19)
	obj_box.add_child(goal_l)
	obj_box.add_child(step_l)
	sub = _centered_label("", 21, 0.5, 0.86)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.anchor_left = 0.2                                  # long lines wrap well inside the screen, clear of the hotbar
	sub.anchor_right = 0.8
	sub.add_theme_color_override("font_color", Color(1, 1, 1, 1))     # white pixel text, black outline
	speaker_l = _centered_label("", 15, 0.5, 0.80)         # who is talking, above the line
	speaker_l.add_theme_color_override("font_color", Color(0.93, 0.83, 0.55, 1))
	confirm_l = _centered_label("", 13, 0.5, 0.925)
	confirm_l.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	confirm_l.visible = false
	caption_l = _centered_label("", 17, 0.5, 0.74)         # small location caption (never over a sign)
	caption_l.modulate.a = 0.0
	title = _centered_label("", 34, 0.5, 0.42)
	title.modulate.a = 0.0
	chapter_l = _centered_label("", 26, 0.5, 0.17)        # chapter titles: upper screen, clear of signs and subtitles
	chapter_l.modulate.a = 0.0
	hint = _centered_label("", 15, 0.5, 0.965)
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN               # extra lines grow upward, off the bottom edge
	hint.add_theme_color_override("font_color", VeilUI.MUTED)
	speed_l = VeilUI.label("", 16, VeilUI.MUTED)
	speed_l.anchor_left = 1.0
	speed_l.anchor_right = 1.0
	speed_l.anchor_top = 1.0
	speed_l.anchor_bottom = 1.0
	speed_l.position = Vector2(-150, -48)
	root.add_child(speed_l)
	click_hint = _centered_label("Click to look around", 18, 0.5, 0.5)
	click_hint.visible = false
	_hold_ring = VeilHoldRing.new()                          # the "hold to use" progress ring around the crosshair
	_hold_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hold_ring)
	_build_inventory()
	_build_pause()
	_build_end()
	_build_survival()
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 1)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	Game.objective_changed.connect(set_objective)
	Game.inventory_changed.connect(_refresh_inventory)
	Dialogue.line_started.connect(func(spk, t, d):
		speaker_l.text = Game.player_name.to_upper() if spk == "" else String(SPEAKER_NAMES.get(spk, String(spk).to_upper()))
		_line_time = float(d)
		_blip_on = String(spk) != "" and Dialogue.confirm_mode          # companions and NPCs "speak"; the protagonist thinks
		_blip_pitch = 0.9 + float(absi(String(spk).hash()) % 100) / 100.0 * 0.4      # one stable voice pitch per speaker
		show_subtitle(t))
	Dialogue.line_finished.connect(func():
		speaker_l.text = ""
		show_subtitle(""))


# ------------------------------------------------------------------ survival (health / stamina)
var surv: Control
var hp_fill: ColorRect
var st_fill: ColorRect
var hurt_flash: ColorRect
const BAR_W := 168.0


## Small, restrained bars bottom-left (pixel-sized, no arcade frames); hidden during the ordinary opening.
func _build_survival() -> void:
	surv = Control.new()
	surv.anchor_top = 1.0
	surv.anchor_bottom = 1.0
	surv.position = Vector2(34, -92)
	surv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surv.visible = false
	surv.modulate.a = 0.0
	root.add_child(surv)
	var rows := [["HEALTH", Color(0.78, 0.16, 0.12)], ["STAMINA", Color(0.86, 0.86, 0.8)]]
	for i in 2:
		var l := VeilUI.label(rows[i][0], 15)
		l.position = Vector2(0, i * 34)
		surv.add_child(l)
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0.75)
		bg.position = Vector2(150, i * 34 + 10)
		bg.size = Vector2(BAR_W + 4, 12)
		surv.add_child(bg)
		var fill := ColorRect.new()
		fill.color = rows[i][1]
		fill.position = Vector2(152, i * 34 + 12)
		fill.size = Vector2(BAR_W, 8)
		surv.add_child(fill)
		if i == 0:
			hp_fill = fill
		else:
			st_fill = fill
	hurt_flash = ColorRect.new()
	hurt_flash.color = Color(0.55, 0.0, 0.0, 0.0)
	hurt_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hurt_flash)


func set_survival_visible(on: bool) -> void:
	surv.visible = true
	create_tween().tween_property(surv, "modulate:a", 1.0 if on else 0.0, 0.8)
	if not on:
		get_tree().create_timer(0.8).timeout.connect(func(): surv.visible = false)


func set_health(v: float, m: float) -> void:
	hp_fill.size.x = roundf(BAR_W * clampf(v / m, 0.0, 1.0) / 4.0) * 4.0       # 4 px steps: pixel-style bar


func set_stamina(v: float, m: float) -> void:
	st_fill.size.x = roundf(BAR_W * clampf(v / m, 0.0, 1.0) / 4.0) * 4.0
	st_fill.color = Color(0.86, 0.86, 0.8) if v / m > 0.25 else Color(0.85, 0.55, 0.2)


func damage_flash(strength := 1.0) -> void:
	hurt_flash.color.a = 0.42 * strength
	create_tween().tween_property(hurt_flash, "color:a", 0.0, 0.5)


## A long title steps down in size until it fits its centred band (70% of the screen width); never below 14.
func _fit(l: Label, base: int) -> void:
	var font: Font = l.get_theme_font("font")
	var room: float = get_viewport().get_visible_rect().size.x * 0.7 - 16.0
	var size := base
	while size > 14 and font and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if size <= 14 else TextServer.AUTOWRAP_OFF


func _centered_label(text: String, size: int, ax: float, ay: float) -> Label:
	var l := VeilUI.label(text, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.15
	l.anchor_right = 0.85
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART                 # a long line wraps inside the label's width instead of running off both edges of the screen
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	return l


var allow_pause := true


## The continue / skip prompt is up while a line is on screen and the player is not walking around freely
## (conversations, cinematics); then a click / E / tap advances exactly one line.
func _dialogue_prompt_on() -> bool:
	if not Dialogue.is_active() or is_paused() or inv_panel.visible:
		return false
	var w := get_parent()
	var p: Node = w.get("player") if w else null
	return Dialogue.confirm_mode or p == null or p.get("controls_enabled") != true


func _unhandled_input(e: InputEvent) -> void:
	if _dialogue_prompt_on() and ((e.is_action_pressed("interact") and not e.is_echo()) or e.is_action_pressed("ui_accept")
			or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)
			or (e is InputEventScreenTouch and e.pressed)):
		Dialogue.advance_any()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("pause") and modal_open():
		# one interface at a time: Esc backs out of the inventory; a decision panel stays until something is chosen
		if inv_panel.visible:
			toggle_inventory()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pause") and allow_pause and not end_panel.visible:
		set_paused(not is_paused())
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("inventory") and not is_paused() and not _choice_open():
		toggle_inventory()
	elif e is InputEventMouseButton and e.pressed and not is_paused() and not end_panel.visible and not inv_panel.visible \
			and not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_d: float) -> void:
	if list_note != null:
		list_note.visible = list_note.wanted and not modal_open() and not get_tree().paused and dot.visible
	_update_reveal(_d)
	_update_marker()
	if not _obj_pending.is_empty() and not scene_holds_objective():
		_flush_objective()
	# continue / skip prompt + hold-to-skip (hold E, the mouse button or a touch for 0.8 s; once per hold)
	var on := _dialogue_prompt_on()
	if quick:
		# locked lines and cinematic cameras: the hotbar steps aside (it comes back with control)
		var w := get_tree().get_first_node_in_group("veil_world")
		var cine = w.get("_cine") if w else null
		var held: bool = hide_quick or inv_panel.visible or on or (w != null and bool(w.get("conversing"))) or (cine != null and is_instance_valid(cine))
		quick.modulate.a = move_toward(quick.modulate.a, 0.0 if held else 1.0, _d * 6.0)
	confirm_l.visible = on
	if on:
		var touch := DisplayServer.is_touchscreen_available() and OS.has_feature("mobile")
		confirm_l.text = "TAP  NEXT      HOLD  SKIP" if touch else "CLICK / E  NEXT      HOLD E  SKIP"
		var held := Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		_hold = _hold + _d if held else 0.0
		if not held:
			_hold_spent = false
		elif _hold > SKIP_HOLD and not _hold_spent:
			_hold_spent = true
			Dialogue.skip()
		# visible skip progress while the button is held (after a short grace, so a normal press shows nothing)
		if held and not _hold_spent and _hold > 0.15:
			var n := clampi(int(round((_hold - 0.15) / (SKIP_HOLD - 0.15) * 10.0)), 0, 10)
			confirm_l.text = "SKIPPING  [" + "#".repeat(n) + "-".repeat(10 - n) + "]"
		skip_progress = clampf(_hold / SKIP_HOLD, 0.0, 1.0) if held and not _hold_spent else 0.0
	else:
		_hold = 0.0
	hint.visible = not Dialogue.is_busy() and not _looking                      # the hint (the shopping list) never sits over a spoken line
	click_hint.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not is_paused() and not end_panel.visible \
		and fade.color.a < 0.5 and not inv_panel.visible and get_tree().get_first_node_in_group("veil_minigame") == null


## A film shot: nothing of the game on the screen (bars, items, objective, dot, hints); the lines spoken, the titles and the fade stay.
func film(on: bool) -> void:
	for n in [dot, obj_box, surv, hint, speed_l, _hold_ring, quick, list_note, prompt]:
		if n is CanvasItem:
			(n as CanvasItem).visibility_layer = 0 if on else 1       # (their own `visible` is run by others)


## At work with the hands (a minigame with its line at the foot of the screen): as a film, and what is spoken stands above that line.
var _working := false


func at_work(on: bool) -> void:
	if on == _working:
		return
	_working = on
	film(on)
	for q in [[speaker_l, 0.085], [sub, 0.085], [confirm_l, 0.085], [caption_l, 0.54]]:
		q[0].anchor_top += -q[1] if on else q[1]
		q[0].anchor_bottom += -q[1] if on else q[1]


# ------------------------------------------------------------------ basics
func set_prompt(t: String) -> void:
	prompt.text = t
	dot.color.a = 0.9 if t != "" else 0.45
	# with a thing held up to look at (inspect_case.gd) the line goes to the bottom of the screen, off the thing itself, and the crosshair and the hint line there make room
	_looking = t.contains("[Mouse] Turn")
	prompt.anchor_top = 0.965 if _looking else 0.60
	prompt.anchor_bottom = prompt.anchor_top
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN if _looking else Control.GROW_DIRECTION_BOTH
	dot.visible = not _looking


var _looking := false


## Typewriter reveal: a line types itself out (about 48 characters a second, never slower than 60 % of the line's
## own time so short lines still finish well before they leave), and while an NPC speaks a very quiet, pitch-varied
## blip plays every other letter, so spoken lines have a "voice" without any recorded dialogue.
const REVEAL_CPS := 48.0
const REVEAL_FRACTION := 0.6
var _reveal := -1.0                      ## characters revealed so far; -1 = not revealing
var _reveal_cps := REVEAL_CPS
var _line_time := 2.5
var _blip_on := false
var _blip_pitch := 1.0
var _blip_count := 0
var _blip_player: AudioStreamPlayer
var _blip_stream: AudioStreamWAV


func show_subtitle(t: String) -> void:
	t = t.replace("<br>", "\n")                 # authored manual line breaks
	sub.text = t
	_blip_count = 0
	if t == "" or DisplayServer.get_name() == "headless":
		sub.visible_characters = -1
		_reveal = -1.0
		return
	sub.visible_characters = 0
	_reveal = 0.0
	_reveal_cps = maxf(REVEAL_CPS, float(t.length()) / maxf(REVEAL_FRACTION * _line_time, 0.2))


func _update_reveal(delta: float) -> void:
	if _reveal < 0.0:
		return
	_reveal += _reveal_cps * delta
	var total := sub.text.length()
	var shown := mini(int(_reveal), total)
	if shown > sub.visible_characters:
		if _blip_on:
			for i in range(maxi(sub.visible_characters, 0), shown):
				var ch := sub.text.substr(i, 1)
				if ch != " " and ch != "\n":
					_blip_count += 1
					if _blip_count % 2 == 0:
						_play_blip()
		sub.visible_characters = shown
	if shown >= total:
		sub.visible_characters = -1
		_reveal = -1.0


func _play_blip() -> void:
	if _blip_player == null:
		_blip_stream = _make_blip()
		_blip_player = AudioStreamPlayer.new()
		_blip_player.stream = _blip_stream
		_blip_player.volume_db = -24.0
		add_child(_blip_player)
	_blip_player.pitch_scale = _blip_pitch * randf_range(0.93, 1.08)
	_blip_player.play()


## A 45 ms soft sine blip with a fast decay, generated in code.
static func _make_blip() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.045)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := exp(-t * 70.0) * minf(1.0, float(i) / 40.0)
		var v := (sin(TAU * 440.0 * t) + 0.3 * sin(TAU * 880.0 * t)) * 0.5 * env
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func set_hint(t: String) -> void:
	# the opening's controls line belongs to Chapter 1 only (from Cline 6a6af35)
	if Game.chapter_number() > 1 and t == "WASD move · Mouse look · Shift sprint · Space jump · Ctrl crouch · E interact · Tab inventory · Esc pause":
		hint.text = ""
	else:
		hint.text = t
	if t != "" and not t.begins_with("WASD"):
		# a hint never stays up for good (a line set by a scene that never cleared it was still on screen chapters later)
		_hint_id += 1
		var my := _hint_id
		get_tree().create_timer(14.0).timeout.connect(func(): if my == _hint_id and is_instance_valid(hint): hint.text = "")


var _hint_id := 0

# ------------------------------------------------------------------ a list on the left of the screen (the shopping)
var list_note: VeilListNote


## The paper list, pinned under the objective: rows [done, what, what counts]; `foot` is what to do next (`ready`: the list is complete).
func show_list(head: String, rows: Array, foot: String, ready := false) -> void:
	if list_note == null:
		list_note = VeilListNote.new()
		list_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(list_note)
		root.move_child(list_note, 0)
	list_note.write(head, rows, foot, ready)
	list_note.wanted = true


func hide_list() -> void:
	if list_note != null:
		list_note.wanted = false


func set_speed(kmh: float) -> void:
	speed_l.text = "%d km/h" % roundi(kmh) if kmh >= 0.0 else ""
	var w := get_tree().get_first_node_in_group("veil_world")
	var car = w.get("sedan") if w else null
	var on: bool = kmh >= 0.0 and car != null and car.survival        # the gauges, once the car counts fuel
	if on and _gauge == null:
		_gauge = Control.new()
		_gauge.name = "CarGauge"
		_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gauge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_gauge.set_anchors_preset(Control.PRESET_FULL_RECT)
		speed_l.get_parent().add_child(_gauge)
		_gauge.draw.connect(_draw_gauge)
	if _gauge != null:
		_gauge.visible = on
		if on and absf(_gauge_was.x - car.fuel) + absf(_gauge_was.y - car.condition) > 0.002:
			_gauge_was = Vector2(car.fuel, car.condition)
			_gauge.queue_redraw()


var _gauge: Control
var _gauge_was := Vector2(-1, -1)


## What is left in the tank, and of the engine.
func _draw_gauge() -> void:
	var U := VeilMiniUI
	var r := Rect2(U.snap(_gauge.size - Vector2(270, 122)), Vector2(250, 66))
	U.plate(_gauge, r)
	U.text(_gauge, r.position + Vector2(50, 20), "FUEL", U.BONE, 74)
	U.text(_gauge, r.position + Vector2(50, 46), "ENGINE", U.BONE, 74)
	U.meter(_gauge, Rect2(r.position + Vector2(94, 12), Vector2(142, 16)), _gauge_was.x, U.GREEN if _gauge_was.x > 0.2 else U.RED)
	U.meter(_gauge, Rect2(r.position + Vector2(94, 38), Vector2(142, 16)), _gauge_was.y, U.GREEN if _gauge_was.y > 0.35 else U.RED)


## Objectives wait for the scene that unlocked them: a flag set at the start of a cinematic, a conversation, a
## creature scene or any stretch where control is held would otherwise show the next goal while the previous scene
## is still playing. Only the latest objective is kept (never two chapters' at once); the same one is never
## re-announced. Skipping a scene ends the hold like finishing it; a load arrives the same way (refresh_objective).
var _obj_pending: Array = []          ## [goal, step] waiting for the scene to end
var _obj_shown: Array = ["", ""]


func set_objective(goal: String, step: String) -> void:
	if [goal, step] == _obj_shown and _obj_pending.is_empty():
		return
	_obj_pending = [goal, step]
	if not scene_holds_objective():
		_flush_objective()


## True while a scene is playing: a locked line, a conversation, a cinematic camera, a creature scene, held control.
func scene_holds_objective() -> bool:
	if _dialogue_prompt_on():
		return true
	var w := get_tree().get_first_node_in_group("veil_world")
	if w == null:
		return false
	if bool(w.get("conversing")) or w.get("_encounter_running") == true:
		return true
	var cine = w.get("_cine")
	if cine != null and is_instance_valid(cine):
		return true
	var p = w.get("player")
	if p and is_instance_valid(p) and p.visible and not bool(w.get("in_car")) and p.get("controls_enabled") == false:
		return true
	var s = w.get_node_or_null("Struggle")
	return s != null and s.get("active") == true


func _flush_objective() -> void:
	if _obj_pending.is_empty():
		return
	var goal: String = _obj_pending[0]
	var step: String = _obj_pending[1]
	_obj_pending = []
	if [goal, step] == _obj_shown:
		return
	_obj_shown = [goal, step]
	_show_objective(goal, step)


func _show_objective(goal: String, step: String) -> void:
	if _obj_tween:
		_obj_tween.kill()
	_obj_tween = create_tween()
	_obj_tween.tween_property(obj_box, "modulate:a", 0.0, 0.25)
	_obj_tween.tween_callback(func():
		goal_l.text = goal.to_upper() if goal != "" else ""
		step_l.text = step)
	_obj_tween.tween_property(obj_box, "modulate:a", 1.0, 0.5)
	_obj_tween.tween_interval(6.0)
	_obj_tween.tween_property(obj_box, "modulate:a", 0.55, 1.5)


func fade_to(alpha: float, t: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", alpha, t)
	await tw.finished


## Small location caption near the bottom (the arrival shot uses it: the store's own sign is the focus).
func location_caption(text: String, hold := 2.2) -> void:
	caption_l.text = text
	var tw := create_tween()
	tw.tween_property(caption_l, "modulate:a", 1.0, 0.7)
	tw.tween_interval(hold)
	tw.tween_property(caption_l, "modulate:a", 0.0, 1.0)
	await tw.finished


## Chapter title (start) or completion card, numbered from game/data/chapters.json. A start card shows once per
## playthrough (flag chapter_card_<n>), never again after a load.
var chapter_l: Label


func chapter_start(n: int, hold := 2.6) -> void:
	if Game.has_flag("chapter_card_%d" % n):
		return
	Game.set_flag("chapter_card_%d" % n)
	await _chapter_card(Game.chapter_label(n), hold)


## A chapter opens (owner's note #135): the picture is black, the number and the title come up out of it, then where we are, then the place itself; last, what there is to do.
## The caller holds the player and has already gone to black (it goes there by itself otherwise). Seen once: after that only the place.
var _open_card: VBoxContainer
var presenting := false


func chapter_present(n: int, place := "", hold := 2.4, lights := Callable()) -> void:      ## (lights: called as the picture comes up)
	presenting = true
	var first := not Game.has_flag("chapter_card_%d" % n)
	if fade.color.a < 0.99:
		await fade_to(1.0, 0.7)
	if first:
		Game.set_flag("chapter_card_%d" % n)
		var full := Game.chapter_label(n)
		chapter_l.text = full                        # (what the chapter is called, for whoever asks: not shown twice)
		if _open_card == null:
			_open_card = VBoxContainer.new()
			_open_card.anchor_left = 0.1
			_open_card.anchor_right = 0.9
			_open_card.anchor_top = 0.44
			_open_card.anchor_bottom = 0.44
			_open_card.grow_vertical = Control.GROW_DIRECTION_BOTH
			_open_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_open_card.add_theme_constant_override("separation", 14)
			root.add_child(_open_card)
			for i in 4:
				if i == 2:
					var line := ColorRect.new()
					line.color = Color(0.72, 0.2, 0.16)
					line.custom_minimum_size = Vector2(0, 2)
					line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					_open_card.add_child(line)
				else:
					var l := VeilUI.label("", [20, 46, 0, 18][i])
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					_open_card.add_child(l)
			(_open_card.get_child(0) as Label).add_theme_color_override("font_color", VeilUI.MUTED)
		var cut := full.split("  —  ")
		var a := _open_card.get_child(0) as Label
		var b := _open_card.get_child(1) as Label
		var bar := _open_card.get_child(2) as ColorRect
		var d := _open_card.get_child(3) as Label
		a.text = cut[0]
		b.text = cut[1] if cut.size() > 1 else ""
		_fit(b, 46)
		d.text = place
		_open_card.modulate.a = 1.0
		_open_card.visible = true
		bar.custom_minimum_size.x = 0.0
		for x in [a, b, d]:
			(x as Label).modulate.a = 0.0
		await get_tree().create_timer(0.5).timeout
		Sfx.play("colossus_step", _ear(), -2.0, 0.6)
		var tw := create_tween()
		tw.tween_property(a, "modulate:a", 1.0, 0.7)
		tw.tween_property(b, "modulate:a", 1.0, 1.1)
		tw.parallel().tween_property(bar, "custom_minimum_size:x", 360.0, 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(d, "modulate:a", 1.0, 0.7)
		tw.tween_interval(hold)
		tw.tween_property(_open_card, "modulate:a", 0.0, 0.9)
		await tw.finished
		_open_card.visible = false
	elif place != "":
		location_caption(place, 2.2)
	if lights.is_valid():
		lights.call()
	await fade_to(0.0, 1.8)
	presenting = false
	if first:
		_what_next()


## The thing to do now, once, in the middle of the lower screen; it is in the corner after that.
func _what_next() -> void:
	await get_tree().create_timer(0.4).timeout
	var t := String(Game.current_step().get("text", ""))
	if t != "" and not Dialogue.is_busy():
		location_caption(t, 3.2)


## For a chapter that begins in the middle of free play: hold, black, the card, and everything as it was.
func chapter_cut(n: int, place := "") -> void:
	if Game.has_flag("chapter_card_%d" % n):
		return
	var w := get_tree().get_first_node_in_group("veil_world")
	var p: Node = w.player if w != null else null
	while w != null and (w.conversing or Dialogue.is_busy() or not p.controls_enabled and fade.color.a < 0.5):
		await get_tree().process_frame               # a talk, a scene: it ends first
	if Game.has_flag("chapter_card_%d" % n):
		return
	if p:
		p.controls_enabled = false
		p.velocity = Vector3.ZERO
	await chapter_present(n, place)
	if p:
		p.controls_enabled = true


func _ear() -> Vector3:
	var c := get_viewport().get_camera_3d()
	return c.global_position if c else Vector3.ZERO


func chapter_complete(n: int, hold := 3.2) -> void:
	await _chapter_card(Game.chapter_label(n, true), hold)


func _chapter_card(text: String, hold: float) -> void:
	chapter_l.text = text
	_fit(chapter_l, 26)
	var tw := create_tween()
	tw.tween_property(chapter_l, "modulate:a", 1.0, 0.9)
	tw.tween_interval(hold)
	tw.tween_property(chapter_l, "modulate:a", 0.0, 1.2)
	await tw.finished


func title_card(text: String, hold := 2.6) -> void:
	title.text = text
	_fit(title, 34)
	var tw := create_tween()
	tw.tween_property(title, "modulate:a", 1.0, 0.9)
	tw.tween_interval(hold)
	tw.tween_property(title, "modulate:a", 0.0, 1.2)
	await tw.finished


# ------------------------------------------------------------------ inventory
func _build_inventory() -> void:
	# the survival-horror inventory screen (game/ui/inventory_panel.gd); inv_panel / toggle_inventory() keep
	# their old meaning for callers (Chapter 5 opens it to check the supplies)
	inv_panel = VeilInventoryPanel.new()
	inv_panel.name = "Inventory"
	inv_panel._hud = self
	root.add_child(inv_panel)
	inv_panel.closed.connect(func(): _inventory_input(false))
	quick = VeilQuickSlots.new()
	quick.name = "QuickSlots"
	root.add_child(quick)


func _refresh_inventory() -> void:
	if inv_panel:
		inv_panel.refresh()


## While the inventory is open the world gets no input (no interacting or walking behind the screen).
var _inv_held := false


func _inventory_input(open: bool) -> void:
	var w := get_parent()
	var p: Node = w.get("player") if w else null
	if open:
		_inv_held = p != null and p.get("controls_enabled") == true
		if _inv_held:
			p.set("controls_enabled", false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		if _inv_held and p:
			p.set("controls_enabled", true)
		_inv_held = false
		if not is_paused():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------------ destination marker (one, reusable)
## set_marker(target, label): target is a Node3D (followed) or a Vector3; null hides it. A small pale diamond with
## the distance, clamped to the screen edge (pointing the way) when the target is off-screen or behind you.
var _mk: Control
var _mk_label: Label
var _mk_target: Variant = null
var _mk_name := ""
var marker_visible := false             ## tests


func set_marker(target: Variant, label := "") -> void:
	_mk_target = target
	_mk_name = label
	if _mk == null:
		_mk = Control.new()
		_mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var d := _diamond_node(7.0)                       # the objective diamond: pale yellow, a dark outline
		_mk.add_child(d)
		_mk_dot = d
		_mk_arrow = Polygon2D.new()                    # off screen: a small arrow pointing the way instead
		_mk_arrow.polygon = PackedVector2Array([Vector2(12, 0), Vector2(-6, -7), Vector2(-2, 0), Vector2(-6, 7)])
		_mk_arrow.color = Color(0.86, 0.9, 0.86, 0.9)
		_mk_arrow.visible = false
		_mk.add_child(_mk_arrow)
		_mk_label = VeilUI.label("", 13, VeilUI.MUTED)
		_mk_label.position = Vector2(-60, 8)
		_mk_label.size = Vector2(120, 20)
		_mk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_mk.add_child(_mk_label)
		root.add_child(_mk)
		_mk.visible = false


var _mk_dot: Node2D
const DIAMOND_FILL := Color(0.97, 0.93, 0.7, 0.95)
const DIAMOND_EDGE := Color(0.08, 0.07, 0.06, 0.9)


## A small diamond: pale-yellow fill, dark outline (readable in the fog, never a big icon).
func _diamond_node(r: float) -> Node2D:
	var n := Node2D.new()
	var pts := PackedVector2Array([Vector2(0, -r), Vector2(r * 0.8, 0), Vector2(0, r), Vector2(-r * 0.8, 0)])
	var edge := Polygon2D.new()
	edge.polygon = PackedVector2Array([Vector2(0, -r - 2), Vector2(r * 0.8 + 2, 0), Vector2(0, r + 2), Vector2(-r * 0.8 - 2, 0)])
	edge.color = DIAMOND_EDGE
	n.add_child(edge)
	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = DIAMOND_FILL
	n.add_child(fill)
	return n


## Where a marker sits on its target: above a person's head (not in it), just above an object's interaction point.
static func marker_point(t: Node3D) -> Vector3:
	if t is CharacterBody3D or t.has_meta("npc_name") or t is VeilSurvivorBody:
		return t.global_position + Vector3(0, 2.1, 0)
	if t is Interactable:
		return (t as Interactable).focus_point() + Vector3(0, 0.35, 0)
	return t.global_position
var _mk_arrow: Polygon2D
## When no story destination is set: a fallback (the way back to the current shelter), from game/ui/nav_map.gd.
var marker_fallback: Callable
## The town map's search destination (game/ui/nav_map.gd): [point, name, priority] or [].
var marker_override: Callable


## No marker during cinematics, creature scenes or held control (driving keeps it).
func _marker_blocked() -> bool:
	var w := get_tree().get_first_node_in_group("veil_world")
	if w == null:
		return false
	if w.get("_cine") and is_instance_valid(w.get("_cine")):
		return true
	if w.get("_encounter_running") == true or w.get("conversing") == true:
		return true
	var p = w.get("player")
	return p != null and not w.get("in_car") and not p.controls_enabled


## A few extra small diamonds over the things a list objective still needs (the shopping list): key -> Node3D.
## Hidden behind walls, far off, in cinematics, dialogue and menus.
var world_diamonds := {}
var _mk_at: Variant = null              ## where the big marker points this frame
var _wd_nodes := {}


func world_diamond(key: String, target: Variant) -> void:
	if target == null:
		world_diamonds.erase(key)
		if _wd_nodes.has(key):
			(_wd_nodes[key] as Node).queue_free()
			_wd_nodes.erase(key)
		return
	world_diamonds[key] = target


func _update_world_diamonds() -> void:
	var cam := get_viewport().get_camera_3d()
	var hide: bool = cam == null or inv_panel.visible or is_paused() or Dialogue.is_active() or _marker_blocked()
	for key in world_diamonds.keys():
		var t = world_diamonds[key]
		if not (t is Node3D) or not is_instance_valid(t):
			world_diamond(key, null)
			continue
		if not _wd_nodes.has(key):
			var dn := _diamond_node(5.0)
			root.add_child(dn)
			_wd_nodes[key] = dn
		var n: Node2D = _wd_nodes[key]
		var p := marker_point(t)
		var twice: bool = String(key).begins_with("beacon_") and marker_visible and _mk_at is Vector3 and ((_mk_at as Vector3) - p).length() < 9.0     # (the big marker is on it already)
		var show := not hide and not twice and not cam.is_position_behind(p) and cam.global_position.distance_to(p) < 22.0
		if show:
			var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p, 1))
			show = hit.is_empty() or (hit["position"] as Vector3).distance_to(p) < 0.6
		n.visible = show
		if show:
			n.position = cam.unproject_position(p) + Vector2(0, sin(Time.get_ticks_msec() * 0.004 + n.get_instance_id()) * 2.0)


func _update_marker() -> void:
	_update_world_diamonds()
	if _mk == null and marker_fallback.is_valid():
		set_marker(null, "")
	if _mk == null:
		return
	var pos: Variant = null
	var name := _mk_name
	# the map's search destination: [world point, name, takes priority (out scavenging)] - one diamond only: it shows
	# when there is no story destination or while out on a supply run; otherwise it waits and comes back after
	var ov: Array = marker_override.call() if marker_override.is_valid() else []
	var story: bool = (_mk_target is Node3D and is_instance_valid(_mk_target)) or _mk_target is Vector3
	if not ov.is_empty() and (bool(ov[2]) or not story):
		pos = ov[0]
		name = ov[1]
	elif _mk_target is Node3D and is_instance_valid(_mk_target):
		pos = marker_point(_mk_target as Node3D)
	elif _mk_target is Vector3:
		pos = _mk_target
	elif marker_fallback.is_valid():
		var fb: Array = marker_fallback.call()
		if not fb.is_empty():
			pos = fb[0]
			name = fb[1]
	var cam := get_viewport().get_camera_3d()
	if pos == null or cam == null or inv_panel.visible or is_paused() or Dialogue.is_active() or _marker_blocked():
		_mk.visible = false
		marker_visible = false
		return
	var p: Vector3 = pos
	_mk_at = pos
	var dist := cam.global_position.distance_to(p)
	if dist < 1.6:
		_mk.visible = false                       # you are there: the interaction prompt takes over
		marker_visible = false
		return
	var vs := get_viewport().get_visible_rect().size
	var sp := cam.unproject_position(p)
	var behind := cam.is_position_behind(p)
	if behind:
		sp = vs - sp
		sp.y = vs.y - 40.0
	var m := 36.0
	var raw := sp
	sp = Vector2(clampf(sp.x, m, vs.x - m), clampf(sp.y, m, vs.y - m - 30.0))
	var off := behind or raw.distance_to(sp) > 1.0
	_mk_dot.visible = not off
	_mk_arrow.visible = off
	if off:
		# the way to turn: the target's direction in the camera's own frame, flattened onto the screen
		var local := cam.global_transform.affine_inverse() * p
		var d2 := Vector2(local.x, -local.y)
		if behind:
			d2 = Vector2(signf(local.x), 0.0) if absf(local.x) > 0.05 else Vector2(0.0, 1.0)   # turn left / right / around
		_mk_arrow.rotation = d2.angle()
	_mk.position = sp + Vector2(0, sin(Time.get_ticks_msec() * 0.004) * 2.5 if not off else 0.0)     # a gentle bob
	_mk_label.text = ("%s — %d m" % [name, roundi(dist)]) if name != "" else "%d m" % roundi(dist)
	_mk.visible = true
	marker_visible = true


func toggle_inventory() -> void:
	if inv_panel.visible:
		inv_panel.close()
	else:
		inv_panel.open()
		_inventory_input(true)


# ------------------------------------------------------------------ pause
func _build_pause() -> void:
	pause_panel = CenterContainer.new()
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(shade)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", VeilUI.panel_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(VeilUI.label("PAUSED", 26))
	pause_chapter_l = VeilUI.label("", 15, VeilUI.MUTED)        # the chapter the player is in
	v.add_child(pause_chapter_l)
	var b1 := VeilUI.button("Resume")
	b1.pressed.connect(func(): set_paused(false))
	var b2 := VeilUI.button("Save Game")
	b2.pressed.connect(func():
		save_requested.emit()
		b2.text = "Saved"
		get_tree().create_timer(1.2, true).timeout.connect(func(): b2.text = "Save Game"))
	var b3 := VeilUI.button("Settings")
	b3.pressed.connect(func():
		p.visible = false
		settings.visible = true)
	var b4 := VeilUI.button("Main Menu")
	b4.pressed.connect(func(): quit_to_menu.emit())
	var b5 := VeilUI.button("Quit Game")
	b5.pressed.connect(func():
		var w := get_tree().get_first_node_in_group("veil_world")
		if w and w.has_method("save_if_alive"):
			w.save_if_alive()
		get_tree().quit())
	b5.visible = OS.get_name() != "Web"
	for b in [b1, b2, b3, b4, b5]:
		v.add_child(b)
	pause_panel.add_child(p)
	settings = SettingsPanel.new()
	settings.visible = false
	settings.closed.connect(func():
		settings.visible = false
		p.visible = true)
	pause_panel.add_child(settings)
	root.add_child(pause_panel)


var pause_chapter_l: Label


func set_paused(on: bool) -> void:
	pause_panel.visible = on
	if on and pause_chapter_l:
		pause_chapter_l.text = Game.chapter_name(Game.chapter_number())
	settings.visible = false
	for c in pause_panel.get_children():
		if c is PanelContainer and not (c is SettingsPanel):
			c.visible = true
	get_tree().paused = on
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	pause_toggled.emit(on)


func is_paused() -> bool:
	return pause_panel.visible


## Alt-tabbing away (the window loses focus): in free play the pause menu opens, so nothing happens while you are not looking. During a scene that has the player
## in hand (cinematics, conversations, the auto-park, the box shove's lead-in) nothing is paused: those scenes are sequenced with timers and tweens that would fall out
## of step, so they simply carry on and finish by themselves.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT and what != NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		return
	if pause_panel == null or is_paused() or not allow_pause or end_panel.visible or modal_open():
		return
	var w := get_tree().get_first_node_in_group("veil_world")
	if w == null or w.get("player") == null or not w.player.controls_enabled or w.get("conversing") == true or w.get("_cine") != null 			or w.get("_encounter_running") == true:
		return
	set_paused(true)


## Another full-screen interface is up (inventory, a decision / companion / supplies panel): the pause menu does
## not open on top of it.
func modal_open() -> bool:
	return inv_panel.visible or _choice_open()


func _choice_open() -> bool:
	for c in get_tree().get_nodes_in_group("veil_choice_panel"):
		if c.has_method("is_open") and c.is_open():
			return true
	return false


# ------------------------------------------------------------------ end of the opening
func _build_end() -> void:
	end_panel = PanelContainer.new()
	end_panel.add_theme_stylebox_override("panel", VeilUI.panel_style())
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	end_panel.add_child(v)
	v.add_child(VeilUI.label("FRIDAY ERRANDS", 26))
	v.add_child(VeilUI.label("Groceries in the back seat, a new game for tonight.", 18, VeilUI.MUTED))
	v.add_child(VeilUI.label("The drive home continues in the next development phase.", 16, VeilUI.MUTED))
	var b := VeilUI.button("Back to Main Menu")
	b.pressed.connect(func(): quit_to_menu.emit())
	v.add_child(b)
	var c := VeilUI.button("Keep Exploring")
	c.pressed.connect(func():
		end_panel.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	v.add_child(c)
	root.add_child(end_panel)


func set_end_text(title: String, line_a: String, line_b: String) -> void:
	var v: VBoxContainer = end_panel.get_child(0)
	(v.get_child(0) as Label).text = title
	(v.get_child(1) as Label).text = line_a
	(v.get_child(2) as Label).text = line_b


func show_end(drive_seconds: float) -> void:
	var v: VBoxContainer = end_panel.get_child(0)
	var l := VeilUI.label("Drive time: %d s" % roundi(drive_seconds), 15, VeilUI.MUTED)
	v.add_child(l)
	v.move_child(l, 3)
	end_panel.visible = true
	end_panel.position = -end_panel.size / 2
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## "Hold to use" progress (0..1) from the player; the ring is shown only while it is above zero.
var _hold_ring: VeilHoldRing


func set_hold(ratio: float) -> void:
	if _hold_ring:
		_hold_ring.progress = ratio
