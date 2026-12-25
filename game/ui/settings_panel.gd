extends PanelContainer
class_name SettingsPanel
## Mouse sensitivity, master volume, fullscreen (desktop; on the web it asks the browser), head bob.

signal closed


func _ready() -> void:
	add_theme_stylebox_override("panel", VeilUI.panel_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(VeilUI.label("SETTINGS", 26))
	v.add_child(_slider("Mouse sensitivity", "mouse_sensitivity", 0.05, 0.6, 0.01))
	v.add_child(_slider("Master volume", "master_volume", 0.0, 1.0, 0.05))
	v.add_child(_slider("Voices", "voice_volume", 0.0, 1.0, 0.05))
	var fs := CheckButton.new()
	fs.text = "Fullscreen"
	fs.button_pressed = Game.settings["fullscreen"]
	fs.toggled.connect(func(on): Game.set_fullscreen(on))
	v.add_child(fs)
	var hb := CheckButton.new()
	hb.text = "Head bob"
	hb.button_pressed = Game.settings.get("head_bob", true)
	hb.toggled.connect(func(on):
		Game.settings["head_bob"] = on
		Game.save_settings())
	v.add_child(hb)
	var fl := CheckButton.new()
	fl.text = "Film look (vignette, grain)"
	fl.button_pressed = Game.settings.get("film_look", true)
	fl.toggled.connect(func(on):
		Game.settings["film_look"] = on
		Game.save_settings()
		var fx := get_tree().get_first_node_in_group("veil_screen_fx")
		if fx:
			fx._apply_setting())
	v.add_child(fl)
	var mm := CheckButton.new()
	mm.text = "Minimap (N)"
	mm.button_pressed = bool(Game.settings.get("minimap", true))
	mm.toggled.connect(func(on):
		Game.settings["minimap"] = on
		Game.save_settings())
	v.add_child(mm)
	# how hard the town is on the player: how often something happens, how well they see, hear and smell, how loud a jumpscare is (hunt.gd, fear_director.gd). The story's own scenes stay as they are.
	var names := ["Low", "Normal", "High"]
	var sc := VeilUI.button("Scare intensity: " + names[clampi(int(Game.settings.get("scare", 1)), 0, 2)])
	sc.name = "Scare"
	sc.pressed.connect(func():
		Game.settings["scare"] = (int(Game.settings.get("scare", 1)) + 1) % 3
		sc.text = "Scare intensity: " + names[Game.settings["scare"]]
		Game.save_settings())
	v.add_child(sc)
	# the player's own microphone (off until they turn it on): what they say aloud is heard out there
	var mic := CheckButton.new()
	mic.name = "Microphone"
	mic.text = "Microphone: they hear you"
	mic.tooltip_text = "Out scavenging and in a hiding place, the creatures hear what you say aloud. Only how loud it is gets measured; nothing is recorded, kept or sent."
	mic.button_pressed = bool(Game.settings.get("microphone", false))
	var meter := ProgressBar.new()
	meter.name = "MicMeter"
	meter.max_value = 1.0
	meter.show_percentage = false
	meter.custom_minimum_size = Vector2(0, 10)
	meter.visible = mic.button_pressed
	mic.toggled.connect(func(on: bool):
		Game.settings["microphone"] = on
		meter.visible = on
		Game.save_settings())
	v.add_child(mic)
	v.add_child(meter)
	var test := Timer.new()                      # (to see that it works: the bar moves while one talks)
	test.wait_time = 0.05
	test.autostart = true
	test.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(test)
	test.timeout.connect(func():
		VeilMic.listen(self, is_visible_in_tree() and VeilMic.wanted())
		meter.value = VeilMic.level)
	var back := VeilUI.button("Back")
	back.pressed.connect(func():
		Game.save_settings()
		closed.emit())
	v.add_child(back)


func _slider(title: String, key: String, lo: float, hi: float, step: float) -> Control:
	var box := VBoxContainer.new()
	var l := VeilUI.label("%s: %.2f" % [title, Game.settings[key]], 16)
	box.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Game.settings[key]
	s.custom_minimum_size = Vector2(320, 24)
	s.value_changed.connect(func(val):
		Game.settings[key] = val
		l.text = "%s: %.2f" % [title, val]
		Game.apply_settings())
	box.add_child(s)
	return box
