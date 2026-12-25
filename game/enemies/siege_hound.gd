class_name VeilSiegeHound
extends Node
## THE VEIL - a Hound that a scene drives (the store of Chapters 9 and 10). It is always at something: it runs, it leaps, it throws itself at a door or a shelf, it has somebody in its jaws and pulls.
## Everything is one body moved frame by frame, so it never jumps and its paws go as fast as the ground under them; it does not stop and stare, and it comes from out of sight and goes out of sight.
##   var d := VeilSiegeHound.of(world, hound)
##   await d.run(points, 6.4)      d.maul({...})      await d.leap(at)      await d.seize(point, ahead)      d.tow(...)      await d.let_go()      d.leave(points)
## All places are world points on the floor.  Test: game/tests/siege_test.gd
const GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const SIZE := 2.1                        ## the model's own scale in its scene
const RUN_PACE := 6.82                   ## metres a second of the gallop as it was made
const ACCEL := 13.0
const NOSE := 1.25                       ## from its middle to its snout

var world: Node
var h: Node3D
var ap: AnimationPlayer
var v := 0.0
var holding := false
var _pts: Array = []
var _top := 6.0
var _through := false                    ## does not slow down for the last point (it goes on from there)
var _want_dir := Vector3.ZERO
var _clip := ""
var _jaw := Callable()                   ## what it has in its jaws, and which way it faces while it holds it
var _ahead := Callable()
var _jaw_t := 0.0
var _jaw_from := Vector3.ZERO
var _tow := {}
var _air := false
var _mauling := 0                        ## which maul() is the one that runs
var _step_t := 0.0
var _snarl_t := 1.0


static func of(w: Node, hound: Node3D) -> VeilSiegeHound:
	var d := hound.get_node_or_null("Siege") as VeilSiegeHound
	if d == null:
		d = VeilSiegeHound.new()
		d.name = "Siege"
		d.world = w
		d.h = hound
		d.ap = hound.get_node_or_null(String(hound.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer
		hound.add_child(d)
	return d


func alive() -> bool:
	return is_inside_tree() and is_instance_valid(h) and not h.is_queued_for_deletion()


func play(clip: String, blend := 0.1, again := false) -> void:
	if ap == null or not ap.has_animation(clip) or (clip == _clip and not again and ap.is_playing()):
		return
	_clip = clip
	ap.play(clip, blend)
	if again:
		ap.seek(0.0)
	ap.speed_scale = 1.0


func _ground(p: Vector3) -> float:
	var y := h.global_position.y
	var hit := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 0.6, p.z), Vector3(p.x, y - 1.2, p.z), 1, [world.player.get_rid()]))
	return (hit["position"] as Vector3).y if hit and (hit["normal"] as Vector3).y > 0.6 else y


func _put(p: Vector3, dt: float) -> void:
	h.global_position = Vector3(p.x, lerpf(h.global_position.y, _ground(p), minf(1.0, dt * 12.0)), p.z)


func _face(d: Vector3, k: float) -> void:
	d.y = 0.0
	if d.length() > 0.01:
		h.global_rotation.y = lerp_angle(h.global_rotation.y, atan2(d.x, d.z), clampf(k, 0.0, 1.0))


func ahead() -> Vector3:
	return (h.global_basis.z * Vector3(1, 0, 1)).normalized()


func look_at_spot(p: Vector3) -> void:
	_want_dir = (p - h.global_position) * Vector3(1, 0, 1)


func snd(id: String, db := 0.0) -> void:
	Sfx.bank_at(id, h.global_position + Vector3.UP * 0.6, db, 8.0)


func _process(dt: float) -> void:
	if not alive() or _air:
		return
	_snarl_t -= dt
	if _snarl_t <= 0.0:
		_snarl_t = randf_range(1.6, 3.0)
		snd(["hound_snarl", "hound_growl", "hound_bark"].pick_random(), -1.0)
	if holding:
		_hold_tick(dt)
	elif not _pts.is_empty():
		_run_tick(dt)
	else:
		v = 0.0
		_face(_want_dir, dt * 9.0)


# ------------------------------------------------------------------ running
func _run_tick(dt: float) -> void:
	var p := h.global_position
	var to: Vector3 = (_pts[0] - p) * Vector3(1, 0, 1)
	while to.length() < 0.12:
		_pts.pop_front()
		if _pts.is_empty():
			return
		to = (_pts[0] - p) * Vector3(1, 0, 1)
	var left := to.length()
	for i in range(1, _pts.size()):
		left += (_pts[i] as Vector3).distance_to(_pts[i - 1])
	var off := ahead().angle_to(to.normalized())
	var want := _top * lerpf(1.0, 0.3, smoothstep(0.5, 2.2, off))          # it takes a bend slower, and turns round before it goes back
	if not _through:
		want = minf(want, sqrt(2.0 * ACCEL * left) + 0.5)
	v = move_toward(v, want, ACCEL * dt * (1.0 if want > v else 2.0))
	_put(p + to.normalized() * minf(v * dt, to.length()), dt)
	_face(to, dt * 11.0)
	var s := h.scale.x
	if v > 2.6:
		play("Run", 0.12)
		ap.speed_scale = clampf(v / (RUN_PACE * s), 0.5, 1.25)
	else:
		play("Walk", 0.12)
		ap.speed_scale = clampf(v / (GAIT.pace(false, SIZE) * s), 0.6, 2.4)
	_step_t -= dt * v
	if _step_t <= 0.0:
		_step_t = 5.0
		snd("hound_steps", -3.0)


## Runs along the points. True when it is there; false when something else took it away on the way.
func run(points: Array, speed := 6.4, through := false) -> bool:
	if not alive() or points.is_empty():
		return false
	_top = speed
	_through = through
	var mine := points.duplicate()
	_pts = mine
	while alive() and is_same(_pts, mine) and not _pts.is_empty():
		await Game.clock.frame
	return alive() and is_same(_pts, mine)


func stop() -> void:
	_mauling += 1
	_pts = []
	_through = false


# ------------------------------------------------------------------ the leap
## Off the ground and at it: `at` is where its middle comes down.
func leap(at: Vector3, secs := 0.3) -> void:
	if not alive():
		return
	_pts = []
	_air = true
	var from := h.global_position
	var to := Vector3(at.x, from.y, at.z)
	secs = maxf(secs, from.distance_to(to) / 8.5)
	play("Attack_Bite", 0.06, true)
	snd("hs_lunge", 0.0)
	var t := 0.0
	while t < secs and alive():
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var k := clampf(t / secs, 0.0, 1.0)
		h.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 0.28, 0)
		_face(to - from, dt * 14.0)
	_air = false
	v = 0.0


## A snap of the jaws where it stands (0.5 s; they shut at GAIT.SNAP_SHUT).
func snap() -> void:
	play("Snap", 0.06, true)
	await get_tree().create_timer(GAIT.SNAP_SHUT, false).timeout
	if alive():
		snd("hound_bite", 0.0)
	await get_tree().create_timer(0.5 - GAIT.SNAP_SHUT, false).timeout


# ------------------------------------------------------------------ throwing itself at something
## Again and again, until stop() / run() / seize() by somebody else: a run at it, the leap, the jaws in it, off and round for the next.
##   {"at": where its middle comes down, "to": what it goes for, "from": [the way round, the last point is where it starts its run], "hit": Callable, "snaps": 2, "speed": 6.0}
func maul(o: Dictionary) -> void:
	_mauling += 1
	var me := _mauling
	while alive() and me == _mauling:
		if not await run(o["from"], float(o.get("speed", 5.6)), true) or me != _mauling:
			return
		await leap(o["at"])
		if not alive() or me != _mauling:
			return
		look_at_spot(o["to"])
		if o.has("hit"):
			(o["hit"] as Callable).call()
		for i in int(o.get("snaps", 2)) + randi() % 2:
			await snap()
			if not alive() or me != _mauling:
				return


# ------------------------------------------------------------------ having hold of somebody
## Its jaws close on what point() says and stay on it; ahead_dir() is the way it faces meanwhile (from it towards them). Returns when they are shut.
func seize(point: Callable, ahead_dir: Callable) -> void:
	if not alive():
		return
	stop()
	_jaw = point
	_ahead = ahead_dir
	_jaw_t = 0.0
	_jaw_from = h.global_position
	v = 0.0
	holding = true
	play("Snap", 0.08, true)
	await get_tree().create_timer(GAIT.SNAP_SHUT, false).timeout
	if alive():
		snd("hound_bite", 3.0)
		snd("hs_grip", 0.0)


## It pulls what it holds: `root` goes along `track` (its feet on it), `rate` m/s in jerks. With `anim` the person is turned to trail behind. `at` in the dictionary it returns is how far; set `want` in it
## for a tug-of-war (metres along the track it goes to) or `rate`; `ended` when the track is.
func tow(root: Node3D, track: Array, rate: float, anim = null) -> Dictionary:
	_tow = {"root": root, "track": track, "rate": rate, "anim": anim, "at": 0.0, "want": -1.0, "t": 0.0, "scrape": 0.4, "ended": false, "v": 0.0}
	return _tow


static func along(pts: Array, m: float) -> Vector3:
	for i in pts.size() - 1:
		var l := (pts[i] as Vector3).distance_to(pts[i + 1])
		if m <= l and l > 0.001:
			return (pts[i] as Vector3).lerp(pts[i + 1], m / l)
		m -= l
	return pts[-1]


func _hold_tick(dt: float) -> void:
	if not _tow.is_empty() and is_instance_valid(_tow["root"]) and _jaw_t > 0.35:
		_tow_tick(dt)
	_jaw_t += dt
	var o: Vector3 = ((_ahead.call() as Vector3) * Vector3(1, 0, 1)).normalized()
	var to: Vector3 = (_jaw.call() as Vector3) - o * GAIT.grip(SIZE) * h.scale.x
	var was := h.global_position
	_put(_jaw_from.lerp(to, smoothstep(0.0, 0.28, _jaw_t)), dt)
	_face(o, dt * 9.0)
	if _jaw_t > 0.5:
		play("Tug", 0.1)
		v = lerpf(v, ((h.global_position - was) * Vector3(1, 0, 1)).length() / maxf(dt, 0.001), minf(1.0, dt * 8.0))
		ap.speed_scale = clampf(v / (GAIT.pace(true, SIZE) * h.scale.x), 0.55, 3.0)


func _tow_tick(dt: float) -> void:
	var w := _tow
	w["t"] += dt
	var was: float = w["at"]
	if float(w["want"]) >= 0.0:                                              # pulled to and fro
		var goal := maxf(float(w["want"]) + sin(float(w["t"]) * 7.0) * 0.06, 0.0)
		w["at"] = move_toward(was, goal, dt * 1.1 * clampf(absf(goal - was) * 5.0, 0.0, 1.0))
	else:                                                                    # in jerks
		w["v"] = move_toward(float(w["v"]), float(w["rate"]), dt * 1.6)
		w["at"] += dt * float(w["v"]) * (1.0 + 0.4 * sin(float(w["t"]) * 5.0))
	var r: Node3D = w["root"]
	var at := along(w["track"], w["at"])
	r.global_position = Vector3(at.x, lerpf(r.global_position.y, _ground(at), minf(1.0, dt * 12.0)), at.z)
	var on := along(w["track"], float(w["at"]) + 0.9) - at
	if w["anim"] != null and on.length() > 0.05:                             # face down, away from it
		var fw: Vector3 = w["anim"].body_forward()
		r.global_rotation.y += fw.signed_angle_to(-on * Vector3(1, 0, 1), Vector3.UP) * minf(1.0, dt * 2.2)
	if float(w["t"]) > float(w["scrape"]) and absf(float(w["at"]) - was) > 0.002:
		w["scrape"] = float(w["t"]) + 1.2
		Sfx.bank_at("te_ground", at, -7.0, 6.0)
	if float(w["want"]) < 0.0 and on.length() < 0.05:
		w["ended"] = true


## Beaten off: a yelp, and back out of reach on its own legs, still facing them.
func let_go(hurt := true) -> void:
	holding = false
	_tow = {}
	if not alive():
		return
	if hurt:
		snd("hound_yelp", 2.0)
	_air = true
	play("Tug", 0.06)
	var back := -ahead()
	var t := 0.0
	while t < 0.45 and alive():
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var q := 2.9 * (1.0 - smoothstep(0.25, 0.45, t))
		ap.speed_scale = clampf(q / GAIT.pace(true, SIZE), 0.5, 3.0)
		_put(h.global_position + back * q * dt, dt)
	_air = false
	v = 0.0


## Away for good: it runs the points out and is gone once nobody sees it.
func leave(points: Array, speed := 6.4) -> void:
	stop()
	await run(points, speed, true)
	var t := 0.0
	while alive() and world.on_screen(h.global_position) and t < 4.0:
		await Game.clock.frame
		t += get_process_delta_time()
	if alive():
		VeilCreatureLook.leave(h)
