extends RefCounted
## The supermarket's fixtures, rebuilt in Blender (review notes #14, #15, #18: "these don't make sense, create them again"). The old wall fridges, chest freezers and produce displays are drawn
## into the pack's one merged furnishing mesh (flat atlas cubes); their triangles are cut out here (by region, market-local) and the new models stand in their place.
## Models: game/prototypes/market_props/MKT_*.glb (game/tools/blender/make_market_props.py). Their colliders are the pack's own (the footprints are the same).

const DIR := "res://game/prototypes/market_props/"
## regions (market-local, x0 x1 y0 y1 z0 z1) cut out of the furnishing mesh
const CUTS := [
	[18.9, 20.2, -0.1, 2.35, 4.2, 14.05],         # the east wall's four fridge units (glass doors, lamps)
	[-20.2, -18.9, -0.1, 2.5, 4.3, 14.15],        # the west wall's produce display (and its signs)
	[-16.9, -15.2, -0.1, 1.4, 6.2, 8.6],          # the two produce tables
	[-16.9, -15.2, -0.1, 1.4, 9.8, 12.2],
	[14.4, 15.6, -0.1, 1.05, 6.3, 8.9],           # the two chest freezers
	[14.4, 15.6, -0.1, 1.05, 9.7, 12.3],
	[-13.15, -11.8, -0.1, 2.5, 3.05, 6.5],        # the four checkouts
	[-10.15, -8.8, -0.1, 2.5, 3.05, 6.5],
	[-7.15, -5.8, -0.1, 2.5, 3.05, 6.5],
	[-4.15, -2.8, -0.1, 2.5, 3.05, 6.5],
]
const FLOOR := 0.04


static func apply(market: Node3D) -> Dictionary:
	var report := {"cut": 0, "placed": 0}
	var mi := market.get_node_or_null("Furnishing/COM_Supermarket_Furnishing/COM_Supermarket_Furnishing_Mesh") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return report
	report["cut"] = _cut(mi, market)
	var root := Node3D.new()
	root.name = "RebuiltFixtures"
	market.add_child(root)
	var zi := 0
	for z in [5.5, 7.9, 10.3, 12.7]:                                  # east wall: drinks / dairy fridges, fronts to -x
		_place(root, "MKT_WallFridge_%s.glb" % ("drinks" if zi % 2 == 0 else "dairy"), Vector3(19.95, FLOOR, z), -90.0)
		zi += 1
		report["placed"] += 1
	for z in [5.6, 8.0, 10.4, 12.8]:                                  # west wall: the produce display, fronts to +x
		_fixture(root, "ProduceWall", Vector3(-19.95, FLOOR, z), 90.0)
		report["placed"] += 1
	for z in [7.4, 11.0]:
		_fixture(root, "ProduceIsland", Vector3(-16.05, FLOOR, z), 90.0)
		report["placed"] += 1
	for z in [7.6, 11.0]:                                             # the chest freezers: the FROZEN plate faces the aisle (+x)
		_place(root, "MKT_ChestFreezer.glb", Vector3(15.0, FLOOR, z), 90.0)
		report["placed"] += 1
	for i in 4:                                                       # the checkouts: lanes 1-4, the cashier's side to -x, the bags at the exit end
		_fixture(root, "Checkout_%d" % (i + 1), Vector3(-12.5 + 3.0 * i, FLOOR, 5.0), 90.0)
		report["placed"] += 1
	return report


const SHEETS := "res://game/prototypes/shop_products/"
static var _fx := {}


## A fixture of shop_fixtures.glb (game/tools/blender/make_shop_fixtures.py): one mesh on the shared sheet; its lit parts glow, its glass is glass.
static func _fixture(parent: Node3D, what: String, pos: Vector3, yaw_deg: float) -> MeshInstance3D:
	if _fx.is_empty():
		var tex: Texture2D = load(SHEETS + "tex/_fixtures.png")
		var plain := StandardMaterial3D.new()
		plain.albedo_texture = tex
		plain.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		plain.roughness = 0.75
		var glow := plain.duplicate() as StandardMaterial3D
		glow.emission_enabled = true
		glow.emission_texture = tex
		glow.emission_energy_multiplier = 0.8
		var scene := (load(SHEETS + "shop_fixtures.glb") as PackedScene).instantiate()
		for n in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh := (n as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				var nm := String(mesh.surface_get_material(s).resource_name) if mesh.surface_get_material(s) else ""
				mesh.surface_set_material(s, _glass() if nm.contains("Glass") else glow if nm.contains("Glow") else plain)
			_fx[String(n.name)] = mesh
		scene.free()
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = _fx.get(what)
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	parent.add_child(mi, true)
	return mi


static func _glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.6, 0.8, 0.85, 0.16)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	g.roughness = 0.1
	return g


static func _place(parent: Node3D, file: String, pos: Vector3, yaw_deg: float) -> void:
	var ps := load(DIR + file) as PackedScene
	if ps == null:
		return
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	parent.add_child(n)
	for m in n.find_children("*", "MeshInstance3D", true, false):                 # the glass is glass
		var mesh := (m as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s)
			if mat != null and String(mat.resource_name).contains("Glass"):
				(m as MeshInstance3D).set_surface_override_material(s, _glass())
			elif mat is StandardMaterial3D:
				(mat as StandardMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST


static func _cut(mi: MeshInstance3D, market: Node3D, cuts := CUTS) -> int:
	var src := mi.mesh
	var out := ArrayMesh.new()
	var to_mkt: Transform3D = market.global_transform.affine_inverse() * mi.global_transform
	var removed := 0
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var mat := src.surface_get_material(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null or (idx as PackedInt32Array).is_empty():
			idx = PackedInt32Array(range(vs.size()))
		var keep := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var c: Vector3 = to_mkt * ((vs[idx[t]] + vs[idx[t + 1]] + vs[idx[t + 2]]) / 3.0)
			var inside := false
			for r in cuts:
				if c.x >= r[0] and c.x <= r[1] and c.y >= r[2] and c.y <= r[3] and c.z >= r[4] and c.z <= r[5]:
					inside = true
					break
			if inside:
				removed += 1
			else:
				keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
		if keep.is_empty():
			continue                                                  # nothing left of this material: an empty surface is not added, and its material would land on the surface before it (the white glowing shelves)
		arr[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	mi.mesh = out
	return removed


## The game shop's display case (review note #19: seen from the other side its games were flat strips): cut out, rebuilt with game boxes facing both ways.
const SHOP_CUTS := [
	[0.9, 2.7, -0.1, 1.15, 2.9, 3.7],             # the glass case
	[-5.35, -3.25, -0.1, 2.5, 7.8, 8.4],          # the console wall
	[4.8, 5.56, -0.1, 1.9, 2.1, 3.1],             # the demo station
	[-1.5, 0.75, 1.2, 2.45, 8.25, 8.4],           # the two poster boards
	[5.42, 5.6, 1.3, 2.5, 4.2, 6.4],
	[1.5, 4.1, -0.1, 1.6, 6.15, 7.05],            # the counter
	[5.0, 5.56, 0.57, 0.74, 3.55, 4.02],          # the game system on the television stand
]


static func apply_shop(shop: Node3D) -> Dictionary:
	var mi := shop.get_node_or_null("Furnishing/COM_GameShop_Furnishing/COM_GameShop_Furnishing_Mesh") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return {}
	var report := {"cut": _cut(mi, shop, SHOP_CUTS)}
	var root := Node3D.new()
	root.name = "RebuiltFixtures"
	shop.add_child(root)
	var case := _fixture(root, "GameCase", Vector3(1.8, FLOOR, 3.3), 0.0)
	_fixture(root, "ConsoleShelf", Vector3(-4.3, FLOOR, 8.105), 180.0)
	_fixture(root, "DemoStation", Vector3(5.19, FLOOR, 2.6), -90.0)
	_fixture(root, "Posters_A", Vector3(-0.4, 1.3, 8.33), 180.0)
	_fixture(root, "Posters_B", Vector3(5.53, 1.4, 5.3), -90.0)
	_fixture(root, "ShopCounter", Vector3(2.8, FLOOR, 6.6), 180.0)
	_fixture(root, "Console", Vector3(5.36, 0.59, 3.92), -90.0)
	# the games in the case are the shop's own: seven leaning on each sloped board
	var lib: Dictionary = StoreMerch._library()
	var games := lib.keys().filter(func(k): return String(k).begins_with("game_"))
	games.sort()
	for side in 2:
		var turn := Basis(Vector3.UP, PI * side)
		var up := Vector3(0, 0.14, -0.215).normalized()
		for i in 7:
			var g := MeshInstance3D.new()
			g.name = "CaseGame"
			g.mesh = lib[games[(i + side * 7) % games.size()]]
			g.transform = Transform3D(turn, Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), Vector3(-0.63 + i * 0.21, 0.452, 0.232))
			case.add_child(g, true)
	return report
