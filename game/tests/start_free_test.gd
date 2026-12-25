extends SceneTree
## THE VEIL - nobody is shut in at the start of a chapter:  -- 6 | 7 | 8 | 9 | 10  (the chapters that begin in the supermarket)
## Starts it from the menu, waits for the control, and walks like a person (doors only by E) from where the player wakes to the front of the store, whatever is being said or knocked meanwhile.
const CS := preload("res://game/chapters/chapter_select.gd")
var AID = null                              # (loaded once the autoloads are there)
var w: Node
var fails := 0


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	fails += 0 if c else 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	AID = load("res://game/tests/walk_aid.gd")
	var n := 7
	for a in "_".join(OS.get_cmdline_user_args()).split("_"):
		if a.is_valid_int():
			n = int(a)
	CS.prepare(root.get_node("Game"), n)
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	var t := 0
	while not w.player.controls_enabled or w.hud.presenting or t < 60:
		await process_frame
		t += 1
		if t > 60 * 60:
			break
	ok("control", w.player.controls_enabled, "after %.1f s at %s" % [t / 60.0, w.market.to_local(w.player.global_position).snapped(Vector3.ONE * 0.1)])
	await create_timer(3.0).timeout                      # (long enough for a knock to have begun)
	var knock: bool = w.door_call != null and w.door_call.live
	var goal: Vector3 = w.market.to_global(Vector3(0.6, 0.1, 6.0))
	var dead: Array = []
	var way: Array = []
	var again := 0
	t = 0
	while t < 60 * 90 and w.market.to_local(w.player.global_position).distance_to(Vector3(0.6, 0.1, 6.0)) > 2.5 and not (knock and w.door_call.report.has("at_the_glass")):
		await process_frame
		t += 1
		root.get_node("Dialogue").advance()
		var p: Vector3 = w.player.global_position
		for d in get_nodes_in_group("veil_door"):
			if d is Interactable and not d.is_open and String(d.state_key).begins_with("p4/INT_Door") and ((d.focus_point() - p) * Vector3(1, 0, 1)).length() < 2.0 and d.collision_layer & 8 == 0 and not d.label in dead:
				dead.append(d.label)
		again -= 1
		if again <= 0:
			again = 45
			AID.open_door(w)
			way = AID.round_it(w, goal)
			if way.is_empty():                             # a shut door between: to the nearest one
				var best: Interactable = null
				for d in get_nodes_in_group("veil_door"):
					if d is Interactable and not d.is_open and (best == null or d.focus_point().distance_to(p) < best.focus_point().distance_to(p)):
						best = d
				if best != null:
					way = [best.focus_point()]
		while not way.is_empty() and ((way[0] - p) * Vector3(1, 0, 1)).length() < 0.35:
			way.pop_front()
		if not way.is_empty() and w.player.controls_enabled:
			var v: Vector3 = way[0] - p
			w.player.set_yaw_pitch(atan2(-v.x, -v.z), 0.0)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
	Input.action_release("move_forward")
	ok("no_dead_door", dead.is_empty(), str(dead))
	ok("out_at_the_front", w.market.to_local(w.player.global_position).z < 9.0 and absf(w.market.to_local(w.player.global_position).x) < 5.0, "%s after %.0f s, knock %s" % [w.market.to_local(w.player.global_position).snapped(Vector3.ONE * 0.1), t / 60.0, knock])
	print("RESULT ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	quit()
