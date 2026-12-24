extends Node
class_name VeilIntro
## THE VEIL - the opening cinematic (a new game only, once; hold E or Esc to skip). Rebuilt: it never shows the inside of the home any more
## (the wake-up follows the intro, as before). A normal Friday in Greyhaven seen from above and from the street, with its people (the Meshy
## characters of the living town), then the first wrong notes, then - far off in the haze - the Veil rising and the tripod Colossus walking in it. Title.
##   0  black from the first frame (the camera is parked outside before anything is shown): a car radio, its host; static for half a second
##   1  a crane move over the town at dusk (main street, the lit supermarket); "GREYHAVEN / Friday, 6:40 PM"; "a little fog tonight. Nothing to worry about."
##   2  the supermarket's lit front, pushing in
##   3  a dolly along the shop row's pavement: people walking. The radio dies in the middle of a word, and every one of them stops and stares the same way, down the road
##   4  what they stare at: the woods road, the mist. Deer come running out of it, past the camera
##   5  the game shop's lights stutter
##   6  the player's own street: something heavy walks, far off, and with every step a street lamp goes out, nearer each time. A dog stops barking. A neighbour stands under the last lamp; then he does not
##   7  the roof of the player's house; the camera rises: in the far haze the Veil comes up, the tripod Colossus walks in it, its Grimtalons round it (one call, no more). The lamp in the fog is an eye. THE VEIL.
##      On black, the radio again: "...nothing to worry about." And the player wakes from a nap: all of it may have been a dream.
## What happens at a moment of a shot is a CUE of that shot ([second, callable]): cues stop with the film when it is skipped.
## Only real game things are shown; nothing is changed for good.

signal finished

var world: Node
var cam: Camera3D
var skipped := false
var report := {"shots": 0}
var _radio: AudioStreamPlayer
var _hold := 0.0
var _colossus: Node3D
var _wall: Array = []                 ## the mist curtains of the last shot

const RADIO := "res://game/audio/radio/midnight_drive_lofi.wav"
const COLOSSUS_H := 70.0              ## the tripod's height in the haze (m)


func play(w: Node) -> void:
	world = w
	process_mode = Node.PROCESS_MODE_ALWAYS
	var hud: Node = world.hud
	hud.allow_pause = false
	world.player.set("controls_enabled", false)
	world.player.set("look_enabled", false)
	hud.hide_quick = true
	if hud.get("quick"):
		hud.quick.modulate.a = 0.0
	hud.fade.color.a = 1.0                                   # black from the very first frame
	cam = Camera3D.new()
	cam.name = "IntroCam"
	cam.fov = 55.0
	cam.far = 900.0
	world.add_child(cam)
	cam.global_transform = Transform3D(Basis.looking_at(Vector3(10, 0, -12) - Vector3(-30, 26, 30), Vector3.UP), Vector3(-30, 26, 30))
	cam.current = true                                       # parked outside already: the home is never on screen
	_note_on_fridge()
	for slug in VeilMeshyNpcs.EXTRAS:                                 # the town's people are loaded on a thread now, not in the middle of a shot
		var kind := "Mixamo" if VeilMeshyNpcs.MIXAMO.has(slug) else "Meshy"
		ResourceLoader.load_threaded_request("res://game/prototypes/npc_meshy/CHR_%s_%s.glb" % [slug, kind])
	_warm_colossus()
	_warm_deer()
	_bars_on()
	hud.film(true)
	_build_veil_wall(Vector3(-10, 0, 0), Vector3(0.6, 0, 0.8))       # (the first draw of the mist shader hitched in the last shot)
	world.get_tree().create_timer(1.6).timeout.connect(func():
		if not _colossus_placed:
			for wl in _wall:
				if is_instance_valid(wl):
					wl.visible = false)
	# 0: black, the radio
	if ResourceLoader.exists(RADIO):
		_radio = AudioStreamPlayer.new()
		_radio.stream = load(RADIO)
		_radio.volume_db = -10.0
		add_child(_radio)
		_radio.play(18.0)
	Dialogue.say("intro_radio_a", false, true)
	hud.set_hint("Hold E, or press Esc: skip")
	await _wait(4.4)
	hud.set_hint("")
	if _radio and not skipped:
		_radio.stream_paused = true
		Sfx.play("static", Vector3(-30, 26, 30), -6.0)
		await _wait(0.5)
		_radio.stream_paused = false
	await _wait(0.6)
	# 1-3: the town at dusk
	_shot_living(true)
	hud.fade_to(0.0, 1.6)
	world.get_tree().create_timer(1.8).timeout.connect(func():
		if not skipped and is_instance_valid(world):
			hud.location_caption("GREYHAVEN\nFriday, 6:40 PM", 3.2))
	# a crane move: high over the main street, sinking and drifting along it
	await _shot(Vector3(-30, 26, 30), Vector3(52, 14, 26), Vector3(10, 0, -12), Vector3(44, 0, -14), 8.0, 50.0, 0.0,
		[[1.6, func(): Dialogue.say("intro_radio_b", false, true)]])
	# the supermarket's lit front, pushing in
	await _shot(Vector3(22, 2.4, -2), Vector3(28, 2.6, -8), Vector3(31, 4.2, -30), Vector3(31, 4.2, -30), 4.2, 38.0, 0.015)
	# the shop row at eye level: a slow dolly beside the people on the pavement; the radio dies, and they all stop
	var walk_to := {"Civilian_A": 28.0, "Officer": 32.0, "Joan": 37.5}
	_stand("Civilian_A", Vector3(21.5, 0.2, 5.2))
	_stand("Officer", Vector3(35.0, 0.2, 5.7))
	_stand("Joan", Vector3(40.5, 0.2, 4.9))
	var go := func():
		for k in walk_to:
			_walk(k, Vector3(walk_to[k], 0.2, 5.4))
	go.call()
	await _shot(Vector3(2, 1.7, 1.8), Vector3(21, 1.7, 1.4), Vector3(14, 1.5, 7.0), Vector3(34, 1.5, 6.0), 5.4, 42.0, 0.02,
		[[0.3, func(): Dialogue.say("intro_radio_c", false, true)], [4.5, _radio_dies]])
	_all_stare()
	await _shot(Vector3(21, 1.7, 1.4), Vector3(20.5, 1.75, 3.2), Vector3(34, 1.5, 6.0), Vector3(48, 1.6, 4.6), 3.6, 36.0, 0.008)
	# what they are looking at: the woods road. Everything that lives in there is leaving
	if not skipped:
		Sfx.play_music("res://game/audio/library/music_exploration_tension_LOOP.wav", true, -15.0, 2.5)
	await _shot(Vector3(184, 1.25, 86), Vector3(184, 1.35, 89), Vector3(184, 1.5, 150), Vector3(184, 1.8, 150), 7.0, 42.0, 0.02, [
		[0.2, func(): _deer_run(0)], [0.55, func(): _deer_run(1)], [0.9, func(): _deer_run(2)],
		[6.1, func(): Sfx.bank_at("ev_unknown", Vector3(184, 3, 125), 2.0, 30.0)]])
	_deer_gone()
	var shelf := _game_shelf()
	if not shelf.is_empty():
		var c: Vector3 = shelf[0]
		var along: Vector3 = shelf[1]
		var nrm: Vector3 = shelf[2]
		await _shot(c + nrm * 1.7 - along * 1.3 + Vector3(0, 0.15, 0), c + nrm * 1.45 + along * 0.7 + Vector3(0, 0.05, 0),
			c - along * 0.7, c + along * 0.5, 3.4, 50.0, 0.0,
			[[1.1, func(): if world.has_method("_stutter_lights"): world._stutter_lights(world.game_shop)], [2.5, func(): _step(Vector3(66, 0, 380), -8.0)]])
	await _maple_ave()
	# 7: the driveway and the car; the rise over the roofs; the Veil coming up with the Colossus in it; the title
	var car: Node3D = world.sedan
	if car and not skipped:
		var dir := (Vector3(30, 0, -20) - car.global_position) * Vector3(1, 0, 1)
		dir = dir.normalized()
		var wall_at := car.global_position + dir * 190.0
		_build_veil_wall(wall_at, dir)
		_place_colossus(car.global_position + dir * 235.0)      # inside the wall: a huge shape, barely there
		# the camera starts ON THE ROOF of the player's house (not in the car) and looks out over the town at the Veil, then rises
		var roof := _roof_point(dir)
		var haze := wall_at + Vector3(0, 28, 0)
		await _shot(roof, roof + Vector3(0, 0.5, 0), haze, haze, 2.6, 50.0, 0.015)
		if not skipped:
			Sfx.play_music(Sfx.MUSIC_COLOSSUS, false, -10.0, 1.5)    # the ominous turn, as the camera rises
			Sfx.play("veil_rumble", car.global_position + dir * 60.0 + Vector3(0, 10, 0), 0.0)
		await _shot(roof + Vector3(0, 0.5, 0), roof + Vector3(0, 24, 0) - dir * 6.0, haze, wall_at + Vector3(0, 30, 0), 6.5, 50.0, 0.0,
			[[1.6, func(): _step(wall_at, -2.0)], [3.0, _one_call], [3.6, func(): _step(wall_at, 0.0)], [5.6, func(): _step(wall_at, 2.0)]])
		_creep_wall(dir, 30.0, 8.0)                             # it keeps coming
		await _shot(roof + Vector3(0, 24, 0) - dir * 6.0, roof + Vector3(0, 21, 0) - dir * 10.0,
			wall_at + Vector3(0, 30, 0), wall_at + Vector3(0, 26, 0) - dir * 30.0, 3.2, 32.0, 0.0)      # a long lens: it looms
		# the lamp in the fog goes out. Closer: it was never a lamp. It opens, on us; black
		if not skipped and is_instance_valid(_glow_tc):
			var eye := _glow_tc.eye
			_glow_off = true
			eye.mist_colour = Color(0.25, 0.255, 0.31)
			Sfx.trim_music(-24.0)
			report["eye_fill"] = await eye.scare_shot(cam, func():
				Sfx.trim_music(0.0)
				Sfx.jumpscare("eye")
				Sfx.play("colossus_call", cam.global_position, 10.0, 1.3)
				report["eye_opened"] = true, 1.2, 0.8, 1.25, _skip_now)
			report["eye_faces"] = eye.report.get("faces_view", -1.0)
			Sfx.trim_music(0.0)
	if not skipped:
		hud.fade.color.a = 1.0                                   # a hard cut; the title stands on black
		var order: int = hud.title.get_index()
		hud.title.get_parent().move_child(hud.title, -1)
		hud.title_card("THE VEIL", 2.4)
		await _wait(2.0)
		if not skipped:
			Sfx.play("static", cam.global_position, -8.0)
			Dialogue.say("intro_radio_d", false, true)
		await _wait(2.8)
		hud.title.get_parent().move_child(hud.title, order)
	await _end()


func _skip_now() -> bool:
	_check_skip(world.get_process_delta_time())
	return skipped


## A faint, soft glow where the eye is: drawn through the mist (no depth test, low alpha), so it reads as a lamp seen in fog and nothing else of the creature does.
func _eye_glow(tc: VeilTripodColossus) -> void:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1.0, 0.62, 0.28, 1.0), Color(1.0, 0.4, 0.1, 0.0)])
	g.gradient = gr
	g.width = 128
	g.height = 128
	var sp := Sprite3D.new()
	sp.name = "EyeGlow"
	sp.texture = g
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true
	sp.transparent = true
	sp.modulate = Color(1, 1, 1, 0.0)
	sp.pixel_size = 0.2
	sp.render_priority = 10
	tc.eye.add_child(sp)
	sp.top_level = true
	_glow = sp
	_glow_tc = tc


func _process(_d: float) -> void:
	_hoof -= _d
	if _hoof <= 0.0 and is_instance_valid(cam):
		_hoof = 0.13
		for d in _deer:
			if is_instance_valid(d) and d.state == "run" and d.global_position.distance_to(cam.global_position) < 40.0:
				Sfx.play("step", d.global_position, 0.0, randf_range(0.7, 0.9))
	if is_instance_valid(_glow) and is_instance_valid(_glow_tc) and _glow_tc.eye.skel:
		_glow.global_position = _glow_tc.eye.eye_world_pos()
		_glow_t += _d
		_glow.modulate.a = clampf(_glow_t / 8.0, 0.0, 1.0) * 0.32 * (0.85 + 0.15 * sin(_glow_t * 2.2)) * _glow_k      # it surfaces slowly, never bright
		_glow_k = move_toward(_glow_k, 0.0 if _glow_off else 1.0, _d * 5.0)


var _glow: Sprite3D
var _glow_tc: VeilTripodColossus
var _glow_t := 0.0
var _glow_off := false
var _glow_k := 1.0


func _end() -> void:
	var hud: Node = world.hud
	Sfx.stop_music(2.4)
	await hud.fade_to(1.0, 1.8)                                 # a slow fade to black; the game then fades in from it (no cut)
	await get_tree().create_timer(0.5).timeout
	for wl in _wall:
		if is_instance_valid(wl):
			wl.queue_free()
	_wall.clear()
	_shot_living(false)
	_put_back()
	_deer_gone()
	hud.set_hint("")
	if skipped:
		Dialogue.clear()
	hud.film(false)
	for b in _bars:
		b.queue_free()
	_bars.clear()
	if _radio:
		_radio.queue_free()
	if is_instance_valid(_colossus):
		_colossus.queue_free()
	for b in _birds:
		if is_instance_valid(b):
			b.queue_free()
	if is_instance_valid(cam):
		cam.queue_free()
	world.player.camera.current = true
	hud.hide_quick = false
	if hud.get("quick"):
		hud.quick.modulate.a = 1.0
	Game.set_flag("intro_seen")
	report["done"] = true
	report["skipped"] = skipped
	finished.emit()


## One camera move: position from `a` to `b`, looking from `la` to `lb`, eased, `secs` long (skippable). `fov` eases from the previous lens to this one;
## `sway` is a faint handheld drift (metres). Near geometry never sits between the camera and what it looks at (the camera is pulled in front of it).
func _shot(a: Vector3, b: Vector3, la: Vector3, lb: Vector3, secs: float, fov := 55.0, sway := 0.0, cues: Array = []) -> void:
	if skipped:
		return
	report["shots"] = int(report["shots"]) + 1
	var t := 0.0
	var cut := cam.global_position.distance_to(a) > 1.5      # a hard cut comes in on its own lens, already moving; only a move that goes on eases
	var fov0 := fov + 1.5 if cut else cam.fov
	var ease_t := secs if cut else 1.5
	var todo := cues.duplicate()
	while t < secs and not skipped:
		var k := t / secs
		k = lerpf(k, k * k * (3.0 - 2.0 * k), 0.45 if cut else 1.0)
		while not todo.is_empty() and t >= float(todo[0][0]):
			(todo.pop_front()[1] as Callable).call()
		var p := a.lerp(b, k)
		var look := la.lerp(lb, k)
		if sway > 0.0:
			p += Vector3(sin(t * 1.3), sin(t * 1.9 + 1.0) * 0.7, sin(t * 1.1 + 2.0)) * sway
		p = _clear(p, look)
		if _quake > 0.001:                                      # the ground, under a far step
			p += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _quake
			_quake = move_toward(_quake, 0.0, world.get_process_delta_time() * 0.05)
		cam.fov = lerpf(fov0, fov, minf(t / ease_t, 1.0))
		if (look - p).length() > 0.05:
			cam.global_transform = Transform3D(Basis.looking_at(look - p, Vector3.UP), p)
		var living = world.get("living")
		if living and living.get("focus_override") != null:
			living.focus_override = p
		await world.get_tree().process_frame
		t += world.get_process_delta_time()
		_check_skip(world.get_process_delta_time())


# ------------------------------------------------------------------ the players of it
var _quake := 0.0
var _bars: Array = []
var _was := {}                        ## name -> what a townsperson was before the film borrowed them
var _deer: Array = []
var _hoof := 0.0
var _lamps := {}                      ## Light3D -> [visible, energy, fade begin]


## The film's black bars, under every text.
func _bars_on() -> void:
	var host: Node = world.hud.fade.get_parent()
	for low in [false, true]:
		var r := ColorRect.new()
		r.name = "IntroBar"
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_right = 1.0
		r.anchor_top = 0.885 if low else 0.0
		r.anchor_bottom = 1.0 if low else 0.115
		host.add_child(r)
		host.move_child(r, 0)
		_bars.append(r)


func _person(nm: String) -> Dictionary:
	var living = world.get("living")
	return living.people.get(nm, {}) if living else {}


## A townsperson put somewhere for a shot (only ever on a cut), and out of their routine until the film is over.
func _stand(nm: String, at: Vector3) -> bool:
	var q := _person(nm)
	if skipped or q.is_empty() or not is_instance_valid(q["body"]):
		return false
	var b: Node3D = q["body"]
	if not _was.has(nm):
		_was[nm] = [b.global_transform, b.visible, q["state"]]
	q["state"] = "film"
	q["anim"].walk_to([])
	var s: Vector3 = world.living.safe_point(at)
	b.global_position = s if s.is_finite() else world.living._ground(at)
	b.visible = true
	return true


func _walk(nm: String, to: Vector3) -> void:
	if _was.has(nm):
		world.living._walk_leg(_person(nm), to, 1.15)


## All at once, whatever they were doing: down the road, towards the woods.
func _all_stare() -> void:
	for nm in _was:
		var q := _person(nm)
		q["anim"].walk_to([])
		q["anim"].face_towards((q["body"] as Node3D).global_position + Vector3(60, 0, -4))
	report["stare"] = _was.size()


func _put_back() -> void:
	for nm in _was:
		var q := _person(nm)
		if q.is_empty() or not is_instance_valid(q["body"]):
			continue
		q["anim"].walk_to([])
		(q["body"] as Node3D).global_transform = _was[nm][0]
		(q["body"] as Node3D).visible = _was[nm][1]
		q["state"] = _was[nm][2]
	_was.clear()
	for l in _lamps:
		if is_instance_valid(l):
			l.visible = _lamps[l][0]
			l.light_energy = _lamps[l][1]
			l.distance_fade_begin = _lamps[l][2]
	_lamps.clear()


## In the middle of a word: it runs down like a tape, a crackle, and there is nothing.
func _radio_dies() -> void:
	Dialogue.clear()
	Sfx.play("static", cam.global_position, -4.0)
	if _radio:
		var tw := create_tween()
		tw.tween_property(_radio, "pitch_scale", 0.55, 0.45)
		tw.tween_callback(_radio.stop)
	Sfx.hush(5.0)


func _warm_deer() -> void:
	for i in 3:
		var d := VeilAnimal.spawn(world, "deer", Vector3([181.2, 187.0, 182.4][i], 0.0, 142.0 + 3.0 * i), PI)
		d.idle()
		_deer.append(d)


func _deer_run(i: int) -> void:
	if i < _deer.size() and is_instance_valid(_deer[i]):
		var d: VeilAnimal = _deer[i]
		d.run_to(Vector3(d.global_position.x, 0.0, 74.0))
		report["deer"] = int(report.get("deer", 0)) + 1


func _deer_gone() -> void:
	for d in _deer:
		if is_instance_valid(d):
			d.queue_free()
	_deer.clear()


## One step of something very big, a long way off.
func _step(at: Vector3, db: float) -> void:
	Sfx.play("colossus_step", cam.global_position + ((at - cam.global_position) * Vector3(1, 0, 1)).normalized() * 30.0, db, 0.8)
	_quake = maxf(_quake, 0.018)


## The one call of the birds in the whole film.
func _one_call() -> void:
	if not _birds.is_empty() and is_instance_valid(_birds[0]):
		var to := ((_birds[0] as Node3D).global_position - cam.global_position).normalized()
		Sfx.play("grimtalon", cam.global_position + to * 40.0, -8.0, 0.85)
		report["screeches"] = int(report.get("screeches", 0)) + 1


## The player's own street. The lamps, farthest first; each goes with a step.
func _maple_ave() -> void:
	if skipped:
		return
	var row: Array = []
	for l in world.get_tree().get_nodes_in_group("veil_streetlight"):
		if l is OmniLight3D and absf(l.global_position.x - 80.0) < 40.0 and l.global_position.z > 425.0 and l.global_position.z < 500.0:
			row.append(l)
			_lamps[l] = [l.visible, l.light_energy, l.distance_fade_begin]
			l.distance_fade_begin = 120.0                       # (seen from the far end of the street)
	row.sort_custom(func(a, b): return a.global_position.z < b.global_position.z)
	var last: Light3D = null                                     # the lamp he stands under
	for l in row:
		if l.global_position.distance_to(Vector3(62, 4, 471)) < 4.0:
			last = l
	var who := ""                                                # (which neighbours are about differs from game to game)
	for k in ["Res_Walker", "Res_Neighbour", "Res_Driveway", "Civilian_A"]:
		if who == "" and not _person(k).is_empty():
			who = k
	var man := _stand(who, Vector3(63.6, 0.2, 472.0))
	report["who"] = who
	if man:
		_person(who)["anim"].face_towards(Vector3(68, 0, 400))
	var dog := Vector3(52, 1, 455)
	var barks := [null]
	var cues: Array = [[0.3, func(): Sfx.bank_at("hound_bark", dog, -4.0, 20.0)], [1.1, func(): barks[0] = Sfx.bank_at("hound_bark", dog, -4.0, 20.0)]]
	var at := 1.5
	for l in row:
		if l == last or l.global_position.z > 480.0:
			continue
		cues.append([at, _lamp_dies.bind(l, at < 1.6)])
		if at < 1.6:
			cues.append([at + 0.01, func(): if is_instance_valid(barks[0]): barks[0].stop()])
		at += 0.95
	var end := at + 0.7
	if last != null:
		cues.append([end, func():
			_lamp_dies(last)
			world.hud.fade.color.a = 1.0
			if man:
				(_person(who)["body"] as Node3D).visible = false])
		cues.append([end + 0.16, func(): world.hud.fade.color.a = 0.0])
		cues.append([end + 0.95, func():                          # it comes back for a moment, on nobody
			report["lamp_man"] = man
			last.visible = true
			Sfx.play("spark", last.global_position, -4.0)])
		cues.append([end + 1.1, func(): last.visible = false])
		cues.append([end + 1.2, func(): last.visible = true])
		cues.append([end + 2.1, _lamp_dies.bind(last)])
	report["lamps"] = row.size()
	await _shot(Vector3(70.2, 1.75, 489), Vector3(69.4, 1.75, 484), Vector3(66.0, 2.5, 462), Vector3(65.4, 2.2, 466), end + 2.9, 40.0, 0.012, cues)
	if not skipped:
		world.hud.fade.color.a = 0.0


func _lamp_dies(l: Light3D, _first := false) -> void:
	_step(l.global_position + Vector3(0, 0, -60), -4.0)
	if is_instance_valid(l):
		l.visible = false
		Sfx.play("spark", l.global_position, -10.0, 0.9)


## Pull a close camera in front of a wall / car / sign that would block the view (only for shots within 30 m of their target).
func _clear(p: Vector3, look: Vector3) -> Vector3:
	var d := p.distance_to(look)
	if d > 30.0 or d < 0.8 or not is_instance_valid(world):
		return p
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	# only real walls and big solid things count: not the people, parking meters, lamp posts or signs (a camera pulled up against one of them, at the far end of a
	# dolly, jumped right up to it for a few frames: the "glitch close to the wall")
	var skip: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(look, p)
		q.collide_with_areas = false
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return p
		var col := hit["collider"] as Node
		var nm := String(col.name)
		if col is CharacterBody3D or col is RigidBody3D or nm.begins_with("SP_") or nm.begins_with("Civilian") or nm.begins_with("LT_") or nm.contains("Lamp") or nm.contains("Sign"):
			skip.append(hit["rid"])
			continue
		return (hit["position"] as Vector3) + (look - p).normalized() * 0.35
	return p


func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs and not skipped:
		await world.get_tree().process_frame
		t += world.get_process_delta_time()
		_check_skip(world.get_process_delta_time())


func _check_skip(dt: float) -> void:
	if Input.is_action_pressed("pause"):
		skipped = true
	_hold = _hold + dt if Input.is_action_pressed("interact") else 0.0
	if _hold > 0.8:
		skipped = true


## The town lives where the camera is (people walking, traffic), not round the sleeping protagonist.
func _shot_living(on: bool) -> void:
	var living = world.get("living")
	if living and living.get("focus_override") != null:
		living.focus_override = cam.global_position if on else Vector3.INF


func _keys() -> Node3D:
	for it in world.interactables.values():
		if is_instance_valid(it) and String((it as Interactable).item_id) == "car_keys":
			return it as Node3D
	return null


## The errands, on a note stuck to the outside of the fridge door (a prop of the home: it stays there, and swings with the door).
func _note_on_fridge() -> void:
	var fridge := world.home.find_child("Fridge_Retro_01", true, false) as Node3D if world.get("home") else null
	var door := fridge.find_child("INT_ApplianceDoor_Fridge", true, false) as Node3D if fridge else null
	if door == null or door.get_node_or_null("IntroNote"):
		return
	var note := MeshInstance3D.new()
	note.name = "IntroNote"
	var q := QuadMesh.new()
	q.size = Vector2(0.15, 0.15)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.88, 0.45)
	q.material = m
	note.mesh = q
	door.add_child(note)
	note.position = Vector3(0.5, 1.32, 0.104)                  # door-local: its outer face is +Z (0.1)
	note.rotation.z = deg_to_rad(-4.0)
	var txt := Label3D.new()
	txt.text = "groceries\n+ pick up\nthe game"
	txt.font_size = 18
	txt.pixel_size = 0.0017
	txt.modulate = Color(0.15, 0.12, 0.1)
	txt.outline_size = 0
	txt.position = Vector3(0, 0, 0.002)
	note.add_child(txt)


## The game shop's own game shelf (its merchandise): [centre, along the shelf, out of the shelf into the room].
func _game_shelf() -> Array:
	return load("res://game/trailer/trailer_director.gd").shelf_of(world.get("shop_merch"), "game_", world.game_shop)


## The Veil itself, far off: three vast curtains of the game's mist (the mist-boundary shader), one behind the other,
## dense at the ground and thinning upward; the Colossus walks between the first and the second.
func _build_veil_wall(at: Vector3, dir: Vector3) -> void:
	var sh := load("res://THE_VEIL_ASSETS_V2/09_Horror_Atmosphere/Fog/veil_mist_boundary.gdshader") as Shader
	var noise := load("res://THE_VEIL_ASSETS_V2/09_Horror_Atmosphere/Textures/T_Veil_MistNoise.png") as Texture2D
	if sh == null:
		return
	var face := Basis.looking_at(dir, Vector3.UP)              # its face toward the town (and the camera)
	var layers := [[-20.0, 0.8, 150.0], [0.0, 0.9, 160.0], [18.0, 0.95, 180.0], [34.0, 0.9, 200.0], [80.0, 0.98, 220.0]]   # thick: the Colossus stands behind the first four
	var k := 0
	for L in layers:
		if k < _wall.size() and is_instance_valid(_wall[k]):            # drawn once already, hidden, while the screen was black: only moved and shown now
			var old: MeshInstance3D = _wall[k]
			old.visible = true
			old.global_transform = Transform3D(face, at + dir * float(L[0]) + Vector3(0, float(L[2]) * 0.5 - 2.0, 0))
			k += 1
			continue
		k += 1
		var mi := MeshInstance3D.new()
		mi.name = "Intro_VeilWall"
		var qm := QuadMesh.new()
		qm.size = Vector2(900.0, float(L[2]))
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("noise_tex", noise)
		mat.set_shader_parameter("curtain_height", float(L[2]))
		mat.set_shader_parameter("density", float(L[1]))
		mat.set_shader_parameter("base_color", Color(0.36, 0.38, 0.42))
		mat.set_shader_parameter("edge_color", Color(0.16, 0.17, 0.22))
		mat.set_shader_parameter("rise_speed", 0.05)
		qm.material = mat
		mi.mesh = qm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		mi.global_transform = Transform3D(face, at + dir * float(L[0]) + Vector3(0, float(L[2]) * 0.5 - 2.0, 0))
		_wall.append(mi)
	report["veil_wall"] = layers.size()


## The top of the player's house (its highest point, a little toward the Veil), a metre above the roof.
func _roof_point(dir: Vector3) -> Vector3:
	var top := -1e9
	var box := AABB()
	var first := true
	for m in world.home.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	if first:
		return world.sedan.global_position + Vector3(0, 8, 0)
	top = box.end.y
	var c := box.get_center()
	return Vector3(c.x, top + 1.2, c.z) + dir * minf(box.size.x, box.size.z) * 0.25


## The wall (and what walks in it) rolls toward the town.
func _creep_wall(dir: Vector3, metres: float, secs: float) -> void:
	for n in _wall:
		if is_instance_valid(n):
			var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_property(n, "global_position", (n as Node3D).global_position - dir * metres, secs)


## Far off in the haze, the Colossus: the Meshy tripod, huge, walking toward the town very slowly - the two front legs first, then the rear one.
## It is not carried along with the mist: it moves only as fast as its own legs walk (ground_speed), so its feet do not slide.
## The Colossus is built, and drawn once, while the screen is still black at the start (the first time it is drawn its mesh and shaders are uploaded, which
## was a visible hitch in the last shot); it is then hidden until its shot.
func _warm_colossus() -> void:
	var tc := VeilTripodColossus.new()
	tc.name = "Intro_Colossus"
	world.add_child(tc)
	var ground: float = world.sedan.global_position.y if world.get("sedan") else 0.0
	tc.build(COLOSSUS_H, ground)
	tc.global_position = Vector3(10, ground, -12)
	_colossus = tc
	if VeilMeshyNpcs.monsters_enabled():
		# its Grimtalons: a swarm wheeling round it in the haze (drawn once under the black opening, like the tripod, then hidden until its shot)
		_birds = VeilGrimtalon.flock(world, 10, tc.global_position, tc, Vector2(24.0, 95.0), Vector2(16.0, 80.0), Vector2(8.0, 13.0))
		for b in _birds:
			(b as Node3D).visible = false
			(b as VeilGrimtalon).silent = true                     # (their one call is a cue: _one_call)
	world.get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(tc) and not _colossus_placed:
			tc.visible = false
		for b in _birds:
			if is_instance_valid(b) and not _colossus_placed:
				(b as Node3D).visible = false)


var _colossus_placed := false
var _birds: Array = []


func _place_colossus(at: Vector3) -> void:
	var tc: VeilTripodColossus = _colossus as VeilTripodColossus
	if tc == null or not is_instance_valid(tc):
		tc = VeilTripodColossus.new()
		tc.name = "Intro_Colossus"
		world.add_child(tc)
		tc.build(COLOSSUS_H, at.y)
		_colossus = tc
	if not tc.has_meta("stomps"):
		tc.enable_stomps()                         # (only now, when it is really on the ground in its shot)
	_colossus_placed = true
	tc.visible = true
	for b in _birds:
		if is_instance_valid(b):
			(b as Node3D).visible = true
	tc.global_position = at
	var toward: Vector3 = ((world.sedan.global_position if world.get("sedan") else Vector3.ZERO) - at) * Vector3(1, 0, 1)
	toward = toward.normalized()
	tc.rotation.y = atan2(-toward.x, -toward.z)                # (its model faces -Z)
	tc.set_walking(true, 0.9)
	tc.eye.level = 2.2                                         # all that shows of it through the thick mist: the eye
	_eye_glow(tc)
	var tw := create_tween()
	tw.tween_property(tc, "global_position", at + toward * tc.ground_speed() * 24.0, 24.0)
	report["colossus"] = true
	report["colossus_faces_camera"] = true
