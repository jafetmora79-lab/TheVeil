extends Node
## THE VEIL - displayed Chapter 13, scene 13.0: THE NOAH RESCUE (story pass B4, approved; docs/story/B4_act4_ch12-14.md).
## Owned by chapter12.gd (the "Truth Beneath Greyhaven" chapter), which calls: eddie_talk() (Eddie's [E]), tick() (every 0.2 s), restore() (after a load),
## rescue_open() / active() (state), guide_target() (the objective marker).
##
## First light at the mill house: Eddie hands over the ribbon he took off the fence post (the mark + "KNOCK 3 + 1") -> who goes (Eddie, or alone; Marcus, if
## alive, comes and waits at the fence) -> the field to HOUSE_19, one Hound patrolling in front of it (the existing Hound AI; a bite or being found only sends
## the group back to the mill house to try again) -> the porch: [E] Knock (three short, one long) -> Noah behind the door asks a question only the family
## could answer (the bag: "the colour"; a keychain is the fallback) -> he opens and lets everybody IN; the player walks in on their own; the talk is in his living room, the door shut
## (_inside_tick, _inside_talk): Marcus's reunion, his account, the farmer's journal, or the bereavement -> something lands on the roof -> THE RUN HOME (_run_tick): Grimtalons circle as they leave,
## then the sprint under their claws (game/encounters/claw_run.gd: LEFT / RIGHT / DOWN), one of them gets hold of Noah half way (_grab_noah) and has to let go.
## Who is where: the Hound owns the field only until the knock. The knock carries, something answers far off, and the Hound runs to it: from there on nothing
## can attack (_hound_leaves), so the talk, the reunion and the walk home are never cut. Marcus waits by the last chalked post and runs up and in when the door opens.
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
const NOAH_HOME_SPOT := Vector3(-0.7, 0.61, 4.05)        # mill-house local: at the front window, by his father (nobody else stands here: chapter10.gd SPOTS)
const DOOR_NAME := "INT_Door_Front"
const CLAWS := preload("res://game/encounters/claw_run.gd")
## HOUSE_19's living room (house-local; free floor x 2.4..6.0, z 3.4..7.0; the front door x 4.0, z 3.0): where each of them stands for the talk
const IN_NOAH := Vector3(4.4, 0.61, 6.35)
const IN_MARCUS := Vector3(3.45, 0.61, 6.3)
const IN_EDDIE := Vector3(5.5, 0.61, 3.95)
const IN_ROOM := AABB(Vector3(2.0, 0.0, 3.75), Vector3(4.4, 3.0, 3.6))
## the open ground west of the fenced lots, clear 2 m to either side all the way
const RUN_WAY := [Vector3(-97.5, 0, -90.0), Vector3(-98.5, 0, -78.0), Vector3(-98.5, 0, -58.0), Vector3(-98.3, 0, -38.0), Vector3(-97.5, 0, -18.0), Vector3(-95.0, 0, -3.0), Vector3(-92.6, 0, 4.0)]
const KNOCK := [0.2, 0.35, 0.35, 0.85]                   # gaps before each knock: three short, one long
const RUN_MUSIC := "res://game/audio/library/music_run_home_LOOP.wav"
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
var _tally: Label3D                      # the fog-line tally pencilled on the window frame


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
	if Game.has_flag("ch12_noah_door") and not Game.has_flag("ch12_noah_found"):
		return _hin(IN_NOAH) + Vector3(0, 1.5, 0)
	if not Game.has_flag("ch12_noah_found"):
		return porch_point() + Vector3(0, 1.5, 0)
	if _flock.size() > 0 and not _busy.get("ran", false):
		return RUN_WAY[0] + Vector3(0, 1.8, 0)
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
	await Game.clock.frame
	while Dialogue.is_busy():
		await Game.clock.frame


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
	c12._hold(true)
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
		await _talk("c12_marcus_insists", [c12._node("Marcus")])
		c12._hold(true)                       # he is coming either way: said before the choice, so the choice is a true one
	var i: int = await p4.choice.ask("TO THE FARMHOUSE  -  WHO GOES?", ["Go with Eddie", "Go alone"] if lost else ["Marcus, Eddie and me", "Just Marcus and me"], player)
	c12._hold(true)
	companion = "Eddie" if i == 0 else ""
	noah_state()["companion"] = companion
	if companion == "":
		report["solo"] = true
		await _talk("c12_solo" if lost else "c12_solo_marcus", [c12._node("Eddie"), c12._node("Ruth")] if lost else [c12._node("Eddie"), c12._node("Marcus")])
	for k in c12.group():
		if k == companion:
			c9._start_follow(k)
		elif k == "Marcus" and not lost:
			c9._start_follow(k)
		else:
			c12._stay_inside(k)
	c12._hold(false)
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
	if Game.has_flag("ch12_noah_door") and not Game.has_flag("ch12_noah_found"):
		_inside_tick()
	elif not Game.has_flag("ch12_noah_found"):
		if Game.has_flag("ch12_ribbon_read") and not _busy.get("knock", false) and (hound == null or not is_instance_valid(hound)) and Vector2(p.x - porch.x, p.z - porch.z).length() < SEE_FIRST:
			_spawn_hound()
		if int(report.get("hound_bit", 0)) > 0 and not _busy.get("reset", false):
			if _scene_on():
				report["hound_bit"] = 0                         # (a bite that landed as the scene began: it does not cut it)
			else:
				_try_again()
		_marcus_gate(p)
		if Game.has_flag("ch12_ribbon_read") and not Game.has_flag("ch12_field_scare") and not _scene_on() and not _busy.get("reset", false) and not _hunted() \
				and p.distance_to(c10.hl(c10.PORCH)) > 24.0 and p.distance_to(porch) > 44.0:
			_field_scare()
			return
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
			if ok and Vector2(p.x - porch.x, p.z - porch.z).length() < 2.6:
				_knock()                                       # at the door the scene takes over: up to it, the knock, the voice (owner's note #138)
				return
		if p.distance_to(porch) > 30.0 and not (hound_ai != null and is_instance_valid(hound_ai) and str(hound_ai.get("state")) in ["CHASE", "SEARCH"]):
			_last_safe = p
	else:
		_return_tick(p)


## The walk over (owner's note #137): half way across everything goes quiet, the person behind says "don't move", and there it is: a Skitter that was lying flat in the grass at their feet leaps on
## the player, has them on their back and has to be clicked off (`_spider_on_you`), and is gone into the fog. It never kills.
func _field_scare() -> void:
	_busy["knock"] = true                                     # (nothing else starts meanwhile)
	Game.set_flag("ch12_field_scare")
	Sfx.hush(6.0)
	c12._hold(true)
	var fwd: Vector3 = -player.global_basis.z
	fwd = (fwd * Vector3(1, 0, 1)).normalized()
	var side := fwd.cross(Vector3.UP)
	var p := player.global_position
	await get_tree().create_timer(0.7, false).timeout
	if companion == "Eddie" or not Game.has_flag("ch9_marcus_lost"):
		await _say("c12_dont_move_eddie" if companion == "Eddie" else "c12_dont_move_marcus")
	# something breathes, very near, to the right: the view goes to it; only grass
	Sfx.bank_at("sp_near", p + side * 3.0 + Vector3(0, 0.4, 0), 4.0, 5.0)
	await c12.c8._turn_to(p + side * 4.0 + fwd * 1.5 + Vector3(0, 0.6, 0), 1.3)
	await get_tree().create_timer(1.1, false).timeout
	Sfx.bank_at("sp_near", p - side * 1.6 + fwd * 1.2 + Vector3(0, 0.4, 0), 8.0, 5.0)
	var at := _ground(p + fwd * 2.3 - side * 0.7)
	var n := (load(VeilMeshyNpcs.monster_scene("res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn")) as PackedScene).instantiate() as Node3D
	n.name = "C12_GrassSkitter"
	world.add_child(n)
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 0
		(n as CollisionObject3D).collision_mask = 0
	n.set_physics_process(false)
	n.global_position = at - Vector3(0, 1.3, 0)               # flat in the grass, behind the view: it is up before the head is round
	VeilCreatureLook.apply_skitter(n, at.y)
	n.rotation.y = atan2(p.x - at.x, p.z - at.z)
	VeilCreatureLook.skitter_anim(n, "idle")
	await get_tree().create_timer(0.45, false).timeout
	var rise := n.create_tween()
	rise.tween_property(n, "global_position", at, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.jumpscare("skitter")
	var lamp := OmniLight3D.new()                              # (the torch in the hand jumps to it)
	lamp.light_color = Color(0.86, 0.9, 1.0)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.5
	world.add_child(lamp)
	lamp.global_position = p + Vector3(0, 1.7, 0) + fwd * 0.5
	c12._shake(0.7, 0.05)
	await c12.c8._turn_to(at + Vector3(0, 0.95, 0), 0.16)
	await get_tree().create_timer(0.28, false).timeout
	VeilSceneGaze.mark(world, "c13_spider", n.global_position + Vector3(0, 0.7, 0))
	await _spider_on_you(n, at, lamp)
	# and off, low and quick, into the fog; it is taken away only when it cannot be seen
	var from := _ground(n.global_position)
	var away := _ground(from + (fwd * 0.5 - side).normalized() * 46.0)
	n.rotation = Vector3(0, atan2(away.x - from.x, away.z - from.z), 0)
	VeilCreatureLook.skitter_anim(n, "scuttle", 9.0)
	var run := n.create_tween()
	run.tween_property(n, "global_position", away, 5.0)
	run.tween_callback(VeilCreatureLook.leave.bind(n))
	var out := lamp.create_tween()
	out.tween_property(lamp, "light_energy", 0.0, 0.6)
	out.tween_callback(lamp.queue_free)
	await _get_up()
	report["field_scare"] = int(report.get("field_scare", 0)) + 1
	c12._hold(false)
	_busy["knock"] = false
	if companion == "Eddie" or not Game.has_flag("ch9_marcus_lost"):
		Dialogue.say("c12_after_scare_eddie" if companion == "Eddie" else "c12_after_scare_marcus", false, true)


## It leaps: the player goes over backwards with it on their chest, legs all round the view, its mouth in their face. Click it off (the usual bar). Not in time: it bites, and the companion kicks it away.
## The hold is the one of the ordinary struggle (struggle.gd, "skitter"), tipped back round the eyes of somebody lying on the ground.
const DOWN := 1.0                            ## how far the eyes go down
const BACK := 0.62                           ## and how far they look up
var auto_spider := ""                        ## (tests) "good" clicks, "bad" does not


func _spider_on_you(n: Node3D, stood: Vector3, lamp: OmniLight3D) -> void:
	var cam: Camera3D = player.camera
	var d := (stood - player.global_position) * Vector3(1, 0, 1)
	d = d.normalized() if d.length() > 0.05 else -player.global_basis.z
	var yaw := atan2(-d.x, -d.z)
	var pitch0: float = player.head.rotation.x
	var from := n.global_transform
	var size := n.global_basis.get_scale()
	var ap := VeilCreatureLook.skitter_anim(n, "attack", 0.0, 0.05) as AnimationPlayer
	var clip := ap.get_animation(ap.current_animation) if ap and ap.current_animation != "" else null
	var loop0 := clip.loop_mode if clip else Animation.LOOP_NONE
	if clip:
		clip.loop_mode = Animation.LOOP_LINEAR
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	var res := {"over": false, "won": false}
	Sfx.bank_at("ss_impact", player.global_position + Vector3(0, 1, 0), 4.0, 6.0)
	_click_it_off(sg, res)
	if companion == "Eddie" or not Game.has_flag("ch9_marcus_lost"):
		Dialogue.say("c12_on_you_eddie" if companion == "Eddie" else "c12_on_you_marcus", false, true)
	var t := 0.0
	var jolt := 0.0
	while not res["over"]:
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		jolt -= dt
		if auto_spider == "good":
			sg._prog = minf(sg._prog + dt * 0.4, 1.0)
		var k := smoothstep(0.0, 1.0, minf(t / 0.34, 1.0))
		var prog: float = sg.rescue_progress()
		player.set_yaw_pitch(lerp_angle(player.rotation.y, yaw + sin(t * 7.3) * 0.035, minf(1.0, dt * 14.0)), lerpf(pitch0, BACK + sin(t * 9.1) * 0.03, k))
		cam.v_offset = -DOWN * k
		cam.rotation.z = sin(t * 5.7) * 0.05 * k
		if jolt <= 0.0:                                 # it throws itself at them again and again
			jolt = randf_range(0.45, 0.85)
			c12._shake(0.22, 0.03)
		var bite := maxf(0.0, 1.0 - absf(jolt - 0.2) * 7.0)
		# the ordinary hold, tipped back round the eyes; every click pushes it a little further off the face
		var eye := cam.global_position + cam.global_basis.orthonormalized().y * cam.v_offset
		var right := d.cross(Vector3.UP).normalized()
		var tip := Basis(right, BACK + 0.18)
		var off := d * (0.42 + 0.3 * prog - 0.12 * bite) + Vector3(randf_range(-0.012, 0.012), -0.5 + randf_range(-0.012, 0.012), 0)
		var pose := tip * Basis.from_euler(Vector3(-1.05, yaw, sin(t * 23.0) * 0.12))
		var want := Transform3D(pose.scaled(size), eye + tip * off)
		n.global_transform = Transform3D(from.basis.orthonormalized().slerp(pose, k).scaled(size), from.origin.lerp(want.origin, k) + Vector3(0, sin(PI * k) * 0.25, 0))
		lamp.global_position = eye - d * 0.25 + Vector3(0, 0.35, 0)
		VeilCreatureLook.close_up(n, eye, k)
	if clip:
		clip.loop_mode = loop0
	report["spider_won"] = res["won"]
	if not res["won"]:
		player.hurt_in_scene(20.0, n.global_position)
		Sfx.play("hurt", player.global_position, 3.0)
		c12._shake(0.4, 0.06)
	Sfx.bank_at("ss_thrown", n.global_position, 4.0, 6.0)
	# off: over the side, down on its feet, turned to them for one more moment
	var b0 := n.global_transform
	var land := _ground(player.global_position + d * 2.7)
	var b1 := Basis(Vector3.UP, atan2(-d.x, -d.z)).scaled(size)
	t = 0.0
	while t < 0.36:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.36, 1.0)
		n.global_transform = Transform3D(b0.basis.orthonormalized().slerp(b1.orthonormalized(), k).scaled(size), b0.origin.lerp(land, k) + Vector3(0, sin(PI * k) * 0.5, 0))
	n.global_transform = Transform3D(b1, land)
	Sfx.bank_at("ss_ground", land, 2.0, 6.0)
	VeilCreatureLook.skitter_anim(n, "idle")
	Sfx.bank_at("sk_fury", land + Vector3(0, 0.6, 0), 4.0, 6.0)
	await get_tree().create_timer(0.55, false).timeout


func _click_it_off(sg: Node, res: Dictionary) -> void:
	res["won"] = await sg.rescue("IT'S ON YOU!  GET IT OFF!", "LEFT CLICK, AGAIN AND AGAIN", 6.0, "sp_on_you", 0.085)
	res["over"] = true


## Up off the ground again, the view level.
func _get_up() -> void:
	var cam: Camera3D = player.camera
	var v0 := cam.v_offset
	var z0 := cam.rotation.z
	var p0: float = player.head.rotation.x
	var t := 0.0
	while t < 1.1:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, minf(t / 1.1, 1.0))
		cam.v_offset = lerpf(v0, 0.0, k)
		cam.rotation.z = lerpf(z0, 0.0, k)
		player.set_yaw_pitch(player.rotation.y, lerpf(p0, 0.0, k))
	cam.v_offset = 0.0
	cam.rotation.z = 0.0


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
	await get_tree().create_timer(0.4, false).timeout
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
		if safe.is_finite() and IN_ROOM.has_point(c11.far_farm.to_local(safe)) == IN_ROOM.has_point(c11.far_farm.to_local(to)):
			goal = safe                                       # (never a clear spot on the other side of the wall)
	var way: Array = world.npc_route(frame, n.position, frame.to_local(goal), n)
	a.walk_to(way if not way.is_empty() else [frame.to_local(goal)], speed)


func _hin(p: Vector3) -> Vector3:
	return c11.far_farm.to_global(p)


func _in_house(n: Node3D) -> bool:
	return IN_ROOM.has_point(c11.far_farm.to_local(n.global_position))


## The door is open: Marcus runs up from his post, in plain sight, up the steps and in to his son.
func _marcus_comes() -> void:
	var m: Node3D = c12._node("Marcus")
	c9.follows["Marcus"].stop()
	c9.c5._reparent(m, world)
	m.visible = true
	var goal := _hin(IN_MARCUS)
	_walk(m, goal, 4.4)
	var t := 0.0
	while t < 24.0 and m.global_position.distance_to(goal) > 0.9:
		await get_tree().create_timer(0.25, false).timeout
		t += 0.25
		var a = world.animators.get("Marcus")
		if a and not a.is_walking():
			_walk(m, goal, 4.4)                         # held up by something: on again
	report["marcus_ran_up"] = _in_house(m)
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
	report["hound_bit"] = 0
	c12._hold(true)
	if hound_ai != null and is_instance_valid(hound_ai):
		hound_ai.process_mode = Node.PROCESS_MODE_INHERIT
	var d := _door()
	var at: Vector3 = d.global_position + Vector3(0, 1.3, 0) if d else porch_point()
	var face := _hin(Vector3(DOOR_MID.x, 2.05, DOOR_MID.z))
	await VeilSceneWalk.lead(world, [_hin(DOOR_STAND)], face, 1.5)
	c12._hold(true)
	var i_k := 0
	for gap in KNOCK:
		await get_tree().create_timer(gap, false).timeout
		Sfx.play("door_close", at, -4.0, 2.0 if i_k < 3 else 1.1)
		i_k += 1
	await get_tree().create_timer(1.5, false).timeout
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
			if tries >= 2:
				await _heard()
				return
			Sfx.bank_at("hound_growl", porch_point() + _outward() * 9.0 + Vector3(0, 1, 0), 3.0, 14.0)      # all this talking carries
	await _say("c12_noah_open")
	await _open_door()
	_hound_leaves()
	Dialogue.say("c12_noah_in", false, true)
	Game.set_flag("ch12_noah_door")
	_let_in()
	# and in: past the door, to where they talk
	await VeilSceneWalk.lead(world, [_hin(Vector3(DOOR_MID.x, 0.61, 3.0)), _hin(IN_PLAYER)], Vector3.INF, 1.9)
	c12._hold(true)


const DOOR_MID := Vector3(4.0, 0.61, 3.0)
const DOOR_STAND := Vector3(4.0, 0.61, 1.95)
const IN_PLAYER := Vector3(4.1, 0.61, 4.55)


## Two wrong answers at the door: the Hound has heard them. It is up the steps and on them; they get away from the porch, hurt, and have to come back.
func _heard() -> void:
	report["heard"] = int(report.get("heard", 0)) + 1
	var from := porch_point() + _outward() * 3.0 + Vector3(0, 0.8, 0)
	Sfx.bank_at("hound_bark", from, 6.0, 14.0)
	await c12.c8._turn_to(from, 0.3)
	if hound != null and is_instance_valid(hound):
		hound_ai.process_mode = Node.PROCESS_MODE_DISABLED
		var a := _ground(porch_point() + _outward() * 11.0)
		if not get_viewport().get_camera_3d().is_position_in_frustum(hound.global_position) or hound.global_position.distance_to(a) < 9.0:
			hound.global_position = a
		var b := _ground(porch_point() + _outward() * 1.2)
		hound.rotation.y = atan2(b.x - hound.global_position.x, b.z - hound.global_position.z)
		c12.c8._hplay(hound, "Run", 11.0)
		var tw := hound.create_tween()
		tw.tween_property(hound, "global_position", b, clampf(hound.global_position.distance_to(b) / 11.0, 0.4, 1.3))
		while tw.is_running():
			await Game.clock.frame
	VeilSceneGaze.mark(world, "c13_heard", from)
	Sfx.jumpscare("hound")
	Sfx.bank_at("hound_bite", player.global_position + Vector3(0, 1, 0), 3.0)
	c12._shake(0.5, 0.06)
	player.hurt_in_scene(20.0, from)
	await _try_again()
	if is_instance_valid(noah) and not Game.has_flag("ch12_noah_door"):
		noah.queue_free()                                      # (behind the shut door: nobody has seen him yet)
		noah = null
	_busy["knock"] = false


func _front_door() -> void:
	if door_it != null and is_instance_valid(door_it):
		return
	var d := _door()
	var inside: Vector3 = c11.far_farm.global_position - _outward() * 3.0
	var deg: float = world._toward_deg(d, 95.0, inside)
	door_it = Interactable.attach(d, {"kind": "hinge", "label": "Front Door", "open_deg": deg, "hinge_axis": Vector3.UP, "state_key": "ch12/HOUSE_19/" + DOOR_NAME})


func _open_door() -> void:
	if _door() == null:
		return
	_front_door()
	door_it.set_open(true)
	await get_tree().create_timer(1.2, false).timeout


func _ensure_noah(at := Vector3.INF) -> void:
	if noah != null and is_instance_valid(noah):
		return
	var spot := at
	if not spot.is_finite():
		spot = _hin(Vector3(4.9, 0.61, 5.0))                  # in the living room, behind the door, on its floor (he used to stand outside the wall and come through it: note #138)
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


## He steps back from the door into the room; Marcus, who saw it open, comes; the player walks in when they like.
func _let_in() -> void:
	_busy["knock"] = true
	if knock_it != null and is_instance_valid(knock_it):
		knock_it.prompt_text = ""
		knock_it.collision_layer = 0
	_walk(noah, _hin(IN_NOAH), 1.7)
	if not Game.has_flag("ch9_marcus_lost"):
		_marcus_comes()
	_in_t = 0.0
	Game.refresh_objective()
	c12._guide()


var _in_t := 0.0


func _inside_tick() -> void:
	if _busy.get("inside", false):
		return
	var a = world.animators.get("Noah")
	if a and not a.is_walking():
		if noah.global_position.distance_to(_hin(IN_NOAH)) > 0.8:
			_walk(noah, _hin(IN_NOAH), 1.7)
		else:
			a.face_towards(player.global_position)
	if not _in_house(player) or Dialogue.is_busy() or world.conversing:
		return
	_in_t += 0.2
	# everybody in before the door is shut; nobody is waited for for ever
	var waiting: bool = not Game.has_flag("ch9_marcus_lost") and not _busy.get("marcus_here", false)
	if companion == "Eddie" and not _in_house(c12._node("Eddie")):
		waiting = true
		c9.follows["Eddie"].stop()
		var e = world.animators.get("Eddie")
		if e and not e.is_walking():
			_walk(c12._node("Eddie"), _hin(IN_EDDIE), 2.4)
	if noah.global_position.distance_to(_hin(IN_NOAH)) > 1.2 or waiting and _in_t < 16.0:
		return
	_inside_talk()


func _inside_talk() -> void:
	_busy["inside"] = true
	var lost := Game.has_flag("ch9_marcus_lost")
	var a = world.animators.get("Noah")
	c12._hold(true)
	if companion == "Eddie":
		c9.follows["Eddie"].stop()
	if door_it != null and is_instance_valid(door_it):
		door_it.set_open(false)
	Sfx.play("door_close", porch_point(), 0.0)
	await get_tree().create_timer(0.7, false).timeout
	await VeilSceneGaze.face(world, func() -> Vector3: return noah.global_position + Vector3(0, 1.2, 0), 0.7, {"id": "c13_noah", "far": 3.0})
	if not lost:
		var m: Node3D = c12._node("Marcus")
		await _talk("c12_reunion_alive", [m, noah])
		c12._hold(true)
	await _talk("c12_noah_why", [noah])
	c12._hold(true)
	await _talk("c12_noah_account", [noah])
	c12._hold(true)
	if not Game.has_item("farmers_journal"):
		Game.add_item("farmers_journal")
	Sfx.play("pickup", player.global_position, -2.0)
	c12._hint("Noah gives you the farmer's journal.")
	if lost:
		await _say("c12_bereave")
		var i: int = await p4.choice.ask("NOAH:  \"Where's my dad?\"", ["\"He didn't make it.\"", "\"He was looking for you until the end.\"", "[Hand him the backpack]"], player)
		c12._hold(true)
		await _say(["c12_bereave_a", "c12_bereave_b", "c12_bereave_c"][clampi(i, 0, 2)])
		await _say("c12_noah_held")
		await _say("c12_noah_comfort")
	# weight on the roof, over their heads: dust, the light jumps, everybody looks up
	Sfx.hush(5.0)
	await get_tree().create_timer(0.9, false).timeout
	var roof := _hin(Vector3(4.2, 4.2, 5.2))
	for i in 3:
		Sfx.bank_at("ev_roof", roof + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)), 4.0, 12.0)
		c12._shake(0.35, 0.02)
		if i == 0:
			c12.c8._turn_to(roof, 0.7)
			VeilGroundDust.puff(world, _hin(Vector3(4.2, 2.6, 5.2)), 0.35)
		await get_tree().create_timer(0.8, false).timeout
	Sfx.play("grimtalon", roof + Vector3(0, 3, 0), 2.0, 1.00)
	await _talk("c12_noah_roof", [noah])
	c12._hold(true)
	noah_state().merge({"status": "found", "role": "signaller", "companion": companion}, true)      # (before the flag: a flag saves the game)
	Game.set_flag("ch12_noah_found")
	report["found"] = true
	if a:
		a.set_mood("scared")
	_group_follows()
	c12._hold(false)
	_busy["knock"] = false
	_busy["inside"] = false
	world.save_checkpoint("chapter12_noah")              # the repeat-safe milestone: never replayed; a death on the way home comes back to here
	Game.refresh_objective()
	c12._guide()
	c12._hint("Run for the mill house with Noah.")


func _group_follows() -> void:
	if noah_follow and not noah_follow.active:
		noah_follow.start()
	if companion == "Eddie":
		c9._start_follow("Eddie", false)
	if not Game.has_flag("ch9_marcus_lost"):
		c9._start_follow("Marcus", false)


# ------------------------------------------------------------------ the run home
var _flock: Array = []
var _snatch: Node
var _out_t := 0.0


## Out of the house: they are up there. They circle lower while the group makes for the open ground; there the sprint begins. Whoever dawdles, or goes round some other way, is dived at (crouch).
func _run_tick(p: Vector3) -> void:
	if _busy.get("ran", false) or _busy.get("run", false):
		return
	var from_house := Vector2(p.x - c11.far_farm.global_position.x, p.z - c11.far_farm.global_position.z).length()
	if _flock.is_empty():
		if from_house > 40.0:
			_busy["ran"] = true                                 # (an older save, already out in the field)
			return
		if c11.far_farm.to_local(p).z > 2.6:
			return                                             # still indoors
		_flock = VeilGrimtalon.flock(world, 5, p, player, Vector2(13.0, 24.0), Vector2(12.0, 19.0), Vector2(15.0, 20.0), VeilGrimtalon.SCALE, 60.0)      # (they come flying in, out of the mist)
		_out_t = 0.0
		Sfx.play("grimtalon", p + Vector3(0, 18, 0), 4.0, 0.97)
		Dialogue.say("c12_run", false, true)
		Sfx.play_music(RUN_MUSIC, true, -7.0, 0.8)
		c12._guide()
		return
	_out_t += 0.2
	if p.x < -88.0 and p.z > -104.0 and p.z < -30.0 and not world.player_held():
		var way := _way_from(p)
		if way.size() > 2:
			_claw_run(way)
			return
	if p.distance_to(c10.hl(c10.PORCH)) < 24.0:
		_birds_leave()
	elif _out_t > 11.0 and not world.player_held():
		_out_t = 0.0
		if _snatch == null:
			_snatch = load("res://game/world/bird_snatch.gd").new()
			add_child(_snatch)
			_snatch.setup(world)
		if _snatch.can_start():
			_snatch.trigger()


## The rest of the set way from where the player is, if the first stretch to it is clear.
func _way_from(p: Vector3) -> Array:
	var out: Array = [p]
	for q in RUN_WAY:
		if q.z > p.z + 5.0:
			out.append(_ground(q))
	if out.size() < 3:
		return []
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.4
	var sp: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var n := int(p.distance_to(out[1]) / 0.6) + 1
	for i in n:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = 1 | 2 | 4
		q.exclude = [player.get_rid()]
		q.transform = Transform3D(Basis(), _ground(p.lerp(out[1], float(i) / n)) + Vector3(0, 1.1, 0))
		if not sp.intersect_shape(q, 1).is_empty():
			return []
	return out


func _claw_run(way: Array) -> void:
	_busy["run"] = true
	report["runs"] = int(report.get("runs", 0)) + 1
	var allies: Array = [{"anim": world.animators["Noah"], "side": -0.7, "behind": -2.0}]
	noah_follow.stop()
	if companion == "Eddie":
		c9.follows["Eddie"].stop()
		allies.append({"anim": world.animators["Eddie"], "side": 1.2, "behind": 2.0})
	if not Game.has_flag("ch9_marcus_lost"):
		c9.follows["Marcus"].stop()
		allies.append({"anim": world.animators["Marcus"], "side": -1.2, "behind": 1.6})
	c12._hint("[A] Left   [D] Right   [Ctrl] Down  -  get out from under the claws")
	claws = CLAWS.new()
	claws.auto = auto_claws
	add_child(claws)
	var r: Dictionary = await claws.run(world, way, {"allies": allies, "dives": 7, "speed": 6.0, "music": RUN_MUSIC, "events": [{"at": 0.66, "call": _grab_noah}]})
	report["claws"] = r
	claws.queue_free()
	player.set_physics_process(true)
	if player.health <= 0.0:
		return                                             # YOU DIED: RETRY is in Noah's house again
	_busy["ran"] = true
	_busy["run"] = false
	c12._hold(false)
	_group_follows()
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 4.0)
	c12._hint("The door! Go!")
	c12._guide()


var claws: Node
var auto_claws := ""                         ## (tests)


## Half way one of them comes from behind for the boy: it has him by the shoulders, off the ground, and the player hangs on (click). Lost or won he is let go: Noah is never taken; losing is paid in blood.
func _grab_noah() -> void:
	report["grabs"] = int(report.get("grabs", 0)) + 1
	var a = world.animators["Noah"]
	a.walk_to([])
	a.set_mood("scared")
	var floor_at: Vector3 = noah.global_position
	var back := (player.global_position - noah.global_position) * Vector3(1, 0, 1)
	back = back.normalized() if back.length() > 0.1 else Vector3.BACK
	var g := VeilGrimtalon.spawn(world, floor_at - back * 30.0 + Vector3(0, 17.0, 0), atan2(back.x, back.z))
	g.scripted()
	g.manual_pose = true
	g.carrying = true
	g.flap_rate = 2.4
	Sfx.play("grimtalon", floor_at + Vector3(0, 8, 0), 6.0, 1.03)
	var start: Vector3 = g.global_position
	var t := 0.0
	while t < 0.62:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		var k := minf(t / 0.62, 1.0)
		g._look_along(back.lerp(back + Vector3(0, -0.4, 0), 1.0 - k), 0.0)
		g._pose()
		var grip: Vector3 = g.global_position - g.grip_point()
		g.global_position = start.lerp(a.shoulders() + grip, k * k)
		_look_at_noah(dt)
	a.hang = 1.0                                                  # it has him by the shoulders: he fights it with everything he has
	var high: float = a.shoulders().y - floor_at.y
	Sfx.jumpscare("bird")
	VeilSceneGaze.mark(world, "c13_grabbed", noah.global_position + Vector3(0, 1.2, 0))
	Dialogue.say("c12_noah_caught", false, true)
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	var res := {"over": false, "won": false}
	_hold_on(sg, res)
	var s := 0.0
	var cry := 0.7
	var yaw0: float = noah.global_rotation.y
	var size0: Vector3 = noah.global_basis.get_scale()
	while not res["over"]:
		await Game.clock.frame
		var dt := get_process_delta_time()
		s += dt
		var prog: float = sg.rescue_progress()
		if auto_claws == "good":
			sg._prog = minf(sg._prog + dt * 0.5, 1.0)
		# the bird pulls, up and away, in beats of its wings; he hangs from its feet and swings under them, and every click brings him down a little
		var lift := (lerpf(1.7, 0.25, prog) + maxf(sin(s * 6.5), 0.0) * 0.28) * minf(s * 3.5, 1.0)
		var held := floor_at + Vector3(sin(s * 4.1) * 0.22, high + lift, 0) - back * 0.5 * minf(s, 1.0) * (1.0 - prog)
		var tilt := Basis(back.cross(Vector3.UP).normalized(), 0.32 + sin(s * 5.3) * 0.26) * Basis(back, sin(s * 6.9) * 0.24)
		noah.global_basis = noah.global_basis.orthonormalized().slerp(tilt * Basis(Vector3.UP, yaw0), minf(dt * 9.0, 1.0)).scaled(size0)
		noah.global_position = noah.global_position.lerp(held - noah.global_basis.orthonormalized() * Vector3(0, high, 0), minf(dt * 12.0, 1.0))
		g.flap_rate = 4.4
		g.amp = 1.0
		g._look_along(back + Vector3(0, 0.3, 0), 0.0)
		g._pose()
		g.global_position += a.shoulders() - g.grip_point()
		cry -= dt
		if cry <= 0.0:
			cry = randf_range(0.9, 1.5)
			Sfx.play("grimtalon", g.global_position, 2.0, randf_range(0.95, 1.15))
		_look_at_noah(dt)
	# it lets go
	report["grab_won"] = res["won"]
	Sfx.play("grimtalon", g.global_position, 4.0, 1.09)
	g.manual_pose = false
	g.carrying = false
	g.retire(back, 9.0)
	a.hang = 0.0
	var y0: float = noah.global_position.y
	var b0 := noah.global_basis.orthonormalized()
	var t2 := 0.0
	while t2 < 0.3:
		await Game.clock.frame
		t2 += get_process_delta_time()
		var k2 := minf(t2 / 0.3, 1.0)
		noah.global_position = Vector3(noah.global_position.x, lerpf(y0, floor_at.y, k2 * k2), noah.global_position.z)
		noah.global_basis = b0.slerp(Basis(Vector3.UP, yaw0), k2).scaled(size0)
	noah.global_basis = Basis(Vector3.UP, yaw0).scaled(size0)
	if not res["won"]:
		Sfx.play("hurt", player.global_position, 3.0)
		player.damage(25.0, g.global_position)              # its talons are in the player's arm before it lets the boy go
	if player.health > 0.0:
		Dialogue.say("c12_noah_free_lost" if Game.has_flag("ch9_marcus_lost") else "c12_noah_free", false, true)


func _hold_on(sg: Node, res: Dictionary) -> void:
	res["won"] = await sg.rescue("IT HAS NOAH!  HOLD ON TO HIM!", "LEFT CLICK, AGAIN AND AGAIN", 6.5, "hs_hold", 0.085)
	res["over"] = true


func _look_at_noah(dt: float) -> void:
	var d: Vector3 = noah.global_position + Vector3(0, 1.3, 0) - player.camera.global_position
	player.set_yaw_pitch(lerp_angle(player.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 7.0)), lerpf(player.head.rotation.x, clampf(asin(clampf(d.normalized().y, -1.0, 1.0)), -0.5, 0.6), minf(1.0, dt * 7.0)))


func _birds_leave() -> void:
	VeilGrimtalon.retire_all(_flock, Vector3(-0.4, 0, -1))
	_flock = []
	_busy["ran"] = true


# ------------------------------------------------------------------ the way back, and 13.1
func _return_tick(p: Vector3) -> void:
	if _busy.get("arrive", false) or noah == null or not is_instance_valid(noah):
		return
	_run_tick(p)
	if _busy.get("run", false):
		return
	var porch: Vector3 = c10.hl(c10.PORCH)
	if p.distance_to(porch) < 7.0 and noah.global_position.distance_to(p) < 12.0:
		_arrive()


func _arrive() -> void:
	_busy["arrive"] = true
	c12._hold(true)
	if not _flock.is_empty():
		Sfx.play("grimtalon", player.global_position + Vector3(0, 12, 0), 4.0, 1.00)
		_birds_leave()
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
	c10.shut_doors()
	await get_tree().create_timer(0.5, false).timeout
	await hud.fade_to(0.0, 0.8)
	Game.set_flag("ch12_noah_home")
	noah_state()["status"] = "home"
	report["home"] = true
	var npcs: Array = [c12._node("Eddie"), c12._node("Ruth"), noah]
	await _talk("c12_arrive_lost" if Game.has_flag("ch9_marcus_lost") else "c12_arrive_alive", npcs)
	var all: Array = [noah, c12._node("Eddie"), c12._node("Ruth"), c12._node("Sarah")]
	await _talk("c12_below_why", all.filter(func(n): return n == noah or not VeilWho.gone(String(n.name))))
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
	_ensure_noah(c10._hfloor(NOAH_HOME_SPOT))
	if noah_follow != null and noah_follow.active:
		noah_follow.stop()
	noah.global_position = c10._hfloor(NOAH_HOME_SPOT)           # (only behind black, or on a load; on the room's floor: a ray from above finds the ceiling)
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
		player.health = maxf(player.health, 60.0)                # (a fair start to the run home)
		player.health_changed.emit(player.health, player.MAX_HEALTH)
		var indoors: bool = c11.far_farm.to_local(player.global_position).z > 2.6 and _in_house(player)
		_ensure_noah(_hin(IN_NOAH) if indoors else player.global_position)
		if indoors:
			_front_door()
		else:
			noah_follow.recover_behind(noah_follow.gap)
		noah_follow.start()
	companion = String(noah_state().get("companion", companion))
	if Game.has_flag("ch12_noah_door") and not Game.has_flag("ch12_noah_found"):
		_ensure_noah(_hin(IN_NOAH))                              # the door stands open, he is in the room
		_front_door()
		door_it.set_open(true)
		_let_in.call_deferred()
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


func _process(_dt: float) -> void:
	if not Game.has_flag("ch12_noah_home") or Game.has_flag("chapter_14_complete") or c10 == null:
		return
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
