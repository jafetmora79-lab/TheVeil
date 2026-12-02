extends Node
## THE VEIL - DEMO build: Chapters 1-3 (An Ordinary Evening, One Last Stop, The Veil Arrives).
## On when the export has the custom feature "demo" (presets "Web Demo" / "Windows Demo"), or with `-- --demo`.
## - The demo ends after the "2 HOURS LATER" card in the game shop (flag p3_two_hours_later): an end card, then the
##   main menu. The demo's save is cleared there, so Continue never drops into the end again.
## - Locked: chapter select, Watch Preview, trailer mode, review mode (F2) - see the active() checks at each.
## - Saves: the demo build has its own user folder (project.godot: custom_user_dir_name.demo), never the full game's.

const END_FLAG := "p3_two_hours_later"
const END_SECONDS := 9.0

var world: Node
var shown := false


static func active() -> bool:
	return OS.has_feature("demo") or OS.get_cmdline_user_args().has("--demo")


## Called by world.gd once the world is up (does nothing outside the demo).
static func install(w: Node) -> void:
	if not active():
		return
	var d = load("res://game/demo/demo.gd").new()
	d.name = "DemoEnd"
	d.world = w
	w.add_child(d)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.flag_set.connect(func(f: String) -> void:
		if f == END_FLAG:
			_end.call_deferred())


func _end() -> void:
	if shown:
		return
	shown = true
	Game.no_save = true                                   # nothing after this point is saved
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	box.modulate.a = 0.0
	layer.add_child(box)
	for t in [["THE VEIL", 44, Color(1, 1, 1)], ["Thank you for playing the demo.", 20, Color(0.85, 0.88, 0.9)],
			["The mist has only just arrived. The full game continues the story.", 16, Color(0.65, 0.7, 0.74)],
			["Press any key", 14, Color(0.5, 0.55, 0.6)]]:
		var l := VeilUI.label(String(t[0]), int(t[1]))
		l.add_theme_color_override("font_color", t[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var tw := create_tween()
	tw.tween_property(bg, "color:a", 1.0, 1.5)
	tw.tween_property(box, "modulate:a", 1.0, 1.2)
	await tw.finished
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	var t := 0.0
	while t < END_SECONDS and not _pressed:
		await get_tree().process_frame
		t += get_process_delta_time()
	_to_menu()


var _pressed := false


func _input(e: InputEvent) -> void:
	if shown and (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed():
		_pressed = true


func _to_menu() -> void:
	Game.no_save = false
	Game.delete_save()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://game/scenes/MainMenu.tscn")
