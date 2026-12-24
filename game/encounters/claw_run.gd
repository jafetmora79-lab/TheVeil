extends Node
## THE VEIL - a sprint under the Grimtalons (Chapter 13, the way home with Noah): the player runs a SET WAY by itself, at the head of the group; the birds stoop on them one after another and the player
## gets out from under the claws: LEFT, RIGHT or DOWN (the walk keys and crouch), named on screen while the bird comes in, with a bar that runs out as it arrives. A miss is a wound and a stumble,
## never the end by itself; no health left is (the world's death scene, RETRY).
## The way is the caller's (clear ground); `events` stop the run for a moment of their own. run() leaves the player's physics and controls OFF: the caller turns them back on.
const KEYS := {"left": ["move_left", "A", "LEFT"], "right": ["move_right", "D", "RIGHT"], "down": ["crouch", "CTRL", "DOWN"]}
const HIT := 15.0
var world: Node
var player: Node3D
var report := {"dives": 0, "dodged": 0, "hits": 0, "max_step": 0.0, "wrong": 0}
var auto := ""                              ## tests: "good" answers every dive, "none" never does
var _pts: Array = []
var _cum: Array = []
var _u := 0.0
var _t := 0.0
var _off := 0.0                             ## to the side of the way (+ = right)
var _dip := 0.0
var _move := ""
var _move_t := 0.0
var _stumble := 0.0
var _dive := {}
var _ui: CanvasLayer
var _key: Label
var _word: Label
var _bar: ColorRect
var _cap: Panel
var _last_kind := ""


func at(u: float) -> Array:
	var n := _pts.size()
	u = clampf(u, 0.0, float(_cum[n - 1]))
	for i in range(1, n):
		if u <= float(_cum[i]) or i == n - 1:
			var a: Vector3 = _pts[i - 1]
			var b: Vector3 = _pts[i]
			return [a.lerp(b, (u - float(_cum[i - 1])) / maxf(float(_cum[i]) - float(_cum[i - 1]), 0.001)), ((b - a) * Vector3(1, 0, 1)).normalized()]
	return [_pts[n - 1], Vector3.FORWARD]


## Corners taken round, so the view turns and never snaps.
func _build(pts: Array) -> void:
	_pts = [pts[0]]
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var a := p.move_toward(pts[i - 1], minf(4.0, p.distance_to(pts[i - 1]) * 0.45))
		var b := p.move_toward(pts[i + 1], minf(4.0, p.distance_to(pts[i + 1]) * 0.45))
		for k in 9:
			_pts.append(a.lerp(p, k / 8.0).lerp(p.lerp(b, k / 8.0), k / 8.0))
	_pts.append(pts[-1])
	_cum = [0.0]
	for i in range(1, _pts.size()):
		_cum.append(float(_cum[i - 1]) + (_pts[i] as Vector3).distance_to(_pts[i - 1]))


func _ground(p: Vector3, fallback: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, fallback + 1.6, p.z), Vector3(p.x, fallback - 2.5, p.z), 1)
	var h: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
	return (h["position"] as Vector3).y if h else fallback


## o: allies [{"anim", "side", "behind"}] (behind < 0: ahead), dives (how many), speed, events [{"at": 0..1, "call": awaitable}], music.
func run(w: Node, pts: Array, o := {}) -> Dictionary:
	world = w
	player = w.player
	_build(pts)
	_build_ui()
	var total: float = _cum[_cum.size() - 1]
	var speed: float = float(o.get("speed", 5.1))
	var dives := int(o.get("dives", 7))
	var allies: Array = o.get("allies", [])
	var events: Array = o.get("events", [])
	player.controls_enabled = false
	player.set("auto_input", Vector2.ZERO)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	if String(o.get("music", "")) != "":
		Sfx.play_music(String(o["music"]), true, -4.0, 0.5)
	for al in allies:
		al["anim"].free_walk = true
		al["anim"].set_mood("scared")
	var v := 2.5
	var next_dive := 0
	while _u < total - 0.05 and player.health > 0.0:
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		_t += dt
		_stumble = maxf(_stumble - dt, 0.0)
		v = move_toward(v, speed * (0.5 if _stumble > 0.0 else 1.0), 7.0 * dt)
		_u = minf(_u + v * dt, total)
		var frac := _u / total
		_along(frac, dt)
		if _dive.is_empty() and next_dive < dives and frac >= 0.05 + 0.86 * next_dive / dives:
			_start_dive(next_dive, v)
			next_dive += 1
		_steer(dt)
		if not _dive.is_empty():
			_dive_tick(dt, v)
		_place(dt)
		_run_allies(allies, v, dt)
		for ev in events:
			if not ev.get("fired", false) and frac >= float(ev["at"]) and _dive.is_empty():
				ev["fired"] = true
				for al in allies:
					al["anim"].walk_to([])
				await (ev["call"] as Callable).call()
				v = 1.5
	if not _dive.is_empty():
		_dive_drop()
		_dive = {}
	_ui.queue_free()
	for al in allies:
		al["anim"].walk_to([])
		al["anim"].free_walk = false
	var cam: Camera3D = player.camera
	cam.v_offset = 0.0
	cam.rotation.z = 0.0
	report["died"] = player.health <= 0.0
	return report


## What attacks can be another thing (street_run.gd): it replaces the next five.
func _along(_frac: float, _dt: float) -> void:
	pass


## The run ends while something is still coming: it gives up.
func _dive_drop() -> void:
	(_dive["bird"] as VeilGrimtalon).retire(-at(_u)[1], 8.0)


## Where the eyes go while it comes.
func _dive_eye() -> Vector3:
	return (_dive["bird"] as Node3D).global_position


# ------------------------------------------------------------------ a bird stoops
func _start_dive(i: int, v: float) -> void:
	var kinds: Array = KEYS.keys().filter(func(k): return k != _last_kind)
	_last_kind = kinds.pick_random()
	# the first is slow, to be understood; the last ones are quick
	var secs := 2.2 if i == 0 else maxf(1.6 - 0.04 * i, 1.35)
	var window := 1.7 if i == 0 else maxf(1.15 - 0.05 * i, 0.85)
	var pd := at(_u + v * secs)
	var side := Vector3(-pd[1].z, 0, pd[1].x)
	# the claws come down on the side that must be left; straight on for DOWN
	var s := {"left": 1.0, "right": -1.0, "down": 0.0}[_last_kind] as float
	var from: Vector3 = pd[0] + pd[1] * 42.0 + side * s * 14.0 + Vector3(0, 20.0, 0)
	var g := VeilGrimtalon.spawn(world, from, atan2(-pd[1].x, -pd[1].z))
	g.scripted()
	g.flap_rate = 3.4
	_dive = {"kind": _last_kind, "bird": g, "from": from, "t": 0.0, "secs": secs, "window": window, "side": s, "done": false, "wrong": false}
	report["dives"] += 1
	Sfx.play("grimtalon", from, 6.0, 0.98)
	_key.text = KEYS[_last_kind][1]
	_word.text = KEYS[_last_kind][2]


func _wound(from: Vector3) -> void:
	report["hits"] += 1
	_stumble = 0.8
	Sfx.play("hurt", player.global_position, 3.0)
	Sfx.bank_at("ss_impact", player.global_position + Vector3(0, 1.5, 0), 2.0)
	_shake(0.5, 0.07)
	player.damage(HIT, from)


## The key on the screen, and what is pressed.
func _ask(left: float) -> void:
	var open: bool = left <= float(_dive["window"]) and left > 0.0 and not _dive["done"] and not _dive["wrong"]
	_cap.get_parent().visible = open
	if open:
		_bar.size.x = 200.0 * clampf(left / float(_dive["window"]), 0.0, 1.0)
		for k in KEYS:
			var pressed: bool = Input.is_action_just_pressed(KEYS[k][0]) or auto == "good" and k == _dive["kind"] and left < float(_dive["window"]) * 0.6
			if not pressed:
				continue
			if k == _dive["kind"]:
				_dive["done"] = true
			else:
				_dive["wrong"] = true
				report["wrong"] += 1
			_move = k
			_move_t = maxf(left + 0.25, 0.55)
			Sfx.play("step", player.global_position, 2.0, 0.8)
			break


func _dive_tick(dt: float, v: float) -> void:
	_dive["t"] += dt
	var t: float = _dive["t"]
	var secs: float = _dive["secs"]
	var left := secs - t
	_ask(left)
	# where it will be: past the head on its own side, or over it
	var g: VeilGrimtalon = _dive["bird"]
	var pd := at(_u + v * maxf(left, 0.0))
	var side := Vector3(-pd[1].z, 0, pd[1].x)
	var goal: Vector3 = pd[0] + side * float(_dive["side"]) * 0.7 + Vector3(0, 2.15, 0)
	var k2 := clampf(t / secs, 0.0, 1.0)
	var e := k2 * k2 * (1.6 - 0.6 * k2)
	var was := g.global_position
	g.global_position = (_dive["from"] as Vector3).lerp(goal, e) - Vector3(0, sin(e * PI) * 2.0, 0)
	if (g.global_position - was).length() > 0.001:
		g._look_along(g.global_position - was, 0.0)
	g.carrying = left < 0.75                                            # the talons come down
	g.pitch_angle = lerpf(-0.4, 0.35, smoothstep(0.6, 1.0, k2))
	if left > 0.0:
		return
	# contact
	var away: Vector3 = at(_u)[1]
	if _dive["done"]:
		report["dodged"] += 1
		Sfx.play("colossus_step", player.global_position + Vector3(0, 2, 0), -4.0, 2.2)
		_shake(0.25, 0.03)
	else:
		_wound(g.global_position)
	g.carrying = false
	g.pitch_angle = 0.3
	g.retire(-away + side * float(_dive["side"]) * 0.4, 9.0)
	_cap.get_parent().visible = false
	_dive = {}


# ------------------------------------------------------------------ the runner
func _steer(dt: float) -> void:
	_move_t -= dt
	if _move_t <= 0.0:
		_move = ""
	var want := {"left": -1.35, "right": 1.35}.get(_move, 0.0) as float
	_off = lerpf(_off, want, 1.0 - exp(-(9.0 if _move != "" else 3.5) * dt))
	_dip = lerpf(_dip, 0.85 if _move == "down" else 0.0, 1.0 - exp(-(12.0 if _move == "down" else 5.0) * dt))


func _place(dt: float) -> void:
	var pd := at(_u)
	var p: Vector3 = pd[0] + Vector3(-pd[1].z, 0, pd[1].x) * _off
	p.y = _ground(p, player.global_position.y)
	p.y = lerpf(player.global_position.y, p.y, minf(1.0, dt * 12.0))
	report["max_step"] = maxf(report["max_step"], p.distance_to(player.global_position))
	player.global_position = p
	player.velocity = Vector3.ZERO
	# eyes on the way; up to the bird while it comes in
	var yaw := atan2(-pd[1].x, -pd[1].z)
	var pitch := 0.0
	if not _dive.is_empty():
		var d: Vector3 = _dive_eye() - player.camera.global_position
		if d.length() > 4.0:
			yaw = lerp_angle(yaw, atan2(-d.x, -d.z), 0.45)
			pitch = clampf(asin(clampf(d.normalized().y, -1.0, 1.0)) * 0.75, -0.1, 0.45)
	player.set_yaw_pitch(lerp_angle(player.rotation.y, yaw, minf(1.0, 5.0 * dt)), lerpf(player.head.rotation.x, pitch, minf(1.0, 5.0 * dt)))
	var cam: Camera3D = player.camera
	cam.v_offset = sin(_t * 12.5) * 0.05 - _dip
	cam.rotation.z = lerpf(cam.rotation.z, -_off * 0.09, minf(1.0, 8.0 * dt))


func _run_allies(allies: Array, v: float, dt: float) -> void:
	for al in allies:
		var anim = al["anim"]
		var n := anim.root as Node3D
		var pd := at(_u - float(al.get("behind", 1.5)))
		var slot: Vector3 = pd[0] + Vector3(-pd[1].z, 0, pd[1].x) * float(al.get("side", 1.0))
		slot.y = _ground(slot, n.global_position.y)
		anim.walk_speed = maxf(v, 4.0)
		var ahead := slot + (pd[1] as Vector3)
		anim.walk_to([n.get_parent_node_3d().to_local(ahead) if n.get_parent_node_3d() else ahead], maxf(v, 4.0))
		var far := n.global_position.distance_to(slot)
		n.global_position = n.global_position.move_toward(slot, (maxf(v, 3.0) * 1.35 + maxf(far - 3.0, 0.0) * 1.2) * dt)


func _shake(seconds: float, amp: float) -> void:
	var cam: Camera3D = player.camera
	var t := 0.0
	while t < seconds and is_instance_valid(cam):
		cam.h_offset = randf_range(-amp, amp)
		await Game.clock.frame
		t += get_process_delta_time()
	if is_instance_valid(cam):
		cam.h_offset = 0.0


# ------------------------------------------------------------------ the key on the screen
func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.add_to_group("veil_overlay")
	_ui.layer = 11
	add_child(_ui)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_top = 260.0
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.visible = false
	c.add_child(v)
	_cap = Panel.new()
	var st := StyleBoxFlat.new()                                   # a key of the keyboard (mini_ui.gd)
	st.bg_color = VeilMiniUI.BONE
	st.border_color = VeilMiniUI.INK
	st.set_border_width_all(4)
	st.border_width_bottom = 12
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 6
	_cap.add_theme_stylebox_override("panel", st)
	_cap.custom_minimum_size = Vector2(120, 72)
	_cap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_cap)
	_key = VeilUI.label("A", 40)
	_key.set_anchors_preset(Control.PRESET_FULL_RECT)
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_key.offset_bottom = -8.0
	_key.add_theme_color_override("font_color", VeilMiniUI.INK)
	_key.add_theme_constant_override("outline_size", 0)
	_cap.add_child(_key)
	_word = VeilUI.label("LEFT", 24)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_word)
	var m := VeilMiniUI.meter_bar(200.0)
	v.add_child(m[0])
	_bar = m[1]
	_bar.size.x = 200.0
