extends RefCounted
## THE VEIL - the supermarket's back office, made one good-sized room: the wall between it and the little washroom next door is out, the washroom's tiles are painted wall and lino like the
## rest, and there is somewhere to sleep: a couch (the player), a two-seater (Eddie), an armchair (Marcus). The shop is the pack's own model: its triangles are taken out / re-dressed here
## (the washroom's basin and toilet: market_fixes.gd CUTS). Everything is in shop space. The night's blankets: phase4.gd.

const FURN := "res://THE_VEIL_ASSETS_V2/03_Residential/Furniture/"
const FLOOR := 0.04
const WALL := [-17.075, -16.925, -0.1, 2.72, 14.1, 17.7]          ## the partition
const SIGN := [-14.436, -14.424, 2.2, 2.45, 15.7, 16.3]           ## the washroom's sign on its other door
const ROOM := AABB(Vector3(-17.02, -0.1, 14.2), Vector3(2.55, 2.9, 3.42))
## piece: [model, centre on the floor, yaw]. The seats look into the room.
const PIECES := {"Couch": ["RES_Sofa_Plaid", Vector3(-15.6, FLOOR, 17.02), PI], "TwoSeater": ["RES_Sofa_Loveseat_Leather", Vector3(-15.75, FLOOR, 14.74), 0.0],
	"Armchair": ["RES_Armchair_Recliner", Vector3(-17.2, FLOOR, 16.98), PI], "Rug": ["RES_Rug_Rect", Vector3(-16.6, FLOOR + 0.004, 15.85), 0.0]}


static func open_up(market: Node3D) -> Dictionary:
	var rep := {"walls": 0, "panels": 0, "solid": 0, "pieces": 0}
	var mi := market.get_node_or_null("Building/COM_Supermarket").find_child("COM_Supermarket_Interior*", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return rep
	var fixes = load("res://game/world/market_fixes.gd")
	rep["panels"] = _redress(mi, market)
	rep["walls"] = fixes._cut(mi, market, [WALL, SIGN])
	var cs := market.get_node_or_null("Building/COM_Supermarket/COM_Supermarket_Col/CollisionShape3D") as CollisionShape3D
	rep["solid"] = fixes.drop_solid(cs, market, [[WALL[0], WALL[1], -0.1, 2.8, 14.1, 17.7]])
	var room := Node3D.new()
	room.name = "Office"
	market.add_child(room)
	for nm in PIECES:
		var p: Array = PIECES[nm]
		var n := (load(FURN + String(p[0]) + ".glb") as PackedScene).instantiate() as Node3D
		n.name = nm
		room.add_child(n)
		n.position = p[1]
		n.rotation.y = p[2]
		rep["pieces"] += 1
	rep["calendar"] = _calendar(market, room)
	return rep


## The wall calendar hung on the wall that is gone (it stayed in the air): taken out of the furnishing model and hung on the back wall, over the armchair.
static func _calendar(market: Node3D, room: Node3D) -> int:
	var mi := market.get_node_or_null("Furnishing/COM_Supermarket_Furnishing/COM_Supermarket_Furnishing_Mesh") as MeshInstance3D
	if mi == null:
		return 0
	var at := AABB(Vector3(-17.12, 1.25, 15.78), Vector3(0.1, 0.6, 0.44))
	var to: Transform3D = market.global_transform.affine_inverse() * mi.global_transform
	var mid := Vector3(-17.068, 1.54, 16.0)
	var turn := Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-17.2, 1.62, 17.49)) * Transform3D(Basis(), -mid)
	var mesh := ArrayMesh.new()
	var n := 0
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var here := 0
		for t in range(0, ix.size() - 2, 3):
			if not at.has_point(to * ((vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0)):
				continue
			for k in 3:
				st.set_normal(turn.basis * (to.basis * (arr[Mesh.ARRAY_NORMAL][ix[t + k]] as Vector3)).normalized())
				st.set_uv(arr[Mesh.ARRAY_TEX_UV][ix[t + k]])
				st.add_vertex(turn * (to * vs[ix[t + k]]))
			here += 1
		if here > 0:
			st.set_material(mi.mesh.surface_get_material(s))
			st.commit(mesh)
			n += here
	if n == 0:
		return 0
	var out := MeshInstance3D.new()
	out.name = "Calendar"
	out.mesh = mesh
	room.add_child(out)
	load("res://game/world/market_fixes.gd")._cut(mi, market, [[at.position.x, at.end.x, at.position.y, at.end.y, at.position.z, at.end.z]])
	return n


## The washroom's tiled walls and floor in the office's own paint and lino: each panel takes the material of the office surface that faces the same way, and carries its pattern on.
static func _redress(mi: MeshInstance3D, market: Node3D) -> int:
	var to: Transform3D = market.global_transform.affine_inverse() * mi.global_transform
	var ref := {}                                                     # facing -> [material, a triangle of the office: 3 points, 3 uvs]
	var tiles := []                                                   # the washroom's own triangles: [points, normal]
	for s in mi.mesh.get_surface_count():
		var mat := mi.mesh.surface_get_material(s)
		var what := String(mat.resource_name) if mat else ""
		if not (what.contains("Drywall") or what.contains("Linoleum") or what.contains("TilesBathroom")):
			continue
		var arr := mi.mesh.surface_get_arrays(s)
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size() - 2, 3):
			var p := [to * arr[Mesh.ARRAY_VERTEX][ix[t]], to * arr[Mesh.ARRAY_VERTEX][ix[t + 1]], to * arr[Mesh.ARRAY_VERTEX][ix[t + 2]]]
			var n: Vector3 = (to.basis * (arr[Mesh.ARRAY_NORMAL][ix[t]] as Vector3)).normalized().round()
			var c: Vector3 = (p[0] + p[1] + p[2]) / 3.0
			if what.contains("TilesBathroom"):
				if ROOM.has_point(c) and not (c.x < WALL[1] and n.x > 0.5):
					tiles.append([p, n])
			elif c.z > 14.2 and c.x < -17.0 and not ref.has(n):
				ref[n] = [mat, p, [arr[Mesh.ARRAY_TEX_UV][ix[t]], arr[Mesh.ARRAY_TEX_UV][ix[t + 1]], arr[Mesh.ARRAY_TEX_UV][ix[t + 2]]]]
	var tools := {}
	var done := 0
	for q in tiles:
		if not ref.has(q[1]):
			continue
		var r: Array = ref[q[1]]
		if not tools.has(r[0]):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_material(r[0])
			tools[r[0]] = st
		for v in q[0]:
			tools[r[0]].set_normal(q[1])
			tools[r[0]].set_uv(_uv_at(v, r[1], r[2]))
			tools[r[0]].add_vertex(v)
		done += 1
	if done == 0:
		return 0
	var mesh := ArrayMesh.new()
	for m in tools:
		tools[m].generate_tangents()
		tools[m].commit(mesh)
	var out := MeshInstance3D.new()
	out.name = "OfficePanels"
	out.mesh = mesh
	market.add_child(out)
	load("res://game/world/market_fixes.gd")._cut(mi, market, [[-16.93, -14.555, 0.03, 2.73, 14.25, 17.51]], "TilesBathroom")
	return done


## The texture coordinate a point would have if the triangle's plane ran on to it (`p` need not be in the plane: its nearest point is used).
static func _uv_at(p: Vector3, tri: Array, uv: Array) -> Vector2:
	var a: Vector3 = tri[1] - tri[0]
	var b: Vector3 = tri[2] - tri[0]
	var w: Vector3 = p - tri[0]
	var aa := a.dot(a)
	var ab := a.dot(b)
	var bb := b.dot(b)
	var d := aa * bb - ab * ab
	var u := (w.dot(a) * bb - w.dot(b) * ab) / d
	var v := (w.dot(b) * aa - w.dot(a) * ab) / d
	return uv[0] + (uv[1] - uv[0]) * u + (uv[2] - uv[0]) * v


static func piece(market: Node3D, nm: String) -> Node3D:
	return market.get_node_or_null("Office/" + nm) as Node3D


## How high the seat of a piece is over the floor, in its middle, `forward` metres in front of its centre.
static func seat_height(n: Node3D, forward := 0.12) -> float:
	var best := 0.0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = n.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform
		var f := (m as MeshInstance3D).mesh.get_faces()
		for i in range(0, f.size(), 3):
			var h = Geometry3D.ray_intersects_triangle(Vector3(0.21, 2.0, forward), Vector3.DOWN, t * f[i], t * f[i + 1], t * f[i + 2])
			if h != null:
				best = maxf(best, (h as Vector3).y)
	return best
