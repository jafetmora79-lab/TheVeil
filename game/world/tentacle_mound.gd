extends Node3D
class_name VeilTentacleMound
## THE VEIL - the broken ground a street tentacle comes up through: cracks run out over the road, the road breaks into plates (its own asphalt) that tip up on their outer edges round a dark hole, and
## the dirt under them heaves up. Built in code, at street level; `grow(k)`: 0 = nothing yet, 0 .. 0.3 the cracks run out, up to 1 the plates stand open.

const SEG := 11
var road_mat: Material
var _rng := RandomNumberGenerator.new()
var _body: MeshInstance3D
var _slabs: Array[MeshInstance3D] = []
var _plates: Array = []                  ## [node, hinge direction, angle when open]
var _cracks: MeshInstance3D


## The street's own surface material under `at` (the road mesh the ray hits), or null.
static func road_material(space: PhysicsDirectSpaceState3D, at: Vector3) -> Material:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at - Vector3.UP * 1.0, 1))
	if hit.is_empty():
		return null
	var n: Node = hit["collider"]
	for i in 3:
		if n == null:
			break
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			return (n as MeshInstance3D).get_active_material(0)
		for c in n.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).mesh:
				return (c as MeshInstance3D).get_active_material(0)
		n = n.get_parent()
	return null


static func make(parent: Node, at: Vector3, seed_value: int, grown := 1.0) -> VeilTentacleMound:
	var m := VeilTentacleMound.new()
	m.name = "TentacleMound"
	m._rng.seed = seed_value
	parent.add_child(m)
	m.global_position = at
	m.road_mat = road_material(m.get_world_3d().direct_space_state, at)
	m._build()
	m.grow(grown)
	return m


func _build() -> void:
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.17, 0.13, 0.1)
	dirt.roughness = 1.0
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0.02, 0.018, 0.016)
	hole.roughness = 1.0
	var asphalt: Material = road_mat
	if asphalt == null:
		var a := StandardMaterial3D.new()
		a.albedo_color = Color(0.2, 0.2, 0.21)
		a.roughness = 1.0
		asphalt = a
	# rings: hole edge (below street), crest (jagged, raised), outer (flush with the street)
	var r_hole := 0.34
	var r_crest := 0.66
	var r_out := 1.3
	var inner: Array[Vector3] = []
	var crest: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for i in SEG:
		var a := TAU * i / SEG + _rng.randf_range(-0.12, 0.12)
		var d := Vector3(cos(a), 0, sin(a))
		inner.append(d * r_hole * _rng.randf_range(0.9, 1.1) + Vector3(0, -0.06, 0))
		crest.append(d * r_crest * _rng.randf_range(0.85, 1.15) + Vector3(0, _rng.randf_range(0.16, 0.34), 0))
		outer.append(d * r_out * _rng.randf_range(0.85, 1.15) + Vector3(0, 0.01, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(dirt)
	for i in SEG:
		var j := (i + 1) % SEG
		_quad(st, inner[i], inner[j], crest[j], crest[i])      # the inner slope, down into the hole
		_quad(st, crest[i], crest[j], outer[j], outer[i])      # the outer slope, down to the street
	st.generate_normals()
	var mesh := st.commit()
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	st2.set_material(hole)
	var c := Vector3(0, -0.12, 0)
	for i in SEG:
		var j := (i + 1) % SEG
		_tri(st2, c, inner[j], inner[i])
	st2.generate_normals()
	st2.commit(mesh)
	_body = MeshInstance3D.new()
	_body.name = "Mound"
	_body.mesh = mesh
	add_child(_body)
	_build_plates(asphalt)
	_build_cracks()
	# loose pieces of it on the rim
	for i in 5:
		var a := TAU * i / 5.0 + _rng.randf_range(-0.4, 0.4)
		var d := Vector3(cos(a), 0, sin(a))
		var s := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(_rng.randf_range(0.12, 0.26), 0.07, _rng.randf_range(0.1, 0.22))
		s.mesh = bm
		s.material_override = asphalt
		add_child(s)
		s.position = d * _rng.randf_range(1.2, 1.6) + Vector3(0, 0.05, 0)
		s.basis = Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), _rng.randf_range(-0.3, 0.4))
		s.set_meta("rest", s.transform)
		_slabs.append(s)


## The road itself, broken like a pie: each piece is hinged on its outer edge.
func _build_plates(asphalt: Material) -> void:
	var n := 8
	var cut: Array[float] = []
	for i in n:
		cut.append(TAU * i / n + _rng.randf_range(-0.16, 0.16))
	for i in n:
		var a0 := cut[i] + 0.025
		var a1 := cut[(i + 1) % n] + (TAU if i == n - 1 else 0.0) - 0.025
		var r1 := 1.24 * _rng.randf_range(0.92, 1.12)
		var r0 := _rng.randf_range(0.16, 0.34)
		var mid := (a0 + a1) * 0.5
		var out := Vector3(cos(mid), 0, sin(mid))
		var hinge := out * r1 * cos((a1 - a0) * 0.5)
		var top: Array[Vector3] = [Vector3(cos(a0), 0, sin(a0)) * r0, Vector3(cos(a0), 0, sin(a0)) * r1, out * r1 * _rng.randf_range(1.0, 1.1), Vector3(cos(a1), 0, sin(a1)) * r1,
			Vector3(cos(a1), 0, sin(a1)) * r0 * _rng.randf_range(0.8, 1.5)]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(asphalt)
		var low := Vector3(0, -0.1, 0)
		for k in range(1, top.size() - 1):
			_face(st, top[0] - hinge, top[k] - hinge, top[k + 1] - hinge, Vector3.UP)
			_face(st, top[0] - hinge + low, top[k] - hinge + low, top[k + 1] - hinge + low, Vector3.DOWN)
		var c := Vector3.ZERO
		for v in top:
			c += v / top.size()
		for k in top.size():
			var p := top[k] - hinge
			var q := top[(k + 1) % top.size()] - hinge
			var side := ((top[k] + top[(k + 1) % top.size()]) * 0.5 - c) * Vector3(1, 0, 1)
			_face(st, p, q, q + low, side)
			_face(st, p, q + low, p + low, side)
		st.generate_normals()
		var m := MeshInstance3D.new()
		m.name = "Plate_%d" % i
		m.mesh = st.commit()
		add_child(m)
		m.position = hinge
		_plates.append([m, out, _rng.randf_range(0.5, 0.95)])


## Thin dark lines that run out from the middle, bent, over the road round it.
func _build_cracks() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.025, 0.022, 0.02)
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(dark)
	for i in 9:
		var a := TAU * i / 9.0 + _rng.randf_range(-0.25, 0.25)
		var p := Vector3(cos(a), 0, sin(a)) * 0.2
		var w := _rng.randf_range(0.035, 0.06)
		var steps := _rng.randi_range(4, 6)
		for k in steps:
			a += _rng.randf_range(-0.45, 0.45)
			var q := p + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.3, 0.5)
			var s := Vector3(-sin(a), 0, cos(a))
			var w2 := w * (0.75 if k < steps - 1 else 0.05)
			_face(st, p - s * w, q - s * w2, q + s * w2, Vector3.UP)
			_face(st, p - s * w, q + s * w2, p + s * w, Vector3.UP)
			p = q
			w = w2
	st.generate_normals()
	_cracks = MeshInstance3D.new()
	_cracks.name = "Cracks"
	_cracks.mesh = st.commit()
	add_child(_cracks)
	_cracks.position.y = 0.012


## One triangle that faces `n` (Godot draws the side from which it runs clockwise).
func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_uv(Vector2(v.x + v.y, v.z + v.y) * 0.5)
		st.add_vertex(v)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# wound so the face is drawn from above (it was the wrong way round until 2026-12-24: the dirt and the hole were never seen)
	var n := (b - a).cross(c - a)
	if n.y > 0.0:
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_uv(Vector2(v.x, v.z))
		st.add_vertex(v)


func grow(k: float) -> void:
	k = clampf(k, 0.0, 1.1)
	visible = k > 0.002
	if _body:
		var b := smoothstep(0.15, 0.9, k)
		_body.scale = Vector3(lerpf(0.55, 1.0, b), maxf(b, 0.02), lerpf(0.55, 1.0, b))
		_body.visible = b > 0.01
	if _cracks:
		_cracks.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.3, k), 0.02)
	var open := maxf(0.0, (k - 0.12) / 0.88)
	for q in _plates:
		var m: MeshInstance3D = q[0]
		m.visible = open > 0.0
		m.position.y = 0.02 + 0.1 * open
		m.basis = Basis((q[1] as Vector3).cross(Vector3.UP), -float(q[2]) * open)        # its inner edge comes up
	for s in _slabs:
		var r: Transform3D = s.get_meta("rest")
		s.visible = open > 0.3
		s.transform = Transform3D(r.basis.scaled(Vector3.ONE * clampf(open, 0.3, 1.0)), Vector3(r.origin.x * lerpf(0.7, 1.0, open), r.origin.y, r.origin.z * lerpf(0.7, 1.0, open)))
