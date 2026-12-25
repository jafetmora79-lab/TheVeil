extends Node
class_name VeilDoorCall
## THE VEIL - somebody at the front doors (owner's note of 2026-12-25: people who had not been brought back simply stood in the store the next day). One instance, a child of the world (`world.door_call`).
## Whoever was told the way, or left where they were, comes to the supermarket by themselves, and the player hears them knock, goes to the doors, sees who it is through the glass and decides:
##   David (Chapter 6)            the next morning (Chapter 7)
##   Ruth and Sarah (Chapter 7)   told the way: the next morning (Chapter 8);  left there: the morning after (Chapter 9)
## Let in: they walk in and are there as if they had been brought.  Turned away: they go back into the mist, for good (flags rs_refused / david_refused: game/world/who.gd has what follows from it).
## It starts by itself once the player is free in the store; while it is on (`live`) the chapters wait. Tests: door_call_test.
const PLAYER_AT := Vector3(0.0, 0.04, 2.0)
const EDDIE_AT := Vector3(-2.3, 0.04, 2.2)                  ## (clear of the left opening: the player steps back through it)
const ASIDE := Vector3(-1.35, 0.04, 4.25)                   ## past the left opening of the wall inside the doors, with the way in still in sight
const MARCUS_AT := Vector3(1.75, 0.04, 2.9)
const OUT := {"Survivor": Vector3(0.15, 0.04, -1.35), "Ruth": Vector3(0.62, 0.04, -1.45), "Sarah": Vector3(-0.5, 0.04, -1.35)}
const JUST_IN := {"Survivor": Vector3(1.0, 0.04, 5.0), "Ruth": Vector3(1.9, 0.04, 4.6), "Sarah": Vector3(0.8, 0.04, 5.4)}
const FAR := {"Survivor": Vector3(5.0, 0.04, -13.0), "Ruth": Vector3(-5.0, 0.04, -13.0), "Sarah": Vector3(-6.0, 0.04, -12.4)}
const AWAY := {"Survivor": Vector3(9.0, 0.04, -24.0), "Ruth": Vector3(-8.0, 0.04, -24.0), "Sarah": Vector3(-8.8, 0.04, -23.4)}
var world: Node
var live := false
var report := {"calls": 0}
var _t := 0.0
var _held: Array = []                    ## [interactable, layer]


func setup(w: Node) -> void:
	world = w


func c5() -> Node:
	return world.phase4.chapter5 if world.phase4 != null and world.phase4.get("chapter5") else null


## Who is on the way: "david", "rs" or "".
func due() -> String:
	if c5() == null or not Game.has_flag("ch6_started") or Game.has_flag("ch9_started"):
		return ""
	if VeilWho.waiting("David"):
		return "david"
	if not VeilWho.waiting("Ruth") or not Game.has_flag("ch7_started"):
		return ""
	var left: bool = String(Game.world_state.get("ch6", {}).get("ruth_sarah_choice", "")) == "leave"
	return "rs" if Game.has_flag("ch8_started") or not left else ""


func _process(delta: float) -> void:
	if live or world == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	var who := due()
	if who == "":
		return
	var p: Node3D = world.player
	if p == null or not c5()._in_store(world.market.to_local(p.global_position)) or world.in_car:
		return
	var n := 9 if Game.has_flag("ch8_started") else (8 if Game.has_flag("ch7_started") else 7)
	if not p.controls_enabled or world.conversing or Dialogue.is_busy() or world.hud.presenting or not Game.has_flag("chapter_card_%d" % n) or world.phase4.choice.is_open():
		return
	if world.expedition != null and world.expedition.active():
		return
	run(who)


func _names(who: String) -> Array:
	return ["Survivor"] if who == "david" else ["Ruth", "Sarah"]


func _body(k: String) -> Node3D:
	return c5().survivor if k == "Survivor" else (c5().chapter6.ruth if k == "Ruth" else c5().chapter6.sarah)


## Nothing else to do in the store until they have been answered: the talks and the way out rest. NEVER the doors inside the store: a chapter begins in the back office, and with its door dead the player
## sat in there while somebody knocked at the front (owner's note of 2026-12-25).
func _quiet(on: bool) -> void:
	if on:
		_held.clear()
		var all: Array = world.phase4.its.values() + c5().its.values() + [world.interactables.get("market/doors_shut")]
		for k in ["Eddie", "Marcus"]:
			for it in world.animators[k].root.find_children("*", "Interactable", true, false) if world.animators.has(k) else []:
				all.append(it)
		for it in all:
			if it is Interactable and is_instance_valid(it) and not (it.is_in_group("veil_door") and String(it.state_key).begins_with("p4/INT_Door")) and (it as Interactable).collision_layer != 0 and not _held.any(func(h): return h[0] == it):
				_held.append([it, (it as Interactable).collision_layer])
				(it as Interactable).collision_layer = 0
		return
	for h in _held:
		if is_instance_valid(h[0]):
			(h[0] as Interactable).collision_layer = h[1]
	_held.clear()


func _knock() -> void:
	Sfx.knock_at(world.market.to_global(Vector3(0.3, 1.3, 0.2)), 6.0)


func run(who: String) -> void:
	live = true
	report["calls"] += 1
	report["who"] = who
	var m: Node3D = world.market
	var p: Node3D = world.player
	var names := _names(who)
	_quiet(true)
	world._clear_beacon("c7")
	# out of the mist, up to the glass
	for k in names:
		var b := _body(k)
		c5()._reparent(b, m)
		var a = world.animators[k]
		a.set_seated(false)
		a.set_downed("")
		world._place_exact(b, m.to_global(FAR[k]))
		b.visible = true
		a.set_mood("scared")
		world.npc_walk(k, OUT[k], 2.2)
		a.when_there(a.face_towards.bind(m.to_global(PLAYER_AT + Vector3(0, 1.5, 0))))
	await get_tree().create_timer(2.0, false).timeout
	_knock()
	Dialogue.say("door_knock", false, true)
	var back := {}
	for k in [["Eddie", EDDIE_AT], ["Marcus", MARCUS_AT]]:
		var a = world.animators.get(k[0])
		if a == null or a.root.get_parent() != m:
			continue
		back[k[0]] = [a.root.position, a.world_forward()]
		world.npc_walk(k[0], k[1], 1.7)
		a.when_there(a.face_towards.bind(m.to_global(Vector3(0, 1.4, -1.0))))
	world.hud.set_objective(Game.current_goal(), "Somebody is knocking at the front doors")
	world._beacon("door_call", m.to_global(Vector3(0, 1.5, 1.2)))
	var t := 0.0
	var again := 9.0
	while p.is_inside_tree():
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		again -= dt
		if again <= 0.0:
			again = 11.0
			_knock()
			if t > 30.0 and not Dialogue.is_busy():
				Dialogue.say("door_again", false, true)
		world.hud.set_marker(m.to_global(Vector3(0, 1.4, 0.4)), "THE FRONT DOORS")
		var l: Vector3 = m.to_local(p.global_position)
		if absf(l.x) < 3.4 and l.z < 5.2 and p.controls_enabled and not world.conversing:
			break
	world._clear_beacon("door_call")
	world.hud.set_marker(null, "")
	p.controls_enabled = false
	p.velocity = Vector3.ZERO
	var see := func() -> Vector3: return _body(names[0]).global_position + Vector3(0, 1.45, 0)
	await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, m.to_global(PLAYER_AT)), see.call(), 2.2)
	t = 0.0
	while t < 12.0 and not names.all(func(k): return _body(k).position.distance_to(OUT[k]) < 0.5):
		await Game.clock.frame
		t += get_process_delta_time()
	report["at_the_glass"] = names.all(func(k): return _body(k).position.distance_to(OUT[k]) < 0.6)
	var glass := _see_through(names)
	VeilSceneGaze.mark(world, "door_" + who, see.call(), 3.2)
	await _talk(_line(who), names)
	p.controls_enabled = false
	var i := -1
	while i < 0 and is_inside_tree():
		i = await world.phase4.choice.ask("DAVID IS AT THE DOORS" if who == "david" else "RUTH AND SARAH ARE AT THE DOORS", ["Let him in" if who == "david" else "Let them in", "We can't take anyone else"], p)
	p.controls_enabled = false
	report["answer"] = i
	if i == 0:
		await _in(who, names)
	else:
		await _no(who, names)
	for g in glass:
		if is_instance_valid(g):
			(g as Node).remove_from_group("veil_talk_transparent")
	for k in back:
		world.npc_walk(k, back[k][0], 1.5)
		var a = world.animators[k]
		a.when_there(a.face_towards.bind(m.to_global(back[k][0]) + (back[k][1] as Vector3) * 3.0))
	_quiet(false)
	live = false
	p.controls_enabled = true
	_refresh()
	world.save()


func _line(who: String) -> String:
	if who == "david":
		return "door_david_told" if Game.has_flag("c5_survivor_informed") else ("door_david_left" if Game.has_flag("c5_survivor_left") else "door_david_new")
	return "door_rs_left" if Game.has_flag("ch6_ruth_sarah_choice_leave") else "door_rs_told"


func _talk(id: String, names: Array) -> void:
	var npcs: Array = names.map(func(k): return _body(k))
	var ok: bool = await world.converse([id], npcs)
	report["talked"] = report.get("talked", true) and ok
	if not ok:
		var eye: Vector3 = world.player.camera.global_position
		report["blocked_" + id] = [world.market.to_local(eye), world._talk_points(npcs[0]).map(func(q): return [world.market.to_local(q), world._talk_ray(eye, q, world._talk_ex()).get("collider")])]
	if not ok:
		Dialogue.say(id, false, true)
	await Game.clock.frame
	while Dialogue.is_busy() or world.conversing:
		world.player.controls_enabled = false
		await Game.clock.frame


## The doors are glass: what of them stands in the way hides nobody while they talk.
func _see_through(names: Array) -> Array:
	var out: Array = []
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ex: Array[RID] = [world.player.get_rid()]
	for k in names:
		for to in world._talk_points(_body(k)):
			for i in 5:
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(world.player.camera.global_position, to, 1, ex))
				if h.is_empty():
					break
				ex.append(h["rid"])
				var c := h["collider"] as Node
				if not (c is VeilSurvivorBody) and not c.is_in_group("veil_talk_transparent"):
					c.add_to_group("veil_talk_transparent")
					out.append(c)
	report["glass"] = out.map(func(c): return [c.name, c.global_position if c is Node3D else null])
	return out


func _in(who: String, names: Array) -> void:
	var left: bool = _line(who) == "door_rs_left"
	# the player steps out of the doorway first, then it opens
	var m: Node3D = world.market
	await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, m.to_global(ASIDE)), m.to_global(Vector3(0, 1.4, 0.2)), 2.2)
	c5()._set_doors(true)
	await get_tree().create_timer(0.9, false).timeout
	var spots := {"Survivor": c5().SURVIVOR_SPOT, "Ruth": c5().chapter6.RUTH_SPOT, "Sarah": c5().chapter6.SARAH_SPOT}
	if Game.has_flag("ch8_started"):
		var c8 = c5().chapter6.chapter7.chapter8
		spots = {"Survivor": c8.TEMP_SPOT, "Ruth": c8.RUTH_SPOT, "Sarah": c8.SARAH_SPOT}
	for k in names:
		world.npc_walk(k, JUST_IN[k], 1.9)
		await get_tree().create_timer(0.5, false).timeout
	var t := 0.0
	while t < 10.0 and not names.all(func(k): return _body(k).position.z > 3.0):
		await Game.clock.frame
		t += get_process_delta_time()
	report["walked_in"] = names.all(func(k): return _body(k).position.z > 2.4)
	c5()._set_doors(false)
	t = 0.0
	while t < 4.0 and names.any(func(k): return world.animators[k].is_walking()):
		await Game.clock.frame
		t += get_process_delta_time()
	for k in names:
		world.animators[k].set_mood("calm")
	if who == "david":
		Game.set_flag("david_let_in")
		c5().st()["survivor"] = "shelter"
		await _talk("door_david_in", names)
	else:
		Game.set_flag("rs_let_in")
		c5().chapter6.st()["ruth_sarah"] = "shelter"
		await _talk("door_rs_in_left" if left else "door_rs_in", names)
	for k in names:
		world.npc_walk(k, spots[k], 1.5)
	if world.survivors:
		world.survivors.award("door_in_" + who, {"Marcus": 6, "Eddie": 2, "Ruth": -6 if left else 4, "Sarah": 4}, 4)


func _no(who: String, names: Array) -> void:
	var m: Node3D = world.market
	await _talk("door_david_no" if who == "david" else ("door_rs_no_left" if _line(who) == "door_rs_left" else "door_rs_no"), names)
	world.player.controls_enabled = false
	# they turn round and go; the mist closes behind them
	for k in names:
		world.npc_walk(k, AWAY[k], 1.35)
	var t := 0.0
	while t < 5.5:
		await Game.clock.frame
		t += get_process_delta_time()
	Sfx.hush(3.0)
	await get_tree().create_timer(1.0, false).timeout
	Game.set_flag("david_refused" if who == "david" else "rs_refused")
	if world.survivors:
		world.survivors.award("door_no_" + who, {"Marcus": -12, "Eddie": -4}, -8)
		world.survivors.remember("Marcus", "turned_them_away")
	var ok: bool = await world.converse(["door_david_after" if who == "david" else "door_rs_after"], [world.marcus])
	if not ok:
		Dialogue.say("door_david_after" if who == "david" else "door_rs_after", false, true)
	while Dialogue.is_busy() or world.conversing:
		await Game.clock.frame
	_lose(names)


## Gone from the world once nobody can see them.
func _lose(names: Array) -> void:
	for k in names:
		var b := _body(k)
		var t := 0.0
		while is_instance_valid(b) and t < 40.0 and b.position.z > -23.0 and (b.position.z > -14.0 or world.on_screen(b.global_position)):
			await Game.clock.frame
			t += get_process_delta_time()
		if is_instance_valid(b):
			world.animators[k].walk_to([])
			b.visible = false


func _refresh() -> void:
	var c6 = c5().chapter6
	var top: Node = c6
	if c6.get("chapter7") != null:
		top = c6.chapter7
		if top.get("chapter8") != null:
			top = top.chapter8
	for f in ["_refresh_prompts", "_guide"]:
		if top.has_method(f):
			top.call(f)
	Game.refresh_objective()
