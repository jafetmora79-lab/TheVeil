extends Node3D
## THE VEIL - the underground map spread on the mill house floor (Chapters 13 and 14): a real sheet of old paper (art: game/tools/blender/make_tunnel_map.py), creased where it was folded, its corners
## curling, held down by a tin and a lantern whose light falls on it. unfold() opens it out in front of the player instead of having it appear.
const SIZE := Vector2(1.18, 0.918)
const CAN := "res://THE_VEIL_ASSETS_V2/08_Inventory/Food_And_Supplies/INV_CannedFood.glb"
const LANTERN := "res://THE_VEIL_ASSETS_V2/08_Inventory/Food_And_Supplies/INV_EmergencyLantern.glb"
var sheet: MeshInstance3D
var lamp: OmniLight3D
var _weights: Array = []


func _ready() -> void:
	sheet = MeshInstance3D.new()
	sheet.name = "Sheet"
	sheet.mesh = _paper()
	var m := StandardMaterial3D.new()
	m.albedo_texture = VeilLoc.tex("tunnels")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR           # (torn edges)
	m.alpha_scissor_threshold = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.emission_enabled = true                                              # readable by lantern light
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.16
	sheet.material_override = m
	add_child(sheet)
	_weights = [_weight(CAN, Vector3(0.49, 0.0, -0.36), 0.4), _weight(LANTERN, Vector3(-0.66, 0.0, -0.36), -0.5)]
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.52)
	lamp.light_energy = 0.9
	lamp.omni_range = 2.6
	lamp.shadow_enabled = false
	add_child(lamp)
	lamp.position = Vector3(-0.55, 0.55, -0.25)


func _weight(path: String, at: Vector3, yaw: float) -> Node3D:
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	add_child(n)
	n.position = at + Vector3(0, 0.006, 0)
	n.rotation.y = yaw
	return n


## Folded in four one way and three the other: each panel lies a little proud between its creases; two corners lift.
static func _height(u: float, v: float) -> float:
	var h := 0.004
	h += 0.011 * absf(sin(u * 4.0 * PI)) * (0.6 + 0.4 * sin(v * 5.0 + 1.0))
	h += 0.008 * absf(sin(v * 3.0 * PI)) * (0.6 + 0.4 * sin(u * 7.0))
	var c1 := maxf(0.0, 1.0 - Vector2(1.0 - u, 1.0 - v).length() / 0.24)
	var c2 := maxf(0.0, 1.0 - Vector2(u, 1.0 - v).length() / 0.17)
	return h + 0.075 * c1 * c1 + 0.045 * c2 * c2


static func _paper() -> ArrayMesh:
	var nx := 40
	var ny := 30
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3((u - 0.5) * SIZE.x, _height(u, v), (v - 0.5) * SIZE.y))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## Opened out: the packet, one way, the other way; then the tin and the lantern are set down on it.
func unfold() -> void:
	sheet.scale = Vector3(0.25, 1.6, 0.34)
	lamp.light_energy = 0.25
	for w in _weights:
		if w:
			w.visible = false
	Sfx.play("pickup", global_position, -2.0, 0.5)
	var tw := create_tween()
	tw.tween_property(sheet, "scale", Vector3(1.0, 1.4, 0.34), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Sfx.play("pickup", global_position, -2.0, 0.7))
	tw.tween_property(sheet, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for w in _weights:
		if w == null:
			continue
		var y: float = w.position.y
		tw.tween_callback(func():
			w.position.y = y + 0.3
			w.visible = true)
		tw.tween_property(w, "position:y", y, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Sfx.play("door_close", global_position, -14.0, 1.8))
	tw.tween_property(lamp, "light_energy", 0.9, 0.3)
	if tw.is_running():
		await tw.finished
