extends Node
class_name VeilChapter9
## THE VEIL - displayed CHAPTER 10 "The Fall of the Supermarket" (Act III; internal ids keep the file's own
## numbering: chapter9.gd, flags ch9_*, chapter_9_complete). Starts when the player sleeps after the previous
## chapter (flag ch8_rested); created by chapter8.gd. State: story flags + Game.world_state["ch9"]; loads rebuild
## the chapter from them without replaying finished events or consuming anything twice.
##
## Marcus's decision talk (Eddie, Ruth join in) -> prepare: medical supplies (the shelter's first-aid stock), food
## and water (from the communal stock: real units, nothing that is not there), the flashlight check (switch it on),
## a word with Eddie, Ruth and Sarah -> the warning (distant impacts, scraping at the back, flicker, a shape in the
## fog beyond the storefront; first person) -> the fall: the doorway barricade gives, a Hound forces its way in,
## another prowls at the front doors -> ESCAPE: the group follows the player (Chapter 5-8 follower) east through
## the store, the staff door, the back corridor and out of the rear exit -> Marcus's moment: a Hound pins him in
## the corridor; how long he can hold on depends on his trust in the protagonist (Chapter 4 "we can't leave Noah",
## Chapter 7 "we'll find him"): 4 / 8 / 12 s for the player to pull him free (Outcome A) or he is dragged away in
## a cut to black (Outcome B; never random) -> outside: a look back at the store, the roll call (reflects who made
## it) -> the temporary rendezvous (Ruth and Sarah's old front yard, Chapter 7's house) -> "CHAPTER 10 COMPLETE".
## The supermarket is lost as a shelter afterwards. The next chapter is not started. Noah is not found here.

const FOLLOW := preload("res://game/npc/companion_follow.gd")
const HOUND_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const FIRST_AID := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Medical/INV_FirstAidKit.glb")
const BOX_STACK := preload("res://THE_VEIL_ASSETS_V2/03_Residential/Furniture/RES_CardboardBox_Stack.glb")
const GONDOLA := preload("res://THE_VEIL_ASSETS_V2/04_Commercial/Shared_Props/COM_Gondola_Shelf.glb")
const PAPERS := preload("res://THE_VEIL_ASSETS_V2/09_Horror_Atmosphere/Abandoned_Props/ABN_ScatteredPapers.glb")
const BAGS := preload("res://THE_VEIL_ASSETS_V2/09_Horror_Atmosphere/Abandoned_Props/ABN_GroceryBags_Spilled.glb")
const FRONT_HOUNDS := [Vector3(-1.5, 0.0, -2.4), Vector3(0.2, 0.0, -2.8), Vector3(1.6, 0.0, -2.3)]     ## three of them at the front glass
const CLERK_SPOT := Vector3(6.6, 0.04, 6.9)                 ## (it was inside a shelf since the store was rebuilt)
const STATE := "ch9"
const CHAPTER := 10                                    # displayed number (game/data/chapters.json)

# ---- supermarket-local (collision-mapped; see chapter8.gd for the layout)
const MARCUS_SPOT := Vector3(4.6, 0.04, 7.5)
const EDDIE_SPOT := Vector3(5.0, 0.04, 6.3)
const RUTH_SPOT := Vector3(2.9, 0.04, 7.45)
const FRONT_BOX := Vector3(2.4, 0.04, 6.4)             # Sarah's seat from the previous chapter
const GROUP_CENTRE := Vector3(3.8, 0.04, 6.8)
const KIT_POS := Vector3(6.6, 1.1, 5.0)                # first-aid stock on the service counter (collider top 1.05)
const PACK_POS := Vector3(13.2, 0.04, 4.4)             # the communal food and water, boxed for the road (by the front wall)
const TIPPED_SHELF := Vector3(-0.9, 0.04, 6.6)         # an overturned gondola between the group and the front doors
const STAFF_DOOR := Vector3(15.5, 1.0, 14.2)
const REAR_EXIT := Vector3(8.0, 1.0, 17.45)
const OUTSIDE := Vector3(8.0, 0.04, 19.6)               # beyond the rear exit (open lot behind the store)
const BACK_PALLET_SHOVED := Vector3(5.6, 0.04, 15.5)    # the old barricade pallets, clear of the corridor
const DOORWAY := Vector3(8.4, 0.04, 14.2)
const BREACH_PALLET := Vector3(7.1, 0.04, 12.6)         # the doorway stack after it is forced
const HOUND_IN := Vector3(8.4, 0.0, 15.4)
const PROWL := [Vector3(4.0, 0.0, 12.9), Vector3(-2.0, 0.0, 12.9), Vector3(1.0, 0.0, 12.9)]
const MARCUS_PIN := Vector3(10.6, 0.04, 15.7)
const PIN_TRIGGER_X := 10.0                             # the player near the rear exit, in the corridor
const OUT_WAIT := [Vector3(7.2, 0.04, 20.6), Vector3(8.8, 0.04, 21.2), Vector3(7.8, 0.04, 22.2)]
const ESCAPED_Z := 18.5
const LIGHTS_DEAD := ["Light_SALES_30", "Light_BACK_10"]  # more of them gone overnight
# ---- the rendezvous is a house on the way the group goes NEXT (west along the back lots), not Ruth and Sarah's old house on the east side:
const RV_HOUSE := "HOUSE_05"                           # the big house (the survivor house of Chapter 5): the roomiest interior within reach of the store rear lot (19 m, about 90 roomy floor cells); its porch faces the back lots, the interior is south of the door (house-local +z)
const RV_ORDER := ["Eddie", "Ruth", "Sarah", "Marcus"]
# ---- (kept for old saves) the former rendezvous: Ruth and Sarah's front yard, house HOUSE_06, Chapter 7 house-local
const RV_LOCAL := Vector3(2.6, 0.05, -1.6)              # yard ground level (the house floor is at 0.6)
const RV_SPOTS := {"Eddie": Vector3(1.4, 0.05, -2.4), "Ruth": Vector3(3.6, 0.05, -2.6), "Sarah": Vector3(4.4, 0.05, -1.7),
	"Marcus": Vector3(2.4, 0.05, -3.2)}

var world: Node
var c8: Node
var c7: Node
var c6: Node
var c5: Node
var p4: Node
var market: Node3D
var player: Node3D
var hud: Node
var eddie: Node3D
var marcus: Node3D
var ruth: Node3D
var sarah: Node3D
var its := {}
var follows := {}
var hounds: Array = []
var hound_in: Node3D                  ## the one that breaks in (and pins Marcus)
var report := {"pin_runs": 0, "lost_runs": 0, "warning_runs": 0, "fall_runs": 0}
var _busy := {}
var _tick := 0.0
var _rv_area: Area3D
var rv_house: Node3D
var rv_door: Interactable
var mover: Node
var _rv_spot_cache := {}
var _pin_left := -1.0
var _props: Array = []
var _kit: Node3D
var front_hound: Node3D               ## the shape pacing beyond the front glass (outside)
var _flash_on_at_step := false


func begin(w: Node, chapter8: Node, restoring: bool) -> void:
	world = w
	c8 = chapter8
	c7 = c8.c7
	c6 = c8.c6
	c5 = c8.c5
	p4 = c8.p4
	market = w.market
	player = w.player
	hud = w.hud
	eddie = w.eddie
	marcus = w.marcus
	ruth = c8.ruth
	sarah = c8.sarah
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"talked": {}, "medical_taken": 0, "food_taken": 0, "water_taken": 0}
	_setup_npcs()
	_setup_supplies()
	_setup_debris()
	_setup_rest()
	mover = load("res://game/world/scene_mover.gd").new()
	mover.name = "Mover"
	add_child(mover)
	mover.setup(w, w.player)
	_setup_rv_house()
	var fresh := not Game.has_flag("ch9_started")
	if fresh:
		Game.set_flag("ch9_started")
		st()["marcus_trust"] = marcus_trust()
	if Game.has_flag("ch9_warning_started") and not Game.has_flag("ch9_fall_started"):       # struck down in the middle of it (or left): everybody is in the store again, as they were before it
		Game.world_state.erase("shelter_npc_positions")
		for f in ["ch9_marcus_saved", "ch9_marcus_lost", "ch9_clerk_dead"]:
			Game.flags.erase(f)
		player.health = maxf(player.health, 60.0)
		Game.player_state["health"] = maxf(float(Game.player_state.get("health", 0.0)), 60.0)
	_apply()
	if Game.has_flag("chapter_9_complete"):
		_start_chapter10(true)
	Game.refresh_objective()
	if fresh:
		_title.call_deferred()
	# interrupted cinematics: the warning plays again from its start; the fall resumes at the escape
	if Game.has_flag("ch9_warning_started") and not Game.has_flag("ch9_fall_started"):
		_evac_resume.call_deferred()


func _title() -> void:
	await Game.clock.frame                   # (after a night the card is part of the waking: this is for a start from the menu)
	await hud.chapter_cut(CHAPTER, "THE SUPERMARKET")


func st() -> Dictionary:
	return Game.world_state[STATE]


func ml(p: Vector3) -> Vector3:
	return market.global_transform * p


## Marcus's trust in the protagonist, from the established decisions (narrative bible: "his trust depends on actions
## and dialogue"; "Marcus may die during the supermarket evacuation"): standing with him over Noah on the first night
## (p4_choice_noah) and promising to find Noah on the service road (marcus_trust_search).
func marcus_trust() -> int:
	var t := 0
	if Game.has_flag("p4_choice_noah"):
		t += 1
	if Game.has_flag("marcus_trust_search"):
		t += 1
	return t


## Seconds Marcus can hold on when he is pinned: the player always gets a real chance, longer when he trusts them.
## The breakthrough rescue: a ten-second countdown (survival expansion). Marcus's trust (the established choices)
## is still recorded in st().marcus_trust for later chapters.
const PIN_SECONDS := 10.0
const PIN_BY_TRUST := [7.0, 10.0, 13.0]                 ## story pass (approved): trust 0 / 1 / 2 -> how long Marcus holds on
func pin_window() -> float:
	return float(PIN_BY_TRUST[clampi(int(st().get("marcus_trust", marcus_trust())), 0, 2)])        # (the trust recorded when the chapter began)


# ------------------------------------------------------------------ setup
func _setup_npcs() -> void:
	for pair in [["npc_Marcus", _talk_marcus], ["npc_Eddie", _talk_eddie]]:
		var it: Interactable = p4.its.get(pair[0])
		if it:
			it.used.connect(pair[1])
			its[pair[0]] = it
	for pair in [[ruth, "Ruth", _talk_ruth], [sarah, "Sarah", _talk_sarah]]:
		var it := Interactable.attach(pair[0], {"kind": "custom", "label": pair[1], "prompt_text": ""})
		it.name = "C9_Interact"
		it.used.connect(pair[2])
		its["npc_" + pair[1]] = it
	# Marcus's moment: the same body takes the "pull him free" interaction while he is pinned
	var mi := Interactable.attach(marcus, {"kind": "custom", "label": "Marcus", "prompt_text": ""})
	mi.name = "C9_Pinned"
	mi.used.connect(_free_marcus)
	mi.collision_layer = 0
	its["pinned"] = mi
	for pair in [[eddie, "Eddie", 1.4], [ruth, "Ruth", 2.2], [sarah, "Sarah", 3.0], [marcus, "Marcus", 4.0]]:
		var f: VeilCompanionFollow = FOLLOW.new()
		f.name = "C9_Follow"
		f.gap = pair[2]
		f.walk_speed = 2.0
		f.run_speed = 4.6
		pair[0].add_child(f)
		f.setup(pair[0], player)
		follows[pair[1]] = f


func _setup_supplies() -> void:
	var kit := FIRST_AID.instantiate() as Node3D
	_kit = kit
	kit.name = "C9_FirstAid"
	market.add_child(kit)
	kit.position = KIT_POS
	kit.rotation.y = 0.3
	var it := Interactable.attach(kit, {"kind": "custom", "label": "First Aid", "prompt_text": ""})
	_grow(it)
	it.used.connect(_take_medical)
	its["medical"] = it
	var pack := BOX_STACK.instantiate() as Node3D
	pack.name = "C9_FoodWater"
	market.add_child(pack)
	pack.position = PACK_POS
	pack.rotation.y = 0.2
	var it2 := Interactable.attach(pack, {"kind": "custom", "label": "Food and Water", "prompt_text": ""})
	_grow(it2)
	it2.used.connect(_take_food_water)
	its["food"] = it2
	pack.visible = false                                  # review note #124: the shelter supply bin is the place; no stack of boxes
	_settle.call_deferred([kit])


func _grow(it: Interactable) -> void:
	var c := it.get_child(0) as CollisionShape3D
	var bs := c.shape as BoxShape3D
	bs.size = bs.size.max(Vector3(0.6, 0.5, 0.6))


func _settle(nodes: Array) -> void:
	await Game.clock.tick
	await Game.clock.tick
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for n in nodes:
		var node := n as Node3D
		var ex: Array[RID] = [player.get_rid()]
		for co in node.find_children("*", "CollisionObject3D", true, false):
			ex.append((co as CollisionObject3D).get_rid())
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(node.global_position + Vector3.UP * 0.4,
			node.global_position - Vector3.UP * 1.6, 1, ex))
		if hit:
			node.global_position.y = (hit["position"] as Vector3).y + 0.002


## The store after the night: an overturned gondola lying between the group and the front doors, papers
## and spilled bags. Existing props only; the gondola keeps its own collision (tipped on its side).
func _setup_debris() -> void:
	# (review note #123: the overturned gondola that stood between the group and the doors is gone: it was out of nowhere)
	for spec in [[PAPERS, Vector3(9.6, 0.04, 6.4), 0.4], [BAGS, Vector3(1.6, 0.04, 12.9), 1.1], [PAPERS, Vector3(-6.0, 0.04, 7.0), 2.0]]:
		var n := (spec[0] as PackedScene).instantiate() as Node3D
		market.add_child(n)
		n.position = spec[1]
		n.rotation.y = spec[2]
		# floor clutter only (papers, spilled bags and cans): walked over, never a wall in the aisle
		for co in n.find_children("*", "CollisionObject3D", true, false):
			(co as CollisionObject3D).collision_layer = 0
			(co as CollisionObject3D).collision_mask = 0
		_props.append(n)


func _setup_rest() -> void:
	var r: VeilRestPoint = p4.rest
	if r == null:
		return
	if r.slept.is_connected(c8._on_rest):
		r.slept.disconnect(c8._on_rest)
	r.can_rest = func() -> bool: return false     # no more nights here
	r.get_parent().visible = false


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply() -> void:
	var gone := Game.has_flag("ch9_marcus_lost")
	marcus.visible = not gone
	if Game.has_flag("ch9_escaped"):
		_apply_outside()
	elif Game.has_flag("ch9_fall_started"):
		_apply_fall()
	else:
		_apply_inside()
	_apply_lights()
	_refresh_prompts()
	_guide()


func _show(n: Node3D, at: Vector3, toward: Vector3) -> void:
	c5._reparent(n, market)
	n.visible = true
	var a = world.animators.get(String(n.name))
	if a:
		a.set_seated(false)
		a.turn_to_face = true
		a.set_mood("scared")
	world.place_survivor(n, at)
	if a:
		a.face_towards(ml(toward))


func _apply_inside() -> void:
	for f in follows.values():
		(f as VeilCompanionFollow).stop()
	_show(marcus, MARCUS_SPOT, GROUP_CENTRE)
	_show(eddie, EDDIE_SPOT, GROUP_CENTRE)
	if VeilWho.rs():
		_show(ruth, RUTH_SPOT, GROUP_CENTRE)
	else:
		ruth.visible = false
		sarah.visible = false
	# Sarah: hurt on the floor as the previous chapter left her; she stands once the group moves
	c8._seat_on(c8.hurt_node(), c8._front_box, FRONT_BOX, GROUP_CENTRE + Vector3(1.0, 0, 0))
	_set_rear(false)
	_place_clerk()


## Mid-escape (a load; the fall flag is only set once the group is out): the rear door open, Eddie, Ruth and Sarah waiting in the lot, Marcus beside the player's way out if he lived.
func _apply_fall() -> void:
	_breach_state()
	_place_clerk()
	_set_rear(true)
	var sa = world.animators.get(VeilWho.hurt())
	if sa:
		sa.limp = 1.0
		sa.set_downed("")
	_out_waiting = VeilWho.here(["Eddie", "Ruth", "Sarah"])
	for i in _out_waiting.size():
		var k: String = _out_waiting[i]
		var n: Node3D = {"Eddie": eddie, "Ruth": ruth, "Sarah": sarah}[k]
		c5._reparent(n, market)
		n.visible = true
		world.place_survivor(n, OUT_WAIT[i])
		_start_follow(k, false)
	if not Game.has_flag("ch9_marcus_lost"):
		c5._reparent(marcus, market)
		world.place_survivor(marcus, OUT_WAIT[0] + Vector3(1.2, 0, 0.8))
		_start_follow("Marcus", false)


func _apply_outside() -> void:
	_breach_state()
	_set_rear(false)
	for h in hounds:
		if is_instance_valid(h):
			h.queue_free()
	hounds.clear()
	if Game.has_flag("ch9_rendezvous_reached"):
		for k in follows:
			(follows[k] as VeilCompanionFollow).stop()
		_place_rendezvous()
	else:
		for k in follows:
			if VeilWho.gone(k):
				continue
			_start_follow(k)
	# the supermarket is no longer a shelter: its rest point, supplies and doors are closed for good
	if Game.has_flag("ch9_supermarket_lost"):
		_close_store()


## David (the Chapter 5 survivor in the green apron) is with the group only when the player pulled him free in Chapter 9; otherwise there is no David here. Never shown after he died.
func _place_clerk() -> void:
	var n: Node3D = c8.temp
	if n == null or not is_instance_valid(n):
		return
	if not Game.has_flag("ch8_temp_survivor_saved") or Game.has_flag("ch9_clerk_dead"):
		n.visible = false
		return
	_show(n, CLERK_SPOT, GROUP_CENTRE)


func _start_follow(k: String, snap := true) -> void:
	if k != "Marcus" and VeilWho.gone(k):
		return
	var n: Node3D = {"Eddie": eddie, "Ruth": ruth, "Sarah": sarah, "Marcus": marcus}[k]
	var a = world.animators.get(k)
	if a:
		a.set_seated(false)
		a.turn_to_face = true
		a.set_mood("scared")
	n.visible = true
	var f: VeilCompanionFollow = follows[k]
	if f.active:
		return
	c5._reparent(n, world)
	if snap:
		f.recover_behind(f.gap)
	f.start()


## The rendezvous house: its front door is openable, its hall is the arrival trigger.
func _setup_rv_house() -> void:
	rv_house = world.get_node("Residential/Houses/" + RV_HOUSE)
	if world.has_method("clear_story_glass"):
		world.clear_story_glass(rv_house)
	var fd := rv_house.find_child("INT_Door_Front", true, false) as Node3D
	var dl := rv_house.to_local(fd.global_position)
	var inside := rv_house.to_global(Vector3(dl.x, 1.4, dl.z + 1.8))
	var deg: float = world._toward_deg(fd, 95.0, inside)
	rv_door = Interactable.attach(fd, {"kind": "hinge", "label": "Front Door", "open_deg": deg, "hinge_axis": Vector3.UP, "state_key": "ch9/%s/INT_Door_Front" % RV_HOUSE})
	VeilDoorKeeper.keep(world, rv_door, rv_house, dl.z, func() -> String: return "house_stay" if Game.current_step().get("id", "") in ["c9_complete", "c10_eddie"] else "",
		func() -> Array: return [marcus, eddie, ruth, sarah])      # the plan is made before anybody goes out again (Chapter 11)
	_rv_area = world._area("C9_Rendezvous", rv_house.to_global(Vector3(dl.x, 1.2, dl.z + 2.0)), Vector3(2.6, 2.4, 2.6), 2, func(_b): pass, rv_house.global_transform.basis)


func _rv_door_local() -> Vector3:
	var fd := rv_house.find_child("INT_Door_Front", true, false) as Node3D
	return rv_house.to_local(fd.global_position)


## In front of the door, on the porch side (the interior is house-local +z, the porch is -z).
func _rv_porch() -> Vector3:
	var dl := _rv_door_local()
	return rv_house.to_global(Vector3(dl.x, 0.0, dl.z - 1.4))


## Four places in the hall, found on the real floor (free for a body, reachable from the door, apart from each other), nearest the door first: Eddie, Ruth, Sarah, Marcus.
func _rv_spots() -> Dictionary:
	if not _rv_spot_cache.is_empty():
		return _rv_spot_cache
	var dl := _rv_door_local()
	var floor_ref: float = rv_house.to_global(Vector3(0.0, 0.61, 0.0)).y
	var start_w := rv_house.to_global(Vector3(dl.x, 0.61, dl.z + 1.0))
	var sy: float = mover.floor_at(start_w.x, start_w.z, floor_ref)
	if sy != INF:
		start_w.y = sy
	var cands: Array = []
	for zi in range(0, 14):
		for xi in range(-7, 8):
			var lp := Vector3(dl.x + xi * 0.4, 0.61, dl.z + 1.4 + zi * 0.4)
			var wp := rv_house.to_global(lp)
			var fy: float = mover.floor_at(wp.x, wp.z, floor_ref)
			if fy == INF:
				continue
			var fp := Vector3(wp.x, fy, wp.z)
			var roomy: bool = mover.free_at(fp, 0.5, [0.5, 1.3])
			if not roomy and not mover.free_at(fp, 0.28, [0.5, 1.3]):
				continue
			cands.append({"p": fp, "roomy": roomy, "d": Vector2(lp.x - dl.x, lp.z - dl.z).length()})
	cands.sort_custom(func(a, b): return (0 if a["roomy"] else 1000.0) + a["d"] < (0 if b["roomy"] else 1000.0) + b["d"])
	var chosen: Array = []
	for c in cands:
		var ok := true
		for q in chosen:
			if (c["p"] as Vector3).distance_to(q) < 1.1:
				ok = false
		if not ok or mover.route(start_w, c["p"], 0.28, [0.5, 1.3]).is_empty():
			continue
		chosen.append(c["p"])
		if chosen.size() >= RV_ORDER.size():
			break
	for i in chosen.size():
		_rv_spot_cache[RV_ORDER[i]] = chosen[i]
	# the player gets a place deeper in the living room, clear of the door, the stairs and the others: the most open cell (0.7 m clearance) 2.6 - 6 m from the door and as far from the companions as it goes
	var best: Variant = null
	var best_score := -1.0
	for tier in [[0.7, 2.6, 6.0], [0.55, 2.2, 7.5], [0.28, 2.0, 9.0]]:                  # as roomy and as deep as the house allows
		for c in cands:
			var d: float = c["d"]
			if d < tier[1] or d > tier[2] or not mover.free_at(c["p"], tier[0], [0.5, 1.3]):
				continue
			var m := 99.0
			for q in chosen:
				m = minf(m, (c["p"] as Vector3).distance_to(q))
			if m > best_score and not mover.route(start_w, c["p"], 0.28, [0.5, 1.3]).is_empty():
				best_score = m
				best = c["p"]
		if best != null:
			break
	if best != null:
		_rv_spot_cache["Player"] = best
	return _rv_spot_cache


func _place_rendezvous() -> void:                      ## a LOAD / chapter start only (a safe zone): the hall places are found on the real floor
	var spots := _rv_spots()
	for k in RV_ORDER:
		if VeilWho.gone(k):
			continue
		if not spots.has(k):
			continue
		var n: Node3D = {"Eddie": eddie, "Ruth": ruth, "Sarah": sarah, "Marcus": marcus}[k]
		c5._reparent(n, world)
		n.visible = true
		var a = world.animators.get(k)
		if a:
			a.set_seated(false)
			a.set_downed("")
			a.turn_to_face = true
			a.set_mood("calm")
		world.place_survivor(n, spots[k])
		if a:
			a.face_towards(rv_house.to_global(Vector3(_rv_door_local().x, 1.4, _rv_door_local().z + 4.0)))


func _place_rendezvous_old() -> void:
	for k in RV_SPOTS:
		if k == "Marcus" and Game.has_flag("ch9_marcus_lost"):
			continue
		var n: Node3D = {"Eddie": eddie, "Ruth": ruth, "Sarah": sarah, "Marcus": marcus}[k]
		c5._reparent(n, world)
		n.visible = true
		var a = world.animators.get(k)
		if a:
			a.set_seated(false)
			a.turn_to_face = true
		world.place_survivor(n, c6.hl(RV_SPOTS[k]))
		if a:
			a.face_towards(c6.hl(RV_LOCAL))


func _set_rear(open: bool) -> void:
	var bd: Node3D = p4.its.get("back_door")
	if bd == null:
		return
	var base: Transform3D = p4._base["back"]
	var d: float = world._toward_deg(bd, 88.0, ml(Vector3(8.0, 1.0, 16.4))) if open else 0.0
	bd.transform = Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(d)), base.origin)
	var pal: Node3D = p4._pallets.get("back")
	if pal and open:
		pal.position = BACK_PALLET_SHOVED
		pal.rotation.y = 0.9


func _breach_state() -> void:
	var sp: Node3D = c8._secure_pallet
	if sp:
		sp.position = Vector3(AISLE_CLOSED_X, 0.0, AISLE_Z)       # the aisle across the back doorway (the group left by the staff door)
		sp.rotation.y = 0.0
	if c8._blocker:
		c8._blocker.collision_layer = 0


func _apply_lights() -> void:
	c8._lights("partial")
	for n in LIGHTS_DEAD:
		var l := market.get_node_or_null("Lights/" + n) as Light3D
		if l:
			l.visible = false


func _close_store() -> void:
	if p4.rest:
		p4.rest.get_parent().visible = false
		p4.rest.interactable.prompt_text = ""
	var sup := market.get_node_or_null("ShelterSupplies") as Node3D
	if sup:
		for it in sup.find_children("*", "Interactable", true, false):
			(it as Interactable).collision_layer = 0
	for k in ["medical", "food"]:
		its[k].collision_layer = 0


func _refresh_prompts() -> void:
	var talked: Dictionary = st().get("talked", {})
	var prep := Game.has_flag("ch9_marcus_talked") and not Game.has_flag("ch9_prepared")
	its["npc_Marcus"].prompt_text = "[E] Talk" if not Game.has_flag("ch9_marcus_talked") else ""
	its["npc_Eddie"].prompt_text = "[E] Talk" if prep and not talked.get("Eddie", false) else ""
	for k in ["Ruth", "Sarah"]:
		var on: bool = prep and not talked.get(k, false) and not VeilWho.gone(k)
		its["npc_" + k].prompt_text = "[E] Talk" if on else ""
		its["npc_" + k].collision_layer = 8 if on else 0
	var med_on := prep and not Game.has_flag("ch9_medical_done")
	its["medical"].prompt_text = "[E] Take the Medical Supplies" if med_on else ""
	its["medical"].collision_layer = 8 if med_on else 0
	_kit.visible = not Game.has_flag("ch9_medical_done")
	its["food"].prompt_text = ""
	its["food"].collision_layer = 0
	for k in ["npc_Marcus", "npc_Eddie"]:
		its[k].collision_layer = 8 if its[k].prompt_text != "" else 0
	var pin: bool = _busy.get("pinned", false)
	its["pinned"].prompt_text = "[E] Pull Marcus Free" if pin else ""
	its["pinned"].collision_layer = 8 if pin else 0


func prep_done() -> Dictionary:
	var talked: Dictionary = st().get("talked", {})
	return {"medical": Game.has_flag("ch9_medical_done"), "food": Game.has_flag("ch9_food_done"),
		"light": true,                                  # (review note #125: no flashlight check any more)
		"talks": VeilWho.here(["Eddie", "Ruth", "Sarah"]).all(func(k): return talked.get(k, false))}


func _guide() -> void:
	var t: Variant = null
	var label := ""
	if not Game.has_flag("ch9_marcus_talked"):
		t = marcus
		label = "MARCUS"
	elif not Game.has_flag("ch9_prepared"):
		var p := prep_done()
		var talked: Dictionary = st().get("talked", {})
		if not p["medical"]:
			t = its["medical"].global_position + Vector3(0, 0.3, 0)
			label = "MEDICAL SUPPLIES"
		elif not p["food"]:
			t = ml(Vector3(7.8, 1.0, 6.05))
			label = "EMPTY THE SUPPLY BIN"
		elif not p["talks"]:
			for k in VeilWho.here(["Eddie", "Ruth", "Sarah"]):
				if not talked.get(k, false):
					t = {"Eddie": eddie, "Ruth": ruth, "Sarah": sarah}[k]
					label = k.to_upper()
					break
	elif Game.has_flag("ch9_fall_started") and not Game.has_flag("ch9_escaped") and not _busy.get("pinned", false):
		var pl: Vector3 = market.to_local(player.global_position)
		if pl.z < 14.0:
			t = ml(STAFF_DOOR + Vector3(0, 0.4, 0))
			label = "STAFF DOOR"
		else:
			t = ml(REAR_EXIT + Vector3(0, 0.4, 0))
			label = "REAR EXIT"
	elif _busy.get("pinned", false):
		t = marcus
		label = "MARCUS"
	elif Game.has_flag("ch9_escaped") and not Game.has_flag("ch9_rendezvous_reached") and Game.has_flag("ch9_lookback_done"):
		t = _rv_porch() + Vector3(0, 1.4, 0)
		label = "RENDEZVOUS"
	if hud.has_method("set_marker"):
		hud.set_marker(t, label)


var _obj_txt := ""


# ------------------------------------------------------------------ scene 1: the decision
func _talk_marcus(_b: Node) -> void:
	if Game.has_flag("ch9_marcus_talked") or _busy.get("talk", false) or not Game.has_flag("ch9_started"):
		return
	_busy["talk"] = true
	its["npc_Marcus"].prompt_text = ""
	await _talk_group("c9_decision", [marcus, eddie, ruth])
	Game.set_flag("ch9_marcus_talked")
	_busy["talk"] = false
	_refresh_prompts()
	_guide()


func _talk_group(id: String, npcs: Array) -> void:
	var ok: bool = await world.converse([id], npcs)
	# the speaker could not be framed (a doorway): the same lines as subtitles, movement still held until they end
	var held := false
	if not ok:
		held = world.player.controls_enabled
		world.player.controls_enabled = false
		world.player.velocity = Vector3.ZERO
		Dialogue.say(id, false, true)
	await Game.clock.frame
	while Dialogue.is_busy() or world.conversing:
		await Game.clock.frame
	if held:
		world.player.controls_enabled = true


# ------------------------------------------------------------------ scene 2: prepare to evacuate
func _injured() -> String:
	return String(c8.st().get("injured_condition", "stable"))


func _talk_eddie(_b: Node) -> void:
	await _prep_talk("Eddie", eddie, "c9_prep_eddie" if VeilWho.rs() else "c9_prep_eddie_" + ("serious" if _injured() == "serious" else "stable"))


func _talk_ruth(_b: Node) -> void:
	await _prep_talk("Ruth", ruth, "c9_prep_ruth_" + ("serious" if _injured() == "serious" else "stable"))


func _talk_sarah(_b: Node) -> void:
	await _prep_talk("Sarah", sarah, "c9_prep_sarah_" + ("serious" if _injured() == "serious" else "stable"))


func _prep_talk(k: String, n: Node3D, id: String) -> void:
	if not Game.has_flag("ch9_marcus_talked") or Game.has_flag("ch9_prepared") or _busy.get("talk", false):
		return
	var talked: Dictionary = st().get("talked", {})
	if talked.get(k, false):
		return
	_busy["talk"] = true
	its["npc_" + k].prompt_text = ""
	await c5._talk(id, n)
	talked[k] = true
	st()["talked"] = talked
	_busy["talk"] = false
	_check_prepared()


## The shelter's medical stock goes into the player's inventory as real items (one painkiller pack per unit).
func _take_medical(_b: Node) -> void:
	if Game.has_flag("ch9_medical_done") or not Game.has_flag("ch9_marcus_talked"):
		return
	var stock := Game.shelter_stock()
	var n := int(stock.get("medical", 0))
	for i in n:
		Game.add_item("painkillers")
	stock["medical"] = 0
	Game.world_state["shelter_stock"] = stock
	st()["medical_taken"] = n
	Game.set_flag("ch9_medical_done")              # set together with the transfer: never taken twice
	if n > 0:
		Sfx.play("pickup", its["medical"].global_position, -6.0, 0.9)
		_hint("Medical supplies packed: %d" % n)
	else:
		_hint("The first-aid box is empty. No medical supplies left.")
		Dialogue.say("c9_supplies_low", false, true)
	_check_prepared()


## Up to two food and two water units from the communal stock, as real items; whatever is not there is not taken.
func _take_food_water(_b: Node) -> void:
	if Game.has_flag("ch9_food_done") or not Game.has_flag("ch9_marcus_talked"):
		return
	var stock := Game.shelter_stock()
	var food := mini(2, int(stock.get("food", 0)))
	var water := mini(2, int(stock.get("water", 0)))
	for i in food:
		Game.add_item("canned_food")
	for i in water:
		Game.add_item("water_bottle")
	stock["food"] = int(stock.get("food", 0)) - food
	stock["water"] = int(stock.get("water", 0)) - water
	Game.world_state["shelter_stock"] = stock
	st()["food_taken"] = food
	st()["water_taken"] = water
	Game.set_flag("ch9_food_done")
	if food + water > 0:
		Sfx.play("pickup", its["food"].global_position + Vector3(0, 0.8, 0), -6.0, 0.9)
		_hint("Packed: %d food, %d water" % [food, water] + ("  (the shelter is nearly out)" if food < 2 or water < 2 else ""))
	else:
		_hint("Nothing left to pack. The shelves are bare.")
		Dialogue.say("c9_supplies_low", false, true)
	_check_prepared()


## Review note #124: emptying the shelter supply bin (taking all its food and water into the pack) is the food-and-water step.
func _check_bin() -> void:
	if not Game.has_flag("ch9_marcus_talked") or Game.has_flag("ch9_food_done") or Game.has_flag("ch9_prepared"):
		return
	var stock := Game.shelter_stock()
	if int(stock.get("food", 0)) > 0 or int(stock.get("water", 0)) > 0:
		return
	st()["food_taken"] = Game.inventory.count("canned_food")
	st()["water_taken"] = Game.inventory.count("water_bottle")
	Game.set_flag("ch9_food_done")
	_hint("The supply bin is empty: everything is in the pack")
	_check_prepared()


func _hint(t: String) -> void:
	if hud.has_method("set_hint"):
		hud.set_hint(t)
		get_tree().create_timer(3.5, false).timeout.connect(func():
			if is_instance_valid(hud) and hud.hint.text == t:
				hud.set_hint(""))


func _check_prepared() -> void:
	_refresh_prompts()
	var p := prep_done()
	if p["medical"] and p["food"] and p["light"] and p["talks"] and not Game.has_flag("ch9_prepared"):
		Game.set_flag("ch9_prepared")
		_obj_txt = ""
		_guide()
		_run_warning()                                  # synchronously: nobody is free to roam between the last word and the cinematic
	else:
		_guide()


func _warning_later() -> void:
	# right after the last word with the crew: nobody is left free to wander to the doors (the controls stay held until the cinematic has them)
	_hold(true)
	await Game.clock.frame
	while Dialogue.is_busy() or world.conversing:
		_hold(true)
		await Game.clock.frame
	_run_warning()


# ------------------------------------------------------------------ scenes 3-5: the warning and the fall (game/world/evacuation.gd owns the whole sequence)
const EVAC := preload("res://game/world/evacuation.gd")
const AISLE_Z := 13.62
const AISLE_CLOSED_X := 8.8
var evac: Node
var front_hounds: Array = []
var _out_waiting: Array = []


func _evac() -> Node:
	if evac == null:
		evac = EVAC.new()
		evac.name = "Evacuation"
		add_child(evac)
		evac.setup(self)
	return evac


## Starts the evacuation. Called synchronously by the call that completes the preparation (the last conversation, the last item): the controller owns the player from this very frame.
func _run_warning() -> void:
	if _busy.get("warning", false) or Game.has_flag("ch9_fall_started"):
		return
	_busy["warning"] = true
	report["warning_runs"] += 1
	Game.set_flag("ch9_warning_started")
	_evac().start()


## A load while the evacuation had not finished.
func _evac_resume() -> void:
	_busy["warning"] = true
	var at := market.to_local(player.global_position)
	if at.z > 8.0 or at.z < 4.0 or at.x < -1.0 or at.x > 8.0:       # (the save may be from half way out)
		player.global_position = ml(Vector3(3.8, 0.06, 5.4))
		player.velocity = Vector3.ZERO
	_evac().resume()


func _make_hound(at: Vector3) -> Node3D:
	var h: Node3D = c8._make_hound(at)
	h.name = "C9_Hound"
	hounds.append(h)
	return h


## The Hound inside stalks the far end of the back aisle (away from the escape route) until Marcus's moment.
func _prowl() -> void:
	var h := hound_in
	var i := 1
	while is_instance_valid(h) and not _busy.get("pinned", false) and not Game.has_flag("ch9_marcus_saved") \
			and not Game.has_flag("ch9_marcus_lost") and not Game.has_flag("ch9_escaped"):
		c8._hplay(h, "Walk", 0.0)
		await c8._hound_run(h, [PROWL[i % PROWL.size()]], 1.4)
		if not is_instance_valid(h) or _busy.get("pinned", false):
			return
		c8._hplay(h, "Alert", 0.0)
		await get_tree().create_timer(randf_range(1.0, 2.2), false).timeout
		i += 1


## A shape pacing beyond the front glass (outside; never inside the store).
func _front_threat() -> void:
	if front_hound and is_instance_valid(front_hound):
		VeilCreatureLook.leave(front_hound)                      # the warning's shape has gone; a new one comes past the doors
	p4._spawn_hound()
	if p4.hound and is_instance_valid(p4.hound):
		front_hound = p4.hound
		hounds.append(p4.hound)


# ------------------------------------------------------------------ scene 5: Marcus's moment (see _marcus_grabbed above)
func _free_marcus(_b: Node) -> void:
	pass                                                      # (the decision is now the "E - HELP MARCUS" prompt in _marcus_grabbed)


# ------------------------------------------------------------------ scene 6: out into the mist
func _escape_tick() -> void:
	if not Game.has_flag("ch9_fall_started") or Game.has_flag("ch9_escaped") or _busy.get("exit_cine", false):
		return
	if not (Game.has_flag("ch9_marcus_saved") or Game.has_flag("ch9_marcus_lost")):
		return
	var pl: Vector3 = market.to_local(player.global_position)
	if pl.z > ESCAPED_Z:
		_escaped()


func _escaped() -> void:
	Game.set_flag("ch9_escaped")
	Game.set_flag("ch9_supermarket_lost")
	Game.set_flag("shelter_compromised")
	st()["roster"] = roster()
	# the communal stock left behind is lost with the store; what was packed is carried in the inventory
	var stock := Game.shelter_stock()
	st()["abandoned_stock"] = stock.duplicate()
	Game.world_state["shelter_stock"] = {"food": 0, "water": 0, "medical": 0, "batteries": 0}
	for k in VeilWho.here(["Eddie", "Ruth", "Sarah", "Marcus"]):
		_start_follow(k, not (k in _out_waiting or k == "Marcus" or (follows[k] as VeilCompanionFollow).active))
	# the door is hauled shut behind them; something slams into it from inside
	_set_rear(false)
	p4._play("impact", ml(REAR_EXIT), 6.0)
	_close_store()
	for h in hounds:
		if is_instance_valid(h):
			h.queue_free()
	hounds.clear()
	_lookback()
	if Game.has_flag("vehicle_repaired"):
		# the repaired car stays at the lot (Chapters 14 and 15 remember it there): said why, once out the back
		get_tree().create_timer(4.5, false).timeout.connect(func(): Dialogue.say("c9_car_later" if world.car_story.runs() else "c9_no_car", false, false))


## A brief first-person look back: the store in the fog, its emergency lights stuttering, the noises inside.
func _lookback() -> void:
	_hold(true)
	await VeilSceneGaze.face(world, ml(Vector3(8.0, 2.4, 17.6)), 0.9, {"id": "c9_lookback"})
	var ext := market.get_node_or_null("Lights/ExtLight_4") as Light3D
	if ext:
		ext.visible = true
	for k in 6:
		if ext:
			ext.visible = not ext.visible
		for n in ["Light_BACK_20", "Light_BACK_30"]:
			var l := market.get_node_or_null("Lights/" + n) as Light3D
			if l:
				l.visible = randf() > 0.5
		await get_tree().create_timer(0.25, false).timeout
	c8._bark(ml(Vector3(4.0, 1.0, 12.0)))
	p4._play("scrape", ml(Vector3(6.0, 1.0, 15.0)), 0.0)
	await get_tree().create_timer(0.8, false).timeout
	_hold(false)
	Game.set_flag("ch9_lookback_done")
	world.stay.here("c9_outside", 6.0)
	Dialogue.say("c9_outside_a", false, true)
	await _wait_lines()
	var left: bool = String(st().get("marcus_choice", "")) == "leave"        # (not "too slow": left there, and they know)
	Dialogue.say((("c9_outside_left" if left else "c9_outside_lost") if Game.has_flag("ch9_marcus_lost") else "c9_outside_alive") + ("_david" if Game.has_flag("ch9_clerk_dead") else ""), false, true)
	await _wait_lines()
	if not VeilWho.rs() and Game.has_flag("ch9_marcus_lost"):       # two people left of a whole store
		Dialogue.say("c9_outside_alone", false, true)
		await _wait_lines()
	world.stay.done("c9_outside")
	Dialogue.say("c9_outside_b", false, true)
	_guide()


func _wait_lines() -> void:
	await Game.clock.frame
	while Dialogue.is_busy():
		await Game.clock.frame


func roster() -> Array:
	var r := VeilWho.here(["Eddie", "Ruth", "Sarah"])
	if not Game.has_flag("ch9_marcus_lost"):
		r.append("Marcus")
	return r


# ------------------------------------------------------------------ scene 7: the road ahead
func _rendezvous_tick() -> void:
	if not Game.has_flag("ch9_escaped") or Game.has_flag("ch9_rendezvous_reached") or _busy.get("rv", false):
		return
	if _rv_area.overlaps_body(player) and not Dialogue.is_busy():
		_rendezvous()


## In by the front door. The player simply walks on (nothing takes the controls: `world.stay` keeps them in the house); the others come in behind them, each to a place of their own round the
## room, the last one shuts the door, and when everybody has settled they talk. Then the picture goes dark, the chapter's card, and the next chapter begins in the same room.
func _rendezvous() -> void:
	_busy["rv"] = true
	Game.set_flag("ch9_rendezvous_reached")
	hud.set_marker(null, "")
	var dl := _rv_door_local()
	var door_w := rv_house.to_global(Vector3(dl.x, 0.0, dl.z))
	world.stay.room("c9_rendezvous", rv_house, Rect2(dl.x - 14.0, dl.z + 0.35, 28.0, 40.0))
	for k in follows:
		(follows[k] as VeilCompanionFollow).stop()
	if rv_door and not rv_door.is_open:
		rv_door.set_open(true)
	var spots := _rv_spots()
	var acts := {}
	for k in RV_ORDER:
		if VeilWho.gone(k) or not spots.has(k):           # (dead, or turned away at the doors)
			continue
		var n: Node3D = {"Eddie": eddie, "Ruth": ruth, "Sarah": sarah, "Marcus": marcus}[k]
		c5._reparent(n, world)
		n.visible = true
		acts[k] = mover.actor(n, world.animators.get(k), "person")
	# whoever is nearest the door comes first and goes deepest, so nobody has to pass anybody
	var line: Array = acts.keys()
	line.sort_custom(func(x, y): return (acts[x]["node"] as Node3D).global_position.distance_to(door_w) < (acts[y]["node"] as Node3D).global_position.distance_to(door_w))
	var places: Array = acts.keys().map(func(k): return spots[k])
	places.sort_custom(func(x, y): return (x as Vector3).distance_to(door_w) > (y as Vector3).distance_to(door_w))
	var goal := {}
	for i in line.size():
		goal[line[i]] = places[i]
	var crossed := {}
	var sent := {}
	var retried := {}
	var t := 0.0
	var next := 0.6                                       # (the first of them is a step or two behind the player)
	while t < 45.0:
		_rv_note(acts, crossed, dl)
		next -= get_process_delta_time()
		for k in line:
			if not sent.has(k) and next <= 0.0:
				sent[k] = true
				next = 0.7
				mover.go(acts[k], goal[k], 2.4 if k == "Sarah" else 2.9)
		var all_in := sent.size() == acts.size()
		for k in sent:
			var a: Dictionary = acts[k]
			var there: bool = a["done"] and crossed.get(k, false) and (a["ok"] or (retried.get(k, 0) >= 1 and _rv_taken(goal[k])))
			if not there:
				all_in = false
			if a["done"] and not there and retried.get(k, 0) < 4:
				retried[k] = retried.get(k, 0) + 1
				rv_door.set_open(true, true)
				mover.go(a, goal[k], 2.4)
		if all_in:
			break
		await Game.clock.frame
		t += get_process_delta_time()
	# the last one in shuts the door behind them all (once nobody is in its swing)
	var tc := 0.0
	while tc < 2.0:
		var clear := true
		for n in acts.values().map(func(a): return a["node"]) + [player]:
			if Vector2(n.global_position.x - door_w.x, n.global_position.z - door_w.z).length() < 1.15:
				clear = false
		if clear:
			break
		await Game.clock.frame
		tc += get_process_delta_time()
	if rv_door:
		if not line.is_empty():
			var lan = world.animators.get(line[-1])
			if lan:
				lan.face_towards(door_w + Vector3(0, 1.2, 0))
		Sfx.play("door_close", door_w + Vector3(0, 1.0, 0), -2.0, 0.8)
		rv_door.set_open(false)
		await get_tree().create_timer(rv_door.anim_time + 0.5, false).timeout
	for k in acts:
		var an = world.animators.get(k)
		if an:
			an.walk_to([])
			an.set_mood("calm")
			an.face_towards(player.global_position + Vector3(0, 1.4, 0))
	await get_tree().create_timer(0.9, false).timeout
	await world.stay.back("c9_rendezvous")
	var alive := not Game.has_flag("ch9_marcus_lost")
	var npcs: Array = [marcus, eddie] if alive else VeilWho.here(["Eddie", "Ruth"]).map(func(k): return {"Eddie": eddie, "Ruth": ruth}[k])
	_hold(true)                                           # (somebody between the two of you: a step to the side, then the talk)
	await VeilSceneGaze.face(world, (npcs[0] as Node3D).global_position + Vector3(0, 1.5, 0), 0.7, {"id": "c9_rendezvous"})
	await _talk_group("c9_road_alive" if alive else "c9_road_lost", npcs)
	_hold(true)
	world.stay.done("c9_rendezvous")
	await hud.fade_to(1.0, 1.2)
	st()["roster"] = roster()
	st()["next_destination"] = "farms"
	st()["supplies_carried"] = {"painkillers": Game.inventory.count("painkillers"), "canned_food": Game.inventory.count("canned_food"),
		"water_bottle": Game.inventory.count("water_bottle")}
	Game.set_flag("next_destination_farms")
	Game.set_flag("supermarket_evacuated")
	Game.set_flag("chapter_9_complete")              # the next chapter is NOT started here
	_busy["rv"] = false
	_guide()
	await hud.chapter_complete(CHAPTER)
	_start_chapter10(false)                          # the road out of town starts at the rendezvous (displayed 11)


## The player may be standing on somebody's place: then where that somebody stopped is good enough.
func _rv_taken(p: Vector3) -> bool:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length() < 1.1


func _rv_note(acts: Dictionary, crossed: Dictionary, dl: Vector3) -> void:
	for k in acts:
		var l := rv_house.to_local((acts[k]["node"] as Node3D).global_position)
		if l.z > dl.z + 0.5 and absf(l.x - dl.x) < 2.6:
			crossed[k] = true


## The next chapter (displayed CHAPTER 11 "No Safe Road", internally chapter10.gd) starts at the rendezvous.
var chapter10: Node
func _start_chapter10(restoring: bool) -> void:
	if chapter10 != null:
		return
	chapter10 = load("res://game/world/chapter10.gd").new()
	chapter10.name = "Chapter10"
	add_child(chapter10)
	chapter10.begin(world, self, restoring)


# ------------------------------------------------------------------ helpers, per tick
func _hold(on: bool) -> void:
	player.set("controls_enabled", not on)
	player.velocity = Vector3.ZERO


func _process(delta: float) -> void:
	if Game.has_flag("ch10_started"):
		return                                    # the next chapter owns the group and the marker from here on
	_tick -= delta
	if _tick > 0.0 or player == null:
		return
	_tick = 0.2
	_check_bin()
	_escape_tick()
	_rendezvous_tick()
	if not _busy.get("warning", false):
		_guide()
