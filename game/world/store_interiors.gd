extends RefCounted
## The gas station's mart and the two shops beside the game shop, furnished and lootable (review notes #42 / #43; laid out again 2026-12-24: "the props and layouts didn't make sense").
##   STOREFRONT_A  Mabel's: dresses and coats. STOREFRONT_B  Hobb & Son: menswear and shoes. In both: people in the window, rails along the walls, racks and a table with aisles of over a metre between them,
##   fitting rooms in the back corner, ONE till at the back facing the door with its shelves behind it.
##   GAS_STATION   the pack's own till, coffee and back rooms stay; its shelves and coolers with goods painted on blocks are cut out, real shelving with the supermarket's products stands there.
## Models: game/prototypes/shop_products/street_shops.glb (game/tools/blender/make_street_art.py > make_street_shops.py). Finds are ordinary pickups (state keys storeloot/<building>/<index>: keep the order).
const M := preload("res://game/world/market_fixes.gd")
const SHEET := "res://game/prototypes/shop_products/"
const FRIDGE := "res://THE_VEIL_ASSETS_V2/04_Commercial/Shared_Props/COM_Cooler_Beverage.glb"       ## the supermarket's own cabinet, with the same goods in it (_stock)
const FLOOR := 0.04

## node under Commercial -> props [[model, building-local x, z, yaw]], loot [[item, Vector3 (building-local)]], cut (regions x0 x1 y0 y1 z0 z1 of the pack's own furnishing, picture and collision)
const SPEC := {
	"GAS_STATION": {
		"cut": [[-6.99, -5.85, 0.041, 2.4, 0.9, 6.8], [-4.7, 0.7, 0.041, 2.2, 2.0, 6.6], [-6.7, -4.0, 0.041, 2.6, 7.4, 8.16]],
		"furnishing": "COM_GasStation_Furnishing",
		"props": [["FRIDGE:drinks", -6.53, 1.95, 90], ["FRIDGE:drinks", -6.53, 4.33, 90], ["FRIDGE:dairy", -6.53, 6.71, 90],
			["MartGondola", -4.35, 4.2, 90], ["MartGondola2", -2.2, 4.2, 90], ["MartGondola", -0.05, 4.2, 90], ["MartWall", -4.78, 7.95, 180]],
		"loot": [["handgun_rounds", Vector3(5.3, 0.80, 11.2)], ["energy_snack", Vector3(4.62, 1.0, 3.1)], ["canned_food", Vector3(-2.04, 0.9, 3.7)], ["water_bottle", Vector3(-4.51, 0.56, 4.7)],
			["handgun_round", Vector3(4.75, 1.0, 4.4)], ["cola_bottle", Vector3(-0.21, 0.56, 3.5)], ["chocolate_bar", Vector3(-2.36, 1.2, 4.6)]],
	},
	"STOREFRONT_A": {
		"cut": [[2.4, 5.6, 0.0, 2.2, 6.0, 8.2], [-6.1, -5.0, 0.0, 2.2, 2.4, 4.6]],
		"furnishing": "COM_Storefront_A_Furnishing",
		"props": [["WindowMabel", 2.35, 0.78, 0], ["RailDresses", -5.7, 3.1, 90], ["RailCoats", -5.7, 5.2, 90], ["RailCoats", 5.7, 3.1, -90], ["RailDresses", 5.7, 5.2, -90],
			["Fitting", -5.35, 7.97, 180], ["Fitting", -4.2, 7.97, 180], ["Mirror", -3.15, 8.25, 180], ["CounterMabel", 0.6, 6.7, 180], ["BackMabel", 0.6, 8.4, 180],
			["RoundLadies", -2.7, 3.3, 0], ["RackTops", -2.7, 5.4, 0], ["TableLadies", 0.3, 3.4, 0], ["RoundLadies", 3.2, 3.3, 50], ["RackDresses", 3.2, 5.4, 0], ["Rug", -4.0, 1.4, 90],
			["RackDresses", 0.6, 11.2, 0], ["RackTops", 2.5, 11.2, 0]],
		"loot": [["painkillers", Vector3(0.62, 0.995, 6.86)], ["batteries", Vector3(4.6, 0.95, 11.27)], ["duct_tape", Vector3(-0.4, 0.27, 3.3)]],
		"sign": ["SignMabel", 0.0],
	},
	"STOREFRONT_B": {
		"cut": [[5.9, 9.1, 0.0, 2.2, 6.0, 8.2], [-9.6, -8.5, 0.0, 2.2, 2.4, 4.6]],
		"furnishing": "COM_Storefront_B_Furnishing",
		"props": [["WindowHobb", 0.9, 0.78, 0], ["WindowHobb2", 7.3, 0.78, 0], ["RailSuits", -9.2, 3.1, 90], ["RailMensCoats", -9.2, 5.2, 90],
			["Fitting", -8.85, 7.97, 180], ["Fitting", -7.7, 7.97, 180], ["Mirror", -6.65, 8.25, 180], ["RailSuits", -5.0, 8.3, 180], ["RailMensCoats", -2.9, 8.3, 180],
			["CounterHobb", 0.6, 6.7, 180], ["BackHobb", 0.6, 8.4, 180], ["ShoeWall", 3.6, 8.39, 180], ["ShoeWall", 5.65, 8.39, 180], ["ShoeWall", 9.28, 3.2, -90], ["ShoeWall", 9.28, 5.25, -90],
			["Bench", 4.6, 6.0, 0], ["Bench", 7.1, 4.2, -90], ["RackShirts", -5.6, 3.2, 0], ["RackPants", -5.6, 5.3, 0], ["RoundMens", -2.6, 3.2, 0], ["RackShirts", -2.6, 5.3, 0],
			["TableMens", 0.4, 3.4, 0], ["RackPants", 3.6, 3.4, 0], ["Rug", -7.5, 1.4, 90], ["RackPants", 1.0, 11.2, 0], ["RackShirts", 3.0, 11.2, 0]],
		"loot": [["water_bottle", Vector3(8.2, 0.95, 11.27)], ["painkillers", Vector3(0.62, 0.995, 6.86)], ["energy_snack", Vector3(7.1, 0.46, 4.5)]],
		"sign": ["SignHobb", -1.5],
	},
}
## what is walked into: [middle, size] in the model's own space
const SOLID := {"Rail": [[Vector3(0, 1.0, 0), Vector3(1.9, 2.0, 0.5)]], "Rack": [[Vector3(0, 0.8, 0), Vector3(1.44, 1.6, 0.5)]], "Round": [[Vector3(0, 0.8, 0), Vector3(1.0, 1.6, 1.0)]],
	"Table": [[Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.8)]], "Counter": [[Vector3(0, 0.5, 0), Vector3(2.08, 1.0, 0.78)]], "Back": [[Vector3(0, 0.97, 0), Vector3(2.0, 1.95, 0.36)]],
	"Fitting": [[Vector3(-0.555, 1.1, 0), Vector3(0.04, 2.2, 1.2)], [Vector3(0.555, 1.1, 0), Vector3(0.04, 2.2, 1.2)]], "Mirror": [[Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.3)]],
	"ShoeWall": [[Vector3(0, 1.0, 0), Vector3(1.9, 2.05, 0.4)]], "Bench": [[Vector3(0, 0.23, 0), Vector3(1.3, 0.46, 0.42)]], "Window": [[Vector3(0, 1.0, 0), Vector3(3.4, 2.0, 0.8)]],
	"MartGondola": [[Vector3(0, 0.75, 0), Vector3(2.45, 1.5, 0.7)]], "MartWall": [[Vector3(0, 1.0, 0), Vector3(2.45, 2.0, 0.4)]], "FRIDGE": [[Vector3(0, 1.0, -0.03), Vector3(2.36, 2.0, 0.72)]]}
## what stands on the mart's shelving: [shelf top, how far out it stands, what] for each side (front, back)
const SHELVES := {
	"MartGondola": [
		[[0.16, 0.2, ["bag_chips_a", "bag_chips_b", "bag_chips_c", "bag_chips_d"]], [0.52, 0.17, ["box_cookies_a", "box_crackers_a", "box_snack_a", "box_cookies_b", "box_crackers_b"]], [0.86, 0.16, ["box_snack_b", "box_cake_a", "box_cookies_c", "box_snack_c"]], [1.18, 0.14, ["candy_bar_a", "choc_a", "candy_bar_b", "choc_b", "candy_bar_c", "choc_c"]]],
		[[0.16, 0.2, ["box_cereal_a", "bag_rice_a", "box_cereal_c", "bag_flour"]], [0.52, 0.17, ["can_beans", "can_soup", "can_corn", "can_chili", "can_peas", "can_tomato"]], [0.86, 0.16, ["jar_peanut_a", "jar_sauce_a", "box_pasta_a", "jar_jam_a", "jar_pickle"]], [1.18, 0.14, ["bag_bread_a", "bag_bread_b", "box_tea_a"]]]],
	"MartGondola2": [
		[[0.16, 0.2, ["jug_detergent", "roll_tp", "jug_bleach", "bag_dogfood"]], [0.52, 0.17, ["btl_oil", "spray_cleaner", "can_dogfood", "roll_towel"]], [0.86, 0.16, ["box_tissue", "can_coffee", "box_tea_b", "btl_syrup"]], [1.18, 0.14, ["btl_ketchup", "btl_mustard", "can_tuna"]]],
		[[0.16, 0.2, ["bag_tortilla_a", "bag_chips_c", "bag_tortilla_b", "bag_chips_a"]], [0.52, 0.17, ["box_cookies_b", "box_snack_c", "box_crackers_c", "box_cake_b"]], [0.86, 0.16, ["box_snack_a", "box_cookies_a", "box_cake_a"]], [1.18, 0.14, ["choc_b", "candy_bar_d", "choc_a", "candy_bar_a"]]]],
	"MartWall": [
		[[0.16, 0.0, ["soda_cola", "soda_orange", "soda_rootbeer", "bottle_water"]], [0.56, -0.03, ["btl_oil", "jug_bleach", "spray_cleaner", "roll_tp"]], [0.94, -0.04, ["roll_towel", "box_tissue", "can_coffee"]], [1.3, -0.05, ["bag_beans_a", "bag_beans_b", "jar_peanut_b", "box_tea_a"]], [1.64, -0.07, ["can_tuna", "can_peach", "jar_sauce_b", "jar_jam_b"]]]],
}
static var _fx := {}


static func apply(world: Node) -> Dictionary:
	var report := {"props": 0, "skipped": 0, "loot": 0, "stock": 0}
	var com := world.get_node_or_null("Commercial")
	if com == null:
		return report
	for bname in SPEC:
		var b := com.get_node_or_null(bname) as Node3D
		if b == null or b.get_node_or_null("StoreInterior") != null:
			continue
		var holder := Node3D.new()
		holder.name = "StoreInterior"
		b.add_child(holder)
		var spec: Dictionary = SPEC[bname]
		var fur := b.find_child(String(spec["furnishing"]) + "_Mesh", true, false) as MeshInstance3D
		if fur != null and fur.mesh != null:
			M._cut(fur, b, spec["cut"])
			M.drop_solid(fur.get_parent().get_node_or_null(String(spec["furnishing"]) + "_Col/CollisionShape3D") as CollisionShape3D, b, (spec["cut"] as Array).map(func(r): return [r[0], r[1], 0.0, r[3] + 0.3, r[4], r[5]]))
		for p in spec["props"]:
			var what := String(p[0])
			var n: Node3D
			if what.begins_with("FRIDGE"):
				n = (load(FRIDGE) as PackedScene).instantiate() as Node3D
				_glass(n)
				_stock(n, COOLER_0 if what.ends_with("drinks") else DAIRY_0)
				M._sign(n, what.get_slice(":", 1))
			else:
				n = _fixture(what)
			n.position = Vector3(p[1], FLOOR, p[2])
			n.rotation_degrees.y = float(p[3])
			holder.add_child(n, true)
			_solid(n, what)
			if SHELVES.has(what):
				var gaps: Array = (spec["loot"] as Array).map(func(l): return n.transform.affine_inverse() * (l[1] as Vector3))
				report["stock"] += _fill(n, SHELVES[what], gaps)
			report["props"] += 1
		if spec.has("sign"):
			var sg := _fixture(String(spec["sign"][0]))
			holder.add_child(sg)
			sg.position = Vector3(float(spec["sign"][1]), 4.02, 0.16)            # on the wall (the blank band it hung before is gone: shop_signs.gd)
			sg.rotation.y = PI
		_hinge_doors(world, b, bname, report)
		var i := 0
		for l in spec["loot"]:
			var id: String = l[0]
			var model := String(Game.item_info(id).get("model", ""))
			if model == "" or not ResourceLoader.exists(model):
				i += 1
				continue
			var node := Node3D.new()
			node.name = "Loot_%s_%d" % [id, i]
			holder.add_child(node)
			node.position = l[1]
			node.add_child((load(model) as PackedScene).instantiate())
			Interactable.attach(node, {"kind": "pickup", "label": String(Game.item_info(id).get("name", id)), "item_id": id, "state_key": "storeloot/%s/%d" % [bname, i]})
			report["loot"] += 1
			i += 1
	return report


## A fixture of street_shops.glb: one mesh on the shared sheet.
static func _fixture(what: String) -> MeshInstance3D:
	if _fx.is_empty():
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(SHEET + "tex/_street.png")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 0.8
		var scene := (load(SHEET + "street_shops.glb") as PackedScene).instantiate()
		for n in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh := (n as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, mat)
			_fx[String(n.name)] = mesh
		scene.free()
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = _fx.get(what)
	mi.visibility_range_end = 45.0
	return mi


static func _solid(n: Node3D, what: String) -> void:
	for k in SOLID:
		if what.begins_with(k):
			var body := StaticBody3D.new()
			body.name = "Solid"
			for b in SOLID[k]:
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = b[1]
				cs.shape = sh
				cs.position = b[0]
				body.add_child(cs)
			n.add_child(body)
			return


## Puts the supermarket's products on a shelving unit: a few of a kind side by side and two deep, thin where somebody has been before; room is left round the finds (`gaps`, unit space). Returns how many.
static func _fill(unit: Node3D, sides: Array, gaps: Array) -> int:
	var lib: Dictionary = load("res://game/world/store_merch.gd")._library()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(unit.position))
	var at := {}
	for side in sides.size():
		var turn := Basis(Vector3.UP, PI * side)
		for row in sides[side]:
			var y: float = row[0]
			var kinds: Array = (row[2] as Array).filter(func(k): return lib.has(k))
			if kinds.is_empty():
				continue
			var x := -1.14
			var k := rng.randi() % kinds.size()
			while x < 1.1:
				var id: String = kinds[k % kinds.size()]
				k += 1
				var bb: AABB = (lib[id] as Mesh).get_aabb()
				var w := maxf(bb.size.x, 0.04) + 0.014
				for f in rng.randi_range(3, 5) if w < 0.16 else rng.randi_range(2, 3):
					if x + w > 1.14:
						break
					var deep := maxf(bb.size.z, 0.03) + 0.01
					for r in 2:
						if deep * 2.0 > 0.26 and r == 1 or rng.randf() < (0.1 if r == 0 else 0.35):
							continue
						var p: Vector3 = turn * Vector3(x + w * 0.5, y, float(row[1]) + (0.05 if deep < 0.13 else 0.0) - deep * r) - turn * Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
						if gaps.any(func(g): return absf(g.x - p.x) < 0.16 and absf(g.y - y) < 0.2 and g.z * (1.0 if side == 0 else -1.0) > 0.0):
							continue
						if not at.has(id):
							at[id] = []
						at[id].append(Transform3D(turn * Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)), p))
					x += w
				x += 0.02 if rng.randf() > 0.12 else 0.2
	var n := 0
	for id in at:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = lib[id]
		mm.instance_count = at[id].size()
		for i in at[id].size():
			mm.set_instance_transform(i, at[id][i])
		var m := MultiMeshInstance3D.new()
		m.name = "Stock_" + String(id)
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 26.0
		unit.add_child(m)
		n += at[id].size()
	return n


## The shops' doors (review note #100: "the doors can't be opened"): every INT_Door_* of the building is a hinged door the player opens with [E] (swinging INTO the shop), state kept in the save.
static func _hinge_doors(world: Node, b: Node3D, bname: String, report: Dictionary) -> void:
	var inside: Vector3 = b.global_transform * Vector3(0.0, 1.0, 5.0)
	for d in b.find_children("INT_Door_*", "MeshInstance3D", true, false):
		if d.get_node_or_null("Interact") != null:
			continue
		var deg: float = world._toward_deg(d, 90.0, inside)
		Interactable.attach(d, {"kind": "hinge", "label": world._label_for(String(d.name)), "open_deg": deg, "hinge_axis": Vector3.UP,
			"state_key": "shopdoor/%s/%s" % [bname, d.name]})
		report["doors"] = int(report.get("doors", 0)) + 1


static func _glass(n: Node3D) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mesh := (m as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s)
			if mat != null and String(mat.resource_name).contains("Glass"):
				var g := StandardMaterial3D.new()
				g.albedo_color = Color(0.6, 0.8, 0.85, 0.16)
				g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				g.cull_mode = BaseMaterial3D.CULL_DISABLED
				(m as MeshInstance3D).set_surface_override_material(s, g)


const COOLER_0 := Vector3(-1.66, 0.04, 13.73)        ## where the first drinks cabinet stands in the supermarket (turned round)
const DAIRY_0 := Vector3(-11.1, 0.04, 13.73)        ## and the first of milk and juice


## What stands in one of the supermarket's cabinets, standing in this one the same way.
static func _stock(cabinet: Node3D, stands := COOLER_0) -> void:
	var merch = load("res://game/world/store_merch.gd")
	var meshes: Dictionary = merch._library()
	var from := Transform3D(Basis(Vector3.UP, PI), stands).affine_inverse()
	var lay: Dictionary = merch._layout().get("supermarket", {}).get("static", {})
	for v in lay:
		var at: Array = []
		for r in lay[v]:
			var x: Transform3D = from * merch._xf_of(r)
			if absf(x.origin.x) < 1.17 and absf(x.origin.z) < 0.42 and x.origin.y < 1.9:
				at.append(x)
		if at.is_empty() or not meshes.has(v):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[v]
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i])
		var m := MultiMeshInstance3D.new()
		m.name = "Bottles_" + String(v)
		m.multimesh = mm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 26.0
		cabinet.add_child(m)
