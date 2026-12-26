extends Node
## THE VEIL - the Hound with the voice (Chapter 7; chapter6.gd::_mimic). Every bone of it is posed here, frame by frame, from its own skeleton (hound_gait.gd's bending), so that it can do what no clip does:
##   turn()     the head comes round first, in jerks, over its own back and on to its side, further than a neck goes; then the body follows under it, paw by paw, while the head stays where it is: on the player
##   speak()    the jaws make the words: open and shut with every syllable, and once more after the voice is over
##   charge()   the gallop, then the leap: it gathers, goes off its hind legs, forelegs out, jaws wide
##   on_top()   the player is on their back, its forepaws are beside them, its throat in their two hands; the clicks push it up and back, it snaps down past them. Then the shove: off, over on its side, up again and shaking
## Nothing is ever put anywhere: it is one body all the way (`_mix`: from any pose into the next).          Test: game/tests/mimic_test.gd
const GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const RUN_PACE := 6.82
const FEET := ["FL", "RR", "FR", "RL"]

static var auto := ""                      ## tests: "good" / "lose" on the clicks
var world: Node
var h: Node3D
var player: Node3D
var ap: AnimationPlayer
var g                                     ## the bending
var sk: Skeleton3D
var report := {"look_deg": 0.0, "roll_deg": 0.0, "jaw": 0.0, "words": 0, "steps": 0, "air": 0.0, "throat_off": 0.0, "side_deg": 0.0, "eye_gap": 9.0}

var mode := "stand"                       ## stand / run / leap / on / fly / side / rise
# what the pose is made of
var look_dir := Vector3.INF               ## the head points this way (world; INF = straight ahead); how far the neck goes is NECK
var _look := 0.0
var _nod := 0.0
var roll := 0.0                           ## the head on its side (radians)
var _roll := 0.0
var jaw := 0.08
var _jaw := 0.08
var low := 0.03                           ## how far it is down on its legs (the skeleton's own metres)
var _low := 0.03
var pitch := 0.0                          ## the body: + = the front goes down
var fore := -1.05                         ## in the air: how far the forelegs reach out before it
var side := 0.0                           ## the whole body over on its side
var snap := 0.0                           ## 1 = the jaws shut
var _paws := {}                           ## leg -> {"at": world, "from":, "k": 1 = down}
var _t := 0.0
var _mix := 1.0
var _down := 0.0                          ## on the player: let down over them on bent legs (the skeleton's metres)
var _mix_s := 0.2
var _was: Array = []
var _was_root := Vector3.ZERO
var _stiff := 7.0                         ## how fast the head follows (jerks: 40)
var _words: Array = []                    ## [when, how long, how wide]
var _word_t := 99.0
const NECK := 2.45


static func of(w: Node, hound: Node3D):
	var m = load("res://game/enemies/mimic_hound.gd").new()
	m.name = "Mimic"
	m.world = w
	m.h = hound
	m.player = w.player
	hound.add_child(m)
	return m


func _ready() -> void:
	sk = h.find_children("*", "Skeleton3D", true, false)[0]
	ap = h.get_node_or_null(String(h.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer
	g = GAIT.rig(sk)
	_keep()
	ap.stop(true)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	process_priority = 5


## Back to the clips, and to whoever moves it next.
func done() -> void:
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	ap.play("Alert", 0.0)
	queue_free()


func alive() -> bool:
	return is_inside_tree() and is_instance_valid(h) and not h.is_queued_for_deletion()


func _k() -> float:
	return sk.global_basis.get_scale().x


func bone(n: String) -> Vector3:
	return sk.global_transform * g._at(n)


## The middle of its face.
func face() -> Vector3:
	return (bone("head") + bone("jaw")) * 0.5


func ahead() -> Vector3:
	return (h.global_basis.z * Vector3(1, 0, 1)).normalized()


# ------------------------------------------------------------------ the pose
func _keep(secs := 0.2) -> void:
	_was.clear()
	for i in sk.get_bone_count():
		_was.append(sk.get_bone_pose_rotation(i))
	_was_root = sk.get_bone_pose_position(sk.find_bone("root"))
	_mix = 0.0
	_mix_s = secs


func to(m: String, secs := 0.2) -> void:
	_keep(secs)
	mode = m


func _process(dt: float) -> void:
	if not alive():
		return
	_t += dt
	_mix = minf(_mix + dt / maxf(_mix_s, 0.01), 1.0)
	_word(dt)
	_jaw = lerpf(_jaw, jaw, minf(1.0, dt * 26.0))
	_low = lerpf(_low, low, minf(1.0, dt * 8.0))
	_roll = lerp_angle(_roll, roll, minf(1.0, dt * _stiff))
	var want := 0.0
	var down := 0.0
	if look_dir.is_finite() and look_dir.length() > 0.01:
		var d := look_dir.normalized()
		want = clampf(wrapf(atan2(d.x, d.z) - h.global_rotation.y, -PI, PI), -NECK, NECK)
		if absf(want - _look) > PI:                                     # (behind it: it goes on round the same side)
			want = NECK * signf(_look)
		down = clampf(-asin(clampf(d.y, -1.0, 1.0)), -1.3, 1.3)
	_look = lerpf(_look, want, minf(1.0, dt * _stiff))
	_nod = lerpf(_nod, down, minf(1.0, dt * _stiff))
	if mode == "run":
		ap.advance(dt)
	else:
		_pose(dt)
	if _mix < 1.0:
		var k := smoothstep(0.0, 1.0, _mix)
		for i in _was.size():
			sk.set_bone_pose_rotation(i, (_was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), k))
		var ri := sk.find_bone("root")
		sk.set_bone_pose_position(ri, _was_root.lerp(sk.get_bone_pose_position(ri), k))
	report["look_deg"] = maxf(report["look_deg"], absf(rad_to_deg(_look)))
	report["roll_deg"] = maxf(report["roll_deg"], absf(rad_to_deg(_roll)))


## The head to where it looks, on whatever the body does: `p` = how far the body is tipped already.
func _head(p: float) -> void:
	var y := _look
	g._turn("spine2", GAIT._y(y * 0.06))
	g._turn("chest", GAIT._y(y * 0.12))
	var x := Basis(GAIT._y(y)) * Vector3.RIGHT
	var n := _nod - p
	g._turn("neck_01", Quaternion(x, n * 0.35) * GAIT._y(y * 0.30))
	g._turn("neck1", Quaternion(x, n * 0.35) * GAIT._y(y * 0.30))
	g._turn("head", Quaternion(x, n * 0.30) * GAIT._y(y * 0.22))
	if absf(_roll) > 0.001:
		var z := (g._at("head_01") - g._at("neck1") as Vector3).normalized()
		g._turn("neck1", Quaternion(z, _roll * 0.3))
		g._turn("head", Quaternion((g._at("head_01") - g._at("head") as Vector3).normalized(), _roll * 0.7))
	g._jaw(_jaw)


func _pose(dt: float) -> void:
	sk.reset_bone_poses()
	var br := sin(_t * 5.2)
	match mode:
		"stand":
			g._move(Vector3(sin(_t * 1.7) * 0.006, -_low + br * 0.0025, 0))
			g._turn("root", GAIT._x(pitch))
			_head(pitch)
			g._tail(-0.2, func(i): return sin(_t * 1.6 - 0.6 * i) * 0.09)
			_stand(dt)
		"gather":                                                     # down on its haunches, the chest up off the ground
			g._move(Vector3(0, -0.085, -0.05))
			g._turn("root", GAIT._x(-0.16))
			_head(-0.16)
			g._tail(-0.3, func(_i): return 0.0)
			_stand(dt, ["RL", "RR"])
			_reach(-0.35, 0.3)
		"leap", "fly":
			g._turn("root", GAIT._x(pitch) * GAIT._z(side))
			_head(pitch)
			g._tail(-0.45, func(i): return sin(_t * 9.0 - i) * 0.1)
			var kick := sin(_t * 17.0) * 0.35 if mode == "fly" else 0.0
			_reach(fore + kick, 0.35)
			_hind(0.75 - kick, -0.35)
		"on":
			g._move(Vector3(0, -_down, 0))
			g._turn("root", GAIT._x(pitch) * GAIT._y(sin(_t * 6.1) * 0.05) * GAIT._z(sin(_t * 7.7) * 0.05))
			_head(pitch)
			g._tail(-0.3, func(i): return sin(_t * 8.0 - 0.6 * i) * 0.2)
			_stand(dt)
		"side":                                                       # on its side, the legs going
			g._move(Vector3(0, -0.205, 0))
			g._turn("root", GAIT._z(side))
			_head(0.0)
			g._tail(0.1, func(i): return sin(_t * 11.0 - i) * 0.25)
			for l in GAIT.LEGS:
				var s := sin(_t * 15.0 + float(GAIT.LEGS[l][5]) * TAU)
				g._turn(GAIT.LEGS[l][0], GAIT._x(0.45 * s))
				g._turn(GAIT.LEGS[l][1], GAIT._x(-0.35 * s))
		"rise":
			var u := smoothstep(0.0, 1.0, 1.0 - absf(side) / 1.45)
			g._move(Vector3(0, lerpf(-0.205, -0.05, u), 0))
			g._turn("root", GAIT._z(side))
			_head(0.0)
			g._tail(0.0, func(i): return sin(_t * 13.0 - i) * 0.3 * u)
			_stand(dt, GAIT.LEGS.keys(), u)


func _reach(a: float, bend: float) -> void:
	for s in ["L", "R"]:
		g._turn("frontUpr." + s, GAIT._x(a + (0.12 if s == "L" else 0.0)))
		g._turn("frontLwr." + s, GAIT._x(-bend))
		g._turn("frontHorselink." + s, GAIT._x(bend * 0.8))


func _hind(a: float, bend: float) -> void:
	for s in ["L", "R"]:
		g._turn("rearLeg." + s + "_01", GAIT._x(a))
		g._turn("rearLwr." + s, GAIT._x(-bend))
		g._turn("rearHorselink." + s, GAIT._x(bend * 0.5))


## Every paw stays where it is in the WORLD until the body has gone too far from it; then it is lifted over, one after the other.
func _stand(dt: float, legs: Array = GAIT.LEGS.keys(), much := 1.0) -> void:
	var up := 0
	for l in _paws:
		if float(_paws[l]["k"]) < 1.0:
			up += 1
	for l in FEET:
		if not l in legs:
			_paws.erase(l)
			continue
		var home: Vector3 = sk.global_transform * (g._toe(l) as Vector3)
		if not _paws.has(l) or (_paws[l]["at"] as Vector3).distance_to(home) > 0.8:
			_paws[l] = {"at": home, "from": home, "k": 1.0}
		var p: Dictionary = _paws[l]
		if float(p["k"]) >= 1.0 and up < 1 and ((p["at"] as Vector3) - home).length() > 0.10:
			p["k"] = 0.0
			p["from"] = p["at"]
			up += 1
			report["steps"] += 1
			Sfx.bank_at("hound_steps", home, -14.0, 4.0)
		var heel := 0.0
		if float(p["k"]) < 1.0:
			p["k"] = minf(float(p["k"]) + dt / 0.17, 1.0)
			var k := smoothstep(0.0, 1.0, float(p["k"]))
			p["at"] = (p["from"] as Vector3).lerp(home, k) + Vector3(0, sin(PI * float(p["k"])) * 0.10, 0)
			heel = 0.5 * sin(PI * float(p["k"]))
		var at: Vector3 = sk.global_transform.affine_inverse() * (p["at"] as Vector3)
		if much < 0.999:
			at = (g._at(GAIT.LEGS[l][4]) as Vector3).lerp(at, much)
		g._leg(l, at, heel)


# ------------------------------------------------------------------ the words
func say(words: Array) -> void:
	_words = words
	_word_t = 0.0
	report["words"] += words.size()


func _word(dt: float) -> void:
	_word_t += dt
	if _words.is_empty():
		return
	var open := 0.0
	var last := 0.0
	for w in _words:
		last = maxf(last, float(w[0]) + float(w[1]))
		var k := (_word_t - float(w[0])) / float(w[1])
		if k > 0.0 and k < 1.0:
			open = float(w[2]) * (smoothstep(0.0, 0.22, k) - smoothstep(0.55, 1.0, k)) * (0.86 + 0.14 * sin(_word_t * 47.0))
	jaw = 0.05 + open
	report["jaw"] = maxf(report["jaw"], _jaw)
	if _word_t > last + 0.1:
		_words = []


## While somebody's lines run with this voice, out of its mouth: a syllable every so often.
func mutter(on: bool) -> void:
	if not on:
		_words = []
		jaw = 0.05
		return
	var w: Array = []
	var t := 0.0
	while t < 1.7:
		var l := randf_range(0.16, 0.30)
		w.append([t, l, randf_range(0.22, 0.42)])
		t += l + randf_range(0.02, 0.08)
	say(w)


# ------------------------------------------------------------------ round
func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _crack(db := -7.0) -> void:
	Sfx.bank_at("wk_creak", bone("neck1"), db, 5.0)


func _to_player() -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	return (cam.global_position if cam != null else player.global_position + Vector3(0, 1.5, 0)) - bone("neck1")


## It comes round to whoever looks (the camera of the shot).
func turn() -> void:
	var s := 1.0 if wrapf(atan2(_to_player().x, _to_player().z) - h.global_rotation.y, -PI, PI) >= 0.0 else -1.0
	# the head alone, in three jerks, tipping over on the way
	for k in [[0.8, 0.35, 0.55], [1.6, 0.8, 0.5], [NECK, 1.25, 0.8]]:
		_stiff = 30.0
		var y: float = h.global_rotation.y + s * float(k[0])
		look_dir = Vector3(sin(y), 0.0, cos(y))
		roll = s * float(k[1])
		_crack(-6.0)
		await _wait(k[2])
		if not alive():
			return
	# and the body after it, under a head that does not move
	_stiff = 14.0
	low = 0.055
	var t := 0.0
	var v := 0.0
	while t < 5.0 and alive():
		var d := _to_player()
		look_dir = d
		var left := wrapf(atan2(d.x, d.z) - h.global_rotation.y, -PI, PI)
		if absf(left) < 0.04:
			break
		if absf(left) > 2.6:                                          # (the way the head went)
			left = s * absf(left)
		var dt := get_process_delta_time()
		v = move_toward(v, minf(1.75, absf(left) * 2.6 + 0.12), dt * 4.0)
		h.global_rotation.y += signf(left) * minf(v * dt, absf(left))
		await Game.clock.frame
		t += dt
	report["turned_deg"] = rad_to_deg(ahead().angle_to((_to_player() * Vector3(1, 0, 1)).normalized()))


## "Please": the words are heard from the mouth (`voice` plays syllable i), and the mouth says it once more without them.
func please(voice: Callable) -> void:
	say([[0.0, 0.42, 0.62], [0.55, 0.62, 0.85], [1.32, 0.5, 0.45]])
	for i in 3:
		if not alive():
			return
		voice.call(i)
		roll += 0.09 * (1 if i % 2 == 0 else -1)
		await _wait([0.55, 0.77, 0.75][i])
	say([[0.0, 0.4, 0.5], [0.45, 0.5, 0.6]])
	await _wait(1.15)


# ------------------------------------------------------------------ it comes
## Up straight with a jerk, the jaws wider than they go; then the gallop, without a sound but the feet, and off the ground `gap` metres before them.
func charge(goal: Callable) -> void:
	_stiff = 34.0
	roll = 0.0
	_words = []
	jaw = 0.95
	_crack(-3.0)
	await _wait(0.42)
	if not alive():
		return
	to("run", 0.16)
	ap.play("Run")
	var feet := AudioStreamPlayer3D.new()
	feet.stream = Sfx.bank("hound_run_loop")
	feet.unit_size = 12.0
	h.add_child(feet)
	feet.play()
	var v := 2.0
	while alive():
		var dt := get_process_delta_time()
		var d: Vector3 = ((goal.call() as Vector3) - h.global_position) * Vector3(1, 0, 1)
		if d.length() < 3.3:
			break
		v = move_toward(v, 10.5, dt * 26.0)
		h.global_position += d.normalized() * minf(v * dt, maxf(d.length() - 3.2, 0.0))
		h.global_rotation.y = lerp_angle(h.global_rotation.y, atan2(d.x, d.z), minf(1.0, dt * 14.0))
		ap.speed_scale = clampf(v / (RUN_PACE * h.scale.x), 0.6, 1.35)
		await Game.clock.frame
	feet.queue_free()
	if not alive():
		return
	ap.speed_scale = 1.0
	_paws.clear()
	_look = 0.0
	_jaw = 0.4
	jaw = 0.5
	to("gather", 0.10)
	Sfx.bank_at("hs_lunge", h.global_position + Vector3.UP * 0.7, 3.0, 8.0)
	var t := 0.0
	while t < 0.17 and alive():
		var dt := get_process_delta_time()
		t += dt
		h.global_position += ahead() * 2.6 * dt
		await Game.clock.frame


## Off its hind legs and through the air till its throat is where `at` says (the place in front of the eyes, which may move meanwhile).
func leap(at: Callable) -> void:
	to("leap", 0.10)
	jaw = 0.95
	var from := h.global_position
	var t := 0.0
	var secs := 0.40
	while t < secs and alive():
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var k := minf(t / secs, 1.0)
		pitch = lerpf(-0.55, 0.18, k)
		look_dir = _to_player()
		var goal: Vector3 = (at.call() as Vector3) - (bone("neck1") - h.global_position)
		h.global_position = from.lerp(goal, k) + Vector3(0, sin(PI * k) * 0.45, 0)
		report["air"] = maxf(report["air"], h.global_position.y - from.y)


# ------------------------------------------------------------------ on the player
var _hands: Array = []
var _eye := Vector3.ZERO


func _hands_on() -> void:
	for s in [1.0, -1.0]:
		var n := Node3D.new()
		n.name = "Shove_R" if s > 0.0 else "Shove_L"
		world.add_child(n)
		VeilViewHands.add(n, "shove")
		n.set_meta("s", s)
		_hands.append(n)


func _hands_off() -> void:
	for n in _hands:
		if is_instance_valid(n):
			n.queue_free()
	_hands.clear()


## The two hands on its throat, `gone` = how far they have come away from it (0 - 1).
func _hands_to(throat: Vector3, eye: Vector3, right: Vector3, gone := 0.0) -> void:
	var z := (eye - throat).normalized()
	var x := (right - z * right.dot(z)).normalized()
	var y := z.cross(x)
	for n in _hands:
		var s: float = n.get_meta("s")
		var b := Basis(x * s, y, z)                                   # (the left one: the right one in a mirror)
		n.global_transform = Transform3D(b, throat + x * s * 0.035 + z * (0.03 + 0.25 * gone) - y * (0.03 + 0.35 * gone))


## The struggle. `sg`: struggle.gd. True = thrown off at once; false = it bit first.
func on_top(sg: Node) -> bool:
	var cam: Camera3D = player.camera
	var d := ((h.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(-d.x, -d.z)
	var floor_y := player.global_position.y
	var lamp := OmniLight3D.new()                                     # (so that it can be made out: the look of the creatures takes no light by itself)
	lamp.light_color = Color(0.86, 0.9, 1.0)
	lamp.light_energy = 1.5
	lamp.omni_range = 4.0
	world.add_child(lamp)
	_hands_on()
	_paws.clear()
	to("on", 0.12)
	_stiff = 16.0
	var res := {"over": false, "won": false}
	var bitten := false
	var t := 0.0
	var bite_t := 0.7
	var dt := 1.0 / 60.0
	var pitch0: float = player.head.rotation.x
	var yaw0: float = player.rotation.y
	_click(sg, res, 0.085)
	while alive():
		if res["over"]:
			if res["won"] or bitten:
				break
			bitten = true                                              # it got through: the shoulder; then it has to go
			snap = 1.0
			Sfx.bank_at("hound_bite", face(), 4.0, 6.0)
			player.hurt_in_scene(20.0, h.global_position)
			player.velocity = Vector3.ZERO
			Sfx.play("hurt", player.global_position, 3.0)
			world._shake(cam, 0.4, 0.06)
			res["over"] = false
			_click(sg, res, 0.13)
		var prog: float = sg.rescue_progress()
		if auto == "good" or (auto == "lose" and bitten):
			sg._prog = minf(sg._prog + 0.4 * dt, 1.0)
		var down := smoothstep(0.0, 0.42, t)                           # on to their back
		player.set_yaw_pitch(lerp_angle(yaw0, yaw, smoothstep(0.0, 0.16, t)) + sin(t * 6.7) * 0.03, lerpf(pitch0, 0.42 + sin(t * 8.3) * 0.03, down))
		cam.v_offset = -0.98 * down
		cam.rotation.z = sin(t * 5.1) * 0.05
		_eye = cam.global_position + cam.global_basis.orthonormalized().y * cam.v_offset
		# it comes down at them again and again, past the hands
		bite_t -= dt
		if bite_t <= 0.0:
			bite_t = randf_range(0.55, 1.0)
			snap = 1.0
			world._shake(cam, 0.2, 0.03)
			Sfx.bank_at(["hound_bite", "hound_snarl"].pick_random(), face(), 0.0, 6.0)
		snap = maxf(snap - dt * 3.6, 0.0)
		var lunge := sin(PI * clampf(1.0 - snap, 0.0, 1.0)) if snap > 0.0 else 0.0
		jaw = lerpf(0.42, 0.95, smoothstep(0.0, 0.5, lunge)) * (1.0 if snap > 0.35 or snap <= 0.0 else 0.2)
		var up := Vector3.UP
		var throat := _eye + d * (0.60 + 0.24 * prog - 0.13 * lunge) + up * (0.20 + 0.16 * prog - 0.05 * lunge) + d.cross(up) * sin(t * 4.3) * 0.03
		pitch = -0.16 - 0.25 * prog
		look_dir = _eye - throat + up * (0.05 + 0.55 * prog)
		h.global_rotation.y = lerp_angle(h.global_rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 14.0))
		var off := throat - bone("neck1")
		h.global_position += Vector3(off.x, 0, off.z) * minf(1.0, dt * 30.0)
		h.global_position.y = lerpf(h.global_position.y, floor_y, minf(1.0, dt * 16.0))
		_down = clampf(_down - off.y / _k() * minf(1.0, dt * 30.0), -0.02, 0.17)
		_hands_to(bone("neck1"), _eye, d.cross(up), 1.0 - smoothstep(0.10, 0.4, t))
		lamp.global_position = _eye - d * 0.2 + up * 0.4
		VeilCreatureLook.close_up(h, _eye, smoothstep(0.0, 0.3, t))
		if t > 0.6:
			report["throat_off"] = maxf(report["throat_off"], bone("neck1").distance_to(throat))
			report["throat_up"] = Vector2(minf((report.get("throat_up", Vector2(9, -9)) as Vector2).x, bone("neck1").y - throat.y), maxf((report.get("throat_up", Vector2(9, -9)) as Vector2).y, bone("neck1").y - throat.y))
			report["eye_gap"] = minf(report["eye_gap"], minf(bone("jaw").distance_to(_eye), bone("head_01").distance_to(_eye)))
			report["seen_deg"] = maxf(float(report.get("seen_deg", 0.0)), rad_to_deg((-cam.global_basis.z).angle_to(face() - _eye)))
		await Game.clock.frame
		dt = minf(get_process_delta_time(), 0.05)
		t += dt
	if alive():
		await _shove(cam, d, floor_y, lamp)
	var lt := lamp.create_tween()
	lt.tween_property(lamp, "light_energy", 0.0, 0.6)
	lt.tween_callback(lamp.queue_free)
	_hands_off()
	return res["won"] and not bitten


func _click(sg: Node, res: Dictionary, per: float) -> void:
	res["won"] = await sg.rescue("PUSH IT OFF!", "LEFT CLICK, AGAIN AND AGAIN", 6.5, "hs_hold", per)
	res["over"] = true


## Both arms straight: it goes up and back off them, over on its side, slides, and has to get its legs under it. The player gets up meanwhile.
func _shove(cam: Camera3D, d: Vector3, floor_y: float, lamp: Node3D) -> void:
	Sfx.bank_at("pl_push", _eye, 4.0, 6.0)
	var p0: float = player.head.rotation.x
	var from := h.global_position
	var right := d.cross(Vector3.UP)
	var t := 0.0
	# the arms bend, then straighten into it
	while t < 0.30 and alive():
		var k := t / 0.30
		var out := lerpf(0.0, -0.10, smoothstep(0.0, 0.4, k)) + lerpf(0.0, 0.48, smoothstep(0.4, 1.0, k))
		h.global_position = from + d * out + Vector3(0, maxf(out, 0.0) * 0.5, 0)
		pitch = lerpf(-0.7, -1.0, smoothstep(0.4, 1.0, k))
		look_dir = -d + Vector3.UP * 0.9
		jaw = 0.8
		_hands_to(bone("neck1"), _eye, right)
		cam.rotation.z = lerpf(cam.rotation.z, 0.0, 0.2)
		await Game.clock.frame
		t += minf(get_process_delta_time(), 0.05)
	world._shake(cam, 0.3, 0.05)
	Sfx.bank_at("hs_pushed", h.global_position, 4.0, 6.0)
	Sfx.bank_at("hound_yelp", face(), 3.0, 7.0)
	# through the air, turning over
	to("fly", 0.12)
	from = h.global_position
	var space: PhysicsDirectSpaceState3D = h.get_world_3d().direct_space_state
	var far := 3.1
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(_eye, _eye + d * 4.6, 1, [player.get_rid()]))
	if hit:
		far = clampf((hit["position"] as Vector3).distance_to(_eye) - 1.4, 1.2, 3.1)
	var land := player.global_position + d * far
	land.y = floor_y
	t = 0.0
	var hold: Transform3D = _hands[0].global_transform if not _hands.is_empty() else Transform3D()
	while t < 0.46 and alive():
		await Game.clock.frame
		t += minf(get_process_delta_time(), 0.05)
		var k := minf(t / 0.46, 1.0)
		h.global_position = from.lerp(land, k) + Vector3(0, sin(PI * k) * 0.38, 0)
		pitch = lerpf(-1.0, 0.0, k)
		side = lerpf(0.0, 1.45, smoothstep(0.1, 0.95, k))
		look_dir = _to_player()
		_rise(cam, p0, t, 0.2, 1.25)
		for n in _hands:                                               # the hands come back down out of the view
			(n as Node3D).global_position += (Vector3.DOWN * 1.7 - d * 0.5) * get_process_delta_time()
	_hands_off()
	Sfx.play("impact", land, 0.0)
	Sfx.bank_at("te_ground", land, 0.0, 6.0)
	world._shake(cam, 0.2, 0.03)
	to("side", 0.10)
	report["side_deg"] = rad_to_deg(side)
	var t2 := 0.0
	while t2 < 0.62 and alive():
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t2 += dt
		t += dt
		h.global_position += d * 2.4 * maxf(0.0, 1.0 - t2 / 0.4) * dt    # it slides
		look_dir = _to_player()
		_rise(cam, p0, t, 0.2, 1.25)
		lamp.global_position = _eye + Vector3(0, 0.4, 0)
	# its legs under it
	Sfx.bank_at("hs_shake", h.global_position + Vector3.UP * 0.5, 2.0, 6.0)
	_paws.clear()
	to("rise", 0.10)
	t2 = 0.0
	while t2 < 0.46 and alive():
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t2 += dt
		t += dt
		side = lerpf(1.45, 0.0, smoothstep(0.0, 1.0, minf(t2 / 0.42, 1.0)))
		look_dir = _to_player()
		_rise(cam, p0, t, 0.2, 1.25)
	side = 0.0
	pitch = 0.05
	low = 0.05
	to("stand", 0.12)
	_stiff = 40.0
	t2 = 0.0
	while t2 < 0.5 and alive():                                        # the head shaken, hard
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t2 += dt
		t += dt
		roll = sin(t2 * 34.0) * 0.55 * (1.0 - t2 / 0.5)
		look_dir = _to_player()
		_rise(cam, p0, t, 0.2, 1.25)
	roll = 0.0
	cam.v_offset = 0.0
	cam.rotation.z = 0.0
	VeilCreatureLook.close_up(h, _eye, 0.0)


## The player up off the ground again (from `a` to `b` seconds after the shove).
func _rise(cam: Camera3D, p0: float, t: float, a: float, b: float) -> void:
	var k := smoothstep(a, b, t)
	cam.v_offset = lerpf(-0.98, 0.0, k)
	cam.rotation.z = sin(PI * k) * 0.10
	_eye = cam.global_position + cam.global_basis.orthonormalized().y * cam.v_offset
	var to_it := face() - _eye
	var want := clampf(atan2(to_it.y, Vector2(to_it.x, to_it.z).length()), -0.9, 0.9)
	player.set_yaw_pitch(player.rotation.y, lerpf(p0, want, smoothstep(0.0, 0.5, t)))
	VeilCreatureLook.close_up(h, _eye, 1.0 - 0.6 * k)


func _exit_tree() -> void:
	_hands_off()
