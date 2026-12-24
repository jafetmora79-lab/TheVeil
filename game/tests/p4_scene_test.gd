extends SceneTree
## Chapter 4/5 shelter scenes: the bedding piles disappear once taken; the breaker is a real box (door, lever, switch) and the lights only come back after it is shut;
## Marcus hands over the town map as soon as the morning talks are done; companions at the doors open them; the shelter menu is closed while the story still needs a talk.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/p4_scene_test.gd
const DEV := preload("res://game/chapters/setups/dev_chapter5.gd")
var fails := 0


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_run.call_deferred()
	create_timer(150.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _run() -> void:
	var game := root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	DEV.prepare(game)
	var w: Node = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(200)
	var p4 = w.phase4
	game.flags.erase("c5_talked_both")
	p4.chapter5._refresh_prompts()
	var sd = w.expedition.story_door()
	ok("exit_blocked_until_talks_done", sd != null and String(sd.own_prompt()).begins_with("NOT YET - TALK") and not w.expedition.scavenge_available(), str(sd.own_prompt() if sd else "-"))
	# the breaker box
	game.flags.erase("p4_breaker")
	load("res://game/minigames/hand_task.gd").auto = "good"
	p4._bx.trip([0, 2, 5], 3, false)
	ok("breaker_box_built", p4._bx != null and p4._bx.todo().size() >= 3, str(p4._bx.todo()))
	p4._throw_breaker(null)
	for i in 60 * 40:
		await physics_frame
		if game.has_flag("p4_breaker") and w.player.controls_enabled:
			break
	ok("breakers_thrown", game.has_flag("p4_breaker") and p4._bx.todo().is_empty(), str(p4._bx.todo()))
	ok("controls_back", w.player.controls_enabled)
	# Marcus gives the map after the morning talks
	game.flags.erase("map_acquired")
	game.flags.erase("c5_talked_both")
	game.flags["c5_eddie_talked"] = true
	game.flags["c5_marcus_talked"] = true
	var c5 = p4.chapter5
	c5._after_talk()
	var t := 0
	while not game.has_flag("map_acquired") and t < 60 * 40:
		await physics_frame
		t += 1
	ok("marcus_gives_map", game.has_flag("map_acquired") and game.has_flag("c5_talked_both"), "%.1f s" % (t / 60.0))
	# a follower at the doors opens them
	c5._set_doors(false)
	var m: Node3D = w.market
	var spot: Vector3 = m.to_global(Vector3(0.0, 0.0, -1.0))
	var eddie: Node3D = w.eddie
	eddie.global_position = spot
	c5.eddie_follow.active = true
	ok("follower_near_doors_seen", c5._followers_near_doors())
	w.expedition.story_departure = true
	await frames(40)
	ok("follower_opens_doors", c5._doors_open)
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
