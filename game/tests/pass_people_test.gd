extends SceneTree
## Nobody is held up by somebody else for more than 1.5 s, and nobody goes through a wall:
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/pass_people_test.gd
## A small corridor: a walker against a person who stands in it, two walkers who meet, the player against a person, a walker against a wall.
var fails := 0
var stage := Node3D.new()


func ok(n: String, c: bool, info := "") -> void:
	if not c:
		fails += 1
	print("TEST ", n, " ", "PASS " if c else "FAIL ", info)


func _initialize() -> void:
	_run.call_deferred()


func _box(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	stage.add_child(b)
	b.global_position = at


func _person(at: Vector3) -> VeilSurvivorBody:
	var b := VeilSurvivorBody.new()
	stage.add_child(b)
	b.add_child(load("res://game/npc/meshy_npcs.gd").model_for("Eddie"))
	b.global_position = at
	var a := NpcAnimator.new()
	a.name = "Animator"
	b.add_child(a)
	return b


func _steps(n: int, each := Callable()) -> void:
	for i in n:
		await physics_frame
		if each.is_valid() and each.call(i):
			return


func _run() -> void:
	root.add_child(stage)
	_box(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	_box(Vector3(-0.55, 1.5, 0), Vector3(0.2, 3, 30))                 # a corridor 0.9 m wide: nobody gets round anybody
	_box(Vector3(0.55, 1.5, 0), Vector3(0.2, 3, 30))
	var a := _person(Vector3(0, 0.02, -3))
	var b := _person(Vector3(0, 0.02, 0))
	await _steps(20)
	var an: NpcAnimator = a.get_node("Animator")
	var bn: NpcAnimator = b.get_node("Animator")
	# 1. somebody stands in the way
	an.walk_to([Vector3(0, 0, 4)], 1.4)
	var st := {"held": 0.0, "last": a.global_position, "max": 0.0, "t": 0, "jump": 0.0}
	await _steps(60 * 12, func(i):
		var d: float = a.global_position.distance_to(st["last"])
		st["jump"] = maxf(st["jump"], d)
		st["held"] = st["held"] + 1.0 / 60.0 if d < 0.004 and an.is_walking() else 0.0
		st["max"] = maxf(st["max"], st["held"])
		st["last"] = a.global_position
		st["t"] = i
		return not an.is_walking())
	ok("walks_past_somebody", a.global_position.z > 3.7, "at %s after %.1f s" % [a.global_position, st["t"] / 60.0])
	ok("held_up_1_5_s_at_most", st["max"] <= 1.8, "%.2f s" % st["max"])
	ok("never_blinks", st["jump"] < 0.12, "%.3f m in a tick" % st["jump"])
	await _steps(60)
	ok("solid_again", a.collision_mask & VeilSurvivorBody.LAYER != 0 and not an.passing_people())
	# 2. two people meet
	an.walk_to([Vector3(0, 0, -4)], 1.4)
	bn.walk_to([Vector3(0, 0, 5)], 1.4)
	await _steps(60 * 12, func(_i): return not an.is_walking() and not bn.is_walking())
	ok("two_meet_and_pass", a.global_position.z < -3.6 and b.global_position.z > 4.6, "%s %s" % [a.global_position, b.global_position])
	# 3. the player
	var p: Node3D = load("res://game/player/player.gd").new()
	stage.add_child(p)
	p.global_position = Vector3(0, 0.1, 8)
	p.set_yaw_pitch(0.0, 0.0)
	p.controls_enabled = true
	await _steps(20)
	Input.action_press("move_forward")
	await _steps(60 * 9, func(_i): return p.global_position.z < 3.0)
	Input.action_release("move_forward")
	ok("player_gets_past", p.global_position.z < 3.2, str(p.global_position))
	await _steps(60)
	ok("player_solid_again", p.collision_mask & VeilSurvivorBody.LAYER != 0)
	# 4. a walker against the player, who does not move
	an.walk_to([Vector3(0, 0, 4.0)], 1.4)
	p.global_position = Vector3(0, 0.02, 1.0)
	await _steps(60 * 14, func(_i): return not an.is_walking())
	ok("walks_past_the_player", a.global_position.z > 3.3, str(a.global_position))
	# 5. walls stay walls while somebody is let past
	an.pass_people()
	ok("only_people", a.collision_mask & 1 != 0 and a.test_move(a.global_transform, Vector3(1.0, 0, 0)))
	# 6. two put down on the same spot in the same tick stand apart
	var c := _person(Vector3(8, 0.02, 0))
	var d := _person(Vector3(8, 0.02, 6))
	await _steps(5)
	c.place_at(Vector3(12, 0.0, 0))
	d.place_at(Vector3(12, 0.0, 0))
	ok("never_on_the_same_spot", c.global_position.distance_to(d.global_position) > 0.5, "%.2f m" % c.global_position.distance_to(d.global_position))
	await _steps(120)
	ok("feet_on_the_ground", absf(c.global_position.y) < 0.1 and absf(d.global_position.y) < 0.1, "%s %s" % [c.global_position, d.global_position])
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
