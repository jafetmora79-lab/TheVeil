extends RefCounted
## The pavement of Main Street goes right up to the shops (the owner, 2026-12-26: "there is grass then is gone"): a strip of lawn 0.6 m wide lay between the sidewalk and the shops' own step all along the street,
## and more of it between one shop and the next, 5 cm lower than the stones beside it. Slabs of the sidewalk's own concrete, joints in step with it, at its height; people walk on them.
## No blade of grass stands there: the same places are black in game/tools/ground_open.png (build_ground_mask.gd sees them by itself).
const TOP := 0.1495                    ## the sidewalk is at 0.15: half a millimetre under it, so that the two never flicker where they touch
const DEEP := 0.4
const RECTS := [                       ## x0, z0, x1, z1
	[6.0, 6.0, 57.0, 6.62], [6.0, 6.62, 7.92, 19.0], [20.08, 6.62, 21.42, 19.0], [33.58, 6.62, 35.42, 19.0], [54.58, 6.62, 57.0, 19.0],        # the game shop, Mabel's, Hobb's
	[-56.0, 6.0, -6.0, 6.62], [-7.92, 6.62, -6.0, 18.0], [-31.92, 6.62, -30.08, 18.0], [-56.0, 6.62, -54.08, 18.0],                                                      # the pharmacy and the empty shop beside it
	[68.0, 6.0, 93.0, 6.62], [68.0, 6.62, 69.92, 19.0], [91.08, 6.62, 93.0, 19.0],                                                            # the empty shop further out
	[-31.0, -6.62, -29.0, -6.0], [8.5, -46.0, 12.9, -45.18],                                                                                   # the archive's walk, the supermarket's back step
]


static func lay(world: Node3D) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	body.name = "Paving"
	body.collision_layer = 1
	for r in RECTS:
		var a := Vector3(r[0], TOP, r[1])
		var b := Vector3(r[2], TOP, r[3])
		_face(st, [a, Vector3(b.x, TOP, a.z), b, Vector3(a.x, TOP, b.z)], Vector3.UP)
		var d := Vector3.DOWN * DEEP
		_face(st, [Vector3(a.x, TOP, b.z), b, b + d, Vector3(a.x, TOP, b.z) + d], Vector3.BACK)
		_face(st, [b, Vector3(b.x, TOP, a.z), Vector3(b.x, TOP, a.z) + d, b + d], Vector3.RIGHT)
		_face(st, [a, Vector3(a.x, TOP, b.z), Vector3(a.x, TOP, b.z) + d, a + d], Vector3.LEFT)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(b.x - a.x, DEEP, b.z - a.z)
		cs.shape = box
		cs.position = (a + b) * 0.5 + Vector3.DOWN * DEEP * 0.5
		body.add_child(cs)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Slabs"
	mi.mesh = st.commit()
	mi.material_override = load("res://THE_VEIL_ASSETS_V2/Materials_Godot/Roads/M_Road_SidewalkConcrete.tres")
	body.add_child(mi)
	world.add_child(body)
	body.global_transform = Transform3D.IDENTITY
	# further out Main Street's pavement was made of another stone, with a hard seam across it: the same one all the way
	var stone: Material = mi.material_override
	for n in world.find_children("RD_Street_Commercial_10m_Mesh", "MeshInstance3D", true, false):
		var road := n as MeshInstance3D
		for s in road.mesh.get_surface_count():
			var m := road.mesh.surface_get_material(s)
			if m and String(m.resource_name).contains("StorefrontConcrete"):
				road.set_surface_override_material(s, stone)
	return body


static func _face(st: SurfaceTool, q: Array, n: Vector3) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = q[i]
		st.set_normal(n)
		st.set_uv(Vector2(p.x, p.z) if n.y > 0.5 else Vector2(p.x + p.z, -p.y))        # one metre of stone is one tile, as on the sidewalk
		st.add_vertex(p)
