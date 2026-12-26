extends Node
class_name VeilChapter6
## THE VEIL - Chapter 6 "Voices in the Mist" (Act II). Starts when the player sleeps after Chapter 5 (flag
## c5_rested); created by chapter5.gd. All state lives in story flags + Game.world_state["ch6"], so loads rebuild
## the chapter without replaying finished events.
##
## Marcus heard a voice -> Eddie -> check supplies, head out (Eddie follows: VeilCompanionFollow from Chapter 5) ->
## the bungalow HOUSE_06 two lots past the cottage: Ruth + Sarah at their door (3 choices; "invite" = they follow)
## -> a voice deeper in the houses (subtitles + restrained audio; source never shown) -> investigate (Hound in the
## back alley) or retreat (Hound on the east route home) -> avoid / escape it (VeilHoundAI; no kill needed) ->
## back inside -> report to Marcus (line depends on the survivor choice) -> "CHAPTER 6 COMPLETE". No Chapter 7.
## Dialogue: the approved Chapter 6 script (game/data/dialogue.json, ids c6_*).

const FOLLOW := preload("res://game/npc/companion_follow.gd")
const HOUND_AI := preload("res://game/enemies/hound_ai.gd")
const MIMIC := preload("res://game/enemies/mimic_hound.gd")
const HOUND_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const RUTH_PATH := "res://THE_VEIL_ASSETS_V2/06_Characters/Civilians/CHR_Ruth.glb"
const SARAH_PATH := "res://THE_VEIL_ASSETS_V2/06_Characters/Civilians/CHR_Sarah.glb"
const RUTH_FACE := "res://THE_VEIL_ASSETS_V2/06_Characters/Facial/Faces/T_Face_Ruth.png"
const SARAH_FACE := "res://THE_VEIL_ASSETS_V2/06_Characters/Facial/Faces/T_Face_Sarah.png"
const STATE := "ch6"

const RS_HOUSE := "HOUSE_06"                          # single-storey bungalow, front door (2.6, 3.2) house-local
# supermarket-local
const MARCUS_WATCH := Vector3(-2.0, 0.04, 6.9)
const EDDIE_SHELTER := Vector3(6.2, 0.04, 4.05)
const RUTH_SPOT := Vector3(8.6, 0.04, 6.8)
const SARAH_SPOT := Vector3(2.5, 0.04, 3.5)             # by the front doors, just inside: she waits there to hand over the gun the morning after she is taken in
# HOUSE_06-local
const RUTH_DOOR := Vector3(2.75, 0.6, 4.05)                 # both can be seen through the open door from the path up to it
const SARAH_DOOR := Vector3(2.3, 0.6, 4.75)
const YARD := [Vector3(0.0, 1.5, -1.6), Vector3(10.0, 3.0, 9.2)]   # front yard, from the fence gap to the porch
# world (measured on the collision map: open alley z -76..-77 behind the first house row, side street x 56-67)
const INVESTIGATE_SPOT := Vector3(47.0, 0.2, -77.0)
const ALLEY_PATROL := [Vector3(35.0, 0.2, -76.9), Vector3(46.0, 0.2, -76.9)]   # straight, clear of the fence posts
const RETREAT_PATROL := [Vector3(61.0, 0.2, -36.0), Vector3(65.0, 0.2, -27.0), Vector3(58.0, 0.2, -30.0)]
# where the branch's Hound scene begins: the player's own position must enter these (checked every tick)
const INVESTIGATE_AREA := [Vector3(47.0, 1.5, -77.0), Vector3(7.0, 3.0, 3.6)]      # end of the alley, under the marker
const RETREAT_AREA := [Vector3(58.5, 1.5, -47.5), Vector3(11.0, 3.0, 4.0)]         # east route home, by the store's corner
const INVESTIGATE_HOUND := Vector3(37.0, 0.2, -76.9)    # it comes out of the fog ~10 m ahead, in view
const ESCAPE_DISTANCE := 24.0                          # out of the Hound's reach: encounter over
const CHECKPOINT_HEALTH := 22.0                        # below this a bite ends in the safe checkpoint, not death

var world: Node
var c5: Node
var p4: Node
var market: Node3D
var player: Node3D
var hud: Node
var rs_house: Node3D
var eddie: Node3D
var marcus: Node3D
var ruth: Node3D
var sarah: Node3D
var ruth_follow: VeilCompanionFollow
var sarah_follow: VeilCompanionFollow
var hound: CharacterBody3D
var hound_ai: Node
var hound_spawns := 0
var voice_runs := 0
var its := {}
var _yard: Area3D
var _door: Interactable
var _streams := {}
var _busy := {}
var _tick := 0.0
var _growl: AudioStreamPlayer3D
var _inv_area: Area3D
var _ret_area: Area3D


func begin(w: Node, chapter5: Node, restoring: bool) -> void:
	world = w
	c5 = chapter5
	p4 = c5.p4
	market = w.market
	player = w.player
	hud = w.hud
	rs_house = w.get_node("Residential/Houses/" + RS_HOUSE)
	eddie = w.eddie
	marcus = w.marcus
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"eddie": "shelter", "ruth_sarah": "house"}
	_make_sounds()
	_setup_npcs()
	_setup_ruth_sarah()
	_setup_rest()
	Dialogue.choices_offered.connect(_on_choices)
	if not Game.has_flag("ch6_started"):
		Game.set_flag("ch6_started")
		_title.call_deferred()
	_apply(restoring)
	if Game.has_flag("ch6_rested"):
		_start_chapter7(true)
	Game.refresh_objective()


## Chapter 7 continues after the night that follows Chapter 6; it is a child of this node.
var chapter7: Node
func _start_chapter7(restoring: bool) -> void:
	if chapter7 != null:
		return
	chapter7 = load("res://game/world/chapter7.gd").new()
	chapter7.name = "Chapter7"
	add_child(chapter7)
	chapter7.begin(world, self, restoring)


func _title() -> void:
	await Game.clock.frame                   # (after a night the card is part of the waking: this is for a start from the menu)
	await hud.chapter_cut(7, "THE SUPERMARKET")


func st() -> Dictionary:
	return Game.world_state[STATE]


func hl(p: Vector3) -> Vector3:
	return rs_house.global_transform * p


# ------------------------------------------------------------------ setup
func _setup_npcs() -> void:
	for pair in [["npc_Eddie", _talk_eddie], ["npc_Marcus", _talk_marcus]]:
		var it: Interactable = p4.its.get(pair[0])
		if it:
			it.used.connect(pair[1])
			its[pair[0]] = it
	c5.its["stash"].used.connect(_check_supplies)
	c5.its["exit"].used.connect(_head_out)
	c5.eddie_follow.run_speed = 4.6                   # keeps up with a sprinting player during the chase


func _setup_ruth_sarah() -> void:
	ruth = world._spawn_npc(load(RUTH_PATH), load(RUTH_FACE), rs_house, RUTH_DOOR, 0.0, "Ruth")
	sarah = world._spawn_npc(load(SARAH_PATH), load(SARAH_FACE), rs_house, SARAH_DOOR, 0.0, "Sarah")
	ruth_follow = FOLLOW.new()
	ruth_follow.gap = 3.6
	ruth.add_child(ruth_follow)
	ruth_follow.setup(ruth, player)
	sarah_follow = FOLLOW.new()
	sarah_follow.gap = 4.8
	sarah.add_child(sarah_follow)
	sarah_follow.setup(sarah, player)
	for f in [ruth_follow, sarah_follow]:
		f.run_speed = 4.6
	# their front door opens only for the conversation; the house itself is not explorable (doorway blocked)
	var fd := rs_house.find_child("INT_Door_Front", true, false) as Node3D
	if fd:
		var deg: float = world._toward_deg(fd, 95.0, hl(Vector3(2.0, 1.6, 5.0)))
		_door = Interactable.attach(fd, {"kind": "hinge", "label": "Front Door", "open_deg": deg, "hinge_axis": Vector3.UP,
			"state_key": "ch6/%s/INT_Door_Front" % RS_HOUSE})
		_door.collision_layer = 0
		var block := StaticBody3D.new()
		block.name = "C6_RuthSarahDoorway"
		block.collision_layer = 512                    # player.gd PLAYER_ONLY: Ruth and Sarah themselves come out through it when they are invited
		block.collision_mask = 0
		block.add_to_group("veil_talk_transparent")    # keeps the player out, not the conversation
		var cs := CollisionShape3D.new()
		var bb := BoxShape3D.new()
		bb.size = Vector3(1.3, 2.2, 0.5)
		cs.shape = bb
		block.add_child(cs)
		rs_house.add_child(block)
		block.position = Vector3(2.6, 1.7, 3.45)
	_yard = world._area("C6_RuthSarahYard", hl(YARD[0]), YARD[1], 2, func(b): if b == player: _ruth_sarah(), rs_house.global_transform.basis)
	_inv_area = world._area("C6_InvestigateArea", INVESTIGATE_AREA[0], INVESTIGATE_AREA[1], 2, func(_b): pass)
	_ret_area = world._area("C6_RetreatRouteArea", RETREAT_AREA[0], RETREAT_AREA[1], 2, func(_b): pass)


func _setup_rest() -> void:
	var r: VeilRestPoint = p4.rest
	if r == null:
		return
	if r.slept.is_connected(c5._on_rest):
		r.slept.disconnect(c5._on_rest)
	r.can_rest = func() -> bool: return Game.has_flag("chapter_6_complete")
	r.slept.connect(_on_rest)


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply(restoring: bool) -> void:
	var s := st()
	var out := Game.has_flag("ch6_left_supermarket") and not Game.has_flag("ch6_returned_to_supermarket")
	if String(s.get("eddie", "shelter")) == "following":
		c5._reparent(eddie, world)
		c5.eddie_follow.recover_behind(2.4)
		c5.eddie_follow.start()
	else:
		c5._reparent(eddie, market)
		world.place_survivor(eddie, EDDIE_SHELTER)
		var crate_n = world.expedition.supply_chest if world.get("expedition") and world.expedition.get("supply_chest") else null
		world.animators["Eddie"].face_towards((crate_n as Node3D).global_position if crate_n else c5.ml(c5.STASH))
	if marcus:
		c5._reparent(marcus, market)
		world.place_survivor(marcus, MARCUS_WATCH)
		world.animators["Marcus"].face_towards(c5.ml(Vector3(0.0, 1.5, 0.0)))
	match String(s.get("ruth_sarah", "house")):
		"following":
			for pair in [[ruth, ruth_follow, 3.6], [sarah, sarah_follow, 4.8]]:
				c5._reparent(pair[0], world)
				pair[0].visible = true
				pair[1].recover_behind(pair[2])
				pair[1].start()
		"shelter":
			for pair in [[ruth, RUTH_SPOT], [sarah, SARAH_SPOT]]:
				c5._reparent(pair[0], market)
				world.place_survivor(pair[0], pair[1])
				pair[0].visible = true
		_:
			var shown := Game.has_flag("ch6_ruth_sarah_heard") and not Game.has_flag("ch6_ruth_sarah_met")
			ruth.visible = shown
			sarah.visible = shown
	# saves made before this fix: an encounter already under way counts as its area reached
	if Game.has_flag("ch6_hound_encounter_started") and not Game.has_flag("ch6_hound_encounter_complete"):
		if Game.has_flag("ch6_voice_choice_investigate") and not Game.has_flag("ch6_investigation_reached"):
			Game.flags["ch6_investigation_reached"] = true
		if Game.has_flag("ch6_voice_choice_retreat") and not Game.has_flag("ch6_retreat_route_reached"):
			Game.flags["ch6_retreat_route_reached"] = true
	if Game.has_flag("ch6_voice_choice_made") and not Game.has_flag("ch6_voice_resolved") and Game.has_flag("ch6_investigation_reached"):
		Game.flags["ch6_voice_resolved"] = true
	# the Hound: only once its branch area was reached, never two; a load mid-encounter puts it back on patrol
	if _area_reached() and not Game.has_flag("ch6_hound_encounter_complete"):
		_spawn_hound()
		if restoring:
			hound_ai.reset_to_patrol(player.global_position)
	_refresh_prompts()
	_guide()


func _refresh_prompts() -> void:
	if its.has("npc_Marcus"):
		var talk := not Game.has_flag("ch6_marcus_briefing_complete") or \
			(Game.has_flag("ch6_returned_to_supermarket") and not Game.has_flag("chapter_6_complete"))
		its["npc_Marcus"].prompt_text = "[E] Talk" if talk else ""
	if its.has("npc_Eddie"):
		its["npc_Eddie"].prompt_text = "[E] Talk" if Game.has_flag("ch6_marcus_briefing_complete") and not Game.has_flag("ch6_eddie_talked") else ""
	c5.its["stash"].prompt_text = ""                    # (the supplies check is at the shelter supply crate)
	c5.its["exit"].prompt_text = Interactable.key_hint() + "OPEN DOOR" if Game.has_flag("ch6_eddie_ready") and String(st().get("eddie", "")) != "following" \
		and not Game.has_flag("ch6_returned_to_supermarket") else ""


## One destination marker at a time, so the player never has to guess where to go.
func _guide() -> void:
	world._clear_beacon("c6")
	if Game.has_flag("ch6_left_supermarket") and not Game.has_flag("ch6_house_found"):
		world._beacon("c6", hl(Vector3(2.6, 3.0, 1.0)), Color(0.8, 0.9, 1.0))
	elif Game.has_flag("ch6_voice_choice_investigate") and not Game.has_flag("ch6_investigation_reached"):
		world._beacon("c6", INVESTIGATE_SPOT + Vector3(0, 2.5, 0), Color(0.8, 0.9, 1.0))
	elif (Game.has_flag("ch6_hound_encounter_complete") or Game.has_flag("ch6_voice_choice_retreat")) \
			and not Game.has_flag("ch6_returned_to_supermarket"):
		world._beacon("c6", c5.ml(Vector3(0, 3.0, -1.5)), Color(0.8, 0.9, 1.0))


## The HUD destination marker (Chapter 5 polish system): only the current objective's target. Hidden while the
## Hound hunts the player, so the encounter keeps its tension.
func _update_marker() -> void:
	if not hud.has_method("set_marker"):
		return
	var t: Variant = null
	var label := ""
	if not Game.has_flag("ch6_marcus_briefing_complete"):
		t = marcus
		label = "MARCUS"
	elif not Game.has_flag("ch6_eddie_talked"):
		t = eddie
		label = "EDDIE"
	elif not Game.has_flag("ch6_eddie_ready"):
		var crate = world.expedition.supply_chest if world.get("expedition") and world.expedition.get("supply_chest") else null
		t = (crate as Node3D).global_position + Vector3(0, 0.9, 0) if crate else c5.ml(c5.STASH + Vector3(0, 0.3, 0))
		label = "SUPPLIES"
	elif not Game.has_flag("ch6_eddie_following"):
		t = c5.ml(c5._door_spot())
		label = "EXIT"
	elif not Game.has_flag("ch6_left_supermarket"):
		t = c5.ml(Vector3(0, 1.4, -2.5))
		label = "EXIT"
	elif not Game.has_flag("ch6_ruth_sarah_met"):
		t = hl(Vector3(2.6, 1.6, 3.0))
		label = "HOUSE"
	elif not Game.has_flag("ch6_voice_choice_made"):
		t = null
	elif Game.has_flag("ch6_voice_choice_investigate") and not Game.has_flag("ch6_investigation_reached"):
		t = INVESTIGATE_SPOT + Vector3(0, 1.4, 0)
		label = "VOICE"
	elif Game.has_flag("ch6_voice_choice_investigate") and not Game.has_flag("ch6_hound_encounter_complete"):
		t = null                                      # at the spot: the Hound scene, no marker until it gives chase
		if _chase_leg >= 0 and _chase_leg < CHASE_ROUTE.size():
			t = CHASE_ROUTE[_chase_leg] + Vector3(0, 1.2, 0)
			label = "RUN"
	elif Game.has_flag("ch6_hound_encounter_started") and not Game.has_flag("ch6_hound_encounter_complete"):
		t = null
	elif not Game.has_flag("ch6_returned_to_supermarket"):
		t = c5.ml(Vector3(0, 1.4, -1.5)) if not c5._in_store(market.to_local(player.global_position)) else c5.ml(Vector3(0, 1.4, 5.0))
		label = "SUPERMARKET"
	elif not Game.has_flag("chapter_6_complete"):
		t = marcus
		label = "MARCUS"
	hud.set_marker(t, label)


# ------------------------------------------------------------------ scenes 1-2: Marcus, Eddie, preparing
func _talk_marcus(_b: Node) -> void:
	if _busy.get("talk", false):
		return
	if Game.has_flag("ch6_returned_to_supermarket") and not Game.has_flag("chapter_6_complete"):
		_report()
		return
	if Game.has_flag("ch6_marcus_briefing_complete"):
		return
	_busy["talk"] = true
	its["npc_Marcus"].prompt_text = ""
	await c5._talk("c6_marcus", marcus)
	Game.set_flag("ch6_marcus_briefing_complete")
	_busy["talk"] = false
	_refresh_prompts()


func _talk_eddie(_b: Node) -> void:
	if not Game.has_flag("ch6_marcus_briefing_complete") or Game.has_flag("ch6_eddie_talked") or _busy.get("talk", false):
		return
	_busy["talk"] = true
	its["npc_Eddie"].prompt_text = ""
	await c5._talk("c6_eddie", eddie)
	Game.set_flag("ch6_eddie_talked")
	_busy["talk"] = false
	_refresh_prompts()


func _check_supplies(_b: Node) -> void:
	if not Game.has_flag("ch6_eddie_talked") or Game.has_flag("ch6_eddie_ready"):
		return
	if not hud.inv_panel.visible:
		hud.toggle_inventory()
	var crate = world.expedition.supply_chest if world.get("expedition") and world.expedition.get("supply_chest") else null
	Sfx.play("pickup", (crate as Node3D).global_position if crate else c5.ml(c5.STASH), -12.0, 0.7)
	Game.set_flag("ch6_eddie_ready")                  # Eddie is ready to follow once the supplies are checked
	_refresh_prompts()


func _head_out(_b: Node) -> void:
	if not Game.has_flag("ch6_eddie_ready") or String(st().get("eddie", "")) == "following" or _busy.get("out", false) \
			or Game.has_flag("ch6_returned_to_supermarket"):
		return
	_busy["out"] = true
	var i: int = await p4.choice.ask("Head out with Eddie now?", ["Let's go", "Not yet"], player)
	if i != 0:
		_busy["out"] = false
		return
	if hud.inv_panel.visible:
		hud.toggle_inventory()
	c5.its["exit"].prompt_text = ""
	c5._set_doors(true)
	# he follows at once (the follow walks him out through the open doors): no separate walk to the door first,
	# which left him standing there while the player was already down the street
	st()["eddie"] = "following"
	c5._reparent(eddie, world)
	c5.eddie_follow.start()
	Game.set_flag("ch6_eddie_following")
	_busy["out"] = false
	_refresh_prompts()


# ------------------------------------------------------------------ scenes 3-4: the street, Ruth and Sarah
func _ruth_sarah() -> void:
	if not Game.has_flag("ch6_left_supermarket") or Game.has_flag("ch6_ruth_sarah_met") or _busy.get("rs", false):
		return
	_busy["rs"] = true                                # runtime only: a load before the choice offers it again
	if not Game.has_flag("ch6_house_found"):
		Game.set_flag("ch6_house_found")
	_guide()
	if Dialogue.is_busy():
		await c5._wait_for(func(): return not Dialogue.is_busy(), 20.0)
	Game.set_flag("ch6_ruth_sarah_heard")
	Sfx.play("door_close", hl(Vector3(2.4, 1.2, 4.6)), -10.0, 0.7)
	await get_tree().create_timer(1.0, false).timeout
	ruth.visible = true
	sarah.visible = true
	if _door and not _door.is_open:
		_door.set_open(true)
	# they talk once the protagonist can actually see them (the yard trigger fires at the fence, where the house
	# corner still hides the door): the shared talk camera frames Ruth then; plain lines only if that never happens
	await c5._wait_for(func(): return world.can_talk(ruth) and world.can_talk(sarah), 12.0)
	if not world.can_talk(ruth):
		await c5._wait_for(func(): return world.can_talk(ruth), 6.0)
	c5._talk_start("c6_ruth_sarah", ruth)


func _on_choices(id: String, choices: Array) -> void:
	if id == "c6_ruth_sarah" and not Game.has_flag("ch6_ruth_sarah_met"):
		var c := await _ask(choices)
		var key := String(c["flag"]).trim_prefix("ch6_ruth_sarah_choice_")
		st()["ruth_sarah_choice"] = key                 # ch6_ruth_sarah_choice = "invite" / "directions" / "leave"
		Game.set_flag(c["flag"])
		await c5._say_wait(c["next"])
		if key == "invite":
			st()["ruth_sarah"] = "following"            # they gather their things and walk behind the group
			for pair in [[ruth, ruth_follow], [sarah, sarah_follow]]:
				c5._reparent(pair[0], world)
				pair[1].start()
		else:
			await get_tree().create_timer(1.0, false).timeout
			if _door and _door.is_open:
				_door.set_open(false)
				await get_tree().create_timer(1.2, false).timeout              # shut first: nobody vanishes in an open doorway
			ruth.visible = false
			sarah.visible = false
		Game.set_flag("ch6_ruth_sarah_met")
		_refresh_prompts()
	elif id == "c6_voice_eddie" and not Game.has_flag("ch6_voice_choice_made"):
		var c2 := await _ask(choices)
		var key2 := String(c2["flag"]).trim_prefix("ch6_voice_choice_")
		st()["voice_choice"] = key2                     # ch6_voice_choice = "investigate" / "retreat"
		Game.set_flag(c2["flag"])
		await c5._say_wait(c2["next"])
		# no Hound yet: investigate keeps "Investigate the distant voice" active until the player walks into the
		# investigation area; retreat starts the way home (its Hound waits on the east route)
		Game.set_flag("ch6_voice_choice_made")
		if key2 == "retreat":
			Game.set_flag("ch6_voice_resolved")
		_guide()


func _ask(choices: Array) -> Dictionary:
	var texts: Array = []
	for c in choices:
		texts.append(c["text"])
	var i: int = await p4.choice.ask("", texts, player)
	return choices[clampi(i, 0, choices.size() - 1)]


# ------------------------------------------------------------------ scene 5: the voice (once; source never shown)
func _voice() -> void:
	if Game.has_flag("ch6_voice_heard") or _busy.get("voice", false):
		return
	_busy["voice"] = true
	voice_runs += 1
	Game.set_flag("ch6_voice_heard")
	var src := Vector3(40.0, 1.6, -84.0)               # deeper in the houses, behind the alley fences: never shown
	_play("breath", src, -6.0)
	await c5._say_wait("c6_voice")
	await get_tree().create_timer(0.8, false).timeout
	_busy["voice_reoffer"] = true
	await c5._talk("c6_voice_eddie", eddie)
	_busy["voice"] = false


# ------------------------------------------------------------------ scene 6: the Hound
func _spawn_hound() -> void:
	if hound != null and is_instance_valid(hound):
		return
	var ps := load(VeilMeshyNpcs.monster_scene(HOUND_PATH)) as PackedScene
	hound = ps.instantiate() as CharacterBody3D
	hound.name = "C6_Hound"
	world.add_child(hound)
	hound_spawns += 1
	var investigate := Game.has_flag("ch6_voice_choice_investigate")
	var pts: Array = (ALLEY_PATROL if investigate else RETREAT_PATROL).duplicate()
	hound.global_position = INVESTIGATE_HOUND if investigate else pts[0]
	# the Hound's own Pack 07 textures read milky white under the lamps and in the fog: the dark creature look
	VeilCreatureLook.apply_skitter(hound, hound.global_position.y)
	hound_ai = HOUND_AI.new()
	hound_ai.name = "AI"
	hound.add_child(hound_ai)
	hound_ai.setup(hound, player, pts)
	hound_ai.noticed.connect(_on_noticed)
	hound_ai.bit.connect(_on_bit)
	if investigate:
		if flee_enabled and scripted_chase:
			_mimic(INVESTIGATE_HOUND)                            # what has been calling for help
		else:
			_hound_entrance(INVESTIGATE_HOUND)                   # it comes over the fence line at a run and leaps in (review note #37), not out of nowhere
	_growl = AudioStreamPlayer3D.new()
	_growl.stream = _streams["growl"]
	_growl.volume_db = -8.0
	_growl.unit_size = 5.0
	_growl.max_distance = 30.0
	hound.add_child(_growl)
	_growl.position = Vector3(0, 0.9, 0.8)
	if not _busy.get("mimic", false):
		_growl.play()


## What was calling for help (the owner's note of 2026-12-25: the dog of the voice had to be more frightening). It stands down the alley with its back to them, bigger than a dog should be, and the voice comes out of
## IT, its jaws going with it: "Can somebody help me?". It stops. The head comes round, too far and on its side, the view goes in on it, and the mouth says "Please". Then it runs, without a sound, leaps, and has them on their back; pushed off with both hands, it is behind them all the way
## to the street (_hound_struggle).
var mimic_report := {}


func _mimic(spot: Vector3) -> void:
	_busy["mimic"] = true
	var h := hound
	hound_ai.set_physics_process(false)
	h.scale *= 1.25
	h.collision_layer = 0
	h.global_position = spot + Vector3(-1.0, 0, 0)
	h.rotation.y = -PI * 0.5                                    # its back to them
	VeilCreatureLook.arrive(h)
	var m = MIMIC.of(world, h)                                    # (it is posed bone by bone from here to the run: mimic_hound.gd)
	var t := 0.0
	await get_tree().create_timer(1.2, false).timeout             # (after a load the picture comes back first)
	while t < 8.0 and (Dialogue.is_busy() or world.conversing or not player.controls_enabled or hud.presenting):
		t += 0.1
		await get_tree().create_timer(0.1, false).timeout
	if is_instance_valid(h) and (not flee_enabled or player.global_position.distance_to(h.global_position) > 20.0):      # (a save from further on: the ordinary Hound)
		_busy["mimic"] = false
		h.scale /= 1.25
		m.done()
		h.collision_layer = 1
		_growl.play()
		_hound_entrance(spot)
		return
	if not is_instance_valid(h) or float(player.health) <= 0.0:
		_busy["mimic"] = false
		return
	Game.set_flag("ch6_hound_encounter_started")
	_guide()
	player.set("controls_enabled", false)
	player.set("look_enabled", false)
	player.velocity = Vector3.ZERO
	Sfx.hush(9.0)
	var head := func() -> Vector3: return m.face() if is_instance_valid(m) else h.global_position + Vector3(0, 0.8, 0)
	await VeilSceneGaze.face(world, head, 1.2, {"id": "c7_mimic", "far": 5.0})
	var talk := func(who: String, _x: String, _s: float): m.mutter(who == "Distant voice")      # the voice; and there is nobody there but that: its jaws go with it
	Dialogue.line_started.connect(talk)
	await _mimic_say("c6_mimic_1")
	m.mutter(false)
	await get_tree().create_timer(0.7, false).timeout
	await _mimic_say("c6_mimic_eddie")
	Dialogue.line_started.disconnect(talk)
	# it has heard them. The view goes in on it while the head comes round, over its back and on to its side, and the body after it
	var cam: Camera3D = player.camera
	var film := Camera3D.new()
	film.name = "MimicShot"
	world.add_child(film)
	film.global_transform = cam.global_transform
	film.fov = cam.fov
	film.near = 0.05
	film.make_current()
	hud.film(true)
	var shot := {"k": 0.0, "to": 0.55, "speed": 0.26, "on": true}
	_mimic_shot(film, m, shot)
	_play("breath", h.global_position + Vector3(0, 1, 0), 0.0)
	await m.turn()
	VeilSceneGaze.mark(world, "c7_mimic_turned", head.call())
	shot["to"] = 1.0
	await get_tree().create_timer(0.9, false).timeout
	Dialogue.say("c6_mimic_2", false, true)                       # "Please...", from a throat that is not made for it
	await m.please(func(i): _low(h, i))
	mimic_report["face_at"] = film.global_position.distance_to(head.call())
	await get_tree().create_timer(0.9, false).timeout             # nothing at all
	if not is_instance_valid(h):
		_busy["mimic"] = false
		shot["on"] = false
		hud.film(false)
		cam.make_current()
		return
	# and it comes: no bark, only the feet, and very fast; the view is back behind the player's own eyes before it is there
	shot["speed"] = 3.2
	shot["to"] = 0.0
	if Dialogue.is_busy():
		Dialogue.clear()
	await m.charge(func() -> Vector3: return player.global_position)
	shot["on"] = false
	cam.make_current()
	hud.film(false)
	var d: Vector3 = ((h.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
	hound_entered = true
	Sfx.jumpscare("hound")
	VeilYells.player("fear", -1.0)
	await m.leap(func() -> Vector3: return cam.global_position + d * 0.6 + Vector3(0, 0.05, 0))
	VeilSceneGaze.mark(world, "c7_mimic_leap", head.call())
	_play("impact", player.global_position + Vector3(0, 0.6, 0), 0.0)
	# on them: they go down under it, and it has to be pushed off
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	mimic_report["held"] = true
	mimic_report["won"] = await m.on_top(sg)
	if float(player.health) <= 0.0 or not is_instance_valid(h):
		_busy["mimic"] = false
		return
	mimic_report.merge(m.report, true)
	m.done()
	player.set("look_enabled", true)
	player.velocity = Vector3.ZERO
	# it stands there and shakes itself; that is the head start
	_play("bark", h.global_position + Vector3(0, 1.0, 0), 2.0)
	Dialogue.say("c6_hound_noticed", false, true)
	await get_tree().create_timer(0.55, false).timeout
	_hound_struggle()


## The shot of it: from the player's eyes ("k" 0) in to the length of an arm from its face (1); "to" / "speed": where it goes and how fast.
func _mimic_shot(film: Camera3D, m: Node, shot: Dictionary) -> void:
	var fov0 := film.fov
	var look: Vector3 = film.global_position - film.global_basis.z * film.global_position.distance_to(m.face())
	while shot["on"] and is_instance_valid(film) and is_instance_valid(m) and m.is_inside_tree():
		var dt := get_process_delta_time()
		shot["k"] = move_toward(float(shot["k"]), float(shot["to"]), dt * float(shot["speed"]) * (1.0 if float(shot["to"]) < 0.9 or float(shot["k"]) < 0.55 else 0.7))
		var k := smoothstep(0.0, 1.0, float(shot["k"]))
		var eye: Vector3 = player.camera.global_position
		var f: Vector3 = m.face()
		var away: Vector3 = ((eye - m.h.global_position) * Vector3(1, 0, 1)).normalized()
		var near: Vector3 = m.h.global_position + away * 2.35 + away.cross(Vector3.UP) * 0.22        # (its face is 1.1 m before its middle)
		near.y = f.y - 0.06
		film.global_position = eye.lerp(near, k)
		look = look.lerp(f, minf(1.0, dt * (5.0 if float(shot["speed"]) < 1.0 else 16.0)))
		film.look_at(look, Vector3.UP)
		film.rotate_object_local(Vector3.BACK, 0.10 * k)                      # (a little crooked, as it is)
		film.fov = lerpf(fov0, 44.0, k)
		VeilCreatureLook.close_up(m.h, film.global_position, k * 0.8)
		await Game.clock.frame
	if is_instance_valid(film):
		film.queue_free()


func _mimic_say(id: String) -> void:
	Dialogue.say(id, false, true)
	await Game.clock.frame
	var t := 0.0
	while Dialogue.is_busy() and t < 14.0:
		await Game.clock.frame
		t += get_process_delta_time()


## One of the voice's own syllables, out of the dog, far too low.
func _low(h: Node3D, i: int) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://game/audio/voices/robber_%d.wav" % [1, 4, 2][i])
	p.pitch_scale = [0.52, 0.46, 0.38][i]
	p.unit_size = 14.0
	p.volume_db = 6.0
	h.add_child(p)
	p.position = Vector3(0, 0.9, 0.7)
	p.play()
	p.finished.connect(p.queue_free)


## The Hound's entrance (review note #37): it starts well back along the alley, sprints at the player and LEAPS (an arc, forelegs reaching) over the last stretch into the place it
## used to appear at, barking, then the AI takes over and hunts.
func _hound_entrance(spot: Vector3) -> void:
	var h := hound
	hound_ai.set_physics_process(false)
	var from := spot + Vector3(-14.0, 0, 0)
	h.global_position = from
	h.visible = false
	var ap := h.get_node_or_null(String(h.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer
	# wait until the player is actually near (the area was reached when this spawns, but be sure it is not in view of nothing)
	h.visible = true
	VeilCreatureLook.arrive(h)
	if ap and ap.has_animation("Run"):
		ap.play("Run", 0.1)
	h.rotation.y = atan2(spot.x - from.x, spot.z - from.z)
	_play("bark", from + Vector3(0, 1.0, 0), -2.0)
	var run_to := spot + Vector3(-3.0, 0, 0)
	var tw := h.create_tween()
	tw.tween_property(h, "global_position", run_to, from.distance_to(run_to) / 8.0)
	await tw.finished
	if not is_instance_valid(h):
		return
	if ap and ap.has_animation("Attack_Bite"):
		ap.play("Attack_Bite", 0.05)
	var t := 0.0
	var dur := 0.6
	while t < dur and is_instance_valid(h):
		t += get_process_delta_time()
		var k := clampf(t / dur, 0.0, 1.0)
		var p := run_to.lerp(spot, k)
		p.y = run_to.y + sin(PI * k) * 1.3
		h.global_position = p
		await Game.clock.frame
	if not is_instance_valid(h):
		return
	Sfx.jumpscare("hound")                                   # the leap lands: hush, boom, stinger, punch-in
	_play("impact", spot + Vector3(0, 0.3, 0), -6.0)
	hound_entered = true
	if flee_enabled and scripted_chase:
		_hound_struggle()                                     # review note #120: the chase is a click-to-run cinematic along the set escape route
		return
	hound_ai.set_physics_process(true)                        # (from here the AI is its own: it notices and hunts as before)


var hound_entered := false
var run_report := {}                         ## (tests)
var scripted_chase := true                                    ## the investigate chase is the click-to-run cinematic (off: the old free chase with the AI)


## The Hound jumpscare as a click struggle (review note #120): the player runs the set route (the gap in the fence, the street, the supermarket) with the Hound right behind. Clicking
## runs; too slow and it pounces: the bad-bite checkpoint (fade, the group at the edge of the encounter, the Hound back on patrol).
func _hound_struggle() -> void:
	var h := hound
	_busy["mimic"] = true                                     # (it is over inside the store, not when the Hound happens to fall behind)
	var p0: Vector3 = player.global_position
	var sr = load("res://game/encounters/store_run.gd").of(world)
	var rp := run_points(p0)
	var pts: Array = rp["pts"]
	var door_i: int = rp["door"]
	c5._set_doors(true)
	var allies := _run_along()
	var ap := h.get_node_or_null(String(h.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer
	if ap and ap.has_animation("Run"):
		ap.play("Run", 0.1)
	var away: Vector3 = h.global_position - p0
	away.y = 0.0
	var rs = load("res://game/encounters/run_struggle.gd").new()
	add_child(rs)
	_chase_leg = CHASE_ROUTE.size()                           # the marker is not needed: the route is the cinematic's
	run_report = rs.report
	var r: Dictionary = await rs.run(world, pts, [h], {"allies": allies, "events": [{"at": 0.45, "call": func(): Dialogue.say("c6_run_on", false, true)}], "music": "res://game/audio/score/hound.ogg", "from_dir": away.normalized() if away.length() > 0.5 else Vector3(-1, 0, 0), "lead": clampf(away.length(), 2.5, 6.0), "wait": maxf(6.0 - away.length(), 0.0) / 4.6 + 0.1,
		"chase_speed": 4.6, "spacing": 3.0, "seconds": 10.0, "title": "RUN!  CLICK RAPIDLY", "hint": "LEFT CLICK, AGAIN AND AGAIN  -  GET TO THE STORE",
		"cap_index": door_i - 1, "cap_gap": 0.4})
	rs.queue_free()
	player.set_physics_process(true)
	if bool(r.get("won", false)):
		player.velocity = Vector3.ZERO
		await sr.hound(h)
		Game.set_flag("ch6_return_said")                      # (said here, inside, with the doors shut, not out on the road)
		await c5._talk("c6_return", eddie)
		_busy["mimic"] = false
		player.set("controls_enabled", true)
		_complete_encounter()
		return
	_busy["mimic"] = false
	# caught: it pounces
	if is_instance_valid(h):
		if ap and ap.has_animation("Attack_Bite"):
			ap.play("Attack_Bite", 0.05)
		h.global_position = player.global_position + (-player.global_transform.basis.z) * -1.2 + Vector3(0, 0, 0)
		_play("bark", h.global_position + Vector3(0, 1.0, 0), -2.0)
	Sfx.play("hurt", player.global_position, 4.0)
	world._shake(get_viewport().get_camera_3d(), 0.45, 0.06)
	await get_tree().create_timer(0.7, false).timeout
	c5._set_doors(false)
	for f in [c5.eddie_follow, ruth_follow, sarah_follow]:
		if f != null and is_instance_valid(f) and f.get_meta("ran", false):
			f.set_meta("ran", false)
			f.start()
	await _checkpoint()
	hound_ai.set_physics_process(true)


## The way of the run: out past the last house, straight on over the low fence, across the open ground beside the supermarket, along its front and in through the doors.
func run_points(p0: Vector3) -> Dictionary:
	var pts: Array = [p0]
	for q in RUN_ROUTE:
		if q.z > p0.z - 1.5 and (q.x >= p0.x - 1.0 or pts.size() > 1 or q.z > -60.0):
			pts.append(q)
	var w: Dictionary = load("res://game/encounters/store_run.gd").of(world).way_in(0.2)
	var n := pts.size()
	pts.append_array(w["pts"])
	return {"pts": pts, "door": n + int(w["door"])}


## Whoever is with the player runs with them, all the way in: nobody is sent ahead, nobody is left behind.
func _run_along() -> Array:
	var out: Array = []
	var slots := [[1.0, 1.0], [-0.95, 1.8], [0.35, 2.8]]
	for f in [c5.eddie_follow, ruth_follow, sarah_follow]:
		if f == null or not is_instance_valid(f) or not f.active or f.anim == null:
			continue
		f.stop()
		f.set_meta("ran", true)
		c5._reparent(f.npc, world)
		out.append({"anim": f.anim, "side": slots[out.size()][0], "behind": slots[out.size()][1]})
	return out


var flee_enabled := true                                      ## (tests turn it off: they walk a fixed route)
var _fled := false


## The others run for the supermarket when the Hound comes (review note #37) and wait at the doors; they join the player again once they are close or it is over.
func _group_flees() -> void:
	if _fled or not flee_enabled:
		return
	_fled = true
	var door_out: Vector3 = (market.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var door_spot: Vector3 = market.to_global(c5._door_spot())
	for f in [c5.eddie_follow, ruth_follow, sarah_follow]:
		if f == null or not is_instance_valid(f) or not f.active:
			continue
		f.stop()
		var frame: Node3D = f.npc.get_parent_node_3d()
		if f.anim and frame:
			f.anim.set_mood("scared")
			# a proper running line (review note #53): along the pavement in front of the stores to the entrance (the world's A* keeps them to open ground, never across the road or through fences / cars), then in to the doors to wait
			var body := f.npc as VeilSurvivorBody
			var pts: Array = []
			if body != null:
				var rt: Array = world.npc_route(market, market.to_local(f.npc.global_position), market.to_local(door_out), body)
				for q in rt:
					pts.append(frame.to_local(market.to_global(q)))
			pts.append(frame.to_local(door_out))
			pts.append(frame.to_local(door_spot))
			f.anim.walk_to(pts, 4.6)


func _group_returns() -> void:
	if not _fled:
		return
	_fled = false
	for f in [c5.eddie_follow, ruth_follow, sarah_follow]:
		if f != null and is_instance_valid(f) and f.npc != null and f.npc.visible and String(st().get("eddie", "")) == "following":
			f.start()


func _on_noticed() -> void:
	_group_flees()
	_play("bark", hound.global_position + Vector3(0, 1.0, 0), 0.0)
	Dialogue.say("c6_hound_noticed", false, true)
	if Game.has_flag("ch6_voice_choice_investigate") and _chase_leg < 0:
		_chase_leg = 0                               # the escape route: up between the houses, through the narrow fence gap


## The investigate chase (world, collision-mapped): the Hound comes from the west end of the alley, so the escape
## runs east past the last house (open ground from x 53), north up its side to the front yard, west along the yard
## fence to the narrow gap at x 49 (z -58), through it to the street, then the supermarket. The Hound does not
## squeeze through the gap after the player: it leaps the fence beside it.
const CHASE_ROUTE := [Vector3(55.0, 0.2, -76.6), Vector3(55.0, 0.2, -62.0), Vector3(49.0, 0.2, -59.6), Vector3(49.0, 0.2, -55.0),
	Vector3(57.0, 0.2, -40.0), Vector3(57.0, 0.2, -24.0)]
const RUN_ROUTE := [Vector3(55.0, 0.2, -76.6), Vector3(55.0, 0.2, -61.0), Vector3(56.0, 0.2, -48.0), Vector3(56.8, 0.2, -30.0), Vector3(55.5, 0.2, -19.4)]
const FENCE_Z := -58.25
var _chase_leg := -1
var fence_jumps := 0


func _chase_tick() -> void:
	if _fled and (Game.has_flag("ch6_hound_encounter_complete") or (player != null and market != null and c5._away_from_store(market.to_local(player.global_position), 3.0) == false)):
		_group_returns()                                  # (they are back with the player: at the doors, or it is over)
	if _chase_leg < 0 or _chase_leg >= CHASE_ROUTE.size():
		return
	var p := player.global_position
	if Vector2(p.x - CHASE_ROUTE[_chase_leg].x, p.z - CHASE_ROUTE[_chase_leg].z).length() < 2.2:
		_chase_leg += 1
	# through the gap: the Hound behind the fence leaps it rather than following through the gap
	if fence_jumps == 0 and p.z > FENCE_Z + 0.6 and hound != null and is_instance_valid(hound) \
			and hound.global_position.z < FENCE_Z - 0.4 and hound.global_position.distance_to(p) < 22.0:
		_fence_jump()


func _fence_jump() -> void:
	fence_jumps += 1
	hound_ai.set_physics_process(false)
	var h := hound
	var x := clampf(h.global_position.x, 34.0, 47.6)           # over the solid run of fence, beside the gap
	var take_off := Vector3(x, h.global_position.y, FENCE_Z - 1.4)
	var land := Vector3(x + 0.6, h.global_position.y, FENCE_Z + 2.0)
	var ap := h.get_node_or_null(String(h.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer
	if ap and ap.has_animation("Run"):
		ap.play("Run", 0.1)
	# dash up to the fence (it is right behind the player), then the leap: an arc over the 1.3 m fence
	var d0 := take_off.distance_to(h.global_position)
	if d0 > 0.2:
		h.rotation.y = atan2(take_off.x - h.global_position.x, take_off.z - h.global_position.z)
		var tw0 := h.create_tween()
		tw0.tween_property(h, "global_position", take_off, minf(d0 / 6.0, 1.6))
		await tw0.finished
	if not is_instance_valid(h):
		return
	h.rotation.y = atan2(land.x - take_off.x, land.z - take_off.z)
	if ap and ap.has_animation("Attack_Bite"):
		ap.play("Attack_Bite", 0.05)              # forelegs reach forward through the leap
	_play("bark", take_off + Vector3(0, 1.0, 0), -2.0)
	var t := 0.0
	var dur := 0.75
	while t < dur and is_instance_valid(h):
		t += get_process_delta_time()
		var k := clampf(t / dur, 0.0, 1.0)
		var p := take_off.lerp(land, k)
		p.y = take_off.y + sin(PI * k) * 1.9
		h.global_position = p
		await Game.clock.frame
	if not is_instance_valid(h):
		return
	_play("impact", land + Vector3(0, 0.3, 0), -6.0)          # it lands hard on the pavement
	hound_ai.set("_last_seen", player.global_position)
	hound_ai.set("_unseen", 0.0)
	hound_ai.state = "CHASE"
	hound_ai.set_physics_process(true)


func _on_bit(_dmg: float) -> void:
	_play("bark", hound.global_position + Vector3(0, 1.0, 0), -2.0)
	await Game.clock.frame
	if player.get("health") != null and float(player.get("health")) <= CHECKPOINT_HEALTH and float(player.get("health")) > 0.0:
		# a bad bite is a death: the death cinematic, YOU DIED, RETRY from the autosave (every story step saves)
		player.damage(float(player.get("health")), hound.global_position)


## A bad bite never ends the game here: fade, the group is back at the edge of the encounter, the Hound back on
## patrol, health partly restored (Chapter 6 checkpoint rule).
func _checkpoint() -> void:
	if _busy.get("checkpoint", false):
		return
	_busy["checkpoint"] = true
	player.set("controls_enabled", false)
	await hud.fade_to(1.0, 0.6)
	var safe := Vector3(60.0, 0.4, -56.0)              # side-street corner, out of both patrols
	player.global_position = safe
	player.velocity = Vector3.ZERO
	if player.has_method("heal"):
		player.heal(50.0)
	hound_ai.reset_to_patrol(safe)
	for f in [c5.eddie_follow, ruth_follow, sarah_follow]:
		if f.active:
			f.recover_behind(2.4 if f == c5.eddie_follow else f.gap)
	await get_tree().create_timer(0.5, false).timeout
	await hud.fade_to(0.0, 1.0)
	player.set("controls_enabled", true)
	_busy["checkpoint"] = false


func _area_reached() -> bool:
	if Game.has_flag("ch6_voice_choice_investigate"):
		return Game.has_flag("ch6_investigation_reached")
	if Game.has_flag("ch6_voice_choice_retreat"):
		return Game.has_flag("ch6_retreat_route_reached")
	return false


## The branch's scene begins only when the PLAYER (not Eddie, not a timer) is inside its area, once.
func _branch_area_tick() -> void:
	if not Game.has_flag("ch6_voice_choice_made") or Game.has_flag("ch6_hound_encounter_complete") or _area_reached():
		return
	if Game.has_flag("ch6_voice_choice_investigate") and _inv_area.overlaps_body(player):
		Game.set_flag("ch6_investigation_reached")
		Game.set_flag("ch6_voice_resolved")           # "Investigate the distant voice" is done: the player is there
		_spawn_hound()
		_guide()
	elif Game.has_flag("ch6_voice_choice_retreat") and _ret_area.overlaps_body(player):
		Game.set_flag("ch6_retreat_route_reached")
		_spawn_hound()
		_guide()


func _encounter_tick() -> void:
	if hound == null or not is_instance_valid(hound) or Game.has_flag("ch6_hound_encounter_complete") or not _area_reached():
		return
	var d := player.global_position.distance_to(hound.global_position)
	if _busy.get("mimic", false):
		return
	if not Game.has_flag("ch6_hound_encounter_started"):
		var seen: bool = d < 20.0 and _los(player.global_position + Vector3(0, 1.5, 0), hound.global_position + Vector3(0, 0.8, 0))
		if seen or d < 9.0 or hound_ai.state == "CHASE":
			Game.set_flag("ch6_hound_encounter_started")
			_guide()
			Dialogue.say("c6_hound_seen", false, true)
		return
	# over once the player is clear of it and it is not hunting them
	if d > ESCAPE_DISTANCE and hound_ai.state != "CHASE":
		_complete_encounter()


func _complete_encounter() -> void:
	if Game.has_flag("ch6_hound_encounter_complete"):
		return
	Game.set_flag("ch6_hound_encounter_complete")
	_guide()
	# it slinks back into the fog and is gone: no pursuit across the map, nothing left to respawn on load
	if hound and is_instance_valid(hound):
		hound_ai.set_physics_process(false)
		var tw := hound.create_tween()
		tw.tween_interval(3.0)
		tw.tween_callback(VeilCreatureLook.leave.bind(hound))


func _los(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [hound.get_rid(), (player as CollisionObject3D).get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ per tick: departure, triggers, doors, return
func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or player == null:
		return
	_tick = 0.2
	if world.door_call.live:
		return                                    # somebody is at the doors
	if Game.has_flag("ch7_started"):
		return                                    # Chapter 7 owns the doors and the marker from here on
	_update_marker()
	if not Game.has_flag("ch6_eddie_following"):
		# the player walked out before answering "Head out with Eddie?" (review notes #35 / #36): Eddie comes along all the same
		if Game.has_flag("ch6_eddie_ready") and not world.expedition.active() and not _busy.get("out", false) and c5._away_from_store(market.to_local(player.global_position), 3.0) 				and not Game.has_flag("ch6_returned_to_supermarket"):
			_busy["out"] = true
			c5._set_doors(true)
			st()["eddie"] = "following"
			c5._reparent(eddie, world)
			c5.eddie_follow.start()
			Game.set_flag("ch6_eddie_following")
			_busy["out"] = false
			_refresh_prompts()
		return
	var pl: Vector3 = market.to_local(player.global_position)
	var el: Vector3 = market.to_local(eddie.global_position)
	var rs_following := String(st().get("ruth_sarah", "")) == "following"
	# front doors: open while anyone of the group is at them, shut when everyone is clear
	# review note #54: once everyone is back the doors no longer open by themselves for the PLAYER (going out is a decision: the exit prompt); they still open for the group coming in / out, so nobody is
	# left stuck outside when the player walks in well ahead of them
	var back_in := Game.has_flag("ch6_returned_to_supermarket")
	var near: bool = (c5._near_doors(pl) and not back_in) or c5._near_doors(el) or c5._followers_near_doors()
	if rs_following:
		near = near or c5._near_doors(market.to_local(ruth.global_position)) or c5._near_doors(market.to_local(sarah.global_position))
	if near != c5._doors_open and (c5._near_doors(pl) or back_in or not near) and not (world.expedition != null and world.expedition.active()) \
			and not (near and world.expedition != null and world.expedition.doors_held()):
		c5._set_doors(near)                       # (a supply run keeps them as the trip left them)
	if not Game.has_flag("ch6_left_supermarket") and c5._away_from_store(pl, 3.0) and c5.eddie_follow.active:
		Game.set_flag("ch6_left_supermarket")
		_guide()
	if Game.has_flag("ch6_left_supermarket") and not Game.has_flag("ch6_walk_said") and c5._away_from_store(pl, 12.0) \
			and not Dialogue.is_busy():
		Game.set_flag("ch6_walk_said")
		c5._talk("c6_walk", eddie)                 # a real conversation: the view locked on Eddie with the small zoom, nobody wanders back to the store mid-talk
	# the voice: once the group has left Ruth and Sarah's yard
	if Game.has_flag("ch6_ruth_sarah_met") and not Game.has_flag("ch6_voice_heard") and not _yard.overlaps_body(player) \
			and player.global_position.distance_to(hl(Vector3(2.6, 0.6, 3.2))) > 9.0 and not Dialogue.is_busy():
		_voice()
	if _yard.overlaps_body(player):
		_ruth_sarah()
	# a load between the voice and the choice: the voice is not replayed, Eddie's reaction (and the choice) is
	if Game.has_flag("ch6_voice_heard") and not Game.has_flag("ch6_voice_choice_made") and not _busy.get("voice", false) \
			and not _busy.get("voice_reoffer", false) and not Dialogue.is_busy() and not p4.choice.is_open():
		_busy["voice_reoffer"] = true
		c5._talk("c6_voice_eddie", eddie)
	_branch_area_tick()
	_chase_tick()
	_encounter_tick()
	# RETREAT only: getting home without ever meeting the Hound ends the encounter (it was avoided by the west lane)
	if Game.has_flag("ch6_voice_choice_retreat") and not Game.has_flag("ch6_hound_encounter_complete") \
			and (c5._near_doors(pl) or c5._in_store(pl)) and (hound == null or hound_ai.state != "CHASE"):
		if not Game.has_flag("ch6_hound_encounter_started"):
			Game.set_flag("ch6_hound_encounter_started")
		_complete_encounter()
	if Game.has_flag("ch6_hound_encounter_complete") and not Game.has_flag("ch6_return_said") \
			and not c5._away_from_store(pl, 30.0) and not Dialogue.is_busy():
		Game.set_flag("ch6_return_said")
		c5._talk("c6_return", eddie)               # on the way back: locked on Eddie with the zoom
	if Game.has_flag("ch6_hound_encounter_complete") and not Game.has_flag("ch6_returned_to_supermarket"):
		var player_in: bool = c5._in_store(pl)
		c5.eddie_follow.gap = 1.0 if player_in else 2.4
		ruth_follow.gap = 1.6 if player_in else 3.6
		sarah_follow.gap = 2.2 if player_in else 4.8
		var rs_ok: bool = not rs_following or (c5._in_store(market.to_local(ruth.global_position), 0.1) and c5._in_store(market.to_local(sarah.global_position), 0.1))
		if player_in and c5._in_store(el, 0.1) and rs_ok:
			_returned()


func _returned() -> void:
	world._clear_beacon("c6")
	c5.eddie_follow.stop()
	c5._reparent(eddie, market)
	st()["eddie"] = "shelter"
	world.npc_walk("Eddie", EDDIE_SHELTER, 1.3)
	if String(st().get("ruth_sarah", "")) == "following":
		st()["ruth_sarah"] = "shelter"
		for pair in [[ruth, ruth_follow, RUTH_SPOT], [sarah, sarah_follow, SARAH_SPOT]]:
			pair[1].stop()
			c5._reparent(pair[0], market)
			world.npc_walk(String(pair[0].name), pair[2], 1.2)
	Game.set_flag("ch6_returned_to_supermarket")      # saves with everyone back inside
	_refresh_prompts()


# ------------------------------------------------------------------ scene 8: report, completion
func _report() -> void:
	if Game.has_flag("chapter_6_complete") or _busy.get("report", false):
		return
	_busy["report"] = true
	its["npc_Marcus"].prompt_text = ""
	await c5._talk("c6_report_a", marcus)
	await c5._say_wait("c6_report_" + String(st().get("ruth_sarah_choice", "leave")))
	await c5._say_wait("c6_report_dog" if Game.has_flag("ch6_voice_choice_investigate") else "c6_report_b")
	# Ruth gives the gun right away (review note #38): no trip out first, no pulsing exit asking for one
	var sa = world.get("sidearm")
	if sa != null and String(st().get("ruth_sarah", "")) != "shelter" and sa.handover_pending():       # they did not come along: Marcus has a gun to give
		await sa.handover(p4.choice)
	if sa != null and ruth != null and String(st().get("ruth_sarah", "")) == "shelter" and not sa.has_gun() and not bool(sa.st().get("given", false)) and world.animators.has("Ruth"):
		sa.presenter_override = "Ruth"
		await sa.handover(p4.choice)
		sa.presenter_override = ""
		sa.st()["given"] = true
	Game.set_flag("chapter_6_complete")              # Chapter 7 is NOT started here
	_busy["report"] = false
	_refresh_prompts()
	if p4.rest:
		p4.rest.get_parent().visible = true
		p4.rest.interactable.prompt_text = "[E] Sleep"
	await hud.chapter_complete(7)


func _on_rest(_id: String) -> void:
	# the next morning is Chapter 7 (game/world/chapter7.gd); started while the screen is still black
	var report: Dictionary = p4.record_night("ch6_rested")
	Game.set_flag("ch6_rested")
	_start_chapter7(false)
	if p4.flashlight:
		p4.flashlight.set_on(false)
	await get_tree().create_timer(0.6, false).timeout
	await hud.chapter_present(8, "THE SUPERMARKET  -  MORNING")
	player.set("controls_enabled", true)
	p4.show_night_report(report)
	p4.rest.interactable.prompt_text = "[E] Sleep"


# ------------------------------------------------------------------ sounds (synthesised, no voices)
func _make_sounds() -> void:
	_streams["growl"] = Sfx.bank("hs_hold")
	_streams["bark"] = Sfx.bank("hound_bark")
	_streams["breath"] = Sfx._make(5.0, _breath_wave)
	_streams["impact"] = Sfx.bank("ve_impact")


## restrained environmental audio under the voice subtitles: a faint, wind-like exhale far off (not a voice)
func _breath_wave(t: float, i: int) -> float:
	var env := sin(PI * clampf(t / 5.0, 0.0, 1.0)) * (0.5 + 0.5 * sin(t * 1.7))
	return Sfx._noise(i) * 0.18 * env


func _play(id: String, at: Vector3, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[id]
	p.volume_db = db
	p.unit_size = 6.0
	p.max_distance = 60.0
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
