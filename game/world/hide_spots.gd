extends Node
class_name VeilHideSpot
## A place to hide in one of the houses that can be searched: a wardrobe (open it, then get in) or the room under a bed. What happens then: game/world/hunt.gd. Put there by scavenge_house.gd::_furnish.
const AJAR := 0.26                   ## the doors stand this far open while somebody is in there: a slit to look out by
const WIDE := 0.6                    ## how far the head turns either way

var kind := ""
var piece: Node3D
var scav_house: Node3D
var doors: Array = []                ## Interactables of a wardrobe
var half := Vector2(0.5, 1.0)
var its: Array = []


static func add(house: Node3D, p_piece: Node3D, model: String) -> void:
	var h := VeilHideSpot.new()
	h.name = "Hide"
	h.piece = p_piece
	h.scav_house = house
	h.kind = "wardrobe" if model == "RES_Wardrobe" else "bed"
	h.half = Vector2(0.78 if model.contains("Double") else 0.53, 1.0)
	p_piece.add_child(h)


func _ready() -> void:
	add_to_group("veil_hide")
	if kind == "wardrobe":
		_area(Vector3(0, 0.95, 0.32), Vector3(0.96, 1.7, 0.05), "[E] Hide Inside")
	else:
		for s in [-1.0, 1.0]:
			_area(Vector3(s * half.x, 0.15, 0.1), Vector3(0.09, 0.3, 1.7), "[E] Hide Under the Bed")
		_area(Vector3(0, 0.15, 1.03), Vector3(half.x * 1.8, 0.3, 0.09), "[E] Hide Under the Bed")


func _area(at: Vector3, size: Vector3, text: String) -> void:
	var it := Interactable.new()
	it.kind = "custom"
	it.label = "Hide"
	it.prompt_text = text
	it.target = piece
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	it.add_child(cs)
	it.position = at
	piece.add_child.call_deferred(it)
	it.used.connect(func(_by):
		var hunt := VeilHunt.of(self)
		if hunt:
			hunt.hide_in(self))
	its.append(it)


func _process(_d: float) -> void:
	if kind != "wardrobe" or its.is_empty():
		return
	# only when a door is open, and not in front of something that lies in there to be taken
	var on := doors.any(func(d): return is_instance_valid(d) and d.is_open)
	if on:
		for it in get_tree().get_nodes_in_group("veil_pickup"):
			if not it.taken and it.collision_layer != 0 and it.container in doors:
				on = false
				break
	var want := 8 if on else 0
	if its[0].collision_layer != want:
		its[0].collision_layer = want


## The spot on the floor before it.
func front() -> Vector3:
	return piece.to_global(Vector3(0, 0, 0.95) if kind == "wardrobe" else Vector3(_side * (half.x + 0.45), 0, 0.1))


var _side := 1.0


## Where the eyes are in there, and which way they look (-z).
func eye(from: Vector3) -> Transform3D:
	if kind == "wardrobe":
		return Transform3D(Basis(Vector3.UP, piece.global_rotation.y + PI), piece.to_global(Vector3(0, 1.42, 0.2)))
	var l := piece.to_local(from)
	if absf(l.x) < half.x and l.z > 0.9:                       # from the foot of the bed
		return Transform3D(Basis(Vector3.UP, piece.global_rotation.y + PI), piece.to_global(Vector3(clampf(l.x, -half.x + 0.25, half.x - 0.25), 0.11, 0.72)))
	_side = signf(l.x) if l.x != 0.0 else 1.0
	return Transform3D(Basis(Vector3.UP, piece.global_rotation.y - PI * 0.5 * _side), piece.to_global(Vector3(_side * (half.x - 0.24), 0.11, clampf(l.z, -0.5, 0.7))))


## The doors: 0 shut, 1 wide open.
func open(k: float, secs: float) -> void:
	for d in doors:
		if not is_instance_valid(d):
			continue
		var t: Transform3D = Transform3D(d._base.basis * Basis(d.hinge_axis.normalized(), deg_to_rad(d.open_deg * k)), d._base.origin)
		var tw := (d as Node).create_tween()
		tw.tween_property(d.target, "transform", t, secs)
		d.is_open = k > 0.5 or k == AJAR
