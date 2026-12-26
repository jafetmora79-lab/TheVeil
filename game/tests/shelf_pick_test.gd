extends SceneTree
## Review note #8: any product on the supermarket shelves can be taken (the pooled picker follows the crosshair), mapped to the game's item ids; the three errands accept any snack, candy and drink.
var fails := 0
func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var game = root.get_node("Game")
	game.new_game()
	game.flags["intro_seen"] = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 90: await process_frame
	var mm = w.market_merch
	ok("models_swapped", _textured(mm, "can_soup") and _textured(mm, "bottle_cola") and _textured(w.shop_merch, "game_hollowhill"))
	var lay: Dictionary = mm._layout()
	var missing := []
	for store in lay:
		for v in lay[store]["static"]:
			if not _textured(mm, v):
				missing.append(v)
	ok("every_product_has_its_model", missing.is_empty(), str(missing))
	ok("not_everything_is_taken", mm.item_of("jug_bleach") == "" and mm.item_of("game_starforge") == "" and mm.item_of("jar_sauce_a") == "canned_food" and mm.item_of("soda_cola") == "cola_bottle"
		and mm.take_product("jug_bleach", 0) == "" and not mm._gone.has("jug_bleach:0") and mm.name_of("jug_bleach") == "Whiteout Bleach")
	# model sizes match the pack's own (so the shelf layout still fits)
	var dims = JSON.parse_string(FileAccess.get_file_as_string("res://game/prototypes/food/dims.json"))
	var bad := []
	for v in dims:
		var a: AABB = mm.meshes[v].get_aabb()
		var d: Array = dims[v]
		if absf(a.size.x - d[0]) > 0.03 or absf(a.size.y - d[1]) > 0.03 or absf(a.size.z - d[2]) > 0.03:
			bad.append("%s %s vs %s" % [v, a.size, d])
	ok("model_sizes_match", bad.is_empty(), str(bad.slice(0, 5)))
	ok("item_map", mm.item_of("bag_chips_a") == "energy_snack" and mm.item_of("choc_b") == "chocolate_bar" and mm.item_of("bottle_cola") == "cola_bottle" and mm.item_of("box_pasta_a") == "canned_food")
	# aim at one chips bag and take it
	var ps: PackedVector3Array = mm._pos["bag_chips_a"]
	var target: Vector3 = mm.to_global(ps[0] + Vector3(0, 0.14, 0))
	var out: Vector3 = (w.market.global_transform.basis * Vector3(0, 0, 1)).normalized()
	var eye := target + out * 1.0
	var hit: Dictionary = mm.find_product(eye, (target - eye).normalized())
	ok("find_product", hit.get("variant", "") == "bag_chips_a" and hit.get("i", -1) == 0, str(hit))
	var n0: int = game.inventory.count("energy_snack")
	var got: String = mm.take_product("bag_chips_a", 0)
	ok("take_gives_item", got == "energy_snack" and game.inventory.count("energy_snack") == n0 + 1)
	ok("taken_not_offered_again", mm.find_product(eye, (target - eye).normalized()).get("i", -1) != 0 or mm.find_product(eye, (target - eye).normalized()).get("variant", "") != "bag_chips_a")
	ok("one_snack_only", mm.take_product("bag_chips_b", 0) == "" and game.inventory.count("energy_snack") == n0 + 1)   # a second snack is refused
	game.remove_item("energy_snack")
	ok("reasons", mm.why_not("can_beans") == "meal" and mm.why_not("candy_bar_a") == "" and mm.why_not("bag_chips_b") == "" and mm.why_not("frozen_peas") == "cold" and mm.why_not("jug_bleach") == "house")
	ok("no_beans", mm.take_product("can_beans", 0) == "" and not game.has_item("canned_food"))
	var silent := []
	for v in mm._pos:
		var why: String = mm.why_not(v)
		if why != "":
			for k in 3:
				if not root.get_node("Dialogue").data.has("shop_look_%s_%d" % [why, k + 1]):
					silent.append("%s_%d" % [why, k + 1])
	ok("every_refusal_has_its_words", silent.is_empty(), str(silent))
	# in the hands first, whatever it is: a tin is turned and goes back, a candy bar may be kept
	w.player.global_position = w.market.to_global(Vector3(0, 0.05, 6))
	w.hud.allow_pause = true
	w.player.activate(true)
	for q in [["can_beans", false], ["candy_bar_a", true]]:
		w.player.controls_enabled = true
		mm.inspect({"variant": q[0], "i": 0})
		for i in 60: await process_frame
		var c = mm.inspecting
		ok("held_" + q[0], c != null and c.state == "held" and c.can_take == q[1])
		if c: c.close(c.can_take)
		for i in 60: await process_frame
		ok("done_" + q[0], mm.inspecting == null and w.player.controls_enabled and game.has_item("chocolate_bar") == q[1])
	game.add_item("energy_snack")
	ok("take_twice_refused", mm.take_product("bag_chips_a", 0) == "")
	ok("saved", "bag_chips_a:0" in game.world_state.get("merch/supermarket/_free", []))
	var unp: Array = w.unpaid("market")
	ok("unpaid_noted", "energy_snack" in unp, str(unp))
	# errands: any snack + any candy + any drink
	for i in ["energy_snack", "chocolate_bar", "water_bottle", "cola_bottle", "canned_food"]:
		while game.has_item(i):
			game.remove_item(i)
	game.add_item("energy_snack")
	game.add_item("chocolate_bar")
	ok("list_needs_drink", not w._have_grocery("drink"))
	game.add_item("cola_bottle")
	var note = w.hud.list_note
	if note == null:
		w._grocery_hint()
		note = w.hud.list_note
	var f: Font = VeilUI.font()
	var wide := 0.0
	for r in note.rows:
		for k in [1, 2]:
			wide = maxf(wide, f.get_string_size(String(r[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 34.0)
	wide = maxf(wide, maxf(f.get_string_size(note.foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, f.get_string_size("Now pay: lane 4, by the doors", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x))
	ok("list_on_the_left", note.wanted and note.rows.size() == 3 and note.position.x < 60.0 and wide <= note.W - note.PAD * 2, "%.0f px of %.0f" % [wide, note.W - note.PAD * 2])
	ok("cola_counts_as_drink", w._have_grocery("snack") and w._have_grocery("candy") and w._have_grocery("drink"))
	# the raid does not bring a taken product back
	mm.loot()
	ok("raid_skips_taken", mm._gone.has("bag_chips_a:0"))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func _textured(m: Node, v: String) -> bool:
	var mesh: Mesh = m.meshes.get(v)
	var mat := mesh.surface_get_material(0) as StandardMaterial3D if mesh != null else null
	return mat != null and mat.albedo_texture != null and String(mat.albedo_texture.resource_path).contains("shop_products/tex/" + v)
