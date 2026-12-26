extends SceneTree
## THE VEIL - whoever comes along is prey too (game/world/peril.gd): they are hunted, hide, are pulled down, dragged, saved, lost.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/peril_test.gd -- self | selfin | hunted | shot | drag | hide | crouch | ruth | eddie | left | bird | birdduck | birdshot | birdlost | tent | tentshot | tentlost | tentyou
var fails := 0
var game: Node
var w: Node
var ex: Node
var tr: Node
var pe: Node
var p: Node


func ok(n: String, c: bool, d = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func until(f: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if f.call(): return true
		await process_frame
	return false


func _initialize() -> void:
	_go.call_deferred()
	create_timer(200.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() else "hunted"
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	for f in ["vehicle_found", "vehicle_repaired", "map_acquired", "hunt_tip", "ch6_started", "chapter_card_7", "ch6_marcus_briefing_complete", "ch6_eddie_talked", "ch6_eddie_ready", "ch6_eddie_following", "ch6_left_supermarket", "ch6_walk_said", "ch6_house_found",
			"ch6_ruth_sarah_heard", "ch6_ruth_sarah_choice_invite", "ch6_ruth_sarah_met", "ch6_voice_heard", "ch6_voice_choice_retreat", "ch6_voice_choice_made", "ch6_voice_resolved", "ch6_hound_encounter_started", "ch6_hound_encounter_complete",
			"ch6_return_said", "ch6_returned_to_supermarket", "chapter_6_complete"]: game.flags[f] = true          # (the evening of Chapter 7: the story rests)
	game.world_state["supply_grace"] = true
	game.world_state["shelter_stock"] = {"food": 9, "water": 9, "medical": 0, "batteries": 0}
	game.world_state["ch6"] = {"eddie": "shelter", "ruth_sarah": "shelter"}
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(200)
	load("res://game/world/nights.gd").on = true
	ex = w.expedition
	tr = w.trips
	p = w.player
	pe = w.peril
	for i in range(game.inventory.size() - 1, -1, -1):
		if game.shelter_resource(game.inventory[i]) != "": game.inventory.remove_at(i)
	print("NOTE roster ", w.shelter_roster(), " houses ", tr._houses().size(), " today ", ex._today(), " first '", ex.story_first(), "' step ", game.current_step().get("id"), " free ", p.controls_enabled, w.conversing, w.in_car)
	await call("_" + mode)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


## A run, without the menus.
func _out(who := "", at := Vector3(72, 0.4, 0)) -> void:
	ex.start("scavenge", false)
	p.global_position = at
	if who != "":
		w.survivors.begin_trip(who)
		w.animators[who].root.global_position = at + Vector3(1.6, 0, 0)
	await frames(10)



func _hunter(kind: String, at: Vector3) -> Node:
	for c in ex.creatures:
		if is_instance_valid(c["node"]):
			c["node"].queue_free()
	ex.creatures = []
	if kind == "hound":
		while not ex._spawn_creature("hound", "hunter", at):
			pass
		ex.creatures[0]["node"].global_position = at
		return ex.creatures[0]["ai"]
	var ai: Node = ex.make_hunter(kind, at, [at], 70.0)
	ai.mind = ex.hunt
	ex.creatures.append({"node": ai.body, "ai": ai, "kind": kind, "role": "hunter", "exit": at, "born_el": float(ex.st().get("elapsed", 0.0)), "born": 0.0, "ref": at, "ref_t": 0.0})
	return ai


func _mate() -> Node3D:
	return pe.body()


## A dog that has the one who came along: they are between it and the player, who stands 14 m off.
func _seized(who: String, kind := "hound") -> Node:
	await _out(who)
	p.global_position = Vector3(84, 0.4, 0)
	w.survivors.follow.stop()
	_mate().global_position = Vector3(64, _mate().global_position.y, 0)
	pe._busy = true                                               # (they do not see it coming)
	var ai := _hunter(kind, Vector3(50, 0.4, 0))
	await frames(5)
	ai.told(_mate().global_position, true)
	ai.state = "CHASE"
	for i in 8:
		await frames(30)
		if pe.active(): break
		var d: float = Vector2(ai.body.global_position.x - _mate().global_position.x, ai.body.global_position.z - _mate().global_position.z).length()
		ai.prey = _mate()
		print("NOTE t%d dog %s mate %s d %.1f state %s open %s sees %s angle %.0f range %.0f" % [i, ai.body.global_position, _mate().global_position, d, ai.state, pe._open_to(ai), pe.seen_from(ai, d), rad_to_deg((ai.body.global_transform.basis.z as Vector3).angle_to(_mate().global_position - ai.body.global_position)), ai.sight_range])
		ai.prey = null
	ok("goes_for_them", await until(func(): return ai.prey == _mate(), 3.0))
	ok("has_them", await until(func(): return pe.active(), 12.0), [pe.state, ai.state, ai.body.global_position])
	pe._busy = false
	p.global_position = _mate().global_position + Vector3(9, 0.3, 0)
	return ai


func _hunted() -> void:
	pe.auto = "bad"
	var ai = await _seized("Eddie")
	await frames(60)
	ok("down", w.animators["Eddie"].downed == "drag" and ai.hold, w.animators["Eddie"].downed)
	ok("said", pe._sheet.visible and p.health >= 99.0, [pe._sheet.visible, p.health])
	var jaw: float = Vector2(ai.body.global_position.x - _mate().global_position.x, ai.body.global_position.z - _mate().global_position.z).length()
	ok("jaws_on_them", jaw < 2.2, jaw)
	p.global_position = _mate().global_position + Vector3(0, 0.3, 1.2)
	ok("struggle", await until(func(): return pe._pulling, 3.0))
	ok("too_weak", await until(func(): return not pe._pulling, 9.0) and pe.active() and p.health < 99.0, p.health)
	pe.auto = "good"
	ok("again", await until(func():
		if not pe._pulling: p.global_position = _mate().global_position + Vector3(0, 0.3, 1.2)
		return pe._pulling, 6.0))
	ok("off_them", await until(func(): return not pe.active(), 9.0), pe.state)
	ok("it_lets_go", not ai.hold and ai.prey == null and ai.state in ["RECOVER", "RETURN"], ai.state)
	ok("hurt", w.survivors.health("Eddie") in ["injured", "serious"] and w.animators["Eddie"].limp > 0.3, w.survivors.health("Eddie"))
	await until(func(): return w.survivors.follow.active, 6.0)
	await frames(60)
	ok("up_and_follows", w.survivors.follow.active and w.animators["Eddie"].downed == "" and _mate().collision_layer != 0 and p.controls_enabled)


func _shot() -> void:
	var ai = await _seized("Marcus")
	await frames(30)
	ai.shot()
	ok("shot_frees", await until(func(): return not pe.active(), 1.0) and pe.report["shot"] == 1 and w.survivors.health("Marcus") == "injured", pe.report)
	ai.body.global_position += Vector3(300, 0, 0)                  # (while it is near they keep out of its sight)
	var t: bool = await until(func(): return w.survivors.follow.active and pe.state == "", 25.0)       # (they keep out of its sight first, until it is off)
	ok("follows", t, "it is %.0f m off, %s" % [_mate().global_position.distance_to(ai.body.global_position) if is_instance_valid(ai) else 999.0, pe.state])


func _drag() -> void:
	pe.auto = "good"
	var ai = await _seized("Sarah")
	var a := _mate().global_position
	ok("drags", await until(func(): return pe.state == "dragged", 9.0))
	var was := _mate().global_position
	var leap := 0.0
	for i in 480:
		await physics_frame
		leap = maxf(leap, _mate().global_position.distance_to(was))
		was = _mate().global_position
	ok("dragged_off", a.distance_to(was) > 6.0 and leap < 0.25, "%.1f m, longest step %.2f" % [a.distance_to(was), leap])
	ok("still_in_its_jaws", was.distance_to(ai.body.global_position) < 2.4, was.distance_to(ai.body.global_position))
	ok("saved", await until(func():
		if not pe._pulling and pe.active(): p.global_position = _mate().global_position + Vector3(0.6, 0.3, 1.0)
		return not pe.active(), 12.0) and w.survivors.health("Sarah") == "serious", w.survivors.health("Sarah"))


func _hide() -> void:
	var wards := {}
	for h in get_nodes_in_group("veil_hide"):
		if h.kind == "wardrobe": wards[h.scav_house] = wards.get(h.scav_house, []) + [h]
	var pairs: Array = wards.keys().filter(func(k): return wards[k].size() > 1 and absf(wards[k][0].front().y - wards[k][1].front().y) < 0.5)
	print("NOTE houses with wardrobes ", wards.size(), ", with two on a floor ", pairs.size())
	if pairs.is_empty():
		await _crouch()
		return
	var two: Array = wards[pairs[0]]
	await _out("Ruth", two[0].front() + Vector3(0, 0.1, 0))
	print("NOTE put ", _mate().place_at(two[0].front()), " ", _mate().global_position)
	await frames(60)
	p.global_position = two[0].front() + Vector3(0, 0.1, 0)
	await frames(60)
	var n = ex.hunt.nav_at(p.global_position)
	var par := _mate().get_parent_node_3d()
	print("NOTE two: ", two[0].front(), " ", two[1].front(), " free ", _mate().is_clear(two[1].front()), " way ", w.npc_route(par, _mate().position, par.to_local(two[1].front()), _mate(), false, true).size(), " follow ", w.survivors.follow.active, _mate().global_position)
	var door: Vector3 = n.out(ex.hunt._porch(n, ex.hunt._outer_door(n)))
	var ai := _hunter("hound", door)
	await frames(3)
	ai.told(p.global_position, false)
	ex.hunt.hide_in(two[0])
	ok("goes_to_hide", await until(func(): return pe.state == "hiding", 4.0), pe.state)
	print("NOTE way ", w.animators["Ruth"]._path, " for ", pe._place["at"])
	for i in 8:
		await frames(20)
		print("NOTE ruth ", _mate().global_position, " ", pe.state, pe._walk_t, " ", w.animators["Ruth"].is_walking(), " ", w.animators["Ruth"].free_walk, w.animators["Ruth"].seated, w.animators["Ruth"]._up, w.animators["Ruth"]._walk, " ", w.animators["Ruth"]._vcmd, w.animators["Ruth"].root == _mate(), _mate().visible, w.animators["Ruth"].is_processing(), w.animators["Ruth"].is_physics_processing(), p.hiding, w.survivors.follow.active)
	ok("hidden", await until(func(): return pe.state == "hidden", 9.0), [pe.state, pe._place])
	print("NOTE in a wardrobe: ", pe._in, " ", pe._place.get("at"))
	await frames(40)
	ok("not_in_view", not pe._in or not _mate().visible)
	await until(func(): return not is_instance_valid(ai) or ai.state == "RETURN" or pe.active(), 60.0)
	print("NOTE after the search: ", pe.report, " ", ex.hunt.report)
	if pe.active() or p.health <= 0.0: return                     # (the dog found the robot first: it does not fight)
	if is_instance_valid(ai): ai.body.queue_free()
	ex.hunt.come_out()
	ok("comes_out", await until(func(): return pe.state == "" and w.survivors.follow.active, 9.0) and _mate().visible, pe.state)


## Nobody tells them: something comes near, they get out of its sight, stay there, and come back when it is gone.
func _self(inside := false) -> void:
	var at := Vector3(72, 0.4, 0)
	if inside:
		var h = get_nodes_in_group("veil_hide").filter(func(x): return x.kind == "table" and x.scav_house != null)[0]
		at = h.front() + Vector3(0, 0.1, 0)
	else:
		var bush = get_nodes_in_group("veil_hide").filter(func(x): return x.kind == "dumpster" and x.front().distance_to(Vector3(-20, 0, 24)) < 4.0)[0]
		at = bush.front() + Vector3(5, 0.2, 1)
	await _out("Ruth", at)
	ex._next_hunt = INF
	ex._next_roam = INF
	ex._next_birds = INF
	ex._next_tent = INF
	await frames(90)
	var n = ex.hunt.nav_at(p.global_position)
	var off: Vector3 = n.out(ex.hunt._porch(n, ex.hunt._outer_door(n))) if inside else _mate().global_position + Vector3(17, 0, 0)
	var ai := _hunter("hound", off)
	ai.set_physics_process(false)                                 # (it only stands there: nobody has been seen yet)
	ok("hides_without_being_told", await until(func(): return pe.state in ["hiding", "hidden"], 3.0) and not p.hiding, pe.state)
	ok("warns", "Hide" in w.hud.hint.text or "hide" in w.hud.hint.text, w.hud.hint.text)
	for i in 8:
		await frames(20)
		print("NOTE way %s %s at %s mate %s" % [pe.state, pe._place.get("h"), pe._place.get("at"), _mate().global_position])
	ok("gets_there", await until(func(): return pe.state == "hidden" and not pe._busy, 12.0), [pe.state, pe._place])
	var h = pe._place.get("h")
	ok("a_real_place", h != null, "%s, %.1f m from it" % [h.kind if h else "a corner", _mate().global_position.distance_to(ai.body.global_position)])
	if h:
		ok("out_of_sight", not _mate().visible or h.kind == "counter")
		ok("theirs", h.taken())
	for i in 10:
		await frames(30)
		print("NOTE %s %s mate %s player %s dog %.1f stay %.1f talk %s busy %s" % [pe.state, h.kind if h else "-", _mate().global_position, p.global_position, _mate().global_position.distance_to(ai.body.global_position), pe._stay, w.in_talk(), pe._busy])
	ok("stays_there", pe.state == "hidden")
	ai.body.global_position += Vector3(300, 0, 0)
	ok("comes_back", await until(func(): return pe.state == "" and w.survivors.follow.active, 9.0) and _mate().visible and _mate().collision_layer != 0, pe.state)


func _selfin() -> void:
	await _self(true)


func _crouch() -> void:
	await _out("Eddie")
	p.crouching = true
	p.set_physics_process(false)
	await frames(60)
	ok("bends_down_too", w.animators["Eddie"].crouch > 0.5)
	p.set_physics_process(true)
	# in the open, 6 m before its nose: seen though the player hides
	var ai := _hunter("hound", _mate().global_position + Vector3(-30, 0, 0))
	await frames(3)
	ai.told(_mate().global_position, false)
	p.hiding = true
	ok("looks_for_cover", await until(func(): return pe.state == "hidden", 9.0), pe.state)
	var at := _mate().global_position
	var hit: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(-3, 0.5, 0), at + Vector3(0, 0.5, 0), 1, [_mate().get_rid(), ai.body.get_rid(), p.get_rid()]))
	print("NOTE crouched at ", at, " cover ", not hit.is_empty(), " ", pe.report)
	ai.body.global_position = at + Vector3(-3.0, 0.1, 0)
	ai.body.rotation.y = PI * 0.5
	ai.state = "SEARCH"
	ai.prey = _mate()
	ok("seen_close_by", ai._can_see(3.0) or not hit.is_empty())
	p.hiding = false


func _ruth() -> void:
	var ai = await _seized("Ruth")
	pe.clock = 0.2
	ok("dead", await until(func(): return pe.report["lost"] == 1, 3.0))
	await frames(5)
	ok("both_gone", game.has_flag("rs_refused") and w.survivors.st()["companion"] == "" and load("res://game/world/who.gd").gone("Ruth") and load("res://game/world/who.gd").gone("Sarah"))
	ok("goes_on", ex.active() and w.death == null and p.controls_enabled)
	ok("body_lies", w.animators["Ruth"].downed == "drag")
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 4)
	await frames(200)
	ok("sarah_not_at_home", not w.animators["Sarah"].root.visible)
	ex.secure()
	await frames(60)
	ok("home", not ex.active() and not "Ruth" in w.shelter_roster() and not "Sarah" in w.shelter_roster() and w.survivors.NAMES.size() == 4, w.shelter_roster())
	ok("told", game.has_flag("rs_lost_told"))
	print("NOTE step ", game.current_step().get("id"), " ", game.current_step().get("text"))


func _eddie() -> void:
	await _seized("Eddie")
	pe.clock = 0.2
	ok("over", await until(func(): return w.death != null and w.death.is_inside_tree(), 6.0) and w.death.words == "EDDIE IS DEAD")
	await frames(240)
	ok("panel", not get_nodes_in_group("veil_choice_panel").is_empty() and not game.has_flag("rs_refused"))


func _left() -> void:
	await _seized("Sarah")
	p.global_position = w.market.global_transform * Vector3(0, 0.3, 4)
	await frames(30)
	ok("not_by_itself", ex.active())
	ex.secure()
	await frames(60)
	ok("left_to_it", pe.report["lost"] == 1 and game.has_flag("rs_refused") and not ex.active(), pe.report)


# ------------------------------------------------------------------ what has no mind: a Grimtalon, a tentacle out of the road
## Eddie stands with the player in the open street, and three of them come down for him.
func _dive(who: String) -> Node:
	await _out(who)
	ex.st()["level"] = 0
	await frames(60)
	var b = load("res://game/world/bird_snatch.gd").new()
	w.add_child(b)
	b.setup(w)
	b.goes_for = "them"
	await until(func(): return not w.in_talk() and not w.conversing and not root.get_node("Dialogue").is_busy(), 14.0)      # (what is said at the doors)
	ok("can", pe.exposed() and b.can_start(), [pe.exposed(), p.controls_enabled, w.conversing, root.get_node("Dialogue").is_busy(), w._outdoors()])
	if not p.force_crouch:
		p.global_position = _mate().global_position + Vector3(9, 0, 0)      # (not next to them: else the pulling begins at once)
	b.trigger()
	return b


func _bird(up_to := "good") -> void:
	var h: float = p.health
	var b = await _dive("Eddie")
	var a := _mate().global_position
	ok("takes_them", await until(func(): return pe.active(), 4.0) and b.report["took"] == 1, b.report)
	ok("not_the_player", p.health == h)
	var t: Node = pe.by
	p.global_position = a + Vector3(12, 0, 0)                      # (out of reach for now)
	pe.auto = up_to
	await frames(100)
	var g := t.body.grip_point() as Vector3
	var sh: Vector3 = w.animators["Eddie"].shoulders()
	ok("by_the_shoulders", g.distance_to(sh) < 0.45, "%.2f" % g.distance_to(sh))
	ok("off_the_ground", _mate().global_position.y > 0.4 and _mate().global_position.y < 1.6 and _mate().global_position.distance_to(a) > 0.8, "%s from %s" % [_mate().global_position, a])
	ok("said", pe._sheet.visible)
	p.global_position = _mate().global_position * Vector3(1, 0, 1) + Vector3(1.0, 0.3, 0.6)
	ok("pulled", await until(func(): return pe._pulling, 2.0))
	ok("saved", await until(func(): return not pe.active(), 9.0), pe.state)
	await frames(50)
	ok("on_the_ground", absf(_mate().global_position.y) < 0.3 and absf(_mate().rotation.x) < 0.01, _mate().global_position)
	ok("bird_leaves", not is_instance_valid(t) or t.body.mode == "retire")
	ok("hurt", w.survivors.health("Eddie") in ["injured", "serious"])
	await until(func(): return w.survivors.follow.active, 8.0)
	await frames(90)
	ok("up_and_follows", w.survivors.follow.active and w.animators["Eddie"].downed == "" and w.animators["Eddie"].hang == 0.0 and _mate().collision_layer != 0 and p.controls_enabled)


func _birdduck() -> void:
	await _dive_low()
	ok("they_pass", not pe.active() and pe.report["seized"] == 0)


func _dive_low() -> void:
	p.force_crouch = true
	var b = await _dive("Eddie")
	ok("eddie_low_too", await until(func(): return w.animators["Eddie"].crouch > 0.5, 1.2))
	ok("ducked", await until(func(): return b.report["ducked"] == 1, 4.0), b.report)
	p.force_crouch = false


func _birdshot() -> void:
	await _dive("Marcus")
	await until(func(): return pe.active(), 4.0)
	p.global_position = _mate().global_position + Vector3(10, 0, 0)
	await frames(40)
	var bird: Node3D = pe.by.body
	var eye: Vector3 = p.camera.global_position
	var d := bird.global_position + Vector3(0, 0.6, 0) - eye
	p.set_yaw_pitch(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await frames(2)
	ok("can_be_aimed_at", w.sidearm._target(p.camera) == bird, w.sidearm._target(p.camera))
	w.sidearm._hit(bird)
	ok("shot_frees", await until(func(): return not pe.active(), 1.0) and pe.report["shot"] == 1, pe.report)
	ok("follows", await until(func(): return w.survivors.follow.active, 8.0))


func _birdlost() -> void:
	pe.auto = "bad"
	await _dive("Ruth")
	await until(func(): return pe.active(), 4.0)
	var b := _mate()
	p.global_position = b.global_position + Vector3(20, 0, 0)
	ok("dead", await until(func(): return pe.report["lost"] == 1, 13.0))
	await frames(150)
	ok("carried_up", b.global_position.y > 12.0, b.global_position)
	ok("gone", await until(func(): return not b.visible, 8.0) and load("res://game/world/who.gd").gone("Ruth") and w.survivors.st()["companion"] == "" and p.controls_enabled)


## A tentacle comes up beside whoever is with the player.
func _reach(who: String) -> Node:
	await _out(who, Vector3(72, 0.4, 0))
	ex.st()["level"] = 0
	w.survivors.follow.stop()
	await until(func(): return not w.in_talk() and not root.get_node("Dialogue").is_busy(), 14.0)
	_mate().global_position = Vector3(72, _mate().global_position.y, 0)
	p.global_position = Vector3(82, 0.4, 0)
	ex._tentacle = Node3D.new()
	w.add_child(ex._tentacle)
	ex._tentacle_rise(Vector3(67.6, 0.1, 0))
	ok("has_them", await until(func(): return pe.active(), 12.0), pe.state)
	return pe.by


func _tent() -> void:
	pe.auto = "good"
	var h: float = p.health
	var t = await _reach("Eddie")
	if not pe.active(): return
	var a: float = t._flat(_mate()).length()
	await frames(240)
	var b: float = t._flat(_mate()).length()
	ok("pulled_to_the_hole", b < a - 0.6 and w.animators["Eddie"].downed == "drag", "%.1f -> %.1f m" % [a, b])
	ok("tip_on_the_ankles", t.limb.tip().distance_to(_mate().global_position) < 0.8, "%.2f" % t.limb.tip().distance_to(_mate().global_position))
	ok("not_the_player", p.health == h)
	p.global_position = _mate().global_position + Vector3(0, 0.3, 1.2)
	ok("saved", await until(func(): return not pe.active(), 10.0), pe.state)
	ok("it_goes", await until(func(): return not is_instance_valid(t) and ex._tentacle == null, 5.0))
	ok("follows", await until(func(): return w.survivors.follow.active, 8.0) and absf(_mate().global_position.y) < 0.3, _mate().global_position)


func _tentshot() -> void:
	var t = await _reach("Marcus")
	if not pe.active(): return
	w.sidearm._hit(t.body)
	ok("shot_frees", await until(func(): return not pe.active(), 1.0) and pe.report["shot"] == 1, pe.report)
	ok("follows", await until(func(): return w.survivors.follow.active, 8.0))


func _tentlost() -> void:
	await _reach("Marcus")
	if not pe.active(): return
	var b := _mate()
	ok("the_end", await until(func(): return w.death != null, 16.0) and w.death.words == "MARCUS IS DEAD")
	ok("under_the_road", await until(func(): return not b.visible, 3.0))


## The player is nearer: it is the player it strikes, and it goes when its time is up.
func _tentyou() -> void:
	await _out("Eddie", Vector3(72, 0.4, 0))
	ex.st()["level"] = 0
	w.survivors.follow.stop()
	await until(func(): return not w.in_talk() and not root.get_node("Dialogue").is_busy(), 14.0)
	_mate().global_position = Vector3(84, _mate().global_position.y, 0)
	p.global_position = Vector3(72, 0.4, 0)
	var h: float = p.health
	ex._tentacle = Node3D.new()
	w.add_child(ex._tentacle)
	ex._tentacle_rise(Vector3(67.6, 0.1, 0))
	ok("strikes_the_player", await until(func(): return p.health < h, 12.0) and not pe.active(), "%.0f -> %.0f" % [h, p.health])
	p.health = 100.0
	p.global_position = Vector3(84, 0.4, 3)
	ok("it_goes", await until(func(): return ex._tentacle == null, 16.0))
