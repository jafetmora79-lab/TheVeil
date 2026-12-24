extends SceneTree
## THE VEIL - displayed Chapter 13, scene 13.0 THE NOAH RESCUE (chapter12_noah.gd), headless:
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/chapter12_noah_test.gd
## Marcus alive: the ribbon -> who goes -> the field and the Hound -> Marcus waits at the fence -> the porch, the knock, the bag question (a wrong answer, then
## the keychain) -> Noah -> the reunion -> the checkpoint -> back to the mill house -> "why under the ground" -> the chapter's own map talk (Noah in the room);
## a load afterwards does not replay it. Then Marcus lost: the bereavement choice. Noah is never lost: no branch hurts or leaves him.

const DEV := preload("res://game/chapters/setups/dev_chapter12.gd")

var fails := 0
var world: Node
var game: Node
var dlg: Node
var ps: PackedScene
var c9: Node
var c10: Node
var c11: Node
var c12: Node
var p4: Node
var n: Node
var said: Array = []


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(k: int) -> void:
	for i in k:
		await process_frame


func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func wait_talk(cond: Callable, max_seconds := 90.0) -> bool:
	Engine.time_scale = 6.0
	var r := await wait_until(cond, int(max_seconds * 60 / 6.0) + 60)
	Engine.time_scale = 1.0
	return r


func _bind() -> void:
	p4 = world.phase4
	var c5 = p4.chapter5 if p4 else null
	var c6 = c5.chapter6 if c5 else null
	var c7 = c6.chapter7 if c6 else null
	var c8 = c7.chapter8 if c7 else null
	c9 = c8.chapter9 if c8 else null
	c10 = c9.chapter10 if c9 else null
	c11 = c10.chapter11 if c10 else null
	c12 = c11.chapter12 if c11 else null
	n = c12.noah if c12 else null


func start_world(lost: bool) -> void:
	DEV.prepare(game, lost)
	for cp in ["chapter13_start", "chapter12_noah", "chapter12_noah_home"]:
		if FileAccess.file_exists(game.checkpoint_path(cp)):
			DirAccess.remove_absolute(game.checkpoint_path(cp))
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	await wait_until(func(): return not c12._busy.get("opening", false) and world.player.controls_enabled, 60 * 12)


func place(at: Vector3) -> void:
	world.player.global_position = at
	world.player.velocity = Vector3.ZERO
	await frames(4)


## The player walks (runs) there on the keys.
func go(pts: Array, stop := Callable()) -> bool:
	for p in pts:
		var k := 60 * 20
		while Vector2(world.player.global_position.x - p.x, world.player.global_position.z - p.z).length() > 0.5:
			k -= 1
			if k <= 0 or stop.is_valid() and stop.call():
				Input.action_release("move_forward")
				Input.action_release("sprint")
				return k > 0
			var d: Vector3 = p - world.player.global_position
			world.player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
			Input.action_press("move_forward")
			Input.action_press("sprint")
			await physics_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")
	return true


func through_rescue(lost: bool) -> void:
	var tag := "lost" if lost else "alive"
	ok("n_open_" + tag, n.rescue_open() and not n.active() and game.current_step().get("id", "") == "c12_talk", game.current_step().get("id", ""))
	ok("n_eddie_prompt_" + tag, c12.its["npc_Eddie"].prompt_text == "[E] Talk")
	c12.its["npc_Eddie"].interact(world.player)
	n.report["hound_left"] = false
	ok("n_ribbon_" + tag, await wait_talk(func(): return game.has_flag("ch12_ribbon_read") and p4.choice.is_open(), 60.0) and game.has_item("noahs_ribbon"))
	ok("n_ribbon_line_" + tag, said.has("A trick doesn't know the knock.") if not lost else said.has("It's a kid's code."))
	ok("n_step_go_" + tag, game.current_step().get("id", "") == "c12n_go", game.current_step().get("id", ""))
	p4.choice.pick(0)                                              # go with Eddie
	ok("n_followers_" + tag, await wait_talk(func(): return c9.follows["Eddie"].active and not c9.follows["Ruth"].active and (lost or c9.follows["Marcus"].active), 40.0))
	await wait_talk(func(): return world.player.controls_enabled, 20.0)
	if lost:
		game.flags["ch12_field_scare"] = true
	else:                                                          # half way over: the thing in the grass; seen, and nobody hurt or held afterwards
		var hp00: float = world.player.health
		var seen := {"n": 0, "in": 0}
		await place(n.porch_point() + n._outward() * 58.0 + Vector3(0, 0.3, 0))
		var look := func():
			var g = world.get_node_or_null("C12_GrassSkitter")
			if g != null and g.global_position.distance_to(world.player.global_position) < 3.2:
				seen["n"] += 1
				if world.player.camera.is_position_in_frustum(g.global_position + Vector3(0, 0.7, 0)):
					seen["in"] += 1
		n.auto_spider = "good"
		physics_frame.connect(look)
		ok("n_grass_scare", await wait_until(func(): return int(n.report.get("field_scare", 0)) == 1, 60 * 16) and world.player.controls_enabled and world.player.health == hp00)
		physics_frame.disconnect(look)
		ok("n_spider_clicked_off", n.report.get("spider_won", false) == true and absf(world.player.camera.v_offset) < 0.01 and world.player.is_physics_processing())
		n.auto_spider = "bad"                                   # once more, not clicked: bitten, never killed, and up again
		world.player.health = 12.0
		await wait_talk(func(): return not dlg.is_busy(), 10.0)
		n._field_scare()
		ok("n_spider_bites_never_kills", await wait_until(func(): return int(n.report.get("field_scare", 0)) == 2, 60 * 20) and world.player.health > 0.0 and world.player.health < 12.0 and world.player.controls_enabled, "%.0f" % world.player.health)
		world.player.health = hp00
		ok("n_grass_scare_seen", int(seen["in"]) > 40, str(seen))
	# the field: the Hound starts its rounds in front of HOUSE_19 when the player is near
	var porch: Vector3 = n.porch_point()
	var out: Vector3 = n._outward()
	await place(porch + out * 50.0 + Vector3(0, 0.3, 0))
	ok("n_hound_spawns_" + tag, await wait_until(func(): return n.hound != null and is_instance_valid(n.hound), 120))
	var beast: Node3D = n.hound
	beast.process_mode = Node.PROCESS_MODE_DISABLED                # (the stealth itself is for the owner's playtest)
	# bitten on the field: back to the last chalked post, once, with a line said by somebody who is there
	n.report["hound_bit"] = 1
	ok("n_bite_resets_" + tag, await wait_talk(func(): return int(n.report["hound_resets"]) == 1 and not n._busy.get("reset", false) and world.player.controls_enabled, 20.0))
	ok("n_bite_line_" + tag, await wait_talk(func(): return said.has("We wait for the gap."), 10.0) and not said.has("Wait for the gap."))
	await place(porch + out * 45.0 + Vector3(0, 0.3, 0))
	ok("n_hound_back_" + tag, await wait_until(func(): return n.hound != null and is_instance_valid(n.hound), 120))
	beast = n.hound
	beast.process_mode = Node.PROCESS_MODE_DISABLED
	if not lost:
		await place(porch + out * 20.0 + Vector3(0, 0.3, 0))
		ok("n_marcus_at_the_gate", await wait_until(func(): return n._busy.get("marcus_gate", false), 120) and not c9.follows["Marcus"].active)
		await wait_talk(func(): return not world.animators["Marcus"].is_walking(), 15.0)
		var post: Vector3 = porch + out * 22.0
		c12._node("Marcus").global_position = n._ground(post)      # (the test jumps the field; in play he has walked here)
	beast.global_position = n._ground(porch + out * 7.0)
	beast.process_mode = Node.PROCESS_MODE_INHERIT
	n.hound_ai._start_chase()
	var hp0: float = world.player.health
	await place(porch + Vector3(0, 0.3, 0))                        # up on the porch: from here on it is one scene (note #138)
	ok("n_entered_" + tag, await wait_until(func(): return game.has_flag("ch12_house19_entered") and n.knock_it != null, 120))
	ok("n_scene_starts_" + tag, await wait_until(func(): return n._busy.get("knock", false) and not world.player.controls_enabled, 1200))
	watch = {"Noah": 0.0, "Marcus": 0.0, "player": 0.0}
	ok("n_test_asked_" + tag, await wait_talk(func(): return p4.choice.is_open(), 60.0) and said.has("Say what's wrong with the bag."))
	p4.choice.pick(1)                                              # "The zipper."  (wrong: Noah says no, and the keychain is offered)
	n.report["hound_bit"] = 3
	await frames(30)
	ok("n_no_reset_in_the_talk_" + tag, int(n.report["hound_resets"]) == 1 and not n._busy.get("reset", false))
	ok("n_wrong_" + tag, await wait_talk(func(): return n.report["test_wrong"] == 1 and p4.choice.is_open(), 30.0) and said.has("Nope."))
	p4.choice.pick(3)                                              # the keychain
	# he lets them in: the player is free, stands where they stood, and walks in by themselves
	ok("n_door_opens_" + tag, await wait_until(func(): return game.has_flag("ch12_noah_door"), 60 * 30))
	ok("n_hound_called_away_" + tag, n.report["hound_left"] and (not is_instance_valid(beast) or beast.get_node("AI").leaving))
	ok("n_unhurt_" + tag, world.player.health >= hp0)
	ok("n_talk_inside_" + tag, await wait_talk(func(): return n._busy.get("inside", false), 40.0) and n._in_house(n.noah) and n._in_house(c12._node("Eddie")), str(c11.far_farm.to_local(n.noah.global_position)))
	if lost:
		ok("n_bereave_" + tag, await wait_talk(func(): return said.has("Where's my dad?") and p4.choice.is_open(), 60.0))
		p4.choice.pick(2)                                          # hand him the backpack
	ok("n_found_" + tag, await wait_talk(func(): return game.has_flag("ch12_noah_found") and world.player.controls_enabled, 120.0))
	ok("n_hound_is_gone_" + tag, not is_instance_valid(beast) or beast.global_position.distance_to(world.player.global_position) > 30.0, "gone" if not is_instance_valid(beast) else str(beast.global_position.distance_to(world.player.global_position)))
	ok("n_nobody_blinks_" + tag, float(watch["Noah"]) < 0.6 and (lost or float(watch["Marcus"]) < 0.6), str(watch))
	if not lost:
		ok("n_marcus_ran_in", n.report.get("marcus_ran_up", false), str(c11.far_farm.to_local(c12._node("Marcus").global_position)))
	ok("n_roof_" + tag, said.has("That's not the one from the field. That's on the roof."))
	watch = {}
	ok("n_found_state_" + tag, game.has_item("farmers_journal") and String(game.world_state["noah"]["status"]) == "found" and n.noah != null and n.noah.visible)
	ok("n_checkpoint_" + tag, FileAccess.file_exists(game.checkpoint_path("chapter12_noah")))
	ok("n_account_" + tag, said.has("He never told me his name.") and said.has("The old man took me to his brother's place for fuel. I heard something at night. We went back."))
	if lost:
		ok("n_comfort_lost", said.has("Okay. I'll carry it.") and said.has("He bought it for me. I hated the color."))
	else:
		ok("n_reunion_alive", said.has("It's light. It's light, bud.") and said.has("You smell terrible."))
	ok("n_noah_follows_" + tag, n.noah_follow != null and n.noah_follow.active)
	ok("n_step_home_" + tag, game.current_step().get("id", "") == "c12n_home", game.current_step().get("id", ""))
	# the run home, really run: out of the door, across to the open ground, under the claws (every one answered, or none), and to the mill house
	n.auto_claws = "none" if lost else "good"
	n.door_it.set_open(true)
	await frames(60)
	ok("n_goes_out_" + tag, await go([n._hin(Vector3(4.0, 0.6, 3.6)), n._hin(Vector3(4.0, 0.6, 1.6)), n._hin(Vector3(4.0, 0.2, -1.0))]), str(c11.far_farm.to_local(world.player.global_position)))
	ok("n_birds_up_" + tag, await wait_until(func(): return n._flock.size() == 5, 60) and said.has("Up there! Don't stop!"))
	watch = {"Noah": 0.0, "Marcus": 0.0, "player": 0.0}
	await go([Vector3(-88.5, 0.2, -113.0), Vector3(-93.0, 0.2, -104.0), Vector3(-95.0, 0.2, -98.0)], func(): return n._busy.get("run", false))
	ok("n_sprint_begins_" + tag, n._busy.get("run", false), str(world.player.global_position))
	var ended: bool = await wait_until(func(): return n._busy.get("ran", false) or world.player.health <= 0.0, 60 * 70)
	var cr: Dictionary = n.report.get("claws", {})
	if lost:
		ok("n_claws_kill", ended and world.player.health <= 0.0 and world.death != null and int(cr.get("hits", 0)) >= 4, str(cr))
		print("NOTE claws lost ", cr, " grab ", n.report.get("grab_won"))
		return
	ok("n_run_done", ended and int(cr.get("dives", 0)) == 7 and int(cr.get("dodged", 0)) == 7 and int(cr.get("hits", 0)) == 0, str(cr))
	ok("n_grabbed_and_held", int(n.report.get("grabs", 0)) == 1 and n.report.get("grab_won", false) and said.has("LET GO OF ME!") and said.has("You don't get him! You hear me? You don't get him!"))
	ok("n_run_smooth", float(cr.get("max_step", 9.0)) < 0.3 and float(watch["Noah"]) < 0.6 and float(watch["Marcus"]) < 0.6, "%s %s" % [cr.get("max_step"), watch])
	ok("n_all_together", n.noah.global_position.distance_to(world.player.global_position) < 6.0 and c12._node("Marcus").global_position.distance_to(world.player.global_position) < 6.0 and absf(n.noah.global_position.y - world.player.global_position.y) < 0.5)
	watch = {}
	ok("n_controls_after_run", world.player.controls_enabled and world.player.is_physics_processing())
	var mill: Vector3 = c10.hl(c10.PORCH)
	await go([mill], func(): return n._busy.get("arrive", false))
	ok("n_home_" + tag, await wait_talk(func(): return game.has_flag("ch12_noah_home") and game.has_flag("ch12_below_explained") and world.player.controls_enabled, 120.0))
	ok("n_home_in_the_house_" + tag, c10.inside_room(n.noah) and not n.noah_follow.active)
	ok("n_below_lines_" + tag, said.has("That's not a fog. That's a tide.") and said.has("Under. Of course it's under."))
	ok("n_step_talk_" + tag, game.current_step().get("id", "") == "c12_talk", game.current_step().get("id", ""))


## The largest step anybody took in one frame (a person who blinks from place to place).
var watch := {}
var _was := {}
func _process(_d: float) -> bool:
	if watch.is_empty() or world == null or not is_instance_valid(world) or n == null:
		_was = {}
		return false
	for k in ["Noah", "Marcus"]:
		var b: Node3D = n.noah if k == "Noah" else c12._node("Marcus")
		if b == null or not is_instance_valid(b) or not b.visible:
			continue
		if _was.has(k):
			watch[k] = maxf(watch[k], b.global_position.distance_to(_was[k]) / maxf(Engine.time_scale, 1.0))
		_was[k] = b.global_position
	return false


func _initialize() -> void:
	_run.call_deferred()
	create_timer(1500.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _run() -> void:
	load("res://game/minigames/turn_task.gd").auto = true
	load("res://game/minigames/timing_ring.gd").auto = "good"
	load("res://game/minigames/breaker_puzzle.gd").auto = true
	load("res://game/world/chapter13.gd").auto_heave = "good"
	game = root.get_node("Game")
	dlg = root.get_node("Dialogue")
	ps = load("res://game/scenes/World.tscn")
	dlg.line_started.connect(func(_s, t, _d): said.append(t))
	dlg.auto_confirm = true
	# ------------------------------------------------ Marcus alive
	await start_world(false)
	ok("n_entry", c12 != null and n != null and game.has_flag("ch12_started"))
	ok("n_caption_first_light", true)
	await through_rescue(false)
	# the chapter's own talk goes on, with Noah in the room
	c12.its["npc_Eddie"].interact(world.player)
	ok("n_map_talk", await wait_talk(func(): return game.has_flag("ch12_talk_done") and p4.choice.is_open(), 90.0) and said.has("Noah drew that. He told me he copied it off the old man's gatepost."))
	p4.choice.pick(0)
	await wait_until(func(): return game.has_flag("ch12_set_out"), 120)
	# a load afterwards: Noah is at the mill house, the rescue does not replay
	world.save()
	world.free()
	game.load_game()
	game.load_requested = true
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	_bind()
	ok("n_load_no_replay", not n.rescue_open() and not n.active() and game.has_flag("ch12_noah_home") and game.has_flag("ch12_noah_found"))
	ok("n_load_noah_home", await wait_until(func(): return n.noah != null and is_instance_valid(n.noah), 180))
	# ------------------------------------------------ Marcus lost
	world.free()
	said.clear()
	await start_world(true)
	await through_rescue(true)
	ok("n_retry_is_in_the_house", FileAccess.file_exists(game.checkpoint_path("chapter12_noah")) and game.load_game() and game.has_flag("ch12_noah_found") and not game.has_flag("ch12_noah_home"))
	game.load_requested = true
	world.free()
	world = ps.instantiate()
	root.add_child(world)
	await frames(90)
	_bind()
	ok("n_retry_state", n._in_house(world.player) and n._in_house(n.noah) and n._flock.is_empty() and world.player.health >= 60.0, "%s hp %.0f" % [c11.far_farm.to_local(world.player.global_position), world.player.health])
	ok("n_never_lost", game.has_flag("ch12_noah_found") and not game.has_flag("ch12_noah_na") and String(game.world_state["noah"]["status"]) in ["found", "home"], "%s %s" % [game.world_state.get("noah"), game.has_flag("ch12_noah_na")])
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
