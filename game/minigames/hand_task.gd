extends Node
class_name VeilHandTask
## THE VEIL - working on something small with the hands: the view leans in and stands still, the mouse takes hold of the REAL part and moves it. No drawn copy of anything, no hands; a line at the foot of
## the screen says what to do. One view, as many jobs in it as wanted:
##   var h := VeilHandTask.open(world, eye, look_at)      # leans in, the pointer comes out
##   await h.ready_()                                     # the view stands
##   var done: bool = await h.unscrew({...})              # false: [S], hurt or dead -> close it and stop there
##   await h.view(eye2, look2)
##   await h.close()                                      # back into the head, control given back
## Jobs: click (one thing), work (several things clicked until they are right), unscrew (a nut or a cap, led round), slide (anything along a way: a lid, a lever, a battery out of its tray; it can weigh, slip back and jam), place (a thing carried to one of several places, one of
## them right), pour (hold to tip, the mouse steers), fill (hold; it makes a noise), crank (hold the key, let go as it fires).
## A hunter keeps off meanwhile like in any scene (world.player_held()).      Tests: hand_task_test
static var auto := ""                     ## tests: "good" does everything properly by itself
const REACH := 74.0                       ## px round a handle in which it is taken
var world: Node
var player: Node3D
var cam: Camera3D
var quit := false                         ## let go of ([S], hurt)
var report := {"wrong": 0, "jams": 0, "spilled": 0.0, "loud": 0, "floods": 0}
var _base := Transform3D()
var _from := Transform3D()
var _to := Transform3D()
var _k := 0.0
var _secs := 0.5
var _jolt := 0.0
var _mode0 := 0
var _sheet: Control
var _mouse := Vector2.ZERO
var _move := Vector2.ZERO
var _down := false
var _held := false
var _clicked := false                      ## a press since the last look (however short)
var _job := {}                            ## what the line at the foot shows: title, verb, share, at (world), col, more
var _t := 0.0
var _hp := 0.0
var _open := false


static func open(w: Node, eye: Vector3, look: Vector3, secs := 0.55) -> VeilHandTask:
	var h := VeilHandTask.new()
	h.name = "HandTask"
	h.world = w
	h.player = w.player
	h.cam = w.player.camera
	w.add_child(h)
	h._start(eye, look, secs)
	return h


static func facing(eye: Vector3, look: Vector3) -> Transform3D:
	var d := look - eye
	return Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.985 else Vector3.FORWARD), eye)


func _start(eye: Vector3, look: Vector3, secs: float) -> void:
	player.set("controls_enabled", false)
	player.set("look_enabled", false)
	player.set("velocity", Vector3.ZERO)
	_hp = float(player.get("health"))
	_base = cam.transform
	_from = cam.global_transform
	_to = facing(eye, look)
	_secs = secs
	_mode0 = Input.mouse_mode
	_open = true
	_sheet = VeilMiniUI.sheet(self, _draw_it)


func ready_() -> void:
	while _open and _k < 1.0:
		await Game.clock.frame


func view(eye: Vector3, look: Vector3, secs := 0.45) -> void:
	_from = cam.global_transform
	_to = facing(eye, look)
	_secs = secs
	_k = 0.0
	await ready_()


func jolt(amount: float) -> void:
	_jolt = maxf(_jolt, amount)


func close(secs := 0.4) -> void:
	if not _open:
		return
	_job = {}
	_sheet.queue_redraw()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _mode0 == Input.MOUSE_MODE_CAPTURED else _mode0
	_from = cam.global_transform
	_to = (cam.get_parent() as Node3D).global_transform * _base
	_secs = secs
	_k = 0.0
	await ready_()
	_open = false
	if is_instance_valid(cam):
		cam.transform = _base
	if is_instance_valid(player) and float(player.get("health")) > 0.0:
		player.set("controls_enabled", true)
		player.set("look_enabled", true)
	queue_free()


func _process(dt: float) -> void:
	if not _open or not is_instance_valid(cam):
		return
	_t += dt
	_k = minf(_k + dt / maxf(_secs, 0.01), 1.0)
	_jolt = move_toward(_jolt, 0.0, dt * maxf(_jolt * 3.0, 0.01))
	var x := _from.interpolate_with(_to, smoothstep(0.0, 1.0, _k))
	if _jolt > 0.001:
		x.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _jolt
	cam.global_transform = x
	if not _job.is_empty():
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:                       # (at first, and back from the pause menu)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_down = false
		var near := _held or _near()
		Input.set_default_cursor_shape(Input.CURSOR_DRAG if _held else (Input.CURSOR_POINTING_HAND if near else Input.CURSOR_ARROW))
		if Input.is_action_just_pressed("move_back") and auto == "" and _t > 0.4:
			quit = true
	var hp := float(player.get("health"))
	if hp < _hp - 0.5 and not _job.get("may_hurt", false):
		quit = true
	_hp = hp
	if hp <= 0.0:
		quit = true
	_sheet.queue_redraw()


func _exit_tree() -> void:
	if _open:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		Input.mouse_mode = _mode0 as Input.MouseMode


func _input(e: InputEvent) -> void:
	if _job.is_empty():
		return
	if e is InputEventMouseMotion:
		_mouse = (e as InputEventMouseMotion).position
		if _down:
			_move += (e as InputEventMouseMotion).relative
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_down = (e as InputEventMouseButton).pressed
		_mouse = (e as InputEventMouseButton).position
		get_viewport().set_input_as_handled()
		_clicked = _clicked or _down
		if _down and (_job.get("anywhere", false) or _near()):
			_held = true
			_move = Vector2.ZERO
		elif not _down:
			_held = false


## Where a point of the world stands on the screen.
func px(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func _near() -> bool:
	return _job.has("at") and px(_job["at"]).distance_to(_mouse) < float(_job.get("reach", REACH))


func _begin(job: Dictionary) -> void:
	_job = job
	_held = false
	_down = false
	_clicked = false
	_move = Vector2.ZERO
	_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _tick() -> float:
	await Game.clock.frame
	return minf(get_process_delta_time(), 0.05)


func _finish(ok: bool) -> bool:
	_job = {}
	_held = false
	return ok and not quit


# ------------------------------------------------------------------ the jobs
## part goes round its own `axis` (local) and comes out along it. {part, axis = UP, turns = 3, rise = 0.02 (m), title, tight = false (screws in), sound}
func unscrew(o: Dictionary) -> bool:
	var part: Node3D = o["part"]
	var axis: Vector3 = (o.get("axis", Vector3.UP) as Vector3).normalized()
	var base := part.transform
	var turns := float(o.get("turns", 3.0))
	var rise := float(o.get("rise", 0.02))
	var tight: bool = o.get("tight", false)
	var share := 0.0
	var last := 0.0
	var way := 1.0 if tight else -1.0                                   # as everywhere: loose to the left, tight to the right (as the eye sees it)
	var sees := signf((part.global_basis * axis).dot(cam.global_position - part.global_position))
	sees = 1.0 if sees == 0.0 else sees
	var clank := 0.0
	_begin({"title": o.get("title", "UNSCREW IT"), "verb": "CIRCLE RIGHT" if tight else "CIRCLE LEFT", "share": 0.0, "at": part.global_position, "reach": 120.0, "round": way})
	while not quit and is_inside_tree() and share < 1.0:
		var dt: float = await _tick()
		var hub := px(part.global_position)
		_job["at"] = part.global_position
		var d := 0.0
		if auto == "good":
			d = TAU * 2.2 * dt
		elif _held:
			var a := (_mouse - hub).angle()
			if _job.get("had", false):
				d = angle_difference(last, a)
			last = a
			_job["had"] = (_mouse - hub).length() > 9.0
			d = clampf(d * way, -0.4, 0.5)
		else:
			_job["had"] = false
			if Input.is_action_pressed("interact") and _t > 0.7:
				d = TAU * 0.5 * dt
		share = clampf(share + d / (TAU * turns), 0.0, 1.0)
		_job["share"] = share
		var s := 1.0 - share if tight else share
		part.transform = Transform3D(base.basis * Basis(axis, -way * sees * TAU * turns * share), base.origin + base.basis.orthonormalized() * axis * rise * (s if not tight else s - 1.0))
		clank += absf(d)
		if clank > 0.9:
			clank = 0.0
			VeilCarSounds.play("ratchet", part.global_position, -4.0, randf_range(0.92, 1.1))
	return _finish(share >= 1.0)


## A thing along a way. {point: Callable(share) -> Vector3 (where its handle is), pose: Callable(share), speed = 2 (share a second, at most), back = 0 (slips back, a second, when let go),
## jams = [] (shares at which it sticks until it is rocked to and fro), title, verb, sound = "", from = 0}
func slide(o: Dictionary) -> bool:
	var point: Callable = o["point"]
	var pose: Callable = o.get("pose", Callable())
	var jams: Array = (o.get("jams", []) as Array).duplicate()
	var share := float(o.get("from", 0.0))
	var want := 0.0
	var rock := 0.0
	var jam := false
	var snd := 0.0
	_begin({"title": o.get("title", "PULL IT OUT"), "verb": o.get("verb", "GRAB AND DRAG"), "share": share, "at": point.call(share), "reach": float(o.get("reach", REACH)), "way": point, "red": float(o.get("back", 0.0)) > 0.0})
	while not quit and is_inside_tree() and share < 1.0:
		var dt: float = await _tick()
		var here: Vector3 = point.call(share)
		_job["at"] = here
		var s2 := minf(share + 0.12, 1.0)
		var s1 := s2 - 0.12
		var line := px(point.call(s2)) - px(point.call(s1))
		var per := maxf(line.length() / 0.12, 60.0)                          # px for the whole way
		var dir := line.normalized() if line.length() > 1.0 else Vector2.UP
		var m := _move if _held else Vector2.ZERO
		_move = Vector2.ZERO
		if auto == "good":
			m = dir * per * 0.9 * dt
			if jam:
				m = dir.orthogonal() * 900.0 * dt
		elif not _held and Input.is_action_pressed("interact") and _t > 0.7:
			m = dir * per * 0.35 * dt + (dir.orthogonal() * 200.0 * dt if jam else Vector2.ZERO)
		if jam:
			rock += absf(m.dot(dir.orthogonal())) + absf(m.dot(dir)) * 0.25
			_job["jam"] = clampf(rock / 420.0, 0.02, 1.0)
			if pose.is_valid():
				pose.call(share + sin(_t * 38.0) * 0.006 * minf(m.length() * 0.2, 1.0))
			if m.length() > 3.0 and randf() < 0.12:
				VeilCarSounds.play("metal", here, -8.0, randf_range(0.8, 1.3))
			if rock >= 420.0:
				jam = false
				_job.erase("jam")
				VeilCarSounds.play("thud", here, -2.0, 1.4)
				jolt(0.006)
			continue
		want = clampf(want + m.dot(dir) / per, -0.12, 0.12)
		var step := clampf(want, -float(o.get("speed", 2.0)) * dt, float(o.get("speed", 2.0)) * dt)
		want -= step
		if not _held and auto == "" and m == Vector2.ZERO:
			want = 0.0
			step = -float(o.get("back", 0.0)) * dt
		var next := clampf(share + step, 0.0, 1.0)
		if not jams.is_empty() and next >= float(jams[0]):
			next = float(jams.pop_front())
			jam = true
			rock = 0.0
			want = 0.0
			report["jams"] += 1
			VeilCarSounds.play("thud", here, -4.0, 1.7)
		snd += absf(next - share)
		if snd > 0.09 and String(o.get("sound", "")) != "":
			snd = 0.0
			VeilCarSounds.play(String(o["sound"]), here, -9.0, randf_range(0.8, 1.2))
		share = next
		_job["share"] = share
		if pose.is_valid():
			pose.call(share)
	return _finish(share >= 1.0)


## A thing carried in the hand to one of several places. {part, spots: [Vector3], right: int, at_spot: Callable(i) -> Transform3D, wrong: Callable(i), title, verb}
var _drop := -1


func place(o: Dictionary) -> bool:
	var part: Node3D = o["part"]
	var spots: Array = o["spots"]
	var there: Callable = o["at_spot"]
	var home := part.global_transform
	var held: Basis = o.get("held", home.basis)
	var pos := home.origin
	var ok := false
	_begin({"title": o.get("title", "WHERE DOES IT GO?"), "verb": o.get("verb", "GRAB AND DRAG"), "at": pos, "spots": spots, "may_hurt": true})
	while not quit and is_inside_tree() and not ok:
		var dt: float = await _tick()
		_job["at"] = part.global_position
		var depth := -(cam.global_transform.affine_inverse() * (spots[0] as Vector3)).z - 0.05
		var was: bool = _job.get("was", false)
		if auto == "good" and _t > 0.5:
			_drop = int(o["right"])
		elif _held:
			_job["was"] = true
			pos = pos.lerp(cam.project_position(_mouse, maxf(depth, 0.15)), minf(1.0, dt * 16.0))
			part.global_transform = Transform3D(held, pos)
		elif was:
			_job["was"] = false
			for i in spots.size():
				if px(spots[i]).distance_to(px(pos)) < 46.0:
					_drop = i
		if _drop >= 0:
			var i := _drop
			_drop = -1
			var to: Transform3D = there.call(i)
			var a := part.global_transform
			var t := 0.0
			while t < 0.16:
				t += await _tick()
				part.global_transform = a.interpolate_with(to, minf(t / 0.16, 1.0))
			if i == int(o["right"]):
				ok = true
				break
			report["wrong"] += 1
			(o.get("wrong", func(_i): pass) as Callable).call(i)
			t = 0.0
			while t < 0.3:
				t += await _tick()
				part.global_transform = to.interpolate_with(home, minf(t / 0.3, 1.0))
			pos = home.origin
		elif not _held:
			pos = pos.lerp(home.origin, minf(1.0, dt * 8.0))
			part.global_transform = Transform3D(part.global_basis.orthonormalized().slerp(home.basis.orthonormalized(), minf(1.0, dt * 8.0)).scaled(home.basis.get_scale()), pos)
	return _finish(ok)


## Which of these? {points: [Vector3], right: int, wrong: Callable(i), title}. True once the right one has been clicked.
func pick(o: Dictionary) -> bool:
	var pts: Array = o["points"]
	var ok := false
	_begin({"title": o.get("title", "WHICH ONE?"), "verb": "CLICK ON ONE", "at": pts[0], "anywhere": true, "pick": pts, "may_hurt": true})
	while not quit and is_inside_tree() and not ok:
		await _tick()
		var hit := -1
		if auto == "good" and _t > 0.4:
			hit = int(o["right"])
		elif _clicked:
			_clicked = false
			var best := 60.0
			for i in pts.size():
				var d := px(pts[i]).distance_to(_mouse)
				if d < best:
					best = d
					hit = i
		if hit == int(o["right"]):
			ok = true
		elif hit >= 0:
			report["wrong"] += 1
			(o.get("wrong", func(_i): pass) as Callable).call(hit)
	return _finish(ok)


## One thing, one click. {at: Vector3 or Callable, title, verb}
func click(o: Dictionary) -> bool:
	var ok := false
	var f = o["at"]
	_begin({"title": o.get("title", "OPEN IT"), "verb": o.get("verb", "CLICK ON IT"), "at": f.call() if f is Callable else f, "anywhere": false, "click": true})
	while not quit and is_inside_tree() and not ok:
		await _tick()
		_job["at"] = f.call() if f is Callable else f
		if auto == "good":
			ok = _t > 0.35
		elif _clicked:
			_clicked = false
			ok = _near()
		elif Input.is_action_just_pressed("interact") and _t > 0.3:
			ok = true
	return _finish(ok)


## Several things to be clicked, in any order, until it is right. {points: Callable -> [Vector3], hit: Callable(i), done: Callable -> bool, next: Callable -> int (tests: what a good player clicks), title}
func work(o: Dictionary) -> bool:
	_begin({"title": o.get("title", "SET THEM RIGHT"), "verb": o.get("verb", "CLICK ON THEM"), "at": (o["points"] as Callable).call()[0], "anywhere": true, "pick": (o["points"] as Callable).call(), "may_hurt": true})
	var good := 0.0
	while not quit and is_inside_tree() and not (o["done"] as Callable).call():
		var dt: float = await _tick()
		var pts: Array = (o["points"] as Callable).call()
		_job["pick"] = pts
		if o.has("title_now"):
			_job["title"] = (o["title_now"] as Callable).call()
		var hit := -1
		if auto == "good":
			good += dt
			if good > 0.3:
				good = 0.0
				hit = int((o["next"] as Callable).call())
		elif _clicked:
			_clicked = false
			var best := 46.0
			for i in pts.size():
				var d := px(pts[i]).distance_to(_mouse)
				if d < best:
					best = d
					hit = i
		if hit >= 0:
			(o["hit"] as Callable).call(hit)
	return _finish((o["done"] as Callable).call())


## Pour it out: hold to tip, the mouse steers the spout, which will not keep still. {pose: Callable(tilt 0..1, side -1..1), at: Vector3 (the neck), title}. Gives the share that went in (0..1); [S] stops it
## there (what is left in the can is lost with it: it is one pour).
func pour(o: Dictionary) -> float:
	var pose: Callable = o["pose"]
	var at: Vector3 = o["at"]
	var tilt := 0.0
	var steer := 0.0
	var left := 1.0
	var got := 0.0
	var run: AudioStreamPlayer3D = null
	_begin({"title": o.get("title", "POUR IT IN"), "verb": "HOLD TO TIP", "share": 0.0, "at": at, "anywhere": true, "pour": true})
	while not quit and is_inside_tree() and left > 0.0:
		var dt: float = await _tick()
		var tip := _held or (Input.is_action_pressed("interact") and _t > 0.7)
		if auto == "good":
			tip = tilt < 0.75
		tilt = move_toward(tilt, 1.0 if tip else 0.0, dt * (0.75 if tip else 1.5))
		var drift := (sin(_t * 0.9) * 0.55 + sin(_t * 2.3 + 1.0) * 0.4) * (0.35 + 0.65 * tilt)
		if auto == "good":
			steer = -drift
		else:
			steer = clampf((_mouse.x - px(at).x) / 130.0, -1.4, 1.4)
		var side := clampf(steer * 0.8 + drift, -1.0, 1.0)
		var flow := maxf(tilt - 0.32, 0.0) / 0.68
		if flow > 0.0:
			var d := minf(flow * 0.24 * dt, left)
			left -= d
			var into := absf(side) < 0.36
			var lost := d if not into else (d * 0.4 if tilt > 0.93 else 0.0)              # tipped right over it gulps and slops
			got += d - lost
			report["spilled"] += lost
			_job["bad"] = lost > 0.0
			if run == null:
				run = VeilCarSounds.loop(player, "liquid", -6.0)
				run.top_level = true
				run.global_position = at
			run.pitch_scale = (0.8 + 0.5 * (1.0 - left)) if into else 1.5
		elif run != null:
			run.queue_free()
			run = null
			_job["bad"] = false
		_job["share"] = got
		_job["left"] = left
		_job["side"] = side
		pose.call(tilt, side)
	if run != null:
		run.queue_free()
	var t := 0.0
	var side0: float = float(_job.get("side", 0.0))
	while t < 0.3:
		t += await _tick()
		pose.call(tilt * (1.0 - t / 0.3), side0)
	_finish(true)
	return got


## Hold: it fills, and it is loud. Let go and it is quiet again. {secs = 9, pose: Callable(flow), loud: Callable() (it was too loud, once), at, title, half: Callable (once, at half)}
func fill(o: Dictionary) -> bool:
	var got := float(o.get("from", 0.0))
	var noise := 0.0
	var flow := 0.0
	var told := false
	var half := got >= 0.5
	var run: AudioStreamPlayer3D = null
	var clat := 0.0
	_begin({"title": o.get("title", "FILL THE CAN"), "verb": "HOLD TO PUMP", "share": got, "at": o["at"], "anywhere": true, "noise": 0.0})
	while not quit and is_inside_tree() and got < 1.0:
		var dt: float = await _tick()
		var on := _held or (Input.is_action_pressed("interact") and _t > 0.7)
		if auto == "good":
			on = noise < 0.35 if not _job.get("rest", false) else noise < 0.05
			_job["rest"] = not on
		flow = move_toward(flow, 1.0 if on else 0.0, dt * 3.0)
		got = minf(got + flow * dt / float(o.get("secs", 9.0)), 1.0)
		noise = clampf(noise + (0.34 * dt if on else -0.42 * dt), 0.0, 1.0)
		_job["share"] = got
		_job["noise"] = noise
		(o.get("pose", func(_f): pass) as Callable).call(flow)
		if flow > 0.05:
			if run == null:
				run = VeilCarSounds.loop(player, "liquid", -8.0)
				run.top_level = true
				run.global_position = o["at"]
			run.pitch_scale = 0.75 + 0.7 * got
			clat -= dt
			if clat <= 0.0:                                                         # the old pump, knocking louder and faster
				clat = lerpf(0.42, 0.13, noise)
				VeilCarSounds.play("metal", o.get("pump", o["at"]), -12.0 + 14.0 * noise, 0.7 + noise * 0.3)
		elif run != null:
			run.queue_free()
			run = null
		if noise >= 1.0 and not told:
			told = true
			report["loud"] += 1
			(o.get("loud", func(): pass) as Callable).call()
		elif noise < 0.5:
			told = false
		if got >= 0.5 and not half:
			half = true
			if o.has("half"):
				(o["half"] as Callable).call()
	if run != null:
		run.queue_free()
	_job["from"] = got
	o["from"] = got                                                                   # (where it was left)
	return _finish(got >= 1.0)


## The ignition: hold the key over, let go as it fires. {pose: Callable(turn 0..1), at (the key), engine: Vector3, band = 0.2 (how long it fires, of the scale), tries = 0 (how often it dies first whatever one does)}
func crank(o: Dictionary) -> bool:
	var pose: Callable = o.get("pose", func(_k): pass)
	var eng: Vector3 = o["engine"]
	var tries := int(o.get("tries", 0))
	var band := float(o.get("band", 0.2))
	var rev := 0.0
	var turn := 0.0
	var lo := 0.6
	var run: AudioStreamPlayer3D = null
	var ok := false
	var wait := 0.0
	var on := false
	_begin({"title": o.get("title", "START THE ENGINE"), "verb": "HOLD THE KEY", "at": o["at"], "anywhere": true, "dial": 0.0, "lo": lo, "hi": lo + band})
	while not quit and is_inside_tree() and not ok:
		var dt: float = await _tick()
		wait -= dt
		var was := on
		on = (_held or (Input.is_action_pressed("interact") and _t > 0.7)) and wait <= 0.0
		if auto == "good":
			on = wait <= 0.0 and rev < lo + band * 0.4 and _t > 0.4
		turn = move_toward(turn, 1.0 if on else 0.0, dt * 7.0)
		pose.call(turn)
		if on:
			if run == null:
				run = VeilCarSounds.loop(player, "starter", -3.0)
				run.top_level = true
				run.global_position = eng
			rev = minf(rev + dt * (0.34 + 0.2 * sin(_t * 5.0)), 1.0)
			run.pitch_scale = 0.8 + rev * 0.45
			jolt(0.0022 + 0.004 * rev)
			if rev >= lo and randf() < dt * 14.0:                              # it is firing
				VeilCarSounds.play("thud", eng, 2.0, randf_range(1.2, 1.7))
			if rev >= 1.0:                                                      # held too long: flooded
				report["floods"] += 1
				_held = false
				wait = 1.4
				VeilCarSounds.play("hiss", eng, 0.0)
				(o.get("dead", func(_w): pass) as Callable).call("flooded")
		else:
			if run != null:
				run.queue_free()
				run = null
			if was and wait <= 0.0:                                             # let go
				if rev >= lo and rev <= lo + band + 0.03:
					if tries > 0:                                                  # it runs for a breath, and dies on you
						tries -= 1
						wait = 1.3
						VeilCarSounds.play("catch", eng, -4.0, 0.7)
						jolt(0.012)
						(o.get("dead", func(_w): pass) as Callable).call("died")
					else:
						ok = true
						break
				else:
					VeilCarSounds.play("click", eng, 0.0, 0.7)
					wait = 0.35
					(o.get("dead", func(_w): pass) as Callable).call("early")
				lo = randf_range(0.5, 0.74)
				_job["lo"] = lo
				_job["hi"] = lo + band
			rev = move_toward(rev, 0.0, dt * 2.2)
		_job["dial"] = rev
	if run != null:
		run.queue_free()
	if ok:
		VeilCarSounds.play("catch", eng, 2.0)
		jolt(0.02)
	return _finish(ok)


# ------------------------------------------------------------------ what is drawn: a ring round what can be taken, and the line at the foot
func _ring(p: Vector2, r: float, on: bool) -> void:
	var U := VeilMiniUI
	var q := 0.5 + 0.5 * sin(_t * 6.0)
	_sheet.draw_arc(p, r + 4.0 * q, 0.0, TAU, 26, U.INK, 7.0)
	_sheet.draw_arc(p, r + 4.0 * q, 0.0, TAU, 26, U.BONE if on else Color(U.BRASS, 0.55 + 0.45 * q), 3.0)


func _draw_it() -> void:
	if _job.is_empty() or _k < 1.0:
		return
	var U := VeilMiniUI
	var w := _sheet.size
	var at := px(_job["at"])
	if not _held and not _job.get("anywhere", false):
		_ring(at, 30.0, _near())
	if _job.has("pick"):
		var best := -1
		var far := 60.0
		for i in (_job["pick"] as Array).size():
			var d := px(_job["pick"][i]).distance_to(_mouse)
			if d < far:
				far = d
				best = i
		if best >= 0:
			_ring(px(_job["pick"][best]), 24.0, true)
	if _held:
		for s in _job.get("spots", []):
			_ring(px(s), 20.0, px(s).distance_to(_mouse) < 46.0)
	if _job.has("round"):                                                        # which way round: an arrow that goes that way
		var w0: float = _job["round"]
		for n in 2:
			var a := _t * 2.4 * w0 + PI * n
			var tip := a + 1.3 * w0
			var e := at + Vector2.from_angle(tip) * 92.0
			var on := Vector2.from_angle(tip + PI * 0.5 * w0)
			var head := PackedVector2Array([e + on * 20.0, e + on.orthogonal() * 13.0, e - on.orthogonal() * 13.0])
			_sheet.draw_arc(at, 92.0, a, tip, 16, U.INK, 9.0)
			_sheet.draw_colored_polygon(PackedVector2Array([e + on * 25.0, e + on.orthogonal() * 18.0 - on * 3.0, e - on.orthogonal() * 18.0 - on * 3.0]), U.INK)
			_sheet.draw_arc(at, 92.0, a, tip, 16, U.BRASS, 4.0)
			_sheet.draw_colored_polygon(head, U.BRASS)
	if _job.has("way") and not _job.has("jam"):                                # where it wants to go
		var f: Callable = _job["way"]
		var s: float = _job["share"]
		var a := px(f.call(s))
		var b := px(f.call(minf(s + 0.3, 1.0)))
		if a.distance_to(b) > 12.0:
			var d := (b - a).normalized()
			for i in 3:
				var c := a + d * (52.0 + 16.0 * i + fmod(_t * 30.0, 16.0))
				for col in [[U.INK, 8.0], [U.BRASS, 4.0]]:
					_sheet.draw_polyline(PackedVector2Array([c - d * 7.0 + d.orthogonal() * 8.0, c, c - d * 7.0 - d.orthogonal() * 8.0]), col[0], col[1])
	if _job.has("jam"):
		U.badge(_sheet, at + Vector2(0, -78), "STUCK - ROCK IT", 250)
		U.meter(_sheet, Rect2(at + Vector2(-90, -52), Vector2(180, 14)), _job["jam"], U.BRASS)
	if _job.get("pour", false):
		_sheet.draw_arc(at, 34.0, 0.0, TAU, 26, U.INK, 7.0)
		_sheet.draw_arc(at, 34.0, 0.0, TAU, 26, U.RED if _job.get("bad", false) else U.GREEN, 3.0)
		_sheet.draw_circle(at + Vector2(float(_job.get("side", 0.0)) * 95.0, 0), 7.0, U.INK)
		_sheet.draw_circle(at + Vector2(float(_job.get("side", 0.0)) * 95.0, 0), 5.0, U.BONE)
	if _job.has("dial"):
		U.dial(_sheet, Vector2(w.x * 0.5, w.y - 104), 66.0, _job["dial"], _job["lo"], _job["hi"])
	var r := Rect2(U.snap(Vector2(w.x * 0.5 - 420, w.y - 84)), Vector2(840, 74))
	U.plate(_sheet, r)
	var x := r.position.x
	var y := r.position.y
	U.text(_sheet, Vector2(x + 212, y + 22), String(_job["title"]), U.BRASS, 370)
	if _job.has("dial"):
		U.text(_sheet, Vector2(x + 212, y + 50), "LET GO IN THE GREEN", U.DIM, 370, 20)
	elif _job.has("noise"):
		U.meter(_sheet, Rect2(Vector2(x + 30, y + 42), Vector2(176, 16)), _job["share"], U.GREEN)
		U.meter(_sheet, Rect2(Vector2(x + 222, y + 42), Vector2(176, 16)), _job["noise"], U.RED)
	elif _job.has("left"):
		U.meter(_sheet, Rect2(Vector2(x + 30, y + 42), Vector2(176, 16)), _job["share"], U.GREEN)
		U.meter(_sheet, Rect2(Vector2(x + 222, y + 42), Vector2(176, 16)), _job["left"], U.BRASS)
	elif _job.has("share"):
		U.meter(_sheet, Rect2(Vector2(x + 30, y + 42), Vector2(368, 16)), _job["share"], U.GREEN if float(_job["share"]) > 0.95 else U.BRASS)
	U.mouse(_sheet, Vector2(x + 440, y + 37), true, _held)
	U.text(_sheet, Vector2(x + 572, y + 37), String(_job["verb"]), U.BONE, 226)
	U.key(_sheet, Vector2(x + 722, y + 37), "S")
	U.text(_sheet, Vector2(x + 786, y + 37), "STOP", U.DIM, 84)
