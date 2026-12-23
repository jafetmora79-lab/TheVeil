extends SceneTree
## THE VEIL - the rule for every attack (world.player_held): while a scene holds the player nothing bites them; the creature backs off and waits, and after a
## talk it has lost interest. Free again, it is as dangerous as before.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/scene_rule_test.gd

var fails := 0
var world: Node
var game: Node


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(k: int) -> void:
	for i in k:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()
	create_timer(300.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _run() -> void:
	game = root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter12.gd").prepare(game, false)
	world = (load("res://game/scenes/World.tscn") as PackedScene).instantiate()
	root.add_child(world)
	await frames(400)
	var p = world.player
	p.controls_enabled = true
	p.survival_active = true
	p.health = 100.0
	p.global_position = Vector3(-95.0, 0.4, 60.0)               # the open field
	await frames(20)
	var ex = world.expedition
	for kind in ["hound", "skitter", "crab"]:
		p.global_position = Vector3(-95.0, 0.4, 60.0)
		p.velocity = Vector3.ZERO
		p.health = 100.0
		await frames(5)
		var at: Vector3 = p.global_position + Vector3(0, 0, 3.0)
		var ai = _hound(at) if kind == "hound" else ex.make_hunter(kind, at, [at], 70.0)
		ai.on_attack = Callable()                                  # (the plain attack, not the struggle)
		ai.chase_gate = Callable()
		ai._start_chase()
		# held in a talk, the creature in reach
		world.conversing = true
		p.controls_enabled = false
		await frames(60 * 6)
		var d: float = ai.body.global_position.distance_to(p.global_position)
		ok(kind + "_no_bite_in_a_talk", p.health == 100.0, str(p.health))
		ok(kind + "_backs_off", d > 5.5, "%.1f" % d)
		ok(kind + "_loses_interest", ai.state in ["RETURN", "PATROL"], ai.state)
		p.damage(20.0, at)
		ok(kind + "_damage_refused", p.health == 100.0)
		world.conversing = false
		p.controls_enabled = true
		# free again
		ai.body.global_position = at
		ai.awareness = 1.0
		ai._last_seen = p.global_position
		ai._start_chase()
		await frames(60)
		ok(kind + "_a_moment_first", p.health == 100.0, str(p.health))
		for i in 60 * 10:
			await process_frame
			if p.health < 100.0:
				break
		ok(kind + "_dangerous_again", p.health < 100.0, "%.0f %s" % [p.health, ai.state])
		ai.body.queue_free()
		await frames(3)
	# the bag or the map is the player's own doing, no shelter
	world.nav.open = true
	p.controls_enabled = false
	ok("map_is_no_shelter", not world.player_held())
	world.nav.open = false
	ok("held_moment_is", world.player_held())
	p.controls_enabled = true
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)


func _hound(at: Vector3) -> Node:
	var h = load(VeilMeshyNpcs.monster_scene("res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn")).instantiate()
	world.add_child(h)
	h.global_position = at
	var ai = load("res://game/enemies/hound_ai.gd").new()
	h.add_child(ai)
	ai.setup(h, world.player, [at])
	return ai
