extends SceneTree
## The fear director (game/world/fear_director.gd): when it may act, what each place allows, that nothing appears or vanishes in view, that it changes nothing it should not.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/fear_director_test.gd
const CS := preload("res://game/chapters/chapter_select.gd")
var fails := 0
var game: Node
var w: Node
var f: Node


func ok(n: String, c: bool, info := "") -> void:
	if not c:
		fails += 1
	print("TEST ", n, " ", "PASS " if c else "FAIL ", info)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()
	create_timer(100.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _put(at: Vector3) -> void:
	w.player.global_position = at
	w.player.velocity = Vector3.ZERO
	await frames(20)


## The event at the first of these headings that allows it.
func _try(id: String) -> bool:
	for i in 12:
		if not f.prepare(id).is_empty():
			return await f.force(id)
		w.player.rotation.y += TAU / 12.0
		await frames(2)
	return false


func _free() -> bool:
	for i in 60 * 20:
		if f.free_play():
			return true
		if w.conversing or root.get_node("Dialogue").is_busy():
			root.get_node("Dialogue").call("skip") if root.get_node("Dialogue").has_method("skip") else null
		await process_frame
	return false


## A shape's whole visit: was it in view when it came, when it went, and how long was it there?
func _watch_shape() -> Dictionary:
	var n: Node3D = f._shape.get("node")
	if n == null:
		return {}
	var out := {"in_view_at_start": f._body_seen(n.global_position), "seen": 0, "t": 0, "jump": 0.0, "gone": false, "in_view_at_end": false}
	var was: Vector3 = n.global_position
	var vis := false
	var misty := false
	for i in 60 * 40:
		await process_frame
		out["t"] = i
		if not is_instance_valid(n) or n.is_queued_for_deletion() or f._shape.is_empty():
			out["gone"] = true
			out["in_view_at_end"] = vis and not misty
			break
		vis = f._body_seen(n.global_position)
		misty = f._in_the_mist(n.global_position)
		out["seen"] += 1 if f._seen(n.global_position) else 0
		out["jump"] = maxf(out["jump"], n.global_position.distance_to(was))
		was = n.global_position
		if f._shape["mode"] == "watcher" and i > 30:          # the player turns towards it, as one does
			var d: Vector3 = n.global_position - w.player.global_position
			w.player.rotation.y = rotate_toward(w.player.rotation.y, atan2(-d.x, -d.z), 0.05)
	return out


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	CS.prepare(game, 8)
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	await frames(300)
	f = w.fear
	f.enabled = false                                       # (one at a time first)
	ok("free_play_in_shelter", await _free() and f.in_shelter())
	ok("steps_on_the_roof", await _try("steps_above"), str(f.report))
	ok("quiet_shelter", not "door" in f.IN_SHELTER and not "knock" in f.IN_SHELTER)
	# when it must keep still
	w.conversing = true
	ok("not_in_a_talk", not f.free_play())
	w.conversing = false
	w.player.controls_enabled = false
	ok("not_in_a_scene", not f.free_play())
	w.player.controls_enabled = true
	game.flags["ch11_attack_started"] = true
	ok("not_in_a_set_piece", not f.free_play())
	game.flags.erase("ch11_attack_started")
	# ---- a house
	var house: Node3D = w.get_node("Residential/Houses/HOUSE_04")
	var doors: Array = get_nodes_in_group("veil_door").filter(func(d): return house.is_ancestor_of(d) and f._is_room_door(d))
	ok("house_doors", doors.size() >= 2, "%d" % doors.size())
	var d: Interactable = null
	var stood := false
	for c in doors:                                         # a door with floor on one side of it
		for s in [1.3, -1.3]:
			for ax in [Vector3.RIGHT, Vector3.BACK]:
				var at: Vector3 = c.focus_point() + house.global_basis * (ax * s)
				var h: Dictionary = f._ray(at, at - Vector3(0, 2.5, 0))
				if not stood and not h.is_empty() and f._roofed(h["position"]) and w._stand_clear(h["position"] + Vector3(0, 0.05, 0)):
					await _put(h["position"] + Vector3(0, 0.05, 0))
					d = c
					stood = true
	ok("in_a_house", stood and await _free() and not f.in_shelter() and f._roofed(w.player.global_position))
	await create_timer(1.2).timeout
	f._learn_doors()
	ok("door_never_touched_stays_shut", f.prepare("door").is_empty())
	d.interact(w.player)
	await frames(60)
	d.interact(w.player)
	await frames(60)
	ok("shut_by_the_player", not d.is_open and float(f._doors.get(d, 0.0)) > 0.0)
	# away from it, its back to it
	var away: Vector3 = (w.player.global_position - d.focus_point()) * Vector3(1, 0, 1)
	for k in 30:
		if w._stand_clear(w.player.global_position + away.normalized() * 0.2) and d.focus_point().distance_to(w.player.global_position + Vector3(0, 1, 0)) < 3.6:
			w.player.global_position += away.normalized() * 0.2
	w.player.rotation.y = atan2(-away.x, -away.z)
	await frames(20)
	ok("knock", await f.force("knock"), "%.1f m" % d.focus_point().distance_to(w.player.global_position))
	var state: Variant = game.world_state.get(d.state_key)
	var opened: bool = await f.force("door")
	await frames(60)
	ok("door_stands_open", opened and d.is_open and not w.on_screen(d.focus_point()), str(state))
	ok("only_once", f.prepare("door").is_empty())
	ok("steps_above_house", await f.force("steps_above"))
	ok("scrape", await f.force("scrape"))
	ok("window", await f.force("window"))
	var fl := get_first_node_in_group("veil_flashlight")
	if fl != null:
		fl.set_on(true)
		ok("torch_dies", await f.force("flashlight") and fl.on)
		var dark := 0
		for i in 200:
			await process_frame
			dark += 0 if fl.spot.visible else 1
		ok("torch_comes_back", dark > 20 and fl.spot.visible, "%d frames dark" % dark)
	else:
		ok("torch_dies", false, "no flashlight")
	# ---- the street
	var n_cross := 0
	var n_watch := 0
	var bad: Array = []
	for at in [Vector3(12, 0.3, -23), Vector3(-20, 0.3, -5), Vector3(30, 0.3, -50), Vector3(45, 0.3, -20)]:
		await _put(at)
		await _free()
		for id in ["crossing", "watcher"]:
			if await _try(id):
				var r := await _watch_shape()
				if id == "crossing":
					n_cross += 1
				else:
					n_watch += 1
				if r.get("in_view_at_start", true) or r.get("in_view_at_end", true) or not r.get("gone", false) or r.get("jump", 9.0) > 0.5 or r.get("seen", 0) < 10:
					bad.append([id, at, r])
				print("  ", id, " ", at, " ", r)
	ok("crossings", n_cross >= 2, "%d of 4 places" % n_cross)
	ok("watchers", n_watch >= 2, "%d of 4 places" % n_watch)
	f._rest_until = 0.0
	# ---- the owner's rule: it has seen them, and it comes
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	f.attacks = true
	for id in ["watcher", "crossing"]:
		var done := false
		for at in [Vector3(12, 0.3, -23), Vector3(-20, 0.3, -5), Vector3(30, 0.3, -50), Vector3(45, 0.3, -20)]:
			await _put(at)
			await _free()
			var had := int(f.report.get("attack", 0))
			if not await _try(id):
				continue
			for i in 60 * 30:
				await process_frame
				if not f._shape.is_empty() and f._shape["mode"] == "watcher" and i > 30:
					var dv: Vector3 = f._shape["node"].global_position - w.player.global_position
					w.player.rotation.y = rotate_toward(w.player.rotation.y, atan2(-dv.x, -dv.z), 0.05)
				if int(f.report.get("attack", 0)) > had and w.player.controls_enabled:
					done = true
					break
			if done:
				break
		ok(id + "_attacks", done and w.player.health > 0.0 and w.player.look_enabled, str(f.report))
	f.attacks = false
	ok("never_appears_or_vanishes_in_view", bad.is_empty(), str(bad))
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
