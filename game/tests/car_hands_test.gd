extends SceneTree
## THE VEIL - the car repair worked by hand (game/minigames/hand_task.gd through game/world/car_quest.gd) with real mouse events: a robot hand that only uses what a player sees (the ring, the way, the dial).
## Every job can be done, in a sensible time; what it holds is on the screen and in front of nothing solid; mistakes cost what they should; [S] gives everything back.
var fails := 0
var w: Node
var q: Node
var ex: Node
var p: CharacterBody3D
var seen := {}
var mis := ""                                    ## what the robot does wrong on purpose
var busy_t := 0.0


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _btn(h: Node, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	h._input(e)


func _move(h: Node, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = at - h._mouse
	h._input(e)


## What is drawn between the eye and a point ("" when nothing is).
func _behind(a: Vector3, b: Vector3) -> String:
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if String(m.get_path()).contains("Mist") or not m.is_visible_in_tree() or m.mesh == null or not (m.global_transform * m.get_aabb()).grow(0.01).intersects_segment(a, b):
			continue
		var inv := m.global_transform.affine_inverse()
		var f := m.mesh.get_faces()
		var la := inv * a
		var lb := inv * b
		for i in range(0, f.size(), 3):
			if Geometry3D.segment_intersects_triangle(la, lb, f[i], f[i + 1], f[i + 2]) != null:
				return String(m.get_path()).trim_prefix("/root/World/")
	return ""


var _a := 0.0
var _pick := 0


func _hand(h: Node, t: float) -> void:
	var j: Dictionary = h._job
	if j.is_empty() or h._k < 1.0:
		return
	var title := String(j["title"])
	var at: Vector2 = h.px(j["at"])
	var size: Vector2 = root.get_visible_rect().size
	var fresh := not seen.has(title)
	if fresh:
		seen[title] = {"on_screen": Rect2(Vector2(20, 20), size - Vector2(40, 110)).has_point(at), "at": at, "secs": 0.0, "free": true}
		var block := _behind(p.camera.global_position, p.camera.global_position.lerp(j["at"], 0.88))
		seen[title]["free"] = block == ""
		if block != "":
			seen[title]["at"] = block
	seen[title]["secs"] += t
	if j.get("click", false):
		_move(h, at)
		_btn(h, at, true)
		_btn(h, at, false)
	elif j.has("dial"):
		var hold: bool = j["dial"] < j["lo"] + 0.06 if mis != "flood" else true
		if mis == "flood" and h.report["floods"] > 0:
			mis = ""
		if hold != h._held:
			_btn(h, size * 0.5, hold)
	elif j.has("noise"):
		var on: bool = j["noise"] < 0.7 if h._down else j["noise"] < 0.2
		if mis == "loud":
			on = true
		if on != h._down:
			_btn(h, size * 0.5, on)
	elif j.has("pour"):
		var side: float = j.get("side", 0.0)
		_move(h, h._mouse.lerp(Vector2(clampf(h._mouse.x - side * 40.0, at.x - 200, at.x + 200) if mis != "spill" else at.x + 180.0, at.y), 1.0))
		if j.get("bad", false) and absf(side) < 0.3 and mis == "" and h._down:            # it slops: ease off
			_btn(h, h._mouse, false)
		elif not h._down and not j.get("bad", false):
			_btn(h, h._mouse, true)
	elif j.has("pick"):
		var i := _pick if mis == "pick" else 2
		_move(h, h.px(j["pick"][i]))
		_btn(h, h._mouse, true)
		_btn(h, h._mouse, false)
		_pick += 1
		if _pick > 1:
			mis = ""
	elif j.has("spots"):
		if not h._down:
			_move(h, at)
			_btn(h, at, true)
			return
		var right := 1 if title.contains("BLACK") else 0
		if mis == "spark":
			right = 1 - right
		var to: Vector2 = h.px(j["spots"][right])
		if at.distance_to(to) > 6.0:
			_move(h, h._mouse.move_toward(to, 900.0 * t))
		else:
			_btn(h, h._mouse, false)
			if mis == "spark":
				mis = ""
	elif j.has("round"):
		if not h._down:
			_move(h, at + Vector2(60, 0))
			_btn(h, h._mouse, true)
			_a = 0.0
		_a += TAU * 1.4 * t * float(j["round"])                      # (the way the arrows go: loose is to the left)
		_move(h, at + Vector2.from_angle(_a) * 60.0)
	elif j.has("way"):
		if not h._down:
			_move(h, at)
			_btn(h, at, true)
			return
		var f: Callable = j["way"]
		var s: float = j["share"]
		var d: Vector2 = (h.px(f.call(minf(s + 0.12, 1.0))) - h.px(f.call(minf(s + 0.12, 1.0) - 0.12)))
		d = d.normalized() if d.length() > 1.0 else Vector2.UP
		if j.has("jam"):
			d = d.orthogonal() * signf(sin(Time.get_ticks_usec() * 0.0 + h._t * 20.0))
		_move(h, h._mouse + d * 420.0 * t)


func _do(f: Callable, most := 60.0) -> void:
	ex.st()["active"] = true
	ex.st()["went_out"] = false
	var over := [false]
	(func():
		await f.call()
		over[0] = true).call()
	busy_t = 0.0
	await process_frame
	while (not over[0] or q.busy) and busy_t < most:
		await process_frame
		busy_t += 1.0 / 60.0
		var h := w.get_node_or_null("HandTask")
		if h != null:
			_hand(h, 1.0 / 60.0)


func _run() -> void:
	var game := root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	load("res://game/chapters/setups/dev_chapter7.gd").prepare(game)
	game.world_state["supply_grace"] = true
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 150:
		await physics_frame
	p = w.player
	ex = w.expedition
	q = ex.quest
	load("res://game/world/car_quest.gd").auto_grab = true
	game.set_flag("vehicle_found")
	p.health = 100.0
	var at := func(site: String, local: Vector3) -> void:
		var x: Transform3D = (q.sites[site]["root"] as Node3D).global_transform
		var g: Vector3 = x * local
		p.global_position = Vector3(g.x, p.global_position.y, g.z)
		var h2: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(g.x, 2.0, g.z), Vector3(g.x, -1, g.z), 1, [p.get_rid()]))
		p.global_position.y = (h2["position"] as Vector3).y + 0.02 if h2 else 0.15
		p.velocity = Vector3.ZERO
	# ---- the can
	at.call("fuel_can", Vector3(0.9, 0, 0.6))
	mis = "loud"
	var M = load("res://game/encounters/moments.gd")
	M.auto_on_you = "good"
	await _do(q._take_gas)
	ok("too_loud_and_it_is_on_you", int(M.of(w).report.get("on_you", 0)) == 1 and bool(M.of(w).report.get("on_you_won", false)) and not q.acquired("fuel_can"), "filled %.2f" % float(q.part_state("fuel_can").get("filled", 0)))
	ok("too_loud_is_told", int(q.part_state("fuel_can").get("loud", 0)) >= 1)
	mis = ""
	await _do(q._take_gas)
	ok("quiet_and_nothing_comes", int(M.of(w).report.get("on_you", 0)) == 1)
	ok("can_filled", q.acquired("fuel_can") and p.controls_enabled, "%.0f s" % busy_t)
	# ---- the battery: stopped with [S], then done
	at.call("car_battery", Vector3(0.35, 0, -3.25))
	var cam0: Vector3 = p.camera.position
	q._battery_inspect()
	for i in 90:
		await process_frame
	w.get_node("HandTask").quit = true
	for i in 60:
		await process_frame
	ok("stop_gives_back", not q.busy and p.controls_enabled and p.camera.position.distance_to(cam0) < 0.01 and w.get_node_or_null("HandTask") == null)
	await _do(q._battery_inspect)
	ok("battery_out", q.acquired("car_battery"), "%.0f s" % busy_t)
	ok("the_leg", q.grabs == 1 and p.controls_enabled and p.camera.position.distance_to(cam0) < 0.02, str(p.camera.position - cam0))
	# ---- the fuse
	at.call("car_fuse", Vector3(-1.5, 0, -0.4))
	q.part_state("car_fuse")["inspected"] = true
	await _do(q._fuse_door)
	mis = "pick"
	await _do(q._fuse_panel)
	ok("fuse_out_and_horn", q.acquired("car_fuse") and q.horn > 0.5 and q.horn < 6.0, "%.0f s, horn %.1f s" % [busy_t, q.horn])
	# ---- the relay
	at.call("starter_relay", Vector3(-0.45, 0, -3.3))
	await _do(q._take_relay)
	ok("relay_out", q.acquired("starter_relay"), "%.0f s" % busy_t)
	# ---- the car: the wrong clamp first; some of the petrol beside it
	p.global_position = w.sedan.global_transform * Vector3(-2.0, 0.2, -2.0)
	p.health = 100.0
	mis = "spark"
	await _do(ex._fit.bind("car_battery"))
	ok("battery_in", ex.installed("car_battery") and p.health < 100.0 and p.health > 90.0, "%.0f s, health %.0f" % [busy_t, p.health])
	await _do(ex._fit.bind("car_fuse"))
	await _do(ex._fit.bind("starter_relay"))
	ok("fuse_and_relay_in", ex.installed("car_fuse") and ex.installed("starter_relay"))
	mis = "spill"
	await _do(ex._fit.bind("fuel_can"))
	ok("spilt_is_gone", ex.installed("fuel_can") and w.sedan.fuel < 0.25, "fuel %.2f" % w.sedan.fuel)
	mis = ""
	game.add_item("fuel_can")
	await _do(q.install.bind("fuel_can"))
	ok("poured_well", q.poured > 0.85, "%.2f in %.0f s" % [q.poured, busy_t])
	mis = "flood"
	await _do(ex.start_engine)
	ok("engine_runs", game.has_flag("vehicle_repaired"), "%.0f s" % busy_t)
	var bad: Array = []
	var slow: Array = []
	for k in seen:
		if not seen[k]["on_screen"] or not seen[k]["free"]:
			bad.append([k, seen[k]["at"], seen[k]["free"]])
		if seen[k]["secs"] > 22.0:
			slow.append([k, seen[k]["secs"]])
	ok("all_in_view", bad.is_empty() and seen.size() >= 14, "%d jobs %s" % [seen.size(), str(bad)])
	ok("none_drags_on", slow.is_empty(), str(slow))
	ok("hands_free", p.controls_enabled and p.look_enabled and p.camera.position.distance_to(cam0) < 0.02)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
