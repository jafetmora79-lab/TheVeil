extends Node3D
class_name StoreMerch
## THE VEIL - store merchandise (Pack 04 Merchandise): products are separate meshes, drawn as one MultiMesh per
## variant per store, so thousands of products cost a few dozen draw calls and no physics bodies or scripts.
## Only "pick groups" are interactive: one Interactable per group; taking one removes exactly one instance
## (the one nearest the player) and leaves the rest on the shelf. Taken counts are saved in Game.world_state.

signal taken(group_id: String, item_id: String)

const LIB := "res://THE_VEIL_ASSETS_V2/04_Commercial/Merchandise/COM_Merch_Library.glb"
const LAYOUT := "res://THE_VEIL_ASSETS_V2/04_Commercial/Merchandise/MERCH_LAYOUT.json"
const VIEW_RANGE := 42.0            ## products are only drawn near the store

var store_key := ""
var meshes := {}                    ## variant -> Mesh
var groups := {}                    ## group id -> {"mmi", "it", "item", "label", "normal", "count"}
var instance_count := 0
var mmi_count := 0

const FOOD_DIR := "res://game/prototypes/food/"
const PRODUCTS := "res://game/prototypes/shop_products/"      ## every product of both shops (Blender: game/tools/blender/make_shop_products.py): one GLB, one texture sheet each
const REACH := 2.6                  ## how far the player can take a product off a shelf
const PICK_R := 0.27                ## ... within this distance of the view line
static var _lib_cache: Dictionary = {}
static var _names = null
static var _layout_cache = null


static func _library() -> Dictionary:
	if _lib_cache.is_empty():
		var scene := (load(LIB) as PackedScene).instantiate()
		for mi in scene.find_children("*", "MeshInstance3D", true, false):
			_lib_cache[String(mi.name)] = (mi as MeshInstance3D).mesh
		scene.free()
		var made := _load_products()
		for v in made:
			_lib_cache[v] = made[v]
		for v in _lib_cache.keys():                  # anything the shop products do not have: the older food model, else the pack's own
			var path: String = FOOD_DIR + "FOOD_" + String(v) + ".glb"
			if not made.has(v) and ResourceLoader.exists(path):
				var fs := (load(path) as PackedScene).instantiate()
				var fm := fs.find_children("*", "MeshInstance3D", true, false)
				if not fm.is_empty():
					_lib_cache[v] = (fm[0] as MeshInstance3D).mesh
				fs.free()
	return _lib_cache


static func _load_products() -> Dictionary:
	var out := {}
	if not ResourceLoader.exists(PRODUCTS + "shop_products.glb"):
		return out
	var scene := (load(PRODUCTS + "shop_products.glb") as PackedScene).instantiate()
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var v := String(n.name)
		var mesh := (n as MeshInstance3D).mesh
		if ResourceLoader.exists(PRODUCTS + "tex/" + v + ".png"):
			var m := StandardMaterial3D.new()
			m.resource_name = "Product_" + v
			m.albedo_texture = load(PRODUCTS + "tex/" + v + ".png")
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			m.roughness = 0.75
			for i in mesh.get_surface_count():
				mesh.surface_set_material(i, m)
			out[v] = mesh
	scene.free()
	return out


## Products that are there to be looked at, not taken: "house" (paper, cleaners, pet food), "cook" (needs a kitchen), "cold" (would not last the way home), "game" / "film" (the shop's stock; the one game to buy is its own pick group). "" = it can be taken.
static func look_of(variant: String) -> String:
	for h in ["roll_", "jug_", "spray_", "box_tissue", "bag_dogfood", "can_dogfood"]:
		if variant.begins_with(h):
			return "house"
	for h in ["btl_", "bag_flour", "bag_sugar", "box_cake", "box_tea", "can_coffee"]:
		if variant.begins_with(h):
			return "cook"
	for h in ["milk_whole", "milk_two", "tub_", "eggs_", "butter_", "cheese_", "frozen_", "ice_"]:
		if variant.begins_with(h):
			return "cold"
	if variant.begins_with("game_"):
		return "game"
	return "film" if variant.begins_with("movie_") else ""


## What a product off the shelf is in the inventory: every item keeps one of the game's own ids, so food counts, the shelter and the errands all just work.
static func item_of(variant: String) -> String:
	if look_of(variant) != "":
		return ""
	if variant.begins_with("soda_"):
		return "cola_bottle"
	if variant.begins_with("bottle_"):
		return "water_bottle" if variant in ["bottle_water", "bottle_sport", "bottle_tea"] else "cola_bottle"
	if variant.begins_with("juice_") or variant == "milk_choc":
		return "water_bottle"
	if variant == "candy_bar_c":                                                  # (the peanut snack bar)
		return "energy_snack"
	if variant.begins_with("candy_bar") or variant.begins_with("choc_"):          # (a candy bar is the candy on the list, not the snack)
		return "chocolate_bar"
	if variant.begins_with("bag_chips") or variant.begins_with("bag_tortilla") or variant.begins_with("box_snack") or variant.begins_with("box_cookies") or variant.begins_with("box_crackers"):
		return "energy_snack"
	return "canned_food"


## The errand kind an item counts as (the player holds one of each): "snack", "candy", "drink", or "" for anything else.
static func kind_of(item: String) -> String:
	match item:
		"energy_snack": return "snack"
		"chocolate_bar": return "candy"
		"water_bottle", "cola_bottle": return "drink"
	return ""


static func holds_kind(item: String) -> bool:
	var k := kind_of(item)
	if k == "":
		return Game.has_item(item)
	for i in Game.inventory:
		if kind_of(String(i)) == k:
			return true
	return false


## Why this product goes back on its shelf before the Veil ("" = it may be taken): what kind of thing it is (look_of), a "meal" (tins, jars, pasta...: nobody cooks tonight), or
## there is already one of its kind in the bag ("have_snack", "have_candy", "have_drink"). The thought that is said is shop_look_<why>_<1..3>.
static func why_not(variant: String) -> String:
	var l := look_of(variant)
	if l != "":
		return l
	var k := kind_of(item_of(variant))
	if k == "":
		return "meal"
	return "have_" + k if holds_kind(item_of(variant)) else ""


static func name_of(variant: String) -> String:
	if _names == null:
		_names = JSON.parse_string(FileAccess.get_file_as_string(PRODUCTS + "names.json"))
	return String(_names.get(variant, variant.replace("_", " ").capitalize()))


static func _layout() -> Dictionary:
	if _layout_cache == null:
		_layout_cache = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	return _layout_cache


func build(key: String) -> void:
	store_key = key
	meshes = _library()
	var lay: Dictionary = _layout().get(key, {})
	for v in lay.get("static", {}):
		var sm := _mmi("Merch_" + v, v, lay["static"][v])
		if sm != null:
			var ps := PackedVector3Array()
			for r in lay["static"][v]:
				ps.append(Vector3(r[0], r[1], r[2]))
			_pos[v] = ps
			_mm_of[v] = sm
			for i in ps.size():                                         # a 1 m grid of the products: the aim search only looks at the cells near the eye (review note #46: a scan of every product was a hitch)
				var cell := Vector3i(floori(ps[i].x), floori(ps[i].y), floori(ps[i].z))
				if not _cells.has(cell):
					_cells[cell] = []
				(_cells[cell] as Array).append([v, i])
	for gone in Game.world_state.get("merch/" + key + "/_free", []):
		_hide_static(String(gone).get_slice(":", 0), int(String(gone).get_slice(":", 1)))
	_make_picker()
	_hang_labels(lay.get("labels", []))
	add_to_group("veil_shelves")                                      # the player's aim asks here when its ray stops on a shelf's collision box (player.gd::_update_focus)
	for g in lay.get("groups", []):
		var mmi := _mmi("Pick_" + g["id"], g["variant"], g["inst"])
		var area := Node3D.new()
		area.name = "PickArea_" + g["id"]
		add_child(area)
		var c: Array = g["center"]
		area.position = Vector3(c[0], c[1], c[2])
		area.rotation.y = float(g["yaw"])
		var it := Interactable.attach(area, {"kind": "custom", "label": g["label"], "prompt_text": "[E] Take " + g["label"]})
		var cs := it.get_child(0) as CollisionShape3D
		var sz: Array = g["size"]
		(cs.shape as BoxShape3D).size = Vector3(sz[0], sz[1], sz[2])
		cs.position = Vector3.ZERO
		var gid: String = g["id"]
		it.used.connect(func(by): _use_group(gid, by))
		var n: Array = g["normal"]
		groups[gid] = {"mmi": mmi, "it": it, "item": g["item"], "label": g["label"], "normal": Vector3(n[0], n[1], n[2]),
			"count": g["inst"].size(), "variant": g["variant"], "xf": (g["inst"] as Array).map(_xf_of)}
		var st: Dictionary = Game.world_state.get("merch/" + key + "/" + gid, {})
		for i in int(st.get("n", 0)):
			_remove_one(gid, Vector3.INF)


func _mmi(nm: String, variant: String, recs: Array) -> MultiMeshInstance3D:
	var mesh: Mesh = meshes.get(variant)
	if mesh == null:
		push_warning("merch variant missing: " + variant)
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = recs.size()
	for i in recs.size():
		mm.set_instance_transform(i, _xf_of(recs[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = VIEW_RANGE
	mmi.visibility_range_end_margin = 4.0
	add_child(mmi)
	instance_count += recs.size()
	mmi_count += 1
	return mmi


## How a product stands on its shelf (store space), from its layout record.
static func _xf_of(r: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(r[3])) * Basis(Vector3.RIGHT, float(r[4])), Vector3(r[0], r[1], r[2]))


## The price labels on the shelf edges: one mesh for the whole store (game/tools/blender/make_price_labels.py draws the cards).
const LABEL := Vector2(0.066, 0.0252)
var label_count := 0


var _label_recs: Array = []


func _hang_labels(recs: Array) -> void:
	_label_recs = recs
	var mesh := _label_mesh(recs)
	if mesh == null:
		return
	label_count = recs.size()
	var mi := MeshInstance3D.new()
	mi.name = "PriceLabels"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VIEW_RANGE
	add_child(mi)


## The labels of a shelf that is taken away (gondola_aisle.gd): off the store's, and handed over as a mesh of their own (store space). They used to stay hanging in the air where it had stood.
func detach_labels(box: AABB) -> Mesh:
	var inside := _label_recs.filter(func(r): return box.has_point(Vector3(r[1], r[2], r[3])))
	var mi := get_node_or_null("PriceLabels") as MeshInstance3D
	if inside.is_empty() or mi == null:
		return null
	_label_recs = _label_recs.filter(func(r): return not box.has_point(Vector3(r[1], r[2], r[3])))
	mi.mesh = _label_mesh(_label_recs)
	return _label_mesh(inside)


func _label_mesh(recs: Array) -> Mesh:
	var info = JSON.parse_string(FileAccess.get_file_as_string(PRODUCTS + "labels.json")) if FileAccess.file_exists(PRODUCTS + "labels.json") else null
	if info == null or recs.is_empty():
		return null
	var sheet := Vector2(info["size"][0], info["size"][1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in recs:
		var c = info["cells"].get(r[0])
		if c == null:
			continue
		var b := Basis(Vector3.UP, float(r[4]))
		var o := Vector3(r[1], r[2], r[3])
		var a := Vector2(c[0], c[1]) / sheet
		var z := Vector2(float(c[0]) + float(c[2]), float(c[1]) + float(c[3])) / sheet
		var quad := [[Vector2(-1, 1), a], [Vector2(1, 1), Vector2(z.x, a.y)], [Vector2(1, -1), z], [Vector2(-1, -1), Vector2(a.x, z.y)]]
		for k in [0, 1, 2, 0, 2, 3]:
			var q: Vector2 = quad[k][0]
			st.set_normal(b.z)
			st.set_uv(quad[k][1])
			st.add_vertex(o + b * Vector3(q.x * LABEL.x * 0.5, q.y * LABEL.y * 0.5, 0.0))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(PRODUCTS + "tex/_labels.png")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 0.8
	st.set_material(m)
	return st.commit()


## Remove the visible instance nearest `near` (store-space world position) by swapping it to the end.
func _remove_one(gid: String, near: Vector3) -> bool:
	var g: Dictionary = groups[gid]
	var mm: MultiMesh = (g["mmi"] as MultiMeshInstance3D).multimesh
	var n := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	if n <= 0:
		return false
	var best := n - 1
	if near != Vector3.INF:
		var local := to_local(near)
		var bd := INF
		for i in n:
			var d := mm.get_instance_transform(i).origin.distance_squared_to(local)
			if d < bd:
				bd = d
				best = i
	var xf: Array = g["xf"]
	var keep = xf[n - 1]
	xf[n - 1] = xf[best]
	xf[best] = keep
	var last := mm.get_instance_transform(n - 1)
	mm.set_instance_transform(n - 1, mm.get_instance_transform(best))
	mm.set_instance_transform(best, last)
	mm.visible_instance_count = n - 1
	if n - 1 == 0:
		(g["it"] as Interactable).prompt_text = ""
	return true


## The raid (two hours after the Veil): most essentials are gone and whole shelf runs are empty, a few products
## lie on the floor; the rest stays. Deterministic per instance (a load looks the same) and done only once.
## Interactive pick groups are left alone.
var looted := false
var looted_hidden := 0
var _pos := {}                      ## static variant -> PackedVector3Array of the instances' positions (store space)
var _mm_of := {}                    ## static variant -> its MultiMeshInstance3D
var _cells := {}                    ## Vector3i cell -> [[variant, index], ...]
var _gone := {}                     ## "variant:i" -> true: taken, or raided away (not offered any more)
var _hl: MeshInstance3D
var _picker: Interactable
var _pick_node: Node3D
var _pick_at := ["", -1]
var _tick := 0.0


func loot() -> void:
	if looted:
		return
	looted = true
	for c in get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null or not String(mmi.name).begins_with("Merch_"):
			continue
		var v := String(mmi.name).to_lower()
		var essential := v.contains("water") or v.contains("can") or v.contains("soup") or v.contains("med") or v.contains("pill") \
			or v.contains("battery") or v.contains("bottle") or v.contains("soda") or v.contains("jar_") or v.contains("milk") or v.contains("juice") or v.contains("bread")
		var gone := 80 if essential else 45
		var mm := mmi.multimesh
		for i in mm.instance_count:
			var h := absi(hash(String(mmi.name) + str(i))) % 100
			var run := absi(hash(String(mmi.name) + str(i / 6))) % 100            # whole runs of six go together
			var t := mm.get_instance_transform(i)
			if _gone.has(String(mmi.name).trim_prefix("Merch_") + ":" + str(i)):
				continue                                                   # already taken off the shelf by the player
			if run < gone - 8 or h < gone - 30:
				mm.set_instance_transform(i, Transform3D(t.basis.scaled(Vector3.ONE * 0.001), t.origin))
				_gone[String(mmi.name).trim_prefix("Merch_") + ":" + str(i)] = true
				looted_hidden += 1
			elif h < gone - 26:
				_gone[String(mmi.name).trim_prefix("Merch_") + ":" + str(i)] = true
				# knocked off: lying on the floor in front of the shelf
				var fwd := t.basis.z.normalized()
				var b := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(h) * 0.7)
				mm.set_instance_transform(i, Transform3D(b * t.basis.orthonormalized(), Vector3(t.origin.x, 0.07, t.origin.z) + fwd * 0.45))


func remaining(gid: String) -> int:
	var mm: MultiMesh = (groups[gid]["mmi"] as MultiMeshInstance3D).multimesh
	return mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count


var _veil_say := 0
var _veil_prompts := false


## After the Veil the supermarket's stock is not takeable (review note #50): it sat out in the mist. Examining it says why (a different reason each time).
func veil_blocked() -> bool:
	return store_key == "supermarket" and Game.has_flag("p3_mist")


func _veil_refusal() -> void:
	_veil_say += 1
	Dialogue.say("store_veil_%d" % ((_veil_say % 3) + 1), false, true)


func _take(gid: String, by: Node) -> void:
	if veil_blocked():
		_veil_refusal()
		return
	var g: Dictionary = groups[gid]
	if store_key == "supermarket" and Game.has_flag("groceries_done"):
		return                                                   # (the shopping is over: review note #31)
	if store_key == "supermarket" and not Game.has_flag("p3_mist"):
		if why_not(String(g["variant"])) != "":
			_look(String(g["variant"]))
			return
	elif holds_kind(g["item"]):
		Dialogue.say("merch_have_one", false, true)
		return
	var cam := get_viewport().get_camera_3d()
	if not _remove_one(gid, cam.global_position if cam else Vector3.INF):
		return
	var key := "merch/" + store_key + "/" + gid
	var st: Dictionary = Game.world_state.get(key, {})
	Game.world_state[key] = {"n": int(st.get("n", 0)) + 1}
	_ring_up(String(g["variant"]))
	Game.add_item(g["item"])
	Sfx.play("pickup", (g["it"] as Node3D).global_position)
	taken.emit(gid, g["item"])


## Pick groups: before the Veil whatever is lifted off a shelf is looked over in the hands first (inspect_case.gd: turn it, then take it or put it back), in both shops.
func _use_group(gid: String, by: Node) -> void:
	if veil_blocked() or Game.has_flag("p3_mist") or not hands:
		_take(gid, by)
		return
	var n := remaining(gid)
	if n <= 0:
		return
	var cam := get_viewport().get_camera_3d()
	var at := to_local(cam.global_position - cam.global_basis.z * 0.8) if cam else Vector3.ZERO
	var best := 0
	for i in n:
		if (groups[gid]["xf"][i] as Transform3D).origin.distance_to(at) < (groups[gid]["xf"][best] as Transform3D).origin.distance_to(at):
			best = i
	inspect({"variant": groups[gid]["variant"], "i": best, "group": gid})


static var hands := true                       ## tests: false = straight into the bag, without the look in the hands
var just_inspected := false                    ## true while an inspected case is being taken
var inspecting: Node = null                    ## the case in the player's hands right now (inspect_case.gd), or null


## Lift the case off its shelf and hold it in front of the view.
func inspect(hit: Dictionary) -> void:
	var player := get_tree().get_first_node_in_group("veil_player") as Node3D
	if inspecting != null or player == null or not player.get("controls_enabled"):
		return
	var gid: String = hit.get("group", "")
	var market := store_key == "supermarket"
	var can_take: bool = gid != "" and not holds_kind(groups[gid]["item"]) and not Game.has_flag("game_bought")
	if market:
		can_take = why_not(String(hit["variant"])) == ""
	var c: Node = load("res://game/interaction/inspect_case.gd").new()
	c.name = "InspectCase"
	inspecting = c
	_show_product(hit, false)
	_hl.visible = false
	_picker.collision_layer = 0
	_pick_at = ["", -1]
	add_child(c)
	c.finished.connect(func(took: bool):
		inspecting = null
		_show_product(hit, true)
		if took:
			just_inspected = true
			if gid != "":
				_take(gid, player)
			else:
				take_product(String(hit["variant"]), int(hit["i"]))
			just_inspected = false
		elif (gid == "" or market) and not can_take and player.controls_enabled:
			_look(String(hit["variant"])))
	c.open(player, meshes[hit["variant"]], global_transform * xf_of(hit), name_of(hit["variant"]), can_take)


## The transform of a product on its shelf (store space), taken from the layout.
func xf_of(hit: Dictionary) -> Transform3D:
	if String(hit.get("group", "")) != "":
		return groups[hit["group"]]["xf"][int(hit["i"])]
	return _xf_of(_layout()[store_key]["static"][hit["variant"]][int(hit["i"])])


func _show_product(hit: Dictionary, on: bool) -> void:
	var mmi: MultiMeshInstance3D = groups[hit["group"]]["mmi"] if String(hit.get("group", "")) != "" else _mm_of[hit["variant"]]
	var t := xf_of(hit)
	mmi.multimesh.set_instance_transform(int(hit["i"]), t if on else Transform3D(t.basis.scaled(Vector3.ONE * 0.001), t.origin))


func set_glow(gid: String, mat: Material) -> void:
	if groups.has(gid):
		(groups[gid]["mmi"] as MultiMeshInstance3D).material_overlay = mat


# ------------------------------------------------------------------ take any product off any shelf
## One pooled interaction follows the view: the product nearest the crosshair (within reach) gets the "[E] Take" box.
func _make_picker() -> void:
	_pick_node = Node3D.new()
	_pick_node.name = "ShelfPick"
	add_child(_pick_node)
	_picker = Interactable.attach(_pick_node, {"kind": "custom", "label": "Product", "prompt_text": ""})
	_picker.used.connect(func(by): _take_shelf())
	_picker.collision_layer = 0                    # off until something is under the crosshair
	_hl = MeshInstance3D.new()                    # the classic highlight on whatever is about to be taken (review note #24)
	_hl.name = "ShelfHighlight"
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_color = Color(1.0, 0.85, 0.5, 0.45)
	_hl.material_override = hm
	_hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hl.visible = false
	add_child(_hl)


func _process(delta: float) -> void:
	if _picker == null:
		return
	_tick += delta
	if _tick < 0.08:
		return
	_tick = 0.0
	var cam := get_viewport().get_camera_3d()
	if veil_blocked() and not _veil_prompts:
		_veil_prompts = true
		for gid in groups:
			(groups[gid]["it"] as Interactable).prompt_text = "[E] Check " + String(groups[gid]["label"])     # (not "Take": it cannot be taken now)
	if store_key == "supermarket" and Game.has_flag("groceries_done") and not veil_blocked():       # the shopping is over: the shelves are not for taking any more (review note #31)
		_picker.collision_layer = 0
		_hl.visible = false
		return
	if cam == null or not is_visible_in_tree() or cam.global_position.distance_to(global_position) > 60.0:
		return
	var hit := find_product(cam.global_position, -cam.global_transform.basis.z) if inspecting == null else {}
	if hit.is_empty():
		_picker.collision_layer = 0
		_pick_at = ["", -1]
		_hl.visible = false
		return
	_pick_at = [hit["variant"], hit["i"], hit.get("group", "")]
	var d: Vector3 = (_dims_of(hit["variant"]))
	_pick_node.position = (hit["pos"] as Vector3) + Vector3(0, d.y * 0.5, 0)
	_picker.prompt_text = ("[E] Check " if veil_blocked() else "[E] Pick up ") + name_of(hit["variant"])
	_picker.label = name_of(hit["variant"])
	(_picker.get_child(0) as CollisionShape3D).shape = _box(d)
	_picker.collision_layer = 8
	_hl.mesh = meshes[hit["variant"]]
	_hl.transform = Transform3D(xf_of(hit).basis * 1.05, (hit["pos"] as Vector3) + Vector3(0, 0.0, 0))
	_hl.visible = true


static var _dims_cache := {}


func _dims_of(variant: String) -> Vector3:
	if not _dims_cache.has(variant):
		var m: Mesh = meshes.get(variant)
		_dims_cache[variant] = m.get_aabb().size if m else Vector3(0.1, 0.1, 0.1)
	return _dims_cache[variant]


func _box(d: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = d.max(Vector3.ONE * 0.12) + Vector3.ONE * 0.05
	return b


## What the crosshair is on, for the player's aim: the products stand INSIDE their shelf's collision box, so the view ray stops on the box before it gets to them (that was the "only from a certain angle").
## `hit_d`: where the view ray was stopped by something solid. More than a shelf's depth in front of the product = a wall or another shelf is in between.
func aimed(hit_d: float) -> Interactable:
	if _picker == null or _picker.collision_layer == 0 or int(_pick_at[1]) < 0:
		return null
	var cam := get_viewport().get_camera_3d()
	if cam == null or hit_d < cam.global_position.distance_to(_pick_node.global_position) - 0.8:
		return null
	return _picker


const STORY_R := 0.34               ## the game he came for: found from further off the crosshair ...
const STORY_PULL := 0.06            ## ... and preferred over its neighbours by this much


## The visible product nearest the view line within reach: {"variant", "i", "pos"} (store space; "group" when it is one of the pick groups), or {}.
func find_product(eye_w: Vector3, fwd_w: Vector3) -> Dictionary:
	var eye := to_local(eye_w)
	var fwd := (global_transform.basis.inverse() * fwd_w).normalized()
	var best := {}
	var best_score := INF
	var lo := Vector3i(floori(eye.x - REACH), floori(eye.y - REACH), floori(eye.z - REACH))
	var hi := Vector3i(floori(eye.x + REACH), floori(eye.y + REACH), floori(eye.z + REACH))
	for cx in range(lo.x, hi.x + 1):
		for cy in range(maxi(lo.y, -1), mini(hi.y, 4) + 1):
			for cz in range(lo.z, hi.z + 1):
				var list = _cells.get(Vector3i(cx, cy, cz))
				if list == null:
					continue
				for e in list:
					var v: String = e[0]
					var i: int = e[1]
					var p: Vector3 = (_pos[v] as PackedVector3Array)[i]
					var to: Vector3 = p + Vector3(0, _dims_of(v).y * 0.5, 0) - eye
					var along := to.dot(fwd)
					if along < 0.15 or along > REACH:
						continue
					var off := (to - fwd * along).length()
					if off > PICK_R or _faces_away(xf_of({"variant": v, "i": i}), to):
						continue
					if _gone.has(v + ":" + str(i)):
						continue
					var score := off + along * 0.03
					if score < best_score:
						best_score = score
						best = {"variant": v, "i": i, "pos": p}
	for gid in groups:
		var g: Dictionary = groups[gid]
		var story: bool = gid == "horror_game" and not Game.has_flag("game_bought") and not holds_kind(g["item"])
		for i in remaining(gid):
			var t: Transform3D = g["xf"][i]
			var to: Vector3 = t.origin + Vector3(0, _dims_of(g["variant"]).y * 0.5, 0) - eye
			var along := to.dot(fwd)
			var off := (to - fwd * along).length()
			if along < 0.15 or along > REACH or off > (STORY_R if story else PICK_R) or _faces_away(t, to):
				continue
			var score := off + along * 0.03 - (STORY_PULL if story else 0.0)
			if score < best_score:
				best_score = score
				best = {"variant": g["variant"], "i": i, "pos": t.origin, "group": gid}
	return best


## Seen from behind: it stands on the other side of the shelf.
static func _faces_away(t: Transform3D, to: Vector3) -> bool:
	return t.basis.z.dot(to.normalized()) > 0.6 and absf(t.basis.y.y) > 0.7


## Lifts every static product inside `box` (store space) off the shelves: returns [[variant, transform], ...] and hides the originals (they are not offered any more, nothing is saved as taken).
## A shelf unit that the story moves takes its products with it.
func detach_region(box: AABB) -> Array:
	var out: Array = []
	for v in _pos.keys():
		var m: MultiMeshInstance3D = _mm_of.get(v)
		if m == null:
			continue
		var ps: PackedVector3Array = _pos[v]
		for i in ps.size():
			if _gone.has(v + ":" + str(i)) or not box.has_point(ps[i]):
				continue
			out.append([v, m.multimesh.get_instance_transform(i)])
			m.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(ps[i].x, -80.0, ps[i].z)))
			_gone[v + ":" + str(i)] = true
	return out


func _hide_static(v: String, i: int) -> void:
	var m: MultiMeshInstance3D = _mm_of.get(v)
	if m == null or i >= m.multimesh.instance_count:
		return
	var t := m.multimesh.get_instance_transform(i)
	m.multimesh.set_instance_transform(i, Transform3D(t.basis.scaled(Vector3.ONE * 0.001), t.origin))
	_gone[v + ":" + str(i)] = true


func take_product(v: String, i: int) -> String:
	if _gone.has(v + ":" + str(i)) or not _pos.has(v):
		return ""
	if item_of(v) == "":
		_look(v)
		return ""
	if why_not(v) != "":                                      # one of each kind on the list: a snack, a candy, a drink; no tins, nothing to cook
		_look(v)
		return ""
	_hide_static(v, i)
	var key := "merch/" + store_key + "/_free"
	var l: Array = Game.world_state.get(key, [])
	l.append(v + ":" + str(i))
	Game.world_state[key] = l
	var item := item_of(v)
	_ring_up(v)
	Game.add_item(item)
	Sfx.play("pickup", to_global(_pos[v][i]))
	taken.emit("shelf_" + v, item)
	return item


static var _prices: Variant = null


## What a product costs: the price on its shelf label.
static func price_of(variant: String) -> float:
	if _prices == null:
		_prices = (JSON.parse_string(FileAccess.get_file_as_string(PRODUCTS + "labels.json")) as Dictionary).get("price", {})
	return float(_prices.get(variant, 1.99))


## The basket: what the things taken and not yet paid for cost together (the tills show it: shop_signs.gd).
func _ring_up(variant: String) -> void:
	if Game.has_flag("p3_mist"):
		return
	var store := "market" if store_key == "supermarket" else "shop"
	var all: Dictionary = Game.world_state.get("basket", {})
	all[store] = snappedf(float(all.get(store, 0.0)) + price_of(variant), 0.01)
	Game.world_state["basket"] = all


static func basket(store: String) -> float:
	return float((Game.world_state.get("basket", {}) as Dictionary).get(store, 0.0))


var _looks := 0


func _look(v: String) -> void:
	_looks += 1
	if Game.has_flag("p3_mist"):
		Dialogue.say("shop_look_veil", false, true)
	else:
		var why := why_not(v)
		Dialogue.say("shop_look_%s_%d" % [why, _looks % (2 if why in ["game", "film"] else 3) + 1], false, true)


func _take_shelf() -> void:
	if _pick_at[1] < 0:
		return
	if veil_blocked():
		_veil_refusal()
		return
	var at: Array = _pick_at
	if at.size() > 2 and String(at[2]) != "":
		_use_group(String(at[2]), null)
		return
	if hands and not Game.has_flag("p3_mist"):
		inspect({"variant": at[0], "i": at[1]})
		return
	take_product(String(at[0]), int(at[1]))
	_hl.visible = false
	_picker.collision_layer = 0
	_pick_at = ["", -1]
