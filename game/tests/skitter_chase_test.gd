extends SceneTree
## THE VEIL - Chapter 13, the run from the vent (chapter12.gd + skitter_pack.gd), headless: the pack never touches a wall or the floor's underside; standing about gets you bitten; behind the open
## door without the button pressed you are killed; a retry begins at the records again; pressed in time the door holds, they throw themselves at it, and nothing disappears in view.
const DEV := preload("res://game/chapters/setups/dev_chapter12.gd")
var fails := 0
var world: Node
var game: Node
var c12: Node


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func frames(k: int) -> void:
	for i in k:
		await physics_frame


func until(c: Callable, k: int) -> bool:
	for i in k:
		if c.call():
			return true
		await physics_frame
	return c.call()


func begin() -> void:
	if world:
		world.free()
	DEV.prepare(game)
	for f in ["ch12_started", "ch12_talk_done", "ch12_noah_na", "ch12_set_out", "ch12_station_reached", "ch12_fuse_found", "ch12_power_on", "ch12_access_open", "ch12_descended", "ch12_chamber_open", "ch12_records_taken", "ch12_chase_started"]:
		game.flags[f] = true
	var p := Vector3(-80, -40, -28) + Vector3(3.0, -5.9, 61.0)            # (saved somewhere on the run)
	game.player_state = {"in_vehicle": false, "pos": [p.x, p.y, p.z], "yaw": 0.0, "health": 40.0}
	game.load_requested = true
	world = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(world)
	await frames(40)
	c12 = world.phase4.chapter5.chapter6.chapter7.chapter8.chapter9.chapter10.chapter11.chapter12
	await until(func(): return world.player.controls_enabled and c12.pack != null and c12.pack.active, 60 * 10)


var walls := {}
func watch() -> void:
	if c12.pack == null or not is_instance_valid(c12.pack):
		return
	var sp: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for m in c12.pack.members:
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.32
		q.shape = s
		q.collision_mask = 1
		q.transform = Transform3D(Basis(), (m["n"] as Node3D).global_position + Vector3(0, 0.62, 0))
		for h in sp.intersect_shape(q, 2):
			walls["%s at %s" % [h["collider"].name, ((m["n"] as Node3D).global_position - c12.FAC).snapped(Vector3.ONE * 0.1)]] = true


func run(pts: Array, sprint: bool, limit: int) -> bool:
	var pl = world.player
	for p in pts:
		var t: Vector3 = c12.L(p)
		while limit > 0 and Vector2(pl.global_position.x - t.x, pl.global_position.z - t.z).length() > 0.45:
			limit -= 1
			var d: Vector3 = t - pl.global_position
			pl.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
			Input.action_press("move_forward")
			if sprint:
				Input.action_press("sprint")
			watch()
			await physics_frame
			if pl.health <= 0.0 or c12._busy.get("caught", false):
				_let_go()
				return false
	_let_go()
	return limit > 0


func _let_go() -> void:
	Input.action_release("move_forward")
	Input.action_release("sprint")


const WAY := [Vector3(16.6, -6, 61.0), Vector3(0.0, -6, 61.0), Vector3(0.0, -6, 41.0), Vector3(0.0, 0, 29.0), Vector3(-1.2, 0, 25.9)]


func _initialize() -> void:
	_run.call_deferred()
	create_timer(900.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	game.no_save = true
	await begin()
	var pl = world.player
	ok("retry_at_the_records", pl.global_position.distance_to(c12.L(c12.RECORDS_STAND)) < 0.6 and pl.health >= 60.0, "%s hp %.0f" % [pl.global_position - c12.FAC, pl.health])
	ok("three_of_them", c12.pack.members.size() == 3)
	# 1. up the ramp and through the door, and then nothing: killed at the open door
	var there: bool = await run(WAY, true, 60 * 30)
	ok("sprint_reaches_the_door", there and pl.health > 0.0, "hits %d hp %.0f at %s" % [c12.pack.report["hits"], pl.health, pl.global_position - c12.FAC])
	ok("no_bite_at_a_sprint", c12.pack.report["hits"] == 0)
	ok("companion_through", await until(func(): return (c12._comp().global_position - c12.FAC).z < 27.6, 60 * 5))
	var t0 := 0
	while t0 < 60 * 12 and pl.health > 0.0:
		watch()
		await physics_frame
		t0 += 1
	ok("too_late_is_death", pl.health <= 0.0 and world.death != null and int(c12.report.get("caught", 0)) == 1, "%.1f s after the player was through" % (t0 / 60.0))
	ok("time_to_press", t0 / 60.0 > 1.4 and t0 / 60.0 < 7.0, "%.1f s" % (t0 / 60.0))
	# 2. standing about below
	await begin()
	pl = world.player
	var t1 := 0
	while t1 < 60 * 25 and pl.health > 0.0:
		watch()
		await physics_frame
		t1 += 1
	ok("standing_still_is_death", pl.health <= 0.0, "%.1f s, hits %d" % [t1 / 60.0, c12.pack.report["hits"]])
	# 3. in time: the door holds
	await begin()
	pl = world.player
	await run(WAY, true, 60 * 30)
	await until(func(): return (c12._comp().global_position - c12.FAC).z < 27.5, 60 * 5)
	var pk = c12.pack
	var a: Node3D = pk.lead()
	ok("button_prompt", c12.its["access_btn"].prompt_text.contains("BUTTON") and c12.its["access"].prompt_text == "", c12.its["access_btn"].prompt_text)
	c12.its["access_btn"].interact(pl)
	ok("door_shut", await until(func(): return game.has_flag("ch12_door_secured"), 120) and pl.health > 0.0)
	ok("still_there_behind_it", is_instance_valid(a) and (a.global_position - c12.FAC).z > 28.2, str(a.global_position - c12.FAC))
	await until(func(): return not is_instance_valid(pk) or pk._blows >= 3, 60 * 6)
	ok("they_hit_the_door", is_instance_valid(pk) and pk._blows >= 3)
	ok("never_on_this_side", is_instance_valid(a) and (a.global_position - c12.FAC).z > 28.2)
	var last := Vector3.ZERO
	for i in 60 * 20:
		if not is_instance_valid(a):
			break
		last = a.global_position - c12.FAC
		await physics_frame
	ok("gone_only_far_below", not is_instance_valid(a) and last.y < -5.0, str(last))
	ok("never_in_a_wall", walls.is_empty(), str(walls.keys().slice(0, 6)))
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
