extends SceneTree
## The gas station: Joan is inside the gas mart from the start, opens its door and runs out through it; nobody appears out of nothing.
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var game := root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 90: await physics_frame
	var lt = w.get_node_or_null("LivingTown")
	if lt == null:
		lt = w.find_children("*", "", true, false).filter(func(n): return n.has_method("_joan"))[0]
	game.flags.erase("lt_joan_done")
	if not lt.people.has("Joan"):
		lt._restore_after_veil()
	var jb: Node3D = lt.people["Joan"]["body"]
	ok("inside_before", jb.visible and jb.global_position.distance_to(lt.JOAN_INSIDE) < 0.6, str(jb.global_position))
	w.player.global_position = Vector3(150.0, 0.3, -12.0)
	w.player.controls_enabled = true
	for i in 10: await physics_frame
	var leaf = null
	for d in w.find_children("INT_Door_Entrance", "MeshInstance3D", true, false):
		if d.global_position.distance_to(Vector3(152, 0.2, -26)) < 4.0: leaf = d.get_node("Interact")
	if lt._busy == "": lt._joan()
	var was := jb.global_position
	var most := 0.0
	var t := 0.0
	var gate := false
	var door_was := false
	var hidden := 0
	var off := 0.0
	var low := 9.0
	var seen := 0
	while t < 40.0 and not game.has_flag("lt_joan_done"):
		await process_frame
		t += 1.0 / 60.0
		if not is_instance_valid(jb): break
		var q := jb.global_position
		var can = w.get_node_or_null("LT_JoanCan")
		if can and lt.people["Joan"]["anim"].load_node == can:                     # the handle is in her hand, measured on the skeleton as it is drawn, and the can clear of the ground
			seen += 1
			off = maxf(off, (can.global_transform * Vector3(-0.02, 0.385, 0)).distance_to(lt.people["Joan"]["anim"].palm()))
			low = minf(low, can.global_position.y - q.y)
		if jb.visible:
			most = maxf(most, q.distance_to(was))
		elif q.z > -26.5 and t < 6.0:
			hidden += 1
		if was.z < -26.55 and q.z >= -26.55:
			gate = absf(q.x - 152.0) < 0.45
			door_was = leaf != null and leaf.is_open
			print("OUT %.1f s %s" % [t, q])
		was = q
	ok("comes_out_by_the_door", gate and door_was, "gate %s door open %s" % [gate, door_was])
	ok("never_blinks", most < 0.6 and hidden == 0, "longest step %.2f, hidden %d" % [most, hidden])
	ok("can_in_her_hand", seen > 60 and off < 0.02 and low > 0.02, "%d frames, off by %.3f, foot %.2f above the ground" % [seen, off, low])
	ok("scene_over", game.has_flag("lt_joan_done"), "%.0f s" % t)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
