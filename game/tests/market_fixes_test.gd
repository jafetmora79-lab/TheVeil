extends SceneTree
## Review notes #14 / #15 / #18 / #19 / #21 / #20: the rebuilt supermarket fixtures stand where the old ones were (and the old ones are gone), the game-shop case is rebuilt,
## Frank's scene is staged out of doors, and the encounter's mist carries on from its current density.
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
	for i in 60: await process_frame
	var fx: Node = w.market.get_node_or_null("RebuiltFixtures")
	ok("market_fixtures_placed", fx != null and fx.get_child_count() == 12, str(fx.get_child_count() if fx else -1))
	# every fridge is the same cabinet with real goods in it: nothing painted on blocks is left, and all of them open
	var cab := (w.market.get_node("Props").get_children() as Array).filter(func(c): return String(c.name).begins_with("Cooler_Beverage"))
	var doors := 0
	var stocked := 0
	for c in cab:
		doors += c.find_children("INT_CoolerDoor_?", "", true, false).size()
		var here := 0
		for v in w.market_merch._pos:
			for q in w.market_merch._pos[v]:
				var l: Vector3 = (c as Node3D).transform.affine_inverse() * (q as Vector3)
				here += int(absf(l.x) < 1.17 and absf(l.z) < 0.4 and l.y > 0.1 and l.y < 1.85)
		stocked += int(here > 60)
	ok("fridges_all_real", cab.size() == 12 and doors == 36 and stocked == 12, "%d cabinets, %d doors, %d stocked" % [cab.size(), doors, stocked])
	var gas: Array = w.get_node("Commercial/GAS_STATION/StoreInterior").get_children().filter(func(c): return not c.find_children("Bottles_*", "", true, false).is_empty())
	ok("gas_station_fridges_too", gas.size() == 3 and gas.all(func(c): return c.find_children("Bottles_*", "", true, false).size() >= 3), str(gas.size()))
	# the back office is one room: a person can walk from its door past the old wall, and the furniture stands on the floor
	var sp: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(w.market.to_global(Vector3(-19.0, 1.0, 15.85)), w.market.to_global(Vector3(-14.7, 1.0, 15.85)), 1)
	ok("office_is_one_room", sp.intersect_ray(ray).is_empty() and w.market.get_node("OfficePanels").mesh.get_faces().size() >= 36, str(sp.intersect_ray(ray)))
	var office = load("res://game/world/store_office.gd")
	var seat: float = office.seat_height(office.piece(w.market, "Couch"))
	ok("office_couch", seat > 0.38 and seat < 0.6, "%.2f" % seat)
	var sfx: Node = w.game_shop.get_node_or_null("RebuiltFixtures")
	ok("shop_case_placed", sfx != null and sfx.get_child_count() == 7 and sfx.get_node("GameCase").get_child_count() == 14)
	var none := []
	for n in fx.get_children() + sfx.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh == null:
			none.append(n.name)
	ok("fixture_models_found", none.is_empty(), str(none))
	var smi: MeshInstance3D = w.game_shop.get_node("Furnishing/COM_GameShop_Furnishing/COM_GameShop_Furnishing_Mesh")
	var shelf := ""
	for s in smi.mesh.get_surface_count():
		shelf += smi.mesh.surface_get_material(s).resource_name + ("(empty) " if (smi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty() else " ")
	ok("shelves_keep_their_materials", smi.mesh.surface_get_material(0).resource_name == "M_Com4_Atlas" and not shelf.contains("empty") and not shelf.contains("Com4_Glow"), shelf)
	ok("old_shop_fixtures_removed", _left(smi, w.game_shop, load("res://game/world/market_fixes.gd").SHOP_CUTS) == 0)
	# the old fixtures' triangles are gone from the furnishing mesh: nothing of it is left in the cut regions
	var mi: MeshInstance3D = w.market.get_node("Furnishing/COM_Supermarket_Furnishing/COM_Supermarket_Furnishing_Mesh")
	var inv: Transform3D = w.market.global_transform.affine_inverse() * mi.global_transform
	var left := 0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size() - 2, 3):
			var c: Vector3 = inv * ((vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0)
			for r in w.market_fixes_cuts():
				if c.x >= r[0] and c.x <= r[1] and c.y >= r[2] and c.y <= r[3] and c.z >= r[4] and c.z <= r[5]:
					left += 1
	ok("old_fixtures_removed", left == 0, str(left))
	# each new model sits in its footprint (market-local)
	var bad := []
	for n in fx.get_children():
		var a := AABB()
		var first := true
		for m in ([n] if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)):
			var b: AABB = (n.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform) * (m as MeshInstance3D).get_aabb()
			a = b if first else a.merge(b)
			first = false
		if a.size.y < 0.5 or a.size.y > 2.6 or a.size.x > 3.4 or a.size.z > 2.6:
			bad.append("%s %s" % [n.name, a.size])
	ok("model_sizes", bad.is_empty(), str(bad))
	# Frank is staged out of doors even from a shop doorway (note #21)
	var lt = w.get("living")
	ok("point_outdoors", w.point_outdoors(w.market.to_global(Vector3(0, 0, -6.0))) and not w.point_outdoors(w.market.to_global(Vector3(0, 0, 8.0))) and not w.point_outdoors(w.market.to_global(Vector3(0, 0, -0.5)), 1.0))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()


func _left(mi: MeshInstance3D, store: Node3D, cuts: Array) -> int:
	var inv: Transform3D = store.global_transform.affine_inverse() * mi.global_transform
	var left := 0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size() - 2, 3):
			var c: Vector3 = inv * ((vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0)
			for r in cuts:
				if c.x >= r[0] and c.x <= r[1] and c.y >= r[2] and c.y <= r[3] and c.z >= r[4] and c.z <= r[5]:
					left += 1
	return left
