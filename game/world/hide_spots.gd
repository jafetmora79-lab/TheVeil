extends Node
class_name VeilHideSpot
## A place to hide while something hunts (supply trips). What happens then: game/world/hunt.gd; whoever came along uses them too (peril.gd).
##   in the houses that can be searched (put there by scavenge_house.gd::_furnish): a wardrobe (open it, then get in), under a bed, under the table with its long cloth, behind the shower curtain
##   out in town (`outdoors`): a dumpster, the thick bushes, the fitting rooms of the two clothes shops, behind the shop counters
## A new kind: a line in KINDS, its areas in `_ready`, its `eye`.
const AJAR := 0.26                   ## the doors stand this far open while somebody is in there: a slit to look out by
const WIDE := 0.6                    ## how far the head turns either way
## what the prompt says; low: they come out of it bent down; shut: whoever came along cannot be seen in there (a counter only covers them); npc: they can use it
const KINDS := {
	"wardrobe": {"say": "[E] Hide Inside", "low": false, "shut": true, "npc": true},
	"bed": {"say": "[E] Hide Under the Bed", "low": true, "shut": true, "npc": false},
	"table": {"say": "[E] Hide Under the Table", "low": true, "shut": true, "npc": true},
	"bath": {"say": "[E] Hide Behind the Shower Curtain", "low": false, "shut": true, "npc": true},
	"fitting": {"say": "[E] Hide in the Fitting Room", "low": false, "shut": true, "npc": true},
	"counter": {"say": "[E] Hide Behind the Counter", "low": true, "shut": false, "npc": true},
	"dumpster": {"say": "[E] Hide in the Dumpster", "low": false, "shut": true, "npc": true},
	"bush": {"say": "[E] Hide in the Bushes", "low": true, "shut": true, "npc": true},
}
## the counters: [building, where (building-local), yaw, how far along it one kneels]
const COUNTERS := [["GAME_SHOP", Vector3(2.8, 0.04, 6.6), 180.0, 0.6], ["GAS_STATION", Vector3(4.6, 0.04, 3.4), -90.0, 0.7], ["STOREFRONT_A", Vector3(0.6, 0.04, 6.7), 180.0, 0.6], ["STOREFRONT_B", Vector3(0.6, 0.04, 6.7), 180.0, 0.6]]

var kind := ""
var piece: Node3D
var scav_house: Node3D               ## null: out in town
var doors: Array = []                ## Interactables of a wardrobe
var half := Vector2(0.5, 1.0)
var along := 0.0
var its: Array = []
var _side := 1.0
var _stand := Vector3.INF
var _out := Vector3.INF              ## (a bush: which way they look)
var _curtain: Node3D
var _t := 0.0
var _watched := false


static func kind_of(model: String) -> String:
	if model == "RES_Wardrobe":
		return "wardrobe"
	if model.begins_with("RES_Bed_"):
		return "bed"
	if model.begins_with("RES_DiningTable"):
		return "table"
	return "bath" if model == "RES_Bathtub" else ""


static func add(house: Node3D, p_piece: Node3D, model: String) -> VeilHideSpot:
	var h := VeilHideSpot.new()
	h.name = "Hide"
	h.piece = p_piece
	h.scav_house = house
	h.kind = kind_of(model) if house != null else model
	if h.kind == "bed":
		h.half = Vector2(0.78 if model.contains("Double") else 0.53, 1.0)
	elif h.kind == "table":
		h.half = Vector2(0.75, 0.45) if model.ends_with("Rect") else Vector2(0.6, 0.585)
		_cloth(p_piece, h.half, not model.ends_with("Rect"))
	p_piece.add_child(h)
	return h


## Everything out in town. Called once (hunt.gd).
static func outdoors(world: Node) -> int:
	var n := 0
	for b in world.find_children("VG_Bush_*", "Node3D", true, false) + world.find_children("SP_Dumpster_*", "Node3D", true, false):
		if b is CollisionObject3D or b is MeshInstance3D or b.has_node("Hide") or not RegEx.create_from_string("_\\d+$").search(String(b.name)):
			continue
		add(null, b, "bush" if String(b.name).begins_with("VG") else "dumpster")
		n += 1
	var com := world.get_node_or_null("Commercial")
	if com == null:
		return n
	for c in COUNTERS:
		var b := com.get_node_or_null(String(c[0])) as Node3D
		if b == null:
			continue
		var at := Node3D.new()
		at.name = "HideCounter"
		b.add_child(at)
		at.position = c[1]
		at.rotation_degrees.y = c[2]
		add(null, at, "counter").along = c[3]
		n += 1
	for s in ["STOREFRONT_A", "STOREFRONT_B"]:
		var inside := com.get_node_or_null(s + "/StoreInterior")
		if inside == null:
			continue
		for f in inside.get_children():
			if String(f.name).begins_with("Fitting"):
				add(null, f, "fitting")
				n += 1
	return n


func _ready() -> void:
	add_to_group("veil_hide")
	match kind:
		"wardrobe":
			_area(Vector3(0, 0.95, 0.32), Vector3(0.96, 1.7, 0.05))
		"bed":
			for s in [-1.0, 1.0]:
				_area(Vector3(s * half.x, 0.15, 0.1), Vector3(0.09, 0.3, 1.7))
			_area(Vector3(0, 0.15, 1.03), Vector3(half.x * 1.8, 0.3, 0.09))
		"table":
			for s in [-1.0, 1.0]:
				_area(Vector3(s * (half.x + 0.05), 0.36, 0), Vector3(0.05, 0.68, half.y * 1.8))
				_area(Vector3(0, 0.36, s * (half.y + 0.05)), Vector3(half.x * 1.8, 0.68, 0.05))
		"bath":
			_area(Vector3(-0.44, 1.05, 0.43), Vector3(0.74, 1.8, 0.05))
		"fitting":
			_area(Vector3(0.1, 1.0, 0.63), Vector3(0.95, 1.9, 0.04))
			_make_curtain()
		"counter":
			_area(Vector3(0, 0.5, -0.45), Vector3(2.0, 0.95, 0.05))
		"dumpster":
			_area(Vector3(0, 0.7, 0.78), Vector3(1.9, 1.1, 0.06))
			for s in [-1.0, 1.0]:
				_area(Vector3(s * 1.04, 0.7, 0), Vector3(0.06, 1.1, 1.3))
		"bush":
			for s in [-1.0, 1.0]:
				_area(Vector3(s * 1.0 + 0.07, 0.6, 0), Vector3(0.08, 1.1, 1.7))
				_area(Vector3(0.07, 0.6, s * 0.86), Vector3(2.0, 1.1, 0.08))


func say() -> String:
	return KINDS[kind]["say"]


func low() -> bool:
	return KINDS[kind]["low"]


func _area(at: Vector3, size: Vector3) -> void:
	var it := Interactable.new()
	it.kind = "custom"
	it.label = "Hide"
	it.prompt_text = say()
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


## Whoever came along is in there (or on the way to it).
func taken() -> bool:
	var h := VeilHunt.of(self)
	return h != null and h.world != null and h.world.peril != null and h.world.peril.busy() and h.world.peril._place.get("h") == self


func _process(d: float) -> void:
	if its.is_empty():
		return
	_t -= d
	if kind != "wardrobe" and _t > 0.0:
		return
	_t = 0.25
	var on := true
	if kind == "wardrobe" and not _watched and not doors.is_empty():        # once a game somebody is in there already (slow_scares.gd)
		_watched = true
		for x in doors:
			if is_instance_valid(x):
				x.used.connect(func(_by):
					var hunt := VeilHunt.of(self)
					if x.is_open and hunt != null and hunt.world != null:
						load("res://game/encounters/slow_scares.gd").of(hunt.world).wardrobe_opened(self))
	if kind == "wardrobe":
		# only when a door is open, and not in front of something that lies in there to be taken
		on = doors.any(func(x): return is_instance_valid(x) and x.is_open)
		if on:
			for it in get_tree().get_nodes_in_group("veil_pickup"):
				if not it.taken and it.collision_layer != 0 and it.container in doors:
					on = false
					break
	elif scav_house == null:                                    # out in town only while they are out for supplies: the story has its own places
		var h := VeilHunt.of(self)
		on = h != null and h.ex != null and h.ex.active()
	var want := 8 if on and not taken() else 0
	for it in its:
		if it.collision_layer != want:
			it.collision_layer = want


## Places on the floor before it, the best first (its own space).
func _before() -> Array:
	match kind:
		"wardrobe": return [Vector3(0, 0, 0.95)]
		"table": return [Vector3(0, 0, half.y + 0.5), Vector3(0, 0, -half.y - 0.5), Vector3(half.x + 0.5, 0, 0), Vector3(-half.x - 0.5, 0, 0), Vector3(half.x + 0.4, 0, half.y + 0.4), Vector3(-half.x - 0.4, 0, half.y + 0.4),
				Vector3(half.x + 0.4, 0, -half.y - 0.4), Vector3(-half.x - 0.4, 0, -half.y - 0.4)]
		"bath": return [Vector3(-0.2, 0, 0.8), Vector3(0.2, 0, 0.8), Vector3(-0.5, 0, 0.8), Vector3(0.6, 0, 0.8)]
		"fitting": return [Vector3(0.25, 0, 1.05)]
		"counter": return [Vector3(along, 0, -0.85), Vector3(0, 0, -0.85), Vector3(-along, 0, -0.85)]
		"dumpster": return [Vector3(0.4, 0, 1.2), Vector3(-0.4, 0, 1.2), Vector3(1.45, 0, 0), Vector3(-1.45, 0, 0)]
		"bush":
			var out: Array = []
			for i in 8:
				out.append(Vector3(cos(TAU * i / 8.0) * 1.5, 0, sin(TAU * i / 8.0) * 1.4))
			return out
	return [Vector3(_side * (half.x + 0.45), 0, 0.1)]


## The spot on the floor before it: the first one a person has room on (found once there is a floor to stand on).
func front() -> Vector3:
	if _stand.is_finite():
		return _stand
	var all := _before()
	if all.size() == 1:
		return piece.to_global(all[0])
	var h := VeilHunt.of(self)
	if h == null:
		return piece.to_global(all[0])
	if scav_house != null:
		var n = h.navs.get(String(scav_house.name))
		if n == null or not n.ready:
			return piece.to_global(all[0])
		for l in all:
			if n.is_free(n.local(piece.to_global(l))):
				_stand = piece.to_global(l)
				return _stand
		return piece.to_global(all[0])
	var space: PhysicsDirectSpaceState3D = piece.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.3
	for l in all:
		var at := piece.to_global(l)
		var fl := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.9, 0), at - Vector3(0, 0.8, 0), 1))
		if fl.is_empty():
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = 1
		q.transform = Transform3D(Basis(), (fl["position"] as Vector3) + Vector3(0, 0.85, 0))
		if space.intersect_shape(q, 1).is_empty():
			_stand = fl["position"]
			return _stand
	return piece.to_global(all[0])


## Where somebody else stands or kneels in there.
func inside() -> Vector3:
	match kind:
		"wardrobe": return piece.to_global(Vector3(0, 0, 0.12))
		"bath": return piece.to_global(Vector3(-0.45, 0, 0))
		"fitting": return piece.to_global(Vector3(-0.1, 0, 0.05))
		"counter": return front()
	return piece.global_position


## Where the eyes are in there, and which way they look (-z).
func eye(from: Vector3) -> Transform3D:
	var yaw := piece.global_rotation.y
	match kind:
		"wardrobe":
			return Transform3D(Basis(Vector3.UP, yaw + PI), piece.to_global(Vector3(0, 1.42, 0.2)))
		"bath":                                                  # (behind the edge of the curtain: one looks out past it)
			return Transform3D(Basis(Vector3.UP, yaw + PI), piece.to_global(Vector3(-0.13, 1.4, 0.05)))
		"fitting":
			return Transform3D(Basis(Vector3.UP, yaw + PI), piece.to_global(Vector3(0.06, 1.45, 0.28)))
		"counter":                                               # (just over the top)
			var x := clampf(piece.to_local(from).x, -0.85, 0.85)
			if absf(x) < 0.45:
				x = 0.45 * (signf(x) if x != 0.0 else 1.0)       # (the till stands in the middle)
			return Transform3D(Basis(Vector3.UP, yaw + PI), piece.to_global(Vector3(x, 1.12, -0.62)))
		"dumpster":
			return Transform3D(Basis(Vector3.UP, yaw + PI), piece.to_global(Vector3(-0.45 if piece.to_local(from).x < 0.0 else 0.45, 1.215, 0.42)))
		"bush":                                                  # (at the edge of the leaves, looking back out the way they came)
			var d := (from - piece.global_position) * Vector3(1, 0, 1)
			d = d.normalized() if d.length() > 0.05 else Vector3.FORWARD
			return Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), Vector3(piece.global_position.x, from.y + 0.62, piece.global_position.z) + d * 0.62)
	var l := piece.to_local(from)
	if kind == "table":                                         # (under the hem of the cloth)
		if absf(l.x) / half.x > absf(l.z) / half.y:
			var s := signf(l.x)
			return Transform3D(Basis(Vector3.UP, yaw - PI * 0.5 * s), piece.to_global(Vector3(s * (half.x - 0.3), 0.19, clampf(l.z, -0.2, 0.2))))
		return Transform3D(Basis(Vector3.UP, yaw + (PI if l.z > 0.0 else 0.0)), piece.to_global(Vector3(clampf(l.x, -0.25, 0.25), 0.19, signf(l.z) * (half.y - 0.25))))
	if absf(l.x) < half.x and l.z > 0.9:                       # from the foot of the bed
		return Transform3D(Basis(Vector3.UP, yaw + PI), piece.to_global(Vector3(clampf(l.x, -half.x + 0.25, half.x - 0.25), 0.11, 0.72)))
	_side = signf(l.x) if l.x != 0.0 else 1.0
	return Transform3D(Basis(Vector3.UP, yaw - PI * 0.5 * _side), piece.to_global(Vector3(_side * (half.x - 0.24), 0.11, clampf(l.z, -0.5, 0.7))))


## The doors (the lid, the curtain): 0 shut, 1 wide open.
func open(k: float, secs: float) -> void:
	if kind == "dumpster":
		for n in ["Lid_L", "Lid_R"]:
			var lid := piece.find_child(n, true, false) as Node3D
			if lid:
				lid.create_tween().tween_property(lid, "rotation:x", -(1.25 * k if k > 0.5 else (0.24 if k > 0.0 else 0.0)), secs)
		return
	if _curtain:
		_curtain.create_tween().tween_property(_curtain, "scale:x", 0.2 if k > 0.5 else 0.82, secs)
		return
	for d in doors:
		if not is_instance_valid(d):
			continue
		var t: Transform3D = Transform3D(d._base.basis * Basis(d.hinge_axis.normalized(), deg_to_rad(d.open_deg * k)), d._base.origin)
		var tw := (d as Node).create_tween()
		tw.tween_property(d.target, "transform", t, secs)
		d.is_open = k > 0.5 or k == AJAR


## Nobody is in there any more: the curtain hangs open again.
func left() -> void:
	if _curtain:
		open(1.0, 0.4)
	elif kind == "dumpster":
		open(0.0, 0.5)


## The other half of the fitting room's curtain, out of the half that is drawn already: pushed aside until somebody hides in there.
func _make_curtain() -> void:
	var src: Mesh = (piece as MeshInstance3D).mesh
	if src == null:
		return
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for t in range(0, ix.size(), 3):
		var box := AABB(v[ix[t]], Vector3.ZERO).expand(v[ix[t + 1]]).expand(v[ix[t + 2]])
		if box.position.z < 0.49 or box.end.z > 0.6 or box.position.y < 0.1 or box.end.y > 2.02 or box.size.y < 1.5 or box.end.x > 0.06:
			continue
		n += 1
		for i in [0, 2, 1]:                                      # (mirrored)
			var p := v[ix[t + i]]
			st.set_uv(uv[ix[t + i]])
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(-(p.x + 0.525), p.y, p.z - 0.004))
	if n == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "CurtainHalf"
	mi.mesh = st.commit()
	var mat := (src.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.visibility_range_end = 45.0
	piece.add_child(mi)
	mi.position.x = 0.525
	mi.scale.x = 0.2
	_curtain = mi


## A cloth over the table that hangs down to a hand's breadth or two above the floor.
static func _cloth(table: Node3D, h: Vector2, round_top: bool) -> void:
	var rim: Array = []
	var n := 40
	for i in n:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		if round_top:
			rim.append(d * Vector2(h.x, h.y) * 1.015)
		else:
			var s := minf((h.x + 0.01) / maxf(absf(d.x), 0.0001), (h.y + 0.01) / maxf(absf(d.y), 0.0001))
			rim.append(d * s)
	if not round_top:                                              # (the four corners themselves)
		for c in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			rim.append(Vector2(c.x * (h.x + 0.01), c.y * (h.y + 0.01)))
		rim.sort_custom(func(p, q): return (p as Vector2).angle() < (q as Vector2).angle())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(p: Vector3, nrm: Vector3, uv: Vector2):
		st.set_normal(nrm)
		st.set_uv(uv)
		st.add_vertex(p)
	var y := 0.754
	var run := 0.0
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		for p in [Vector2.ZERO, a, b]:
			put.call(Vector3(p.x, y, p.y), Vector3.UP, p)
		var step := a.distance_to(b)
		var fold := func(p: Vector2, k: int) -> Vector3:
			var o := p.normalized() * (0.02 + (0.035 if k % 2 else 0.0))
			return Vector3(p.x + o.x, 0.31 + (0.02 if k % 4 == 1 else 0.0), p.y + o.y)
		var la: Vector3 = fold.call(a, i)
		var lb: Vector3 = fold.call(b, (i + 1) % rim.size())
		var nm := Vector3(a.x + b.x, 0.1, a.y + b.y).normalized()
		var ta := Vector3(a.x, y, a.y)
		var tb := Vector3(b.x, y, b.y)
		for q in [[ta, Vector2(run, 0)], [la, Vector2(run, 0.45)], [lb, Vector2(run + step, 0.45)], [ta, Vector2(run, 0)], [lb, Vector2(run + step, 0.45)], [tb, Vector2(run + step, 0)]]:
			put.call(q[0], nm, q[1])
		run += step
	var mi := MeshInstance3D.new()
	mi.name = "Cloth"
	mi.mesh = st.commit()
	var mat := (load("res://THE_VEIL_ASSETS_V2/03_Residential/Materials/M_Res_Gingham.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	table.add_child(mi)
