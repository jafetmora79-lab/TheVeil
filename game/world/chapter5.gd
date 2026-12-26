extends Node
class_name VeilChapter5
## THE VEIL - Chapter 5 "The First Search" (Act II). Starts after Chapter 4's sleep (flag p4_slept); created by
## phase4.gd (no extra hook in world.gd). All state lives in story flags + Game.world_state["c5"], so a load
## rebuilds the chapter without replaying finished events.
##
## Morning in the supermarket (talk to Eddie + Marcus) -> check the supplies, confirm at the doors -> Eddie
## follows (VeilCompanionFollow) round the store to the cottage behind it (HOUSE_04) -> search kitchen /
## nightstand / bathroom cabinet (real pickups) -> the radio -> David next door (HOUSE_05, three
## choices) -> back inside -> report to Marcus -> "CHAPTER 5 COMPLETE". Chapter 6 is not started.
## Dialogue is the approved Chapter 5 script (game/data/dialogue.json, ids c5_*).

const CAN := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Food_And_Supplies/INV_CannedFood.glb")
const WATER := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Food_And_Supplies/INV_WaterBottle.glb")
const BATTERY_PACK := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Food_And_Supplies/INV_SpareBatteries.glb")
const FOLLOW := preload("res://game/npc/companion_follow.gd")
const SCAV := preload("res://game/world/scavenge_house.gd")

const HOUSE := "HOUSE_04"                 # cottage straight behind the supermarket (~40 m)
const SURVIVOR_HOUSE := "HOUSE_05"        # its neighbour
const STATE := "c5"

# supermarket-local
# Staff side of the service counter, outside the front-door walking route.
const EDDIE_SHELTER := Vector3(6.2, 0.04, 4.05)
const MARCUS_SPOT := Vector3(-2.0, 0.04, 6.9)
const STASH := Vector3(6.9, 1.05, 5.0)               # customer-service counter top (was 5.8: behind it, in mid-air)
const BACKPACK := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Food_And_Supplies/INV_SmallBackpack.glb")
const EXIT_SPOT := Vector3(0.0, 1.2, 3.6)             # sales side of the vestibule wall (openings at x = +-1.5)
const SURVIVOR_SPOT := Vector3(-5.2, 0.04, 7.1)
const OUTSIDE_Z := -2.0                               # local z below this = outside the front doors
const INSIDE_Z := 3.3                                 # local z above this = in the sales hall
# HOUSE_04-local (Pack 03 cottage: furnishing placement from build_residential.furnish_instances)
const RADIO_POS := Vector3(-2.6, 1.35, 9.2)                              # on the round kitchen table
const KITCHEN := Rect2(-5.2, 7.0, 4.4, 4.4)
const HOUSE_RECT := [Vector2(-5.2, 2.4), Vector2(5.2, 11.4)]
# HOUSE_05-local
const SURVIVOR_POS := Vector3(-0.3, 0.6, 4.7)                                # foyer, behind the front door

var world: Node
var p4: Node
var market: Node3D
var player: Node3D
var hud: Node
var house: Node3D
var shouse: Node3D
var eddie: Node3D
var marcus: Node3D
var survivor: Node3D
var eddie_follow: VeilCompanionFollow
var survivor_follow: VeilCompanionFollow
var its := {}
var radio: VeilRadio
var scav: Node
var radio_runs := 0
var _static: AudioStreamPlayer3D
var _streams := {}
var _doors_open := false
var _door_tweens: Array = []
var _surv_lamp: OmniLight3D
var _surv_sound: AudioStreamPlayer3D
var _busy := {}
var _tick := 0.0


func begin(w: Node, phase4: Node, restoring: bool) -> void:
	world = w
	p4 = phase4
	market = w.market
	player = w.player
	hud = w.hud
	house = w.get_node("Residential/Houses/" + HOUSE)
	shouse = w.get_node("Residential/Houses/" + SURVIVOR_HOUSE)
	eddie = w.eddie
	marcus = w.marcus
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"eddie": "shelter", "survivor": "house"}
	_make_sounds()
	_setup_npcs()
	_setup_market()
	_setup_house()
	_setup_survivor()
	_setup_rest()
	Dialogue.choices_offered.connect(_on_choices)
	Dialogue.line_started.connect(_on_line)
	if not Game.has_flag("c5_started"):
		Game.set_flag("c5_started")
		if hud.fade.color.a < 0.5:                  # (after the night phase4.gd shows it, out of the black)
			hud.chapter_cut(6, "THE SUPERMARKET  -  SATURDAY MORNING")
		world._atmo().set_state(3)                  # morning: the daytime Veil (Pack 09 VEIL_ACTIVE preset)
	else:
		world._atmo().set_state(3, true)
		if Game.has_flag("c5_returned") or _survivor_met():
			for f in ["c5_david_called", "c5_david_met"]:          # (saves made before these steps existed)
				if not Game.has_flag(f):
					Game.set_flag(f)
		if Game.has_flag("c5_radio_used") and not Game.has_flag("c5_radio_done"):
			Game.set_flag("c5_radio_done")          # a load mid-broadcast never replays it
	_apply()
	if Game.has_flag("c5_rested"):
		_start_chapter6(true)
	Game.refresh_objective()


## Chapter 6 continues after the night that follows Chapter 5; it is a child of this node.
var chapter6: Node
func _start_chapter6(restoring: bool) -> void:
	if chapter6 != null:
		return
	chapter6 = load("res://game/world/chapter6.gd").new()
	chapter6.name = "Chapter6"
	add_child(chapter6)
	chapter6.begin(world, self, restoring)
	if VeilWho.waiting("David"):
		survivor.visible = false                      # (not at his house any more: he is on his way to the doors, door_call.gd)


func ml(p: Vector3) -> Vector3:
	return market.global_transform * p


func hl(p: Vector3) -> Vector3:
	return house.global_transform * p


func st() -> Dictionary:
	return Game.world_state[STATE]


# ------------------------------------------------------------------ setup
func _setup_npcs() -> void:
	for pair in [["npc_Eddie", _talk_eddie], ["npc_Marcus", _talk_marcus]]:
		var it: Interactable = p4.its.get(pair[0])
		if it:
			it.used.connect(pair[1])
			its[pair[0]] = it
	eddie_follow = FOLLOW.new()
	eddie_follow.name = "Follow"
	eddie.add_child(eddie_follow)
	eddie_follow.setup(eddie, player)


func _spot(n: String, parent: Node3D, pos: Vector3, size: Vector3, prompt: String, cb: Callable) -> Interactable:
	var holder := Node3D.new()
	holder.name = n
	parent.add_child(holder)
	holder.position = pos
	var it := Interactable.new()
	it.name = "Interact"
	it.kind = "custom"
	it.label = n
	it.prompt_text = prompt
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	it.add_child(cs)
	holder.add_child(it)
	it.used.connect(cb)
	return it


func _setup_market() -> void:
	var stash := Node3D.new()
	stash.name = "C5_Stash"
	market.add_child(stash)
	stash.position = STASH
	stash.visible = false                                 # (the supplies are the shelter crate by the desk now)
	# the supplies are one backpack lying on the counter (the inventory screen it opens holds the real items)
	var bag := BACKPACK.instantiate() as Node3D
	bag.name = "C5_Backpack"
	bag.rotation.y = 0.35
	stash.add_child(bag)
	_settle_stash.call_deferred(stash)
	its["stash"] = _spot("C5_CheckSupplies", market, STASH + Vector3(0, 0.08, 0), Vector3(1.2, 0.45, 0.6), "", _check_supplies)
	# leaving is done at the real front doors (the shut auto-door leaves), not at a box in mid-air: the interaction
	# sits on the leaves' inner face, as wide and tall as the pair
	its["exit"] = _spot("C5_HeadOut", market, _door_spot(), Vector3(2.5, 2.2, 0.3), "", _head_out)


## Eddie's way out of the store (world points): through the right-hand opening of the vestibule wall, across the vestibule, through the doors and a
## few metres into the street. He says his line while the player may already be leaving; with no route he would walk the straight line to wherever the
## player is by then, through the walls, and get stuck inside.
func _eddie_exit_route() -> Array:
	var dz := _door_spot().z
	return [ml(Vector3(1.5, 0.04, 3.0)), ml(Vector3(1.1, 0.04, 1.4)), ml(Vector3(0.0, 0.04, dz)), ml(Vector3(0.0, 0.04, OUTSIDE_Z - 1.2))]


## Market-local centre of the front door pair, just on the inside of the leaves.
func _door_spot() -> Vector3:
	var zs := 0.0
	var n := 0
	for d in world._auto_doors:
		zs += market.to_local((d[0] as Node3D).global_position).z
		n += 1
	var z := (zs / n if n > 0 else 0.1) + 0.2
	return Vector3(0.0, 1.15, z)


## Rest the stash (backpack, origin at its base) on the collider below it: the counter top.
func _settle_stash(stash: Node3D) -> void:
	await Game.clock.tick
	await Game.clock.tick
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ex: Array[RID] = [player.get_rid()]
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(stash.global_position + Vector3(0, 0.4, 0),
		stash.global_position - Vector3(0, 0.6, 0), 1, ex))
	if not hit.is_empty():
		stash_gap = stash.global_position.y - (hit["position"] as Vector3).y
		stash.global_position.y = (hit["position"] as Vector3).y + 0.002


var stash_gap := INF                                  ## tests: how far the stash was off the counter top


func _setup_house() -> void:
	# the cottage is an explorable house (game/data/scavenge_houses.json): real furniture, loot inside containers
	var specs: Dictionary = SCAV.load_specs()
	scav = SCAV.new()
	add_child(scav)
	scav.setup(world, house, specs.get("houses", {}).get(HOUSE, {}), specs)
	for n in scav.doors:
		its["c5/%s/%s" % [HOUSE, n]] = scav.doors[n]
	for id in scav.loot:
		its["item_" + id] = scav.loot[id]
		scav.loot[id].used.connect(_on_pickup.bind(id))
	# the survivor's house: its front door and interior doors open (two-storey variant, no basement)
	var fd := shouse.find_child("INT_Door_Front", true, false) as Node3D
	if fd:
		var deg := 95.0
		var into: Variant = _door_room_center(shouse, "INT_Door_Front")
		if into != null:
			deg = world._toward_deg(fd, deg, shouse.global_transform * (into as Vector3))
		var dit := Interactable.attach(fd, {"kind": "hinge", "label": "Front Door", "open_deg": deg, "hinge_axis": Vector3.UP,
			"state_key": "c5/%s/INT_Door_Front" % SURVIVOR_HOUSE})
		its["c5/%s/INT_Door_Front" % SURVIVOR_HOUSE] = dit
		# a normal front door (the player can open it and walk in); the foyer floor is solid (the two-storey design no
		# longer has the basement flight that needed blocking here)
		# every interior door opens (E), as in the explorable houses: the kitchen, den, dining room and the bedrooms
		# and bathroom upstairs were behind doors that never opened
		var dh = SCAV.new()
		dh.name = "C5_SurvivorDoors"
		dh.world = world
		dh.house = shouse
		add_child(dh)
		dh._open_house_doors()
		for n in dh.doors:
			its["c5/%s/%s" % [SURVIVOR_HOUSE, n]] = dh.doors[n]
	# the radio: a reusable prop (game/props/veil_radio.gd), interacted with in place on the dining table
	var vr := VeilRadio.new()
	vr.name = "C5_Radio"
	house.add_child(vr)
	vr.position = RADIO_POS
	vr.rotation.y = PI * 0.15
	vr.setup(_streams["static_loop"])
	vr.used.connect(_use_radio)
	radio = vr
	its["radio"] = vr.interactable
	_static = vr.hiss
	var rect: Array = HOUSE_RECT
	var c := Vector3((rect[0].x + rect[1].x) * 0.5, 1.8, (rect[0].y + rect[1].y) * 0.5)
	world._area("C5_HouseInside", hl(c), Vector3(rect[1].x - rect[0].x, 2.4, rect[1].y - rect[0].y), 2,
		func(b): if b == player: _entered_house(), house.global_transform.basis)


## Pack 03 house metadata: centre (house-local) of the room a door should open into, or null.
func _door_room_center(h: Node3D, door: String):
	var info: Dictionary = h.get_meta("veil_house", {})
	var rooms := {}
	for r in info.get("rooms", []):
		var rc: Array = r["rect"]
		rooms[r["id"]] = Vector3((rc[0] + rc[2]) * 0.5, float(r.get("floor_y", 0.6)) + 1.0, (rc[1] + rc[3]) * 0.5)
	for dd in info.get("doors", []):
		if dd.get("name", "") != door:
			continue
		var pair: Array = dd.get("rooms", [])
		var want := String(pair[1]) if pair.size() > 1 and pair[0] == "OUT" else String(pair[0]) if pair.size() > 0 else ""
		return rooms.get(want)
	return null


func _setup_survivor() -> void:
	survivor = world._spawn_npc(world.CASHIER, world.CASHIER_FACE, shouse, SURVIVOR_POS, 0.0, "Survivor")
	survivor.visible = false
	survivor_follow = FOLLOW.new()
	survivor_follow.name = "Follow"
	survivor_follow.gap = 4.2
	survivor.add_child(survivor_follow)
	survivor_follow.setup(survivor, player)
	var it := Interactable.attach(survivor, {"kind": "custom", "label": "David", "prompt_text": ""})      # in the shelter he can be talked to, once a day
	it.used.connect(_talk_david)
	its["npc_David"] = it
	# someone is inside: a lamp behind the front windows and muffled movement, audible from the street
	_surv_lamp = OmniLight3D.new()
	_surv_lamp.name = "C5_SurvivorLamp"
	_surv_lamp.light_color = Color(1.0, 0.72, 0.42)
	_surv_lamp.light_energy = 0.0
	_surv_lamp.omni_range = 5.0
	_surv_lamp.shadow_enabled = false
	shouse.add_child(_surv_lamp)
	_surv_lamp.position = SURVIVOR_POS + Vector3(0.3, 1.6, 0.6)
	_surv_sound = AudioStreamPlayer3D.new()
	_surv_sound.name = "C5_SurvivorSounds"
	_surv_sound.stream = _streams["movement"]
	_surv_sound.volume_db = -4.0
	_surv_sound.unit_size = 6.0
	_surv_sound.max_distance = 34.0
	shouse.add_child(_surv_sound)
	_surv_sound.position = SURVIVOR_POS + Vector3(0, 1.0, 0)


func _setup_rest() -> void:
	var r: VeilRestPoint = p4.rest
	if r == null:
		return
	if r.slept.is_connected(p4._on_slept):
		r.slept.disconnect(p4._on_slept)
	r.can_rest = func() -> bool: return Game.has_flag("c5_complete")
	r.slept.connect(_on_rest)


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply() -> void:
	var s := st()
	var done := Game.has_flag("c5_complete")
	# Eddie
	match String(s.get("eddie", "shelter")):
		"following":
			_reparent(eddie, world)
			eddie_follow.recover_behind(2.4)               # a load: screen is black, he is put behind the player
			eddie_follow.start()
		_:
			_reparent(eddie, market)
			world.place_survivor(eddie, EDDIE_SHELTER)
			world.animators["Eddie"].face_towards(ml(STASH))
	if marcus:
		_reparent(marcus, market)
		world.place_survivor(marcus, MARCUS_SPOT)
		world.animators["Marcus"].face_towards(ml(Vector3(-4.1, 1.1, 4.0)))
	# survivor
	match String(s.get("survivor", "house")):
		"following":
			_reparent(survivor, world)
			survivor.visible = true
			survivor_follow.recover_behind(4.0)
			survivor_follow.start()
		"shelter":
			_reparent(survivor, market)
			world.place_survivor(survivor, SURVIVOR_SPOT)
			survivor.visible = true
		_:
			survivor.visible = _survivor_met() and not Game.has_flag("c5_survivor_helped") and not Game.has_flag("ch6_started")      # (from then on he is on his way: door_call.gd)
			if Game.has_flag("c5_david_called") and not Game.has_flag("c5_david_met"):
				_david_out(true)                          # (a load: he is on his porch, calling)
	if VeilWho.gone("David") and Game.has_flag("ch6_started"):
		survivor.visible = false                      # (turned away: nowhere to be seen, whatever the save says)
	_refresh_prompts()
	if Game.has_flag("c5_prepared") and not Game.has_flag("c5_house_reached"):
		world._beacon("c5", hl(Vector3(-1.6, 2.8, 3.0)), Color(0.8, 0.9, 1.0))
	_point_the_way()
	if not Game.has_flag("c5_radio_used"):
		_static.play()
	if done and p4.rest:
		p4.rest.get_parent().visible = true
		p4.rest.interactable.prompt_text = "[E] Sleep"


func _refresh_prompts() -> void:
	var talked := Game.has_flag("c5_talked_both")
	var k := Interactable.key_hint()
	if its.has("npc_Eddie"):
		its["npc_Eddie"].prompt_text = "" if Game.has_flag("c5_eddie_talked") else k + "TALK TO EDDIE"
	if its.has("npc_Marcus"):
		var report := Game.has_flag("c5_returned") and not Game.has_flag("c5_reported")
		its["npc_Marcus"].prompt_text = k + "TALK TO MARCUS" if (not Game.has_flag("c5_marcus_talked") or report) else ""
	its["stash"].prompt_text = ""                  # (the shelter supply crate is where the supplies are checked now)
	its["stash"].collision_layer = 0
	# the front doors: open once the supplies are checked; before that a short contextual note (no dialogue)
	if Game.has_flag("c5_prepared"):
		its["exit"].prompt_text = ""
	elif Game.has_flag("c5_supplies_checked"):
		its["exit"].prompt_text = k + "OPEN DOOR"
	else:
		its["exit"].prompt_text = "NOT YET - TALK TO EDDIE AND MARCUS FIRST" if not talked else "NOT YET - CHECK THE SUPPLIES FIRST"
	its["radio"].prompt_text = k + "INVESTIGATE RADIO" if Game.has_flag("c5_supplies_done") and not Game.has_flag("c5_radio_used") else ""
	_update_marker()


## The one active destination for the HUD marker (only the current objective's target; cleared when done).
func _update_marker() -> void:
	if Game.has_flag("ch6_started"):
		return                                    # Chapter 6 owns the marker from here on
	var t: Variant = null
	var label := ""
	if Game.has_flag("c5_complete"):
		t = null
	elif not Game.has_flag("c5_eddie_talked") and st().get("eddie", "") != "following":
		t = eddie
		label = "EDDIE"
	elif not Game.has_flag("c5_marcus_talked"):
		t = marcus
		label = "MARCUS"
	elif not Game.has_flag("c5_supplies_checked"):
		var crate = world.expedition.supply_chest if world.get("expedition") and world.expedition.get("supply_chest") else null
		t = (crate as Node3D).global_position + Vector3(0, 0.9, 0) if crate else ml(STASH + Vector3(0, 0.3, 0))
		label = "SUPPLIES"
	elif not Game.has_flag("c5_prepared"):
		t = ml(_door_spot())
		label = "EXIT"
	elif not Game.has_flag("c5_left_store"):
		t = ml(Vector3(0, 1.4, -2.5))
		label = "EXIT"
	elif not Game.has_flag("c5_house_reached"):
		t = hl(Vector3(-1.6, 1.6, 3.0))
		label = "HOUSE"
	elif not Game.has_flag("c5_supplies_done"):
		t = _next_container()
		label = "SEARCH"
	elif not Game.has_flag("c5_radio_used"):
		t = radio
		label = "RADIO"
	elif not Game.has_flag("c5_david_called"):
		t = hl(Vector3(-1.6, 1.6, 3.0))
		label = "EXIT"
	elif not Game.has_flag("c5_david_met"):
		t = survivor.global_position + Vector3(0, 1.2, 0)
		label = "NEXT DOOR" if not _david_running else "DAVID"
	elif not Game.has_flag("c5_returned"):
		t = ml(Vector3(0, 1.4, -1.5)) if not _in_store(market.to_local(player.global_position)) else ml(Vector3(0, 1.4, 5.0))
		label = "SUPERMARKET"
	elif not Game.has_flag("c5_reported"):
		t = marcus
		label = "MARCUS"
	hud.set_marker(t, label)
	marker_target = t


var marker_target: Variant = null      ## tests


## The nearest container that still holds loot (the drawer / cabinet itself, not the hidden item).
func _next_container() -> Variant:
	var best: Variant = null
	var bd := INF
	for id in scav.loot:
		var it: Interactable = scav.loot[id]
		if it.taken:
			continue
		var c: Interactable = scav._loot_container[id]
		var p := c.focus_point()
		var d := p.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = p
	return best


func _reparent(n: Node3D, to: Node) -> void:
	if n.get_parent() != to:
		n.reparent(to, true)


# ------------------------------------------------------------------ scene 1: morning
func _talk_eddie(_b: Node) -> void:
	if Game.has_flag("c5_eddie_talked") or _busy.get("talk", false) or st().get("eddie", "") == "following":
		return
	_busy["talk"] = true
	its["npc_Eddie"].prompt_text = ""
	await _talk("c5_eddie_morning", eddie)
	await _talk("c5_eddie_car", eddie)
	Game.set_flag("c5_eddie_talked")
	_busy["talk"] = false
	_after_talk()


func _talk_marcus(_b: Node) -> void:
	if _busy.get("talk", false):
		return
	if Game.has_flag("c5_returned") and not Game.has_flag("c5_reported"):
		_report()
		return
	if Game.has_flag("c5_marcus_talked"):
		return
	_busy["talk"] = true
	its["npc_Marcus"].prompt_text = ""
	await _talk("c5_marcus_morning", marcus)
	Game.set_flag("c5_marcus_talked")
	_busy["talk"] = false
	_after_talk()


## David in the shelter (when he was brought along): a few words a day, until the night of Chapter 9 (chapter8.gd).
func _david_line() -> String:
	if String(st().get("survivor", "")) != "shelter" or Game.has_flag("ch8_started"):
		return ""
	var id := "c7_david_home" if Game.has_flag("ch7_started") else ("c6_david_home" if Game.has_flag("ch6_started") else ("c5_david_home" if Game.has_flag("c5_reported") else ""))
	if Game.has_flag("david_let_in") and Dialogue.data.has(id + "_asked"):      # (he came by himself)
		id += "_asked"
	return "" if id == "" or Game.has_flag("said_" + id) else id


func _talk_david(_b: Node) -> void:
	var id := _david_line()
	if id == "" or _busy.get("talk", false) or world.in_talk():
		return
	_busy["talk"] = true
	Game.set_flag("said_" + id)
	await _talk(id, survivor)
	_busy["talk"] = false


func _after_talk() -> void:
	if Game.has_flag("c5_eddie_talked") and Game.has_flag("c5_marcus_talked"):
		var first := not Game.has_flag("c5_talked_both")
		Game.set_flag("c5_talked_both")
		if first:
			await _marcus_gives_map()
	_refresh_prompts()


## The morning talks are over: Marcus hands the player the old town map on the spot (no waiting around next to Eddie for it).
func _marcus_gives_map() -> void:
	var nav = world.get("nav")
	if nav == null or Game.has_flag("map_acquired") or marcus == null:
		return
	nav._giving = true
	await get_tree().create_timer(0.4, false).timeout
	var ok: bool = await world.converse(["map_intro_marcus"], [marcus]) if world.has_method("converse") else false
	if not ok:
		Dialogue.say("map_intro_marcus", false, true)
	while Dialogue.is_busy() or world.conversing:
		await Game.clock.frame
	nav._acquired("")
	nav._giving = false


# ------------------------------------------------------------------ scene 2: prepare (closest existing storage UI: the inventory panel)
func _check_supplies(_b: Node) -> void:
	if not Game.has_flag("c5_talked_both") or Game.has_flag("c5_supplies_checked"):
		return
	if not hud.inv_panel.visible:
		hud.toggle_inventory()
	Sfx.play("pickup", ml(STASH), -12.0, 0.7)
	Game.set_flag("c5_supplies_checked")
	_refresh_prompts()


func _head_out(_b: Node) -> void:
	if not Game.has_flag("c5_supplies_checked") or Game.has_flag("c5_prepared") or _busy.get("out", false):
		return
	_busy["out"] = true
	var i: int = await p4.choice.ask("Head out with Eddie now?", ["Let's go", "Not yet"], player)
	if i != 0:
		_busy["out"] = false
		return
	if hud.inv_panel.visible:
		hud.toggle_inventory()
	its["exit"].prompt_text = ""
	_set_doors(true)                              # pulled open first, so nobody walks into a moving door
	var a: Node = world.animators["Eddie"]
	world.npc_walk("Eddie", Vector3(1.5, 0.04, 4.3), 1.5)       # by the right-hand opening of the vestibule wall
	Dialogue.say("c5_eddie_exit", false, true)
	await _wait_for(func(): return not a.is_walking(), 8.0)
	while Dialogue.is_busy():
		await Game.clock.frame
	_set_doors(true)
	st()["eddie"] = "following"
	_reparent(eddie, world)
	eddie_follow.start(_eddie_exit_route())      # out through the doors first: the player may already be outside by now
	Game.set_flag("c5_prepared")                 # saves (flags auto-save) with Eddie following
	world._beacon("c5", hl(Vector3(-1.6, 2.8, 3.0)), Color(0.8, 0.9, 1.0))
	_busy["out"] = false
	_refresh_prompts()


# ------------------------------------------------------------------ scenes 3-4: street, house, supplies
func _entered_house() -> void:
	if not Game.has_flag("c5_prepared") or Game.has_flag("c5_house_reached"):
		return
	world._clear_beacon("c5")
	Game.set_flag("c5_house_reached")
	Dialogue.say("c5_house_enter", false, true)
	_refresh_prompts()


func _on_pickup(_by: Node, kind: String) -> void:
	await Game.clock.frame                 # the pickup's story flag is set right after `used`
	if kind == "batteries" and p4.flashlight:
		p4.flashlight.add_spares(2)                 # the pack really refills the flashlight's spare count
	if not Game.has_flag("c5_found_said"):
		Game.set_flag("c5_found_said")
		Dialogue.say("c5_found_supplies", false, true)
	if Game.has_flag("c5_got_food") and Game.has_flag("c5_got_batteries") and Game.has_flag("c5_got_medical"):
		Game.set_flag("c5_supplies_done")
	_refresh_prompts()


# ------------------------------------------------------------------ scene 5: the radio (once)
func _use_radio(_b: Node) -> void:
	if not Game.has_flag("c5_supplies_done") or Game.has_flag("c5_radio_used"):
		return
	radio_runs += 1
	Game.set_flag("c5_radio_used")
	its["radio"].prompt_text = ""
	# nobody walks out on this: the kitchen until it is over, both doors of the house shut (what comes is at the kitchen window)
	world.stay.room("c5_radio", house, KITCHEN, [its.get("c5/%s/INT_Door_Front" % HOUSE), its.get("c5/%s/INT_Door_Back" % HOUSE)])
	await (radio as VeilRadio).play_broadcast("c5_radio_broadcast")
	await get_tree().create_timer(1.2, false).timeout      # the transmission stops: silence
	await _talk("c5_radio_eddie", eddie)
	# it was loud, and something has heard it (moments.gd)
	var mo := VeilMoments.of(world)
	await world.stay.back("c5_radio")
	mo.hold(true)
	await mo.window(hl(Vector3(-3.0, 2.12, 11.4)), house.global_basis.z.normalized(), [hl(Vector3(-3.0, 3.3, 10.6)), hl(Vector3(-2.6, 3.4, 8.8)), hl(Vector3(-2.2, 3.4, 7.0)), hl(Vector3(-1.8, 3.4, 5.2)), hl(Vector3(-1.6, 3.2, 3.6))], _pane_out)
	mo.hold(false)
	Sfx.play_music("res://game/audio/score/search.ogg", true, -10.0, 2.0)      # until they are back
	await _say_wait("c5_window_after")
	world.stay.done("c5_radio")
	Game.set_flag("c5_radio_done")
	_refresh_prompts()


## The kitchen window has been broken in (it stays so after a load).
var _pane_gone := false


func _pane_out() -> void:
	if not _pane_gone:
		_pane_gone = true
		VeilMoments.break_pane(house, hl(Vector3(-3.0, 2.12, 11.4)))


func _on_line(speaker: String, text: String, _d: float) -> void:
	if speaker == "Radio" and radio and is_instance_valid(radio):
		_play("static_burst" if text == "[STATIC]" else "radio_voice", radio.global_position, -6.0 if text == "[STATIC]" else -14.0)


# ------------------------------------------------------------------ scene 6: David, and the house behind them
## Nobody misses him any more: once they are out of the cottage he calls from his porch next door (the objective, the marker and the diamond say so), and when they walk off without him he comes running and the talk
## happens in the street. What is said to him is still the player's choice, and what follows from it (the report to Marcus, the shelter talks, who came in at night in Chapter 9) goes by it.
const PORCH := Vector3(-0.3, 0.58, 2.8)               ## where he stands and calls (shouse-local; the railing opens at the west steps)
const PORCH_WAY := [Vector3(-3.0, 0.58, 2.8), Vector3(-3.0, 0.58, 2.1), Vector3(-3.0, 0.0, 0.8)]
const WALKED_OFF := -12.0                             ## shouse-local z: the player is past the yards, on the way home
var _david_running := false
var _run_t := 0.0
var _call_t := 0.0
var _calls := 0
var _was_out := false                                 ## the player has been out of the cottage since the radio (only then is the way back in deadly)
var _house_said := false
var house_report := {}                                ## tests


func _survivor_met() -> bool:
	return Game.has_flag("c5_survivor_helped") or Game.has_flag("c5_survivor_informed") or Game.has_flag("c5_survivor_left")


func _david_wanted() -> bool:
	return Game.has_flag("c5_radio_done") and not Game.has_flag("c5_david_met") and not Game.has_flag("c5_returned")


func _david_door() -> Interactable:
	return its.get("c5/%s/INT_Door_Front" % SURVIVOR_HOUSE)


## The diamond: over his porch until he has been spoken to, then over the supermarket.
func _point_the_way() -> void:
	if not Game.has_flag("c5_radio_done") or Game.has_flag("c5_returned"):
		return
	if Game.has_flag("c5_david_met"):
		world._beacon("c5", ml(Vector3(0, 3.0, -1.5)), Color(0.8, 0.9, 1.0))
	elif Game.has_flag("c5_david_called"):
		world._beacon("c5", shouse.global_transform * (PORCH + Vector3(0, 2.3, 0)), Color(0.8, 0.9, 1.0))


## Lamp on, somebody moving about: his house is lived in while he can still be found. His door is not the player's to open until he has opened it.
func _survivor_cues() -> void:
	var sdoor := _david_door()
	if sdoor != null and is_instance_valid(sdoor):
		sdoor.collision_layer = 8 if (_survivor_met() or sdoor.is_open or Game.has_flag("c5_returned")) else 0
	var findable := _david_wanted()
	_surv_lamp.light_energy = 0.9 if findable or (_survivor_met() and not Game.has_flag("c5_survivor_helped")) else 0.0
	if findable and not _surv_sound.playing:
		_surv_sound.play()
	elif not findable and _surv_sound.playing:
		_surv_sound.stop()


## Out through his own front door on to the porch.
func _david_out(at_once := false) -> void:
	survivor.visible = true
	var door := _david_door()
	if door and not door.is_open:
		door.set_open(true)
	if at_once:
		(survivor as VeilSurvivorBody).place_at(shouse.global_transform * PORCH)
	else:
		var a: Node = world.animators["Survivor"]
		a.walk_to([Vector3(-0.3, 0.6, 4.0), PORCH], 2.6)


func _david(dt: float) -> void:
	if not _david_wanted():
		return
	var pl := shouse.to_local(player.global_position)
	var talking: bool = Dialogue.is_busy() or world.player_held()
	if not Game.has_flag("c5_david_called"):
		# out of the cottage, and what came in after them has been heard
		if _was_out and _house_said and not talking and player.global_position.distance_to(hl(Vector3(-1.6, 0.6, 3.4))) > 4.0:
			Sfx.play("door_close", shouse.global_transform * Vector3(-0.3, 1.2, 3.4), 2.0, 0.8)
			_david_out()
			Game.set_flag("c5_david_called")
			Dialogue.say("c5_david_calls", false, true)
			_point_the_way()
			_refresh_prompts()
		return
	if _busy.get("survivor", false):
		return
	var a: Node = world.animators["Survivor"]
	var gap := ((survivor.global_position - player.global_position) * Vector3(1, 0, 1)).length()
	if _david_running:
		_run_t += dt
		if gap < 3.4 and absf(survivor.global_position.y - player.global_position.y) < 1.5 and not talking:
			_survivor_encounter("c5_survivor_street")
		elif _run_t > 60.0 and gap > 12.0 and not world.on_screen(survivor.global_position):
			_david_lost()                                # (something holds him up for good: the way home is never barred by it; he turns up in Chapter 9 on his own)
		return
	if not a.is_walking():
		a.face_towards(player.global_position)
	if gap < 5.2 and pl.z > -8.0 and not _in_house(player.global_position):
		_survivor_encounter("c5_survivor")
	elif pl.z < WALKED_OFF:
		_david_running = true
		_run_t = 0.0
		if not talking:
			Dialogue.say("c5_david_runs", false, true)
		_reparent(survivor, world)
		survivor_follow.gap = 1.7
		survivor_follow.start(PORCH_WAY.map(func(q): return shouse.global_transform * (q as Vector3)))
	else:
		_call_t += dt
		if _call_t > 13.0 and _calls < 3 and not talking:
			_call_t = 0.0
			_calls += 1
			Dialogue.say("c5_david_again", false, true)


func _david_lost() -> void:
	_david_running = false
	survivor_follow.stop()
	_reparent(survivor, shouse)
	survivor.visible = false
	Game.set_flag("c5_david_met")
	_point_the_way()
	_refresh_prompts()


func _survivor_encounter(id := "c5_survivor") -> void:
	if not _david_wanted() or _survivor_met() or _busy.get("survivor", false):
		return
	_busy["survivor"] = true                       # runtime only: a load before the choice offers it again
	_busy["in_street"] = _david_running
	if _david_running:
		survivor_follow.stop()
	if Dialogue.is_busy():
		await _wait_for(func(): return not Dialogue.is_busy(), 20.0)
	var a: Node = world.animators["Survivor"]
	await _wait_for(func(): return not a.is_walking(), 3.0)
	a.face_towards(player.global_position)
	_talk_start(id, survivor)


func _on_choices(id: String, choices: Array) -> void:
	if not id in ["c5_survivor", "c5_survivor_street"] or _survivor_met():
		return
	var texts: Array = []
	for c in choices:
		texts.append(c["text"])
	var i: int = await p4.choice.ask("", texts, player)
	var c: Dictionary = choices[clampi(i, 0, choices.size() - 1)]
	Game.set_flag(c["flag"])
	await _say_wait(c["next"])
	var street: bool = _busy.get("in_street", false)
	_david_running = false
	if c["flag"] == "c5_survivor_helped":
		st()["survivor"] = "following"
		_reparent(survivor, world)
		survivor_follow.gap = 4.2
		survivor_follow.start([] if street else PORCH_WAY.map(func(q): return shouse.global_transform * (q as Vector3)))
		Game.set_flag("c5_survivor_following")
	else:
		_david_home()
	Game.set_flag("c5_david_met")
	_point_the_way()
	_refresh_prompts()


## Not brought along: he goes back in, on his own feet, and shuts his door.
func _david_home() -> void:
	_reparent(survivor, shouse)
	world.place_survivor(survivor, SURVIVOR_POS)
	var a: Node = world.animators["Survivor"]
	await _wait_for(func(): return not a.is_walking(), 40.0)
	await get_tree().create_timer(0.6, false).timeout
	var door := _david_door()
	if door and door.is_open and not Game.has_flag("c5_returned") and shouse.to_local(player.global_position).z < 2.0:
		door.set_open(false)


## The cottage after the radio: another one has come in through the broken window as they went out. It is heard from outside, Eddie says so twice, and whoever goes back in all the same does not come out.
func _house_tick() -> void:
	if not Game.has_flag("c5_radio_done") or Game.has_flag("c5_returned") or _busy.get("house", false):
		return
	var pl := house.to_local(player.global_position)
	var from_door := Vector2(pl.x + 1.6, pl.z - 3.4).length()
	if not _in_house(player.global_position):
		if from_door > 2.2 and not _was_out:
			_was_out = true
			VeilCarSounds.play("glass", hl(Vector3(-3.0, 1.8, 11.2)), -2.0)      # (over what is left of the pane)
			Sfx.play("impact", hl(Vector3(-2.6, 1.0, 9.6)), 4.0)
			Sfx.bank_at("sk_fury", hl(Vector3(-2.6, 1.0, 8.6)), 2.0, 8.0)
		if _was_out and not _house_said and not Dialogue.is_busy() and not world.player_held():
			_house_said = true
			if not Game.has_flag("c5_david_called"):
				Dialogue.say("c5_house_taken", false, true)
		_near_t -= 0.2
		if _was_out and _house_said and from_door < 3.6 and pl.z < 3.4 and _near_t <= 0.0 and not Dialogue.is_busy():
			_near_t = 14.0                                # at the foot of the steps again
			Sfx.bank_at("sk_stalk", hl(Vector3(-1.6, 2.4, 5.0)), 2.0, 5.0)
			Dialogue.say("c5_house_near", false, true)
		return
	if _was_out and pl.z > 4.3 and not world.in_talk() and player.get("health") > 0.0:
		_busy["house"] = true
		house_report["taken"] = true
		Dialogue.clear()
		var fd: Interactable = its.get("c5/%s/INT_Door_Front" % HOUSE)
		if fd and fd.is_open:
			fd.set_open(false)
		var mo := VeilMoments.of(world)
		await mo.taken(house.global_transform.origin.y + 3.1)
		house_report["deg"] = mo.report.get("taken_deg", -1.0)
		_busy["house"] = false


var _near_t := 0.0


# ------------------------------------------------------------------ scenes 7-8: return and report
func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or player == null:
		return
	_tick = 0.2
	_survivor_cues()
	its["npc_David"].prompt_text = Interactable.key_hint() + "TALK TO DAVID" if _david_line() != "" else ""
	its["npc_David"].collision_layer = 8 if its["npc_David"].prompt_text != "" else 0
	if not Game.has_flag("c5_prepared"):
		return
	if not _pane_gone and Game.has_flag("c5_radio_done"):
		_pane_out()
	_house_tick()
	_david(0.2)
	var pl := market.to_local(player.global_position)
	var el := market.to_local(eddie.global_position)
	var following := String(st().get("eddie", "")) == "following"
	# the front doors (unpowered since Chapter 3) are pulled open while someone is at them, shut when all are clear
	var near := _near_doors(pl) or _near_doors(el) or _followers_near_doors()
	if survivor.visible:
		near = near or _near_doors(market.to_local(survivor.global_position))
	if Game.has_flag("ch6_started") or (world.expedition != null and world.expedition.active()):
		pass                                      # Chapter 6 runs the doors from here on (a supply run: the trip does)
	elif Game.has_flag("c5_returned"):
		if _doors_open and not near:
			_set_doors(false)                         # home: pulled shut once everyone is clear of them
	elif near != _doors_open and (_near_doors(pl) or not near) \
			and not (near and world.expedition != null and world.expedition.doors_held()):
		_set_doors(near)                          # (shelter time: only "[E] Leave Shelter" opens them)
	if following and not Game.has_flag("c5_left_store") and _away_from_store(pl, 2.0):
		Game.set_flag("c5_left_store")
	_update_marker()
	if following and not Game.has_flag("c5_street_said") and _away_from_store(pl, 10.0) and not Dialogue.is_busy():
		Game.set_flag("c5_street_said")
		Dialogue.say("c5_street", false, true)
	if Game.has_flag("c5_david_met") and not Game.has_flag("c5_returned") and not Game.has_flag("c5_return_said") and not _in_house(player.global_position) \
			and shouse.to_local(player.global_position).z < WALKED_OFF + 2.0 and not Dialogue.is_busy() and not world.player_held():
		Game.set_flag("c5_return_said")
		Dialogue.say("c5_return", false, true)
	if Game.has_flag("c5_david_met") and not Game.has_flag("c5_returned"):
		var surv_following := String(st().get("survivor", "")) == "following"
		var player_in := _in_store(pl)
		# once the player is in the sales hall the companions close up, so nobody stops in the vestibule
		eddie_follow.gap = 1.0 if player_in else 2.4
		if surv_following:
			survivor_follow.gap = 1.6 if player_in else 4.2
		var surv_ok := not surv_following or _in_store(market.to_local(survivor.global_position), 0.1)
		if player_in and _in_store(el, 0.1) and surv_ok:
			_returned()


## market-local point inside the sales hall / back rooms (past the vestibule wall), with an optional margin
func _in_store(l: Vector3, margin := 0.0) -> bool:
	return l.z > INSIDE_Z + margin and l.z < 17.6 and absf(l.x) < 20.0


## market-local point outside the building footprint (x -20..20, z 0..17.6) by at least `m` metres
func _away_from_store(l: Vector3, m: float) -> bool:
	var dx := maxf(absf(l.x) - 20.0, 0.0)
	var dz := maxf(maxf(-l.z, l.z - 17.6), 0.0)
	return Vector2(dx, dz).length() > m


## Any companion who is following the player (Eddie, Marcus, Ruth, Sarah, a rescued survivor, a scavenging partner) is at the doors: they open for them too, and stay open until they are through.
func _followers_near_doors() -> bool:
	for f in get_tree().get_nodes_in_group("veil_companion_follow"):
		if f.get("active") == true and is_instance_valid(f.npc) and _near_doors(market.to_local((f.npc as Node3D).global_position)):
			return true
	return false


func _near_doors(l: Vector3) -> bool:
	return absf(l.x) < 4.0 and l.z > -5.0 and l.z < INSIDE_Z          # outside the doors or in the vestibule


func _in_house(p: Vector3) -> bool:
	var l := house.to_local(p)
	var r: Array = HOUSE_RECT
	return l.x > r[0].x and l.x < r[1].x and l.z > r[0].y and l.z < r[1].y and l.y < 3.5


func _returned() -> void:
	world._clear_beacon("c5")
	eddie_follow.stop()
	_reparent(eddie, market)
	st()["eddie"] = "shelter"
	world.npc_walk("Eddie", EDDIE_SHELTER, 1.3)
	if String(st().get("survivor", "")) == "following":
		survivor_follow.stop()
		_reparent(survivor, market)
		st()["survivor"] = "shelter"
		world.npc_walk("Survivor", SURVIVOR_SPOT, 1.2)
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)
	Game.set_flag("c5_returned")                 # saves with everyone back in the shelter
	_refresh_prompts()


func _report() -> void:
	if Game.has_flag("c5_reported") or _busy.get("report", false):
		return
	_busy["report"] = true
	its["npc_Marcus"].prompt_text = ""
	await _talk("c5_report", marcus)
	if Game.has_flag("c5_survivor_helped"):
		await _say_wait("c5_report_survivor")
	elif _survivor_met():
		await _say_wait("c5_report_david_told" if Game.has_flag("c5_survivor_informed") else "c5_report_david_left")
	Game.set_flag("c5_reported")
	_busy["report"] = false
	_complete()


func _complete() -> void:
	if Game.has_flag("c5_complete"):
		return
	Game.set_flag("c5_complete")                 # Chapter 6 is NOT started here
	_refresh_prompts()
	if p4.rest:
		p4.rest.get_parent().visible = true
		p4.rest.interactable.prompt_text = "[E] Sleep"
	await hud.chapter_complete(6)


func _on_rest(_id: String) -> void:
	# the next morning is Chapter 6 (game/world/chapter6.gd); started while the screen is still black
	var report: Dictionary = p4.record_night("c5_rested")
	Game.set_flag("c5_rested")
	_start_chapter6(false)
	if p4.flashlight:
		p4.flashlight.set_on(false)
	await get_tree().create_timer(0.6, false).timeout
	await hud.chapter_present(7, "THE SUPERMARKET  -  THE NEXT MORNING")
	player.set("controls_enabled", true)
	p4.show_night_report(report)
	p4.rest.interactable.prompt_text = "[E] Sleep"


# ------------------------------------------------------------------ helpers
var doors_smashed := false              ## the Hounds are through them (evacuation.gd): nothing shuts them any more


func _set_doors(open: bool, for_somebody := false) -> void:      # for_somebody: one of theirs is standing outside (roll_call.gd)
	if doors_smashed and not open:
		return
	if open == _doors_open:
		return
	# the doors stay SHUT while something has to happen inside first (the gun handover): nobody inside gets out until it is done (a player outside can always come in)
	if open and not for_somebody and world.get("sidearm") != null and world.sidearm.handover_pending() and _in_store(market.to_local(world.player.global_position)):
		return
	_doors_open = open
	for tw in _door_tweens:
		if tw and tw.is_valid():
			tw.kill()                                 # never two tweens fighting over a door leaf
	_door_tweens.clear()
	for d in world._auto_doors:
		var leaf: Node3D = d[0]
		var t: Transform3D = d[1]
		if open:
			t = Transform3D(t.basis, t.origin + t.basis * d[2])
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(leaf, "transform", t, 0.8)
		_door_tweens.append(tw)
	Sfx.play("door_open" if open else "door_close", ml(Vector3(0, 1.2, 0.2)), -4.0, 0.7)


## A stationary NPC conversation: through the world's talk camera (zoom on the speaker, player held); falls
## back to plain timed lines when no talk camera is possible (in the car, an encounter, NPC not in view).
## `more`: what follows in the same breath (one conversation, so a skip skips all of it).
func _talk(id: String, npc: Node3D, more: Array = []) -> void:
	var ok := false
	if npc and world.has_method("converse"):
		ok = await world.converse([id] + more, [npc])
	var held := false
	if not ok:
		held = world.player.controls_enabled
		world.player.controls_enabled = false
		world.player.velocity = Vector3.ZERO
		Dialogue.say(id, false, true)
		for m in more:
			while Dialogue.is_busy():
				await Game.clock.frame
			Dialogue.say(m, false, true)
	await Game.clock.frame
	while Dialogue.is_busy() or (world.get("conversing") == true):
		await Game.clock.frame
	if held:
		world.player.controls_enabled = true


## Start a conversation that may lead into a choice (not awaited): talk camera when the NPC can be framed,
## otherwise the same lines as plain subtitles (a doorway can hide them from the camera).
func _talk_start(id: String, npc: Node3D) -> void:
	var ok := false
	if npc and world.has_method("converse") and world.get("conversing") != true:
		ok = await world.converse([id], [npc])
	if not ok:
		Dialogue.say(id, false, true)


func _say_wait(id: String) -> void:
	world.stay.here("say", 5.0)                       # (the story waits for these words: whoever is spoken to stays in earshot)
	Dialogue.say(id, false, true)
	await Game.clock.frame
	while Dialogue.is_busy():
		await Game.clock.frame
	world.stay.done("say")


func _wait_for(cond: Callable, seconds: float) -> void:
	var t := 0.0
	while not cond.call() and t < seconds:
		await Game.clock.frame
		t += get_process_delta_time()


func _make_sounds() -> void:
	_streams["static_loop"] = Sfx._make(2.0, _static_wave, true)
	_streams["static_burst"] = Sfx._make(1.1, _burst_wave)
	_streams["radio_voice"] = Sfx._make(2.4, _voice_wave)
	_streams["movement"] = Sfx._make(7.0, _movement_wave, true)


func _static_wave(t: float, i: int) -> float:
	return Sfx._noise(i) * 0.32 * (0.75 + 0.25 * sin(t * 5.0 + sin(t * 1.3) * 2.0))


func _burst_wave(t: float, i: int) -> float:
	return Sfx._noise(i) * 0.7 * (1.0 - t / 1.1) * (0.6 + 0.4 * sin(t * 90.0))


## muffled movement behind walls: a few soft thumps and a dragged-object scrape inside a 7 s loop
func _movement_wave(t: float, i: int) -> float:
	var out := 0.0
	for k in [0.6, 1.05, 3.9, 5.2]:
		var dt: float = t - k
		if dt >= 0.0 and dt < 0.5:
			out += sin(TAU * 62.0 * dt) * exp(-dt * 14.0) * 0.8 + Sfx._noise(i) * exp(-dt * 30.0) * 0.25
	var sc := t - 2.3
	if sc > 0.0 and sc < 1.1:
		out += Sfx._noise(i) * 0.16 * sin(PI * sc / 1.1) * (0.6 + 0.4 * sin(sc * 47.0))
	return out


## a band-limited murmur under the radio subtitles (no recorded voice): two wavering tones + hiss
func _voice_wave(t: float, i: int) -> float:
	var env := clampf(t * 4.0, 0.0, 1.0) * clampf((2.4 - t) * 4.0, 0.0, 1.0) * (0.55 + 0.45 * sin(t * 11.0))
	return (sin(TAU * 180.0 * t) * 0.25 + sin(TAU * 410.0 * t + sin(t * 7.0)) * 0.12) * env + Sfx._noise(i) * 0.08


func _play(id: String, at: Vector3, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[id]
	p.volume_db = db
	p.unit_size = 4.0
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
