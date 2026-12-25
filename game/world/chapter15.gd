extends Node
class_name VeilChapter15
## THE VEIL - displayed CHAPTER 16 "What Remains", the finale (internal ids keep the file numbering: chapter15.gd,
## flags ch15_*, chapter_15_complete). Starts after "The Last Shelter" (flag chapter_14_complete), created by
## chapter14.gd. State: story flags + Game.world_state["ch15"]; the endings reached go to user://veil_endings.json.
##
## The old maintenance station by the road (a roadside refuge, nothing more): the people who made it out of the
## mill-worker house (never the dead, never whoever was left behind); the map; preparation from what was carried
## (treat, the refuge's last supplies, talks that remember trust and earlier choices) -> the plan -> the road west:
## a few finds (medicine, batteries, water, a last note about earlier escapes) -> the Colossus crosses the fields:
## first person, then cover to cover while it walks and looks (seen in the open: it reacts, the ground shakes, back to
## the last cover - a fair retry) -> the district: a Skitter on the roofs, a Hound up the road behind; the passage ->
## the rubble of Chapter 14's collapse, a gap -> the sealed doorway, open; the ancient passage beyond it (one
## mist-filled pocket to avoid) -> the great chamber: the symbols, the damaged seals, records of earlier containment,
## the stone structure, a shape behind it -> two control points and the final mechanism under falling stone -> the
## decision (ESCAPE / SEAL THE CHAMBER / SEND THE SURVIVORS AHEAD) -> ending A, B or C, the epilogue (from the real
## roster and states), THE VEIL, credits, THANK YOU FOR PLAYING, the menu. No chapter follows.

const STATE := "ch15"
const CHAPTER := 16
const A := "res://THE_VEIL_ASSETS_V2/"
const SKITTER_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const HOUND_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const COLOSSUS_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Colossus.tscn"
const HOUND_AI := preload("res://game/enemies/hound_ai.gd")
const ENDINGS_PATH := "user://veil_endings.json"
const ENDING_TITLES := {"A": "ENDING A  -  BEYOND THE MIST", "B": "ENDING B  -  THE SILENCE BELOW", "C": "ENDING C  -  WHAT REMAINS"}
# ---- the refuge: the maintenance station's office (facility-local of chapter12.gd)
const REFUGE_SPOTS := {"Eddie": Vector3(-2.6, 0.05, 2.2), "Ruth": Vector3(-2.4, 0.05, 4.4), "Sarah": Vector3(-0.6, 0.05, 5.0), "Marcus": Vector3(1.2, 0.05, 5.1)}
const REFUGE_PLAYER := Vector3(0.6, 0.1, 1.6)
const REFUGE_FINDS := [["water_bottle", Vector3(-3.3, 1.33, 5.2)], ["batteries", Vector3(-2.0, 0.05, 5.4)]]
# ---- the road west and the fields (world)
const ROUTE := [Vector3(-80.0, 0.2, -22.5), Vector3(-78.6, 0.2, -16.0), Vector3(-82.0, 0.2, -10.0), Vector3(-88.0, 0.2, 0.0), Vector3(-96.5, 0.2, -0.8), Vector3(-103.5, 0.2, -0.8), Vector3(-104.0, 0.2, 2.0)]   # round the pickup from Ch. 15
const FINDS := [["painkillers", Vector3(-84.6, 0.2, -5.0)], ["batteries", Vector3(-92.0, 0.2, 2.8)], ["water_bottle", Vector3(-100.5, 0.2, 0.6)],
	["last_note", Vector3(-96.0, 0.2, 3.6)]]
const COVERS := [Vector3(-104.0, 0.2, 2.0), Vector3(-107.0, 0.2, 6.8), Vector3(-110.5, 0.2, 12.4), Vector3(-114.0, 0.2, 18.0)]
const CROSS_END := Vector3(-121.0, 0.2, 31.0)
const COLOSSUS_X := -152.0
# ---- below: chapter13.gd's underground frame (U); this chapter adds the ancient passage and the great chamber
const GAP := Vector3(12.0, 0.0, 23.0)
const MIST_POCKET := [Vector3(18.0, 0.0, 51.0), 3.6]
const GREAT := Vector3(12.0, 0.0, 78.0)                  # the chamber's centre (x -6..30, z 62..96)
const SEAL := Vector3(12.0, 0.0, 86.0)
const CTRL_A := Vector3(-3.2, 0.0, 74.0)
const CTRL_B := Vector3(27.2, 0.0, 74.0)
const CTRL_C := Vector3(12.0, 0.0, 80.4)
const OUTER := Vector3(30.0, 0.0, 70.0)                 # the outer service tunnel (east wall), out to beyond the town
const LEVER_OFF := -32.0
const LEVER_ON := 35.0
const OUTER_END := Vector3(44.0, 0.0, 70.0)
const CLUES := {"symbols": [Vector3(-5.6, 2.0, 80.0), "Examine the Symbols"], "seals": [Vector3(8.5, 1.4, 82.2), "Examine the Damaged Seals"],
	"records": [Vector3(26.0, 1.0, 92.0), "Examine the Old Records"], "tunnel": [Vector3(29.2, 1.4, 70.0), "Look Down the Service Tunnel"]}
# ---- beyond the town: the fields south of the farmhouses, looking back north at Greyhaven
const BEYOND := Vector3(-104.0, 0.2, -104.0)
const BEYOND_SPOTS := {"Eddie": Vector3(-105.8, 0.2, -103.0), "Ruth": Vector3(-102.2, 0.2, -102.6), "Sarah": Vector3(-103.0, 0.2, -105.6), "Marcus": Vector3(-105.0, 0.2, -105.8)}

var world: Node
var c14: Node
var c13: Node
var c12: Node
var c10: Node
var c9: Node
var c8: Node
var p4: Node
var player: Node3D
var hud: Node
var below: Node3D
var its := {}
var props := {}
var colossus: Node3D
var col_anim: AnimationPlayer
var silhouette: MeshInstance3D
var seal_slab: Node3D
var outer_block: Node3D
var deep: Node3D                                   ## what is seen of the passage, the great chamber and the tunnel out (place_kit.gd)
var creatures: Array = []
var report := {"detections": 0, "retries": 0, "debris_hits": 0, "colossus_runs": 0, "ending_runs": 0, "chamber_runs": 0}
var _busy := {}
var _tick := 0.0
var _streams := {}
var _fog0 := -1.0
var _col_phase := "walk"
var _col_t := 0.0
var _last_cover := 0
var _danger_t := -1.0
var _debris_t := 0.0
var _menu: CanvasLayer


func begin(w: Node, chapter14: Node, restoring: bool) -> void:
	world = w
	c14 = chapter14
	c13 = c14.c13
	c12 = c14.c12
	c10 = c14.c10
	c9 = c14.c9
	c8 = c14.c8
	p4 = c14.p4
	player = w.player
	hud = w.hud
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"roster": present(), "talked": {}, "clues": {}, "controls": {}, "decision": "", "ending": "", "endings_seen": []}
	_streams = c13._streams
	_setup_refuge()
	_setup_road()
	_setup_below()
	var fresh := not Game.has_flag("ch15_started")
	if fresh:
		Game.set_flag("ch15_started")
		_opening.call_deferred()
	else:
		_apply()
	Game.refresh_objective()


## The map on the table (review note #67: the prompt said "the map" but there was nothing to see): a large sheet of the town laid on the table at the plan spot, the route inked on it, pinned at the corners,
## and a lamp over it. The sheet is drawn from the language table (make_chapter16_signs.py).
func _map_sheet() -> void:
	if get_node_or_null("C16_MapSheet") != null:
		return
	var at := F(Vector3(3.0, 0.0, 3.0))
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 3.0, 0), at - Vector3(0, 1.0, 0), 1))
	var y: float = (hit["position"] as Vector3).y if not hit.is_empty() else at.y + 0.9
	y = maxf(y, at.y + 1.055)                             # (the desk's collision box is lower than its top: the sheet lay inside the desk)
	var root := Node3D.new()
	root.name = "C16_MapSheet"
	add_child(root)
	root.global_position = Vector3(at.x, y + 0.012, at.z)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.96, 0.72)
	var m := StandardMaterial3D.new()
	m.albedo_texture = VeilLoc.tex("map")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.9
	qm.material = m
	q.mesh = qm
	q.rotation = Vector3(-PI * 0.5, 0, 0)
	root.add_child(q)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var pin := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.02
			sm.height = 0.04
			var pm := StandardMaterial3D.new()
			pm.albedo_color = Color(0.7, 0.1, 0.1)
			sm.material = pm
			pin.mesh = sm
			pin.position = Vector3(cx * 0.44, 0.02, cz * 0.32)
			root.add_child(pin)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 0.9
	lamp.omni_range = 4.0
	root.add_child(lamp)
	lamp.position = Vector3(0, 1.1, 0)


func st() -> Dictionary:
	return Game.world_state[STATE]


func present() -> Array:
	return c14.present()


func _node(k: String) -> Node3D:
	return c10._node(k)


func _health(k: String) -> String:
	return world.survivors.health(k) if world.survivors else "healthy"


func _trust(k: String) -> int:
	return world.survivors.trust(k) if world.survivors else 50


func F(p: Vector3) -> Vector3:
	return c12.L(p)


func UL(p: Vector3) -> Vector3:
	return c13.UL(p)


## Who speaks for the group: Eddie if he is here, else Ruth, else whoever is.
func voice() -> String:
	for k in ["Eddie", "Ruth", "Sarah", "Marcus"]:
		if k in present():
			return k
	return ""


func _second() -> String:
	for k in ["Ruth", "Sarah", "Marcus", "Eddie"]:
		if k in present() and k != voice():
			return k
	return voice()


## A shared scene's lines for whoever is actually here: "<base>" is written for Eddie and Ruth; "<base>_alt" has the
## same lines spoken by others when either is missing.
func _pick(base: String) -> String:
	if "Eddie" in present() and "Ruth" in present():
		return base
	return base + "_alt" if Dialogue.data.has(base + "_alt") else base


## The shared talk camera, with "@1"/"@2" speakers filled in from who is actually here.
func _tg(id: String, npcs: Array) -> void:
	await c9._talk_group(_cast(id), npcs)


func _cast(id: String) -> String:
	id = Dialogue.cast_id(id)                        # (the words for whoever was taken in: who.gd)
	var e: Dictionary = Dialogue.data.get(id, {})
	var lines: Array = e.get("lines", [])
	var here := present()
	var absent := func(sp: String) -> bool: return sp in ["Eddie", "Ruth", "Sarah", "Marcus"] and not (sp in here)
	if not lines.any(func(l): return String(l.get("speaker", "")).begins_with("@") or absent.call(String(l.get("speaker", "")))):
		return id
	var cast := {"@1": voice(), "@2": _second()}      # (only one left: they say both)
	var out := e.duplicate(true)
	var prev := ""
	for i in out["lines"].size():
		var l: Dictionary = out["lines"][i]
		var sp := String(l.get("speaker", ""))
		if cast.has(sp):
			l["speaker"] = cast[sp]
		elif absent.call(sp):
			# written for somebody who was left behind: another one who is here says it (not the one who has just spoken, nor the one who answers)
			var nxt := String(out["lines"][i + 1].get("speaker", "")) if i + 1 < out["lines"].size() else ""
			var free := here.filter(func(k): return k != prev and k != nxt)
			l["speaker"] = free[0] if not free.is_empty() else (here[0] if not here.is_empty() else "")
		prev = String(l["speaker"])
	Dialogue.data[id + "__cast"] = out
	return id + "__cast"


# ------------------------------------------------------------------ setup
func _setup_refuge() -> void:
	for i in REFUGE_FINDS.size():
		_pickup(REFUGE_FINDS[i][0], F(REFUGE_FINDS[i][1]), "ch15/refuge%d" % i)
	its["plan"] = c10._spot("C15_Plan", F(Vector3(3.0, 1.0, 3.0)), Vector3(1.6, 1.0, 1.6), _plan)
	its["supplies"] = c10._spot("C15_Supplies", F(Vector3(-3.4, 1.0, 5.3)), Vector3(0.9, 1.4, 0.9), _supplies)
	its["setout"] = c10._spot("C15_SetOut", F(c12.EXIT_DOOR + Vector3(0, 0, 0.35)), Vector3(1.4, 2.2, 0.5), _set_out)
	for k in ["Ruth", "Sarah", "Marcus"]:
		var it := Interactable.attach(_node(k), {"kind": "custom", "label": k + "_c15", "prompt_text": ""})
		it.used.connect(_talk.bind(k))
		its["talk_" + k] = it
	var e: Interactable = p4.its.get("npc_Eddie")
	if e:
		e.used.connect(_talk.bind("Eddie"))
		its["talk_Eddie"] = e


func _pickup(item: String, at: Vector3, key: String) -> void:
	var path := String(Game.item_info(item).get("model", ""))
	var ps := load(path) as PackedScene if path != "" else null
	if ps == null:
		return
	var n := ps.instantiate() as Node3D
	n.name = "C15_" + key.get_file()
	world.add_child(n)
	n.global_position = at
	var it := Interactable.attach(n, {"kind": "pickup", "label": Game.item_info(item).get("name", item), "item_id": item, "state_key": key})
	var cs := it.get_child(0) as CollisionShape3D
	(cs.shape as BoxShape3D).size = (cs.shape as BoxShape3D).size.max(Vector3(0.6, 0.5, 0.6))
	props[key] = n


func _setup_road() -> void:
	_map_sheet.call_deferred()
	for i in FINDS.size():
		_pickup(FINDS[i][0], FINDS[i][1], "ch15/find%d" % i)
	# cover: three cars between the road and the fields the Colossus crosses (west of each cover point)
	var cars := ["VEH_Sedan_Dusty", "VEH_Sedan_Damaged", "VEH_Pickup_Abandoned"]
	for i in range(1, COVERS.size()):
		var west := Vector3(-0.85, 0, -0.53)
		c13._solid("05_Vehicles/Abandoned_Variants/%s.glb" % cars[i - 1], "C15_Cover%d" % i, COVERS[i] + west * 2.4, atan2(-0.53, 0.85))


## Below: the rubble left by Chapter 14's collapse (a gap to squeeze through), the doorway open, and beyond it the
## ancient passage and the great chamber (stone, symbols, the structure, the controls, the outer tunnel).
func _setup_below() -> void:
	below = Node3D.new()
	below.name = "C15_Below"
	world.add_child(below)
	c13.doorway_slab.global_position = UL(c13.DOORWAY + Vector3(0, -4.2, 0))
	var thr := c13.under.get_node_or_null("Threshold") as CollisionObject3D
	if thr:
		thr.collision_layer = 0
	its["gap"] = c10._spot("C15_Gap", UL(GAP + Vector3(0, 1.2, 0)), Vector3(2.4, 2.2, 1.0), _squeeze)
	# the ancient passage (x 10..14, z 40..62), a mist pocket to its east (x 14..22, z 47..55)
	_b(Vector3(12.0, -0.2, 79.0), Vector3(44.0, 0.3, 80.0), "stone")                # (its top a hair under the other floors: it flickered / z-fought with them, review note #78)
	# (Chapter 14's black beyond the doorway is gone: what is there is there now)
	for v in c13.veil_shell + c13.veil_fog:
		if is_instance_valid(v):
			v.visible = false
	deep = VeilPlaces.put(below, "deep", Transform3D(Basis(), UL(Vector3.ZERO)))      # what is seen; the boxes here are what is run into
	_b(Vector3(9.85, 1.6, 51.0), Vector3(0.3, 3.2, 22.0), "stone")
	_b(Vector3(14.15, 1.6, 44.0), Vector3(0.3, 3.2, 8.0), "stone")
	_b(Vector3(14.15, 1.6, 58.5), Vector3(0.3, 3.2, 7.0), "stone")
	_b(Vector3(18.0, 1.6, 47.0), Vector3(8.0, 3.2, 0.3), "stone")
	_b(Vector3(18.0, 1.6, 55.0), Vector3(8.0, 3.2, 0.3), "stone")
	_b(Vector3(22.0, 1.6, 51.0), Vector3(0.3, 3.2, 8.0), "stone")
	_b(Vector3(16.0, 3.3, 51.0), Vector3(12.6, 0.3, 24.6), "stone")
	# the great chamber (x -6..30, z 62..96, 9 m high)
	for w in [[Vector3(2.0, 4.5, 62.0), Vector3(16.0, 9.0, 0.4)], [Vector3(22.0, 4.5, 62.0), Vector3(16.0, 9.0, 0.4)], [Vector3(12.0, 6.1, 62.0), Vector3(4.0, 5.8, 0.4)],
			[Vector3(12.0, 4.5, 96.0), Vector3(36.4, 9.0, 0.4)], [Vector3(-6.0, 4.5, 79.0), Vector3(0.4, 9.0, 34.0)],
			[Vector3(30.0, 4.5, 65.35), Vector3(0.4, 9.0, 6.7)], [Vector3(30.0, 4.5, 83.65), Vector3(0.4, 9.0, 24.7)], [Vector3(30.0, 5.9, 70.0), Vector3(0.4, 6.2, 2.6)]]:
		_b(w[0], w[1], "stone")
	_b(Vector3(12.0, 9.1, 79.0), Vector3(36.4, 0.3, 34.4), "stone")
	# the outer service tunnel (x 30..44, z 68.8..71.2): out beyond the town
	_b(Vector3(37.0, 1.4, 68.6), Vector3(14.0, 2.8, 0.3), "damp")
	_b(Vector3(37.0, 1.4, 71.4), Vector3(14.0, 2.8, 0.3), "damp")
	_b(Vector3(44.2, 1.4, 70.0), Vector3(0.3, 2.8, 3.0), "damp")
	_b(Vector3(37.0, 2.95, 70.0), Vector3(14.0, 0.3, 3.0), "damp")
	_b(Vector3(37.1, -0.15, 70.0), Vector3(14.6, 0.3, 3.0), "damp")      # its floor (none of the chamber floors reach x 30..44)
	outer_block = _b(Vector3(31.0, 1.4, 70.0), Vector3(0.6, 2.8, 2.6), "stone")
	VeilPlaces.put(outer_block, "rubble_plug", outer_block.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), true)
	outer_block.visible = false
	outer_block.collision_layer = 0
	# the structure: a huge stone block, cracked open; the seal stone that can close it
	_b(Vector3(5.5, 3.5, 88.0), Vector3(5.0, 7.0, 8.0), "stone")
	_b(Vector3(18.5, 3.5, 88.0), Vector3(5.0, 7.0, 8.0), "stone")
	_b(Vector3(12.0, 6.0, 88.0), Vector3(8.0, 2.0, 8.0), "stone")
	_b(Vector3(12.0, 3.0, 92.2), Vector3(8.0, 6.0, 0.4), "stone")
	seal_slab = _b(SEAL + Vector3(0, 2.5 + 4.6, 0), Vector3(8.0, 5.0, 0.6), "stone")
	var sm := _mdl("ANC_SealSlab.glb", UL(SEAL + Vector3(0, 2.5 + 4.6, 0)), PI)
	if sm:
		sm.reparent(seal_slab, true)
	_mdl("ANC_SealFrame.glb", UL(Vector3(12.0, 0.0, 84.6)), PI, Vector3(1.17, 0.74, 1.0))
	_bh(Vector3(12.0, 3.0, 88.6), Vector3(8.0, 6.0, 6.6))                             # the structure is SOLID inside: nobody walks into the empty box the mist comes from (review note #85)
	# the great chamber's carved pillars (collision under each)
	for pp in [Vector3(1.0, 0.0, 67.0), Vector3(23.0, 0.0, 67.0), Vector3(1.0, 0.0, 77.0), Vector3(23.0, 0.0, 77.0), Vector3(1.0, 0.0, 86.0), Vector3(23.0, 0.0, 86.0)]:
		_bh(pp + Vector3(0, 4.5, 0), Vector3(1.2, 9.0, 1.2))
		_mdl("ANC_Pillar.glb", UL(pp), 0.0)
	for p in [[Vector3(-5.69, 3.0, 70.0), Vector3(1, 0, 0), 1.4], [Vector3(-5.69, 2.4, 80.0), Vector3(1, 0, 0), 1.0], [Vector3(-5.69, 3.4, 90.0), Vector3(1, 0, 0), 1.6],
			[Vector3(29.69, 3.0, 80.0), Vector3(-1, 0, 0), 1.2], [Vector3(29.69, 3.4, 90.0), Vector3(-1, 0, 0), 1.4], [Vector3(12.0, 5.95, 83.69), Vector3(0, 0, -1), 1.6],
			[Vector3(2.0, 3.0, 95.69), Vector3(0, 0, -1), 1.2], [Vector3(22.0, 3.0, 95.69), Vector3(0, 0, -1), 1.2]]:
		c12._decal(UL(p[0]), p[1], p[2], Color(0.07, 0.06, 0.05, 1))
	for p in [Vector3(12.0, 7.5, 70.0), Vector3(0.0, 6.0, 80.0), Vector3(24.0, 6.0, 80.0), Vector3(12.0, 2.6, 50.0)]:
		var l: OmniLight3D = c12._light(UL(p), 0.5, 14.0, Color(0.7, 0.78, 0.95))
		l.reparent(below)
	for p in [[Vector3(-2.0, 3.0, 74.0), 0.6, 6.0], [Vector3(26.0, 3.0, 74.0), 0.6, 6.0], [Vector3(12.0, 3.4, 79.0), 0.6, 6.5], [Vector3(29.0, 2.5, 72.2), 0.7, 6.0], [Vector3(34.4, 2.1, 69.3), 0.7, 7.0],
			[Vector3(40.6, 2.1, 69.3), 0.7, 7.0]]:
		var la: OmniLight3D = c12._light(UL(p[0]), p[1], p[2], Color(0.75, 0.82, 0.95) if p[0].x < 28.0 else Color(1.0, 0.86, 0.64))
		la.reparent(below)
	# the shape behind the seal (dark, indistinct; never a model)
	silhouette = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 2.6
	cap.height = 7.5
	silhouette.mesh = cap
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.02, 0.02, 0.025, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silhouette.material_override = m
	below.add_child(silhouette)
	silhouette.global_position = UL(SEAL + Vector3(0, 3.6, 3.2))
	# mist: through the cracks, and the dangerous pocket
	var flow: CPUParticles3D = c13._mist_flow(UL(SEAL + Vector3(0, 2.0, 1.0)), Vector3(0, 0, -1))
	flow.emission_box_extents = Vector3(3.5, 2.0, 0.5)
	flow.reparent(below)
	VeilLowMist.fill(below, UL(MIST_POCKET[0]), Vector2(6.8, 6.8), 0.36, Color(0.82, 0.84, 0.86), 1.4)
	# props: the controls (existing utility props), old tools
	for c in [["A", CTRL_A, PI * 0.5, "old_lever"], ["B", CTRL_B, -PI * 0.5, "old_lever"], ["C", CTRL_C, PI, "old_wheel"]]:
		ctrl_models[c[0]] = VeilPlaces.put(below, c[3], Transform3D(Basis(Vector3.UP, c[2]), UL(c[1])), true)
	_controls_state()
	its["ctrl_A"] = c10._spot("C15_CtrlA", UL(CTRL_A + Vector3(0.4, 1.1, 0)), Vector3(0.9, 1.4, 1.4), _control.bind("A"))
	its["ctrl_B"] = c10._spot("C15_CtrlB", UL(CTRL_B + Vector3(-0.4, 1.1, 0)), Vector3(0.9, 1.4, 1.4), _control.bind("B"))
	its["ctrl_C"] = c10._spot("C15_CtrlC", UL(CTRL_C + Vector3(0, 1.1, -0.5)), Vector3(1.6, 1.6, 0.8), _control.bind("C"))
	its["outer"] = c10._spot("C15_Outer", UL(OUTER_END + Vector3(-0.8, 1.2, 0)), Vector3(0.6, 2.2, 2.4), _leave_tunnel)
	for k in CLUES:
		its["clue_" + k] = c10._spot("C15_Clue_" + k, UL(CLUES[k][0]), Vector3(1.2, 1.4, 1.2), _examine.bind(k))


func _b(p: Vector3, size: Vector3, mat: String) -> StaticBody3D:
	return VeilPlaces.undraw(c12._box(below, "C15", UL(p), size, mat)) as StaticBody3D


## Standing places for people: for each name, the nearest spot to its anchor where the floor is clear of anything solid (the real collision: furniture, walls,
## pedestals, pillars, the models above), not within `keep`'s radii of the player's own spot, and at least `gap` metres from the others already placed.
## `to_world` turns a point of the anchors' frame into a world point (F for the station, UL for below, the identity in the fields). Returns name -> point in that frame.
func _free_spots(names: Array, anchors: Dictionary, to_world: Callable, keep := [], gap := 1.5, span := 3.2) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.5
	q.shape = cap
	q.collision_mask = 1
	var out := {}
	var taken: Array = []
	for k in names:
		var a: Vector3 = anchors[k]
		var best := Vector3.INF
		var best_d := 1e9
		var x := -span
		while x <= span:
			var z := -span
			while z <= span:
				var pt := a + Vector3(x, 0.0, z)
				var d := Vector2(x, z).length()
				if d < best_d and d <= span:
					var ok := true
					for o in taken:
						if Vector2(pt.x - o.x, pt.z - o.z).length() < gap:
							ok = false
					for kp in keep:
						if Vector2(pt.x - kp[0].x, pt.z - kp[0].z).length() < float(kp[1]):
							ok = false
					if ok:
						q.transform = Transform3D(Basis(), to_world.call(pt + Vector3(0, 0.95, 0)))
						for h in space.intersect_shape(q, 6):
							if not (h["collider"] is VeilSurvivorBody) and h["collider"] != player:
								ok = false
					if ok:
						best = pt
						best_d = d
				z += 0.3
			x += 0.3
		if best.is_finite():
			out[k] = best
			taken.append(best)
		else:
			out[k] = a                                   # (nothing clear within reach: where it was meant to be)
			taken.append(a)
	report["free_spots"] = int(report.get("free_spots", 0)) + out.size()
	return out


const PROPS := "res://game/prototypes/story_props/"
var ctrl_models := {}                               ## "A" / "B" / "C" -> the control's model (lever or wheel)


## A solid that is not drawn (the model over it is): the collision stays.
func _bh(p: Vector3, size: Vector3) -> StaticBody3D:
	var b := _b(p, size, "stone")
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	return b


## A model in the chamber (world position, yaw, scale), under `below`.
func _mdl(file: String, at: Vector3, yaw := 0.0, sc := Vector3.ONE) -> Node3D:
	var ps := load(PROPS + file) as PackedScene
	if ps == null:
		return null
	var o := ps.instantiate() as Node3D
	below.add_child(o)
	o.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(sc), at)
	return o


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply() -> void:
	for k in ["Eddie", "Ruth", "Sarah", "Marcus"]:
		_node(k).visible = k in present()
	if Game.has_flag("ch15_gap_cleared"):
		c13.collapse_block.global_position = UL(c13.COLLAPSE + Vector3(-1.6, 0, 0))
	if Game.has_flag("ch15_in_passage") and below != null:
		_build_rubble_wall()
	if not Game.has_flag("ch15_set_out"):
		_place_refuge()
	elif Game.has_flag("ch15_chamber_reached"):
		_place_in_chamber.call_deferred()
	else:
		for k in present():
			c9._start_follow(k)
			c12._rejoin.call_deferred(k)
		_slow_injured()
	for k in st().get("controls", {}):
		_control_done_look(String(k))
	if Game.has_flag("ch15_set_out") and not Game.has_flag("ch15_crossed") and Game.has_flag("ch15_colossus_seen"):
		_spawn_colossus()
		_col_phase = "walk"
	if Game.has_flag("ch15_in_passage"):
		_set_fog(false)
	elif Game.has_flag("ch15_set_out"):
		_set_fog(true, 0.8)
	if Game.has_flag("ch15_decided"):
		# (only without the decision checkpoint: Game._finale_rollback normally restores it whole)
		var done := String(st().get("ending", ""))
		var seen: Array = st().get("endings_seen", [])
		if done != "" and Game.has_flag("chapter_15_complete") and not (done in seen):
			seen.append(done)
		st()["endings_seen"] = seen
		st()["ending"] = ""
		Game.flags.erase("chapter_15_complete")
		# (QA-001) a save made after the choice but before its ending finished: the ending's sequence state is not
		# saved, so go back to the moment of the decision (roster, trust and earlier choices untouched).
		for f in ["ch15_decided", "ch15_choice_a", "ch15_choice_b", "ch15_choice_c", "ch15_ended"]:
			Game.flags.erase(f)
		st()["decision"] = ""
		st()["epilogue"] = []
		_set_fog(false)
		_back_in.call_deferred()
	if Game.has_flag("ch15_mechanism_done") and not Game.has_flag("ch15_decided"):
		_decide.call_deferred()
	_refresh_prompts()
	_guide()


## (QA-001 fallback) Outside after an ending's last scene: back into the chamber, by its entrance (after the world
## has put the player where the save had them).
func _back_in() -> void:
	for f in 3:
		await Game.clock.tick
	if player.global_position.distance_to(UL(GREAT)) > 40.0:
		player.global_position = UL(GREAT + Vector3(0.0, 0.1, -12.5))
		player.velocity = Vector3.ZERO


## A load in the great chamber (the decision checkpoint): the group stands by its entrance. The chamber was only
## just built, so this waits for the physics world to know its floor (else every placement is refused).
func _place_in_chamber() -> void:
	for f in 3:
		await Game.clock.tick
	var cn: Array = present().duplicate()
	var ca := {}
	var ci := 0
	for k in cn:
		ca[k] = GREAT + Vector3(-2.4 + 1.6 * ci, 0.0, -12.5)
		ci += 1
	var cs := _free_spots(cn, ca, UL, [], 1.3, 2.4)
	for k in cn:
		(c9.follows[k] as VeilCompanionFollow).stop()
		c9.c5._reparent(_node(k), world)
		world.place_survivor(_node(k), UL(cs[k]))
	for k in present():
		c9._start_follow(k)
	_slow_injured()


## The rescued Noah (null when the storyline went on without the rescue).
func _noah_node() -> Node3D:
	if not Game.has_flag("ch12_noah_found") or c12 == null or c12.get("noah") == null:
		return null
	var n: Variant = c12.noah.get("noah")
	return n as Node3D if n != null and is_instance_valid(n) else null


## Noah's last lines of each ending (B5): the reunion or the grief, the way on, the knock he does not repeat.
func _noah_end(ending: String) -> void:
	var nn := _noah_node()
	if nn == null:
		return
	var id := ""
	match ending:
		"A":
			id = "c15_end_a_noah_lost" if Game.has_flag("ch9_marcus_lost") else ("c15_end_a_noah_alive" if "Marcus" in present() else "c15_end_a_noah_left")
		"B":
			id = "c15_end_b_next"
		"C":
			id = "c15_end_c_noah"
	if id != "":
		await _tg(id, [nn, _node(voice())])


## Ending C: the protagonist taps three short and one long on the stone; after a silence, three short and one long answer, faint, from beyond it.
func _knock_motif() -> void:
	var at := player.global_position
	for i in 4:
		await get_tree().create_timer(0.3 if i < 3 else 0.7, false).timeout
		Sfx.play("door_close", at, 0.0, 2.0 if i < 3 else 1.1)
	Dialogue.say("c15_knock", false, true)
	await get_tree().create_timer(2.6, false).timeout
	for i in 4:
		await get_tree().create_timer(0.35 if i < 3 else 0.8, false).timeout
		Sfx.play("door_close", UL(SEAL + Vector3(0, 1.0, 14.0)), -12.0, 1.5 if i < 3 else 0.9)
	while Dialogue.is_busy():
		await Game.clock.frame


func _place_refuge() -> void:
	var nn := _noah_node()
	if nn != null:
		c9.c5._reparent(nn, world)
		nn.visible = true
		world.place_survivor(nn, F(REFUGE_SPOTS.get("Sarah", REFUGE_SPOTS["Eddie"]) + Vector3(0.9, 0.0, 0.5)))
		var na = world.animators.get("Noah")
		if na:
			na.set_mood("calm")
	for k in present():
		(c9.follows[k] as VeilCompanionFollow).stop()
		c9.c5._reparent(_node(k), world)
		_node(k).visible = true
		world.place_survivor(_node(k), F(REFUGE_SPOTS[k]))
		var a = world.animators.get(k)
		if a:
			a.set_mood("scared" if _health(k) != "healthy" else "calm")
	_refine_refuge.call_deferred()


## Once the physics world knows the office (the first frames after it is built it knows nothing): each person to a clear spot near their post, spaced apart.
func _refine_refuge() -> void:
	for f in 3:
		await Game.clock.tick
	if Game.has_flag("ch15_set_out"):
		return
	var names: Array = present().duplicate()
	var anchors := {}
	for k in names:
		anchors[k] = REFUGE_SPOTS[k]
	var nn := _noah_node()
	if nn != null:
		names.append("Noah")
		anchors["Noah"] = REFUGE_SPOTS.get("Sarah", REFUGE_SPOTS["Eddie"]) + Vector3(0.9, 0.0, 0.5)
	var spots := _free_spots(names, anchors, F, [[REFUGE_PLAYER, 1.2]], 1.6, 2.6)
	for k in names:
		var n: Node3D = nn if k == "Noah" else _node(k)
		if n != null:
			world.place_survivor(n, F(spots[k]))
			var a = world.animators.get(k)
			if a:
				a.face_towards(F(Vector3(0.0, 1.5, 3.0)))
	report["refuge_spots"] = spots.size()


func _slow_injured() -> void:
	for k in present():
		var f: VeilCompanionFollow = c9.follows[k]
		match _health(k):
			"serious":
				f.walk_speed = 1.3
				f.run_speed = 2.8
			"injured":
				f.walk_speed = 1.7
				f.run_speed = 3.6


func _setp(k: String, t: String) -> void:
	var it: Interactable = its.get(k)
	if it:
		it.prompt_text = t
		it.collision_layer = 8 if t != "" else 0


func _refresh_prompts() -> void:
	var prep: bool = Game.has_flag("ch15_opening_done") and not Game.has_flag("ch15_set_out")
	_setp("supplies", "[E] Check What We Carried" if prep else "")
	_setp("plan", "[E] Study the Map Together" if prep and not Game.has_flag("ch15_plan_done") else "")
	_setp("setout", "[E] Set Out" if prep and Game.has_flag("ch15_plan_done") else "")
	for k in ["Eddie", "Ruth", "Sarah", "Marcus"]:
		var on: bool = prep and k in present() and not st().get("talked", {}).get(k, false)
		_setp("talk_" + k, ("[E] Talk to " + k) if on else "")
	_setp("gap", "")                                         # (no prompt: crouch through the hole; review note #75)
	var ch := Game.has_flag("ch15_chamber_reached") and not Game.has_flag("ch15_decided")
	var c: Dictionary = st().get("controls", {})
	_setp("ctrl_A", "[E] Pull the Old Lever" if ch and not c.has("A") else "")
	_setp("ctrl_B", "[E] Pull the Second Lever" if ch and not c.has("B") else "")
	_setp("ctrl_C", "[E] Turn the Seal Wheel" if ch and c.has("A") and c.has("B") and not c.has("C") else "")
	var seen: Dictionary = st().get("clues", {})
	for k in CLUES:
		_setp("clue_" + k, ("[E] " + String(CLUES[k][1])) if Game.has_flag("ch15_chamber_reached") and not seen.get(k, false) and not _busy.get("final", false) else "")
	_setp("outer", "[E] Climb Out" if _busy.get("outer_open", false) else "")


func _guide() -> void:
	var t: Variant = null
	var label := ""
	var p := player.global_position
	if Game.has_flag("ch15_decided") and _busy.get("final", false) and not Game.has_flag("ch15_ended"):
		# after the choice there is always ONE marked thing to do (review note #86: nothing said what to do next, and the player was stuck)
		if _busy.get("outer_open", false):
			t = UL(OUTER_END + Vector3(0, 1.2, 0))
			label = "SERVICE TUNNEL - GO"
		elif _busy.get("seal_mode", false):
			t = UL((CTRL_A if int(st().get("seal_steps", 0)) == 0 else CTRL_B) + Vector3(0, 1.2, 0))
			label = "FIRST LEVER - PULL IT" if int(st().get("seal_steps", 0)) == 0 else "SECOND LEVER - PULL IT"
		if hud.has_method("set_marker"):
			hud.set_marker(t, label)
		return
	if not Game.has_flag("ch15_opening_done"):
		pass
	elif not Game.has_flag("ch15_plan_done"):
		t = F(Vector3(3.0, 1.2, 3.0))
		label = "THE MAP"
	elif not Game.has_flag("ch15_set_out"):
		t = F(c12.EXIT_DOOR)
		label = "SET OUT"
	elif not Game.has_flag("ch15_colossus_seen"):
		# (QA-010) progress along the road only goes forward: the waypoint reached (or the nearest, after a load)
		if _route_i < 0:
			var best := INF
			for j in ROUTE.size():
				var dj := Vector2(p.x - ROUTE[j].x, p.z - ROUTE[j].z).length()
				if dj < best:
					best = dj
					_route_i = j
		for j in range(ROUTE.size() - 1, _route_i, -1):
			if Vector2(p.x - ROUTE[j].x, p.z - ROUTE[j].z).length() < 6.0:
				_route_i = j
				break
		t = ROUTE[mini(_route_i + 1, ROUTE.size() - 1)] + Vector3(0, 1.2, 0)
		label = "THE OLD DISTRICT"
	elif not Game.has_flag("ch15_crossed"):
		t = (COVERS[mini(_last_cover + 1, COVERS.size() - 1)] if _last_cover < COVERS.size() - 1 else CROSS_END) + Vector3(0, 1.0, 0)
		label = "NEXT COVER"
	elif not Game.has_flag("ch15_in_passage"):
		t = c13.D(c13.PASSAGE)
		label = "THE PASSAGE"
	elif not Game.has_flag("ch15_gap_cleared"):
		t = UL(GAP + Vector3(0, 1.2, 0))
		label = "GAP IN THE RUBBLE"
	elif not Game.has_flag("ch15_chamber_reached"):
		t = UL(GREAT + Vector3(0, 1.4, -10.0))
		label = "THE GREAT CHAMBER"
	elif not Game.has_flag("ch15_mechanism_done"):
		var c: Dictionary = st().get("controls", {})
		t = UL((CTRL_A if not c.has("A") else (CTRL_B if not c.has("B") else CTRL_C)) + Vector3(0, 1.2, 0))
		label = "FIRST LEVER" if not c.has("A") else ("SECOND LEVER" if not c.has("B") else "SEAL WHEEL")
	if hud.has_method("set_marker"):
		hud.set_marker(t, label)


# ------------------------------------------------------------------ scene 1: nowhere left to run
func _opening() -> void:
	_busy["opening"] = true
	_hold(true)
	await hud.fade_to(1.0, 0.8)
	_place_refuge()
	player.global_position = F(REFUGE_PLAYER)
	player.velocity = Vector3.ZERO
	var v: Vector3 = _node(voice()).global_position - player.global_position
	player.set_yaw_pitch(atan2(-v.x, -v.z), -0.15)
	c12._set_power(true, true)
	await hud.chapter_present(CHAPTER, "THE OLD MAINTENANCE STATION  -  A FEW HOURS LATER")
	_play("clank", F(Vector3(20, 4, -30)), 0.0)
	_hold(false)
	await _tg(_pick("c15_open"), [_node(voice()), _node(_second())])
	await _tg("c15_map_under" if "Eddie" in present() else "c15_map_under_alt", [_node(voice())])
	if _noah_node() != null and "Marcus" in Game.world_state.get("ch14", {}).get("missing", []):
		await _tg("c15_noah_left", [_noah_node()])
	Game.set_flag("ch15_opening_done")
	_busy["opening"] = false
	world.save_checkpoint("chapter16_start")
	_refresh_prompts()
	_guide()


func _supplies(_b: Node) -> void:
	if _busy.get("supplies", false) or Game.has_flag("ch15_set_out"):
		return
	_busy["supplies"] = true
	while is_inside_tree():
		var c: Dictionary = c14._counts()
		var text := "WHAT WE CARRIED  -  food %d   water %d   painkillers %d   flashlight spares %d" % [c.food, c.water, c.painkillers, c.batteries]
		var ev := []
		for id in ["underground_records", "ancient_rubbing", "maintenance_log", "checkpoint_note", "noahs_message", "last_note"]:
			if Game.has_item(id):
				ev.append(Game.item_info(id).get("name", id))
		text += "\nEvidence: " + (", ".join(ev) if not ev.is_empty() else "none")
		for k in present():
			text += "\n%s  -  %s" % [k, world.survivors.HEALTH_TEXT[_health(k)] if world.survivors else "Healthy"]
		var opts := []
		var acts := []
		for k in present():
			if _health(k) in ["injured", "serious"] and c.painkillers > 0:
				opts.append("Treat %s (1 painkiller)" % k)
				acts.append(["treat", k])
		if c.food + c.water > 0 and not st().get("shared", false):
			opts.append("Share out food and water")
			acts.append(["share", ""])
		opts.append("Done")
		acts.append(["done", ""])
		var i: int = await p4.choice.ask(text, opts, player)
		var a: Array = acts[clampi(i, 0, acts.size() - 1)] if i >= 0 else ["done", ""]
		if a[0] == "treat":
			Game.remove_item("painkillers")
			world.survivors.set_health(a[1], "recovering" if _health(a[1]) == "injured" else "injured")
			world.survivors.award("ch15_treated:%s:%s" % [a[1], _health(a[1])], {a[1]: 5})
			Sfx.play("pickup", player.global_position, -8.0)
		elif a[0] == "share":
			st()["shared"] = true                      # a meal before the road: one food and one water, morale up
			for id in ["canned_food", "energy_snack", "chocolate_bar"]:
				if Game.has_item(id):
					Game.remove_item(id)
					break
			for id in ["water_bottle", "cola_bottle"]:
				if Game.has_item(id):
					Game.remove_item(id)
					break
			if world.survivors:
				world.survivors.award("ch15_shared", {}, 6)
			Dialogue.say("c15_shared", false, true)
		else:
			break
	_busy["supplies"] = false
	_refresh_prompts()


## A short talk that remembers: trust, injuries, Chapter 15's door and fence, Noah's actual status (never found).
func _talk_id(k: String) -> String:
	match k:
		"Eddie":
			return "c15_talk_Eddie" if _trust("Eddie") >= 45 else "c15_talk_Eddie_low"
		"Ruth":
			return "c15_talk_Ruth" if _trust("Ruth") >= 45 else "c15_talk_Ruth_low"
		"Sarah":
			if String(Game.world_state.get("ch14", {}).get("rescue", "")) == "saved" and String(Game.world_state.get("ch14", {}).get("rescue_target", "")) == "Sarah":
				return "c15_talk_Sarah_saved"
			return "c15_talk_Sarah_hurt" if _health("Sarah") in ["injured", "serious"] else "c15_talk_Sarah"
		"Marcus":
			return ("c15_talk_Marcus_back" if String(Game.world_state.get("ch14", {}).get("separation", "")) == "went_back" else "c15_talk_Marcus") + ("_noah" if _noah_node() != null else "")
	return ""


func _talk(_b: Node, k: String) -> void:
	if Game.has_flag("ch15_set_out") or st().get("talked", {}).get(k, false) or world.conversing or not Game.has_flag("ch15_opening_done"):
		return
	var t: Dictionary = st().get("talked", {})
	t[k] = true
	st()["talked"] = t
	_refresh_prompts()
	await _tg(_talk_id(k), [_node(k)])


func _plan(_b: Node) -> void:
	if Game.has_flag("ch15_plan_done") or _busy.get("plan", false):
		return
	_busy["plan"] = true
	var npcs: Array = [_node(_second()), _node(voice())]
	if _noah_node() != null:
		await _tg("c15_why_below", [_noah_node(), _node(voice())])        # why go back down (B5)
	await _tg(_pick("c15_plan"), npcs)
	if Game.has_item("ancient_rubbing"):
		await _tg("c15_plan_evidence", [_node(voice())])
	Game.set_flag("ch15_plan_done")
	_busy["plan"] = false
	_refresh_prompts()
	_guide()


func _set_out(_b: Node) -> void:
	if not Game.has_flag("ch15_plan_done") or Game.has_flag("ch15_set_out") or _busy.get("door", false):
		return
	_busy["door"] = true
	_hold(true)
	await hud.fade_to(1.0, 0.5)
	player.global_position = c12.OUTSIDE_SPOT
	player.set_yaw_pitch(0.0, 0.0)
	var out_names: Array = present().duplicate()
	var out_anchors := {}
	var oi := 0
	for k in out_names:
		out_anchors[k] = c12.OUTSIDE_SPOT + Vector3(-1.6 + 1.1 * oi, 0.0, 1.8 + 0.5 * (oi % 2))
		oi += 1
	var out_spots := _free_spots(out_names, out_anchors, func(v): return v, [[c12.OUTSIDE_SPOT, 1.4]], 1.3, 2.4)
	for k in out_names:
		world.place_survivor(_node(k), out_spots[k])
	Game.set_flag("ch15_set_out")
	for k in present():
		c9._start_follow(k)
	_slow_injured()
	_set_fog(true, 0.8)
	await get_tree().create_timer(0.4, false).timeout
	await hud.fade_to(0.0, 0.7)
	_hold(false)
	_busy["door"] = false
	if Game.has_flag("vehicle_repaired"):
		Dialogue.say("c15_no_car_rode" if Game.has_flag("ch10_rode") else "c15_no_car", false, true)       # the repaired car is still at the supermarket lot: on foot
	_refresh_prompts()
	_guide()


# ------------------------------------------------------------------ stakes: a player who stops is found
## Out on the road, the fields and the district the Colossus is looking for them. Keep moving (or take cover and move on) and it only walks the fields; stand
## still and it turns, calls, closes in and puts its eye on them: after the last warning it takes them (the death scene, then RETRY from the last checkpoint).
const STALL_WARN := 14.0               ## seconds without moving about: the first warning
const STALL_COMES := 22.0              ## it starts walking at them
const STALL_KILLS := 8.0               ## seconds from the beam to the end, unless they run
var _stall_t := 0.0
var _stall_pos := Vector3.ZERO
var _stall_stage := 0
var _beam_t := 0.0


func _stall_tick(delta: float) -> void:
	if player == null or not Game.has_flag("ch15_set_out") or Game.has_flag("ch15_in_passage") or Game.has_flag("ch15_ended") \
			or not player.controls_enabled or Dialogue.is_busy() or world.conversing or _busy.get("colossus", false) or player.health <= 0.0:
		_stall_t = 0.0
		return
	var p := player.global_position
	if Vector2(p.x - _stall_pos.x, p.z - _stall_pos.z).length() > 3.0:
		_stall_pos = p
		if _stall_stage > 0:
			_stall_release()
		_stall_t = 0.0
		return
	_stall_t += delta
	if _stall_stage == 0 and _stall_t > STALL_WARN:
		_stall_stage = 1
		report["stall_warnings"] = int(report.get("stall_warnings", 0)) + 1
		_hint("KEEP MOVING - it has turned toward you.")
		c12._shake(1.2, 0.03)
		_play("deep", p + Vector3(-30, 0, 0), 6.0)
	elif _stall_stage == 1 and _stall_t > STALL_COMES:
		_stall_stage = 2
		_busy["stalk"] = true
		_spawn_colossus()
		if colossus != null:
			colossus.visible = true
			var away := Vector3(-1, 0, 0.4).normalized()
			colossus.global_position = Vector3(p.x, 0.15, p.z) + away * 70.0
		_col_play("Walk_Heavy")
		Sfx.play("colossus_call", p + Vector3(-40, 12, 0), 8.0, 0.75)
		_hint("IT'S COMING - RUN!")
	elif _stall_stage >= 2 and colossus != null and is_instance_valid(colossus):
		var to := Vector3(p.x, 0.15, p.z)
		var d := to - colossus.global_position
		colossus.rotation.y = atan2(d.x, d.z)
		colossus.global_position = colossus.global_position.move_toward(to, 5.0 * delta)
		if _stall_stage == 2 and d.length() < 22.0:
			_stall_stage = 3
			_beam_t = 0.0
			if colossus.has_meta("tripod"):
				var tc: VeilTripodColossus = colossus.get_meta("tripod")
				tc.eye.target = player.camera
				tc.eye.max_angle = PI
				tc.eye.level = 1.5
				tc.eye.beam_on = true
				tc.eye.show_eye(0.4)
				tc.eye.through_fog = false                               # (he can still run: walls hide it from him)
				tc.eye.open_eye(0.15)
			_col_play("Attack_Heavy")
			_hint("IT HAS FOUND YOU - MOVE!")
		if _stall_stage == 3:
			_beam_t += delta
			c12._shake(0.2, 0.02 + 0.01 * _beam_t)
			if _beam_t > STALL_KILLS or d.length() < 6.0:
				_stall_stage = 4
				report["stall_deaths"] = int(report.get("stall_deaths", 0)) + 1
				player.damage(9999.0, colossus.global_position)             # the world's death scene plays; RETRY loads the last checkpoint


## They moved: it loses them, turns back to its fields.
func _stall_release() -> void:
	_stall_stage = 0
	_stall_t = 0.0
	_hint("")
	if _busy.get("stalk", false):
		_busy["stalk"] = false
		if colossus != null and is_instance_valid(colossus):
			if colossus.has_meta("tripod"):
				var tc: VeilTripodColossus = colossus.get_meta("tripod")
				tc.eye.beam_on = false
				tc.eye.level = 1.0
				tc.eye.hide_eye(0.4)
			colossus.global_position = Vector3(COLOSSUS_X, 0.15, colossus.global_position.z)   # back to the fields it was crossing
			_col_play("Walk_Heavy")


# ------------------------------------------------------------------ the road, the Colossus
func _road_tick(delta: float) -> void:
	if not Game.has_flag("ch15_set_out") or Game.has_flag("ch15_crossed"):
		return
	var p := player.global_position
	if not Game.has_flag("ch15_colossus_seen") and p.distance_to(COVERS[0]) < 5.0 and not Dialogue.is_busy() and not world.conversing \
			and not _busy.get("colossus", false):
		_colossus_reveal()
	if Game.has_flag("ch15_colossus_seen") and not _busy.get("colossus", false) and not _busy.get("stalk", false):
		_crossing_tick(delta)


func _spawn_colossus() -> void:
	if colossus != null:
		return
	if VeilMeshyNpcs.tripod_enabled():                     # the Meshy tripod (60 m); its walk matches the 1.3 m/s the field crossing uses
		colossus = VeilTripodColossus.make_holder(world, 60.0, 0.15)
		colossus.name = "C15_Colossus"
		colossus.global_position = Vector3(COLOSSUS_X, 0.15, -18.0)
		colossus.rotation.y = 0.0
		col_anim = null
		_col_play("Walk_Heavy")
		return
	colossus = (load(COLOSSUS_PATH) as PackedScene).instantiate() as Node3D
	colossus.name = "C15_Colossus"
	world.add_child(colossus)
	if colossus is CollisionObject3D:
		(colossus as CollisionObject3D).collision_layer = 0
		(colossus as CollisionObject3D).collision_mask = 0
	colossus.set_physics_process(false)
	var model := colossus.get_node_or_null("Model") as Node3D
	if model:
		model.scale = Vector3.ONE * float(world.COLOSSUS_SCALE)
	VeilCreatureLook.apply_colossus(colossus, 0.15)
	colossus.global_position = Vector3(COLOSSUS_X, 0.15, -18.0)
	colossus.rotation.y = 0.0                         # walking +Z (north), across the fields west of the road
	col_anim = colossus.get_node_or_null(String(colossus.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer
	_col_play("Walk_Heavy")


func _col_play(n: String) -> void:
	if colossus != null and colossus.has_meta("tripod"):
		(colossus.get_meta("tripod") as VeilTripodColossus).play_old(n, 0.58)     # 0.58 x 60 m: 1.3 m/s on the ground
		return
	if col_anim and col_anim.has_animation(n) and col_anim.current_animation != n:
		col_anim.play(n, 0.6)


## First person: the ground trembles, the deep call, the view is turned and drawn up a leg into the mist; then cover.
func _colossus_reveal() -> void:
	_busy["colossus"] = true
	report["colossus_runs"] += 1
	world.save_checkpoint("chapter16_colossus")
	Game.set_flag("ch15_colossus_seen")
	_hold(true)
	_spawn_colossus()
	for k in present():
		(c9.follows[k] as VeilCompanionFollow).stop()
	c12._shake(2.0, 0.03)
	Sfx.play("colossus_call", colossus.global_position + Vector3(0, 12, 0), 6.0, 0.8)
	Sfx.play_music(Sfx.MUSIC_COLOSSUS, false, -6.0, 0.6, Sfx.MUSIC_GAMEPLAY)
	_materialize(true)                                           # it shifts into this world out of its own (review note #72)
	var cam: Camera3D = player.camera
	var far0 := cam.far
	cam.far = maxf(far0, 400.0)
	var fov0 := cam.fov
	await c8._turn_to(colossus.global_position + Vector3(0, 4.0, 10.0), 1.8)
	var tz := create_tween()
	tz.tween_property(cam, "fov", fov0 * 0.6, 2.4).set_trans(Tween.TRANS_SINE)
	var tw := create_tween()
	tw.tween_property(colossus, "global_position", colossus.global_position + Vector3(0, 0, 6.0), 3.0)
	Sfx.play("colossus_step", colossus.global_position, 6.0, 0.7)
	await tz.finished
	await c8._turn_to(colossus.global_position + Vector3(0, 22.0, 12.0), 2.2)
	report["colossus_in_view"] = cam.is_position_in_frustum(colossus.global_position + Vector3(0, 8.0, 6.0))
	await get_tree().create_timer(0.8, false).timeout
	var tb := create_tween()
	tb.tween_property(cam, "fov", fov0, 0.8)
	await tb.finished
	cam.fov = fov0
	cam.far = far0
	await _tg(_pick("c15_colossus"), [_node(voice())])
	for k in present():
		c9._start_follow(k)
	_hold(false)
	_busy["colossus"] = false
	_col_phase = "walk"
	_col_t = 7.0
	_last_cover = 0
	_hint("Cover to cover. Move while it walks; stay down when it stops and looks.")


func _cover_index(p: Vector3) -> int:
	for i in COVERS.size():
		if Vector2(p.x - COVERS[i].x, p.z - COVERS[i].z).length() < 2.6:
			return i
	return -1


## It walks (safe to move), then stops and looks over the fields (exposed = seen). Seen: it reacts, the ground
## shakes, three seconds to get back into cover - or it is back to the last cover (fade; a little hurt).
func _crossing_tick(delta: float) -> void:
	if colossus == null or world.player_held():
		return
	var p := player.global_position
	var ci := _cover_index(p)
	if ci > _last_cover:
		_last_cover = ci
	if Vector2(p.x - CROSS_END.x, p.z - CROSS_END.z).length() < 4.0 or p.z > CROSS_END.z - 1.0:
		_crossed()
		return
	_col_t -= delta
	if _col_phase == "walk":
		colossus.global_position += Vector3(0, 0, 1.3 * delta)
		if _col_t <= 0.0:
			_col_phase = "look"
			_col_t = 5.0
			_col_play("Alert")
			_eye(true)                                                  # its light comes ON and sweeps the field: that is how you know it is looking (review note #73)
			Sfx.play("colossus_step", colossus.global_position, 4.0, 0.6)
			_hint("DOWN - it's looking!")
	elif _col_phase == "look":
		var to := p - colossus.global_position
		colossus.rotation.y = lerp_angle(colossus.rotation.y, atan2(to.x, to.z), 0.6 * delta)
		if ci < 0 and _danger_t < 0.0:
			_detected()
		if _col_t <= 0.0:
			_col_phase = "walk"
			_col_t = 7.0
			colossus.rotation.y = 0.0
			_eye(false)
			_col_play("Walk_Heavy")
			_hint("Now - move!")
	if _danger_t >= 0.0:
		_danger_t -= delta
		if ci >= 0:
			_danger_t = -1.0
			_hint("")
		elif _danger_t < 0.0:
			_retry()


## It does not simply appear: it SHIFTS between realities. Flickers in (a few frames visible, gone, visible, each longer, with a pulse of light and a low tone) and, leaving, flickers out.
func _materialize(into: bool) -> void:
	if colossus == null or not is_instance_valid(colossus):
		return
	var col := colossus
	var flash := OmniLight3D.new()
	flash.light_color = Color(0.7, 0.85, 1.0)
	flash.omni_range = 120.0
	flash.light_energy = 0.0
	world.add_child(flash)
	flash.global_position = col.global_position + Vector3(0, 30, 0)
	var steps := [0.06, 0.1, 0.08, 0.16, 0.1, 0.26, 0.14, 0.5]
	var vis := not into
	Sfx.play("colossus_call", col.global_position + Vector3(0, 12, 0), 2.0, 1.5)
	for i in steps.size():
		vis = not vis
		col.visible = vis if i < steps.size() - 1 else into
		flash.light_energy = 6.0 if vis else 0.0
		await get_tree().create_timer(float(steps[i]), false).timeout
		if not is_instance_valid(col):
			break
	flash.queue_free()


func _eye_at() -> Vector3:
	if colossus.has_meta("tripod"):
		return (colossus.get_meta("tripod") as VeilTripodColossus).eye.eye_world_pos()
	return colossus.global_position + Vector3(0, 20, 0)


func _eye(on: bool) -> void:
	if colossus != null and is_instance_valid(colossus) and colossus.has_meta("tripod"):
		var tc: VeilTripodColossus = colossus.get_meta("tripod")
		tc.eye.target = player.camera
		tc.eye.max_angle = PI
		tc.eye.level = 1.6 if on else 1.0
		tc.eye.beam_on = on
		if on:
			tc.eye.show_eye(0.2)
			tc.eye.open_eye(0.1)
		else:
			tc.eye.hide_eye(0.3)


## Seen in the open = the end (review note #73): the light finds you, you stop, and it draws you up along the beam like in a trance, rising, until the screen goes.
var instakill := true                          ## (tests turn it off to walk the old "back to the last cover" retry)


func _detected() -> void:
	if not instakill:
		report["detections"] += 1
		_danger_t = 3.0
		_col_play("Attack_Heavy")
		Sfx.play("colossus_call", colossus.global_position + Vector3(0, 12, 0), 8.0, 0.75)
		c12._shake(1.4, 0.06)
		_hint("IT SAW YOU - GET TO COVER!")
		return
	report["detections"] += 1
	_danger_t = 3.0
	_busy["colossus"] = true
	_hold(true)
	_col_play("Attack_Heavy")
	_eye(true)
	Sfx.play("colossus_call", colossus.global_position + Vector3(0, 12, 0), 8.0, 0.75)
	c12._shake(1.4, 0.06)
	_hint("IT SAW YOU.")
	var up_to: Vector3 = player.global_position + (colossus.global_position - player.global_position) * Vector3(1, 0, 1).normalized() * 6.0 + Vector3(0, 9.0, 0)
	player.set_physics_process(false)
	var cam: Camera3D = player.camera
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", up_to, 3.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_method(func(k: float):                                          # his head is turned to the eye, and held there
		var d := _eye_at() - cam.global_position
		player.set_yaw_pitch(lerp_angle(player.rotation.y, atan2(-d.x, -d.z), k), lerpf(player.head.rotation.x, clampf(asin(d.normalized().y), -1.2, 1.2), k)), 0.0, 1.0, 1.0)
	tw.tween_property(cam, "fov", cam.fov * 0.4, 3.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	await hud.fade_to(1.0, 0.7)
	player.set_physics_process(true)
	player.damage(9999.0, colossus.global_position)              # the death scene; RETRY loads the last checkpoint (the cover you reached)


func _retry() -> void:
	report["retries"] += 1
	_busy["colossus"] = true
	_hold(true)
	await hud.fade_to(1.0, 0.4)
	player.hurt_in_scene(8.0, colossus.global_position)
	player.global_position = COVERS[_last_cover] + Vector3(0, 0.1, 0)
	player.velocity = Vector3.ZERO
	_col_phase = "walk"
	_col_t = 7.0
	colossus.rotation.y = 0.0
	_col_play("Walk_Heavy")
	await get_tree().create_timer(0.5, false).timeout
	await hud.fade_to(0.0, 0.6)
	_hold(false)
	_busy["colossus"] = false
	_hint("Wait for it to walk on. Then move.")


func _crossed() -> void:
	if Game.has_flag("ch15_crossed"):
		return
	Game.set_flag("ch15_crossed")
	_hint("")
	_col_play("Walk_Heavy")
	# it turns WEST, out over the empty fields, and walks away (it used to keep going north over the houses and seemed to stop on them: review note #80)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(colossus, "rotation:y", PI * 0.5, 4.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(colossus, "global_position", colossus.global_position + Vector3(-320.0, 0, 20.0), 110.0)
	tw.chain().tween_callback(func(): if is_instance_valid(colossus): colossus.queue_free())    # far in the mist by then
	get_tree().create_timer(20.0, false).timeout.connect(func(): _materialize(false))                   # and it shifts OUT of this world before it is lost to sight (review note #72)
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)
	_district_pressure()
	_guide()


## The district: a Skitter across a roof, a Hound up the road behind - run for the passage.
func _district_pressure() -> void:
	await get_tree().create_timer(3.0, false).timeout
	var sk: Node3D = c13._make_skitter("C15_RoofSkitter", c13.D(c13.ROOF_RUN[0]))
	creatures.append(sk)
	var tw := create_tween()
	tw.tween_property(sk, "global_position", c13.D(c13.ROOF_RUN[1]), 2.6)
	tw.tween_property(sk, "global_position", c13.D(c13.ROOF_RUN[2]), 0.7)
	tw.tween_callback(sk.queue_free)                 # down behind the house, out of sight
	Dialogue.say(_cast(_pick("c15_roof")), false, true)
	await get_tree().create_timer(5.0, false).timeout
	if Game.has_flag("ch15_in_passage"):
		return
	var at := Vector3(-108.0, 0.15, 6.0)
	var h := (load(VeilMeshyNpcs.monster_scene(HOUND_PATH)) as PackedScene).instantiate() as Node3D
	h.name = "C15_Hound"
	world.add_child(h)
	h.global_position = at
	VeilCreatureLook.apply_skitter(h, at.y)
	var ai: Node = HOUND_AI.new()
	ai.name = "AI"
	h.add_child(ai)
	ai.leash = 45.0
	ai.setup(h, player, [at, at + Vector3(4, 0, 4)])
	ai.set("_last_seen", player.global_position)
	ai.state = "SUSPICIOUS"
	ai.set("awareness", 0.95)
	creatures.append(h)
	Dialogue.say(_cast(_pick("c15_hound")), false, true)


# ------------------------------------------------------------------ below
func _passage_tick() -> void:
	if not Game.has_flag("ch15_crossed") or Game.has_flag("ch15_in_passage") or _busy.get("passage", false):
		return
	var it: Interactable = c13.its.get("passage")
	if it:
		it.prompt_text = ""                              # no prompt: the dark mouth takes you in when you walk into it (review note #81)
		it.collision_layer = 0
		if player.global_position.distance_to(it.global_position) < 2.0 and player.controls_enabled:
			_enter_passage(null)


func _enter_passage(_b: Node) -> void:
	if Game.has_flag("ch15_in_passage") or _busy.get("passage", false) or not Game.has_flag("ch15_crossed"):
		return
	_busy["passage"] = true
	_hold(true)
	await hud.fade_to(1.0, 0.5)
	Game.set_flag("ch15_in_passage")
	for c in creatures:
		if is_instance_valid(c):
			c.queue_free()                           # left outside the narrow mouth, out of sight now
	creatures.clear()
	player.global_position = UL(c13.U_ENTRY + Vector3(0, 0, 3.4))
	player.set_yaw_pitch(PI, 0.0)
	var pn: Array = present().duplicate()
	var pa := {}
	var pi := 0
	for k in pn:
		pa[k] = c13.U_ENTRY + Vector3(-0.5 + 1.0 * (pi % 2), 0.0, 2.4 - 0.9 * (pi / 2))             # behind, in the corridor
		pi += 1
	await Game.clock.tick
	var ps := _free_spots(pn, pa, UL, [[c13.U_ENTRY + Vector3(0, 0, 3.4), 0.9]], 0.95, 2.0)
	for k in pn:
		world.place_survivor(_node(k), UL(ps[k]))
	c13.collapse_block.visible = false                      # the old single block is replaced by a half-collapsed wall with a low hole (review note #75)
	c13.collapse_block.collision_layer = 0
	_build_rubble_wall()
	_set_fog(false)
	world.save_checkpoint("chapter16_passage")
	await get_tree().create_timer(0.4, false).timeout
	await hud.fade_to(0.0, 0.7)
	_hold(false)
	_busy["passage"] = false
	await _tg(_pick("c15_entrance"), [_node(_second()), _node(voice())])
	_refresh_prompts()
	_guide()


## A half-broken wall across the gallery with a hole low on the RIGHT: the player has to crouch to get through (they are held crouched inside it), no key press. Chunks of masonry and a pile
## of rubble round the hole make it read as a collapse, not a box.
var _rubble: Node3D


func _build_rubble_wall() -> void:
	if _rubble != null:
		return
	_rubble = Node3D.new()
	_rubble.name = "C15_RubbleWall"
	below.add_child(_rubble)
	var z: float = c13.COLLAPSE.z
	# corridor x 10.8 .. 13.2: the wall's solid left part, the low hole on the right (x 11.9 .. 13.2, 1.35 m high), a heavy lintel above it
	var parts := [[Vector3(11.35, 1.5, z), Vector3(1.1, 3.0, 1.3)], [Vector3(12.55, 2.2, z), Vector3(1.3, 1.7, 1.3)]]
	for p in parts:
		VeilPlaces.undraw(c12._box(_rubble, "Rubble", UL(p[0]), p[1], "concrete"))
	VeilPlaces.put(_rubble, "rubble_hole", Transform3D(Basis(), UL(Vector3(12.0, 0.0, z))))
	c13._play("scrape", UL(c13.COLLAPSE), 2.0)


func _squeeze_tick() -> void:
	if _rubble == null or Game.has_flag("ch15_gap_cleared"):
		if player != null:
			player.force_crouch = false
		return
	var l: Vector3 = player.global_position - c13.U
	var inside: bool = absf(l.x - 12.55) < 0.7 and absf(l.z - c13.COLLAPSE.z) < 1.35
	player.force_crouch = inside                           # held low while in the hole: the roof of it is 1.35 m
	if l.z > c13.COLLAPSE.z + 1.5 and absf(l.x - 12.0) < 2.0:
		player.force_crouch = false
		Game.set_flag("ch15_gap_cleared")
		# the others crawl through behind (they are put just beyond it, in a row)
		var i := 0
		for k in present():
			world.place_survivor(_node(k), UL(c13.COLLAPSE + Vector3(-0.5 + 0.9 * (i % 2), 0.0, 2.2 + 0.9 * (i / 2))))
			i += 1
		_refresh_prompts()
		_guide()


func _squeeze(_b: Node) -> void:
	if Game.has_flag("ch15_gap_cleared") or _busy.get("gap", false):
		return
	_busy["gap"] = true
	_hold(true)
	var tw := create_tween()
	tw.tween_property(c13.collapse_block, "global_position", UL(c13.COLLAPSE + Vector3(-1.6, 0, 0)), 1.6)
	c13._play("scrape", UL(c13.COLLAPSE), 2.0)
	await tw.finished
	Game.set_flag("ch15_gap_cleared")
	_hold(false)
	_busy["gap"] = false
	_refresh_prompts()
	_guide()


func _below_tick(delta: float) -> void:
	if not Game.has_flag("ch15_in_passage") or Game.has_flag("ch15_ended"):
		return
	_squeeze_tick()
	var l: Vector3 = player.global_position - c13.U
	# the mist pocket: it hurts to stay in it (warned, avoidable)
	var mp: Vector3 = MIST_POCKET[0]
	if Vector2(l.x - mp.x, l.z - mp.z).length() < float(MIST_POCKET[1]):
		if not Game.has_flag("ch15_pocket_warned"):
			Game.set_flag("ch15_pocket_warned")
			_hint("The mist here burns your lungs. Get out of it.")
		_debris_t -= delta
		if _debris_t <= 0.0 and not world.player_held():
			_debris_t = 1.0
			player.damage(4.0, player.global_position + Vector3(1, 0, 0))
	if not Game.has_flag("ch15_chamber_reached") and l.z > 63.0:
		_chamber()


func _chamber() -> void:
	if _busy.get("chamber", false):
		return
	_busy["chamber"] = true
	report["chamber_runs"] += 1
	Game.set_flag("ch15_chamber_reached")
	world.save_checkpoint("chapter16_chamber")
	Sfx.stop_music(2.0)
	Sfx.stop_ambience()
	_hold(true)
	await c8._turn_to(UL(SEAL + Vector3(0, 3.0, 0)), 2.0)
	_hold(false)
	await _tg(_pick("c15_reveal"), [_node(voice())])
	_busy["chamber"] = false
	_refresh_prompts()
	_guide()


func _examine(_b: Node, k: String) -> void:
	var seen: Dictionary = st().get("clues", {})
	if seen.get(k, false) or Dialogue.is_busy():
		return
	seen[k] = true
	st()["clues"] = seen
	var id := "c15_clue_" + k
	if k == "records" and (Game.has_item("underground_records") or Game.has_item("ancient_rubbing")):
		id += "_evidence"                             # what was carried here makes sense of it
	Dialogue.say(id, false, true)
	_refresh_prompts()


## The levers and the wheel as they were left: a lever leans back until it is pulled; what was worked has its channel in the floor lit.
func _controls_state() -> void:
	var c: Dictionary = st().get("controls", {})
	for k in ["A", "B"]:
		var lv := VeilPlaces.part(ctrl_models.get(k), "Lever")
		if lv:
			lv.rotation.x = deg_to_rad(LEVER_ON if c.has(k) else LEVER_OFF)
	for k in ["A", "B", "C"]:
		VeilPlaces.light(deep, "line_" + k.to_lower(), c.has(k))


## The mechanism: two control points, then the final mechanism (falling stone between them).
func _control(_b: Node, k: String) -> void:
	if _busy.get("seal_mode", false):
		_seal_step(k)
		return
	var c: Dictionary = st().get("controls", {})
	if c.has(k) or not Game.has_flag("ch15_chamber_reached") or _busy.get("ctrl", false):
		return
	if k == "C" and not (c.has("A") and c.has("B")):
		return
	_busy["ctrl"] = true
	if k == "A" and not Game.has_flag("ch15_horror"):
		await _horror()
	if k == "C":                                         # the great wheel is turned by the player's own hand (note #156)
		var w := (ctrl_models["C"] as Node3D).find_child("Wheel", true, false) as Node3D if ctrl_models.get("C") != null else null
		var groan := [0.0]
		var done: bool = await VeilTurnTask.run(world, {"part": w, "grip": VeilTurnTask.GRIP_WHEEL * Vector3(0.52 / 0.42, 0.52 / 0.42, 1.0), "rim": true, "turns": 5.0, "title": "TURN THE SEAL WHEEL", "back": 0.05, "pitch": 0.5,
			"on_turn": func(q: float):
				if q - float(groan[0]) > 0.25:
					groan[0] = q
					c13._play("scrape", w.global_position, -6.0)})      # (heard, not shaken: the view stands still while they turn)
		if not done:
			_busy["ctrl"] = false
			return
	c[k] = true
	st()["controls"] = c
	await _control_done_look(k)                          # the lever / wheel moves first, then the runes light, and only THEN the chamber reacts (review note #84: it used to react first)
	Sfx.play("door_open", player.global_position, 2.0, 0.4)
	c12._shake(0.6, 0.04)
	_busy["ctrl"] = false
	if k == "C":
		Game.set_flag("ch15_mechanism_done")
		world.save_checkpoint("chapter16_decision")
		_decide()
	_refresh_prompts()
	_guide()


func _control_done_look(k: String) -> void:
	var m: Node3D = ctrl_models.get(k)
	if m == null:
		return
	# 1. the control moves
	if k != "C":
		var lv0 := m.find_child("Lever", true, false) as Node3D
		if lv0:
			var tl0 := create_tween()
			tl0.tween_property(lv0, "rotation:x", deg_to_rad(LEVER_ON), 0.7).set_trans(Tween.TRANS_BACK)
			await tl0.finished
	Sfx.play("pickup", player.global_position, -4.0, 0.6)
	# 2. its runes light
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(0.3, 0.7, 1.0)
	lamp.emission_enabled = true
	lamp.emission = Color(0.4, 0.8, 1.0)
	lamp.emission_energy_multiplier = 2.5
	for i in 3:
		var r := m.find_child("Rune%d" % (i + 1), true, false) as MeshInstance3D
		if r:
			r.material_override = lamp
	VeilPlaces.light(deep, "line_" + k.to_lower(), true)     # (and the channel from it across the floor)
	await get_tree().create_timer(0.5, false).timeout           # 3. a beat, then the world answers


## The seal: the camera drawn toward it, the flashlight flickers, a vast shadow moves behind the stone, the chamber
## trembles, "We need to go!" Then control is back (the controls still to work, the debris falling).
func _horror() -> void:
	Game.set_flag("ch15_horror")
	_hold(true)
	var cam: Camera3D = player.camera
	var fov0 := cam.fov
	await c8._turn_to(UL(SEAL + Vector3(0, 3.2, 0)), 1.2)
	var tz := create_tween()
	tz.tween_property(cam, "fov", fov0 * 0.7, 2.0)
	c13._flashlight_flicker(2.2)
	c13._play("deep", UL(SEAL + Vector3(0, 0, 4)), 10.0)
	var m := silhouette.material_override as StandardMaterial3D
	var ts := create_tween()
	ts.tween_property(m, "albedo_color:a", 0.7, 1.4)
	ts.tween_property(silhouette, "global_position", UL(SEAL + Vector3(-2.5, 3.6, 1.8)), 2.0)
	c12._shake(2.0, 0.05)
	await ts.finished
	await _tg(_pick("c15_go"), [_node(voice())])
	var tm := create_tween()
	tm.tween_property(m, "albedo_color:a", 0.25, 1.0)
	var tb := create_tween()
	tb.tween_property(cam, "fov", fov0, 0.6)
	await tb.finished
	cam.fov = fov0
	report["horror_fov_restored"] = absf(cam.fov - fov0) < 0.01
	_hold(false)


## Falling stone while the controls are worked: a warning puff of dust, then a block lands (a fair dodge).
var _ug_idle := 0.0
var _ug_pos := Vector3.ZERO


func _debris_tick(delta: float) -> void:
	if world.player_held():
		return
	var running: bool = _busy.get("outer_open", false)                       # the way out is open (endings A and B): the barrier is failing behind them
	if not Game.has_flag("ch15_horror") or (Game.has_flag("ch15_mechanism_done") and not _busy.get("seal_mode", false) and not running) or Game.has_flag("ch15_ended") 			or player.global_position.y > c13.U.y + 20.0:
		return
	_debris_t -= delta
	var pp := player.global_position
	if Vector2(pp.x - _ug_pos.x, pp.z - _ug_pos.z).length() > 2.0:
		_ug_pos = pp
		_ug_idle = 0.0
	else:
		_ug_idle += delta
	if _debris_t > 0.0:
		return
	var idle := _ug_idle > 7.0
	if running and not idle:                                       # on the way out nothing falls on someone who keeps going
		_debris_t = 1.0
		return
	_debris_t = randf_range(2.2, 3.6) if not idle else 1.1          # nobody stands still under a roof that is coming down
	var p := player.global_position
	var at := p + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)) if not idle else p
	at.y = p.y - 1.0
	if idle:
		report["debris_on_idle"] = int(report.get("debris_on_idle", 0)) + 1
		if _ug_idle < 9.0:
			_hint("THE ROOF IS COMING DOWN - MOVE!")
	_drop_stone(at)


func _drop_stone(at: Vector3) -> void:
	var dust := CPUParticles3D.new()
	dust.amount = 20
	dust.lifetime = 1.2
	dust.one_shot = true
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.4
	dust.gravity = Vector3(0, -3, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	dust.mesh = q
	world.add_child(dust)
	dust.global_position = Vector3(at.x, c13.U.y + 8.6, at.z)
	dust.emitting = true
	await get_tree().create_timer(0.9, false).timeout
	var stone := Node3D.new()
	var rk := load(PROPS + ["ANC_Rock_A.glb", "ANC_Rock_B.glb", "ANC_Rock_C.glb"][randi() % 3]) as PackedScene
	if rk:
		var rm := rk.instantiate() as Node3D
		rm.position.y = -0.3
		stone.add_child(rm)
	world.add_child(stone)
	stone.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
	stone.global_position = Vector3(at.x, c13.U.y + 8.4, at.z)
	var tw := create_tween()
	tw.tween_property(stone, "global_position:y", c13.U.y + 0.25, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	Sfx.play("door_close", stone.global_position, 2.0, 0.5)
	if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 0.8:
		report["debris_hits"] += 1
		player.damage(10.0 if _ug_idle < 7.0 else 22.0, stone.global_position)
	dust.queue_free()
	get_tree().create_timer(6.0, false).timeout.connect(stone.queue_free)


# ------------------------------------------------------------------ the decision
func _decide() -> void:
	if Game.has_flag("ch15_decided") or _busy.get("decide", false):
		return
	_busy["decide"] = true
	await _tg("c15_two_ways", [_node(voice())])
	var i := -1
	while i < 0 and is_inside_tree():
		i = await p4.choice.ask("THE BARRIER WILL NOT HOLD FOR LONG.", ["LEAVE GREYHAVEN  -  escape with everyone through the service tunnel",
			"SEAL THE CHAMBER  -  go back to the mechanism and try to close it", "SEND THE SURVIVORS AHEAD  -  stay and hold the passage"], player)
	var d: String = ["A", "B", "C"][i]
	st()["decision"] = d
	Game.set_flag("ch15_decided")
	Game.set_flag("ch15_choice_" + d.to_lower())
	_busy["decide"] = false
	match d:
		"A":
			await _ending_a()
		"B":
			await _ending_b()
		"C":
			await _ending_c()


func _to_outer(and_player: bool) -> void:
	_hold(true)
	await hud.fade_to(1.0, 0.8)
	_set_fog(true, -0.7)                              # beyond the town: the mist is thinner; the sky shows
	if and_player:
		player.global_position = BEYOND + Vector3(0, 0.1, 0)
		player.set_yaw_pitch(0.0, 0.05)                # facing north: Greyhaven under its fog
	else:
		player.global_position = BEYOND + Vector3(0, 0.1, -9.0)     # Ending C: only an onlooker's view of them
		player.set_yaw_pitch(0.0, -0.05)
	var nn := _noah_node()
	if nn != null:
		nn.visible = true
		world.place_survivor(nn, BEYOND_SPOTS["Sarah"] + Vector3(1.4, 0.0, -0.6))
		var na = world.animators.get("Noah")
		if na:
			na.set_mood("calm")
			na.face_towards(BEYOND + Vector3(0, 1.5, 40.0))
	for k in present():
		(c9.follows[k] as VeilCompanionFollow).stop()
		world.place_survivor(_node(k), BEYOND_SPOTS[k])
		_node(k).visible = true
		var a = world.animators.get(k)
		if a:
			a.set_mood("calm")
			a.face_towards(BEYOND + Vector3(0, 1.5, 40.0))
	Sfx.start_ambience()
	await get_tree().create_timer(0.6, false).timeout
	await hud.fade_to(0.0, 1.6)


func _ending_a() -> void:
	report["ending_runs"] += 1
	_busy["final"] = true
	_hint("Into the service tunnel. Everyone, together.")
	_busy["outer_open"] = true
	_refresh_prompts()
	_guide()
	for k in present():
		c9._start_follow(k)
	while _busy.get("outer_open", false):
		await Game.clock.frame
	await _to_outer(true)
	await _look_back("c15_end_a" + _end_suffix(), 0.0)
	await _noah_end("A")
	_walk_away()
	await get_tree().create_timer(2.5, false).timeout
	_mist_edge()
	await get_tree().create_timer(2.5, false).timeout
	await _finish("A")


func _ending_b() -> void:
	report["ending_runs"] += 1
	_busy["final"] = true
	# back to the mechanism: the chamber comes down around it; two last pulls, then run
	var tn: Array = present().duplicate()
	var ta := {}
	for k in tn:
		ta[k] = Vector3(26.5, 0.0, 66.0 + 1.5 * tn.find(k))
	var ts := _free_spots(tn, ta, UL, [], 1.4, 2.0)
	for k in tn:
		var f: VeilCompanionFollow = c9.follows[k]
		f.stop()
		world.npc_walk(k, UL(ts[k]), 2.6)                       # by the tunnel, out of its mouth, each at a clear spot
	_hint("Back to the levers. Pull the marked one first, then the one across the chamber.")
	st()["seal_steps"] = 0
	var c: Dictionary = st().get("controls", {})
	c.erase("A")
	c.erase("B")
	st()["controls"] = c
	_busy["seal_mode"] = true
	_controls_state()                                  # (both have sprung back)
	_refresh_seal_prompts()
	while int(st().get("seal_steps", 0)) < 2:
		await Game.clock.frame
	_busy["seal_mode"] = false
	c13._play("deep", UL(SEAL), 10.0)
	var tw := create_tween()
	tw.tween_property(seal_slab, "global_position", UL(SEAL + Vector3(0, 2.5, -0.2)), 3.0).set_trans(Tween.TRANS_QUAD)
	var m := silhouette.material_override as StandardMaterial3D
	create_tween().tween_property(m, "albedo_color:a", 0.0, 2.0)
	c12._shake(2.4, 0.06)
	await tw.finished
	_hint("RUN - the service tunnel! Follow the marker.")
	_busy["outer_open"] = true
	_refresh_prompts()
	_guide()
	while _busy.get("outer_open", false):
		await Game.clock.frame
	await _to_outer(true)
	# the mist over Greyhaven pulls back - a little
	await _look_back("c15_end_b" + _end_suffix(), 0.0)
	await _noah_end("B")
	var env := _env()
	if env:
		var tw2 := create_tween()
		tw2.tween_property(env, "fog_density", env.fog_density * 0.55, 6.0)
		await tw2.finished
	await _finish("B")


func _refresh_seal_prompts() -> void:
	_guide()
	var s := int(st().get("seal_steps", 0))
	_setp("ctrl_A", "[E] PULL THE LEVER" if _busy.get("seal_mode", false) and s == 0 else "")
	_setp("ctrl_B", "[E] PULL THE SECOND LEVER" if _busy.get("seal_mode", false) and s == 1 else "")


## B and C: the last pulls (A then B), under falling stone.
func _seal_step(k: String) -> void:
	var s := int(st().get("seal_steps", 0))
	if not _busy.get("seal_mode", false) or (k == "A" and s != 0) or (k == "B" and s != 1):
		return
	st()["seal_steps"] = s + 1
	var lv := VeilPlaces.part(ctrl_models.get(k), "Lever")
	if lv:
		lv.create_tween().tween_property(lv, "rotation:x", deg_to_rad(LEVER_ON), 0.6).set_trans(Tween.TRANS_BACK)
	VeilPlaces.light(deep, "line_" + k.to_lower(), true)
	Sfx.play("door_open", player.global_position, 4.0, 0.35)
	c12._shake(0.8, 0.05)
	_refresh_seal_prompts()


func _ending_c() -> void:
	report["ending_runs"] += 1
	_busy["final"] = true
	var who := voice()
	await _tg("c15_stay_" + who if Dialogue.data.has("c15_stay_" + who) else "c15_stay", [_node(who)])
	# they go (walking; out of sight down the tunnel, then they are on their way)
	for k in present():
		var f: VeilCompanionFollow = c9.follows[k]
		f.stop()
		world.npc_walk(k, UL(OUTER_END + Vector3(-1.5, 0, 0.0)), 2.6)
	st()["seal_steps"] = 0
	var c: Dictionary = st().get("controls", {})
	c.erase("A")
	c.erase("B")
	st()["controls"] = c
	_busy["seal_mode"] = true
	_controls_state()                                  # (both have sprung back)
	_hint("Hold the passage. Pull both levers: the marked one first, then the one across the chamber.")
	_refresh_seal_prompts()
	while int(st().get("seal_steps", 0)) < 2:
		await Game.clock.frame
	_busy["seal_mode"] = false
	# the way out comes down behind them; the seal closes; the shape is gone; silence
	outer_block.visible = true
	outer_block.collision_layer = 1
	c13._play("deep", UL(OUTER), 8.0)
	c12._dust()
	for k in present():
		_node(k).visible = false                     # beyond the fallen stone, gone from this side
	_hold(true)
	await c8._turn_to(UL(SEAL + Vector3(0, 3.0, 0)), 1.4)
	var tw := create_tween()
	tw.tween_property(seal_slab, "global_position", UL(SEAL + Vector3(0, 2.5, -0.2)), 3.4).set_trans(Tween.TRANS_QUAD)
	var m := silhouette.material_override as StandardMaterial3D
	create_tween().tween_property(m, "albedo_color:a", 0.0, 2.6)
	c13._flashlight_flicker(3.4)
	await tw.finished
	Sfx.stop_ambience()
	await get_tree().create_timer(2.0, false).timeout
	await c8._turn_to(UL(OUTER + Vector3(0, 1.4, 0)), 2.0)
	await get_tree().create_timer(1.0, false).timeout
	if _noah_node() != null:
		await _knock_motif()                              # the code Noah taught the whole group, answered from beyond the stone (ambiguous)
	c13._play("voice", UL(SEAL + Vector3(0, 0, 12.0)), -2.0)
	Dialogue.say("c15_voice", false, true)
	while Dialogue.is_busy():
		await Game.clock.frame
	await hud.fade_to(1.0, 2.4)
	# the epilogue: the others, beyond the town (seen from a distance; the protagonist is not there)
	await _to_outer(false)
	await _tg("c15_end_c" + _end_suffix(), [_node(voice())])
	await _noah_end("C")
	_walk_away()
	await get_tree().create_timer(3.0, false).timeout
	await _finish("C")


func _end_suffix() -> String:
	if "Eddie" in present():
		return ""
	return "_alt"


func _look_back(id: String, _d: float) -> void:
	_hold(true)
	var cam: Camera3D = player.camera
	var far0 := cam.far
	cam.far = maxf(far0, 400.0)
	await c8._turn_to(BEYOND + Vector3(0, 6.0, 120.0), 2.0)
	await get_tree().create_timer(1.0, false).timeout
	cam.far = far0
	_hold(false)
	await _tg(id, [_node(voice())])


func _walk_away() -> void:
	if _noah_node() != null:
		world.npc_walk("Noah", BEYOND_SPOTS["Sarah"] + Vector3(1.4, 0, -14.6), 1.2)
	for k in present():
		world.npc_walk(k, BEYOND_SPOTS[k] + Vector3(0, 0, -14.0), 1.2)


func _mist_edge() -> void:
	var edge: CPUParticles3D = c13._mist_flow(BEYOND + Vector3(0, 1.0, 60.0), Vector3(0, 0, -1))
	edge.emission_box_extents = Vector3(30.0, 2.0, 6.0)
	edge.initial_velocity_min = 0.4
	edge.initial_velocity_max = 0.8


func _leave_tunnel(_b: Node) -> void:
	if not _busy.get("outer_open", false):
		return
	_busy["outer_open"] = false
	_refresh_prompts()


# ------------------------------------------------------------------ the end: epilogue, credits, menu
## One line per survivor, from what is actually true (no invented fates).
func epilogue_lines(ending: String) -> Array:
	var out := []
	var ch14s: Dictionary = Game.world_state.get("ch14", {})
	if ending == "C":
		out.append(("They" if present().size() > 1 or Game.has_flag("ch12_noah_found") else "Eddie") + " waited at the tunnel mouth until morning. Nobody came out.")
	if not VeilWho.rs():
		out.append("Ruth and Sarah knocked at the supermarket doors, once. Nobody knows how far they got." if not Game.has_flag("ch10_voice_went")
			else "Ruth and Sarah knocked at the supermarket doors, once. Their bag was still lying beside the road.")
	if not VeilWho.david():
		out.append("David asked to be let into his own store. The lights were left on for him.")
	elif Game.has_flag("ch9_clerk_dead") or Game.has_flag("ch8_temp_survivor_died"):
		out.append("David never left his own store.")
	for k in ["Eddie", "Ruth", "Sarah", "Marcus"]:
		if k in ["Ruth", "Sarah"] and not VeilWho.rs():
			continue
		if k == "Marcus" and Game.has_flag("ch9_marcus_lost"):
			out.append("Marcus did not leave the supermarket. He never stopped looking for Noah.")
			continue
		if k in ch14s.get("missing", []):
			out.append("%s was last seen at the fence behind the mill-worker house. What happened after is not known." % k)
			continue
		if not (k in present()):
			continue
		var h := _health(k)
		var line := "%s made it out" % k
		if h == "serious":
			line += ", carried most of the way"
		elif h == "injured":
			line += ", limping, but walking"
		var t := _trust(k)
		line += (". " + ({"Eddie": "He stayed close to the end.", "Ruth": "She counted every step to the next town.", "Sarah": "She did not let go of anyone's hand.",
			"Marcus": "He looked back more than anyone."}[k]) if t >= 50 else ". " + ({"Eddie": "He did not say much on the road.", "Ruth": "She kept her distance.",
			"Sarah": "She walked a little apart from the rest.", "Marcus": "He walked alone, a few steps behind."}[k]))
		out.append(line)
	# Noah (story pass, approved): found in 13.0 for every new save; older saves that went on without the rescue keep the truthful old lines
	var marcus_missing: bool = "Marcus" in ch14s.get("missing", [])
	if Game.has_flag("ch12_noah_found"):
		if Game.has_flag("ch9_marcus_lost"):
			out.append("Noah carried the backpack his father bought him. He did not put it down.")
		elif marcus_missing:
			out.append("Noah stopped at every turn in the road and looked back. Nobody told him to stop.")
		else:
			out.append("Noah walked beside his father the whole way.")
	elif not Game.has_flag("ch9_marcus_lost"):
		out.append("Noah was never found." if marcus_missing else "Marcus never stopped looking for Noah.")
	out.append({"A": "Behind them, the mist reached a little farther every night.", "B": "Over Greyhaven the mist thinned. Not gone. Quieter.",
		"C": "Below Greyhaven, something waits behind the stone. Something else waits with it."}[ending])
	return out


func _finish(ending: String) -> void:
	st()["ending"] = ending
	st()["epilogue"] = epilogue_lines(ending)
	Game.set_flag("ch15_ended")
	await hud.title_card(ENDING_TITLES[ending], 3.0)
	await hud.fade_to(1.0, 1.4)
	for l in st()["epilogue"]:
		await hud.title_card(String(l), 2.6)
	Game.set_flag("chapter_15_complete")
	_record_ending(ending)
	report["ended"] = ending
	_credits()


## The endings reached are kept in their own file; the player's save goes back to the moment before the decision
## (so the finale can always be replayed), with the endings seen recorded in it.
func _record_ending(ending: String) -> void:
	var rec := {}
	if FileAccess.file_exists(ENDINGS_PATH):
		var f := FileAccess.open(ENDINGS_PATH, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text())
		rec = d if d is Dictionary else {}
	var seen: Array = rec.get("endings", [])
	if not (ending in seen):
		seen.append(ending)
	rec["endings"] = seen
	rec["last"] = {"ending": ending, "epilogue": st()["epilogue"], "roster": present(), "play_time": Game.play_time}
	var w := FileAccess.open(ENDINGS_PATH, FileAccess.WRITE)
	w.store_string(JSON.stringify(rec, " "))
	w.close()
	var flags_now := Game.flags.duplicate(true)
	var ws_now := Game.world_state.duplicate(true)
	var inv_now := Game.inventory.duplicate()
	var ps_now := Game.player_state.duplicate(true)
	var vs_now := Game.vehicle_state.duplicate(true)
	var pt_now := Game.play_time
	if Game.load_checkpoint("chapter16_decision"):
		var s: Dictionary = Game.world_state.get(STATE, {})
		s["endings_seen"] = seen
		Game.world_state[STATE] = s
		Game.save_game()
	Game.flags = flags_now
	Game.world_state = ws_now
	Game.inventory = inv_now
	Game.player_state = ps_now
	Game.vehicle_state = vs_now
	Game.play_time = pt_now
	_ending_saved = true


var _ending_saved := false
var _route_i := -1                                      # (QA-010) the last road waypoint reached


func _credits() -> void:
	_menu = CanvasLayer.new()
	_menu.layer = 20
	_menu.name = "C15_Credits"
	add_child(_menu)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	_menu.add_child(v)
	var lines := ["THE VEIL", "", "A project by jafetmora79-lab", "Made with Godot Engine 4.3", "Art, creatures and town: THE VEIL ASSETS V2 (the project's asset library)",
		"Story, code and integration developed with Claude (Anthropic)", "", "THANK YOU FOR PLAYING"]
	for i in lines.size():
		var l: Label = VeilUI.label(lines[i], 34 if i == 0 or i == lines.size() - 1 else 16, Color(0.85, 0.85, 0.82))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	v.add_child(buttons)
	for b in [["Return to Main Menu", _menu_main], ["Replay the Ending", _menu_replay], ["Load Game", _menu_load]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		buttons.add_child(btn)
	v.position = -v.size / 2
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.fade_to(0.0, 0.1)


func _menu_main() -> void:
	world._to_menu()


func _menu_replay() -> void:
	if Game.load_checkpoint("chapter16_decision"):
		Game.load_requested = true
		get_tree().change_scene_to_file("res://game/scenes/World.tscn")


func _menu_load() -> void:
	if Game.load_game():
		Game.load_requested = true
		get_tree().change_scene_to_file("res://game/scenes/World.tscn")


# ------------------------------------------------------------------ helpers
func _env() -> Environment:
	var env: Environment = player.camera.environment if player and player.camera else null
	if env == null:
		var we := world.find_child("WorldEnvironment", true, false) as WorldEnvironment
		env = we.environment if we else null
	return env


func _set_fog(thick: bool, amount := 1.0) -> void:
	var env := _env()
	if env == null:
		return
	if _fog0 < 0.0:
		_fog0 = world.fog_zones.base_density(env) if world.get("fog_zones") else env.fog_density    # (unscaled by the local fog)
	env.fog_density = maxf(_fog0 * (1.0 + 1.6 * amount), _fog0 * 0.2) if thick else _fog0


func _exit_tree() -> void:
	_set_fog(false)


func _hint(t: String) -> void:
	c10._hint(t)


func _hold(on: bool) -> void:
	player.set("controls_enabled", not on)
	player.velocity = Vector3.ZERO


func _play(id: String, at: Vector3, db := 0.0) -> void:
	c13._play(id, at, db)


func _process(delta: float) -> void:
	if world == null:
		return
	_stall_tick(delta)
	_road_tick(delta)
	_below_tick(delta)
	_debris_tick(delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	_passage_tick()
	if not _busy.get("colossus", false) and not _busy.get("chamber", false) and not _busy.get("final", false):
		_guide()
