extends Node
class_name VeilGarageTentacle
## THE VEIL - Chapter 4: the loading-bay tentacle. The roll-up door is still open (the 0.9 m gap); something waits
## outside. On the player's approach (after the breaker, before the door is pulled down):
##   reveal (camera held, about 3 s): two blows on the door, silence, and ONE long tentacle is through the gap and at
##     his face; it hangs there, then slams down where he stood
##   escape: control comes back, THEN a 10 s countdown: pull the loading door down (the existing handle)
##   success: the tentacle is forced back out, the door shuts, one heavy impact, silence, "Holy shit..."
##   failure: it takes his leg - first person: look down, fall, dragged across the floor to the gap, black, YOU DIED
##     -> RETRY (the save made when the encounter started: the door open, the tentacle hidden, the timer reset)
## Flag p4_garage_done once survived (never replays).

const ROOT := Vector3(20.3, 0.35, 15.9)              # market frame: just outside the roll-up door's plane (x 20.05)
const GAP_LOOK := Vector3(19.6, 0.45, 15.9)
const ESCAPE_S := 10.0

var p4: Node
var world: Node
var player: Node3D
var running := false
var closing := false
var time_left := 0.0
var report := {}


func setup(phase4: Node) -> void:
	p4 = phase4
	world = p4.world
	player = p4.player



## Checked every 0.2 s (not an area's body_entered: the breaker panel stands inside the loading bay, so the player is
## already in there when the breaker comes on and would never "enter"): towards the door, past the breaker.
var _tick := 0.0
func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or running or player == null:
		return
	_tick = 0.2
	var l: Vector3 = p4.market.to_local(player.global_position)
	if l.x > 17.2 and l.x < 20.0 and absf(l.z - 15.9) < 1.8 and player.get("controls_enabled") \
			and world.get("_world_live") == true and Game.has_flag("p4_flashlight"):
		_on_enter()                                  # (never while a load / retry is still restoring the world)


func _on_enter() -> void:
	if running or Game.has_flag("p4_garage_done") or Game.has_flag("p4_loading_down") or not Game.has_flag("p4_started"):
		return
	running = true
	world.save()                                       # the checkpoint: RETRY comes back to here
	var back: Vector3 = p4.ml(Vector3(15.6, 0.0, 15.9))
	back.y = player.global_position.y
	Game.player_state["pos"] = [back.x, back.y, back.z]   # ...a step back from the door, outside the trigger
	Game.save_game()
	await _reveal()
	await _escape()


# ------------------------------------------------------------------ reveal
## About three seconds: something wet drags along the door, a blow, a second one that buckles it, nothing - and it is through the gap and at his face before he can move. It hangs there,
## tasting; it slams down where he stood; the control is back while it is still dragging itself round for the next one.
func _reveal() -> void:
	player.set("velocity", Vector3.ZERO)
	var src: Camera3D = player.get("camera")
	var cam := Camera3D.new()
	cam.name = "GarageCam"
	world.add_child(cam)
	cam.global_transform = src.global_transform
	cam.fov = src.fov
	cam.current = true
	p4._hold_cam(cam)
	p4._play("slither", p4.ml(GAP_LOOK), 2.0)
	_spawn_trio()                                         # (outside, in the dark: loaded and warm before it moves)
	await p4._fp_face(cam, p4.ml(GAP_LOOK + Vector3(0, 0.4, 0)), 0.3)
	for k in 2:
		_door_jolt(0.05 + 0.05 * k)
		p4._play("impact", p4.ml(Vector3(20.1, 0.9, 15.9)), 3.0 + 3.0 * k)
		world._shake(cam, 0.18, 0.02 + 0.025 * k)
		await get_tree().create_timer(0.3, false).timeout
	await get_tree().create_timer(0.38, false).timeout           # nothing
	# it is through, and at his face; he is thrown back
	var eye: Vector3 = p4.market.to_local(cam.global_position)
	var back := Vector3(minf(eye.x, 17.35), eye.y, clampf(eye.z, 15.2, 16.6))
	_limb.wrap = 0.0
	beat_log.append("A:push")
	report["burst_from_m"] = 20.05 - eye.x
	var face := back + Vector3(0.62, -0.16, 0.0)
	Sfx.jumpscare("skitter")
	Sfx.bank_at("te_strike", p4.ml(face), 5.0, 8.0)
	_limb.position.y = 0.0
	_go(face, 0.2, _slack(face, 0.45), Vector3(-1, 0.05, 0), Tween.TRANS_QUART, Tween.EASE_OUT)
	_limb.hook = -0.4
	var away := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	away.tween_property(cam, "global_position", p4.ml(back), 0.26)
	await _watch(cam, 0.26, 30.0)
	world._shake(cam, 0.35, 0.05)
	report["face_gap_m"] = _limb.tip().distance_to(p4.market.to_local(cam.global_position))
	# it hangs there, feeling for him
	Sfx.bank_at("te_wet", p4.ml(face), 3.0, 8.0)
	_limb.writhe = 0.5                                # (the tip in the pallets beside him otherwise, now and then)
	create_tween().tween_property(_limb, "hook", 0.75, 0.5).set_trans(Tween.TRANS_SINE)
	_go(face + Vector3(0.12, 0.2, clampf(15.75 - face.z, -0.3, 0.3)), 0.55, _slack(face, 0.5), Vector3(-1, -0.25, 0))
	await _watch(cam, 0.55, 9.0)
	# up, and down on the floor in front of his feet
	report["through_gap"] = _through_gap()
	report["clearance_hits"] = _clearance()
	beat_log.append("A:sweep")
	trio["A"]["busy"] = true
	var floor_at := Vector3(back.x + 0.85, 0.17, back.z)
	_go(floor_at + Vector3(0.7, 1.75, 0.0), 0.2, _slack(floor_at + Vector3(0.7, 1.75, 0.0), 0.7), Vector3(-1, 0.1, 0), Tween.TRANS_QUAD, Tween.EASE_OUT)
	await _watch(cam, 0.2, 12.0)
	Sfx.play("hurt", player.global_position, -8.0, 1.4)   # a gasp
	create_tween().tween_property(_limb, "hook", 0.0, 0.08)
	_go(floor_at, 0.1, _slack(floor_at, 0.35), Vector3(-0.6, -0.8, 0), Tween.TRANS_QUAD, Tween.EASE_IN)
	await _watch(cam, 0.1, 14.0)
	Sfx.bank_at("te_ground", p4.ml(floor_at), 4.0, 8.0)
	world._shake(cam, 0.25, 0.06)
	await _watch(cam, 0.22, 8.0)
	report["clearance_hits"] = (report["clearance_hits"] as Array) + _clearance()
	_limb.writhe = 1.0
	report["revealed"] = trio.size() == 1
	# control back (move + look), then the timer
	p4._cam_held = null
	var at: Vector3 = p4.ml(back)
	player.global_position = Vector3(at.x, player.global_position.y, at.z)
	var fwd := -cam.global_basis.z
	player.call("set_yaw_pitch", atan2(-fwd.x, -fwd.z), clampf(asin(clampf(fwd.y, -1.0, 1.0)), -0.6, 0.6))
	cam.queue_free()
	src.current = true
	player.set("controls_enabled", true)
	player.set("look_enabled", true)
	trio["A"]["busy"] = false


## The roll-up door jumps in its rails.
func _door_jolt(by: float) -> void:
	var ld: Node3D = p4.its.get("loading_door")
	if ld == null:
		return
	if not ld.has_meta("garage_rest"):
		ld.set_meta("garage_rest", ld.transform)
	var t0: Transform3D = ld.get_meta("garage_rest")
	var tr := create_tween()
	for k in 4:
		tr.tween_property(ld, "transform", Transform3D(t0.basis, t0.origin + Vector3(0, by * (1 - 2 * (k % 2)) / (1.0 + k), 0)), 0.04)
	tr.tween_property(ld, "transform", t0, 0.04)


## The view stays on the head of it for `secs`.
func _watch(cam: Camera3D, secs: float, rate: float) -> void:
	var t := 0.0
	while t < secs and is_instance_valid(cam) and is_instance_valid(_limb):
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var at: Vector3 = p4.ml(_limb.tip().lerp(_limb.gate, 0.12))
		if cam.global_position.distance_to(at) > 0.2:
			var want := Transform3D(Basis(), cam.global_position).looking_at(at, Vector3.UP).basis.get_rotation_quaternion()
			cam.global_basis = Basis(cam.global_basis.get_rotation_quaternion().slerp(want, 1.0 - exp(-rate * dt)))


# ------------------------------------------------------------------ 10 s escape
func _escape() -> void:
	report["control_before_timer"] = player.get("controls_enabled") and player.get("look_enabled")
	time_left = ESCAPE_S
	var hud: Node = world.get("hud")
	hud.title_card("CLOSE THE GARAGE DOOR — NOW!", 1.4)
	p4._music("chase", -14.0)
	var mp: AudioStreamPlayer = p4._music_player
	while time_left > 0.0 and not closing:
		var dt := get_process_delta_time()
		time_left -= dt
		hud.set_hint("CLOSE THE GARAGE DOOR — NOW!   %.1f" % maxf(time_left, 0.0))
		if mp:
			mp.volume_db = lerpf(-14.0, -1.0, 1.0 - time_left / ESCAPE_S)      # it builds as time runs out
		_trio_tick(dt)
		await Game.clock.frame
	hud.set_hint("")
	report["time_left"] = time_left
	if closing:
		await _survived()
	else:
		await _taken()


## ONE long limb (game/enemies/tentacle_limb.gd: the Meshy tentacle, uncoiled, moved as a whole: it rears, whips, slams, feels about; the stiff rod that swung round on its root is gone).
## Its root is outside in the dark; it comes in UNDER the door. It strikes where the player was a moment ago and always falls short: the danger is the clock.
var trio := {}                                         ## "A" -> {node, root, busy}
var _limb: Node3D
var _tw: Tween
var beat_log: Array = []                               ## (tests) the beats in the order they started
var _beat_t := 0.0
var _beat_next := 0


func _door_span() -> Vector2:
	var ld: Node3D = p4.its.get("loading_door")
	if ld:
		var b: AABB = (p4.market.global_transform.affine_inverse() * ld.global_transform) * Interactable.aabb_of(ld)
		if b.size.z > 1.0:
			return Vector2(b.position.z, b.end.z)
	return Vector2(ROOT.z - 1.4, ROOT.z + 1.4)


## The real gap under the roll-up door right now (market frame): the door's lowest edge above the floor.
func _gap_top() -> float:
	var ld: Node3D = p4.its.get("loading_door")
	if ld:
		var b: AABB = (p4.market.global_transform.affine_inverse() * ld.global_transform) * Interactable.aabb_of(ld)
		if b.size.y > 0.5:
			return clampf(b.position.y, 0.25, 1.2)
	return 0.5


func _spawn_trio() -> void:
	var span := _door_span()
	var zc := (span.x + span.y) * 0.5
	report["door_span"] = span
	var gap_top := _gap_top()
	report["gap_top"] = gap_top
	_limb = (load(LIMB) as GDScript).new() as Node3D
	_limb.name = "P4_GarageTentacle_A"
	_limb.size = clampf(gap_top * 0.78, 0.3, 0.62)               # (the thick root stays outside: what lies under the door is as thick as the gap lets it be)
	_limb.gap_top = gap_top
	_limb.floor_y = 0.05
	_limb.gate = Vector3(19.75, gap_top * 0.45, zc)
	_limb.head = Vector3(19.5, 0.25, zc)
	_limb.feed = 0.05
	p4.market.add_child(_limb)
	_limb.position.y = -OUT_OF_SIGHT                             # (under the floor until it strikes: its tip lay in the gap from the first moment, in plain view)
	trio["A"] = {"node": _limb, "root": Vector3(_limb.gate.x + _limb.length() - _max_feed(), 0.3, zc), "busy": false}
	report["tentacles"] = trio.size()


const OUT_OF_SIGHT := 7.0
const LIMB := "res://game/enemies/tentacle_limb.gd"


func _max_feed() -> float:
	return _limb.length() - 0.9


## How much of it to feed in for the head to be at `at` with `spare` metres to rear up with.
func _slack(at: Vector3, spare: float) -> float:
	return minf(_limb.gate.distance_to(at) * 1.04 + spare, _max_feed())


## The head goes to `at` in `secs`, the limb feeding in or out as it does.
func _go(at: Vector3, secs: float, feed: float, point: Vector3, trans := Tween.TRANS_SINE, ease_t := Tween.EASE_IN_OUT) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel(true).set_trans(trans).set_ease(ease_t)
	_tw.tween_property(_limb, "head", at, secs)
	_tw.tween_property(_limb, "feed", feed, secs)
	_tw.tween_property(_limb, "point", point.normalized(), secs)


## Never into the player: 0.75 m short of them, inside the width of the bay in front of the door.
func _short_of(at: Vector3, by := 0.75) -> Vector3:
	var l: Vector3 = p4.market.to_local(player.global_position)
	var d := (at - l) * Vector3(1, 0, 1)
	if d.length() < by:
		d = d.normalized() if d.length() > 0.05 else Vector3(1, 0, 0)
		at = Vector3(l.x, at.y, l.z) + d * by
	var span: Vector2 = report.get("door_span", Vector2(14.5, 17.3))
	return Vector3(clampf(at.x, 16.0, 19.4), at.y, clampf(at.z, span.x + 0.3, span.y - 0.3))


func _pause(secs: float) -> void:
	await get_tree().create_timer(maxf(secs, 0.01), false).timeout


func _beat(k: String, what: String, pace := 1.0) -> void:
	if not trio.has(k) or trio[k]["busy"] or not is_instance_valid(_limb):
		return
	trio[k]["busy"] = true
	beat_log.append("%s:%s" % [k, what])
	var l: Vector3 = p4.market.to_local(player.global_position)
	var zc: float = _limb.gate.z
	match what:
		"reach":                                          # it rears over them, a breath, and comes down
			var up := _short_of(l + Vector3(1.2, 0, 0)) + Vector3(0.25, 1.9, 0)
			_limb.hook = 0.9
			Sfx.bank_at("te_wet", p4.ml(up), 0.0, 8.0)
			_go(up, 0.3 * pace, _slack(up, 0.75), Vector3(-1, 0.1, 0), Tween.TRANS_QUAD, Tween.EASE_OUT)
			await _pause(0.42 * pace)
			await _slam(_short_of(p4.market.to_local(player.global_position)))
			await _pause(0.16 * pace)
		"sweep", "sweep_back":                            # low, right across the bay
			var s := 1.0 if what == "sweep" else -1.0
			var x := _short_of(l + Vector3(0.9, 0, 0)).x
			var from := _short_of(Vector3(x, 0.35, zc - 1.3 * s))
			_limb.hook = 0.25
			_go(from, 0.2 * pace, _slack(from, 0.6), Vector3(-0.8, 0, -s), Tween.TRANS_QUAD, Tween.EASE_OUT)
			await _pause(0.24 * pace)
			if not is_instance_valid(_limb):
				return
			var to := _short_of(Vector3(x, 0.22, zc + 1.3 * s))
			Sfx.bank_at("te_strike", p4.ml(to), 2.0, 8.0)
			_go(to, 0.2 * pace, _slack(to, 0.5), Vector3(-0.3, 0, s), Tween.TRANS_QUART)
			await _pause(0.24 * pace)
		"lash":                                           # at head height, a crack of a whip
			var a := _short_of(Vector3(l.x + 1.3, 0, zc + 1.0)) + Vector3(0, 1.7, 0)
			var b := _short_of(Vector3(l.x + 0.8, 0, zc - 0.9)) + Vector3(0, 1.25, 0)
			_limb.hook = -0.3
			_go(a, 0.18 * pace, _slack(a, 0.8), Vector3(-0.4, 0.1, 1), Tween.TRANS_QUAD, Tween.EASE_OUT)
			await _pause(0.2 * pace)
			if not is_instance_valid(_limb):
				return
			Sfx.bank_at("te_strike", p4.ml(b), 3.0, 8.0)
			_go(b, 0.13, _slack(b, 0.4), Vector3(-0.7, -0.1, -1), Tween.TRANS_QUART)
			await _pause(0.2 * pace)
		"retract":                                        # torn back out under the edge
			_limb.writhe = 2.2
			Sfx.bank_at("te_strike", p4.ml(_limb.gate), 3.0, 8.0)
			_go(_limb.gate + Vector3(-0.1, 0, 0), 0.38, 0.05, Vector3(-1, 0, 0), Tween.TRANS_QUAD, Tween.EASE_IN)
			await _pause(0.4)
	if trio.has(k) and is_instance_valid(_limb):
		trio[k]["busy"] = false
		if what != "retract" and not closing:              # it never rests: it hangs in the middle, squirming, turned to them
			var idle := _short_of(Vector3(l.x + 1.1, 0, lerpf(zc, l.z, 0.5))) + Vector3(0, 0.95, 0)
			_limb.hook = 0.7
			_go(idle, 0.3 * pace, _slack(idle, 0.8), Vector3(-1, -0.2, 0))


func _slam(at: Vector3) -> void:
	if not is_instance_valid(_limb):
		return
	at.y = 0.17
	create_tween().tween_property(_limb, "hook", 0.0, 0.08)
	Sfx.bank_at("te_strike", p4.ml(at), 2.0, 8.0)
	_go(at, 0.1, _slack(at, 0.35), Vector3(-0.5, -0.9, 0), Tween.TRANS_QUAD, Tween.EASE_IN)
	await _pause(0.1)
	Sfx.bank_at("te_ground", p4.ml(at), 3.0, 8.0)
	var cam: Camera3D = player.get("camera")
	var d: float = player.global_position.distance_to(p4.ml(at))
	if cam != null and d < 3.0:
		player.set("_kick", Vector2(-0.05, 0.02) * (3.0 - d) / 3.0)     # the floor jumps under him


## During the 10 s: one blow after the other, closer together as time runs out.
func _trio_tick(dt: float) -> void:
	if trio.is_empty() or trio["A"]["busy"]:
		return
	_beat_t -= dt
	if _beat_t > 0.0:
		return
	var k := 1.0 - clampf(time_left / ESCAPE_S, 0.0, 1.0)
	_beat_t = lerpf(0.42, 0.1, k)
	_limb.writhe = lerpf(1.0, 1.7, k)
	var order := ["sweep_back", "reach", "lash", "sweep", "reach"]
	var step: String = order[_beat_next % order.size()]
	_beat_next += 1
	_beat("A", step, lerpf(1.0, 0.7, k))


## Every part crossing the door's plane is below the door's bottom edge, its thickness included: it comes in UNDER the door. The worst clearance of the skin (m, > 0 = under).
func _through_gap() -> float:
	var top := _gap_top()
	var worst := 99.0
	for i in _limb.points.size():
		var l: Vector3 = _limb.points[i]
		if l.x > 19.85 and l.x < 20.25:
			worst = minf(worst, top - l.y - _limb.radius_at(i * _limb.length() / (_limb.points.size() - 1)) * 0.9)
	return worst


func _free_trio() -> void:
	for k in trio:
		var t = trio[k]["node"]
		if is_instance_valid(t):
			t.queue_free()
	trio.clear()


## Solid things the inside parts would pass through right now (bone joints inside the bay vs the world).
func _clearance() -> Array:
	var hits := []
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.07
	q.shape = sph
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	for i in _limb.points.size():
		if _limb.points[i].x > 19.4:
			continue                                       # under / behind the door: not the bay
		q.transform = Transform3D(Basis(), p4.ml(_limb.points[i]))
		for h in space.intersect_shape(q, 4):
			hits.append("%d:%s %s" % [i, String((h["collider"] as Node).name), _limb.points[i].snapped(Vector3.ONE * 0.01)])
	return hits


## Phase 4's loading handle was used: the door comes down.
func on_close_started() -> void:
	if running and time_left > 0.0:
		closing = true


func _survived() -> void:
	for k in trio:                                     # forced back out under the closing door
		trio[k]["busy"] = false
		_beat(k, "retract")
	report["retracted"] = true
	while not Game.has_flag("p4_loading_down"):
		await Game.clock.frame
	p4._play("impact", p4.ml(Vector3(20.1, 0.9, 15.9)), 6.0)   # one heavy hit on the shut door
	world._shake(player.get("camera"), 0.3, 0.04)
	p4._music_stop(0.15)
	_free_trio()
	report["cleaned_up"] = true
	await get_tree().create_timer(1.4, false).timeout         # silence
	Dialogue.say("p4_garage_safe", false, true)
	Sfx.start_ambience()
	Game.set_flag("p4_garage_done")
	report["survived"] = true
	running = false


## From the player toward the gap, flat (market frame).
func out_l() -> Vector3:
	return ((_limb.gate - p4.market.to_local(player.global_position)) * Vector3(1, 0, 1)).normalized()


# ------------------------------------------------------------------ failure: dragged out
func _taken() -> void:
	report["taken"] = true
	var src: Camera3D = player.get("camera")
	var cam := Camera3D.new()
	cam.name = "GarageDeathCam"
	world.add_child(cam)
	cam.global_transform = src.global_transform
	cam.fov = src.fov
	cam.current = true
	p4._hold_cam(cam)
	var feet := player.global_position
	var out_dir: Vector3 = (p4.ml(ROOT) - feet) * Vector3(1, 0, 1)
	out_dir = out_dir.normalized()
	# it goes for his leg and winds round it
	trio["A"]["busy"] = true
	_limb.writhe = 0.8
	_limb.hook = 0.0
	var ankle: Vector3 = p4.market.to_local(feet) + out_l() * 0.12
	ankle.y = 0.16
	_limb.wrap_at = ankle
	_go(ankle, 0.13, minf(_limb.gate.distance_to(ankle) * 1.08 + 1.3, _limb.length() - 0.6), Vector3(-1, -0.1, 0), Tween.TRANS_QUART)
	Sfx.bank_at("te_strike", feet, 4.0, 8.0)
	var wind := create_tween()
	wind.tween_property(_limb, "wrap", 1.0, 0.32).set_delay(0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play("hurt", feet, -2.0, 0.7)
	await p4._fp_face(cam, feet + Vector3(0, 0.1, 0) - out_dir * 0.15, 0.3)   # looks down: it has his leg
	await get_tree().create_timer(0.3, false).timeout
	# he falls
	var tf := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tf.tween_property(cam, "global_position", feet + Vector3(0, 0.32, 0) - out_dir * 0.2, 0.35)
	tf.parallel().tween_property(cam, "rotation:z", deg_to_rad(22.0), 0.35)
	await tf.finished
	world._shake(cam, 0.25, 0.06)
	p4._play("impact", feet, -4.0)
	# dragged across the floor, out under the door
	var gap: Vector3 = p4.ml(Vector3(20.6, 0.32, 15.9))
	var start := cam.global_position
	var t := 0.0
	var dur := 1.7
	while t < dur:
		t += get_process_delta_time()
		var k := clampf(t / dur, 0.0, 1.0)
		cam.global_position = start.lerp(gap, k * k) + Vector3(randf_range(-0.02, 0.02), randf_range(-0.015, 0.015), 0)
		var back := Transform3D(Basis(), cam.global_position).looking_at(cam.global_position - out_dir * 2.0 + Vector3(0, 0.6, 0), Vector3.UP).basis
		cam.global_basis = Basis(cam.global_basis.get_rotation_quaternion().slerp(back.get_rotation_quaternion(), minf(get_process_delta_time() * 4.0, 1.0)))
		if is_instance_valid(_limb):                                             # it keeps hold, pulling him to the gap
			var foot: Vector3 = p4.market.to_local(cam.global_position) + out_l() * 0.55
			foot.y = 0.16
			_limb.wrap_at = foot
			_limb.head = foot
			_limb.feed = minf(_limb.gate.distance_to(foot) * 1.03 + 1.2, _limb.length() - 0.6)
		await Game.clock.frame
	p4._play("slither", gap, 6.0)
	var hud: Node = world.get("hud")
	await hud.fade_to(1.0, 0.25)                        # into the dark
	p4._music_stop(0.1)
	report["dragged_out"] = true
	var panel := VeilChoicePanel.new()
	panel.name = "DeathPanel"
	world.add_child(panel)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var i: int = await panel.ask("YOU DIED", ["RETRY", "MAIN MENU"])
	# leave nothing running into the reload: the held camera, the creature, the music, any pause
	p4._cam_held = null
	_free_trio()
	p4._music_stop(0.0)
	running = false
	get_tree().paused = false
	if i == 0:
		# the checkpoint saved when the encounter began (a step back from the door); reloaded on the next frame,
		# outside this button's signal
		(func(): VeilDeathSequence.retry()).call_deferred()
	else:
		world.call("_to_menu")
