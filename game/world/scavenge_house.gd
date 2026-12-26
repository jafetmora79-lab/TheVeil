extends Node
class_name VeilScavengeHouse
## THE VEIL - an explorable ("scavenge") house. Most Greyhaven houses stay closed; the few listed in
## game/data/scavenge_houses.json are opened up by this node:
##   - safety: only single-storey houses without stairs / basement levels are accepted (anything else stays shut);
##   - the baked furnishing batch (closed, merged, one collision) is removed and the articulated Pack 03 pieces are
##     placed exactly where build_residential.furnish_instances put them, so cabinet doors, drawers, the fridge
##     and the oven really open;
##   - the house doors open (interior doors swing into the room they serve, the front door inward);
##   - loot is placed INSIDE a container (cabinet, drawer, medicine cabinet) and can only be picked up while that
##     container is open. Pickups use the normal Interactable (inventory + story flag + saved "taken" state).
## Container/door states are saved through Interactable.state_key ("scav/<house>/...").

signal looted(loot_id: String)

const FURN := "res://THE_VEIL_ASSETS_V2/03_Residential/Furniture/%s.glb"

var world: Node
var house: Node3D
var spec: Dictionary
var moving: Dictionary
var ok := false
var doors := {}          # door node name -> Interactable
var parts := {}          # "<piece>#<n>/<part>" and "<piece>/<part>" (first instance) -> Interactable
var loot := {}           # loot id -> Interactable (pickup)
var _loot_container := {}  # loot id -> Interactable (container part)
var _loot_box := {}        # loot id -> BoxShape3D for drawers (grown to the drawer top so the ray finds the item)
var _containers: Array = []  # [{it, model, room}] storage a find can sit in (cabinets, fridges, drawers - no ovens, lids)
var _items: Array = []       # today's loot models (freed together on a new day)

## Furniture whose doors / drawers hold supplies: kitchen storage, bedroom drawers, bathroom cabinets, desks.
const LOOT_PIECES := ["RES_Counter_Sink", "RES_Counter_Base_1.2", "RES_Counter_Base_0.6", "RES_Counter_Corner",
	"RES_WallCabinet_0.8", "RES_WallCabinet_0.4", "RES_KitchenIsland", "RES_Fridge_Retro", "RES_Fridge_TopFreezer",
	"RES_MedicineCabinet", "RES_BathSink_Vanity", "RES_Nightstand", "RES_Dresser", "RES_Dresser_Mirror",
	"RES_SideTable_Drawer", "RES_Desk", "RES_Wardrobe"]


## Where a find stands in an appliance (the piece's own frame): on the shelf one sees when the door opens.
const SHELF := {"INT_ApplianceDoor_Fridge": Vector3(-0.17, 0.785, 0.06), "INT_ApplianceDoor_Freezer": Vector3(-0.05, 1.185, 0.04)}


static func load_specs() -> Dictionary:
	var f := FileAccess.open("res://game/data/scavenge_houses.json", FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else {}


## True when the house can be explored safely (no upper floors, no basement).
static func is_safe(h: Node3D) -> bool:
	var info: Dictionary = h.get_meta("veil_house", {})
	if int(info.get("stairs", 0)) != 0:
		return false
	for r in info.get("rooms", []):
		if int(r.get("level", 0)) != 0:
			return false
	return true


func setup(w: Node, h: Node3D, s: Dictionary, all: Dictionary) -> bool:
	world = w
	house = h
	spec = s
	moving = all.get("moving_parts", {})
	name = "Scavenge_" + h.name
	if not is_safe(h):
		push_warning("scavenge house %s has stairs / a basement: left closed" % h.name)
		return false
	_open_house_doors()
	_furnish()
	_day = survival_day()
	_place_loot()
	_place_boards()
	ok = true
	return true


## The survival day (nights slept at the shelter): "daily" houses get new supplies in their containers each day.
var _day := 0


static func survival_day() -> int:
	return (Game.world_state.get("shelter_nights", {}) as Dictionary).size()


func _process(_d: float) -> void:
	if ok and spec.get("daily", false) and survival_day() != _day:
		_day = survival_day()
		for item in _items:                              # yesterday's (taken ones stay taken: their own saved keys)
			if is_instance_valid(item):
				(item as Node).queue_free()
		_items.clear()
		loot.clear()
		_loot_container.clear()
		_place_loot()
		_place_boards()
	for id in loot:
		var it: Interactable = loot[id]
		if it.taken:
			continue
		var c: Interactable = _loot_container[id]
		var want := 8 if c.is_open else 0               # nothing to grab through a closed door or drawer
		if it.collision_layer != want:
			it.collision_layer = want
	_tip_t -= _d
	if ok and _tip_t <= 0.0 and not Game.has_flag("scav_container_tip"):
		_tip_t = 0.5
		var pl: Node3D = world.player
		if pl and _inside(house.to_local(pl.global_position)):
			Game.set_flag("scav_container_tip")
			world.hud.set_hint("Supplies are kept out of sight: open the cabinets, the fridge and the drawers (E).")
			get_tree().create_timer(7.0, false).timeout.connect(func(): if is_instance_valid(world): world.hud.set_hint(""))


var _tip_t := 0.0


func _inside(lp: Vector3) -> bool:
	for r in (house.get_meta("veil_house", {}) as Dictionary).get("rooms", []):
		var rc: Array = r["rect"]
		if lp.x > float(rc[0]) and lp.x < float(rc[2]) and lp.z > float(rc[1]) and lp.z < float(rc[3]):
			return true
	return false


# ------------------------------------------------------------------ house doors
func _open_house_doors() -> void:
	for e in house.get_meta("veil_interactables", []):
		var n := String(e.get("node", ""))
		if e.get("veil_interact", "") != "hinge" or not n.begins_with("INT_Door_"):
			continue
		var d := house.find_child(n, true, false) as Node3D
		if d == null or d.get_node_or_null("Interact"):
			continue
		var deg := float(e.get("open_deg", 90.0))
		var into: Variant = _door_room_center(n)
		if into != null:
			deg = world._toward_deg(d, deg, house.global_transform * (into as Vector3))
		doors[n] = Interactable.attach(d, {"kind": "hinge", "label": world._label_for(n), "open_deg": deg,
			"hinge_axis": Vector3.UP, "state_key": "scav/%s/%s" % [house.name, n]})


## Centre (house-local) of the room a door opens into: the first listed room (bath, bedroom, hall), or the
## inside room for an exterior door.
func _door_room_center(door: String) -> Variant:
	var info: Dictionary = house.get_meta("veil_house", {})
	var rooms := {}
	for r in info.get("rooms", []):
		var rc: Array = r["rect"]
		rooms[r["id"]] = Vector3((rc[0] + rc[2]) * 0.5, float(r.get("floor_y", 0.6)) + 1.0, (rc[1] + rc[3]) * 0.5)
	for dd in info.get("doors", []):
		if dd.get("name", "") != door:
			continue
		var pair: Array = dd.get("rooms", [])
		if pair.is_empty():
			return null
		return rooms.get(String(pair[1]) if pair[0] == "OUT" and pair.size() > 1 else String(pair[0]))
	return null


# ------------------------------------------------------------------ furniture
func _furnish() -> void:
	var baked := house.get_node_or_null("Furnishing")
	if baked:
		baked.queue_free()                    # closed batch + its merged collision; replaced below piece by piece
	var holder := Node3D.new()
	holder.name = "ScavengeFurniture"
	house.add_child(holder)
	var counts := {}
	for p in spec.get("pieces", []):
		var model := String(p["model"])
		var ps := load(FURN % model) as PackedScene
		if ps == null:
			push_warning("missing furniture " + model)
			continue
		counts[model] = int(counts.get(model, 0)) + 1
		var n := ps.instantiate() as Node3D
		n.name = "%s_%02d" % [model.trim_prefix("RES_").replace(".", "_"), counts[model]]
		holder.add_child(n)
		var pos: Array = p["pos"]
		n.transform = Transform3D(Basis(Vector3.UP, float(p.get("yaw", 0.0))), Vector3(pos[0], pos[1], pos[2]))
		if model == "RES_Fridge_Retro":
			_dress_fridge(n, true)
		elif model == "RES_Fridge_TopFreezer":
			_dress_fridge(n, false)
		elif model == "RES_Toilet":
			_dress_toilet(n)
		if VeilHideSpot.kind_of(model) != "":
			VeilHideSpot.add(house, n, model)
		var mv: Dictionary = moving.get(model, {})
		for part in mv:
			var node := n.find_child(part, true, false) as Node3D
			if node == null:
				continue
			var e: Dictionary = mv[part]
			var cfg := {"label": world._label_for(part), "state_key": "scav/%s/%s/%s" % [house.name, n.name, part]}
			match String(e.get("veil_interact", "")):
				"hinge":
					var ax: Vector3 = {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}.get(e.get("axis", "y"), Vector3.UP)
					cfg.merge({"kind": "hinge", "open_deg": world._outward_deg(node, float(e.get("open_deg", 90.0)), ax), "hinge_axis": ax})
				"slide", "lift":
					var sax := Vector3(0, 1, 0) if e.get("veil_interact") == "lift" else Vector3(0, 0, 1)
					cfg.merge({"kind": "slide", "slide_axis": sax, "slide_dist": float(e.get("distance", 0.3))})
				_:
					continue
			var it := Interactable.attach(node, cfg)
			if cfg["kind"] == "slide" and model in LINEN:
				_fold_linen(n, node)
			if model in LOOT_PIECES and String(e.get("veil_interact", "")) != "lift":
				_containers.append({"it": it, "model": model, "room": String(p.get("room", "")), "drawer": String(e.get("veil_interact", "")) == "slide", "part": part})
			parts["%s#%d/%s" % [model, counts[model], part]] = it
			if n.has_node("Hide"):
				n.get_node("Hide").doors.append(it)
			if counts[model] == 1:
				parts["%s/%s" % [model, part]] = it


## What is INSIDE a fridge and a toilet (review note #47): the fridge's two shelves hold a few of the supermarket's own products, standing on them (the left half of the middle shelf stays free:
## a find stands there, SHELF); the toilet has water in the bowl. In the piece's own frame (front +Z); the shelves are at y 0.78 and 1.18.
const STOCK := [["eggs_large", Vector3(0.13, 0.78, -0.12), 0.0], ["tub_cottage", Vector3(0.1, 0.78, 0.06), 20.0], ["btl_ketchup", Vector3(0.23, 0.78, 0.07), -15.0], ["butter_salted", Vector3(-0.2, 0.78, -0.2), 8.0]]
const STOCK_TOP := [["milk_two", Vector3(-0.2, 1.18, -0.1), 12.0], ["juice_orange", Vector3(-0.03, 1.18, -0.12), 0.0], ["jar_pickle", Vector3(0.12, 1.18, 0.0), 30.0], ["jar_jam_a", Vector3(-0.08, 1.18, 0.06), -20.0]]


func _dress_fridge(n: Node3D, top: bool) -> void:
	var root := Node3D.new()
	root.name = "FridgeStock"
	n.add_child(root)
	var lib: Dictionary = load("res://game/world/store_merch.gd")._library()
	for e in (STOCK + STOCK_TOP if top else STOCK):
		if not lib.has(e[0]):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = lib[e[0]]
		mi.position = e[1]
		mi.rotation_degrees.y = e[2]
		root.add_child(mi)


## Folded clothes and linen in the bedroom drawers: two folds, up to a hand's breadth under the rim.
const LINEN := ["RES_Nightstand", "RES_Dresser", "RES_Dresser_Mirror", "RES_SideTable_Drawer"]
const LINEN_COLOURS := [Color(0.62, 0.58, 0.5), Color(0.34, 0.4, 0.5), Color(0.5, 0.3, 0.28), Color(0.42, 0.46, 0.36), Color(0.7, 0.68, 0.64)]


static func _linen_top(piece: Node, a: AABB) -> float:
	var model := String(piece.name)
	return a.size.y * 0.75 - 0.075 if a.size.y > 0.12 and LINEN.any(func(m): return model.begins_with(String(m).trim_prefix("RES_").replace(".", "_"))) else 0.0


func _fold_linen(piece: Node3D, drawer: Node3D) -> void:
	var a := Interactable.aabb_of(drawer)
	var top := _linen_top(piece, a)
	if top < 0.03:
		return
	var seed_n := absi((String(piece.name) + String(drawer.name) + String(house.name)).hash())
	for i in 2:
		var bm := BoxMesh.new()
		bm.size = Vector3(a.size.x - 0.09 - 0.02 * i, top * 0.5 - 0.004, a.size.z * 0.8 - 0.03 * i)
		var m := StandardMaterial3D.new()
		m.albedo_color = LINEN_COLOURS[(seed_n + i * 2) % LINEN_COLOURS.size()]
		m.roughness = 1.0
		bm.material = m
		var mi := MeshInstance3D.new()
		mi.name = "Linen%d" % i
		mi.mesh = bm
		mi.position = Vector3(a.get_center().x, a.position.y + 0.012 + top * (0.25 + 0.5 * i), a.get_center().z - 0.01)
		drawer.add_child(mi)


func _dress_toilet(n: Node3D) -> void:
	var w := MeshInstance3D.new()
	w.name = "BowlWater"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.13
	cm.bottom_radius = 0.13
	cm.height = 0.01
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.42, 0.38, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.1
	cm.material = m
	w.mesh = cm
	w.position = Vector3(0.0, 0.34, 0.1)
	n.add_child(w)


# ------------------------------------------------------------------ loot inside containers
## Today's loot, decided from the house, the day and the loot list alone (so a load, re-entering the house or opening
## a menu always rebuilds the same arrangement; taken finds stay taken through their saved keys):
##   - non-daily houses (story houses) and one-time / story finds: exactly where the spec puts them;
##   - daily houses, the first day: each supply in a container of the right kind in THIS house (food and water in the
##     kitchen, medicine in the bathroom or a nightstand, the rest in drawers), varied per house;
##   - daily houses, each later day: most of them get a find or two, in varied containers;
##   - and every daily house, every day, has a kitchen worth the walk: PLENTY food and PLENTY water at the least (the owner, 2026-12-26: three houses feed the shelter for a night).
## Only what is available is created: there is never a visible bottle or can without its working pickup.
const PLENTY := 2                        ## of food and of water in every house, every day; one more in every other house
const EATEN := {"food": ["canned_food", "canned_food", "energy_snack", "chocolate_bar"], "water": ["water_bottle", "water_bottle", "cola_bottle"]}


func _plan() -> Array:
	var out := _planned()
	if not spec.get("daily", false):
		return out
	var used: Array = out.map(func(e): return e["c"])
	for res in EATEN:
		var there: int = out.filter(func(e): return Game.shelter_resource(String(e["l"]["item"])) == res).size()
		var seed_text := "%s/%s%d" % [house.name, res, maxi(_day, 0)]
		var want := PLENTY + absi(seed_text.hash()) % 2
		for k in range(there, want):
			var kinds: Array = EATEN[res]
			var item: String = kinds[absi(("%s/%d" % [seed_text, k]).hash()) % kinds.size()]
			var c := _pick_container(item, "%s/at%d" % [seed_text, k], used)
			if c == null:
				break
			used.append(c)
			var id := "more_%s%d_d%d" % [res, k, _day]
			var info: Dictionary = Game.item_info(item)
			out.append({"l": {"id": id, "item": item, "model": info["model"], "label": info.get("name", item)}, "id": id, "c": c, "key": "scav/%s/loot_%s" % [house.name, id]})
	return out


func _planned() -> Array:
	var out: Array = []
	var entries: Array = spec.get("loot", [])
	var daily: bool = spec.get("daily", false)
	var used: Array = []
	var fresh: Array = []
	for l in entries:
		var fixed: bool = not daily or l.get("once", false) or String(l.get("flag", "")) != ""
		if fixed:
			var c: Interactable = parts.get("%s/%s" % [l["piece"], l["part"]])
			if c:
				used.append(c)
				out.append({"l": l, "id": String(l["id"]), "c": c, "key": "scav/%s/loot_%s" % [house.name, l["id"]]})
		else:
			fresh.append(l)
	if fresh.is_empty():
		return out
	if _day <= 0:
		for l in fresh:
			var c := _pick_container(String(l["item"]), "%s/%s" % [house.name, l["id"]], used)
			if c == null:
				c = parts.get("%s/%s" % [l["piece"], l["part"]])
			if c:
				used.append(c)
				out.append({"l": l, "id": String(l["id"]), "c": c, "key": "scav/%s/loot_%s" % [house.name, l["id"]]})
	elif absi(("%s/day%d" % [house.name, _day]).hash()) % 100 < 80:
		# a new day: most houses have something again - one find, sometimes two - in varied containers
		var count := 2 if absi(("%s/two%d" % [house.name, _day]).hash()) % 100 < 50 else 1
		for k in count:
			var l: Dictionary = fresh[absi(("%s/what%d_%d" % [house.name, _day, k]).hash()) % fresh.size()]
			var c := _pick_container(String(l["item"]), "%s/where%d_%d" % [house.name, _day, k], used)
			if c == null:
				continue
			used.append(c)
			out.append({"l": l, "id": "%s_d%d_%d" % [l["id"], _day, k], "c": c,
				"key": "scav/%s/loot_%s_d%d_%d" % [house.name, l["id"], _day, k]})
	return out


func _pick_container(item: String, seed_text: String, used: Array) -> Interactable:
	var res := Game.shelter_resource(item) if item != "want_pills" else "medical"
	var good: Array = []
	for e in _containers:
		var c: Interactable = e["it"]
		if c in used or not is_instance_valid(c):
			continue
		var model := String(e["model"])
		var ok_here := false
		match res:
			"food":                                      # cans and snacks: the kitchen cupboards and drawers
				ok_here = model.begins_with("RES_Counter") or model.begins_with("RES_WallCabinet")
			"water":                                     # a bottle: standing in a cupboard or the fridge (it is taller than a drawer)
				ok_here = not e["drawer"] and String(e["part"]) != "INT_ApplianceDoor_Freezer" and (model.begins_with("RES_Fridge") or model.begins_with("RES_Counter") or model.begins_with("RES_WallCabinet"))
			"medical":
				ok_here = model == "RES_MedicineCabinet" or model == "RES_BathSink_Vanity" or model == "RES_Nightstand"
			_:
				ok_here = model in ["RES_Nightstand", "RES_Dresser", "RES_Dresser_Mirror", "RES_Desk"]      # (not the little table by the sofa: its drawer opens towards the sofa and nobody finds it; nor the dark foot of a wardrobe)
		if ok_here:
			good.append(c)
	if good.is_empty():
		return null
	var i := absi(seed_text.hash()) % good.size()
	if not item.begins_with("want_"):
		return good[i]
	for k in good.size():                                         # what somebody asked for: only where one can stand before it and see it
		if reach(good[(i + k) % good.size()]) == "":
			return good[(i + k) % good.size()]
	return null


## "" when a person can stand before this drawer or cupboard and look at it, else what is in the way.
func reach(c: Interactable) -> String:
	var part := c.get_parent() as Node3D
	var piece := part.get_parent() as Node3D
	var f := (piece.global_basis.z * Vector3(1, 0, 1)).normalized()
	var a: AABB = c._base * Interactable.aabb_of(part)
	var front: Vector3 = piece.global_transform * Vector3(a.get_center().x, a.get_center().y, a.end.z)
	var foot: float = minf(piece.global_position.y, front.y - 0.1) if not String(piece.name).contains("Cabinet") else front.y - 1.6
	var space := house.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.4
	var why := "no room to stand"
	for m in [0.5, 0.62, 0.74]:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.collision_mask = 1
		q.transform = Transform3D(Basis(), Vector3(front.x, foot + 0.85, front.z) + f * m)
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var r := PhysicsRayQueryParameters3D.create(Vector3(front.x, foot + 1.55, front.z) + f * m, front + f * 0.05, 1)
		if space.intersect_ray(r).is_empty():
			return ""
		why = "something before it"
	return why


# ------------------------------------------------------------------ boards
## Somebody meant to board the windows up and never came to it: every house of the supply runs has loose planks leaning on its front wall beside the door, there again every day
## (the owner, 2026-12-26: "I haven't even seen one"). The three nearest are on the map while the back door needs any (trips.gd::leads).
var boards: Interactable = null
var boards_why := ""


func _place_boards() -> void:
	if not spec.get("daily", false):
		return
	if boards != null and is_instance_valid(boards):
		boards.get_parent().queue_free()
	boards = null
	var day := _day
	for i in 12:                                             # (while a save loads nothing is solid yet)
		await Game.clock.tick
	if not is_inside_tree() or day != _day:
		return
	var at := {}
	for d in ["INT_Door_Front", "INT_Door_Back"]:
		for need in [6, 4]:                                    # (4: a sill or a trim breaks the wall behind them somewhere)
			if at.is_empty() and doors.has(d):
				at = _by_the_door(doors[d], need)
	if at.is_empty():
		boards_why = "nowhere to lean"
		return
	var n := (load(String(Game.item_info("barricade_boards")["model"])) as PackedScene).instantiate() as Node3D
	n.name = "LeaningBoards"
	house.add_child(n)
	var o: Vector3 = at["out"]
	var up := (Vector3.UP - o * 0.2).normalized()              # (their feet out from the wall)
	n.global_transform = Transform3D(Basis(up, (o + Vector3.UP * 0.2).normalized(), up.cross((o + Vector3.UP * 0.2).normalized())), (at["at"] as Vector3) + o * 0.17 + Vector3.UP * 0.7)
	boards = Interactable.attach(n, {"kind": "pickup", "label": Game.item_info("barricade_boards")["name"], "item_id": "barricade_boards", "state_key": "scav/%s/boards_d%d" % [house.name, day]})


## The foot of the front wall beside the door, with room to walk up to it: {at, out}.
func _by_the_door(door: Interactable, need: int) -> Dictionary:
	var shut: Transform3D = (door.target.get_parent() as Node3D).global_transform * door._base
	var box := Interactable.aabb_of(door.target)
	var mid: Vector3 = shut * box.get_center()
	var ax: Vector3 = ((shut.basis.x if box.size.x > box.size.z else shut.basis.z) * Vector3(1, 0, 1)).normalized()
	var o := ax.cross(Vector3.UP)
	if _inside(house.to_local(mid + o * 0.7)):
		o = -o
	var space := house.get_world_3d().direct_space_state
	var no: Array[RID] = [world.player.get_rid()]
	for b in door.target.find_children("*", "CollisionObject3D", true, false):
		no.append((b as CollisionObject3D).get_rid())
	no.append(door.get_rid())
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.4
	for low in [false, true]:                                  # (on the porch first, else on the ground beside it)
		for k in [1.0, -1.0, 1.3, -1.3, 1.6, -1.6, 2.0, -2.0, 2.5, -2.5, 3.0, -3.0, 3.6, -3.6, 4.2, -4.2]:
			var p: Vector3 = mid + ax * float(k) + o * 0.9
			var fl := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 2.4, 0), 1, no))
			if fl.is_empty() or (fl["normal"] as Vector3).y < 0.9 or (not low and (fl["position"] as Vector3).y < mid.y - 1.3):
				continue
			var y: float = (fl["position"] as Vector3).y
			var hits: Array = []
			for h in [0.25, 0.8, 1.25]:
				for side in [-0.16, 0.16]:
					var a := Vector3(p.x, y + float(h), p.z) + ax * float(side)
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, a - o * 1.6, 1, no))
					if not hit.is_empty() and (hit["normal"] as Vector3).dot(o) > 0.9:
						hits.append(a.distance_to(hit["position"]))
			if hits.size() < need or hits.max() - hits.min() > (0.12 if need == 6 else 0.2):
				continue
			var foot := Vector3(p.x, y, p.z) - o * float(hits.min())
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.collision_mask = 1
			q.exclude = no
			q.transform = Transform3D(Basis(), foot + o * 0.85 + Vector3(0, 0.85, 0))
			if space.intersect_shape(q, 1).is_empty():
				return {"at": foot, "out": o}
	return {}


func _place_loot() -> void:
	var shown := {}
	for e in _plan():
		_put(e)
		var res := Game.shelter_resource(String(e["l"]["item"]))
		if res in EATEN and not shown.has(res) and spec.get("daily", false) and not (loot[String(e["id"])] as Interactable).taken:
			shown[res] = true
			(e["c"] as Interactable).ajar()                      # (one of each stands a hand open: the eye finds the kitchen)


## Something more, in a cupboard of the right kind that has nothing in it yet (trips.gd): the same one again after a load. null: no room for it.
## `at`: the very drawer it was in (a load: nothing is solid yet, so it cannot be looked for again).
func add_find(id: String, item: String, key: String, at := "") -> Interactable:
	if loot.has(id):
		return loot[id]
	var info: Dictionary = Game.item_info(item)
	var c: Interactable = house.get_node_or_null(at) as Interactable if at != "" else null
	if c == null:
		c = _pick_container(item, "%s/%s" % [house.name, key], _loot_container.values())
	if c == null or String(info.get("model", "")) == "":
		return null
	_put({"l": {"id": id, "item": item, "model": info["model"], "label": info.get("name", item)}, "id": id, "c": c, "key": key})
	return loot[id]


func drop_find(id: String) -> void:
	if loot.has(id):
		var it: Interactable = loot[id]
		loot.erase(id)
		_loot_container.erase(id)
		if is_instance_valid(it):
			_items.erase(it.get_parent())
			it.get_parent().queue_free()


func _put(e: Dictionary) -> void:
	if true:
		var l: Dictionary = e["l"]
		var id := String(e["id"])
		var c: Interactable = e["c"]
		var part := c.get_parent() as Node3D             # the door leaf or drawer the Interactable sits on
		var piece := part.get_parent() as Node3D         # the piece's glTF root (door/drawer parent)
		var item := (load(String(l["model"])) as PackedScene).instantiate() as Node3D
		item.name = "Loot_" + id
		var a := Interactable.aabb_of(part)              # part-local box of the door / drawer
		if c.kind == "slide":
			# drawer: the item rides in the drawer box, on its floor
			part.add_child(item)
			# (in the part that comes out, on the linen of a bedroom drawer: on the floor of a deep one it lies hidden behind the front)
			item.position = Vector3(a.get_center().x, a.position.y + maxf(0.02, _linen_top(piece, a)), maxf(a.get_center().z, a.end.z - 0.19))
		else:
			# hinged door: the item stands on the cabinet floor / shelf behind the closed door, set back from it
			piece.add_child(item)
			var closed: AABB = c._base * a                   # piece-local, closed position (before any restored opening)
			var cab := String(piece.name).contains("MedicineCabinet")
			var back := 0.06 if cab else 0.24
			item.position = Vector3(closed.get_center().x, closed.position.y + 0.03, closed.position.z - back)
			if cab:
				item.position.z = maxf(closed.position.z - back, 0.02)
			if SHELF.has(String(part.name)):                 # (a fridge: on its shelf, not on the floor behind the crisper)
				item.position = SHELF[String(part.name)]
		var key := String(e["key"])
		_items.append(item)
		var it := Interactable.attach(item, {"kind": "pickup", "label": String(l.get("label", id)), "item_id": String(l["item"]),
			"story_flag": String(l.get("flag", "")), "state_key": key})
		if c.kind == "slide":
			# grow the pickup box up to the drawer's top so the player's ray meets the item before the drawer box
			var cs := it.get_child(0) as CollisionShape3D
			var bs := cs.shape as BoxShape3D
			var top := a.end.y - item.position.y + 0.04
			bs.size.y = maxf(bs.size.y, top)
			cs.position.y = bs.size.y * 0.5
		if c.kind != "slide":
			# cabinets have a solid collision box: stretch the pickup box forward to the (open) door plane so the
			# player's ray meets the item at the cabinet front, where one reaches in
			var closed_front: AABB = c._base * Interactable.aabb_of(part)
			var front := closed_front.end.z + 0.03 - item.position.z      # piece-local +z is the cabinet front
			var cs2 := it.get_child(0) as CollisionShape3D
			var bs2 := cs2.shape as BoxShape3D
			if front > bs2.size.z * 0.5:
				var back := cs2.position.z - bs2.size.z * 0.5
				bs2.size.z = front - back
				cs2.position.z = back + bs2.size.z * 0.5
		it.container = c
		for co in piece.find_children("*", "CollisionObject3D", true, false):
			it.los_ignore.append((co as CollisionObject3D).get_rid())
		it.collision_layer = 0
		it.used.connect(func(_b): looted.emit(id))
		loot[id] = it
		_loot_container[id] = c
