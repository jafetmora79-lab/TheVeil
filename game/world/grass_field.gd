extends Node3D
## The grass of Greyhaven, standing: tufts of plain blades (no pictures, no alpha) in cells of CELL metres round the camera. Where they stand and how tall they are is
## painted (game/world/ground/grass.png, made by game/tools/make_ground_map.py): never on a floor, a road or a porch, thin under trees, high in the rough.
## A cell is laid out from its own number, so it is the same every time it comes back. Also paints the ground itself (`paint`).
const CELL := 12.0
const REACH := 32.0
const PER_M2 := 7.0
const X0 := -160.0
const Z0 := -160.0
const LEVEL := 0.1                  ## the filler ground (LOT_Y less world.gd GROUND_DROP)
const GREENS := [Color8(56, 90, 51), Color8(78, 114, 60), Color8(105, 138, 71), Color8(66, 100, 52)]
const STRAW := [Color8(163, 148, 89), Color8(136, 122, 69)]
static var force := false           ## tests: also without a screen
var cells := {}                     ## Vector2i -> MultiMeshInstance3D (or null: nothing grows there)
var mat: ShaderMaterial
var _tuft: ArrayMesh
var _map: Image
var _off := false


func _ready() -> void:
	_off = DisplayServer.get_name() == "headless" and not force
	if _off:
		set_process(false)
		return
	_map = (load("res://game/world/ground/grass.png") as Texture2D).get_image()
	if _map.is_compressed():
		_map.decompress()
	mat = ShaderMaterial.new()
	mat.shader = load("res://game/world/ground/grass.gdshader")
	mat.set_shader_parameter("reach", REACH)
	_tuft = _make_tuft()


## Seven blades, each two triangles: leaning out from the middle.
func _make_tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * rng.randf_range(0.011, 0.017)
		var root := out * rng.randf_range(0.02, 0.13)
		var h := rng.randf_range(0.6, 1.0)
		var mid := root + out * 0.035 + Vector3.UP * h * 0.55
		var tip := root + out * rng.randf_range(0.08, 0.16) + Vector3.UP * h
		for v in [[root - side, 0.0], [root + side, 0.0], [mid + side * 0.7, 0.55], [root - side, 0.0], [mid + side * 0.7, 0.55], [mid - side * 0.7, 0.55],
				[mid - side * 0.7, 0.55], [mid + side * 0.7, 0.55], [tip, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	return st.commit()


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	visible = p.y < 22.0 and p.y > -3.0
	if not visible:
		return
	var who = get_parent().get("player")
	mat.set_shader_parameter("walker", who.global_position if who is Node3D else Vector3(0, -100, 0))
	var c0 := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	var n := ceili(REACH / CELL)
	var best := Vector2i(99999, 0)
	var near := 1e9
	var missing := 0
	for x in range(c0.x - n, c0.x + n + 1):
		for z in range(c0.y - n, c0.y + n + 1):
			var k := Vector2i(x, z)
			var d := _dist(k, p)
			if d < REACH and not cells.has(k):
				missing += 1
				if d < near:
					near = d
					best = k
	if missing > 0:
		var t0 := Time.get_ticks_usec()
		_grow(best)
		# after a cut to somewhere else the rest follows quickly; walking and driving need one cell now and then
		if missing > 8 and Time.get_ticks_usec() - t0 < 2500:
			for k in _missing_near(c0, n, p):
				_grow(k)
				if Time.get_ticks_usec() - t0 > 4000:
					break
	for k in cells.keys():
		if _dist(k, p) > REACH + CELL * 1.5:
			if cells[k]:
				(cells[k] as Node).queue_free()
			cells.erase(k)


func _missing_near(c0: Vector2i, n: int, p: Vector3) -> Array:
	var out: Array = []
	for x in range(c0.x - n, c0.x + n + 1):
		for z in range(c0.y - n, c0.y + n + 1):
			var k := Vector2i(x, z)
			if not cells.has(k) and _dist(k, p) < REACH:
				out.append(k)
	out.sort_custom(func(a, b): return _dist(a, p) < _dist(b, p))
	return out


## from the camera to the nearest point of a cell
func _dist(k: Vector2i, p: Vector3) -> float:
	var dx := maxf(maxf(k.x * CELL - p.x, p.x - (k.x + 1) * CELL), 0.0)
	var dz := maxf(maxf(k.y * CELL - p.z, p.z - (k.y + 1) * CELL), 0.0)
	return sqrt(dx * dx + dz * dz)


func _grow(k: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var buf := PackedFloat32Array()
	var base := Vector3((k.x + 0.5) * CELL, LEVEL, (k.y + 0.5) * CELL)
	var n := 0
	for i in int(CELL * CELL * PER_M2):
		var x := rng.randf() * CELL
		var z := rng.randf() * CELL
		var mx := int(k.x * CELL + x - X0)
		var mz := int(k.y * CELL + z - Z0)
		if mx < 0 or mz < 0 or mx >= _map.get_width() or mz >= _map.get_height():
			continue
		var m := _map.get_pixel(mx, mz)
		if rng.randf() >= m.r:
			continue
		var tall := lerpf(rng.randf_range(0.05, 0.1), rng.randf_range(0.14, 0.42), m.g)
		var wide := lerpf(0.75, 1.5, m.g) * rng.randf_range(0.8, 1.2)
		var a := rng.randf() * TAU
		var c: Color = STRAW[rng.randi() % 2] if rng.randf() < lerpf(0.05, 0.16, m.g) else GREENS[rng.randi() % 4]
		var ca := cos(a) * wide
		var sa := sin(a) * wide
		buf.append_array([ca, 0.0, sa, x - CELL * 0.5, 0.0, tall, 0.0, 0.0, -sa, 0.0, ca, z - CELL * 0.5, c.r, c.g, c.b, 1.0])
		n += 1
	if n == 0:
		cells[k] = null
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tuft
	mm.instance_count = n
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = base
	mi.custom_aabb = AABB(Vector3(-CELL * 0.5 - 0.5, -0.1, -CELL * 0.5 - 0.5), Vector3(CELL + 1.0, 1.0, CELL + 1.0))
	add_child(mi)
	cells[k] = mi


## The ground under it all: every surface of the filler ground, and the grass strips that belong to the roads and pavements, get one painted material.
static func paint(world: Node) -> int:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://game/world/ground/ground_blend.gdshader")
	var g := "res://THE_VEIL_ASSETS_V2/01_Textures/Ground/T_Grnd_%s.png"
	for t in [["grass_tex", "GrassShort"], ["rough_tex", "GrassOvergrown"], ["dry_tex", "GrassDry"], ["leaf_tex", "LeavesFallen"], ["soil_tex", "Soil"]]:
		sm.set_shader_parameter(t[0], load(g % t[1]))
	sm.set_shader_parameter("control", load("res://game/world/ground/control.png"))
	sm.set_shader_parameter("noise", load("res://game/world/ground/noise.png"))
	var n := 0
	for mi in world.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		var all := String(mi.name).begins_with("TOWN_Ground")
		for i in mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_active_material(i)
			if m == null:
				continue
			var f := m.resource_path.get_file()
			if (all and (f.begins_with("M_Grnd_") or f == "M_Road_Gravel.tres")) or f in ["M_Grnd_GrassShort.tres", "M_Grnd_GrassOvergrown.tres"]:
				(mi as MeshInstance3D).set_surface_override_material(i, sm)
				n += 1
	return n
