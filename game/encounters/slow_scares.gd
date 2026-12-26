extends Node
## THE VEIL - the slow scares (build 50): the view closes in on something that is far too calm, and then it is on them. The owner liked that shot of the dog with the voice (chapter6.gd::_mimic_shot) and wanted more like it.
##   window(c11)       Chapter 12  the farmhouse's front door has a pane so dirty that one wipes it to look out: what is dark behind it is a Hound's face, breathing on the glass
##   tunnel(c12)       Chapter 13  the lamps and the torch die in the low tunnel; at every flicker it is nearer, and never seen to move
##   night(c8)         Chapter 9   awake on the couch and not able to move; something lets itself down from the ceiling (black at both ends; in the morning its thread still hangs there)
##   mist_tick(c13,..) Chapter 14  whoever came along stands ahead with their back turned, and answers from behind
##   wardrobe(h)       once, on a supply run: somebody is in there already
## Each once a game (flags slow_*), all end in the ordinary struggle (moments.gd::on_you), and the Skitter dies there. Its poses: game/enemies/skitter_pose.gd.      Test: game/tests/slow_scares_test.gd
const HOUND := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const POSE := preload("res://game/enemies/skitter_pose.gd")
const WARDROBE := 0.4                    ## the chance of each wardrobe that is opened (never the very first one)

static var auto := ""                    ## tests: "good" / "lose" on what is worked and clicked here
static var always := false               ## tests: the next wardrobe is the one
var world: Node
var player: Node3D
var hud: Node
var report := {}
var _busy := false
var _nudge := Vector2.ZERO               ## what the mouse asks of eyes that hardly move
var _wiping := false
var _rub := Vector2.ZERO


static func of(w: Node):
	var s = w.get_node_or_null("SlowScares")
	if s == null:
		s = load("res://game/encounters/slow_scares.gd").new()
		s.name = "SlowScares"
		w.add_child(s)
		s.world = w
		s.player = w.player
		s.hud = w.hud
	return s


func busy() -> bool:
	return _busy


func _t(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if _wiping:
			_rub += (e as InputEventMouseMotion).relative
		_nudge += (e as InputEventMouseMotion).relative


# ------------------------------------------------------------------ the shot
## A camera of its own, begun at the player's own eyes.
func _film() -> Camera3D:
	var cam: Camera3D = player.camera
	var f := Camera3D.new()
	f.name = "SlowShot"
	world.add_child(f)
	f.global_transform = cam.global_transform
	f.fov = cam.fov
	f.near = 0.03
	f.far = cam.far
	f.environment = cam.environment
	f.attributes = cam.attributes
	f.make_current()
	hud.film(true)
	return f


func _cut(f: Camera3D) -> void:
	(player.camera as Camera3D).make_current()
	hud.film(false)
	if is_instance_valid(f):
		f.queue_free()


## In from where it is to `to` (a Callable: where the lens is), on `at` (a Callable), crooked by `roll` at the end. Slow at first, slower at the end.
func _close(f: Camera3D, to: Callable, at: Callable, secs: float, fov: float, roll := 0.0, each := Callable()) -> void:
	var from := f.global_position
	var fov0 := f.fov
	var z0 := f.rotation.z
	var look: Vector3 = f.global_position - f.global_basis.z * f.global_position.distance_to(at.call())
	var t := 0.0
	while t < secs and is_instance_valid(f):
		var dt := get_process_delta_time()
		t += dt
		var k := smoothstep(0.0, 1.0, clampf(t / secs, 0.0, 1.0))
		f.global_position = from.lerp(to.call(), k)
		look = look.lerp(at.call(), minf(1.0, dt * 4.0))
		f.look_at(look, Vector3.UP)
		f.rotate_object_local(Vector3.BACK, lerpf(z0, roll, k))
		f.fov = lerpf(fov0, fov, k)
		if each.is_valid():
			each.call(k)
		await Game.clock.frame


func _held(on: bool) -> void:
	_busy = on
	VeilMoments.of(world).hold(on)


func _struggle() -> Node:
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	return sg


func _say(id: String, wait := true) -> void:
	Dialogue.say(id, false, true)
	if not wait:
		return
	await Game.clock.frame
	var t := 0.0
	while Dialogue.is_busy() and t < 14.0:
		await Game.clock.frame
		t += get_process_delta_time()


# ------------------------------------------------------------------ Chapter 12: the pane in the farmhouse's front door
const PANE := Vector3(-1.80, 2.22, 3.46)                  ## its middle (house-local), 0.66 x 0.72 m
const PANE_SIZE := Vector2(0.66, 0.72)
const GRIME := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D wiped : filter_linear, repeat_disable;
uniform sampler2D dirt : source_color, filter_nearest, repeat_enable;
uniform vec2 breath_at = vec2(0.5);
uniform float breath = 0.0;
void fragment() {
	float w = texture(wiped, UV).r;
	vec3 d = texture(dirt, UV * 1.3).rgb;
	float streak = 0.5 + 0.5 * sin(UV.x * 61.0 + UV.y * 23.0 + d.r * 9.0);
	float a = mix(0.975, 0.09 + 0.08 * streak, smoothstep(0.15, 0.75, w + (d.g - 0.4) * 0.35));
	vec3 col = mix(vec3(0.075, 0.066, 0.052), vec3(0.15, 0.13, 0.10), d.r);
	float r = length((UV - breath_at) * vec2(1.0, 0.8));
	float fogged = breath * smoothstep(0.27, 0.05, r + (d.b - 0.5) * 0.06);
	col = mix(col, vec3(0.42, 0.44, 0.45), fogged);
	a = max(a, fogged * 0.62);
	ALBEDO = col;
	ALPHA = a;
}
"""


func window(c11: Node) -> void:
	if Game.has_flag("slow_window"):
		return
	Game.set_flag("slow_window")
	_held(true)
	report["window"] = {}
	var r: Dictionary = report["window"]
	var farm: Node3D = c11.farm
	var pane: Vector3 = c11.fl(PANE)
	var in_dir := farm.global_basis.z.normalized()               # into the house
	var right := in_dir.cross(Vector3.UP).normalized() * -1.0    # the viewer's right, looking out
	var door: Node = c11.its.get("INT_Door_Front")
	if door is Interactable and (door as Interactable).is_open:
		(door as Interactable).set_open(false)
		Sfx.play("door_close", pane, -4.0)
	Sfx.hush(16.0)
	Sfx.bank_at("ev_window", pane - in_dir * 1.0, -6.0, 6.0)       # something brushes along the front of the house
	await _t(0.5)
	await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, c11.fl(Vector3(-1.8, 0.61, 4.42))), pane, 1.9)
	await VeilMoments.of(world).look(pane, 0.5)
	_glass_out(farm, pane)                                          # (its own glass gives way to one that can be wiped, and broken)
	# the pane itself, so dirty that nothing can be made out
	var img := Image.create(66, 72, false, Image.FORMAT_L8)
	var tex := ImageTexture.create_from_image(img)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = GRIME
	mat.shader = sh
	mat.render_priority = 2
	mat.set_shader_parameter("wiped", tex)
	mat.set_shader_parameter("dirt", load("res://THE_VEIL_ASSETS_V2/01_Textures/Architecture/T_Arch_WindowGlassDirty.png"))
	var q := MeshInstance3D.new()
	q.name = "DirtyPane"
	var qm := QuadMesh.new()
	qm.size = PANE_SIZE
	q.mesh = qm
	q.material_override = mat
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(q)
	q.global_transform = Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)), pane + in_dir * 0.015)
	await _say("c11_pane")
	# there already, behind it: up against the door on its hind legs
	var h := (load(VeilMeshyNpcs.monster_scene(HOUND)) as PackedScene).instantiate() as Node3D
	h.name = "PaneHound"
	world.add_child(h)
	if h is CollisionObject3D:
		(h as CollisionObject3D).collision_layer = 0
		(h as CollisionObject3D).collision_mask = 0
	h.set_physics_process(false)
	h.global_position = pane - in_dir * 1.6 - Vector3(0, 1.4, 0)
	h.rotation.y = atan2(in_dir.x, in_dir.z)
	h.set_meta("mist", 0.0)
	VeilCreatureLook.apply_skitter(h, h.global_position.y)
	var m = load("res://game/enemies/mimic_hound.gd").of(world, h)
	m.mode = "leap"
	m.fore = 0.55                                                  # (its paws down against the door, not through it)
	m._stiff = 4.0
	m.jaw = 0.06
	var st := {"on": true, "in": 0.0, "side": 0.05, "shake": 0.0, "lit": 0.0, "breath": 0.0, "through": -9.0}
	_at_the_pane(m, h, pane, in_dir, right, st, mat)
	# wipe it
	var f := _film()
	f.global_transform = (player.camera as Camera3D).global_transform
	_close(f, func(): return pane + in_dir * 0.62, func(): return pane, 1.1, 58.0)
	await _t(0.5)
	r["wiped"] = await _wipe(img, tex)
	# seen now; it does not move, it breathes
	Sfx.hush(7.0)
	_close(f, func(): return pane + in_dir * 0.36 + right * 0.03, func(): return m.face(), 4.2, 46.0, 0.09, func(k): st["lit"] = 0.62 * k)
	VeilSceneGaze.mark(world, "c12_pane_face", pane)
	await _t(2.2)
	r["face_off"] = (m.face() - pane).slide(in_dir).length()
	r["behind"] = -(m.face() - pane).dot(in_dir)
	m.roll = 0.5                                                   # it puts its head on one side, as a dog does that has heard its name
	m._crack(-10.0)
	await _t(1.35)
	r["roll_deg"] = rad_to_deg(absf(m._roll))
	m.jaw = 0.3
	Sfx.bank_at("hound_growl", pane, -4.0, 5.0)
	await _t(0.95)
	# and through it
	_cut(f)
	q.queue_free()
	st["shake"] = 1.0
	VeilCarSounds.play("glass", pane, 6.0)
	Sfx.jumpscare("hound")
	Sfx.play("impact", pane, 6.0)
	Sfx.bank_at("hound_snarl", pane, 5.0, 8.0)
	_shards(pane, in_dir)
	VeilYells.player("fear", -1.0)
	world._shake(player.camera, 0.6, 0.05)
	m._stiff = 24.0
	m.roll = 0.0
	st["lit"] = 1.0
	create_tween().tween_method(func(k: float): st["in"] = k, 0.0, 0.36, 0.09)
	m.fore = 1.45
	VeilSceneGaze.mark(world, "c12_pane_breaks", pane)
	# it has the sleeve
	var sg := _struggle()
	var res := {"over": false, "won": false}
	_pull(sg, res)
	var t := 0.0
	while not res["over"]:
		var dt := get_process_delta_time()
		t += dt
		m.jaw = 0.22 + 0.10 * sin(t * 21.0)
		m.roll = sin(t * 13.0) * 0.4
		player.set_yaw_pitch(lerp_angle(player.rotation.y, atan2(in_dir.x, in_dir.z) + sin(t * 6.1) * 0.05, minf(1.0, dt * 14.0)), sin(t * 9.3) * 0.05 - 0.04)
		if fmod(t, 0.55) < dt:
			Sfx.bank_at("hound_snarl", pane, 0.0, 6.0)
			world._shake(player.camera, 0.2, 0.03)
		if auto == "good":
			sg._prog = minf(sg._prog + dt * 0.4, 1.0)
		await Game.clock.frame
	r["won"] = res["won"]
	if not res["won"]:
		player.hurt_in_scene(20.0, pane)
		player.velocity = Vector3.ZERO
		Sfx.play("hurt", player.global_position, 3.0)
	Sfx.bank_at("hs_pushed", pane, 2.0, 6.0)
	m.jaw = 0.9
	await VeilSceneWalk.lead(world, [c11.fl(Vector3(-1.5, 0.61, 5.9))], pane, 3.4)
	Sfx.bank_at("hound_bite", pane, 2.0, 6.0)
	await _t(0.35)
	# out again, and gone from the hole: it goes round the house
	var out := create_tween()
	out.tween_method(func(k: float): st["in"] = k, 0.36, -1.1, 0.32)
	Sfx.bank_at("wk_scrape", pane - in_dir * 0.4, 0.0, 6.0)
	await _t(0.34)
	r["through"] = st["through"]
	r["before"] = st["before"]
	r["what"] = [st.get("before_what"), st.get("through_what")]
	st["on"] = false
	h.queue_free()                                                  # (below the pane and behind the door by now)
	r["out"] = true
	_held(false)


func _pull(sg: Node, res: Dictionary) -> void:
	res["won"] = await sg.rescue("IT HAS YOUR SLEEVE!", "LEFT CLICK TO TEAR LOOSE", 5.0, "hs_hold", 0.095)
	res["over"] = true


## Keeps the face in the pane ("in": metres through it, below zero: away and down) and its breath on the glass.
func _at_the_pane(m: Node, h: Node3D, pane: Vector3, in_dir: Vector3, right: Vector3, st: Dictionary, mat: ShaderMaterial) -> void:
	var t := 0.0
	while st["on"] and is_instance_valid(h) and is_instance_valid(m):
		var dt := get_process_delta_time()
		t += dt
		m.pitch = -0.92 + 0.10 * float(st["in"])
		m.look_dir = in_dir + Vector3(0, -0.04, 0)
		var tip := -INF
		for b in ["head", "head_01", "jaw"]:
			tip = maxf(tip, (m.bone(b) - pane).dot(in_dir))
		var want: float = -0.13 + float(st["in"])
		var fc: Vector3 = m.face() - pane
		var by: Vector3 = in_dir * (want - tip)
		by += right * (float(st["side"]) - 0.05 - fc.dot(right)) + Vector3.UP * (sin(t * 1.9) * 0.006 - fc.y - maxf(0.0, -float(st["in"])) * 1.1)
		if st["shake"] > 0.0 and float(st["in"]) > 0.0:
			by += right * sin(t * 17.0) * 0.05 + Vector3.UP * sin(t * 23.0) * 0.03
		h.global_position += by
		if float(st["in"]) >= 0.0 and t > 0.4:                            # (tests: what else of it comes through the door)
			var ph := "through" if float(st["in"]) > 0.01 else "before"
			for i in m.sk.get_bone_count():
				var bn: String = m.sk.get_bone_name(i)
				if not (bn.contains("head") or bn.contains("neck") or bn.contains("jaw") or bn.contains("ear") or bn.contains("tongue")):
					var z: float = (m.bone(bn) - pane).dot(in_dir)
					if z > float(st.get(ph, -9.0)):
						st[ph] = z
						st[ph + "_what"] = bn
		var br := pow(maxf(0.0, sin(t * 1.9)), 2.0)
		mat.set_shader_parameter("breath", br * 0.9)
		mat.set_shader_parameter("breath_at", Vector2(0.5, 0.58))
		if br > 0.3 and float(st["breath"]) <= 0.3:
			Sfx.bank_at("hound_sniff", pane, -12.0, 3.0)
		st["breath"] = br
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			VeilCreatureLook.close_up(h, cam.global_position, float(st["lit"]))
		await Game.clock.frame


## The palm goes where the mouse goes; done when enough of the middle can be seen through.
func _wipe(img: Image, tex: ImageTexture) -> float:
	var at := Vector2(0.72, 0.30)
	var share := 0.0
	var t := 0.0
	var squeak := 0.0
	_wiping = true
	_rub = Vector2.ZERO
	hud.at_work(true)
	var sheet := VeilMiniUI.sheet(self, func(): pass)
	sheet.draw.connect(func(): VeilMiniUI.foot(sheet, {"title": "THE GLASS IS FILTHY", "bars": [[share, VeilMiniUI.BRASS]], "verb": "MOVE THE MOUSE TO WIPE", "stop": ""}))
	while share < 1.0 and t < 14.0:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var by := _rub / 420.0
		_rub = Vector2.ZERO
		if auto != "" or t > 9.0:                                    # (nobody is kept at it for ever)
			by = Vector2(sin(t * 7.0) * 0.06, cos(t * 2.3) * 0.02)
		by = by.limit_length(0.14)
		var from := at
		at = (at + by).clamp(Vector2(0.06, 0.06), Vector2(0.94, 0.94))
		if by.length() > 0.004:
			for i in 5:
				_rub_out(img, from.lerp(at, i / 4.0))
			tex.update(img)
			squeak -= by.length()
			if squeak <= 0.0:
				squeak = 0.55
				Sfx.bank_at("wk_drag", player.global_position + Vector3(0, 1.5, 0), -17.0, 3.0)
		share = clampf(_clear(img) / 0.5, 0.0, 1.0)
		sheet.queue_redraw()
	_wiping = false
	remove_from_group("veil_minigame")                              # (VeilMiniUI.sheet put this node in it)
	sheet.get_parent().queue_free()
	hud.at_work(false)
	hud.film(true)
	return share


func _rub_out(img: Image, at: Vector2) -> void:
	var c := Vector2(at.x * img.get_width(), at.y * img.get_height())
	for y in range(maxi(0, int(c.y) - 9), mini(img.get_height(), int(c.y) + 10)):
		for x in range(maxi(0, int(c.x) - 9), mini(img.get_width(), int(c.x) + 10)):
			var k := 1.0 - Vector2(x - c.x, y - c.y).length() / 9.0
			if k > 0.0:
				img.set_pixel(x, y, Color.from_hsv(0, 0, minf(1.0, img.get_pixel(x, y).r + k * 0.55)))


## How much of the middle of the pane can be seen through.
func _clear(img: Image) -> float:
	var n := 0
	var all := 0
	for y in range(10, img.get_height() - 10, 4):
		for x in range(10, img.get_width() - 10, 4):
			all += 1
			n += 1 if img.get_pixel(x, y).r > 0.5 else 0
	return float(n) / all


## The door's own glass out of its frame, for good.
func _glass_out(farm: Node3D, pane: Vector3) -> void:
	report["glass"] = VeilMoments.break_pane(farm, pane, 0.6, "INT_Door_Front*")


func _shards(at: Vector3, dir: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 34
	p.lifetime = 0.9
	p.direction = dir + Vector3(0, 0.15, 0)
	p.spread = 34.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 4.6
	p.angular_velocity_max = 420.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.28
	var bm := PrismMesh.new()
	bm.size = Vector3(0.045, 0.06, 0.004)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.42, 0.45, 0.46, 0.7)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.material = mt
	p.mesh = bm
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.6, false).timeout.connect(p.queue_free)


# ------------------------------------------------------------------ Chapter 13: the torch dies in the low tunnel
## [dark before it, how long it is seen, where: the share of the way there that is left, up on the ceiling]
const FLASHES := [[1.5, 0.55, 1.0, false], [1.25, 0.42, 0.70, false], [1.35, 0.40, 0.45, true], [1.0, 0.36, 0.26, false], [2.3, 0.0, 0.0, false]]


func tunnel_ready(c12: Node) -> bool:
	if _busy or Game.has_flag("slow_tunnel") or not Game.has_flag("ch12_access_open") or Game.has_flag("ch12_chamber_open") or Game.has_flag("ch12_chase_started") or world.player_held() or Dialogue.is_busy():
		return false
	var l: Vector3 = player.global_position - c12.L(Vector3.ZERO)
	return absf(l.x) < 1.3 and l.y < -5.0 and l.z > 43.5 and l.z < 51.0


func tunnel(c12: Node) -> void:
	Game.set_flag("slow_tunnel")
	_held(true)
	report["tunnel"] = {"seen": [], "dark_moves": 0}
	var r: Dictionary = report["tunnel"]
	var mo := VeilMoments.of(world)
	var torch = get_tree().get_first_node_in_group("veil_flashlight")
	var had: bool = torch != null and torch.on
	Sfx.hush(16.0)
	# the lamps first, all of them, then nothing but the torch
	Sfx.bank_at("ev_metal", c12.L(Vector3(0, -4.0, 58.0)), -2.0, 8.0)
	for k in [0.2, 1.0, 0.1, 0.7, 0.0]:
		_lamps(c12, k)
		await _t(0.12)
	if torch != null and not had:
		await _t(0.5)
		torch.set_on(true)
		Sfx.play("pickup", player.global_position, -12.0, 1.4)
	var floor_y := player.global_position.y
	var z0: float = player.global_position.z
	var far: float = minf(c12.L(Vector3(0, 0, 60.4)).z - z0, 13.0)
	await mo.look(Vector3(c12.L(Vector3.ZERO).x, floor_y + 1.35, z0 + far), 0.9, 0.4)
	await _say("c12_torch")
	var spot: SpotLight3D = torch.spot if torch != null else null
	var n: Node3D = mo._make(Transform3D(Basis(Vector3.UP, PI), Vector3(c12.L(Vector3.ZERO).x, floor_y, z0 + 3.0)))
	n.visible = false
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for i in 3:                                                      # the torch
		_beam(spot, false)
		await _t(0.07)
		_beam(spot, true)
		await _t(0.09)
	for i in FLASHES.size():
		var fl: Array = FLASHES[i]
		_beam(spot, false)
		Sfx.play("click", player.global_position + Vector3(0, 1.2, 0), -16.0)
		await _t(0.12)
		# only ever moved in the dark
		var x: float = c12.L(Vector3([0.1, -0.35, 0.0, 0.3, 0.0][i], 0, 0)).x
		var last := i == FLASHES.size() - 1
		var d: float = maxf(far * float(fl[2]), 2.6) if not last else 1.12
		ap.speed_scale = 1.0
		ap.play("Crawl" if not last else "Idle_Twitch")
		ap.seek([0.3, 1.1, 0.7, 1.9, 0.2][i], true)
		ap.speed_scale = 0.0
		if fl[3]:                                                    # on the ceiling, its head hanging down to look
			n.global_transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI), Vector3(x, c12.L(Vector3(0, -3.42, 0)).y, z0 + d))
		elif last:                                                   # up on its hind legs, its face before theirs
			var b := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.95)
			n.global_basis = b
			var eye: Vector3 = (player.camera as Camera3D).global_position
			n.global_position = eye + Vector3(0, -0.10, 0.62) - b * Vector3(0, 0.43, 0.6)
		else:
			n.global_transform = Transform3D(Basis(Vector3.UP, PI + [0.25, -0.5, 0.0, 0.15, 0.0][i]), Vector3(x, floor_y, z0 + d))
		if not last:
			Sfx.bank_at("sk_stalk", n.global_position, -13.0 + i * 3.0, 4.0)
		await _t(float(fl[0]) - (0.5 if last else 0.12))
		if last:                                                     # nothing; then a breath that is not theirs
			Sfx.bank_at("ss_hiss", n.global_position + Vector3(0, 1.4, 0), -12.0, 2.0)
			await _t(0.5)
		n.visible = true
		VeilCreatureLook.close_up(n, (player.camera as Camera3D).global_position, 0.35 + 0.13 * i)
		_beam(spot, true)
		await Game.clock.frame
		var face := n.global_transform * Vector3(0, 0.43, 0.6)
		(r["seen"] as Array).append([snappedf(face.distance_to((player.camera as Camera3D).global_position), 0.01), roundf(mo.deg_to(face))])
		VeilSceneGaze.mark(world, "c13_torch_%d" % i, face)
		if last:
			break
		var at := n.global_transform
		await _t(fl[1])
		if n.global_transform != at:
			r["dark_moves"] += 1
		_beam(spot, false)
		n.visible = false
	Sfx.jumpscare("skitter")
	VeilYells.player("fear", 0.0)
	world._shake(player.camera, 0.4, 0.05)
	await _t(0.34)                                                   # one look at it, and it has them
	await mo.on_you(n)
	for k in [0.1, 0.8, 0.2, 1.0]:
		_lamps(c12, k)
		await _t(0.1)
	_beam(spot, true)
	if torch != null and not had:
		torch.set_on(false)
	_held(false)
	_say("c12_torch_after" if c12.companion() == "Eddie" else "c12_torch_after_" + String(c12.companion()), false)


func _beam(spot: SpotLight3D, on: bool) -> void:
	if spot != null and is_instance_valid(spot):
		spot.visible = on


func _lamps(c12: Node, k: float) -> void:
	for l in c12.low_lights:
		(l as OmniLight3D).light_energy = 0.55 * k
	VeilPlaces.light(c12.station, "lamp_lo", k)


# ------------------------------------------------------------------ Chapter 9: the night on the couch
const LIE := Vector3(-16.22, 0.80, 16.80)                 ## the eyes, their head on the arm of the couch (shop space)
const HANG := Vector3(-15.52, 0.0, 16.38)                 ## where it comes down
const CEILING := 2.70


## Called on black, ends on black.
func night(c8: Node) -> void:
	if Game.has_flag("slow_night") or not world.screen_dark():
		return
	Game.set_flag("slow_night")
	_held(true)
	report["night"] = {}
	var r: Dictionary = report["night"]
	var mk: Node3D = c8.market
	var ml := func(p: Vector3) -> Vector3: return mk.global_transform * p
	var mo := VeilMoments.of(world)
	Sfx.hush(24.0)
	var eye: Vector3 = ml.call(LIE)
	var top: float = ml.call(Vector3(0, CEILING, 0)).y
	var start: Vector3 = ml.call(Vector3(-15.0, CEILING, 14.95))
	var hang: Vector3 = ml.call(HANG)
	var s := 0.85
	# on the ceiling over the other end of the room, upside down, its head towards the couch
	var d0 := ((hang - start) * Vector3(1, 0, 1)).normalized()
	var flat := Basis(Vector3.UP, atan2(d0.x, d0.z)) * Basis(Vector3.BACK, PI)
	var n := mo._make(Transform3D(flat.scaled(Vector3.ONE * s), Vector3(start.x, top, start.z)))
	n.name = "NightSkitter"
	n.set_meta("mist", 0.0)
	VeilCreatureLook.skitter_anim(n, "idle")
	var f := _film()
	f.fov = 66.0
	f.global_position = eye
	var look := {"at": ml.call(Vector3(-14.6, 1.5, 15.4)), "drift": 1.0}
	_lying(f, eye, look, n)
	await _t(0.8)
	Sfx.bank_at("pl_grip", eye, -10.0, 3.0)                       # they wake: a breath
	hud.fade_to(0.0, 2.6)
	await _t(1.7)
	_say("c9_cannot_move", false)
	await _t(1.9)
	# it comes along the ceiling, slowly, over them
	look["at"] = start + Vector3(0, -0.35, 0)
	Sfx.bank_at("sk_stalk", start, -8.0, 4.0)
	await _t(1.5)
	VeilSceneGaze.mark(world, "c9_night_ceiling", start + Vector3(0, -0.4, 0))
	r["there"] = f.is_position_in_frustum(start + Vector3(0, -0.4, 0))
	VeilCreatureLook.skitter_anim(n, "crawl", 0.45, 0.4)
	look["on"] = true
	# its rear over HANG, its head beyond it: that is where it lets go with its front legs
	var goal := Vector3(hang.x, top, hang.z) + d0 * 0.6
	var t := 0.0
	var from := n.global_position
	var secs := from.distance_to(goal) / 0.42
	while t < secs:
		await Game.clock.frame
		t += get_process_delta_time()
		n.global_position = from.lerp(goal, minf(t / secs, 1.0))
	VeilCreatureLook.skitter_anim(n, "idle", 0.0, 0.3)
	await _t(1.3)                                                    # right above them, and still
	# the front of it comes off the ceiling and hangs down, legs first drawn in, then opening
	var p = POSE.of(n)
	p.small = POSE.HUG
	p.wide = [18.0, -30.0, -62.0]
	p.legs = [0.15, 0.15, 0.15, 0.15, 0.15, 0.15]
	p.now()
	Sfx.bank_at("wk_creak", goal, -10.0, 4.0)
	var to_eye := ((eye - hang) * Vector3(1, 0, 1)).normalized()
	var down := Basis(Vector3.UP.cross(to_eye) * -1.0, to_eye, Vector3.DOWN)       # head down, its back to them; it turns on its thread
	down = _square(down)
	var b0 := n.global_basis.orthonormalized()
	var rear0 := n.global_transform * Vector3(0, 0.45, -0.72)
	t = 0.0
	while t < 2.4:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / 2.4, 1.0))
		var b := Basis(b0.get_rotation_quaternion().slerp(down.get_rotation_quaternion(), k)).scaled(Vector3.ONE * s)
		n.global_basis = b
		var rear := rear0.lerp(Vector3(hang.x, top - 0.10, hang.z), k)
		n.global_position = rear - b * Vector3(0, 0.45, -0.72)
		for i in 6:
			p.legs[i] = lerpf(0.15, 0.95, k)
	# the thread
	var thread := MeshInstance3D.new()
	thread.name = "NightThread"
	var cy := CylinderMesh.new()
	cy.top_radius = 0.0025
	cy.bottom_radius = 0.0025
	cy.height = 1.0
	cy.radial_segments = 4
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.55, 0.56, 0.55)
	tm.emission_enabled = true
	tm.emission = Color(0.12, 0.12, 0.12)
	cy.material = tm
	thread.mesh = cy
	world.add_child(thread)
	Sfx.bank_at("sk_stalk", n.global_position, -12.0, 3.0)
	# down it comes; the legs open one after the other as it turns its face to theirs
	var near := {"k": 0.0}
	var face_end := eye + (Vector3(hang.x, eye.y + 0.62, hang.z) - eye).normalized() * 0.40
	var rear1 := Vector3(hang.x, top - 0.10, hang.z)
	var qa := n.global_basis.get_rotation_quaternion()
	var z_end := (eye - Vector3(face_end.x, face_end.y, face_end.z)).normalized()          # at the end the head points at their eyes
	var up_end := (Vector3.UP - z_end * z_end.dot(Vector3.UP)).normalized()
	var qb := _square(Basis(up_end.cross(z_end), up_end, z_end)).get_rotation_quaternion()
	t = 0.0
	var opened := 0
	while t < 6.2:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / 6.2, 1.0))
		near["k"] = k
		var spin := sin(t * 0.9) * 0.22 * (1.0 - k)
		var b := Basis(Quaternion(Vector3.UP, spin) * qa.slerp(qb, smoothstep(0.35, 1.0, k))).scaled(Vector3.ONE * s)
		n.global_basis = b
		var nose0 := rear1 + (b * Vector3(0, -0.02, 1.32)) - Vector3(0, 0, 0)
		var want := nose0.lerp(face_end, smoothstep(0.0, 1.0, k))
		n.global_position = want - b * Vector3(0, 0.43, 0.60)
		VeilCreatureLook.close_up(n, eye, 0.55 * smoothstep(0.35, 1.0, k))
		var rear := n.global_transform * Vector3(0, 0.45, -0.74)
		_string(thread, Vector3(hang.x, top, hang.z), rear)
		if opened < 6 and k > 0.35 + 0.10 * opened:
			p.legs[[0, 3, 1, 2, 5, 4][opened]] = 0.0
			opened += 1
			Sfx.bank_at("wk_creak", rear, -20.0, 3.0)
	r["face"] = p.face().distance_to(eye)
	r["face_deg"] = rad_to_deg((-f.global_basis.z).angle_to(p.face() - f.global_position))
	VeilSceneGaze.mark(world, "c9_night_face", p.face())
	p.tilt = 0.55
	await _t(1.5)                                                    # it looks at them
	p.restless = 1.0
	Sfx.jumpscare("skitter")
	Sfx.bank_at("sk_fury", eye, 4.0, 6.0)
	VeilYells.player("fear", 0.0)
	t = 0.0
	var a := n.global_position
	while t < 0.16:                                                  # and has them
		await Game.clock.frame
		t += get_process_delta_time()
		n.global_position = a + (eye - face_end) * 0.75 * minf(t / 0.16, 1.0)
	hud.fade.color.a = 1.0
	Sfx.bank_at("ss_impact", eye, 2.0, 6.0)
	look["off"] = true
	n.queue_free()
	_string(thread, Vector3(hang.x, top, hang.z), Vector3(hang.x, top - 0.85, hang.z))       # what is left of it in the morning
	_cut(f)
	r["dark"] = world.screen_dark()
	await _t(1.6)
	_busy = false                                                    # (the player stays held: the chapter's card comes next)


## Orthonormal and right-handed, whatever went in.
static func _square(b: Basis) -> Basis:
	var z := b.z.normalized()
	var x := b.y.cross(z).normalized()
	return Basis(x, z.cross(x), z)


## The view of somebody lying there who can hardly turn their eyes. "at": what they look at; "on": they follow the thing.
func _lying(f: Camera3D, eye: Vector3, st: Dictionary, n: Node3D) -> void:
	var at: Vector3 = st["at"]
	var t := 0.0
	var off := Vector2.ZERO
	_nudge = Vector2.ZERO
	while is_instance_valid(f) and not st.has("off"):
		var dt := get_process_delta_time()
		t += dt
		var goal: Vector3 = st["at"]
		if st.has("on") and is_instance_valid(n):
			goal = n.global_transform * Vector3(0, 0.40, 0.35)
			var p = n.get_node_or_null("Pose")
			if p != null:
				goal = p.face()
		at = at.lerp(goal, minf(1.0, dt * 1.8))
		off = off.lerp((off + _nudge * -0.0009).limit_length(0.12), 0.6) * (1.0 - minf(1.0, dt * 0.8))       # (straining against it)
		_nudge = Vector2.ZERO
		f.global_position = eye + Vector3(0, sin(t * 2.1) * 0.006, 0)
		f.look_at(at, Vector3.UP)
		f.rotate_object_local(Vector3.UP, off.x)
		f.rotate_object_local(Vector3.RIGHT, off.y)
		f.rotate_object_local(Vector3.BACK, 0.14)
		await Game.clock.frame


func _string(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := a - b
	var y := d.normalized()
	var x := y.cross(Vector3(0.3, 0.1, 1.0)).normalized()
	m.global_transform = Transform3D(Basis(x, d, x.cross(y)), (a + b) * 0.5)


# ------------------------------------------------------------------ Chapter 14: somebody with their back turned
var _figure: Node3D
var _hug: Node3D
var _hug_pose: Node
var _step := 0
var _keep := false                        ## whoever came along stays behind
var _wait := 0.0


## True while the street has to wait for it (chapter13.gd).
func mist_tick(c13: Node, dl: Vector3, dt: float) -> bool:
	if Game.has_flag("slow_mist") and _step == 0:
		return false
	var k: String = c13.companion()
	if _keep and (c13.c9.follows[k] as VeilCompanionFollow).active:            # (others start them again)
		_hold_back(c13, k)
	if _busy or world.player_held() or Dialogue.is_busy() or world.conversing:
		return true
	var who: Node3D = c13._comp()
	_wait += dt
	match _step:
		0:
			if dl.z < (4.5 if Game.has_flag("ch13_sign_again") else 12.0):
				return true
			_step = 1
			_wait = 0.0
			_keep = true
			_hold_back(c13, k)                                             # they stay behind for a moment, and say so
			_say(c13._cid("c13_boot"), false)
			_stand_there(c13, k, dl)
		1:
			var d := ((_figure.global_position - player.global_position) * Vector3(1, 0, 1)).length()
			if d < 11.5 and _wait > 2.0 and not Game.has_flag("slow_mist_seen"):
				Game.set_flag("slow_mist_seen")
				_say("c13_ahead", false)
			elif d < 5.4 or dl.z > _figure_z - 1.0:
				_turned_back(c13, k)
	return true


func _hold_back(c13: Node, k: String) -> void:
	(c13.c9.follows[k] as VeilCompanionFollow).stop()
	var an = world.animators.get(k)
	if an:
		an.crouch = 0.8


var _figure_z := 20.0


## The figure: their very look, dead still, and what has it by the chest. Far up the street, where the mist has everything.
func _stand_there(c13: Node, k: String, dl: Vector3) -> void:
	var an0 = world.animators.get(k)
	var fc0 = world.faces.get(k)
	var body = world.get(k.to_lower())
	_figure_z = maxf(20.0, dl.z + 15.5)
	var at: Vector3 = VeilMoments.of(world)._floor(c13.D(Vector3(0.7, 0.3, _figure_z)))
	var holder := Node3D.new()
	holder.name = "MistFigure"
	world.add_child(holder)
	holder.global_position = at
	_figure = world._spawn_npc(null, null, holder, Vector3.ZERO, PI + c13.D_YAW, k)
	var an = world.animators.get(k)
	var fc = world.faces.get(k)
	world.animators[k] = an0
	world.faces[k] = fc0
	if body != null and world.get(k.to_lower()) != body:
		world.set(k.to_lower(), body)
	_figure.name = "Figure"
	_figure.show()
	if _figure is CollisionObject3D:
		(_figure as CollisionObject3D).collision_layer = 0
		(_figure as CollisionObject3D).collision_mask = 0
	if fc != null:
		fc.expression = "asleep"
		fc.auto_blink = false
	var vis := VeilMoments.of(world)
	_hug = vis._make(Transform3D(Basis(), at + Vector3(0, 1, 0)))
	_hug.name = "HugSkitter"
	_hug.reparent(_figure)
	_hug.set_meta("mist", 0.0)
	_hug_pose = POSE.of(_hug)
	_hug_pose.small = POSE.HUG
	_hug_pose.wide = [30.0, 0.0, -30.0]
	_hug_pose.now()
	_carry(an.world_forward() if an != null else Vector3.FORWARD, 0.0)
	report["mist"] = {"unseen": not world.on_screen(at) or at.distance_to(player.global_position) > 14.5, "at": at.distance_to(player.global_position)}
	await _t(0.6)                                                    # (long enough to have let the arms down) and from here on it is as still as nothing alive is
	if is_instance_valid(_figure) and an != null:
		an.set_process(false)
		an.set_physics_process(false)
		_droop(0.32)
		_figure.global_position += Vector3(0, 0.05, 0)


## The thing's place on its chest: belly to it, the head up under the chin. `off`: metres away from it.
func _carry(fwd: Vector3, off: float) -> void:
	var s := 0.62
	fwd = (fwd * Vector3(1, 0, 1)).normalized()
	var b := Basis(fwd.cross(Vector3.UP), fwd, Vector3.UP)
	_hug.global_transform = Transform3D(b.scaled(Vector3.ONE * s), _figure.global_position + fwd * (0.15 - 0.24 * s + off) + Vector3(0, 1.02, 0))


func _droop(a: float) -> void:
	for sk: Skeleton3D in _figure.find_children("*", "Skeleton3D", true, false):
		for nm in ["mixamorig_Neck", "mixamorig_Head"]:
			var i := sk.find_bone(nm)
			if i >= 0:
				sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, a) * Quaternion(Vector3.BACK, a * 0.8))


func _head() -> Vector3:
	for sk: Skeleton3D in _figure.find_children("*", "Skeleton3D", true, false):
		var i := sk.find_bone("mixamorig_Head")
		if i >= 0:
			return (sk.global_transform * sk.get_bone_global_pose(i)).origin + Vector3(0, 0.08, 0)
	return _figure.global_position + Vector3(0, 1.6, 0)


func _turned_back(c13: Node, k: String) -> void:
	Game.set_flag("slow_mist")
	_step = 2
	_held(true)
	var r: Dictionary = report["mist"]
	Sfx.hush(15.0)
	await VeilSceneGaze.face(world, _head(), 0.8, {"id": "c14_back"})
	var away := ((player.global_position - _figure.global_position) * Vector3(1, 0, 1)).normalized()
	var fwd := -away                                                 # (its back is to the player, wherever they came from)
	var now: Vector3 = (_hug.global_basis.y * Vector3(1, 0, 1)).normalized()
	_figure.rotate_y(now.signed_angle_to(fwd, Vector3.UP) if rad_to_deg(now.angle_to(fwd)) < 50.0 else 0.0)
	await _say("c13_mist_call")
	var f := _film()
	_close(f, func(): return _head() + away * 1.25 + Vector3(0, -0.10, 0) + away.cross(Vector3.UP) * 0.16, _head, 5.6, 46.0, 0.07)
	await _t(3.6)
	# and they answer. From behind
	var who: Node3D = c13._comp()
	r["behind_deg"] = rad_to_deg((((player.global_position - away) - player.global_position) * Vector3(1, 0, 1)).angle_to((who.global_position - player.global_position) * Vector3(1, 0, 1)))
	r["behind_m"] = who.global_position.distance_to(player.global_position)
	await _say(c13._cid("c13_mist_behind"))
	await _t(1.3)
	r["head"] = f.global_position.distance_to(_head())
	# it turns round. Not as people do: the feet do not step
	var y0 := _figure.global_rotation.y
	var side := 1.0
	for q in [[0.75, 0.30, 0.65], [1.75, 0.34, 0.6], [PI, 0.55, 0.0]]:
		Sfx.bank_at("wk_creak", _head(), -8.0, 4.0)
		var a := _figure.global_rotation.y
		var t := 0.0
		while t < q[1]:
			await Game.clock.frame
			t += get_process_delta_time()
			_figure.global_rotation.y = lerpf(a, y0 + side * float(q[0]), smoothstep(0.0, 1.0, minf(t / q[1], 1.0)))
			VeilCreatureLook.close_up(_hug, f.global_position, 0.5)
		await _t(q[2])
	var face := func() -> Vector3: return _hug_pose.face()
	VeilSceneGaze.mark(world, "c14_turned", face.call())
	r["facing_deg"] = rad_to_deg(((_hug.global_basis.y) * Vector3(1, 0, 1)).angle_to(away))
	_close(f, func(): return _head() + away * 1.0 + Vector3(0, -0.12, 0), face, 1.6, 44.0, -0.05)
	await _t(0.75)
	# the legs come off the body, one after the other
	for i in 6:
		_hug_pose.legs[[0, 1, 3, 2, 5, 4][i]] = 0.0
		Sfx.bank_at("sk_stalk" if i == 0 else "wk_creak", _hug.global_position, -10.0, 4.0)
		await _t(0.26 - 0.03 * i)
	_hug_pose.tilt = 0.5
	await _t(0.7)
	r["face_at"] = f.global_position.distance_to(face.call())
	_cut(f)
	Sfx.jumpscare("skitter")
	_hug_pose.done()
	_hug.reparent(world)
	_hug.name = "MomentSkitter"
	var fig := _figure
	get_tree().create_timer(0.1, false).timeout.connect(func(): _let_fall(fig))
	await VeilMoments.of(world).on_you(_hug)
	if is_instance_valid(fig):                                        # there is nobody lying there
		r["figure"] = "gone"
		fig.get_parent().queue_free()
	_figure = null
	_held(false)
	# whoever it was not comes running
	_keep = false
	var an = world.animators.get(k)
	if an:
		an.crouch = 0.0
	(c13.c9.follows[k] as VeilCompanionFollow).start([])
	var t := 0.0
	while t < 14.0 and who.global_position.distance_to(player.global_position) > 5.4:        # (they keep their own distance behind)
		await Game.clock.frame
		t += get_process_delta_time()
	r["came"] = who.global_position.distance_to(player.global_position)
	await _say(c13._cid("c13_mist_after"))
	_step = 0


## Let go of: it folds up. Gone as soon as it is out of the picture (on_you turns the eyes up).
func _let_fall(fig: Node3D) -> void:
	var t := 0.0
	while is_instance_valid(fig) and t < 1.2:
		var dt := get_process_delta_time()
		t += dt
		var cam := get_viewport().get_camera_3d()
		if t > 0.2 and cam != null and not cam.is_position_in_frustum(fig.global_position + Vector3(0, 0.9, 0)) and not cam.is_position_in_frustum(fig.global_position + Vector3(0, 0.2, 0)):
			fig.visible = false
			return
		fig.global_position.y -= dt * minf(t * 3.0, 1.2)
		await Game.clock.frame
	if is_instance_valid(fig):
		fig.visible = false


# ------------------------------------------------------------------ a supply run: the wardrobe
## A wardrobe's door was opened (hide_spots.gd). Is this the one?
func wardrobe_opened(h: Node) -> void:
	if _busy or Game.has_flag("slow_wardrobe") or world.expedition == null or not world.expedition.active() or world.player_held() or world.in_car or h.taken():
		return
	var seen: Array = Game.world_state.get("wardrobes_opened", [])
	var id := String(h.scav_house.name) + "/" + String(h.piece.name) if h.scav_house != null else ""
	if id == "" or id in seen:
		return
	seen.append(id)
	Game.world_state["wardrobes_opened"] = seen
	if not always:
		if seen.size() < 2 or randf() > WARDROBE:
			return
		for a in world.expedition.hunt.hunters():
			if String(a.state) in ["CHASE", "SEARCH", "SUSPICIOUS", "INVESTIGATE"]:
				return
	for it in get_tree().get_nodes_in_group("veil_pickup"):               # something to be taken lies in there: then nobody does
		if not it.taken and it.container in h.doors:
			return
	wardrobe(h)


func wardrobe(h: Node) -> void:
	Game.set_flag("slow_wardrobe")
	_held(true)
	report["wardrobe"] = {}
	var r: Dictionary = report["wardrobe"]
	var mo := VeilMoments.of(world)
	var pc: Node3D = h.piece
	var s := 0.82
	# belly out, head up, everything folded flat before it: made while the door has not moved a finger's breadth yet
	var pb := pc.global_basis.orthonormalized()
	var b := pb * Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	var n := mo._make(Transform3D(b.scaled(Vector3.ONE * s), pc.global_transform * Vector3(0, 0.78, 0.335)))
	n.name = "WardrobeSkitter"
	n.set_meta("mist", 0.0)
	var p = POSE.of(n)
	p.small = [-10.0, -174.0, -16.0]
	p.wide = [-28.0, -42.0, -74.0]
	p.now()
	r["inside"] = _fits(p, pc)
	VeilSceneGaze.mark(world, "wardrobe_shut", pc.global_transform * Vector3(0, 1.2, 0.3))
	Sfx.hush(9.0)
	var out := pb.z
	await _t(0.12)
	h.open(1.0, 0.75)                                                # both doors swing open by themselves
	Sfx.play("door_open", pc.global_position + Vector3(0, 1.2, 0), -8.0, 0.8)
	var stand: Vector3 = pc.global_transform * Vector3(0, 0, 1.62)
	stand.y = player.global_position.y
	if not VeilSceneWalk.walled(world, player.global_position, stand):
		await VeilSceneWalk.lead(world, [stand], p.face(), 1.3)
	await mo.look(p.face, 0.4)
	var f := _film()
	_close(f, func(): return pc.global_transform * Vector3(0.05, 1.22, 0.36) + out * 0.62, p.face, 5.0, 47.0, 0.10, func(k): VeilCreatureLook.close_up(n, f.global_position, 0.15 + 0.5 * k))
	await _t(1.5)                                                    # what is that
	VeilSceneGaze.mark(world, "wardrobe_seen", p.face())
	for i in 6:
		p.legs[[2, 3, 0, 5, 1, 4][i]] = 0.0
		p.nod = lerpf(0.0, 0.75, (i + 1) / 6.0)
		Sfx.bank_at("wk_creak", n.global_position, -9.0, 4.0)
		await _t(0.62 if i < 4 else 0.45)
	r["face"] = f.global_position.distance_to(p.face())
	r["face_deg"] = rad_to_deg((-f.global_basis.z).angle_to(p.face() - f.global_position))
	r["spread"] = _fits(p, pc)
	p.tilt = -0.5
	Sfx.bank_at("sk_stalk", n.global_position, -4.0, 4.0)
	await _t(1.0)
	_cut(f)
	p.done()
	Sfx.jumpscare("skitter")
	n.name = "MomentSkitter"
	await mo.on_you(n)
	_held(false)


## How far the ends of its legs are from the wardrobe's middle line, and out of its front (metres).
func _fits(p: Node, pc: Node3D) -> Vector2:
	var w := 0.0
	var z := -INF
	for i in 6:
		var l := pc.to_local(p.tip(i))
		w = maxf(w, absf(l.x))
		z = maxf(z, l.z)
	return Vector2(snappedf(w, 0.01), snappedf(z, 0.01))
