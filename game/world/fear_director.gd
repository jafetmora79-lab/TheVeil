extends Node
## THE VEIL - the fear director (scare plan, step 1). One instance, a child of the world (`world.fear`), from the first night (p3_doors_shut) on.
##
## The quiet stretches are not safe. Every 40 - 95 s of FREE play (never in a talk, a scene, a menu, a struggle, a chase, the car or the set-piece attacks) the world goes
## quiet (Sfx.hush), and then one small wrong thing happens - or nothing at all (one time in four: the quiet itself must not be a promise).
## What can happen depends on where the player is and is checked against the real room (rays, doors, who stands where):
##   steps_above   slow steps cross the ceiling and stop right over the player
##   scrape        something drags / shifts close behind
##   follow        steps behind the player that go on for two more after they stop (only when nobody follows them)
##   knock         three knocks on a shut door close by (likelier on the one the player has just shut)
##   door          a door the PLAYER opened and shut stands open again (out of view, never a story / locked / shop door)
##   window        a pane rattles
##   crossing      a Skitter's shape runs across the end of the view, from cover to cover (through a window too) - and out in the open it has seen the player, too: it comes from behind a moment later
##   watcher       one stands still just outside the view; a second after it is seen it comes at them
##   flashlight    the torch dies for a second or two; sometimes something chitters in the dark
## The owner's rule: what shows itself within reach attacks (moments.gd: charge / on_you: clicked off, it costs health, never the life). So `crossing` and `watcher` out of doors end in an attack, with at least
## ATTACK_REST between two; only what is seen through a window of a shut house passes by. Nothing else here hurts or takes the controls, and nothing touches the story state (an opened door is stored like
## any door). No event comes back within the next three.
## Nothing appears or vanishes in plain sight. Between them, far sounds now and then, mostly from behind (these replace the score's random ones).

const SKITTER := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const GAP := Vector2(40.0, 95.0)
const SHELTER_GAP := 1.8                         ## the shelter is where one breathes: rarer there
const NOTHING := 0.25
const WEIGHT := {"steps_above": 1.2, "scrape": 1.0, "follow": 1.2, "knock": 1.0, "door": 1.6, "window": 0.6, "crossing": 1.2, "watcher": 1.3, "flashlight": 0.9}
const IN_SHELTER := ["steps_above", "window", "crossing", "flashlight"]
## A set piece runs from its first flag to its second ("" = for good): nothing extra in there.
const SET_PIECES := [["slow_mist_seen", "slow_mist"], ["ch6_hound_encounter_started", "ch6_hound_encounter_complete"], ["ch8_attack_started", "ch8_entrance_secured"], ["ch9_warning_started", "ch9_escaped"],
	["ch11_attack_started", "ch11_escaped"], ["ch12_noah_door", "ch12_noah_home"], ["ch12_chase_started", "ch12_door_secured"], ["ch13_gate_open", "ch13_in_passage"], ["ch13_entrance_open", "ch13_run_done"], ["ch10_ground_started", "ch10_ground_done"], ["ch10_drive_offer", "ch10_drive_done"], ["ch14_siege_started", "ch14_safe"], ["ch15_set_out", "ch15_in_passage"],
	["ch15_chamber_reached", ""]]

var world: Node
var enabled := true
var pace := 1.0                                  ## how fast the clock runs (launch with `-- fear_fast`: five times as often, for testing)
var report := {"nothing": 0, "far": 0}             ## tests: event id -> how often
var last := ""
var _next := 30.0
var _far := 20.0
var _busy := false
var _recent: Array = []
var _doors := {}                                  ## door Interactable -> the time the player shut it
var _known := {}
var _scan := 0.0
var _t := 0.0
var _shape := {}                                  ## the crossing / watching creature
var _scene: PackedScene
var _path := ""
var _glass: Array[RID] = []
const ATTACK_REST := 200.0
var attacks := DisplayServer.get_name() != "headless"      ## (the robots of the chapter tests are left alone; fear_director_test turns it on)
var _rest_until := 0.0


func setup(w: Node) -> void:
	world = w
	if "fear_fast" in OS.get_cmdline_user_args():
		pace = 5.0
	_path = VeilMeshyNpcs.monster_scene(SKITTER)
	ResourceLoader.load_threaded_request(_path)       # (no hitch when the first one runs by)
	for b in w.find_children("GlassPanes*", "StaticBody3D", true, false):
		_glass.append((b as StaticBody3D).get_rid())


func _exit_tree() -> void:
	if _scene == null and _path != "":
		ResourceLoader.load_threaded_get(_path)


func _process(delta: float) -> void:
	if world == null:
		return
	_t += delta
	_shape_tick(delta)
	if not enabled:
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_learn_doors()
	if _busy or not free_play():
		return
	_far -= delta
	if _far <= 0.0:
		_far = randf_range(30.0, 75.0)
		_far_sound()
	_next -= delta * pace * often() / (SHELTER_GAP if in_shelter() else 1.0)
	if _next <= 0.0:
		_next = randf_range(GAP.x, GAP.y)
		_run()


# ------------------------------------------------------------------ when
## Settings > Scare intensity.
static func often() -> float:
	return [0.5, 1.0, 1.6][clampi(int(Game.settings.get("scare", 1)), 0, 2)]


func free_play() -> bool:
	if not Game.has_flag("p3_doors_shut") or not world._world_live or get_tree().paused:
		return false
	var p: Node3D = world.player
	if p == null or not p.visible or not p.controls_enabled or p.health <= 0.0 or world.in_car or world.conversing or world._encounter_running:
		return false
	if Dialogue.is_busy() or Sfx.struggling or world.hud.is_paused() or world.screen_dark():
		return false
	if world.shop_merch != null and world.shop_merch.inspecting != null:
		return false
	var cine = world.get("_cine")
	if cine != null and is_instance_valid(cine):
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam != p.camera:
		return false
	for s in SET_PIECES:
		if Game.has_flag(s[0]) and (s[1] == "" or not Game.has_flag(s[1])):
			return false
	for h in get_tree().get_nodes_in_group("veil_hunter"):
		var b = h.get("body")
		var n: Node3D = b if is_instance_valid(b) and b is Node3D else h as Node3D
		if n != null and n.is_visible_in_tree() and n.global_position.distance_to(p.global_position) < 45.0:
			return false
	return true


func in_shelter() -> bool:
	return not world._outdoors()


func _run() -> void:
	_busy = true
	var ids: Array = WEIGHT.keys().filter(func(k): return not (k in ["crossing", "watcher"] and _t < _rest_until and not _roofed(world.player.global_position)) and not k in _recent and (not in_shelter() or k in IN_SHELTER))
	var plan := {}
	while not ids.is_empty() and plan.is_empty():          # the first one that this place really allows
		var id := _pick(ids)
		ids.erase(id)
		plan = prepare(id)
	var quiet := randf_range(2.5, 5.0)
	Sfx.hush(quiet + 2.5)
	await _wait(quiet)
	if free_play():
		if plan.is_empty() or randf() < NOTHING:
			report["nothing"] += 1                         # it was nothing. This time.
		else:
			await play(prepare(plan["id"]))                # (the player has moved since: looked up afresh)
	_busy = false


## Tests and review: one event now, whatever the clock says. False: this place does not allow it.
func force(id: String) -> bool:
	var plan := prepare(id)
	if plan.is_empty():
		return false
	_busy = true
	await play(plan)
	_busy = false
	return true


func _pick(ids: Array) -> String:
	var sum := 0.0
	for k in ids:
		sum += _weight(k)
	var r := randf() * sum
	for k in ids:
		r -= _weight(k)
		if r <= 0.0:
			return k
	return ids[-1]


func _weight(k: String) -> float:
	var f := 1.0
	if k in ["knock", "door"] and _doors.values().any(func(t): return t > 0.0 and _t - t < 60.0):
		f = 2.5                                            # a door just shut: that is the one
	return float(WEIGHT[k]) * f


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


# ------------------------------------------------------------------ what this place allows ({} = not here)
func prepare(id: String) -> Dictionary:
	var out := {}
	var at: Vector3 = world.player.global_position
	match id:
		"steps_above":
			var c := ceiling_over(at)
			if c < INF:
				out = {"y": c + 0.3}
		"scrape":
			out = {"at": _behind(randf_range(2.5, 4.0))}
		"follow":
			if _company(9.0).is_empty():
				out = {"ok": true}
		"knock":
			var best: Interactable = null
			for d in get_tree().get_nodes_in_group("veil_door"):
				if _shut_door(d, 2.0, 8.0) and (best == null or float(_doors.get(d, 0.0)) > float(_doors.get(best, 0.0))):
					best = d
			if best != null:
				out = {"door": best}
		"door":
			for d in _doors:
				if is_instance_valid(d) and float(_doors[d]) > 0.0 and _shut_door(d, 2.2, 16.0) and not world.on_screen((d as Interactable).focus_point()):
					out = {"door": d}
		"window":
			if _roofed(at) and at.y > -15.0:
				out = {"at": _behind(randf_range(4.0, 6.0)) + Vector3(0, 0.6, 0)}
		"crossing":
			out = _plan_crossing()
		"watcher":
			out = _plan_watcher()
		"flashlight":
			var f := get_tree().get_first_node_in_group("veil_flashlight")
			if f != null and f.on and not _drawn():
				out = {"torch": f}
	if not out.is_empty():
		out["id"] = id
	return out


func play(plan: Dictionary) -> void:
	if plan.is_empty():
		report["nothing"] += 1
		return
	var id: String = plan["id"]
	last = id
	report[id] = int(report.get(id, 0)) + 1
	_recent.append(id)
	if _recent.size() > 3:
		_recent.pop_front()
	match id:
		"steps_above":
			await _steps_above(float(plan["y"]))
		"scrape":
			Sfx.bank_at(["te_search", "cr_creak", "sk_stalk"].pick_random(), plan["at"], -7.0, 3.5)
		"follow":
			await _follow()
		"knock":
			var d: Interactable = plan["door"]
			var n := 3 if randf() < 0.8 else 1
			for i in n:
				if is_instance_valid(d) and not d.is_open:
					Sfx.knock_at(d.focus_point(), 5.0)
				await _wait(0.62 if i < n - 2 else 0.95)
		"door":
			var d: Interactable = plan["door"]
			_doors[d] = 0.0
			d.set_open(true)
			Sfx.play("door_open", d.focus_point(), 1.0, 0.72)
		"window":
			Sfx.bank_at("ev_window", plan["at"], -4.0, 5.0)
		"crossing", "watcher":
			_spawn_shape(plan)
		"flashlight":
			plan["torch"].fail(randf_range(1.1, 2.0))
			if randf() < 0.5:
				await _wait(0.6)
				Sfx.bank_at("sk_chitter", _behind(3.0), -6.0, 3.5)


# ------------------------------------------------------------------ sounds
func _behind(dist: float) -> Vector3:
	var cam: Camera3D = world.player.camera
	var a := randf_range(-0.7, 0.7)
	var d := (cam.global_basis.z * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, a)
	return world.player.global_position + d * dist + Vector3(0, 0.5, 0)


func _steps_above(y: float) -> void:
	var p: Node3D = world.player
	var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var n := randi_range(5, 7)
	for i in n:
		if not free_play():
			return
		var off := d * 0.8 * float(n - 1 - i)                  # the last one is right overhead
		Sfx.play("step", Vector3(p.global_position.x, y, p.global_position.z) + off, 7.0, randf_range(0.5, 0.58))
		if i % 3 == 1:
			Sfx.play_creak(Vector3(p.global_position.x, y, p.global_position.z) + off, -7.0)
		await _wait(randf_range(0.7, 0.85))


func _follow() -> void:
	var p: Node3D = world.player
	var after := 0
	var t := 0.0
	var walked := 0
	while t < 14.0 and after < 2:
		if not free_play():
			return
		var moving: bool = (p.velocity * Vector3(1, 0, 1)).length() > 1.0
		if moving and walked < 12:
			walked += 1
		elif walked >= 3:
			after += 1                                         # the player has stopped. It has not, quite.
		if moving or after > 0:
			Sfx.play("step", _behind(3.6) - Vector3(0, 0.5, 0), 0.0, randf_range(0.7, 0.78))
		await _wait(0.56)
		t += 0.56


func _far_sound() -> void:
	report["far"] += 1
	var at := _behind(1.0)
	var flat: Vector3 = (at - world.player.global_position) * Vector3(1, 0, 1)
	at = world.player.global_position + flat.normalized() * randf_range(28.0, 55.0)
	if _roofed(world.player.global_position):
		if randf() < 0.5:
			Sfx.play_creak(world.player.global_position + flat.normalized() * 6.0 + Vector3(0, 1, 0), -12.0)
		else:
			Sfx.bank_at("ev_metal", world.player.global_position + flat.normalized() * 14.0, -13.0, 14.0)
		return
	match randi() % 5:
		0, 1:
			Sfx.bank_at("hound_distant", at, -6.0, 24.0)
		2:
			Sfx.bank_at("co_distant", at + Vector3(0, 12, 0), -3.0, 40.0)
		3:
			Sfx.bank_at("ev_roof", at, -9.0, 18.0)
		_:
			Sfx.bank_at("ev_unknown", at, -8.0, 20.0)


# ------------------------------------------------------------------ doors
## Which doors has the player shut with their own hands? Only those may come open again.
func _learn_doors() -> void:
	var p: Vector3 = world.player.global_position
	for n in get_tree().get_nodes_in_group("veil_door"):
		var d := n as Interactable
		if d == null or _known.has(d.get_instance_id()) or d.global_position.distance_to(p) > 8.0:
			continue
		_known[d.get_instance_id()] = true
		d.used.connect(func(by):
			if by == world.player:
				_doors[d] = 0.0 if d.is_open else _t)


func _is_room_door(d: Interactable) -> bool:
	return d.label.to_lower().contains("door") and d.target != null and d.target.name.begins_with("INT_Door") and not d.redirect.is_valid()


func _shut_door(n: Node, near: float, far: float) -> bool:
	var d := n as Interactable
	if d == null or d.is_open or not d.is_visible_in_tree() or not _is_room_door(d) or d.lock_check.is_valid() or not world.point_outdoors(d.global_position, 1.0):
		return false
	var at := d.focus_point()
	var gap := at.distance_to(world.player.global_position + Vector3(0, 1, 0))
	if gap < near or gap > far:
		return false
	return not get_tree().get_nodes_in_group("veil_survivor").any(func(s): return s.is_visible_in_tree() and s.global_position.distance_to(at) < 2.5)


# ------------------------------------------------------------------ the shape
func _company(r: float) -> Array:
	return get_tree().get_nodes_in_group("veil_survivor").filter(func(s): return s.is_visible_in_tree() and s.global_position.distance_to(world.player.global_position) < r)


func _drawn() -> bool:
	var sa := get_tree().get_first_node_in_group("veil_sidearm")
	return sa != null and sa.drawn()


func _ray(a: Vector3, b: Vector3, through_glass := false) -> Dictionary:
	var ex: Array[RID] = [world.player.get_rid()]
	if through_glass:
		ex.append_array(_glass)
	return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, ex))


func _roofed(p: Vector3) -> bool:
	return ceiling_over(p) < INF


var _houses: Array = []


## The height of the ceiling over this spot (INF: open sky). Ceilings and roofs have no collision: the houses' floor plans, the shops and the
## underground sets say it.
func ceiling_over(p: Vector3) -> float:
	if p.y < -15.0:
		return p.y + 3.0                                      # the tunnels, the station, the chamber
	if not world.point_outdoors(p):
		return p.y + 4.0
	if _houses.is_empty():
		_houses = world.get_node("Residential/Houses").get_children().filter(func(h): return h is Node3D and (h.get_meta("veil_house", {}) as Dictionary).has("rooms"))
	for h in _houses:
		if not is_instance_valid(h) or h.global_position.distance_to(p) > 30.0:
			continue
		var l: Vector3 = h.to_local(p)
		for r in (h.get_meta("veil_house") as Dictionary)["rooms"]:
			if r.get("type", "") == "porch":
				continue
			var rc: Array = r["rect"]
			var y := float(r.get("floor_y", 0.6))
			if l.x > float(rc[0]) and l.x < float(rc[2]) and l.z > float(rc[1]) and l.z < float(rc[3]) and l.y > y - 0.6 and l.y < y + 2.4:
				return h.to_global(Vector3(l.x, float(r.get("ceil_y", y + 2.6)), l.z)).y
	return INF


## The open ground at this spot (INF: a roof, a drop, something standing there, indoors).
func _ground(p: Vector3) -> Vector3:
	var y: float = world.player.global_position.y
	var h := _ray(Vector3(p.x, y + 1.6, p.z), Vector3(p.x, y - 3.0, p.z))
	if h.is_empty() or (h["normal"] as Vector3).y < 0.8:
		return Vector3.INF
	var g: Vector3 = h["position"]
	return Vector3.INF if _roofed(g) else g


## Can the player see something the size of a Skitter at this spot right now?
func _seen(p: Vector3) -> bool:
	var cam: Camera3D = world.player.camera
	if not cam.is_position_in_frustum(p + Vector3(0, 0.5, 0)) and not cam.is_position_in_frustum(p + Vector3(0, 1.1, 0)):
		return false
	return _in_line(p)


## Any part of it, its legs too, not only the middle: what decides that it may come or go. (Its middle was behind a corner while the legs still stuck out, and it went out like a lamp.)
const BODY := 0.8


func _body_seen(p: Vector3, turned := false) -> bool:       # turned: wherever the player may be looking by then
	if (_in_line(p) if turned else _seen(p)):
		return true
	var cam: Camera3D = world.player.camera
	var eye := cam.global_position
	var side := ((p - eye) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * BODY
	for o in [side, -side, Vector3.ZERO]:
		for h in [0.12, 0.6, 1.2]:
			var q: Vector3 = p + o + Vector3(0, h, 0)
			if (turned or cam.is_position_in_frustum(q)) and _ray(eye, q, true).is_empty():
				return true
	return false


func _in_line(p: Vector3) -> bool:
	var eye: Vector3 = world.player.camera.global_position
	return _ray(eye, p + Vector3(0, 0.5, 0), true).is_empty() or _ray(eye, p + Vector3(0, 1.1, 0), true).is_empty()


func _shapes_free() -> bool:
	return _shape.is_empty() and (world.expedition == null or world.expedition.creatures.is_empty()) and world.player.global_position.y > -15.0


func _plan_crossing() -> Dictionary:
	if not _shapes_free():
		return {}
	var cam: Camera3D = world.player.camera
	var look := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var inside := _roofed(world.player.global_position)
	for i in 24:
		var dist := randf_range(5.0, 14.0) if inside else randf_range(11.0, 19.0)
		var mid := _ground(cam.global_position + look.rotated(Vector3.UP, randf_range(-0.45, 0.45)) * dist)
		if not mid.is_finite() or not _seen(mid):
			continue
		var side := look.cross(Vector3.UP).normalized().rotated(Vector3.UP, randf_range(-0.3, 0.3)) * (1.0 if randf() < 0.5 else -1.0)
		var a := _cover(mid, -side)
		var b := _cover(mid, side) if a.is_finite() else Vector3.INF
		if b.is_finite():
			return {"from": a, "to": b}
	return {}


## The nearest place to get wholly behind something, however the player turns.
func _way_out(from: Vector3) -> Vector3:
	var away: Vector3 = ((from - world.player.global_position) * Vector3(1, 0, 1)).normalized()
	var best := Vector3.INF
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var c := _cover(from, away.rotated(Vector3.UP, a), true)
		if c.is_finite() and (not best.is_finite() or c.distance_to(from) < best.distance_to(from)):
			best = c
	return best


## So far off that the mist has it: no more than a twentieth of it comes through.
func _in_the_mist(p: Vector3) -> bool:
	var env: Environment = world.get_world_3d().environment
	if world.player.camera.get_environment() != null:
		env = world.player.camera.get_environment()
	return env != null and env.fog_enabled and exp(-env.fog_density * p.distance_to(world.player.camera.global_position)) < 0.05


## The end of the longest open way from here that does not lead towards the player.
func _far_off(from: Vector3) -> Vector3:
	var out: Vector3 = ((from - world.player.global_position) * Vector3(1, 0, 1)).normalized()
	var best := from
	for k in 11:
		var dir := out.rotated(Vector3.UP, (k - 5) * 0.28)
		var at := from
		for i in 40:
			var g := _ground(at + dir)
			if not g.is_finite() or absf(g.y - at.y) > 0.5 or not _ray(at + Vector3(0, 0.6, 0), g + Vector3(0, 0.6, 0)).is_empty():
				break
			at = g
		if at.distance_to(world.player.global_position) > best.distance_to(world.player.global_position) + 0.5:
			best = at
	return best


## From a spot in view along `dir` until out of sight, over open ground all the way (INF: something in the way first).
func _cover(from: Vector3, dir: Vector3, turned := false) -> Vector3:
	var at := from
	for i in 34:
		var g := _ground(at + dir)
		if not g.is_finite() or absf(g.y - at.y) > 0.5 or not _ray(at + Vector3(0, 0.6, 0), g + Vector3(0, 0.6, 0)).is_empty():
			return Vector3.INF
		at = g
		if not _body_seen(at, turned) and not _body_seen(at + dir * 0.8, turned) and not _body_seen(at + dir * 0.5, turned):
			return at + dir * 0.5
	return Vector3.INF


func _plan_watcher() -> Dictionary:
	if not _shapes_free():
		return {}
	var cam: Camera3D = world.player.camera
	var look := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var inside := _roofed(world.player.global_position)
	for i in 30:
		var ang := randf_range(0.9, 2.2) * (1.0 if randf() < 0.5 else -1.0)
		var g := _ground(cam.global_position + look.rotated(Vector3.UP, ang) * (randf_range(5.0, 11.0) if inside else randf_range(12.0, 19.0)))
		if not g.is_finite() or _body_seen(g) or not _in_line(g):
			continue
		if _company(40.0).any(func(s): return s.global_position.distance_to(g) < 5.0):
			continue
		var exit := _way_out(g)                                        # (it stands only where there is something to get behind, should the player get out of its reach)
		if exit.is_finite() and (inside or _clear_run(g)):
			return {"from": g, "exit": exit}
	return {}


## Open ground all the way from there to the player, and nothing in between.
func _clear_run(from: Vector3) -> bool:
	var to: Vector3 = world.player.global_position
	if _roofed(to):
		return false
	var d := (to - from) * Vector3(1, 0, 1)
	var at := from
	for i in int(d.length()):
		var g := _ground(at + d.normalized())
		if not g.is_finite() or absf(g.y - at.y) > 0.5 or not _ray(at + Vector3(0, 0.6, 0), g + Vector3(0, 0.6, 0)).is_empty():
			return false
		at = g
	return true


## It has seen them, and it comes. n: the one that stands there (null: from behind).
func _attack(n: Node3D = null) -> void:
	_rest_until = _t + ATTACK_REST / (pace * often())
	report["attack"] = int(report.get("attack", 0)) + 1
	var was := _busy
	_busy = true
	var mo := VeilMoments.of(world)
	mo.hold(true)
	if n != null:
		await mo.charge(n, 9.0)
	else:
		await mo.on_you()
	mo.hold(false)
	_busy = was


func _after_crossing() -> void:
	await _wait(randf_range(1.0, 2.2))
	if attacks and free_play() and not _roofed(world.player.global_position):
		await _attack()


func _spawn_shape(plan: Dictionary) -> void:
	if _scene == null:
		_scene = ResourceLoader.load_threaded_get(_path) as PackedScene
	if _scene == null:
		return
	if _body_seen(plan["from"]):                                       # (the player has turned round since: not now)
		return
	var sk := _scene.instantiate() as Node3D
	sk.name = "FEAR_Shape"
	world.add_child(sk)
	for c in [sk] + sk.find_children("*", "CollisionObject3D", true, false):
		if c is CollisionObject3D:
			c.collision_layer = 0
			c.collision_mask = 0
	sk.set_physics_process(false)
	sk.global_position = plan["from"]
	VeilCreatureLook.apply_skitter(sk, sk.global_position.y)
	_shape = {"node": sk, "mode": plan["id"], "t": 0.0, "seen": 0.0, "speed": 8.0}
	if plan["id"] == "crossing":
		_shape["to"] = plan["to"]
		VeilCreatureLook.skitter_anim(sk, "scuttle", 8.0)
		_face(sk, plan["to"])
		if randf() < 0.6:
			Sfx.bank_at("sk_stalk", sk.global_position + Vector3(0, 0.5, 0), -6.0, 8.0)
	else:
		_shape["exit"] = plan["exit"]
		VeilCreatureLook.skitter_anim(sk, "idle")
		_face(sk, world.player.global_position)


func _face(n: Node3D, p: Vector3) -> void:
	n.rotation.y = atan2(p.x - n.global_position.x, p.z - n.global_position.z)


func _shape_tick(delta: float) -> void:
	if _shape.is_empty():
		return
	var n = _shape["node"]
	if not is_instance_valid(n):
		_shape = {}
		return
	_shape["t"] += delta
	var seen := _seen(n.global_position)
	if seen:
		_shape["seen"] += delta
	_shape["hid"] = 0.0 if _body_seen(n.global_position) else float(_shape.get("hid", 0.0)) + delta
	var away_now: bool = _shape["hid"] > 0.4                           # wholly out of sight, and for a moment
	if _shape["mode"] == "watcher":
		if _shape["seen"] > 0.7 and not _shape.has("to") and attacks and free_play() and _clear_run(n.global_position):      # noticed: here it comes
			_shape = {}
			_attack(n)
			return
		if _shape["seen"] > 0.9 and not _shape.has("to"):              # (behind glass, or the player has got out of its reach)
			var best: Vector3 = _shape["exit"]
			if _body_seen(best, true):                                 # (the player has moved: that is no cover any more)
				best = _way_out(n.global_position)
			_shape["to"] = best if best.is_finite() else _far_off(n.global_position)
			_shape["speed"] = 10.0
			VeilCreatureLook.skitter_anim(n, "scuttle", 10.0)
			_face(n, _shape["to"])
			Sfx.bank_at("sk_stalk", n.global_position, -4.0, 8.0)
		if away_now and (_shape["t"] > 25.0 or _shape["seen"] > 0.15 or n.global_position.distance_to(world.player.global_position) < 5.0):
			_drop()                                                    # looked again: nothing there
			return
	if _shape.has("to"):
		var to: Vector3 = _shape["to"]
		var d: Vector3 = (to - n.global_position) * Vector3(1, 0, 1)
		if d.length() > 0.15:
			n.global_position += d.normalized() * minf(d.length(), float(_shape["speed"]) * delta)
			var h := _ray(n.global_position + Vector3(0, 0.7, 0), n.global_position - Vector3(0, 0.9, 0))
			if not h.is_empty():
				n.global_position.y = move_toward(n.global_position.y, (h["position"] as Vector3).y, 5.0 * delta)      # (up or down a step, not in one frame)
		elif away_now:
			var crossed: bool = _shape["mode"] == "crossing"
			_drop()
			if crossed:
				_after_crossing()
			return
		elif _shape["hid"] == 0.0:                                                          # the player moved and still sees it: on to the next cover
			var away: Vector3 = ((n.global_position - world.player.global_position) * Vector3(1, 0, 1)).normalized()
			for a in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var c := _cover(n.global_position, away.rotated(Vector3.UP, a), true)
				if c.is_finite():
					_shape["to"] = c
					_face(n, c)
					break
				if a == -1.4:                                          # nowhere to hide: off into the mist, as far as the ground goes
					_shape["to"] = _far_off(n.global_position)
					_face(n, _shape["to"])
			if _in_the_mist(n.global_position):
				_drop()
				return


func _drop() -> void:
	(_shape["node"] as Node).queue_free()
	_shape = {}
