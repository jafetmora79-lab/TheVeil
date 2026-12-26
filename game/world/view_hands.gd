extends RefCounted
class_name VeilViewHands
## THE VEIL - the protagonist's hands in first person. Modelled hands (game/prototypes/hands/hands.glb, made by
## game/tools/blender/make_hands.py), one for each thing that is held, its fingers closed on exactly that model:
##   gun_right + gun_support (the handgun), torch (the flashlight), bottle, bar, pack, can (what is drunk, eaten, taken),
##   shove (flat against what is pushed off, its middle at the origin, the player towards +z: mimic_hound.gd; the left one is the right one mirrored).
## Each stands in the space of what it holds, so it is simply added to that model and moves with it. The support hand
## sits on its own node so a reload can take it down to the magazine and back.

const MODEL := "res://game/prototypes/hands/hands.glb"
const SHEET := "res://game/prototypes/hands/hands_tex.png"
const SIZE := {"bottle": 0.20, "bar": 0.13, "pack": 0.11, "can": 0.115}      ## longest side of the thing in the hand: the same as in make_hands.py

static var _mat: StandardMaterial3D

var root: Node3D
var support: Node3D


## The inventory models carry a collision body (INV_*_Col) for pickups lying in the world. A model held in the hand is a
## child of the player's camera, so that body would shove the player's own capsule (the "super pushback" through walls):
## every first-person model has its physics bodies removed.
static func strip_physics(root_node: Node) -> void:
	for c in root_node.find_children("*", "CollisionObject3D", true, false):
		c.get_parent().remove_child(c)
		c.free()


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(SHEET)
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_mat.roughness = 1.0
		_mat.metallic_specular = 0.0
		_mat.emission_enabled = true                      # a little self-light, so a hand still reads as one in the dim streets
		_mat.emission_texture = _mat.albedo_texture
		_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_mat.emission = Color(1, 1, 1)
		_mat.emission_energy_multiplier = 0.16
	return _mat


## The hand called `which`, as a child of `parent`.
static func add(parent: Node3D, which: String) -> Node3D:
	var all := (load(MODEL) as PackedScene).instantiate()
	var src := all.find_child(which, true, false) as MeshInstance3D
	var n := MeshInstance3D.new()
	n.name = "Hand_" + which
	if src:
		n.mesh = src.mesh
		n.material_override = material()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	all.free()
	return n


func build(gun: Node3D) -> void:
	root = Node3D.new()
	root.name = "Hands"
	gun.add_child(root)
	add(root, "gun_right")
	support = Node3D.new()
	support.name = "SupportHand"
	root.add_child(support)
	add(support, "gun_support")


## The right hand closed round the flashlight (INV_Flashlight's own space).
func build_cylinder_grip(parent: Node3D) -> void:
	add(parent, "torch")


## Which hand holds an inventory model, and how the model lies in it ("" = no hand made for it).
static func grip_of(model_path: String) -> String:
	for k in {"WaterBottle": 1, "EnergySnack": 1, "Painkiller": 1, "CannedFood": 1}:
		if k in model_path:
			return {"WaterBottle": "bottle", "EnergySnack": "bar", "Painkiller": "pack", "CannedFood": "can"}[k]
	return ""


## Take the support hand off the grip (reload): `drop` 0..1 moves it down and back to the magazine base.
func set_support(drop: float, spread := 0.0) -> void:
	if support:
		support.position = Vector3(-0.012 * spread, -0.07 * drop, 0.03 * drop)
		support.rotation = Vector3(0.0, 0.0, 0.0)
