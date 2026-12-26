extends SceneTree
## The slow scares (game/encounters/slow_scares.gd) and the Skitter's death, each at its own place.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/slow_scares_test.gd -- window | tunnel | night | mist [with=Sarah] | wardrobe | death   [lose]
var fails := 0
var w: Node
var p: CharacterBody3D
var game: Node
var slow: Node


func ok(n: String, c: bool, d: Variant = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()
	create_timer(170.0).timeout.connect(func():
		print("RESULT FAIL (watchdog) ", slow.report if slow else {})
		quit(1))


func until(f: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if f.call():
			return true
		await physics_frame
	return false


func put(at: Vector3) -> void:
	p.global_position = at + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO


func free_again() -> bool:
	return p.controls_enabled and p.look_enabled and root.get_camera_3d() == p.camera and absf(p.camera.v_offset) < 0.01 and w.get_node_or_null("SlowShot") == null and p.health > 0.0


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var what: String = a[0] if not a.is_empty() else "death"
	var lose := "lose" in a
	game = root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter%d.gd" % {"window": 11, "tunnel": 12, "night": 8, "mist": 13, "wardrobe": 7, "death": 7}[what]).prepare(game)
	game.no_save = true
	game.load_requested = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	for i in 90: await physics_frame
	p = w.player
	root.get_node("Dialogue").auto_confirm = true
	var S = load("res://game/encounters/slow_scares.gd")
	S.auto = "lose" if lose else "good"
	load("res://game/encounters/moments.gd").auto_on_you = "lose" if lose else "good"
	slow = S.of(w)
	w.set("conversing", false)
	w.hud.fade.color.a = 0.0
	VeilMoments.of(w).hold(false)
	await call("_" + what)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func gazed(id: String) -> bool:
	for e in load("res://game/world/scene_gaze.gd").log:
		if e["id"] == id:
			return e["seen"]
	return false


func _c(n: int) -> Node:
	var c = w.phase4.chapter5
	for i in range(6, n + 1):
		if c == null:
			return null
		c = c.get("chapter%d" % i)
	return c


func _window() -> void:
	var c11 = _c(11)
	put(c11.fl(Vector3(-0.6, 0.62, 6.6)))
	for i in 20: await physics_frame
	await slow.window(c11)
	var r: Dictionary = slow.report["window"]
	print(r, " glass ", slow.report["glass"])
	ok("wiped", r["wiped"] >= 1.0)
	ok("the_face_is_in_the_pane", r["face_off"] < 0.16 and r["behind"] > 0.05 and r["behind"] < 0.7, "%.2f off, %.2f behind" % [r["face_off"], r["behind"]])
	ok("only_its_head_comes_in", r["before"] < -0.03 and r["through"] < 0.12, "%.2f, then %.2f" % [r["before"], r["through"]])
	ok("its_head_on_one_side", r["roll_deg"] > 15.0, r["roll_deg"])
	ok("seen", gazed("c12_pane_face") and gazed("c12_pane_breaks"))
	ok("the_glass_is_out", int(slow.report["glass"]) > 0)
	ok("gone_again", r["out"] and w.get_node_or_null("DirtyPane") == null)
	ok("free", free_again(), p.global_position)


func _tunnel() -> void:
	var c12 = _c(12)
	game.flags["ch12_access_open"] = true
	c12._set_power(true, true)
	put(c12.L(Vector3(0.1, -6.0, 45.0)))
	var on: bool = await until(func(): return slow.busy(), 6.0)
	ok("begins", on, slow.report)
	await until(func(): return not slow.busy(), 50.0)
	var r: Dictionary = slow.report["tunnel"]
	print(r)
	var s: Array = r["seen"]
	var nearer := s.size() == 5
	for i in range(1, s.size()):
		nearer = nearer and s[i][0] < s[i - 1][0]
	ok("nearer_every_time", nearer and s[4][0] < 0.9, s)
	ok("before_the_eyes", s.all(func(x): return x[1] < 24.0))
	ok("never_seen_to_move", int(r["dark_moves"]) == 0)
	ok("seen", range(5).all(func(i): return gazed("c13_torch_%d" % i)))
	ok("lamps_back", c12.low_lights[0].light_energy > 0.4)
	ok("free", free_again())


func _night() -> void:
	var c8 = _c(8)
	put(c8.ml(Vector3(-15.6, 0.05, 15.9)))
	w.hud.fade.color.a = 1.0
	slow.night(c8)
	var n: Node3D = null
	var fast := 0.0
	var was := Vector3.INF
	var lit := false
	var t := 0.0
	while slow.busy() and t < 40.0:
		await physics_frame
		t += 1.0 / 60.0
		lit = lit or w.hud.fade.color.a < 0.05
		n = w.get_node_or_null("NightSkitter")
		if n != null and w.hud.fade.color.a < 0.9:
			if was.is_finite():
				fast = maxf(fast, n.global_position.distance_to(was) * 60.0)
			was = n.global_position if slow.report["night"].get("face") == null else Vector3.INF
	var r: Dictionary = slow.report["night"]
	print(r, " %.1f s" % t)
	ok("there_on_the_ceiling", r.get("there", false) and gazed("c9_night_ceiling"))
	ok("slowly", fast < 2.0 and fast > 0.1, "%.2f m/s" % fast)
	ok("its_face_fills_the_view", r["face"] < 0.62 and r["face"] > 0.2 and r["face_deg"] < 14.0 and gazed("c9_night_face"), "%.2f m, %.0f deg" % [r["face"], r["face_deg"]])
	ok("black_at_the_end", lit and r["dark"] and w.hud.fade.color.a > 0.95)
	ok("the_thread_stays", w.get_node_or_null("NightThread") != null and w.get_node_or_null("NightSkitter") == null)
	ok("view_given_back", root.get_camera_3d() == p.camera and w.get_node_or_null("SlowShot") == null)


func _mist() -> void:
	var c13 = _c(13)
	var who := "Eddie"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("with="):
			who = x.trim_prefix("with=")
	for f in ["ch13_set_out", "ch13_sign1", "ch13_sign_again", "ch13_district_reached"]:
		game.flags[f] = true
	c13.st()["companion"] = who
	c13._set_fog(true, 0.6)
	put(c13.D(Vector3(0.3, 0.1, 3.0)))
	p.set_yaw_pitch(PI, 0.0)
	c13._comp().show()
	c13._comp().global_position = c13.D(Vector3(0.0, 0.1, 1.0))
	c13.c9._start_follow(who, false)
	for i in 30: await physics_frame
	ok("the_partner", c13.companion() == who, c13.companion())
	print("  behind at the start: ", c13._comp().global_position - c13.D_ORIGIN)
	# up the street, like somebody who walks
	var t := 0.0
	while t < 40.0 and not slow.busy():
		if not w.player_held():
			p.global_position += Vector3(0, 0, 2.4 / 60.0)
		await physics_frame
		t += 1.0 / 60.0
	ok("begins", slow.busy(), slow.report)
	print("  when it begins: ", c13._comp().global_position - c13.D_ORIGIN, " player ", p.global_position - c13.D_ORIGIN)
	await until(func(): return not slow.busy(), 60.0)
	await until(func(): return slow._step == 0, 22.0)
	var r: Dictionary = slow.report["mist"]
	print(r)
	ok("put_there_unseen", r["unseen"] and r["at"] > 14.5)
	ok("answers_from_behind", r["behind_deg"] > 110.0 and r["behind_m"] > 9.0, "%.0f m, %.0f deg" % [r["behind_m"], r["behind_deg"]])
	ok("the_back_of_a_head", r["head"] < 1.6)
	ok("it_turns_to_them", r["facing_deg"] < 20.0 and gazed("c14_turned"), r["facing_deg"])
	ok("close", r["face_at"] < 1.6)
	ok("nobody_lies_there", r.get("figure", "") == "gone" and w.get_node_or_null("MistFigure") == null)
	ok("the_real_one_comes", r["came"] < 5.5 and w.animators[who].crouch == 0.0 and w.animators[who].get_parent() == c13._comp(), r["came"])
	ok("free", free_again())
	await until(func(): return game.has_flag("ch13_street_seen"), 10.0)
	ok("the_street_goes_on", game.has_flag("ch13_street_seen"))


func _wardrobe() -> void:
	var h: Node = null
	for x in get_nodes_in_group("veil_hide"):
		if x.kind == "wardrobe" and not x.doors.is_empty():
			h = x
			break
	put(h.piece.to_global(Vector3(0.1, 0, 0.9)))
	var v: float = h.piece.global_rotation.y
	p.set_yaw_pitch(v, -0.1)
	for i in 40: await physics_frame
	load("res://game/encounters/slow_scares.gd").always = true
	var d = h.doors[0]
	d.interact(p)
	await until(func(): return slow.busy(), 1.0)
	if not slow.busy():                                              # (no supply run is on in this set-up: straight to it)
		print("  straight to it")
		slow.wardrobe(h)
	await until(func(): return not slow.busy(), 40.0)
	var r: Dictionary = slow.report["wardrobe"]
	print(r)
	ok("folded_up_inside", (r["inside"] as Vector2).x < 0.62 and (r["inside"] as Vector2).y < 0.34, r["inside"])
	ok("it_unfolds", (r["spread"] as Vector2).x > 0.5 and (r["spread"] as Vector2).y > (r["inside"] as Vector2).y + 0.15, r["spread"])
	ok("its_face_in_the_view", r["face"] < 1.2 and r["face_deg"] < 12.0 and gazed("wardrobe_seen"), "%.2f m %.0f deg" % [r["face"], r["face_deg"]])
	ok("free", free_again())
	await _lies("MomentSkitterDead")


func _lies(nm: String) -> void:
	var n := w.find_child(nm + "*", true, false) as Node3D
	ok("it_lies_there", n != null)
	if n == null:
		return
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ok("the_new_death", ap.has_animation("veil/Die"))
	await until(func(): return not ap.is_playing(), 7.0)
	_still(n)


func _still(n: Node3D) -> void:
	var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var m: Dictionary = load("res://game/enemies/skitter_pose.gd").measure(n, sk)
	var mid := Vector3.ZERO
	var tips: Array = []
	for l in load("res://game/enemies/skitter_pose.gd").LEGS:
		mid += sk.global_transform * sk.get_bone_global_pose(sk.find_bone(l + "_Up")).origin / 6.0
		tips.append(sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(l + "_Foot")) * (m["tips"][l] as Vector3)))
	var far := 0.0
	var low := INF
	for t in tips:
		far = maxf(far, Vector2(t.x - mid.x, t.z - mid.z).length())
		low = minf(low, t.y - mid.y)
	var under := INF
	for q in m["hull"]:
		under = minf(under, (sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("Body")) * q)).y)
	ok("on_its_back_legs_drawn_in", low > 0.05 and far < 0.35, "tips %.2f over it, %.2f from the middle" % [low, far])
	ok("on_the_floor", absf(under - n.global_position.y) < 0.12, under - n.global_position.y)


## Shot twice on a supply run: dead, not driven off.
func _death() -> void:
	var ex = w.expedition
	put(Vector3(-30.0, 0.2, 0.0))
	for i in 30: await physics_frame
	var c: Dictionary = {}
	for k in 40:
		if ex._spawn_creature("skitter", "hunter", p.global_position):
			c = ex.creatures[-1]
			break
	ok("a_skitter", not c.is_empty())
	var n: Node3D = c["node"]
	var ai = c["ai"]
	if ai.mind == null:
		ai.mind = ex.hunt
	n.global_position = p.global_position + Vector3(0, 0.1, -5.0)
	for i in 30: await physics_frame
	ai.shot()
	ok("the_first_only_stings", not ai.dead)
	for i in 20: await physics_frame
	ai.shot()
	ok("the_second_kills", ai.dead and ai.flee)
	var at := n.global_position
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ok("the_new_death", ap.current_animation == "veil/Die", ap.current_animation)
	p.set_yaw_pitch(0.0, -0.2)
	await until(func(): return not ap.is_playing(), 7.0)
	ok("it_stays_where_it_fell", is_instance_valid(n) and (n.global_position - at).slide(Vector3.UP).length() < 0.05)
	_still(n)
