extends Node
## A scripted run along a SET PATH, driven by click mashing (review note #120). The player runs the path with a click-struggle bar: the more they click, the further along they get, while chasers
## (skitters, a hound...) run the same path from behind at a fixed pace. Bar full = the end of the path. Caught up (or out of time) = caught: the caller plays whatever follows.
## The caller gives the points; `prepare` looks at the real walls between them (owner's note of 2026-12-25: the player ran through them): a stretch with something in it goes round it, a low thing across the way is
## jumped, and up to three more low things lie across the street. HURDLES: [SPACE] while clicking, from JUMP_FROM metres before it; missed = a stumble: slower for a moment, a bruise, and what is behind gains.
## Whoever runs along, and whatever chases, keeps to the line where there is a wall beside it.
## run() leaves the player's physics OFF and controls OFF: the caller turns them back on.

var world: Node
var player: Node3D
const JUMP_FROM := 4.6                       ## metres before a hurdle from which [SPACE] counts
const JUMP_HIGH := 0.78
const APART := 14.0                           ## metres between two hurdles: a stumble over one is long over at the next
const LOW := 1.0                             ## what is lower than this can be jumped
const HURDLES := [["res://THE_VEIL_ASSETS_V2/02_Town/Street_Props/SP_RoadBarrier.glb", 0.0, 0.0], ["res://THE_VEIL_ASSETS_V2/02_Town/Street_Props/SP_TrashBin_Public.glb", 90.0, 0.0], ["res://THE_VEIL_ASSETS_V2/02_Town/Street_Props/SP_Bench_Wood.glb", 0.0, 0.0]]
static var auto := ""                        ## (tests) "good" jumps everything, "bad" nothing
var report := {"legs": 0, "rerouted": 0, "natural": 0, "set": 0, "jumped": 0, "tripped": 0, "through": 0}
var hurdles: Array = []                      ## [{"p": where, "u": along the path, "n": the thing or null, "state": 0 to come, 1 in the air, 2 over it, 3 hit}]
var _planned := {}
var _air := -1.0                             ## how far along the present jump is (0..1), -1: on the ground
var _air_from := 0.0
var _air_to := 0.0
var _slow := 0.0
var _dip := 0.0
var _sheet: Control
var _next: Dictionary = {}
var _u := 0.0
var _path: Array = []
var _cum: Array = []
var _over := false
var _won := false


func _build(pts: Array) -> void:
	_path = pts
	_cum = [0.0]
	for i in range(1, pts.size()):
		_cum.append(float(_cum[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))


## [position, direction] at distance u along the path (before the start / past the end it continues straight).
func _at(u: float) -> Array:
	var n := _path.size()
	if u <= 0.0:
		var d0: Vector3 = ((_path[1] as Vector3) - (_path[0] as Vector3)).normalized()
		return [(_path[0] as Vector3) + d0 * u, d0]
	if u >= float(_cum[n - 1]):
		var d1: Vector3 = ((_path[n - 1] as Vector3) - (_path[n - 2] as Vector3)).normalized()
		return [(_path[n - 1] as Vector3) + d1 * (u - float(_cum[n - 1])), d1]
	for i in range(1, n):
		if u <= float(_cum[i]):
			var a: Vector3 = _path[i - 1]
			var b: Vector3 = _path[i]
			var seg := float(_cum[i]) - float(_cum[i - 1])
			var k := (u - float(_cum[i - 1])) / maxf(seg, 0.001)
			return [a.lerp(b, k), (b - a).normalized()]
	return [_path[n - 1], Vector3.FORWARD]


## `sound`: what is behind the player (a Hound's growl by default; "ss_hold": spiders).
func _go(sg: Node, title: String, hint: String, seconds: float, per_click: float, sound: String) -> void:
	_won = await sg.rescue(title, hint, seconds, sound, per_click)
	_over = true


# ------------------------------------------------------------------ the way
## Is there something solid at `p` (a point on the ground) that a person would run into? 0 no, 1 only low (it can be jumped), 2 a wall.
func _solid(p: Vector3, r := 0.26) -> int:
	var sp: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var sph := SphereShape3D.new()
	sph.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sph
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	for h in [LOW + r + 0.05, 1.7]:
		q.transform = Transform3D(Basis(), p + Vector3(0, h, 0))
		if not sp.intersect_shape(q, 1).is_empty():
			return 2
	q.transform = Transform3D(Basis(), p + Vector3(0, r + 0.22, 0))
	return 1 if not sp.intersect_shape(q, 1).is_empty() else 0


## The stretch from a to b: {"ok", "low": [middles of what can be jumped]}
func _look(a: Vector3, b: Vector3) -> Dictionary:
	var n := maxi(int(a.distance_to(b) / 0.25), 1)
	var low: Array = []
	var since := -1
	for i in n + 1:
		var s := _solid(a.lerp(b, float(i) / n))
		if s == 2:
			return {"ok": false, "low": []}
		if s == 1:
			if since < 0:
				since = i
			if (i - since) * 0.25 > 1.3:                       # too deep to jump over
				return {"ok": false, "low": []}
		if since >= 0 and (s == 0 or i == n):
			low.append(a.lerp(b, float(since + i - 1) * 0.5 / n))
			since = -1
	return {"ok": true, "low": low}


## The way made good. `cap_index`: of pts; from there on (the door and what is behind it) nothing is changed. Can be called before run(), while the player looks the other way: the things in the road then lie there
## before they are seen. o: "hurdles" = how many may be put there (3), "from": metres before the first (10).
func prepare(w: Node, pts: Array, cap_index := -1, o := {}) -> void:
	world = w
	player = w.player
	var last := cap_index if cap_index >= 0 else pts.size() - 1
	var out: Array = [pts[0]]
	var low: Array = []
	var cap := last
	for i in range(1, pts.size()):
		var a: Vector3 = out[-1]
		var b: Vector3 = pts[i]
		if i > last or a.distance_to(b) < 0.3:
			out.append(b)
			if i == last:
				cap = out.size() - 1
			continue
		report["legs"] += 1
		var l := _look(a, b)
		var way: Array = [b]
		if not l["ok"]:
			way = _round(a, b)
			report["rerouted"] += 1
		for p in way:
			var l2 := _look(out[-1], p)
			if not l2["ok"]:
				report["through"] += 1
			low.append_array(l2["low"])
			out.append(p)
		if i == last:
			cap = out.size() - 1
	_build(out)
	hurdles = []
	for p in low:
		var u := _along(p)
		if u > 2.0 and hurdles.all(func(h): return absf(h["u"] - u) > 2.5):
			hurdles.append({"p": p, "u": u, "n": null, "state": 0})
			report["natural"] += 1
	_set_up(float(_cum[cap]), int(o.get("hurdles", 3)), float(o.get("from", 10.0)))
	hurdles.sort_custom(func(x, y): return x["u"] < y["u"])
	_planned = {"pts": out, "cap": cap}


## Round what is in the way: the town's own way finding, with the corners cut where that is clear.
func _round(a: Vector3, b: Vector3) -> Array:
	var way: Array = world.npc_route(world, a, b, null, true)
	if way.is_empty():
		return [b]
	var pts: Array = [a]
	for p in way:
		pts.append(Vector3(p.x, lerpf(a.y, b.y, 0.5), p.z))
	pts[-1] = b
	var out: Array = []
	var i := 0
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not _look(pts[i], pts[j])["ok"]:
			j -= 1
		out.append(pts[j])
		i = j
	return out


func _along(p: Vector3) -> float:
	var best := INF
	var u := 0.0
	for i in range(1, _path.size()):
		var c := Geometry3D.get_closest_point_to_segment(p, _path[i - 1], _path[i])
		if c.distance_to(p) < best:
			best = c.distance_to(p)
			u = float(_cum[i - 1]) + c.distance_to(_path[i - 1])
	return u


## What was thrown about in the street: a barrier, a bin on its side, a bench. Only where there is room and it is not seen being put there.
func _set_up(end: float, most: int, first: float) -> void:
	var u := first
	var cam := world.get_viewport().get_camera_3d()
	while u < end - 5.0 and report["set"] < most:
		var pd := _at(u)
		var p: Vector3 = pd[0]
		var room: bool = hurdles.all(func(h): return absf(h["u"] - u) > APART) and absf((_at(u - 3.0)[1] as Vector3).dot(pd[1])) > 0.97 and absf((_at(u + 2.0)[1] as Vector3).dot(pd[1])) > 0.97 and _solid(p, 0.45) == 0
		if not room or (cam != null and cam.is_position_in_frustum(p + Vector3(0, 0.5, 0)) and cam.global_position.distance_to(p) < 34.0):
			u += 1.5
			continue
		var d: Array = HURDLES[int(report["set"]) % HURDLES.size()]
		var n := (load(d[0]) as PackedScene).instantiate() as Node3D
		n.name = "RunHurdle%d" % report["set"]
		for c in n.find_children("*", "CollisionObject3D", true, false):
			(c as CollisionObject3D).collision_layer = 0
		world.add_child(n)
		var across := atan2(pd[1].x, pd[1].z)
		n.global_transform = Transform3D(Basis(Vector3.UP, across) * Basis(Vector3.BACK, deg_to_rad(d[1])), p)
		var box := _box(n)
		if _reach(box, pd[1]) > _reach(box, Vector3(-pd[1].z, 0.0, pd[1].x)):         # its long side lies ACROSS the way, whichever way that runs
			n.global_transform = Transform3D(Basis(Vector3.UP, across + PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(d[1])), p)
			box = _box(n)
		var by: float = player.global_position.y if player.is_on_floor() else p.y
		n.global_position += Vector3(p.x - box.get_center().x, by - box.position.y, p.z - box.get_center().z)
		hurdles.append({"p": p, "u": u, "n": n, "state": 0})
		report["set"] += 1
		u += APART + 1.0


## How far a box goes in the direction `d`.
static func _reach(b: AABB, d: Vector3) -> float:
	return b.size.x * absf(d.x) + b.size.z * absf(d.z)


static func _box(n: Node3D) -> AABB:
	var out := AABB()
	var one := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		out = b if one else out.merge(b)
		one = false
	return out


## They lie there until nobody looks.
func _clear_away() -> void:
	for h in hurdles:
		var n = h["n"]
		if n != null and is_instance_valid(n):
			var t := Timer.new()
			t.wait_time = 1.0
			t.autostart = true
			n.add_child(t)
			t.timeout.connect(func():
				var cam := (n as Node3D).get_viewport().get_camera_3d()
				if cam == null or cam.global_position.distance_to(n.global_position) > 50.0 or not cam.is_position_in_frustum(n.global_position + Vector3(0, 0.4, 0)):
					n.queue_free())


# ------------------------------------------------------------------ the jumps
func _hurdles(u: float, dt: float) -> void:
	_slow = maxf(_slow - dt, 0.0)
	_dip = move_toward(_dip, 0.0, dt * 0.55)
	_next = {}
	for h in hurdles:
		if h["state"] == 0:
			_next = h
			break
	if _air >= 0.0:
		_air = (u - _air_from) / maxf(_air_to - _air_from, 0.1)
		if _air >= 1.0:
			_air = -1.0
			_dip = 0.12
			Sfx.play("footstep", player.global_position, 2.0, 0.8)
	elif not _next.is_empty():
		var far: float = _next["u"] - u
		var press := Input.is_action_just_pressed("jump") if auto == "" else auto == "good" and far < 2.2
		if press and far < JUMP_FROM:
			_next["state"] = 1
			_air = 0.0
			_air_from = u
			_air_to = u + maxf(far * 2.0, 2.6)
			report["jumped"] += 1
			Sfx.bank_at("pl_effort", player.global_position + Vector3(0, 1.4, 0), -4.0, 6.0)
		elif far < 0.35:                                           # into it
			_next["state"] = 3
			report["tripped"] += 1
			_slow = 0.95
			_dip = 0.42
			Sfx.play("impact", player.global_position, 0.0)
			player.hurt_in_scene(5.0, _next["p"])
			world._shake(player.camera, 0.35, 0.05)
			var n = _next["n"]
			if n != null and is_instance_valid(n):
				var tw := (n as Node3D).create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(n, "global_position", n.global_position + _at(u)[1] * 0.9, 0.35)
				tw.tween_property(n, "rotation:y", n.rotation.y + 0.7, 0.35)
	if _sheet != null:
		_sheet.queue_redraw()


func _paint() -> void:
	if _next.is_empty() or _over:
		return
	var far: float = _next["u"] - _u
	if far > 11.0:
		return
	var at := Vector2(_sheet.size.x * 0.5, _sheet.size.y * 0.7)
	VeilMiniUI.key(_sheet, at, "SPACE", far < JUMP_FROM and fmod(far, 0.8) < 0.4)
	VeilMiniUI.badge(_sheet, at + Vector2(0, 40), "JUMP" if far < JUMP_FROM else "...", 110)


## The places beside the line: 1, or 0 where there is a wall.
func _beside(p: Vector3) -> float:
	return 1.0 if not world.has_method("npc_route") or _solid(p, 0.25) == 0 else 0.0


## pts: world points, pts[0] = where the player is now. o: from_dir (where the chasers come from, relative to the player), lead (their head start in metres), chase_speed, spacing,
## seconds, title, hint, cap_index (index into pts of the point the chasers may not pass, e.g. the door line), cap_gap.
## Returns {"won": bool, "caught": bool}.
func run(w: Node, pts: Array, chasers: Array, o := {}) -> Dictionary:
	world = w
	player = w.player
	var lead: float = float(o.get("lead", 34.0))
	var speed: float = float(o.get("chase_speed", 5.0))
	var spacing: float = float(o.get("spacing", 3.0))
	var from_dir: Vector3 = o.get("from_dir", Vector3(-1, 0, 0))
	var full: Array = [(pts[0] as Vector3) + from_dir.normalized() * lead]
	if _planned.is_empty() and w.has_method("npc_route"):
		prepare(w, pts, int(o.get("cap_index", -1)), o)
	if not _planned.is_empty():
		pts = _planned["pts"]
		pts[0] = player.global_position
		if o.has("cap_index"):
			o["cap_index"] = _planned["cap"]
	full.append_array(pts)
	_build(full)
	for h in hurdles:
		h["u"] = _along(h["p"])
	_sheet = VeilMiniUI.sheet(self, _paint)
	var total: float = float(_cum[_cum.size() - 1])
	var cap_u: float = total
	if o.has("cap_index"):
		cap_u = float(_cum[int(o["cap_index"]) + 1]) - float(o.get("cap_gap", 0.8))
	var sg = w.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		w.add_child(sg)
		sg.setup(w)
	var base_y: Array = []
	for c in chasers:
		base_y.append((c as Node3D).global_position.y)
	player.controls_enabled = false
	player.set("auto_input", Vector2.ZERO)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	var music := String(o.get("music", ""))
	if music != "":
		Sfx.play_music(music, true, -4.0, 0.5)                 # frantic chase music for the length of the run
	var allies: Array = o.get("allies", [])                    # [{"anim": NpcAnimator, "side": 1.3}]: they run beside the player at the same speed
	for al in allies:
		al["anim"].free_walk = true
		al["anim"].set_mood("scared")
		al["react_t"] = 0.8
	var v_now := 0.0
	_over = false
	_won = false
	# the player never runs faster than vmax (a hard sprint, not a flight): the bar is sized so that steady clicking (~3 a second) fills it in about the time the run takes at that speed
	var vmax: float = float(o.get("max_speed", 6.5))
	if o.has("min_time"):
		vmax = minf(vmax, (total - lead) / float(o["min_time"]))      # a short path still takes a few seconds
	var t_run: float = (total - lead) / vmax
	var events: Array = o.get("events", [])                       # [{"at": 0..1 of the way, "call": Callable}]: fired once, in passing
	_go(sg, String(o.get("title", "RUN!  CLICK RAPIDLY")) + ("   -   SPACE JUMPS" if not hurdles.is_empty() else ""), String(o.get("hint", "LEFT CLICK, AGAIN AND AGAIN")), t_run * 1.45 + 2.0, 1.0 / (t_run * 3.1), String(o.get("sound", "hs_hold")))
	var u_p := lead
	var wait: float = float(o.get("wait", 0.0))                 # (it is still getting to its feet)
	var t := 0.0
	var caught := false
	while not _over:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var prog: float = sg.rescue_progress()
		var u_target := lead + prog * (total - lead)
		var u_before := u_p
		_u = u_p
		_hurdles(u_p, dt)
		u_p = minf(maxf(u_p, lerpf(u_p, u_target, 1.0 - exp(-5.0 * dt))), u_p + vmax * dt * (0.3 if _slow > 0.0 else 1.0))
		v_now = (u_p - u_before) / maxf(dt, 0.001)
		_run_allies(allies, u_p, v_now, dt, chasers)
		var frac := (u_p - lead) / maxf(total - lead, 0.01)
		for ev in events:
			if not ev.get("fired", false) and frac >= float(ev["at"]):
				ev["fired"] = true
				(ev["call"] as Callable).call()
		_place_player(u_p, t, dt)
		var front := minf(maxf(t - wait, 0.0) * speed, cap_u)
		_run_chasers(chasers, front, spacing, cap_u, base_y, dt)
		if front >= u_p - 1.6 and front < cap_u:
			caught = true
			sg.abort_rescue()
			_over = true
	if _won:
		var front2 := minf(maxf(t - wait, 0.0) * speed, cap_u)
		while u_p < total - 0.15:                       # the bar is full: they make it. What is behind them comes on all the same, and closes up without getting there
			await Game.clock.frame
			var d2 := get_process_delta_time()
			t += d2
			front2 = maxf(front2, minf(minf(front2 + (speed + maxf(u_p - front2 - 7.0, 0.0) * 0.45) * d2, u_p - 4.5), cap_u))
			_run_chasers(chasers, front2, spacing, cap_u, base_y, d2)
			_u = u_p
			_hurdles(u_p, d2)
			u_p = minf(u_p + vmax * d2 * (0.3 if _slow > 0.0 else 1.0), total)
			_place_player(u_p, t, d2)
			_run_allies(allies, u_p, vmax, d2, chasers)
			var frac2 := (u_p - lead) / maxf(total - lead, 0.01)
			for ev in events:
				if not ev.get("fired", false) and frac2 >= float(ev["at"]):
					ev["fired"] = true
					(ev["call"] as Callable).call()
	if is_instance_valid(_sheet):
		_sheet.get_parent().queue_free()
		_sheet = null
	_clear_away()
	for al in allies:
		al["anim"].walk_to([])
		al["anim"].free_walk = false
	if player.get("camera") != null:
		(player.camera as Camera3D).v_offset = 0.0
	if music != "":
		if _won and not caught:
			Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)   # safe: the soundtrack comes back
		else:
			Sfx.stop_music(1.0)
	return {"won": _won and not caught, "caught": caught, "u": u_p}


func _run_chasers(chasers: Array, front: float, spacing: float, cap_u: float, base_y: Array, dt: float) -> void:
	for i in chasers.size():
		var ch := chasers[i] as Node3D
		if not is_instance_valid(ch):
			continue
		var ui := minf(front - i * spacing, cap_u - i * 0.6)
		var pd := _at(ui)
		var side := Vector3(-pd[1].z, 0.0, pd[1].x) * ((i % 3) - 1) * 0.9
		var sk: float = move_toward(float(ch.get_meta("run_side", 1.0)), _beside(pd[0] + side) if side.length() > 0.1 else 1.0, dt * 3.0)
		ch.set_meta("run_side", sk)
		var pp: Vector3 = pd[0] + side * sk
		ch.global_position = Vector3(pp.x, base_y[i] + _leap(ui), pp.z)
		ch.global_rotation.y = atan2(pd[1].x, pd[1].z)


## Whoever else comes to a hurdle goes over it: how high they are at `u`.
func _leap(u: float) -> float:
	for h in hurdles:
		var k: float = (u - float(h["u"])) / 1.5
		if absf(k) < 1.0:
			return (1.0 - k * k) * JUMP_HIGH
	return 0.0


## Each ally keeps a slot beside and just behind the player and runs at the player's own speed (a little more when he has fallen back); now and then he throws a look back at the chasers.
func _run_allies(allies: Array, u: float, v: float, dt: float, _chasers: Array) -> void:
	for al in allies:
		if al.get("dead", false):
			continue
		var anim = al["anim"]
		var pd := _at(u - float(al.get("behind", 1.3)))
		var side := Vector3(-pd[1].z, 0.0, pd[1].x) * float(al.get("side", 0.9))
		al["k"] = move_toward(float(al.get("k", 1.0)), _beside(pd[0] + side), dt * 3.0)      # (no wall beside them: no arm in it either)
		var slot: Vector3 = pd[0] + side * float(al["k"]) + Vector3(0, _leap(u - float(al.get("behind", 1.3))), 0)
		var root := anim.root as Node3D
		# placed exactly on the slot every frame (right behind the player, never lagging, never left outside); the animator is told he is running so the legs and arms go
		anim.walk_speed = maxf(v, 4.5)
		anim.walk_to([slot + (pd[1] as Vector3) * 1.0])
		# at a run, never with a jump: from wherever he was when it began, and round the corners of the path (his slot swings across there)
		var off := root.global_position.distance_to(slot)
		root.global_position = root.global_position.move_toward(slot, (maxf(v, 4.5) * 1.6 + maxf(off - 2.5, 0.0) * 3.0) * dt)
		al["react_t"] = float(al["react_t"]) - dt
		if float(al["react_t"]) <= 0.0:
			al["react_t"] = randf_range(1.0, 1.8)
			anim.react(0.7, 1.0 if float(al.get("side", 0.9)) < 0.0 else -1.0)   # the glance goes back over the shoulder, towards the chasers


func _place_player(u: float, t: float, dt: float) -> void:
	var pd := _at(u)
	var p: Vector3 = pd[0]
	if _air >= 0.0:
		p.y += sin(PI * clampf(_air, 0.0, 1.0)) * JUMP_HIGH
	player.global_position = p
	player.velocity = Vector3.ZERO
	var want := atan2(-pd[1].x, -pd[1].z)
	player.set_yaw_pitch(lerp_angle(player.rotation.y, want, minf(1.0, 6.0 * dt)), lerpf(player.head.rotation.x, 0.0, minf(1.0, 5.0 * dt)))
	if player.get("camera") != null:
		(player.camera as Camera3D).v_offset = (sin(t * 12.5) * 0.05 if _air < 0.0 else 0.0) - _dip
