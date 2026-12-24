extends RefCounted
class_name VeilCarInsides
## THE VEIL - what is under a hood and under the steering wheel. The vehicle models have a bare tub there: it is cut out of the body and a real engine bay (or the knee panel, the pedals and the wires) is put in.
## Models: game/tools/blender/make_engine_bays.py -> game/props/car_parts/car_insides.glb, in the vehicles' own coordinates. Where a part is worked on (car_quest.gd) is told HERE, next to the tray or bracket that was made for it.
const GLB := "res://game/props/car_parts/car_insides.glb"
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
		var scene := (load(GLB) as PackedScene).instantiate()
		for n in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh := (n as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, mat)
			_made[String(n.name)] = mesh
		scene.free()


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
