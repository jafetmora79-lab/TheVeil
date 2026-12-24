extends Node3D
class_name VeilBreakerBox
## THE VEIL - the supermarket's breaker box (model: game/tools/blender/make_breaker.py), worked by hand the two times the lights go: Chapter 5 (the first night) and Chapter 9 (a cable has come off, too).
## Everything is the real thing, clicked or pulled with the mouse (VeilHandTask):
##   the door is swung open; the breakers that have TRIPPED show a red lamp and hang half way: one click throws them fully off, the next one on again (a tripped breaker will not go on by itself);
##   one of them is dead: it goes off with a bang and is left alone. In Chapter 9 the loose cable is brought back to its terminal and screwed down first. Then the big main is hauled up.
## Left ([S]) half way it stays as it is, and is gone on with.
const MODEL := "res://game/prototypes/breaker/breaker_box.glb"
const DOOR_OPEN := -112.0
const DOWN := -66.0                                         ## the main, off; up = 0
enum {ON, TRIPPED, OFF, DEAD}
var world: Node
var state: Array = []
var bad := -1                                               ## the one that is dead (found out when it is switched on)
var cable := false                                          ## a cable is off its terminal
var is_open := false
var up := false                                             ## the main is up
var report := {"runs": 0, "bangs": 0, "clicks": 0, "wrong": 0}
var _m: Node3D
var _door: Node3D
var _main: Node3D
var _end: MeshInstance3D
var _glow: OmniLight3D
const TERM := Vector3(-0.19, -0.25, -0.034)                 ## the screw the loose cable belongs under


func _ready() -> void:
	_m = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_m)
	_door = _m.find_child("Door", true, false)
	_main = _m.find_child("Main", true, false)
	for i in 12:
		state.append(ON)
	settled()


func _tog(i: int) -> Node3D:
	return _m.find_child("Tog_%d" % i, true, false)


func _lamp(i: int) -> MeshInstance3D:
	return _m.find_child("Lamp_%d" % i, true, false)


## As it hangs there when nothing is wrong: all on, the main up, the door shut.
func settled() -> void:
	for i in 12:
		state[i] = ON
	bad = -1
	cable = false
	up = true
	_show()
	_main.rotation.x = 0.0
	_swing(0.0)
	is_open = false


## The power has gone: these have tripped, `dead` is burnt out, the main has dropped.
func trip(which: Array, dead: int, loose := false) -> void:
	settled()
	for i in which:
		state[i] = TRIPPED
	state[dead] = TRIPPED
	bad = dead
	cable = loose
	up = false
	_main.rotation.x = deg_to_rad(DOWN)
	_show()


func _show() -> void:
	for i in 12:
		_tog(i).rotation.x = deg_to_rad([24.0, 0.0, -24.0, 0.0][state[i]])
		var l := _lamp(i)
		var m := l.material_override as StandardMaterial3D
		if m == null:
			m = StandardMaterial3D.new()
			m.roughness = 0.4
			m.emission_enabled = true
			l.material_override = m
		var c: Color = [Color(0.15, 0.95, 0.3), Color(1.0, 0.12, 0.06), Color(0.08, 0.08, 0.08), Color(0.08, 0.08, 0.08)][state[i]]
		m.albedo_color = c
		m.emission = c
		m.emission_energy_multiplier = 0.0 if state[i] >= OFF else 2.2
	(_m.find_child("LeadSound", true, false) as Node3D).visible = not cable
	if cable and _end == null:
		_end = MeshInstance3D.new()
		_end.name = "CableEnd"
		var at := Vector3(-0.2, -0.335, -0.05)
		_end.mesh = VeilCarQuest._tube([Vector3(0.0, -0.06, 0.045), Vector3(0.0, -0.05, 0.0), Vector3(0.0, -0.01, -0.012), Vector3.ZERO], 0.0055, Color(0.75, 0.12, 0.08)).mesh
		_end.material_override = VeilCarQuest._flat(Color(0.75, 0.12, 0.08), 0.6)
		var lug := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.016, 0.022, 0.004)
		b.material = VeilCarQuest._flat(Color(0.7, 0.45, 0.22), 0.4)
		lug.mesh = b
		_end.add_child(lug)
		lug.position = Vector3(0, 0.008, 0)
		add_child(_end)
		_end.position = at
	elif not cable and _end != null:
		_end.queue_free()
		_end = null


func todo() -> Array:
	var out: Array = []
	for i in 12:
		if state[i] == TRIPPED or state[i] == OFF:
			out.append(i)
	return out


## One click on breaker `i`.
func throw(i: int, h: VeilHandTask = null) -> void:
	report["clicks"] += 1
	var at := _tog(i).global_position
	match int(state[i]):
		ON:
			state[i] = OFF
			report["wrong"] += 1
		TRIPPED:
			state[i] = OFF
		OFF:
			if i == bad:
				state[i] = DEAD
				report["bangs"] += 1
				_bang(at, h)
			else:
				state[i] = ON
		DEAD:
			VeilCarSounds.play("tick", at, -4.0, 0.8)
			return
	Sfx.play("click", at, -1.0, randf_range(0.8, 1.0) if state[i] != ON else 1.25)
	_show()


func _bang(at: Vector3, h: VeilHandTask) -> void:
	VeilCarSounds.play("glass", at, 2.0, 1.5)
	Sfx.play("impact", at, 2.0, 1.6)
	if h != null:
		h.jolt(0.03)
	_flash(at, 7.0)
	Dialogue.say("bx_dead", false, true)


func _flash(at: Vector3, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.72, 0.86, 1.0)
	l.light_energy = energy
	l.omni_range = 4.0
	add_child(l)
	l.global_position = at - global_basis.z * 0.12
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", energy * 0.2, 0.06)
	tw.tween_property(l, "light_energy", energy * 0.7, 0.05)
	tw.tween_property(l, "light_energy", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


func _swing(deg: float) -> void:
	_door.rotation.y = deg_to_rad(deg)
	_main.visible = absf(deg) > 24.0                           # (its handle, hanging down, is longer than the box is deep: nothing of it comes through the shut door)


func _w(p: Vector3) -> Vector3:
	return global_transform * p


## The whole job. True once the main is up. `opened` is called as the door stands open.
func run(w: Node, opened := Callable()) -> bool:
	world = w
	report["runs"] += 1
	_glow = OmniLight3D.new()                                  # (what the torch in the other hand gives)
	_glow.light_color = Color(1.0, 0.93, 0.8)
	_glow.light_energy = 0.55
	_glow.omni_range = 1.6
	add_child(_glow)
	_glow.position = Vector3(0.12, 0.25, -0.75)
	var h := VeilHandTask.open(w, _w(Vector3(-0.1, 0.12, -1.05)), _w(Vector3(0.0, 0.0, 0.0)))
	await h.ready_()
	var ok := true
	if not is_open:
		var rim := func(k: float) -> Vector3:
			var a := deg_to_rad(DOOR_OPEN * k)
			return _w(Vector3(0.31, 0, -0.08) + Basis(Vector3.UP, a) * Vector3(-0.56, 0, -0.02))
		Sfx.play("click", rim.call(0.0), 0.0, 0.7)
		ok = await h.slide({"point": rim, "pose": func(k: float): _swing(DOOR_OPEN * k), "speed": 1.3, "title": "OPEN THE BREAKER BOX", "verb": "GRAB AND SWING"})
		if ok:
			is_open = true
			Sfx.play("door_open", _w(Vector3.ZERO), -4.0, 1.4)
		else:
			_swing(0.0)
	if ok and opened.is_valid():
		opened.call()
	if ok and cable:
		await h.view(_w(Vector3(-0.16, -0.12, -0.46)), _w(Vector3(-0.2, -0.27, 0.0)))
		var there := func(_i): return Transform3D(global_basis, _w(TERM))
		ok = await h.place({"part": _end, "spots": [_w(TERM), _w(TERM + Vector3(-0.035, 0, 0)), _w(TERM + Vector3(-0.07, 0, 0))], "right": 0, "title": "THE RED WIRE TO ITS SCREW",
			"at_spot": func(i): return Transform3D(global_basis, _w(TERM + Vector3(-0.035 * i, 0, 0))),
			"wrong": func(i):
				_flash(_w(TERM + Vector3(-0.035 * i, 0, 0)), 4.0)
				VeilCarSounds.play("glass", _w(TERM), -4.0, 1.9)
				h.jolt(0.02)
				world.player.hurt_in_scene(3.0, _w(TERM))})
		if ok:
			Sfx.play("click", _w(TERM), 0.0)
			_end.global_transform = there.call(0)
			ok = await h.unscrew({"part": _m.find_child("Screw_0", true, false), "axis": Vector3(0, 0, -1), "turns": 2.0, "rise": 0.006, "tight": true, "title": "SCREW IT DOWN"})
		if ok:
			cable = false
			_flash(_w(TERM), 3.0)
			_show()
	if ok and not todo().is_empty():
		await h.view(_w(Vector3(0.0, 0.1, -0.68)), _w(Vector3(0.0, 0.08, 0.0)))
		ok = await h.work({"points": func() -> Array: return range(12).map(func(i): return _tog(i).global_position), "hit": func(i): throw(i, h), "done": func() -> bool: return todo().is_empty(),
			"next": func() -> int: return todo()[0], "verb": "CLICK A BREAKER",
			"title_now": func() -> String:
				var red: int = state.count(TRIPPED)
				return "RED HAS TRIPPED: CLICK IT OFF" if red > 0 else "NOW SWITCH IT BACK ON"})
		if ok:
			await get_tree().create_timer(0.6, false).timeout
	if ok and not up:
		await h.view(_w(Vector3(-0.06, -0.02, -0.72)), _w(Vector3(0.0, -0.16, 0.0)))
		var grip := func(k: float) -> Vector3:
			return _w(Vector3(0, -0.32, -0.035) + Basis(Vector3.RIGHT, deg_to_rad(DOWN * (1.0 - k))) * Vector3(0, 0.14, -0.09))
		ok = await h.slide({"point": grip, "pose": func(k: float): _main.rotation.x = deg_to_rad(DOWN * (1.0 - k)), "speed": 1.1, "back": 0.9, "jams": [0.45], "title": "HAUL THE MAIN UP", "verb": "GRAB AND PULL", "sound": "metal"})
		if ok:
			up = true
			Sfx.play("door_close", _w(Vector3(0, -0.2, 0)), 5.0, 1.7)
			Sfx.play("impact", _w(Vector3(0, -0.2, 0)), 0.0, 1.8)
			h.jolt(0.02)
			for x in [-0.07, 0.07, 0.0]:
				_flash(_w(Vector3(x, -0.22, -0.05)), 5.0)
			await get_tree().create_timer(0.7, false).timeout
		else:
			_main.rotation.x = deg_to_rad(DOWN)
	await h.close()
	_glow.queue_free()
	if ok:
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(_door, "rotation:y", deg_to_rad(-35.0), 0.7)          # (left ajar)
		is_open = false
	return ok
