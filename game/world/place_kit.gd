class_name VeilPlaces
extends RefCounted
## The places of Chapters 13 - 16 (game/prototypes/places/*.glb, made by game/tools/blender/make_places.py): puts one in the world, gives its faces the game's own textures (by material name, mapped in the
## world, so walls meet without a seam), adds the boxes that are solid (solids.json) and hands back its node. Moving parts are nodes with their own origin: find_child("Lever") and turn it.
const DIR := "res://game/prototypes/places/"
const T := "res://THE_VEIL_ASSETS_V2/01_Textures/"
## name: [texture, tint, repeats a metre, roughness, metal]
const LOOK := {
	"cream": ["Interiors/T_Int_PlasterDamaged.png", Color(0.84, 0.8, 0.66), 0.4, 0.95, 0.0], "green": ["Interiors/T_Int_PlasterDamaged.png", Color(0.38, 0.5, 0.42), 0.4, 0.75, 0.0],
	"trim": ["Architecture/T_Arch_TrimPainted.png", Color(0.24, 0.26, 0.24), 0.8, 0.8, 0.0], "conc": ["Architecture/T_Arch_ConcreteFoundation.png", Color(0.92, 0.92, 0.9), 0.4, 0.95, 0.0],
	"conc_dark": ["Architecture/T_Arch_ConcreteFoundation.png", Color(0.56, 0.56, 0.54), 0.5, 0.95, 0.0], "damp": ["Horror/T_Hor_DampWall.png", Color(0.95, 0.97, 0.95), 0.35, 0.85, 0.0],
	"lino": ["Interiors/T_Int_Linoleum.png", Color(0.7, 0.7, 0.64), 0.6, 0.8, 0.0], "ceil": ["Commercial/T_Com_CeilingTiles.png", Color(0.72, 0.7, 0.62), 0.5, 1.0, 0.0],
	"steel": ["Commercial/T_Com_MetalDoorPainted.png", Color(0.66, 0.7, 0.68), 0.9, 0.6, 0.2], "steel_dark": ["Furniture/T_Furn_MetalBrushed.png", Color(0.3, 0.31, 0.32), 1.0, 0.6, 0.3],
	"galv": ["Furniture/T_Furn_MetalBrushed.png", Color(0.62, 0.64, 0.64), 1.0, 0.55, 0.3], "rust": ["Furniture/T_Furn_MetalRusted.png", Color(0.72, 0.6, 0.52), 0.9, 0.9, 0.1],
	"stone": ["Commercial/T_Com_StorageConcrete.png", Color(0.7, 0.65, 0.57), 0.5, 1.0, 0.0], "stone_dark": ["Commercial/T_Com_StorageConcrete.png", Color(0.44, 0.41, 0.37), 0.5, 1.0, 0.0],
	"flag": ["Commercial/T_Com_StorageConcrete.png", Color(0.54, 0.51, 0.46), 0.45, 1.0, 0.0], "joint": ["", Color(0.07, 0.062, 0.055), 1.0, 1.0, 0.0],
	"brick": ["Architecture/T_Arch_BrickWeatheredBrown.png", Color(0.85, 0.8, 0.76), 0.55, 0.95, 0.0], "wood": ["Interiors/T_Int_FloorboardsOld.png", Color(0.8, 0.72, 0.6), 0.9, 0.9, 0.0],
	"wood_dark": ["Furniture/T_Furn_WoodDark.png", Color(0.75, 0.68, 0.6), 0.9, 0.9, 0.0], "black": ["Furniture/T_Furn_Rubber.png", Color(0.22, 0.22, 0.22), 1.0, 0.8, 0.0],
	"yellow": ["Architecture/T_Arch_TrimPainted.png", Color(0.82, 0.62, 0.16), 0.9, 0.7, 0.0], "red": ["Architecture/T_Arch_TrimPainted.png", Color(0.62, 0.13, 0.1), 0.9, 0.65, 0.0],
	"white": ["Architecture/T_Arch_TrimPainted.png", Color(0.82, 0.82, 0.76), 0.9, 0.7, 0.0], "paper": ["", Color(0.72, 0.67, 0.53), 1.0, 1.0, 0.0],
	"cardboard": ["Furniture/T_Furn_Cardboard.png", Color(0.85, 0.8, 0.72), 1.2, 1.0, 0.0], "cloth": ["Furniture/T_Furn_Denim.png", Color(0.42, 0.44, 0.36), 1.2, 1.0, 0.0],
	"tin": ["Furniture/T_Furn_MetalRusted.png", Color(0.62, 0.62, 0.6), 0.5, 0.8, 0.2], "tile_roof": ["Architecture/T_Arch_RoofTilesWeathered.png", Color(0.7, 0.7, 0.7), 0.5, 1.0, 0.0],
	"void": ["", Color(0.012, 0.012, 0.014), 1.0, 1.0, 0.0], "brass": ["Furniture/T_Furn_MetalBrushed.png", Color(0.72, 0.55, 0.26), 1.2, 0.45, 0.4], "bone": ["", Color(0.62, 0.52, 0.42), 1.0, 0.5, 0.0],
	"shell": ["", Color(0.3, 0.28, 0.25), 1.0, 1.0, 0.0], "blood": ["", Color(0.13, 0.03, 0.022), 1.0, 0.55, 0.0],
	"canvas": ["Furniture/T_Furn_Denim.png", Color(0.6, 0.56, 0.4), 1.6, 1.0, 0.0],
	"log": ["Interiors/T_Int_FloorboardsOld.png", Color(0.52, 0.43, 0.34), 0.7, 1.0, 0.0]}
## the faces that shine: [colour, strength when lit]. "lamp_pw" the station's own power, "lamp_lo" its tunnels, "lamp_em" its emergency lamp, "line_*" the channels in the floor of the great chamber
const LIGHT := {"lamp_pw": [Color(1.0, 0.94, 0.8), 2.2], "lamp_lo": [Color(0.86, 0.92, 1.0), 2.0], "lamp_em": [Color(1.0, 0.22, 0.12), 1.8], "lamp_on": [Color(1.0, 0.88, 0.66), 2.0],
	"lamp_cold": [Color(0.55, 0.66, 0.85), 1.0], "line_a": [Color(0.4, 0.8, 1.0), 2.2], "line_b": [Color(0.4, 0.8, 1.0), 2.2], "line_c": [Color(0.4, 0.8, 1.0), 2.6]}
static var _cache := {}
static var _solids := {}


static func _look(name: String, fixed: bool) -> StandardMaterial3D:
	var key := name + ("" if fixed else "~")
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if name == "sheet":
		var lang := VeilLoc.language()
		var p := DIR + "sheet_%s.png" % lang
		m.albedo_texture = load(p if ResourceLoader.exists(p) else DIR + "sheet_en.png")
		m.roughness = 0.85
	elif name == "glass":
		m.vertex_color_use_as_albedo = false
		m.albedo_color = Color(0.45, 0.52, 0.52, 0.28)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.25
	else:
		var k: Array = LOOK.get(name, LOOK["conc"])
		m.albedo_color = k[1]
		m.roughness = k[3]
		m.metallic = k[4]
		if k[0] != "":
			m.albedo_texture = load(T + String(k[0]))
			m.uv1_triplanar = true
			m.uv1_world_triplanar = fixed
			m.uv1_scale = Vector3.ONE * float(k[2])
		if name == "void":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = m
	return m


static func _lamp(name: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = name
	m.albedo_color = Color(0.16, 0.17, 0.18) if name.begins_with("line") else Color(0.5, 0.5, 0.47)
	m.emission_enabled = true
	m.emission = LIGHT[name][0]
	m.emission_energy_multiplier = 0.0
	return m


## Puts a place in the world under `parent` (its frame at `xf`) and returns its node. `moving` : it is a thing that is moved as a whole (its texture goes with it).
static func put(parent: Node3D, name: String, xf: Transform3D, moving := false) -> Node3D:
	var root := (load(DIR + name + ".glb") as PackedScene).instantiate() as Node3D
	root.name = "Place_" + name
	parent.add_child(root)
	root.global_transform = xf
	var lamps := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var fixed: bool = not moving and mi.transform.is_equal_approx(Transform3D.IDENTITY)
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var mn := sm.resource_name if sm else "conc"
			if LIGHT.has(mn):
				if not lamps.has(mn):
					lamps[mn] = _lamp(mn)
				mi.set_surface_override_material(i, lamps[mn])
			else:
				mi.set_surface_override_material(i, _look(mn, fixed))
	root.set_meta("lamps", lamps)
	light(root, "lamp_on", true)
	light(root, "lamp_cold", true)
	if _solids.is_empty():
		_solids = JSON.parse_string(FileAccess.get_file_as_string(DIR + "solids.json"))
	var boxes: Array = _solids.get(name, [])
	if not boxes.is_empty():
		var body := StaticBody3D.new()
		body.name = "Solids"
		root.add_child(body)
		for b in boxes:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(b[3], b[4], b[5])
			cs.shape = sh
			cs.position = Vector3(b[0], b[1], b[2])
			body.add_child(cs)
	return root


## Turns one kind of lamp of a place on or off (or to part of its strength).
static func light(place: Node3D, kind: String, on: Variant) -> void:
	var m: StandardMaterial3D = place.get_meta("lamps", {}).get(kind) if place else null
	if m:
		m.emission_energy_multiplier = float(LIGHT[kind][1]) * (float(on) if on is float else (1.0 if on else 0.0))


static func part(place: Node3D, name: String) -> Node3D:
	return place.find_child(name, true, false) as Node3D if place else null


static func show_part(place: Node3D, name: String, on: bool) -> void:
	var n := part(place, name)
	if n:
		n.visible = on


## Swings a hinged part about its upright axis to `deg` from how it was made (0 secs: at once).
static func swing(place: Node3D, name: String, deg: float, secs := 0.0) -> void:
	var n := part(place, name)
	if n == null:
		return
	if not n.has_meta("yaw0"):
		n.set_meta("yaw0", n.rotation.y)
	var to: float = float(n.get_meta("yaw0")) + deg_to_rad(deg)
	if secs <= 0.0:
		n.rotation.y = to
	else:
		n.create_tween().tween_property(n, "rotation:y", to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The boxes the chapters stand on stay as they are for walking and for everything that asks where a wall is; they are no longer drawn where a place is.
static func undraw(b: Node) -> Node:
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	return b
