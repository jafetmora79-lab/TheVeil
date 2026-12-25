extends RefCounted
class_name VeilCarInsides
## THE VEIL - what is under a hood and under the steering wheel. The vehicle models have a bare tub there: it is cut out of the body and a real engine bay (or the knee panel, the pedals and the wires) is put in.
## Models: game/tools/blender/make_engine_bays.py -> game/props/car_parts/car_insides.glb, in the vehicles' own coordinates. Where a part is worked on (car_quest.gd) is told HERE, next to the tray or bracket that was made for it.
const GLB := "res://game/props/car_parts/car_insides.glb"
const DASH_GLB := "res://game/props/car_parts/car_dash.glb"      ## make_car_dash.py: the sedan's dashboard, a knob and a button of its radio
const KEY_AT := Vector3(-0.135, 0.79, -0.379)              ## the lock of the ignition, in the dash to the right of the wheel
const VAN_BATTERY := Vector3(0.36, 0.74, -2.1)
const PICKUP_RELAY := Vector3(-0.45, 0.972, -1.75)        ## (a relay box hangs 0.1 down from its open face)
const SEDAN_BATTERY := Vector3(0.42, 0.502, -1.85)
const SEDAN_FUSES := Vector3(-0.42, 0.622, -1.72)
const SEDAN_RELAY := Vector3(-0.42, 0.702, -1.36)
const DASH_FUSES := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.9524, 0.3048), Vector3(0, -0.3048, 0.9524)), Vector3(-0.6, 0.512, -0.442))
## What goes out of the body: boxes in the vehicle's space (x0, x1, y0, y1, z0, z1), by the middle of each triangle.
const CUT := {
	"Bay_Van": [[-0.69, 0.69, 0.5, 0.995, -2.33, -1.9]],
	"Bay_Pickup": [[-0.62, 0.62, 0.5, 1.02, -2.47, -1.09]],
	"Bay_Sedan": [[-0.59, 0.59, 0.4, 0.705, -2.2, -0.85]],
	"Dash": [[-0.80, 0.80, 0.59, 1.02, -0.735, -0.30]],
}
static var _made := {}
static var _bodies := {}


## CarBattery.tscn with a body, clamps and cables one believes in (its nodes stay: they are what is worked on).
static func dress_battery(bat: Node3D) -> void:
	_load()
	for q in [["Case", "BatteryBody"], ["ClampPos", "BatteryClamp"], ["ClampNeg", "BatteryClamp"], ["CablePos", "CableRed"], ["CableNeg", "CableBlack"]]:
		(bat.get_node(q[0]) as MeshInstance3D).mesh = _made[q[1]]
	(bat.get_node("Case") as Node3D).position = Vector3.ZERO
	for n in ["Lid", "Handle"]:
		(bat.get_node(n) as Node3D).visible = false


static func _load() -> void:
	if _made.is_empty():
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://game/props/car_parts/tex/bay.png")
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		mat.roughness = 0.7
		for glb in [GLB, DASH_GLB]:
			var scene := (load(glb) as PackedScene).instantiate()
			for n in scene.find_children("*", "MeshInstance3D", true, false):
				var mesh := (n as MeshInstance3D).mesh
				for s in mesh.get_surface_count():
					mesh.surface_set_material(s, mat)
				_made[String(n.name)] = mesh
			scene.free()


## One part by itself.
static func part(what: String) -> MeshInstance3D:
	_load()
	var mi := MeshInstance3D.new()
	mi.mesh = _made[what]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 12.0
	return mi


static func _flat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func fit(vehicle: Node3D, what: String) -> MeshInstance3D:
	var had := vehicle.get_node_or_null(what) as MeshInstance3D
	if had != null:
		return had
	_load()
	var body := vehicle.find_child("Body", true, false) as MeshInstance3D
	if body != null and CUT.has(what):
		var key := "%s/%s" % [what, body.mesh.resource_path if body.mesh.resource_path != "" else str(body.mesh.get_rid())]
		if not _bodies.has(key):
			load("res://game/world/market_fixes.gd")._cut(body, vehicle, CUT[what])
			_bodies[key] = body.mesh
		body.mesh = _bodies[key]
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = _made[what]
	mi.visibility_range_end = 45.0
	vehicle.add_child(mi)
	return mi


## The ignition lock beside the wheel, the key and its fob in it.
static func key(car: Node3D) -> Node3D:
	var n := car.get_node_or_null("CQ_Key") as Node3D
	if n != null:
		return n
	n = Node3D.new()
	n.name = "CQ_Key"
	car.add_child(n)
	n.position = KEY_AT
	var steel := _flat(Color(0.6, 0.6, 0.62), 0.4)
	steel.metallic = 0.5
	for d in [[0.021, 0.05, Vector3(0, 0, -0.026), Color(0.05, 0.05, 0.055)], [0.013, 0.012, Vector3(0, 0, 0.002), Color(0.55, 0.55, 0.57)]]:
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0]
		c.height = d[1]
		c.radial_segments = 12
		c.material = _flat(d[3], 0.5)
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.rotation.x = PI * 0.5
		mi.position = d[2]
		n.add_child(mi)
	for b in [[Vector3(0.004, 0.012, 0.02), Vector3(0, 0, 0.016), steel], [Vector3(0.008, 0.034, 0.028), Vector3(0, 0, 0.038), _flat(Color(0.07, 0.07, 0.08))],
			[Vector3(0.006, 0.05, 0.022), Vector3(0, -0.045, 0.045), _flat(Color(0.5, 0.12, 0.08))]]:
		var bm := BoxMesh.new()
		bm.size = b[0]
		bm.material = b[2]
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = b[1]
		n.add_child(mi)
	return n
