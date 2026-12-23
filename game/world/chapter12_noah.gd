extends Node
## THE VEIL - displayed Chapter 13, scene 13.0: THE NOAH RESCUE (story pass B4, approved; docs/story/B4_act4_ch12-14.md).
## Owned by chapter12.gd (the "Truth Beneath Greyhaven" chapter), which calls: eddie_talk() (Eddie's [E]), tick() (every 0.2 s), restore() (after a load),
## rescue_open() / active() (state), guide_target() (the objective marker).
##
## First light at the mill house: Eddie hands over the ribbon he took off the fence post (the mark + "KNOCK 3 + 1") -> who goes (Eddie, or alone; Marcus, if
## alive, comes and waits at the fence) -> the field to HOUSE_19, one Hound patrolling in front of it (the existing Hound AI; a bite or being found only sends
## the group back to the mill house to try again) -> the porch: [E] Knock (three short, one long) -> Noah behind the door asks a question only the family
## could answer (the bag: "the colour"; a keychain is the fallback) -> he opens -> his account, the farmer's journal -> Marcus's reunion, or the bereavement
## Who is where: the Hound owns the field only until the knock. The knock carries, something answers far off, and the Hound runs to it: from there on nothing
## can attack (_hound_leaves), so the talk, the reunion and the walk home are never cut. Marcus waits by the last chalked post and runs up when the door opens.
## A bite can only send the group back while the player walks freely (_scene_on).
## -> back to the mill house with Noah -> "why now, and why under the ground" (13.1) -> the chapter's own map talk goes on.
## State: flags ch12_rescue_started, ch12_ribbon_read, ch12_house19_entered, ch12_noah_found (repeat-safe milestone, checkpoint chapter12_noah),
## ch12_noah_home, ch12_below_explained; ch12_noah_na (the rescue does not apply to this storyline); Game.world_state["noah"] {status, role}.
## Noah is never a casualty: nothing here can hurt, lose or leave him behind.
const FOLLOW := preload("res://game/npc/companion_follow.gd")
const HOUND_AI := preload("res://game/enemies/hound_ai.gd")
const HOUND_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const OLD_PATH := "res://THE_VEIL_ASSETS_V2/06_Characters/Civilians/CHR_Ruth.glb"          # (the old-NPC fallback body; Noah is a Meshy model by default)
const OLD_FACE := "res://THE_VEIL_ASSETS_V2/06_Characters/Facial/Faces/T_Face_Ruth.png"
const NOAH_HOME_SPOT := Vector3(-1.5, 0.7, 7.3)          # mill-house local: the window end of the living room
const DOOR_NAME := "INT_Door_Front"
const KNOCK := [0.2, 0.35, 0.35, 0.85]                   # gaps before each knock: three short, one long
const SEE_FIRST := 62.0                                  # metres from the porch at which the Hound starts its rounds

var c12: Node
var world: Node
var player: Node3D
var hud: Node
var c9: Node
var c10: Node
var c11: Node
var p4: Node
var noah: Node3D
var noah_follow: VeilCompanionFollow
var hound: Node3D
var hound_ai: Node
var door_it: Interactable
var knock_it: Interactable
var companion := ""
var report := {"ribbon": false, "hound_resets": 0, "knock_tries": 0, "test_wrong": 0, "found": false, "home": false, "solo": false, "marcus_at_gate": false}
var _busy := {}
var _last_safe := Vector3.ZERO
var _waymarks: Array = []                # the farmer's chalked posts between the mill house and HOUSE_19: where the group falls back to when the Hound finds them
var _lamp: OmniLight3D                   # Noah's signal lamp in the mill-house window: three short, one long
var _tally: Label3D                      # the fog-line tally pencilled on the window frame
var _lamp_t := 0.0


func setup(chapter12: Node) -> void:
	c12 = chapter12
	world = c12.world
	player = c12.player
	hud = c12.hud
	c9 = c12.c9
	c10 = c12.c10
	c11 = c12.c11
	p4 = c12.p4
	if not Game.world_state.has("noah"):
		Game.world_state["noah"] = {"status": "unknown", "role": "", "companion": ""}


# ------------------------------------------------------------------ state
func noah_state() -> Dictionary:
	return Game.world_state.get("noah", {})


## The rescue may begin: the chapter is in its mill-house stage (fresh, or an older save still there) and it has not been done or ruled out.
func rescue_open() -> bool:
	return Game.has_flag("ch12_started") and not Game.has_flag("ch12_rescue_started") and not Game.has_flag("ch12_noah_found") and not Game.has_flag("ch12_noah_na") \
		and not Game.has_flag("chapter_12_complete") and not Game.has_flag("ch13_started") and not (Game.has_flag("ch12_set_out") and not Game.has_flag("ch12_returned"))


func active() -> bool:
	return Game.has_flag("ch12_rescue_started") and not Game.has_flag("ch12_noah_home")


func porch_point() -> Vector3:
	var d := _door()
	var out := _outward()
	return (d.global_position if d else c11.far_farm.global_position) + out * 1.7


func goal_point() -> Variant:
	if not Game.has_flag("ch12_ribbon_read"):
		return c12._node("Eddie")
	if not Game.has_flag("ch12_noah_found"):
		return porch_point() + Vector3(0, 1.5, 0)
	return c10.hl(c10.PORCH) + Vector3(0, 1.4, 0)


func _door() -> Node3D:
	return c11.far_farm.find_child(DOOR_NAME, true, false) as Node3D


## The way out of HOUSE_19's front door (the house's inside is +Z in its own space: the light and Noah's room, chapter11.gd FAR_LIGHT).
func _outward() -> Vector3:
	var b: Basis = c11.far_farm.global_transform.basis
	return (b * Vector3(0, 0, -1)).normalized()


func _ground(p: Vector3) -> Vector3:
	return Vector3(p.x, c10._floor(p), p.z)


func _say(id: String) -> void:
	Dialogue.say(id, false, true)
	await get_tree().process_frame
	while Dialogue.is_busy():
		await get_tree().process_frame


func _talk(id: String, npcs: Array) -> void:
	await c9._talk_group(id, npcs)


# ------------------------------------------------------------------ Eddie's [E]: the ribbon, then reminders
func eddie_talk() -> bool:
	if _busy.get("ribbon", false) or _busy.get("knock", false) or _busy.get("arrive", false):
		return true
	if rescue_open():
		_ribbon()
		return true
	if active():
		c12._hint("The farmhouse across the field: knock three short, one long." if not Game.has_flag("ch12_noah_found") else "Get Noah inside the mill house.")
		return true
	return false


func _ribbon() -> void:
	_busy["ribbon"] = true
	Game.set_flag("ch12_rescue_started")
	Game.add_item("noahs_ribbon")
	Game.refresh_objective()
	var lost := Game.has_flag("ch9_marcus_lost")
	var npcs: Array = [c12._node("Eddie"), c12._node("Ruth"), c12._node("Sarah")]
	if not lost:
		npcs.append(c12._node("Marcus"))
	await _talk("c12_ribbon_lost" if lost else "c12_ribbon_alive", npcs)
	Game.set_flag("ch12_ribbon_read")
	report["ribbon"] = true
	# who goes: Eddie (default) or alone; Marcus, alive, comes anyway and waits at the fence
	if not lost:
		await _say("c12_marcus_insists")                       # he is coming either way: said before the choice, so the choice is a true one
	var i: int = await p4.choice.ask("TO THE FARMHOUSE  -  WHO GOES?", ["Go with Eddie", "Go alone"] if lost else ["Marcus, Eddie and me", "Just Marcus and me"], player)
	c12._hold(false)
	companion = "Eddie" if i == 0 else ""
	noah_state()["companion"] = companion
	if companion == "":
		report["solo"] = true
		await _say("c12_solo" if lost else "c12_solo_marcus")
	for k in c12.group():
		if k == companion:
			c9._start_follow(k)
		elif k == "Marcus" and not lost:
			c9._start_follow(k)
		else:
			c12._stay_inside(k)
	_last_safe = player.global_position
	_build_waymarks()
	_busy["ribbon"] = false
	c12._guide()
	c12._hint("Cross the field to the farmhouse with the light. Crouch (Ctrl) and keep to the chalked posts: a Hound circles that house.")


# ------------------------------------------------------------------ the field, the Hound, the porch
func tick(_dt: float) -> void:
	if not active() or _busy.get("ribbon", false) or _busy.get("arrive", false):
		return
	var p := player.global_position
	var porch := porch_point()
	if not Game.has_flag("ch12_noah_found"):
		if Game.has_flag("ch12_ribbon_read") and not _busy.get("knock", false) and (hound == null or not is_instance_valid(hound)) and Vector2(p.x - porch.x, p.z - porch.z).length() < SEE_FIRST:
			_spawn_hound()
		if int(report.get("hound_bit", 0)) > 0 and not _busy.get("reset", false):
			if _scene_on():
				report["hound_bit"] = 0                         # (a bite that landed as the scene began: it does not cut it)
			else:
				_try_again()
		_marcus_gate(p)
		for wm in _waymarks:
			if Vector2(p.x - wm.x, p.z - wm.z).length() < 3.5:
				_last_safe = p                                  # a chalked post: the group falls back here, not to the door
		if (not Game.has_flag("ch12_house19_entered") or knock_it == null) and Vector2(p.x - porch.x, p.z - porch.z).length() < 2.6 and not _busy.get("reset", false):
			Game.set_flag("ch12_house19_entered")
			_offer_knock()                                     # (also after a load made here)
			Game.refresh_objective()
			c12._guide()
		if Game.has_flag("ch12_house19_entered") and knock_it != null and is_instance_valid(knock_it):
			var ok: bool = not _busy.get("knock", false) and not _busy.get("reset", false) and not Dialogue.is_busy() and not world.conversing
			if ok and _hunted():
				ok = false                                      # not with it at your back: shake it off first
				if not report.get("told_hunted", false) and p.distance_to(porch) < 4.0:
					report["told_hunted"] = true
					c12._hint("Not with that thing behind you. Get out of its sight first.")
			knock_it.prompt_text = "[E] Knock  (three short, one long)" if ok else ""
			knock_it.collision_layer = 8 if ok else 0
		if p.distance_to(porch) > 30.0 and not (hound_ai != null and is_instance_valid(hound_ai) and str(hound_ai.get("state")) in ["CHASE", "SEARCH"]):
			_last_safe = p
	else:
		_return_tick(p)


## Is a scene running here (the knock, the talk, a choice, a held moment)? The Hound's bite counts for nothing then.
func _scene_on() -> bool:
	return _busy.get("knock", false) or Game.has_flag("ch12_noah_found") or world.player_held()


func _hunted() -> bool:
	return hound_ai != null and is_instance_valid(hound_ai) and str(hound_ai.get("state")) == "CHASE"


## The knock carries over the field; something answers, far off, and the Hound runs to it. It does not come back in this scene.
func _hound_leaves() -> void:
	report["hound_bit"] = 0
	var far: Vector3 = c11.far_farm.global_position - _outward() * 60.0 + _outward().cross(Vector3.UP).normalized() * 45.0
	Sfx.bank_at("hound_distant", porch_point() + (far - porch_point()).normalized() * 40.0 + Vector3(0, 2, 0), 4.0, 30.0)
	if hound_ai != null and is_instance_valid(hound_ai):
		hound_ai.leave(_ground(far))
	hound = null
	hound_ai = null
	report["hound_left"] = true


func _spawn_hound() -> void:
	var ps := load(VeilMeshyNpcs.monster_scene(HOUND_PATH)) as PackedScene
	hound = ps.instantiate() as Node3D
	hound.name = "C12_Rescue_Hound"
	world.add_child(hound)
	var out := _outward()
	var side := out.cross(Vector3.UP).normalized()
	var base: Vector3 = c11.far_farm.global_position + out * 12.0
	var a := _ground(base + side * 13.0)
	var b := _ground(base - side * 13.0)
	hound.global_position = a
	VeilCreatureLook.apply_skitter(hound, a.y)
	hound_ai = HOUND_AI.new()
	hound_ai.name = "AI"
	hound.add_child(hound_ai)
	hound_ai.leash = 22.0
	hound_ai.setup(hound, player, [a, b])
	hound_ai.bit.connect(func(_d): report["hound_bit"] = int(report.get("hound_bit", 0)) + 1)


## Found and bitten (never fatal): the group falls back to the last chalked post passed, the Hound back on its rounds (13.0c fair recovery).
func _try_again() -> void:
	_busy["reset"] = true
	report["hound_bit"] = 0
	report["hound_resets"] = int(report["hound_resets"]) + 1
	c12._hold(true)
	await hud.fade_to(1.0, 0.6)
	player.global_position = _last_safe if _last_safe != Vector3.ZERO else c10.hl(c10.PORCH)
	player.velocity = Vector3.ZERO
	if is_instance_valid(hound):
		hound.queue_free()
	hound = null
	hound_ai = null
	if _busy.get("marcus_gate", false):
		_busy["marcus_gate"] = false                        # he fell back with everybody: he walks along again, and stops at his post again
		c9._start_follow("Marcus")
	for k in ["Eddie", "Marcus"]:
		if c9.follows.has(k) and c9.follows[k].active:
			c9.follows[k].recover_behind(c9.follows[k].gap)
	await get_tree().create_timer(0.4).timeout
	await hud.fade_to(0.0, 0.7)
	c12._hold(false)
	Dialogue.say("c12_try_again" if companion == "Eddie" else "c12_try_again_solo", false, true)
	_busy["reset"] = false


## Marcus (alive) stops by the last chalked post: he comes with the group but not to the door ("He won't open for a voice. He'll open for a knock.").
func _marcus_gate(p: Vector3) -> void:
	if Game.has_flag("ch9_marcus_lost") or _busy.get("marcus_gate", false) or not c9.follows.has("Marcus") or not c9.follows["Marcus"].active:
		return
	if Vector2(p.x - porch_point().x, p.z - porch_point().z).length() < 26.0:
		_busy["marcus_gate"] = true
		c9.follows["Marcus"].stop()
		report["marcus_at_gate"] = true
		var m: Node3D = c12._node("Marcus")
		var a = world.animators.get("Marcus")
		if a:
			var post: Vector3 = _waymarks[-1] if not _waymarks.is_empty() else m.global_position
			var spot := post + (m.global_position - post).normalized() * 0.9 * Vector3(1, 0, 1)
			if m.global_position.distance_to(spot) < 12.0:
				_walk(m, spot, 1.9)
			a.face_towards(c11.far_farm.global_position)
		Dialogue.say("c12_marcus_wait", false, true)


## A walk to a world point along the world's own ways (doors, steps, fences).
func _walk(n: Node3D, to: Vector3, speed: float) -> void:
	var a = world.animators.get(String(n.name))
	if a == null:
		return
	var frame := n.get_parent_node_3d()
	var goal := to
	if n is VeilSurvivorBody:
		var safe: Vector3 = (n as VeilSurvivorBody).nearest_safe(to, 1.2)
		if safe.is_finite():
			goal = safe
	var way: Array = world.npc_route(frame, n.position, frame.to_local(goal), n)
	a.walk_to(way if not way.is_empty() else [frame.to_local(goal)], speed)


## The door is open: Marcus runs up from his post, in plain sight, to beside the porch.
func _marcus_comes() -> void:
	var m: Node3D = c12._node("Marcus")
	c9.follows["Marcus"].stop()
	c9.c5._reparent(m, world)
	m.visible = true
	var side := _outward().cross(Vector3.UP).normalized()
	var from_side := signf((m.global_position - porch_point()).dot(side))
	_walk(m, _ground(porch_point() + _outward() * 0.9 + side * (1.25 if from_side >= 0.0 else -1.25)), 4.4)
	var t := 0.0
	while t < 20.0 and m.global_position.distance_to(porch_point()) > 3.6:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
		var a = world.animators.get("Marcus")
		if a and not a.is_walking():
			_walk(m, _ground(porch_point() + _outward() * 1.2), 4.4)      # held up by something: on again
	report["marcus_ran_up"] = m.global_position.distance_to(porch_point()) <= 3.6
	if is_instance_valid(noah):
		var a2 = world.animators.get("Marcus")
		if a2:
			a2.face_towards(noah.global_position)
	_busy["marcus_here"] = true


func _offer_knock() -> void:
	if knock_it != null and is_instance_valid(knock_it):
		return
	var d := _door()
	var at := porch_point() + Vector3(0, 1.0, 0) - _outward() * 0.7
	knock_it = c10._spot("C12_Knock", at, Vector3(1.6, 2.0, 1.4), func(_b): _knock())


func _knock() -> void:
	if _busy.get("knock", false) or Game.has_flag("ch12_noah_found"):
		return
	_busy["knock"] = true
	report["knock_tries"] = int(report["knock_tries"]) + 1
	c12._hold(true)
	var d := _door()
	var at: Vector3 = d.global_position + Vector3(0, 1.3, 0) if d else porch_point()
	var i_k := 0
	for gap in KNOCK:
		await get_tree().create_timer(gap).timeout
		Sfx.play("door_close", at, -4.0, 2.0 if i_k < 3 else 1.1)
		i_k += 1
	await get_tree().create_timer(0.9).timeout
	_hound_leaves()
	await get_tree().create_timer(1.6).timeout
	await _say("c12_knock_answered")
	_ensure_noah()
	await _say("c12_noah_ask")
	await _say("c12_noah_ask_lost" if Game.has_flag("ch9_marcus_lost") else "c12_noah_ask_alive")
	await _say("c12_noah_test")
	var passed := false
	var tries := 0
	while not passed:
		var opts := ["The color.", "The zipper.", "The straps."]
		if tries > 0:
			opts.append("[Hold up the little bus keychain, one eye missing]")
		var i: int = await p4.choice.ask("NOAH:  \"Say what's wrong with the bag.\"", opts, player)
		c12._hold(true)
		if i == 0:
			passed = true
		elif i == 3:
			await _say("c12_noah_keychain")
			passed = true
		else:
			tries += 1
			report["test_wrong"] = int(report["test_wrong"]) + 1
			await _say("c12_noah_wrong")
	await _say("c12_noah_open")
	await _open_door()
	await _found()


func _open_door() -> void:
	var d := _door()
	if d == null:
		return
	var inside: Vector3 = c11.far_farm.global_position - _outward() * 3.0
	var deg: float = world._toward_deg(d, 95.0, inside)
	door_it = Interactable.attach(d, {"kind": "hinge", "label": "Front Door", "open_deg": deg, "hinge_axis": Vector3.UP, "state_key": "ch12/HOUSE_19/" + DOOR_NAME})
	door_it.set_open(true)
	await get_tree().create_timer(1.2).timeout


func _ensure_noah(at := Vector3.INF) -> void:
	if noah != null and is_instance_valid(noah):
		return
	var spot := at
	if not spot.is_finite():
		spot = _ground(c11.far_farm.global_position - _outward() * 2.6)       # just inside the front door
	noah = world._spawn_npc(load(OLD_PATH), load(OLD_FACE), world, spot, 0.0, "Noah")
	noah.visible = true
	var a = world.animators.get("Noah")
	if a:
		a.set_mood("scared")
	noah_follow = FOLLOW.new()
	noah_follow.gap = 3.0
	noah.add_child(noah_follow)
	noah_follow.setup(noah, player)
	noah_follow.run_speed = 4.6


func _found() -> void:
	var lost := Game.has_flag("ch9_marcus_lost")
	# in the doorway, facing the player
	var a = world.animators.get("Noah")
	if not lost:
		_marcus_comes()                                         # he saw the door open
	if a:
		var frame := noah.get_parent_node_3d()
		a.walk_to([frame.to_local(_ground(porch_point() - _outward() * 1.95))], 1.5)      # up to his own threshold
		var t := 0.0
		while a.is_walking() and t < 4.0:
			await get_tree().create_timer(0.1).timeout
			t += 0.1
		a.face_towards(player.global_position)
	await _talk("c12_noah_why", [noah])
	c12._hold(true)
	await _talk("c12_noah_account", [noah])
	c12._hold(true)
	Game.add_item("farmers_journal")
	Sfx.play("pickup", player.global_position, -2.0)
	c12._hint("Noah gives you the farmer's journal.")
	if not lost:
		var m: Node3D = c12._node("Marcus")
		var w := 0.0
		while not _busy.get("marcus_here", false) and w < 14.0:
			await get_tree().create_timer(0.25).timeout
			w += 0.25
		await _talk("c12_reunion_alive", [m, noah])
		c9._start_follow("Marcus", false)
	else:
		await _say("c12_bereave")
		var i: int = await p4.choice.ask("NOAH:  \"Where's my dad?\"", ["\"He didn't make it.\"", "\"He was looking for you until the end.\"", "[Hand him the backpack]"], player)
		c12._hold(true)
		await _say(["c12_bereave_a", "c12_bereave_b", "c12_bereave_c"][clampi(i, 0, 2)])
		await _say("c12_noah_held")
		await _say("c12_noah_comfort")
	Game.set_flag("ch12_noah_found")
	noah_state().merge({"status": "found", "role": "signaller", "companion": companion}, true)
	report["found"] = true
	if a:
		a.set_mood("calm")
	noah_follow.start()
	c12._hold(false)
	_busy["knock"] = false
	if knock_it != null and is_instance_valid(knock_it):
		knock_it.prompt_text = ""
		knock_it.collision_layer = 0
	world.save_checkpoint("chapter12_noah")              # the repeat-safe milestone: never replayed
	Game.refresh_objective()
	c12._guide()
	c12._hint("Bring Noah back to the mill house.")


# ------------------------------------------------------------------ the way back, and 13.1
func _return_tick(p: Vector3) -> void:
	if _busy.get("arrive", false) or noah == null or not is_instance_valid(noah):
		return
	var porch: Vector3 = c10.hl(c10.PORCH)
	if p.distance_to(porch) < 7.0 and noah.global_position.distance_to(p) < 12.0:
		_arrive()


func _arrive() -> void:
	_busy["arrive"] = true
	c12._hold(true)
	# through the door and in: the picture goes dark, and comes back with everybody in the room
	await hud.fade_to(1.0, 0.6)
	Sfx.play("door_close", player.global_position, -4.0)
	noah_follow.stop()
	for k in c12.group():
		if c9.follows.has(k) and c9.follows[k].active:
			c9.follows[k].stop()
	c10._place_inside()
	_place_noah_home()
	player.global_position = c10.hl(Vector3(0.6, 0.7, 4.9))
	player.velocity = Vector3.ZERO
	var look: Vector3 = (c10.hl(Vector3(-0.4, 0.7, 7.3)) - player.global_position) * Vector3(1, 0, 1)
	player.set_yaw_pitch(atan2(-look.x, -look.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	await hud.fade_to(0.0, 0.8)
	Game.set_flag("ch12_noah_home")
	noah_state()["status"] = "home"
	report["home"] = true
	var npcs: Array = [c12._node("Eddie"), c12._node("Ruth"), noah]
	await _talk("c12_arrive_lost" if Game.has_flag("ch9_marcus_lost") else "c12_arrive_alive", npcs)
	var all: Array = [noah, c12._node("Eddie"), c12._node("Ruth"), c12._node("Sarah")]
	await _talk("c12_below_why", all)
	if not Game.has_flag("ch9_marcus_lost"):
		await _talk("c12_below_marcus", [c12._node("Marcus"), noah])
	Game.set_flag("ch12_below_explained")
	c12._hold(false)
	_busy["arrive"] = false
	Game.refresh_objective()
	c12._guide()
	c12._hint("Eddie has the map.")
	world.save_checkpoint("chapter12_noah_home")


func _place_noah_home() -> void:
	_ensure_noah(c10.hl(NOAH_HOME_SPOT))
	if noah_follow != null and noah_follow.active:
		noah_follow.stop()
	noah.global_position = _ground(c10.hl(NOAH_HOME_SPOT))       # (only behind black, or on a load)
	noah.visible = true
	var a = world.animators.get("Noah")
	if a:
		a.set_mood("calm")
		a.face_towards(c10.hl(c10.WINDOW))


## After a load: Noah is wherever the milestone says.
func restore() -> void:
	if Game.has_flag("ch12_rescue_started") and not Game.has_flag("ch12_noah_home"):
		_build_waymarks()
	if Game.has_flag("ch12_noah_home"):
		_place_noah_home()
	elif Game.has_flag("ch12_noah_found"):
		_ensure_noah(player.global_position)
		noah_follow.recover_behind(noah_follow.gap)
		noah_follow.start()
	companion = String(noah_state().get("companion", companion))
	if Game.has_flag("ch12_rescue_started") and not Game.has_flag("ch12_noah_home") and Game.has_flag("ch12_ribbon_read"):
		var lost := Game.has_flag("ch9_marcus_lost")
		for k in c12.group():
			if k == String(noah_state().get("companion", "")) or (k == "Marcus" and not lost):
				c9._start_follow(k)
			else:
				c12._stay_inside(k)


# ------------------------------------------------------------------ props: the chalked posts, the signal lamp, the fog-line tally
func _build_waymarks() -> void:
	if not _waymarks.is_empty():
		return
	var a: Vector3 = c10.hl(c10.PORCH)
	var b := porch_point()
	var dir := ((b - a) * Vector3(1, 0, 1)).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	var tex := ImageTexture.create_from_image(c12.symbol_image(64, Color(0.12, 0.10, 0.08), Color(0.84, 0.80, 0.66)))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.17, 0.12)
	wood.roughness = 1.0
	var chalk := StandardMaterial3D.new()
	chalk.albedo_texture = tex
	chalk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for t in [0.38, 0.62, 0.84]:
		var at: Vector3 = _ground(a.lerp(b, t) + side * 3.2)
		var post := MeshInstance3D.new()
		post.name = "C12_Waymark"
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 1.15, 0.12)
		bm.material = wood
		post.mesh = bm
		world.add_child(post)
		post.global_position = at + Vector3(0, 0.575, 0)
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.34, 0.34)
		qm.material = chalk
		q.mesh = qm
		post.add_child(q)
		q.position = Vector3(0, 0.3, 0.065)
		post.look_at(post.global_position + (a - b).normalized() * Vector3(1, 0, 1), Vector3.UP)       # the chalk faces the way the group came from... and so back
		_waymarks.append(at)


func _process(dt: float) -> void:
	if not Game.has_flag("ch12_noah_home") or Game.has_flag("chapter_14_complete") or c10 == null:
		if _lamp != null:
			_lamp.light_energy = 0.0
		return
	if _lamp == null:
		_lamp = OmniLight3D.new()
		_lamp.name = "C12_NoahLamp"
		_lamp.light_color = Color(1.0, 0.72, 0.4)
		_lamp.omni_range = 9.0
		_lamp.shadow_enabled = false
		world.add_child(_lamp)
		_lamp.global_position = c10.hl(c10.WINDOW + Vector3(0, -0.1, -0.7))
	if _tally == null:
		_tally = Label3D.new()
		_tally.name = "C12_FogTally"
		_tally.font_size = 22
		_tally.pixel_size = 0.0025
		_tally.modulate = Color(0.16, 0.14, 0.12)
		_tally.outline_size = 0
		world.add_child(_tally)
		_tally.global_position = c10.hl(Vector3(-1.9, 1.15, 3.35))
		_tally.global_rotation = world.global_rotation
	var marks := 3 + (3 if Game.has_flag("chapter_12_complete") else 0) + (3 if Game.has_flag("chapter_13_complete") else 0)
	_tally.text = "FOG
" + "||||  ".repeat(marks / 4) + "|".repeat(marks % 4)
	_lamp_t = fmod(_lamp_t + dt, 8.0)
	var on := (_lamp_t > 0.0 and _lamp_t < 0.2) or (_lamp_t > 0.55 and _lamp_t < 0.75) or (_lamp_t > 1.1 and _lamp_t < 1.3) or (_lamp_t > 1.9 and _lamp_t < 2.6)   # three short, one long
	var near_window := player != null and player.global_position.distance_to(_lamp.global_position) < 3.0
	_lamp.light_energy = 2.4 if on and not near_window else 0.0
