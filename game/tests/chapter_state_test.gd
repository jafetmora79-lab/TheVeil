extends SceneTree
## THE VEIL - a chapter picked from the list is the same story as the one played: every start is compared with what a real play-through carries and has seen at that moment
## (game/tests/data/chapter_starts.json), and everybody in it stands on the floor, clear of walls and of each other.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/chapter_state_test.gd [-- 12 13]
const CS := preload("res://game/chapters/chapter_select.gd")
## Where the player's own choices make a real play-through differ: the start takes one consistent way (left side: may be missing, right side: may be there)
const MAY_MISS := ["c5_survivor_following", "c5_survivor_helped", "ch8_sarah_bitten", "ch12_supplies_taken", "ch14_marcus_missing", "ch14_run_done", "ch14_run_started", "ch14_run_warned", "p3_fled_together"]
const MAY_HAVE := ["david_let_in", "c5_survivor_left", "ch12_left_now", "ch9_light_checked", "intro_seen", "map_tutorial_done", "auto_parked", "parked", "p4_started"]
const SUPPLIES := ["canned_food", "water_bottle", "painkillers", "batteries"]
var fails := 0
var game: Node


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()
	create_timer(900.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _run() -> void:
	game = root.get_node("Game")
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	root.get_node("Dialogue").auto_confirm = true
	var real: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/tests/data/chapter_starts.json"))["chapters"]
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			only.append(int(a))
	for n in range(2, 17):
		if only.is_empty() or n in only:
			await _chapter(n, real[str(n)])
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)


func _chapter(n: int, real: Dictionary) -> void:
	var tag := "ch%02d" % n
	ok(tag + "_prepared", CS.prepare(game, n))
	var wrong: Array = []
	for id in game.inventory:
		if not real["items"].has(id):
			wrong.append("+" + String(id))
	for id in real["items"]:
		if not game.has_item(id) and not id in SUPPLIES:
			wrong.append("-" + String(id))
	ok(tag + "_pack", wrong.is_empty(), str(wrong))
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 60:
		await process_frame                              # (the chapter sets its own first flags as it opens)
	var miss: Array = real["flags"].filter(func(f): return not game.has_flag(f) and not f in MAY_MISS)
	var extra: Array = game.flags.keys().filter(func(f): return not f in real["flags"] and not f in MAY_HAVE and not String(f).begins_with("chapter_card_"))
	ok(tag + "_story_seen", miss.is_empty(), str(miss))
	ok(tag + "_nothing_of_later", extra.is_empty(), str(extra))
	for i in 360:
		await process_frame
	var sp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var p: Vector3 = w.player.global_position
	var bad: Array = []
	var here: Array = []
	for k in w.animators:
		var a = w.animators[k]
		if not is_instance_valid(a) or not is_instance_valid(a.root) or not a.root.is_inside_tree() or not a.root.is_visible_in_tree() or a.root.global_position.distance_to(p) > 25.0:
			continue
		here.append([k, a.root.global_position])
	for e in here:
		var at: Vector3 = e[1]
		if absf(at.y - p.y) > 1.6:
			bad.append("%s is %.1f m above the player's floor" % [e[0], at.y - p.y])
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at + Vector3(0, -1.0, 0), 1)
		var h := sp.intersect_ray(q)
		if h.is_empty() or absf((h["position"] as Vector3).y - at.y) > 0.3:
			bad.append("%s has no floor %s" % [e[0], at])
		var s := PhysicsShapeQueryParameters3D.new()
		var c := SphereShape3D.new()
		c.radius = 0.14
		s.shape = c
		s.collision_mask = 1
		s.transform = Transform3D(Basis(), at + Vector3(0, 1.45, 0))
		for hit in sp.intersect_shape(s, 2):
			bad.append("%s is in %s" % [e[0], hit["collider"].name])
		for o in here:
			if String(o[0]) < String(e[0]) and at.distance_to(o[1]) < 0.45:
				bad.append("%s and %s in one spot" % [o[0], e[0]])
		if at.distance_to(p) < 0.4:
			bad.append("%s in the player" % e[0])
	ok(tag + "_everybody_stands", bad.is_empty(), "%s %s" % [bad, here.map(func(e): return e[0])])
	# the marker never points home while the thing to do is out here
	var step: Dictionary = game.current_step()
	var fb: Array = w.hud.marker_fallback.call()
	ok(tag + "_marker", not step.get("away", false) or fb.is_empty(), "%s %s" % [step.get("id"), fb])
	w.free()
	for i in 3:
		await process_frame
