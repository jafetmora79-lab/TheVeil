extends Node
class_name VeilChapter8
## THE VEIL - Chapter 8 "Something at the Doors" (Act III). Starts when the player sleeps after Chapter 7 (flag
## ch7_rested); created by chapter7.gd. State: story flags + Game.world_state["ch8"]; loads rebuild the chapter
## from them without replaying finished events (the attack, the death and the medicine are never repeated).
##
## Eddie (heard it hitting the back door) -> the rear exit: inspect the damaged barricade (displaced pallets, loose
## wood, claw marks, a creak), Marcus -> collect boards (back corridor), duct tape (service counter) and a hammer
## (storage, on the loading-bay pallets) -> first-person repair (pallets back, three boards across the door) ->
## the lights fail (hum, flicker, dark) -> the maintenance panel (the Chapter 4 breaker): inspect, reseat the cable
## -> partial power -> on the way back three impacts on the rear exit (first person, no talk camera), the
## barricade gives way -> a Hound comes through: the temporary survivor (the Chapter 5 survivor, or a stranger who
## came in the night) is caught and dies once; Sarah is hurt -> push a pallet stack across the back doorway (no
## combat); the Hound withdraws -> help Sarah: medicine (a carried painkiller pack or the shelter's medical stock,
## used exactly once) or none (she stays seriously hurt, never dies here) -> everyone gathers -> the talk about
## leaving -> "CHAPTER 8 COMPLETE". Chapter 9 is not started. The supermarket stays usable.
## Every NPC talk goes through world.converse() (the shared talk camera, continue / hold-to-skip controls).

const HOUND_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const PALLET := preload("res://THE_VEIL_ASSETS_V2/04_Commercial/Shared_Props/COM_PalletStack.glb")
const HAMMER := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Tools/INV_Hammer.glb")
const TAPE := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Tools/INV_DuctTape.glb")
const BOX := preload("res://THE_VEIL_ASSETS_V2/03_Residential/Furniture/RES_CardboardBox_Closed.glb")
const SPARKS := "res://THE_VEIL_ASSETS_V2/09_Horror_Atmosphere/Environmental_Effects/ElectricalSparks.tscn"
const WOOD := "res://THE_VEIL_ASSETS_V2/Materials_Godot/Architecture/M_Arch_WoodPlanksAged.tres"
const STATE := "ch8"

# ---- supermarket-local layout (collision-mapped: sales floor z 3.5-13.3, gondola rows z 8-12 with aisles at
# x 1.5-2.5 / 4.5-5.5 / 7-9 / 10.5-14, coolers x <= 6.59 along the back wall (front face z 13.33), back wall face
# z 14.14 with the opening to the back corridor at x 7.6-9.2, back corridor z 14.4-17.3, rear exit leaf x 7.5-8.5
# at z 17.45, breaker panel (Chapter 4) x 16.9 on the back wall, loading-bay pallets at x 19.5)
const EDDIE_SPOT := Vector3(6.2, 0.04, 4.05)
const MARCUS_BACK := Vector3(9.9, 0.04, 15.7)
const RUTH_SPOT := Vector3(8.6, 0.04, 6.8)
const SARAH_SPOT := Vector3(10.4, 0.04, 7.3)
const TEMP_SPOT := Vector3(-5.2, 0.04, 7.1)
const BARRICADE_LOOK := Vector3(8.0, 1.0, 17.3)
const BACK_PALLET_BLOCK := Vector3(8.0, 0.04, 16.917)        # Chapter 4's blocking spot (flush with the leaf)
const BACK_PALLET_DAMAGED := Vector3(8.35, 0.04, 16.55)
const BACK_PALLET_BROKEN := Vector3(9.45, 0.04, 16.25)
const DOOR_INSIDE := Vector3(8.0, 1.0, 16.4)
const BOARDS_POS := Vector3(-2.2, 0.04, 16.45)               # back corridor floor, by the storage boxes
const TAPE_POS := Vector3(5.15, 1.1, 5.0)                    # service counter top (collider top y 1.05)
const HAMMER_POS := Vector3(19.3, 1.6, 15.75)                # on the loading-bay pallets (settled onto their top)
const PANEL := Vector3(16.9, 1.24, 17.37)
# the attack
const DOORWAY := Vector3(8.4, 0.04, 14.2)
## THE STAGE of the attack: the back aisle of the store, before the doorway to the corridor. Everybody has a place of their own (nobody in anybody's way, nobody between the player and what happens):
##   west:  Ruth, Sarah, David, then the doorway;   east: the player (STAGE, straight view through the doorway to the back door), Eddie, Marcus
const STAGE := Vector3(9.25, 0.04, 12.62)
const PRE_MARCUS := Vector3(12.9, 0.04, 12.7)
const PRE_TEMP := Vector3(7.7, 0.04, 12.6)
const PRE_SARAH := Vector3(6.6, 0.04, 12.45)
const PRE_EDDIE := Vector3(11.7, 0.04, 12.3)
const PRE_RUTH := Vector3(5.3, 0.04, 12.3)
const POST_EDDIE := Vector3(8.0, 0.04, 10.9)
const CAUGHT_AT := Vector3(8.25, 0.04, 13.75)                 ## in the doorway: he went to look
const WATCH_SHELVES := Vector3(10.0, 0.04, 10.5)              ## from here the shelves over the doorway are seen whole
const HOUND_OUT := Vector3(8.0, 0.0, 19.4)
const HOUND_GUARD := Vector3(8.4, 0.0, 15.6)
const SECURE_START := Vector3(9.5, 0.0, 10.0)                 # the supermarket aisle (gondola) beside the rear doorway, long side along z
const SECURE_BLOCK := Vector3(8.8, 0.0, 13.62)               # across the rear doorway, long side along x (4.2 m: over the 1.6 m opening)
const SECURE_SCALE := Vector3.ONE
const PUSHER := Vector3(12.85, 0.04, 13.0)
const POST_MARCUS := Vector3(12.6, 0.04, 11.4)
const INJURED_BOX := Vector3(4.95, 0.04, 12.95)
const TEMP_SAVED := Vector3(3.6, 0.04, 12.9)                  ## where the rescued cashier sits (beside the injured box)
const RUTH_BY_SARAH := Vector3(5.95, 0.04, 12.8)
# the aftermath (front of the store, by the customer-service counter)
const FRONT_BOX := Vector3(2.4, 0.04, 6.4)
const GATHER := {"Eddie": Vector3(5.0, 0.04, 6.3), "Ruth": Vector3(2.9, 0.04, 7.45), "Marcus": Vector3(4.6, 0.04, 7.5)}
const GATHER_CENTRE := Vector3(3.8, 0.04, 6.8)
const PARTIAL_DARK := ["Light_SALES_10", "Light_BACK_00", "Light_BACK_20", "Light_RESTRM"]

var world: Node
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
var temp: Node3D                     ## the temporary survivor (the Chapter 5 "Survivor" body)
var its := {}
var hound: Node3D
var hound_spawns := 0
var deaths := 0                      ## scripted deaths played (tests: exactly one)
var attack_runs := 0
var medical_used := 0
var report := {}
var _busy := {}
var _tick := 0.0
var _streams := {}
var _boards_up: Array = []
var _boards_loose: Array = []
var _secure_pallet: Node3D
var _blocker: StaticBody3D
var _injured_box: Node3D
var _front_box: Node3D
var _bite_t := 0.0
var _lunge_t := 2.0


func begin(w: Node, chapter7: Node, restoring: bool) -> void:
	world = w
	c7 = chapter7
	c6 = c7.c6
	c5 = c7.c5
	p4 = c7.p4
	market = w.market
	player = w.player
	hud = w.hud
	eddie = w.eddie
	marcus = w.marcus
	ruth = c6.ruth
	sarah = c6.sarah
	temp = c5.survivor
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"barricade": "damaged", "power": "on", "injured": "", "ruth_sarah_arrived": false}
	_make_sounds()
	_setup_npcs()
	_setup_barricade()
	_setup_materials()
	_setup_panel()
	_setup_attack_props()
	_setup_rest()
	var fresh := not Game.has_flag("ch8_started")
	if fresh:
		Game.set_flag("ch8_started")
	_apply()
	if Game.has_flag("ch8_rested"):
		_start_chapter9(true)
	Game.refresh_objective()
	if fresh:
		_title.call_deferred()
	# an attack cut off by a load before the death plays again from its start; a finished one never does
	if Game.has_flag("ch8_attack_started") and not _resolved():
		_run_attack.call_deferred()


## The next chapter (displayed CHAPTER 10, internally chapter9.gd) follows the night after this one; a child node.
var chapter9: Node
func _start_chapter9(restoring: bool) -> void:
	if chapter9 != null:
		return
	chapter9 = load("res://game/world/chapter9.gd").new()
	chapter9.name = "Chapter9"
	add_child(chapter9)
	chapter9.begin(world, self, restoring)


func _title() -> void:
	await Game.clock.frame                   # (after a night the card is part of the waking: this is for a start from the menu)
	await hud.chapter_cut(9, "THE SUPERMARKET")


func st() -> Dictionary:
	return Game.world_state[STATE]


func ml(p: Vector3) -> Vector3:
	return market.global_transform * p


# ------------------------------------------------------------------ setup
func _setup_npcs() -> void:
	for pair in [["npc_Marcus", _talk_marcus], ["npc_Eddie", _talk_eddie]]:
		var it: Interactable = p4.its.get(pair[0])
		if it:
			it.used.connect(pair[1])
			its[pair[0]] = it
	# Sarah: the injured survivor (helped with [E]); one interaction on her body
	for pair in [["Sarah", sarah, "sarah"], ["Eddie", eddie, "eddie_hurt"]]:      # (Eddie, when Ruth and Sarah are not with us)
		var sit := Interactable.attach(pair[1], {"kind": "custom", "label": pair[0], "prompt_text": ""})
		sit.name = "C8_Interact"
		sit.collision_layer = 0
		sit.used.connect(_help_sarah)
		its[pair[2]] = sit
	# older saves: Ruth and Sarah who had not been invited were simply there in this chapter
	if String(c6.st().get("ruth_sarah", "")) != "shelter" and Game.has_flag("ch8_eddie_talked") and VeilWho.rs():
		st()["ruth_sarah_arrived"] = true


## WHO IS HERE (game/world/who.gd). The Hound gets Sarah; without her it gets Eddie, and then Marcus is the one at the shelves and beside the one who is hurt.
func hurt() -> String:
	return VeilWho.hurt()


func hurt_node() -> Node3D:
	return eddie if hurt() == "Eddie" else sarah


func helper() -> String:
	return "Marcus" if hurt() == "Eddie" else "Eddie"


func nurse() -> Node3D:
	return marcus if hurt() == "Eddie" else ruth


## Somebody's bag, lying on the ground.
func _make_bag(at: Vector3) -> Node3D:
	var n := (load(String(Game.item_info("noahs_backpack").get("model", ""))) as PackedScene).instantiate() as Node3D
	world.add_child(n)
	n.global_position = at
	n.rotation = Vector3(0.0, 1.1, 0.0)
	return n


## The back exit as Chapter 4 left it, now damaged: the pallet stack shoved off its spot, the leaf forced a few
## degrees, splintered wood on the floor, claw marks on the leaf. Inspect / repair use Chapter 4's own back-door
## interaction box (re-used: its box covers the leaf and the pallets).
func _setup_barricade() -> void:
	var spot: Interactable = p4.its.get("backdoor")
	if spot:
		spot.used.connect(_use_barricade)
		its["barricade"] = spot
	var pal_it: Interactable = p4.its.get("pallet_back")
	if pal_it:
		pal_it.collision_layer = 0                     # the barricade spot handles the pallets in this chapter
		pal_it.prompt_text = ""
	var wood: Material = load(WOOD)
	for i in 3:                                      # boards across the leaf once repaired (above the pallet stack)
		var b := _plank(Vector3(1.55, 0.13, 0.035), wood)
		b.name = "C8_Board_%d" % i
		market.add_child(b)
		b.transform = _board_home(i)
		_boards_up.append(b)
	for i in 3:                                      # loose wood on the floor (damage) / fallen boards (after the attack)
		var b := _plank(Vector3(0.95, 0.03, 0.13), wood)
		b.name = "C8_LooseWood_%d" % i
		market.add_child(b)
		b.position = [Vector3(9.05, 0.06, 16.05), Vector3(7.15, 0.06, 16.3), Vector3(8.6, 0.09, 15.85)][i]
		b.rotation.y = [0.6, -0.35, 1.2][i]
		_boards_loose.append(b)
	# claw marks on the leaf's inner face by the latch edge (children of the leaf: they swing with it)
	var bd: Node3D = p4.its.get("back_door")
	if bd:
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.05, 0.045, 0.04)
		dark.roughness = 1.0
		for i in 4:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.018, 0.42, 0.006)
			m.mesh = bm
			m.material_override = dark
			m.name = "C8_ClawMark_%d" % i
			bd.add_child(m)
			m.global_transform = market.global_transform * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(14.0 + i * 3.0)),
				Vector3(8.22 + i * 0.055, 1.05 + i * 0.03, 17.43))


## Nailed flat on the wall to both sides of the door (its face is at z 17.5), over the pallets (their top is at 1.37).
func _board_home(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, deg_to_rad([2.5, -3.0, 2.0][i])), Vector3(8.0, [1.5, 1.77, 2.04][i], 17.481))


func _plank(size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	return m


func _setup_materials() -> void:
	var wood: Material = load(WOOD)
	var boards := Node3D.new()
	boards.name = "C8_Boards"
	market.add_child(boards)
	boards.position = BOARDS_POS
	for i in 3:
		var b := _plank(Vector3(1.4, 0.028, 0.14), wood)
		boards.add_child(b)
		b.position = Vector3(0.0, 0.016 + i * 0.03, (i - 1) * 0.02)
		b.rotation.y = (i - 1) * 0.06
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.4, 0.12, 0.3)
	cs.shape = bx
	var body := StaticBody3D.new()
	body.add_child(cs)
	cs.position.y = 0.06
	boards.add_child(body)
	_pickup(boards, "boards", "repair_boards", "Boards")
	var tape := TAPE.instantiate() as Node3D
	tape.name = "C8_DuctTape"
	market.add_child(tape)
	tape.position = TAPE_POS
	_pickup(tape, "tape", "duct_tape", "Duct Tape")
	var hammer := HAMMER.instantiate() as Node3D
	hammer.name = "C8_Hammer"
	market.add_child(hammer)
	hammer.position = HAMMER_POS
	hammer.rotation.y = 0.5
	_pickup(hammer, "hammer", "hammer", "Hammer and Nails")
	_settle.call_deferred([tape, hammer])


func _pickup(n: Node3D, key: String, item: String, label: String) -> void:
	var it := Interactable.attach(n, {"kind": "pickup", "label": label, "item_id": item, "state_key": "ch8/" + key})
	# generous targeting: at least 0.5 m around the item
	var c := it.get_child(0) as CollisionShape3D
	var bs := c.shape as BoxShape3D
	bs.size = bs.size.max(Vector3(0.5, 0.4, 0.5))
	it.used.connect(func(_b): _got_material(key))
	its["mat_" + key] = it


## Items rest on the surface below them (counter top, pallet top): a ray down against the world colliders.
func _settle(nodes: Array) -> void:
	await Game.clock.tick
	await Game.clock.tick
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for n in nodes:
		var node := n as Node3D
		if not is_instance_valid(node):
			continue
		var ex: Array[RID] = [player.get_rid()]
		for co in node.find_children("*", "CollisionObject3D", true, false):
			ex.append((co as CollisionObject3D).get_rid())
		var top := node.global_position + Vector3.UP * 0.4
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(top, node.global_position - Vector3.UP * 1.6, 1, ex))
		if hit:
			node.global_position.y = (hit["position"] as Vector3).y + 0.002
			var it := node.get_node_or_null("Interact") as Interactable
			if it:
				it._base = node.transform


## The maintenance panel is Chapter 4's breaker (its interaction box is re-used, the Chapter 4 handler detached).
func _setup_panel() -> void:
	var br: Interactable = p4.its.get("breaker")
	if br == null:
		return
	if br.used.is_connected(p4._throw_breaker):
		br.used.disconnect(p4._throw_breaker)
	br.used.connect(_use_panel)
	its["panel"] = br


func _setup_attack_props() -> void:
	# the pallet stack the player pushes across the back doorway (starts in the aisle by the doorway)
	_secure_pallet = load("res://game/world/gondola_aisle.gd").detach(market, SECURE_START, 90.0)      # the real aisle next to the door, cut out of the building
	var it := Interactable.attach(_secure_pallet, {"kind": "custom", "label": "Shelves", "prompt_text": ""})
	it.used.connect(_push_secure)
	its["secure"] = it
	# while the Hound guards the opening, nobody walks into the back corridor through it
	_blocker = StaticBody3D.new()
	_blocker.name = "C8_DoorwayBlock"
	var cs := CollisionShape3D.new()
	var bb := BoxShape3D.new()
	bb.size = Vector3(1.8, 2.4, 0.3)
	cs.shape = bb
	_blocker.add_child(cs)
	market.add_child(_blocker)
	_blocker.position = Vector3(DOORWAY.x, 1.2, 14.3)
	_injured_box = BOX.instantiate() as Node3D
	_injured_box.name = "C8_InjuredSeat"
	market.add_child(_injured_box)
	_injured_box.position = INJURED_BOX
	_front_box = BOX.instantiate() as Node3D
	_front_box.name = "C8_FrontSeat"
	market.add_child(_front_box)
	_front_box.position = FRONT_BOX


func _setup_rest() -> void:
	var r: VeilRestPoint = p4.rest
	if r == null:
		return
	if r.slept.is_connected(c7._on_rest):
		r.slept.disconnect(c7._on_rest)
	r.can_rest = func() -> bool: return Game.has_flag("chapter_8_complete")
	r.slept.connect(_on_rest)


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply() -> void:
	_place_npcs()
	_apply_barricade()
	_apply_lights()
	var attack_open := _resolved() and not Game.has_flag("ch8_entrance_secured")
	_set_blocker(attack_open)
	_secure_pallet.visible = true                                   # it is the store's own aisle: always there
	var moved := Game.has_flag("ch8_entrance_secured")
	_secure_pallet.position = SECURE_BLOCK if moved else SECURE_START
	_secure_pallet.rotation.y = 0.0 if moved else deg_to_rad(90.0)
	_set_collision(_secure_pallet, true)
	_injured_box.visible = false                                    # the hurt lie on the floor now (no seats)
	_set_collision(_injured_box, false)
	_front_box.visible = false
	_set_collision(_front_box, false)
	var staff: Interactable = p4.its.get("INT_Door_Staff")
	if staff:
		staff.collision_layer = 0 if attack_open else 8
		if attack_open and staff.is_open:
			staff.set_open(false, true)
	if attack_open:
		_spawn_hound_guard()
	elif hound and is_instance_valid(hound):
		hound.queue_free()
		hound = null
	if p4.rest:
		p4.rest.get_parent().visible = true
		p4.rest.interactable.prompt_text = "[E] Sleep" if Game.has_flag("chapter_8_complete") else ""
	_refresh_prompts()
	_guide()


func _set_collision(n: Node, on: bool) -> void:
	for co in n.find_children("*", "CollisionObject3D", true, false):
		if co is Interactable:
			continue
		(co as CollisionObject3D).collision_layer = 1 if on else 0


func _set_blocker(on: bool) -> void:
	_blocker.collision_layer = 1 if on else 0


func _show(n: Node3D, at: Vector3, toward: Vector3) -> void:
	c5._reparent(n, market)
	n.visible = true
	var a = world.animators.get(String(n.name))
	if a:
		a.set_seated(false)
		a.set_downed("")
		a.turn_to_face = true
	world.place_survivor(n, at)
	if a:
		a.face_towards(ml(toward))


## Where everyone is, from the flags (fresh start and loads). walk_marcus: Marcus (next to the player at the
## barricade when the lights go) walks to his spot instead of being placed there.
func _place_npcs(walk_marcus := false) -> void:
	var died := Game.has_flag("ch8_temp_survivor_died")
	var saved := Game.has_flag("ch8_temp_survivor_saved")
	if Game.has_flag("ch8_survivor_helped"):
		_gather_positions()
	elif _resolved():
		_show(world.animators[helper()].root, POST_EDDIE, DOORWAY)
		if VeilWho.rs():
			_show(marcus, POST_MARCUS, DOORWAY)
			_show(ruth, RUTH_BY_SARAH, INJURED_BOX)
		_seat_on(hurt_node(), _injured_box, INJURED_BOX, INJURED_BOX + Vector3(0, 0, -2.0))
	elif Game.has_flag("ch8_power_failed"):
		_show(eddie, PRE_EDDIE, DOORWAY)
		if walk_marcus:
			world.npc_walk("Marcus", PRE_MARCUS, 1.3)
		else:
			_show(marcus, PRE_MARCUS, DOORWAY)
		_show(ruth, PRE_RUTH, DOORWAY)
		_show(sarah, PRE_SARAH, DOORWAY)
		_show(temp, PRE_TEMP, DOORWAY)
	else:
		_show(eddie, EDDIE_SPOT, Vector3(2.0, 1.5, 0.0))
		_show(marcus, MARCUS_BACK, BARRICADE_LOOK)
		_show(ruth, RUTH_SPOT, Vector3(2.0, 1.5, 4.0))
		_show(sarah, SARAH_SPOT, Vector3(8.6, 1.5, 6.8))
		_show(temp, TEMP_SPOT, Vector3(0.0, 1.5, 4.0))
	if saved:
		_show(temp, TEMP_SAVED, INJURED_BOX)          # pulled free: hurt, shaken, lying out of the way
		var ts = world.animators.get("Survivor")
		if ts:
			ts.set_mood("scared")
			ts.set_downed("side")
	for pair in [[ruth, "Ruth"], [sarah, "Sarah"], [temp, "David"]]:            # turned away, or still on their way to the doors
		if VeilWho.gone(pair[1]) or VeilWho.waiting(pair[1]):
			if not world.door_call.live:
				pair[0].visible = false
	if died:
		temp.visible = false                          # caught in the attack: gone (no body, no gore)
	for n in [eddie, marcus, ruth, sarah, temp]:
		var a = world.animators.get(String(n.name))
		if a:
			a.set_mood("scared" if Game.has_flag("ch8_barricade_inspected") else "calm")


func _gather_positions() -> void:
	if Game.has_flag("ch8_temp_survivor_saved"):
		_show(temp, GATHER_CENTRE + Vector3(-1.6, 0, 0.6), GATHER_CENTRE)
	for k in VeilWho.here(GATHER.keys()):
		if k == hurt():
			continue
		var n: Node3D = {"Eddie": eddie, "Ruth": ruth, "Marcus": marcus}[k]
		_show(n, GATHER[k], FRONT_BOX)
	_seat_on(hurt_node(), _front_box, FRONT_BOX, GATHER_CENTRE + Vector3(1.0, 0, 0))


## Seat an NPC on a box (front edge, facing `toward`), like the Chapter 4 stock-room seats.
func _seat_on(n: Node3D, box: Node3D, at: Vector3, toward: Vector3) -> void:
	c5._reparent(n, market)
	n.visible = true
	var a = world.animators.get(String(n.name))
	if a == null:
		world.place_survivor(n, at)
		return
	var to2 := toward - at
	to2.y = 0.0
	a.walk_to([])
	world.place_survivor(n, at)
	a.when_there(func():                            # (walked there when the player is looking on)
		a.turn_to_face = false
		n.rotate_y(a.world_forward().signed_angle_to((market.global_transform.basis * to2).normalized(), Vector3.UP))
		a.set_downed("side"))                       # hurt on the floor, not on a chair
	a.set_mood("scared")


func _apply_barricade() -> void:
	var bd: Node3D = p4.its.get("back_door")
	var pal: Node3D = p4._pallets.get("back")
	var state := String(st().get("barricade", "damaged"))
	var base: Transform3D = p4._base.get("back", bd.transform if bd else Transform3D())
	var deg := 0.0
	match state:
		"repaired":
			deg = 0.0
		"broken":
			deg = 34.0
		_:
			deg = 6.0
	if bd:
		var d: float = world._toward_deg(bd, deg, ml(DOOR_INSIDE)) if deg > 0.0 else 0.0
		bd.transform = Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(d)), base.origin)
	if pal:
		match state:
			"repaired":
				pal.position = BACK_PALLET_BLOCK
				pal.rotation.y = 0.0
			"broken":
				pal.position = BACK_PALLET_BROKEN
				pal.rotation.y = 0.55
			_:
				pal.position = BACK_PALLET_DAMAGED
				pal.rotation.y = 0.2
	for b in _boards_up:
		(b as Node3D).visible = state == "repaired"
	for i in _boards_loose.size():
		var b: Node3D = _boards_loose[i]
		b.visible = state != "repaired"
	report["barricade"] = state


func _apply_lights() -> void:
	if Game.has_flag("ch8_power_restored"):
		_lights("partial")
	elif Game.has_flag("ch8_power_failed"):
		_lights("out")
	else:
		_lights("normal")


## normal: Chapter 4's emergency lighting; out: everything dark but one dying tube by the panel; partial: some back.
func _lights(mode: String) -> void:
	p4._set_power(true)
	for l in p4._lights:
		var light := l as Light3D
		if not light.visible:
			continue
		match mode:
			"out":
				if light.name != "Light_BACK_30":
					light.visible = false
				else:
					light.light_energy *= 0.45
			"partial":
				if String(light.name) in PARTIAL_DARK:
					light.visible = false
	st()["power"] = {"normal": "on", "out": "failed", "partial": "partial"}[mode]
	report["lights_on"] = p4._lights.filter(func(l): return (l as Light3D).visible).size()


func _refresh_prompts() -> void:
	if its.has("npc_Eddie"):
		its["npc_Eddie"].prompt_text = "[E] Talk" if not Game.has_flag("ch8_eddie_talked") else ""
	if its.has("npc_Marcus"):
		its["npc_Marcus"].prompt_text = ""
	if its.has("barricade"):
		var t := ""
		if Game.has_flag("ch8_eddie_talked") and not Game.has_flag("ch8_barricade_inspected"):
			t = "[E] Inspect the Barricade"
		elif Game.has_flag("ch8_barricade_inspected") and not Game.has_flag("ch8_barricade_repaired"):
			t = "[E] Repair the Barricade"
		its["barricade"].prompt_text = t
	if its.has("panel"):
		var p := ""
		if Game.has_flag("ch8_power_failed") and not Game.has_flag("ch8_power_restored"):
			p = "[E] Reseat the Loose Cable" if Game.has_flag("ch8_panel_inspected") else "[E] Inspect the Panel"
		its["panel"].prompt_text = p
	var secure_on := _resolved() and not Game.has_flag("ch8_entrance_secured")
	its["secure"].prompt_text = "[E] Push the Shelves Across the Doorway" if secure_on else ""
	its["secure"].collision_layer = 8 if secure_on else 0
	var help_on := Game.has_flag("ch8_entrance_secured") and not Game.has_flag("ch8_survivor_helped")
	for k in ["sarah", "eddie_hurt"]:
		var mine: bool = help_on and (k == "sarah") == (hurt() == "Sarah")
		its[k].prompt_text = ("[E] Help " + hurt()) if mine else ""
		its[k].collision_layer = 8 if mine else 0
	for k in ["boards", "tape", "hammer"]:
		var it: Interactable = its["mat_" + k]
		if not it.taken:
			world._glow(it.target, Game.has_flag("ch8_barricade_inspected"))


func _materials_count() -> int:
	var n := 0
	for k in ["boards", "tape", "hammer"]:
		if its["mat_" + k].taken:
			n += 1
	return n


## Beacon + HUD marker: only the current destination; the objective line shows the materials count.
func _guide() -> void:
	var t: Variant = null
	var label := ""
	if not Game.has_flag("ch8_eddie_talked"):
		t = eddie
		label = "EDDIE"
	elif not Game.has_flag("ch8_barricade_inspected"):
		t = ml(BARRICADE_LOOK)
		label = "BACK ENTRANCE"
	elif not Game.has_flag("ch8_materials_collected"):
		var best: Variant = null
		var best_d := INF
		for k in ["boards", "tape", "hammer"]:
			var it: Interactable = its["mat_" + k]
			if it.taken:
				continue
			var d: float = it.global_position.distance_to(player.global_position)
			if d < best_d:
				best_d = d
				best = it.global_position + Vector3(0, 0.3, 0)
				label = it.label.to_upper()
		t = best
	elif not Game.has_flag("ch8_barricade_repaired"):
		t = ml(BARRICADE_LOOK)
		label = "BARRICADE"
	elif Game.has_flag("ch8_power_failed") and not Game.has_flag("ch8_power_restored"):
		t = ml(PANEL)
		label = "PANEL"
	elif Game.has_flag("ch8_power_restored") and not Game.has_flag("ch8_attack_started"):
		t = ml(STAGE + Vector3(0, 1.4, 0))
		label = "THE OTHERS"
	elif _resolved() and not Game.has_flag("ch8_entrance_secured") and not _busy.get("secure", false):
		t = _secure_pallet.global_position + Vector3(0, 1.3, 0)
		label = "SHELVES"
	elif Game.has_flag("ch8_entrance_secured") and not Game.has_flag("ch8_survivor_helped"):
		t = hurt_node()
		label = hurt().to_upper()
	elif Game.has_flag("ch8_survivor_helped") and not Game.has_flag("ch8_aftermath_complete") and not _busy.get("after", false):
		t = ml(GATHER_CENTRE + Vector3(0, 1.4, 0))
		label = "THE OTHERS"
	if hud.has_method("set_marker"):
		hud.set_marker(t, label)
	var step := Game.current_step()
	if String(step.get("id", "")) == "c8_materials" and hud.has_method("set_objective"):
		var txt := "%s (%d/3)" % [step.get("text", ""), _materials_count()]
		if txt != _obj_txt:
			_obj_txt = txt
			hud.set_objective(Game.current_goal(), txt)


var _obj_txt := ""


# ------------------------------------------------------------------ scene 1: Eddie
func _talk_eddie(_b: Node) -> void:
	if Game.has_flag("ch8_eddie_talked") or _busy.get("talk", false) or not Game.has_flag("ch8_started"):
		return
	_busy["talk"] = true
	its["npc_Eddie"].prompt_text = ""
	await c5._talk("c8_eddie", eddie, arrivals())
	Game.set_flag("ch8_eddie_talked")
	_busy["talk"] = false
	_refresh_prompts()
	_guide()


## Who came in during the night, and how: Ruth and Sarah when they were not invited in Chapter 7, David when he was not brought back in Chapter 6 (or was never met).
func arrivals() -> Array:
	var out := []
	if not st().get("ruth_sarah_arrived", false):       # (they come to the doors now, and the player lets them in: door_call.gd)
		return out
	if st().get("ruth_sarah_arrived", false):
		out.append("c8_arrived_rs_left" if Game.has_flag("ch6_ruth_sarah_choice_leave") else "c8_arrived_rs_told")
	if not Game.has_flag("c5_survivor_helped"):
		out.append("c8_arrived_david_told" if Game.has_flag("c5_survivor_informed") else ("c8_arrived_david_left" if Game.has_flag("c5_survivor_left") else "c8_arrived_david_new"))
	return out


func _talk_marcus(_b: Node) -> void:
	pass                                              # Marcus talks at the barricade (scene 2) and after the repair


# ------------------------------------------------------------------ scenes 2-3: the barricade
func _use_barricade(_b: Node) -> void:
	if not Game.has_flag("ch8_eddie_talked") or _busy.get("barricade", false):
		return
	if not Game.has_flag("ch8_barricade_inspected"):
		_inspect_barricade()
	elif not Game.has_flag("ch8_barricade_repaired"):
		if _materials_count() < 3:
			if hud.has_method("set_hint"):
				hud.set_hint("Boards, hammer and nails, tape: %d of 3 found" % _materials_count())
				_clear_hint_later()
			return
		_repair()


func _clear_hint_later() -> void:
	await get_tree().create_timer(3.0, false).timeout
	if hud.has_method("set_hint"):
		hud.set_hint("")


func _inspect_barricade() -> void:
	_busy["barricade"] = true
	its["barricade"].prompt_text = ""
	_hold(true)
	_play("creak", ml(BARRICADE_LOOK), -2.0)
	await _turn_to(ml(Vector3(8.1, 1.05, 17.35)), 0.6)
	await get_tree().create_timer(0.9, false).timeout
	_play("creak", ml(BARRICADE_LOOK), -5.0)
	await get_tree().create_timer(0.5, false).timeout
	_hold(false)
	await c5._talk("c8_marcus_damage", marcus)
	Game.set_flag("ch8_barricade_inspected")
	_busy["barricade"] = false
	if _materials_count() == 3:
		Game.set_flag("ch8_materials_collected")
	_refresh_prompts()
	_guide()


func _got_material(key: String) -> void:
	Game.set_flag("ch8_got_" + key)
	world._glow(its["mat_" + key].target, false)
	if _materials_count() == 3 and Game.has_flag("ch8_barricade_inspected"):
		Game.set_flag("ch8_materials_collected")
	_obj_txt = ""
	_refresh_prompts()
	_guide()


## By hand, and in the order it has to be done in: the pallets against the leaf, which shuts it ([W]); then, over them, three boards across the door on to the wall at both sides: each is lifted to its place and
## nailed at both ends (three blows a nail). [S] leaves off; what is up stays up.
var _nailed := 0
var _pushed := false


func _leaf_now(deg: float) -> void:
	var bd: Node3D = p4.its.get("back_door")
	if bd:
		var base: Transform3D = p4._base["back"]
		bd.transform = Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(world._toward_deg(bd, deg, ml(DOOR_INSIDE)) if deg > 0.0 else 0.0)), base.origin)


func _repair() -> void:
	_busy["barricade"] = true
	its["barricade"].prompt_text = ""
	_hold(true)
	world.npc_walk("Marcus", Vector3(9.45, 0.04, 16.0), 1.4)
	var ma = world.animators.get("Marcus")
	if ma:
		ma.when_there(ma.face_towards.bind(ml(Vector3(8.2, 1.4, 17.4))))
	var pal: Node3D = p4._pallets.get("back")
	if pal and not _pushed:
		var a := pal.position
		var y0 := pal.rotation.y
		await _lead(Vector3(a.x, 0.04, a.z - 1.3), ml(Vector3(8.0, 1.0, 17.2)), 2.4)
		_pushed = await VeilPushTask.run(world, {"thing": pal, "pose": func(k: float, rock: float):
				pal.position = a.lerp(BACK_PALLET_BLOCK, k)
				pal.rotation.y = lerpf(y0, 0.0, k) + rock * 0.5
				_leaf_now(6.0 * (1.0 - k)),
			"feet": func(k: float) -> Vector3: return ml(a.lerp(BACK_PALLET_BLOCK, k) + Vector3(0, 0, -1.25)), "len": 1.5, "catches": [0.5], "title": "THE PALLETS AGAINST THE DOOR", "look": 1.0, "keep": true})
		player.set_physics_process(true)
		p4._play("impact", ml(Vector3(8.0, 0.8, 17.2)), -4.0)
	_hold(true)
	var done := await _nail_boards()
	_hold(false)
	if not done:
		_busy["barricade"] = false
		_refresh_prompts()
		_guide()
		return
	Game.remove_item("repair_boards")
	Game.remove_item("hammer")                        # tools are temporary: the hammer goes once the job is done (review note #106). The tape is for the cable
	st()["barricade"] = "repaired"
	_apply_barricade()
	await c5._talk("c8_repaired", marcus)
	Game.set_flag("ch8_barricade_repaired")
	_busy["barricade"] = false
	_refresh_prompts()
	_power_fail()


## Where nail k (0, 1) of board i goes in, market-local: k = 0 left, 1 right; `out`: how far its head still stands out.
func _nail_at(i: int, k: int, out: float) -> Vector3:
	return _board_home(i) * Vector3(-0.67 if k == 0 else 0.67, 0.0, -0.0175 - out)


func _nail_boards() -> bool:
	var h := VeilHandTask.open(world, ml(Vector3(8.0, 1.74, 15.95)), ml(Vector3(8.0, 1.6, 17.4)))
	await h.ready_()
	for b in _boards_loose:                                    # (the splinters on the floor: kicked aside, behind the view)
		(b as Node3D).visible = false
	# what is to go up comes out of the arms on to the pallets
	var stack := func(i: int) -> Transform3D: return Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, [0.03, -0.04, 0.02][i]), Vector3(8.0, 1.39 + 0.036 * (2 - i), 16.72))
	for i in range(_nailed, 3):
		var b: Node3D = _boards_up[i]
		b.transform = (stack.call(i) as Transform3D).translated(Vector3(0, -0.75, -0.9))
		b.visible = true
		b.create_tween().tween_property(b, "transform", stack.call(i), 0.4).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.42, false).timeout
	p4._play("impact", ml(Vector3(8.0, 1.4, 16.7)), -12.0)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.55, 0.55, 0.56)
	steel.metallic = 0.6
	steel.roughness = 0.5
	var ham := HAMMER.instantiate() as Node3D
	market.add_child(ham)
	ham.visible = false
	while _nailed < 3 and not h.quit:
		var i := _nailed
		var b: Node3D = _boards_up[i]
		var a: Transform3D = stack.call(i)
		var z: Transform3D = _board_home(i)
		var way := func(k: float) -> Transform3D:                # up and over, then flat against the wall
			var e := Transform3D(a.basis.slerp(z.basis, smoothstep(0.1, 0.9, k)), a.origin.lerp(z.origin, k) + Vector3(0, 0.0, -0.12 * sin(k * PI)))
			return e
		if not await h.slide({"point": func(k: float) -> Vector3: return ml((way.call(k) as Transform3D).origin), "pose": func(k: float): b.transform = way.call(k), "speed": 1.6, "back": 0.5, "reach": 150.0,
				"title": "BOARD %d OF 3: UP ACROSS THE DOOR" % (i + 1), "verb": "GRAB AND LIFT"}):
			b.transform = a
			break
		b.transform = z
		p4._play("impact", ml(z.origin), -12.0)
		var nails: Array = []
		var left := [3, 3]
		for k in 2:
			var n := _nail(steel)
			market.add_child(n)
			n.position = _nail_at(i, k, 0.045)
			nails.append(n)
		var hit := func(k: int) -> void:
			if left[k] <= 0:
				return
			left[k] -= 1
			_swing_at(ham, _nail_at(i, k, 0.015 * left[k]), func():
				if not is_instance_valid(nails[k]):
					return
				(nails[k] as Node3D).position = _nail_at(i, k, 0.015 * left[k])
				p4._play("impact", ml(_nail_at(i, k, 0.0)), -11.0)
				h.jolt(0.004)
				if left[k] == 0:
					(nails[k] as Node3D).set_meta("home", true))
		var ok := await h.work({"points": func() -> Array: return [ml(_nail_at(i, 0, 0.02)), ml(_nail_at(i, 1, 0.02))], "hit": hit, "done": func() -> bool: return left[0] <= 0 and left[1] <= 0,
			"next": func() -> int: return 0 if left[0] > 0 else 1, "verb": "CLICK THE NAIL",
			"title_now": func() -> String: return "NAIL IT DOWN, BOTH ENDS  -  %d BLOWS TO GO" % (int(left[0]) + int(left[1]))})
		if not ok:
			for n in nails:
				n.queue_free()
			b.transform = a
			break
		await get_tree().create_timer(0.22, false).timeout
		for n in nails:                                        # they are part of the board from now on, and come away with it
			n.reparent(b)
		_nailed += 1
	await get_tree().create_timer(0.1, false).timeout
	ham.queue_free()
	for i in range(_nailed, 3):
		(_boards_up[i] as Node3D).visible = false                  # (left off: back under the arm)
	await h.close()
	return _nailed >= 3


func _nail(mat: Material) -> Node3D:
	var n := Node3D.new()
	for d in [[0.0022, 0.05, 0.025], [0.0065, 0.003, 0.0]]:            # shank, head: along +z, the head at the origin
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0]
		c.height = d[1]
		c.radial_segments = 6
		c.rings = 1
		m.mesh = c
		m.material_override = mat
		m.rotation.x = PI * 0.5
		m.position.z = d[2]
		n.add_child(m)
	return n


## One blow: the hammer (its face towards the wall, the handle down) swings about the hand on to `at` (market-local) and back.
func _swing_at(ham: Node3D, at: Vector3, struck: Callable) -> void:
	var on := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)) * Basis(Vector3.RIGHT, 0.0)
	var face := Vector3(0.057, 0.03, -0.134)                  # the striking face in the model
	var hand := at - on * face + on * Vector3(0, 0.03, 0.15)
	var pose := func(k: float) -> void:
		var x := Basis(Vector3.RIGHT, -0.95 * k)
		ham.transform = Transform3D(x * on, hand + x * (at - on * face - hand))
	pose.call(0.6)
	ham.visible = true
	var tw := ham.create_tween()
	tw.tween_method(pose, 0.6, 1.0, 0.07)
	tw.tween_method(pose, 1.0, 0.0, 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(struck)
	tw.tween_method(pose, 0.0, 0.5, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


# ------------------------------------------------------------------ scene 4: the lights fail, the panel
func _power_fail() -> void:
	if Game.has_flag("ch8_power_failed") or _busy.get("power", false):
		return
	_busy["power"] = true
	world.stay.here("c8_power", 3.5)                 # (the dark comes while they stand at the barricade)
	_play("hum", ml(Vector3(8.0, 3.0, 12.0)), 0.0)
	await p4._flicker_burst(1.4)
	for n in ["Light_SALES_30", "Light_BACK_30", "Light_SALES_00", "Light_BACK_10", "Light_SALES_20"]:
		var l := market.get_node_or_null("Lights/" + n) as Light3D
		if l:
			l.visible = false
		await get_tree().create_timer(0.22, false).timeout
	_lights_all(false)                               # a moment of complete darkness
	await get_tree().create_timer(1.3, false).timeout
	Game.set_flag("ch8_power_failed")
	_lights("out")
	# in the dark, everyone moves up to the back aisle, where the next scene finds them
	_place_npcs(true)
	world.stay.done("c8_power")
	_busy["power"] = false
	_refresh_prompts()
	await c5._say_wait("c8_power_fail")               # (they stay where they can hear it: it says where to go)
	_guide()


func _lights_all(on: bool) -> void:
	for l in p4._lights:
		(l as Light3D).visible = on and (l as Light3D).visible


func _use_panel(_b: Node) -> void:
	if not Game.has_flag("ch8_power_failed") or Game.has_flag("ch8_power_restored") or _busy.get("panel", false):
		return
	_busy["panel"] = true
	its["panel"].prompt_text = ""
	# the same box as in Chapter 5: some have tripped, one is burnt out, and this time the feed has come off its terminal
	if p4._bx.up:
		p4._bx.trip([0, 3, 4, 7, 11], 3, true)
	_play("spark", ml(PANEL), -4.0)
	var ok: bool = await p4._bx.run(world, func():
		_play("hum", ml(PANEL), -10.0)
		if not Game.has_flag("ch8_panel_inspected"):
			Game.set_flag("ch8_panel_inspected"))
	if not ok:
		_busy["panel"] = false
		_refresh_prompts()
		return
	_hold(true)
	Game.remove_item("duct_tape")
	Game.set_flag("ch8_power_restored")
	_lights("partial")
	p4._flicker_burst(0.8)
	_hold(false)
	_busy["panel"] = false
	_refresh_prompts()
	_guide()                                              # (what Eddie says about it he says to their face, on the stage: _run_attack)


# ------------------------------------------------------------------ scenes 5-6: something outside, the attack
func _attack_tick() -> void:
	if not Game.has_flag("ch8_power_restored") or Game.has_flag("ch8_attack_started") or _busy.get("attack", false):
		return
	var pl: Vector3 = market.to_local(player.global_position)
	# the moment they are back on the sales floor, by whichever door: nobody walks about while the others talk and the first blow comes
	if pl.z < 13.9 and pl.z > 3.6 and pl.x > -21.0 and pl.x < 21.0 and player.controls_enabled and not Dialogue.is_busy() and not world.conversing:
		_run_attack()


func _run_attack() -> void:
	if _busy.get("attack", false) or _resolved():
		return
	_busy["attack"] = true
	attack_runs += 1
	Game.set_flag("ch8_attack_started")
	world.end_conversation()
	_hold(true)
	_refresh_prompts()
	hud.set_marker(null, "")
	for n in [eddie, marcus, ruth, sarah, temp]:
		var a = world.animators.get(String(n.name))
		if a:
			a.set_mood("scared")
	# 0. everybody at their place, the player too (STAGE); Eddie says what he thinks of the lights
	var all := [["Eddie", PRE_EDDIE], ["Marcus", PRE_MARCUS], ["Ruth", PRE_RUTH], ["Sarah", PRE_SARAH], ["Survivor", PRE_TEMP]].filter(func(k): return not VeilWho.gone(k[0]))
	for k in all:
		var a = world.animators.get(k[0])
		if a == null:
			continue
		if a.root.position.distance_to(k[1]) > 0.35:
			world.npc_walk(k[0], k[1], 1.9)
			a.when_there(a.face_towards.bind(ml(DOORWAY)))
		else:
			a.face_towards(ml(DOORWAY))
	await _lead(STAGE, ml(PRE_EDDIE + Vector3(0, 1.4, 0)), 2.6)
	if not st().get("power_talk", false):
		st()["power_talk"] = true
		var ok: bool = await world.converse(["c8_power_back"], [eddie])
		if not ok:
			Dialogue.say("c8_power_back", false, true)
		await Game.clock.frame
		while Dialogue.is_busy() or world.conversing:
			await Game.clock.frame
	_hold(true)
	await _on_stage(all, 6.0)
	# 1. a heavy thud from the rear exit, then silence. From here the view is through the doorway, down the corridor, on the back door
	_impact(0.6)
	await VeilSceneGaze.face(world, ml(THE_DOOR), 0.7, {"id": "c8_door", "still": true})
	await get_tree().create_timer(2.4, false).timeout
	Dialogue.say("c8_impact", false, true)
	Sfx.play_music("res://game/audio/library/music_hound_chase_LOOP.wav", true, -6.0, 1.5)      # the music turns frantic from here until the entrance holds
	# 2. another one
	await get_tree().create_timer(1.6, false).timeout
	await _impact(0.8)
	if not VeilWho.david():
		await _voice_at_the_back()
		return
	world.npc_walk("Survivor", CAUGHT_AT, 1.0)          # the temporary survivor goes to look
	world.animators["Survivor"].when_there(world.animators["Survivor"].face_towards.bind(ml(THE_DOOR)))
	while Dialogue.is_busy():
		await Game.clock.frame
	await get_tree().create_timer(0.8, false).timeout
	var slow := 0.0
	while slow < 9.0 and temp.global_position.distance_to(ml(CAUGHT_AT)) > 0.35:      # (he is at the doorway when it comes)
		await Game.clock.frame
		slow += get_process_delta_time()
	# 3. the third: the barricade partly gives way (pallets shoved aside, boards down, the leaf forced open)
	await _impact(1.0)
	hound = _make_hound(FAR_OUT)                               # out in the mist behind a door that is still shut: nobody sees it begin
	_secure_pallet.visible = true                              # (the stack is in the aisle before the Hound comes: it never pops in later)
	_give_way()
	VeilSceneGaze.mark(world, "c8_gives_way", ml(THE_DOOR))
	await get_tree().create_timer(0.9, false).timeout
	# 4. it comes through: straight at whoever is in the doorway
	await _hound_burst()
	_busy["attack"] = false


const THE_DOOR := Vector3(8.05, 1.55, 17.3)


## David was turned away at the front. Now his voice is at the back door: it asks to be let in, it is not him, and what has his voice comes in.
func _voice_at_the_back() -> void:
	while Dialogue.is_busy():
		await Game.clock.frame
	temp.visible = false
	c5._reparent(temp, market)
	world._place_exact(temp, ml(Vector3(8.0, 0.04, 19.0)))
	temp.visible = false          # (nobody is there: only where the voice comes from)
	await get_tree().create_timer(1.0, false).timeout
	Sfx.knock_at(ml(THE_DOOR), 4.0)
	await get_tree().create_timer(1.4, false).timeout
	Dialogue.say("c8_david_voice", false, true)
	await Game.clock.frame
	while Dialogue.is_busy():
		await Game.clock.frame
	Sfx.hush(2.5)
	await get_tree().create_timer(1.1, false).timeout
	Dialogue.say("c8_david_voice_2", false, true)
	await get_tree().create_timer(2.6, false).timeout
	Dialogue.clear()
	await _impact(1.0)
	hound = _make_hound(FAR_OUT)
	_secure_pallet.visible = true
	_give_way()
	VeilSceneGaze.mark(world, "c8_gives_way", ml(THE_DOOR))
	await get_tree().create_timer(0.7, false).timeout
	dog = VeilSiegeHound.of(world, hound)
	_leaf(82.0, 0.16)
	Game.set_flag("ch8_nobody_at_the_door")                        # (settled: there was nobody to save, and nobody to lose)
	st()["casualty"] = ""
	await _after_the_first(false)
	_busy["attack"] = false


## Until everybody of `who` ([name, place]) stands where they belong.
func _on_stage(who: Array, secs: float) -> void:
	var t := 0.0
	while t < secs and not who.all(func(k): return world.animators.get(k[0]) == null or world.animators[k[0]].root.position.distance_to(k[1]) < 0.4):
		await Game.clock.frame
		t += get_process_delta_time()


func _impact(strength: float) -> void:
	p4._play("impact", ml(Vector3(8.0, 1.05, 17.0)), 4.0 + 4.0 * strength)
	p4._play("rattle", ml(Vector3(6.6, 1.2, 12.8)), -6.0 + 4.0 * strength)
	p4._flicker_burst(0.4 + 0.4 * strength)
	_dust(ml(Vector3(8.0, 2.3, 17.25)), int(30 * strength) + 10)
	_dust(ml(Vector3(DOORWAY.x, 2.5, 14.2)), int(16 * strength))
	var cam := get_viewport().get_camera_3d()
	if cam and world.has_method("_shake"):
		world._shake(cam, 0.35, 0.012 * strength)
	var bd: Node3D = p4.its.get("back_door")
	var pal: Node3D = p4._pallets.get("back")
	var tw := create_tween()
	if bd:
		var t0: Transform3D = bd.transform
		tw.tween_property(bd, "transform", Transform3D(t0.basis * Basis(Vector3.UP, deg_to_rad(-2.0 * strength)), t0.origin), 0.05)
		tw.tween_property(bd, "transform", t0, 0.14)
	if pal:
		var p0: Vector3 = pal.position
		tw.parallel().tween_property(pal, "position", p0 + Vector3(0, 0, -0.06 * strength), 0.05)
		tw.tween_property(pal, "position", p0, 0.25)
	for b in _boards_up:
		var bn := b as Node3D
		var r0 := bn.rotation
		tw.parallel().tween_property(bn, "rotation:z", r0.z + 0.03 * strength, 0.06)
	await tw.finished
	for b in _boards_up:
		(b as Node3D).rotation.z = clampf((b as Node3D).rotation.z, -0.2, 0.2)
	report["impacts"] = int(report.get("impacts", 0)) + 1


func _give_way() -> void:
	st()["barricade"] = "broken"
	var bd: Node3D = p4.its.get("back_door")
	var pal: Node3D = p4._pallets.get("back")
	var tw := create_tween().set_parallel(true)
	if pal:
		tw.tween_property(pal, "position", BACK_PALLET_BROKEN, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(pal, "rotation:y", 0.55, 0.35)
	if bd:
		var base: Transform3D = p4._base["back"]
		var d: float = world._toward_deg(bd, 34.0, ml(DOOR_INSIDE))
		tw.tween_property(bd, "transform", Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(d)), base.origin), 0.3)
	for i in _boards_up.size():
		var b: Node3D = _boards_up[i]
		var loose: Node3D = _boards_loose[i]
		tw.tween_property(b, "position", loose.position + Vector3(0, 0.03, 0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(b, "rotation", Vector3(0, loose.rotation.y, 0), 0.45)
	p4._play("scrape", ml(Vector3(8.6, 0.5, 16.6)), 2.0)
	await tw.finished
	_apply_barricade()


## The Hound (game/enemies/siege_hound.gd drives it). It comes from far out in the mist, through the rear exit and the corridor, straight at David in the doorway; it has him by the ankle and pulls him
## out the way it came. The player's hands are free: reach him and it is a tug-of-war; do nothing and he is dragged out into the mist. Then it comes back in for Sarah.
const FAR_OUT := Vector3(8.4, 0.0, 29.6)             ## (a fence stands at z 31)
const WAY_IN := [Vector3(8.0, 0.0, 19.6), Vector3(8.05, 0.0, 17.4), Vector3(8.3, 0.0, 15.9)]
const WAY_OUT := [Vector3(8.35, 0.0, 14.9), Vector3(8.2, 0.0, 16.1), Vector3(8.05, 0.0, 17.5), Vector3(8.0, 0.0, 19.8)]
const CORRIDOR := [Vector3(7.7, 0.0, 15.9), Vector3(6.4, 0.0, 15.9), Vector3(6.1, 0.0, 15.2), Vector3(7.3, 0.0, 15.05)]      ## the loop it takes for its next run at the doorway
const DRAG_WINDOW := 7.0
var dog: VeilSiegeHound


func _w(pts: Array) -> Array:
	return pts.map(func(p): return ml(p))


func _bone_at(who: String, bone: String, up := 0.2) -> Vector3:
	var a = world.animators.get(who)
	var i: int = a.bone(bone) if a != null and a.skel != null else -1
	return a.skel.global_transform * a.skel.get_bone_global_pose(i).origin if i >= 0 else a.root.global_position + Vector3(0, up, 0)


func _struggle_node() -> Node:
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	return sg


## The rear leaf, thrown wide by what comes through it, or hanging as it was left (34 degrees).
func _leaf(deg: float, secs: float) -> void:
	var bd: Node3D = p4.its.get("back_door")
	if bd == null:
		return
	var base: Transform3D = p4._base["back"]
	var d: float = world._toward_deg(bd, deg, ml(DOOR_INSIDE))
	create_tween().tween_property(bd, "transform", Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(d)), base.origin), secs).set_trans(Tween.TRANS_SINE)


## The player goes back to a place in the store on their own feet, eyes on what matters.
func _lead(to: Vector3, look: Vector3, speed := 3.4) -> void:
	_hold(true)
	if player.global_position.distance_to(ml(to)) > 0.4:
		await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, ml(to)), look, speed)
	await _turn_to(look, 0.3)


func _hound_burst() -> void:
	var h := hound
	dog = VeilSiegeHound.of(world, h)
	var ta = world.animators.get("Survivor")
	_bark(ml(Vector3(8.0, 1.0, 21.0)))
	dog.run(_w(WAY_IN), 6.6, true)
	while is_instance_valid(h) and h.position.z > 19.0:
		await Game.clock.frame
	_leaf(82.0, 0.16)                                          # through the door: the leaf flies back against the wall
	p4._play("impact", ml(Vector3(8.0, 1.0, 17.2)), 6.0)
	_dust(ml(Vector3(8.0, 1.6, 17.2)), 24)
	if ta:                                                     # he turns to run: too late
		ta.walk_to([])
		ta.face_towards(ml(CAUGHT_AT + Vector3(0, 0, -3.0)))
	var back_way: Array = []                                    # (only when he never got to the doorway: it goes and gets him where he is)
	if temp.position.distance_to(CAUGHT_AT) > 1.6:
		back_way = world.npc_route(market, Vector3(8.4, 0.04, 13.4), temp.position, null, true)
		await dog.run(_w([Vector3(8.4, 0.0, 14.6), Vector3(8.4, 0.0, 13.4)] + back_way.slice(0, -1)), 6.6, true)
		back_way = back_way.slice(0, -1)
		back_way.reverse()
		back_way.append_array([Vector3(8.4, 0.04, 13.4), Vector3(8.4, 0.04, 14.2)])
	var spotted := false
	while is_instance_valid(h) and h.position.distance_to(temp.position) > 2.4 and dog.v > 1.0:
		await Game.clock.frame
		_ease_eye(h.global_position.lerp(temp.global_position, 0.35) + Vector3(0, 0.8, 0), get_process_delta_time())
		if not spotted and h.position.z < 16.6:
			spotted = true
			VeilSceneGaze.mark(world, "c8_hound_comes", h.global_position + Vector3(0, 0.7, 0))
	await dog.leap(temp.global_position + ((h.global_position - temp.global_position) * Vector3(1, 0, 1)).normalized() * 1.15, 0.2)
	p4._play("impact", ml(CAUGHT_AT + Vector3(0, 1.0, 0)), 0.0)
	if ta:
		ta.walk_to([])
		ta.set_mood("scared")
		ta.set_downed("drag")                                  # on his face, the hands clawing at the floor
	Sfx.jumpscare("hound")
	world._shake(get_viewport().get_camera_3d(), 0.35, 0.04)
	dog.seize(func() -> Vector3: return _bone_at("Survivor", "LeftFoot"), func() -> Vector3: return ta.body_forward() if ta else Vector3.BACK)
	Engine.time_scale = 0.35                                   # the bite lands in slow motion (a beat, then back)
	await get_tree().create_timer(0.2, true, false, true).timeout
	Engine.time_scale = 1.0
	await _turn_to(temp.global_position + Vector3(0, 0.5, 0), 0.3)
	VeilSceneGaze.mark(world, "c8_david_caught", temp.global_position + Vector3(0, 0.5, 0))
	Sfx.play("hurt", ml(CAUGHT_AT + Vector3(0, 1.0, 0)), 4.0, 1.25)
	Dialogue.say("c8_cashier_dragged", false, true)
	var here := temp.position
	var track := _w([here] + back_way + [Vector3(8.35, here.y, 14.9), Vector3(8.2, here.y, 16.1), Vector3(8.05, here.y, 17.5), Vector3(8.0, here.y, 20.0), Vector3(8.4, here.y, 29.6)])
	var w := dog.tow(temp, track, 0.62, ta)
	_hold(false)
	hud.set_hint("DAVID IS BEING DRAGGED OUT - RUN TO HIM!")
	var reached := false
	var win_t := 0.0
	while win_t < DRAG_WINDOW:
		await Game.clock.frame
		win_t += get_process_delta_time()
		var chest: Vector3 = temp.global_position + ((ta.body_forward() if ta else Vector3.ZERO) as Vector3) * 1.0
		if minf(player.global_position.distance_to(temp.global_position), player.global_position.distance_to(chest)) < 1.9:
			reached = true
			break
	hud.set_hint("")
	_hold(true)
	var saved := false
	if reached:
		# he has hold of the player's hands: every click is a step back, every breath is the dog's
		await _turn_to(temp.global_position + Vector3(0, 0.45, 0), 0.25)
		var from: float = w["at"]
		w["want"] = from
		saved = await _tug("CLICK RAPIDLY  -  PULL HIM FREE!", 7.0, func(pr: float): w["want"] = maxf(from + 0.55 - 1.3 * pr, 0.0))
	st()["cashier_tried"] = reached
	if saved:
		dog.let_go()
		p4._play("impact", temp.global_position + Vector3(0, 0.6, 0), 2.0)
		world._shake(get_viewport().get_camera_3d(), 0.25, 0.04)
		Game.set_flag("ch8_temp_survivor_saved")
		st()["casualty"] = ""
		st()["temp_saved"] = true
		if ta:
			ta.set_mood("scared")
			ta.set_downed("back")
		_david_gets_up(ta)
		Dialogue.say("c8_cashier_saved", false, true)
		await get_tree().create_timer(0.5, false).timeout
		dog.run(_w(WAY_OUT + [Vector3(8.4, 0.0, 27.0)]), 6.0)
	else:
		w["want"] = -1.0                                        # it has him: out through the door and into the mist, and his voice with him
		w["rate"] = 2.3
		Sfx.play("hurt", temp.global_position + Vector3(0, 0.5, 0), 5.0, 1.35)
		var eye := func() -> Vector3: return temp.global_position + Vector3(0, 0.5, 0)
		var t := 0.0
		while t < 2.6 and temp.position.z < 19.0:
			await Game.clock.frame
			t += get_process_delta_time()
			_ease_eye(eye.call(), get_process_delta_time())
		if not reached:
			Game.set_flag("ch8_cashier_abandoned")               # nobody even tried: the others saw it
		_lead_lost(w)
	await _after_the_first(saved, reached)


## The others fall back; then it comes in again, for Sarah (or Eddie).
func _after_the_first(saved: bool, reached := false) -> void:
	_hold(true)
	Game.set_flag("ch8_sarah_injured")                              # ("sarah" in these flags: whoever hurt() says)
	st()["injured"] = hurt().to_lower()
	var staff: Interactable = p4.its.get("INT_Door_Staff")
	if staff:
		staff.collision_layer = 0
		if staff.is_open:
			staff.set_open(false, true)
	# the others fall back where they will stand next (they walk there); Sarah goes to the doorway: to help him, or to look after him
	world.npc_walk("Marcus", POST_MARCUS, 1.6)
	if VeilWho.rs():
		world.npc_walk("Ruth", RUTH_BY_SARAH, 1.6)
	world.npc_walk(hurt(), BITE_SARAH_AT, 1.5)
	if not saved and VeilWho.david():
		Dialogue.say("c8_cashier_lost" if reached else "c8_cashier_abandoned", false, true)
	await _lead(RESCUE_STAND, ml(Vector3(8.0, 1.3, 14.2)))
	_set_blocker(true)
	_set_collision(_secure_pallet, true)
	var late := 0.0
	while late < 9.0 and (Dialogue.is_busy() or late < 2.5 or saved and temp.position.z > 13.4):      # (David is out of its way first)
		await Game.clock.frame
		late += get_process_delta_time()
	if not saved and VeilWho.david():
		_kill_temp()
		dog.holding = false
		dog._tow = {}
	await _sarah_bite()                                # the Hound comes for Sarah: bite, rescue, barricade
	_hold(false)
	_refresh_prompts()
	_guide()


## The view goes after something without a jerk, the caller calling it every frame.
func _ease_eye(at: Vector3, dt: float) -> void:
	var v: Vector3 = (at - player.camera.global_position).normalized()
	var k := 1.0 - exp(-4.0 * dt)
	player.set_yaw_pitch(lerp_angle(player.rotation.y, atan2(-v.x, -v.z), k), lerpf(player.head.rotation.x, clampf(asin(clampf(v.y, -1.0, 1.0)), -0.7, 0.5), k))


func _david_gets_up(ta) -> void:
	await get_tree().create_timer(0.5, false).timeout
	if ta == null:
		return
	ta.set_downed("")
	while ta.getting_up():
		await Game.clock.frame
	ta.limp = 0.8
	world.npc_walk("Survivor", TEMP_SAVED, 1.5)              # up, and limping to a spot out of the way; there he lies down hurt
	await Game.clock.frame
	ta.when_there(func():
		if Game.has_flag("ch8_temp_survivor_saved") and not Game.has_flag("ch8_survivor_helped"):
			ta.limp = 0.0
			ta.set_downed("side"))


## Out in the mist: he is gone once nobody sees him any more.
func _lead_lost(w: Dictionary) -> void:
	while is_instance_valid(temp) and temp.visible and not w["ended"] and (temp.position.z < 26.0 or world.on_screen(temp.global_position)):
		await Game.clock.frame
	_kill_temp()


## The shared click struggle, with what it does to the world told every frame: go.call(0 .. 1).
func _tug(title: String, seconds: float, go: Callable, per_click := 0.1) -> bool:
	var sg := _struggle_node()
	var res := [false, false]
	var run := func():
		res[0] = await sg.rescue(title, "LEFT CLICK, AGAIN AND AGAIN", seconds, "hs_hold", per_click)
		res[1] = true
	run.call()
	var t := 0.0
	while not res[1]:
		await Game.clock.frame
		t += get_process_delta_time()
		go.call(sg.rescue_progress())
		if fmod(t, 0.8) < get_process_delta_time():
			world._shake(player.camera, 0.18, 0.014)
	return res[0]


# ------------------------------------------------------------------ the bite and the rescue (once)
## The same Hound comes back in for Sarah (her canonical injury: she is the one hurt in the attack). A: through the doorway at a run, the leap, she goes down, its jaws are on her forearm and it pulls her
## towards the doorway. B: the protagonist runs to her. C: the click struggle, a tug-of-war; success: a kick, a yelp, it goes out through the breach; failure: it tears free and goes the same way: she is
## hurt as the chapter has her, nobody dies. D: the shelves are shoved over the doorway while it throws itself at them. Flags: ch8_sarah_bitten (once).
const BITE_SARAH_AT := Vector3(8.05, 0.04, 12.95)      ## where she is when it comes back in (she falls to the east: her arm, and the Hound on it, are then in the middle of the doorway)
const RESCUE_STAND := Vector3(10.5, 0.04, 12.7)       ## the protagonist's place, on the other side of the doorway: they see it come in, and her
var bite_report := {}


func _arm_point(body: Node3D) -> Vector3:
	var a = world.animators.get(hurt())
	if a and a.skel and a.bone("RightLowerArm") >= 0:
		return a.skel.global_transform * a.skel.get_bone_global_pose(a.bone("RightLowerArm")).origin
	return body.global_position + Vector3(0, 0.55, 0)


func _hound_head(h: Node3D) -> Vector3:
	return h.global_transform * Vector3(0, 0.35, VeilSiegeHound.GAIT.grip(VeilSiegeHound.SIZE))


func _sarah_bite() -> void:
	if Game.has_flag("ch8_sarah_bitten") or hound == null or not is_instance_valid(hound):
		return
	var h := hound
	var victim := hurt_node()
	var nm := hurt()
	dog = VeilSiegeHound.of(world, h)
	bite_report = {"started": true}
	# Sarah is up, between the Hound and the rest of the store (not on her crate yet)
	_injured_box.visible = false
	_set_collision(_injured_box, false)
	var sa = world.animators.get(nm)
	if victim.get_parent() != market:
		c5._reparent(victim, market)
	if sa:
		sa.set_seated(false)
		sa.set_mood("scared")
	var t := 0.0
	if victim.global_position.distance_to(ml(BITE_SARAH_AT)) > 0.5:
		world.npc_walk(nm, BITE_SARAH_AT, 1.6)           # on her own feet (never placed)
		while t < 4.0 and victim.global_position.distance_to(ml(BITE_SARAH_AT)) > 0.5:
			await Game.clock.frame
			t += get_process_delta_time()
	if sa:
		sa.face_towards(ml(Vector3(8.4, 1.0, 14.6)))
	# A. it is heard first, then it is there
	_bark(ml(Vector3(8.1, 1.0, 18.5)))
	await _turn_to(ml(Vector3(8.4, 0.9, 14.2)), 0.35)
	var way := WAY_IN.filter(func(p): return (p as Vector3).z < h.position.z - 0.5)
	await dog.run(_w(way + [Vector3(8.4, 0.0, 14.75)]), 6.8, true)
	var to := (victim.global_position - h.global_position) * Vector3(1, 0, 1)
	await dog.leap(victim.global_position - to.normalized() * 1.1, 0.26)
	VeilSceneGaze.mark(world, "c8_sarah_bitten", victim.global_position + Vector3(0, 0.9, 0))
	p4._play("impact", victim.global_position + Vector3(0, 0.8, 0), 0.0)
	Sfx.jumpscare("hound")
	world._shake(player.camera, 0.3, 0.035)
	Sfx.play("hurt", victim.global_position + Vector3(0, 1.5, 0), 4.0, 1.45)   # her scream
	if sa:
		sa.set_downed("side")                            # down on the floor, hurt
	Game.set_flag("ch8_sarah_bitten")
	Dialogue.say("c8_sarah_bitten", false, true)
	var o := to.normalized()
	await dog.seize(func() -> Vector3: return _arm_point(victim), func() -> Vector3: return o)
	# it pulls her towards the doorway, slowly, until the player has hold of her
	var here := victim.position
	var w := dog.tow(victim, _w([here, here.lerp(Vector3(8.05, here.y, 14.0), 0.95)]), 0.12)
	Dialogue.say("c8_rescue_go", false, true)
	await get_tree().create_timer(0.45, false).timeout
	# B. the protagonist runs to her (the real body moves; the camera is the player's)
	await _lead(here + (RESCUE_STAND - here).normalized() * 1.25, victim.global_position + Vector3(0, 0.4, 0), 3.8)
	bite_report["jaw_to_arm_m"] = Vector2(_arm_point(victim).x - _hound_head(h).x, _arm_point(victim).z - _hound_head(h).z).length()
	# C. the click struggle (the shared struggle bar and input)
	var from: float = w["at"]
	var won: bool = await _tug("CLICK RAPIDLY  -  GET THE HOUND OFF!", 8.0, func(pr: float): w["want"] = maxf(from + 0.4 - 0.7 * pr, 0.0))
	bite_report["won"] = won
	world._shake(player.camera, 0.25, 0.04)
	p4._play("impact", h.global_position + Vector3(0, 0.6, 0), 2.0 if won else -2.0)
	if not won:
		Sfx.play("hurt", victim.global_position + Vector3(0, 1.4, 0), 2.0, 1.3)
		Game.set_flag("ch8_rescue_slow")                # (recorded; her injury state itself is the chapter's own)
	# the kick (or it tears free): back on its haunches, round, and out through the breach
	await dog.let_go(won)
	dog.run(_w(WAY_OUT + [Vector3(8.4, 0.0, 26.0)]), 6.0)
	Dialogue.say("c8_rescue_won" if won else "c8_rescue_lost", false, true)
	# D. the barricade: the shelves across the doorway before it comes again
	await get_tree().create_timer(0.5, false).timeout
	bite_report["barricade"] = true
	# she scrambles out of the doorway first: the shelves used to be shoved straight through her where she lay
	if sa:
		sa.set_downed("")
		sa.limp = 1.0
	_seat_on(victim, _injured_box, INJURED_BOX, INJURED_BOX + Vector3(0, 0, -2.0))
	await _push_secure(null)
	_hold(true)
	world.npc_walk(helper(), POST_EDDIE, 1.3)                     # (everybody is where a load would put them, or walks there)
	for n in [eddie, marcus, ruth]:
		if n == hurt_node() or VeilWho.gone(String(n.name)):
			continue
		var a = world.animators.get(String(n.name))
		if a:
			a.when_there(a.face_towards.bind(ml(DOORWAY if n != nurse() else INJURED_BOX)))
	bite_report["done"] = true


func _kill_temp() -> void:
	if Game.has_flag("ch8_temp_survivor_died"):
		return
	deaths += 1
	Game.set_flag("ch8_temp_survivor_died")
	st()["casualty"] = "temporary_survivor"
	st()["casualty_was_ch5_survivor"] = Game.has_flag("c5_survivor_helped")
	temp.visible = false
	var ta = world.animators.get("Survivor")
	if ta:
		ta.walk_to([])


func _make_hound(at: Vector3) -> Node3D:
	var ps := load(VeilMeshyNpcs.monster_scene(HOUND_PATH)) as PackedScene
	var h := ps.instantiate() as Node3D
	h.name = "C8_Hound"
	market.add_child(h)
	hound_spawns += 1
	if h is CollisionObject3D:
		(h as CollisionObject3D).collision_layer = 0
		(h as CollisionObject3D).collision_mask = 0
	h.set_physics_process(false)
	h.position = at
	h.rotation.y = PI                                   # the model faces +Z: into the store is -Z
	VeilCreatureLook.apply_skitter(h, h.global_position.y)
	var g := AudioStreamPlayer3D.new()
	g.name = "Growl"
	g.stream = c6._streams.get("growl")
	g.volume_db = -4.0
	g.unit_size = 6.0
	h.add_child(g)
	g.position = Vector3(0, 0.8, 0.8)
	if g.stream:
		g.play()
	return h


func _hap(h: Node3D) -> AnimationPlayer:
	return h.get_node_or_null(String(h.get_meta("animation_player", "Model/AnimationPlayer"))) as AnimationPlayer


func _hplay(h: Node3D, clip: String, speed: float) -> void:
	var ap := _hap(h)
	if ap == null or not ap.has_animation(clip):
		return
	ap.play(clip, 0.12)
	if clip == "Run" and speed > 0.0:
		ap.speed_scale = speed / maxf(float(h.get_meta("run_speed_mps", 5.0)) * h.scale.x, 0.1)
	else:
		ap.speed_scale = 1.0


func _hound_run(h: Node3D, pts: Array, speed: float) -> void:
	for p in pts:
		if not is_instance_valid(h):
			return
		var to: Vector3 = p
		var d := to - h.position
		d.y = 0.0
		if d.length() < 0.05:
			continue
		h.rotation.y = atan2(d.x, d.z)
		var tw := h.create_tween()
		tw.tween_property(h, "position", Vector3(to.x, h.position.y, to.z), d.length() / speed)
		await tw.finished


func _spawn_hound_guard() -> void:
	if hound and is_instance_valid(hound):
		return
	hound = _make_hound(HOUND_GUARD)
	dog = VeilSiegeHound.of(world, hound)


## While the doorway is open (only a game loaded in the middle of it) the Hound comes at it again and again; a player standing right at the doorway is bitten (never fatally) and knocked back.
func _guard_tick(delta: float) -> void:
	if hound == null or not is_instance_valid(hound) or _busy.get("secure", false) or _busy.get("attack", false):
		return
	if Game.has_flag("ch8_entrance_secured") or not _resolved():
		return
	_bite_t = maxf(_bite_t - delta, 0.0)
	if not _busy.get("lunge", false):
		_busy["lunge"] = true
		VeilSiegeHound.of(world, hound).maul({"at": ml(Vector3(8.35, 0.0, 14.9)), "to": ml(DOORWAY + Vector3(0, 0, -1.0)), "from": _w(CORRIDOR), "hit": _guard_bite})


func _guard_bite() -> void:
	_bark(hound.global_position + Vector3(0, 1.0, 0))
	var pl: Vector3 = market.to_local(player.global_position)
	if Vector2(pl.x - DOORWAY.x, pl.z - 14.0).length() < 1.9 and _bite_t <= 0.0 and not world.player_held() and player.has_method("damage"):
		_bite_t = 2.0
		player.damage(clampf(float(player.health) - 5.0, 0.0, 14.0), hound.global_position)
		report["guard_bites"] = int(report.get("guard_bites", 0)) + 1


## SHOVE THE AISLE across the rear doorway: the supermarket's own shelf aisle beside the door (cut out of the building: gondola_aisle.gd) is walked over it by hand ([W], game/minigames/push_task.gd), with
## Eddie beside the player. When it is half over the doorway the Hound is back and throws itself at it from behind: it slides back a little, and on.
func _aisle_pose(t: float, rock := 0.0) -> void:
	# the aisle goes from its place beside the door (long side along z) to across the doorway (long side along x)
	_secure_pallet.position = SECURE_START.lerp(SECURE_BLOCK, t)
	_secure_pallet.rotation.y = lerp_angle(deg_to_rad(90.0), 0.0, t) + rock


## Where the pusher stands for aisle progress t: just behind the aisle on its south side, shoulder to it.
func _pusher_spot(t: float, off_x: float) -> Vector3:
	var c := SECURE_START.lerp(SECURE_BLOCK, t)
	var th := lerp_angle(deg_to_rad(90.0), 0.0, t)
	var half_z := absf(sin(th)) * 2.12 + absf(cos(th)) * 0.5
	return Vector3(c.x + off_x, 0.04, c.z - half_z - 0.65)


func _shove_aisle() -> void:
	var ea = world.animators.get(helper())
	var pal2: Node3D = ea.root
	if ea:
		ea.set_mood("scared")
	world.npc_walk(helper(), _pusher_spot(0.0, -0.75), 3.2)
	var hits := [0.5, 0.8]
	var drops := [0.05, 0.2, 0.36, 0.55, 0.72, 0.9]                  # where a few things come off the shelves
	var aisle = load("res://game/world/gondola_aisle.gd")
	var there := [false]
	var tick := func(dt: float, share: float) -> void:
		if not drops.is_empty() and share >= float(drops[0]):
			drops.pop_front()
			aisle.shed(_secure_pallet, 4)
		var es := ml(_pusher_spot(share, -0.75))
		if ea and (there[0] or not ea.is_walking()):
			if not there[0]:
				there[0] = true
				ea.walk_to([])
			ea.free_walk = true
			var d: Vector3 = (es - pal2.global_position) * Vector3(1, 0, 1)
			pal2.global_position += d.limit_length(2.4 * dt)
			ea.face_towards(_secure_pallet.global_position)
		if share > 0.22 and hound != null and is_instance_valid(hound) and not _busy.get("back", false):
			_busy["back"] = true                                         # it comes in again, and finds the shelves in its way
			dog.maul({"at": ml(Vector3(8.35, 0.0, 15.3)), "to": ml(SECURE_BLOCK), "from": _w((WAY_IN.slice(0, 2) if hound.position.z > 17.5 else []) + CORRIDOR), "speed": 6.4, "snaps": 1, "hit": func():
				p4._play("impact", ml(SECURE_BLOCK + Vector3(0, 0.8, 0.5)), 5.0)
				_bark(ml(Vector3(8.4, 0.9, 14.6)))
				_dust(ml(Vector3(8.4, 1.9, 14.2)), 14)
				var live := VeilPushTask.live
				if live != null and is_instance_valid(live) and not hits.is_empty() and live.share > float(hits[0]) - 0.12:
					hits.pop_front()
					live.shove_back(0.09)
					aisle.shed(_secure_pallet, 7)
				elif live == null:
					_jolt()})
	await VeilPushTask.run(world, {"thing": _secure_pallet, "pose": func(s: float, rock: float): _aisle_pose(s, rock), "feet": func(s: float) -> Vector3: return ml(_pusher_spot(s, 0.8)), "len": 2.5,
		"title": "SHELVES ACROSS THE DOORWAY", "catches": [0.36, 0.72], "look": 1.05, "tick": tick, "keep": true})
	player.set_physics_process(true)
	_aisle_pose(1.0)
	if ea:
		ea.free_walk = false


## A blow from the other side: the shelves jump, and stand.
func _jolt() -> void:
	world._shake(player.camera, 0.3, 0.03)
	var tp := create_tween()
	tp.tween_property(_secure_pallet, "position", SECURE_BLOCK + Vector3(0, 0, -0.06), 0.05)
	tp.tween_property(_secure_pallet, "position", SECURE_BLOCK, 0.25)


func _push_secure(_b: Node) -> void:
	if not _resolved() or Game.has_flag("ch8_entrance_secured") or _busy.get("secure", false):
		return
	_busy["secure"] = true
	its["secure"].prompt_text = ""
	_hold(true)
	hud.set_marker(null, "")
	if hound != null and is_instance_valid(hound):
		dog = VeilSiegeHound.of(world, hound)
	await _shove_aisle()
	Sfx.play("door_close", ml(SECURE_BLOCK), -2.0, 0.55)
	# once more against the shelves from the other side, then it gives up and goes back out into the mist
	var h := hound
	if h and is_instance_valid(h):
		# both step back from the shelves, far enough to see them whole, and look on: it is still at them
		world.npc_walk(helper(), POST_EDDIE, 1.8)
		await _lead(WATCH_SHELVES, ml(SECURE_BLOCK + Vector3(0, 1.2, -0.4)), 2.2)
		VeilSceneGaze.mark(world, "c8_shelves", ml(SECURE_BLOCK + Vector3(0, 1.2, -0.5)))
		if not _busy.get("back", false):
			dog.maul({"at": ml(Vector3(8.35, 0.0, 15.3)), "to": ml(SECURE_BLOCK), "from": _w(CORRIDOR), "speed": 6.4, "hit": func(): p4._play("impact", ml(SECURE_BLOCK + Vector3(0, 0.8, 0.5)), 5.0); _jolt()})
		await get_tree().create_timer(3.4, false).timeout
		if is_instance_valid(h):
			_bark(h.global_position + Vector3.UP)
			dog.leave(_w([Vector3(8.2, 0.0, 16.1), Vector3(8.05, 0.0, 17.5), Vector3(8.0, 0.0, 19.8), FAR_OUT]), 6.2)
			await get_tree().create_timer(1.2, false).timeout
	_leaf(34.0, 1.4)
	if Game.has_flag("ch8_sarah_bitten"):
		await _turn_to(hurt_node().global_position + Vector3(0, 0.6, 0), 0.8)      # and there she lies
	hound = null
	dog = null
	_busy["back"] = false
	_busy["lunge"] = false
	_set_blocker(false)
	var staff: Interactable = p4.its.get("INT_Door_Staff")
	if staff:
		staff.collision_layer = 8
	Game.set_flag("ch8_entrance_secured")
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)         # the frantic music gives way: the entrance holds
	_hold(false)
	_busy["secure"] = false
	_refresh_prompts()
	_guide()


# ------------------------------------------------------------------ scene 7: the injured survivor
func _medical_available() -> String:
	if Game.has_item("painkillers"):
		return "inventory"
	if int(Game.shelter_stock().get("medical", 0)) > 0:
		return "shelter"
	return ""


func _help_sarah(_b: Node) -> void:
	if not Game.has_flag("ch8_entrance_secured") or Game.has_flag("ch8_survivor_helped") or _busy.get("help", false):
		return
	_busy["help"] = true
	its["sarah"].prompt_text = ""
	its["eddie_hurt"].prompt_text = ""
	var src := _medical_available()
	if src != "" and not Game.has_flag("ch8_medical_used"):
		# exactly one dose, whichever way the outcome is reached (the flag is set together with the deduction)
		if src == "inventory":
			Game.remove_item("painkillers")
		else:
			var stock := Game.shelter_stock()
			stock["medical"] = int(stock["medical"]) - 1
			Game.world_state["shelter_stock"] = stock
		medical_used += 1
		Game.set_flag("ch8_medical_used")
		st()["medical_source"] = src
		st()["injured_condition"] = "stable"
		Game.set_flag("ch8_sarah_treated")
		Sfx.play("pickup", hurt_node().global_position + Vector3(0, 0.6, 0), -8.0, 0.8)
		await _talk_group("c8_treated", [hurt_node(), nurse()])
	else:
		st()["injured_condition"] = "serious"           # stays hurt into the next chapters; never dies here
		Game.set_flag("ch8_sarah_untreated")
		await _talk_group("c8_untreated", [nurse(), hurt_node(), marcus])
	Game.set_flag("ch8_survivor_helped")
	_busy["help"] = false
	# a little later everyone has gathered at the front of the store (the screen dips while they move)
	_busy["after"] = true
	_hold(true)
	await hud.fade_to(1.0, 0.6)
	_apply()
	await get_tree().create_timer(0.6, false).timeout
	await hud.fade_to(0.0, 0.8)
	_hold(false)
	_busy["after"] = false
	_refresh_prompts()
	_guide()


func _talk_group(id: String, npcs: Array) -> void:
	var ok: bool = await world.converse([id], npcs)
	if not ok:
		Dialogue.say(id, false, true)
	await Game.clock.frame
	while Dialogue.is_busy() or world.conversing:
		await Game.clock.frame


# ------------------------------------------------------------------ scene 8: the aftermath, completion
func _gather_tick() -> void:
	if not Game.has_flag("ch8_survivor_helped") or Game.has_flag("ch8_aftermath_complete") or _busy.get("after", false) \
			or _busy.get("final", false) or world.conversing:
		return
	var pl: Vector3 = market.to_local(player.global_position)
	if Vector2(pl.x - GATHER_CENTRE.x, pl.z - GATHER_CENTRE.z).length() < 3.0:
		_aftermath()


func _aftermath() -> void:
	_busy["final"] = true
	var speakers := [marcus, eddie, ruth].filter(func(n): return not VeilWho.gone(String(n.name)))
	# what the group says first depends on what the player did for the cashier (rescued / tried and failed / never moved)
	var first := "c8_after_saved" if Game.has_flag("ch8_temp_survivor_saved") else ("c8_after_abandoned" if Game.has_flag("ch8_cashier_abandoned") else "c8_after_lost")
	if not VeilWho.david():
		first = "c8_after_alone_rs"
	if not VeilWho.rs() and not VeilWho.david():
		first = "c8_after_alone"
	var ok: bool = await world.converse([first, "c8_aftermath"], speakers)
	if not ok:
		Dialogue.say(first, false, true)
		while Dialogue.is_busy():
			await Game.clock.frame
		Dialogue.say("c8_aftermath", false, true)
	await Game.clock.frame
	while Dialogue.is_busy() or world.conversing:
		await Game.clock.frame
	Game.set_flag("ch8_aftermath_complete")
	Game.set_flag("shelter_evacuation_concern")
	Game.set_flag("chapter_8_complete")              # Chapter 9 is NOT started here
	st()["completed"] = {"attack": true, "casualty": st().get("casualty", ""), "barricade": st().get("barricade", ""),
		"power": st().get("power", ""), "injured": st().get("injured", ""), "injured_condition": st().get("injured_condition", "")}
	_busy["final"] = false
	_refresh_prompts()
	_guide()
	if p4.rest:
		p4.rest.get_parent().visible = true
		p4.rest.interactable.prompt_text = "[E] Sleep"
	_hold(true)                                      # nobody goes out after this: straight to bed, with nothing to look for
	await hud.chapter_complete(9)
	if p4.rest and not Game.has_flag("ch8_rested"):
		await p4.rest.bedtime()


func _on_rest(_id: String) -> void:
	# the next morning is the supermarket's last day (chapter9.gd); started while the screen is still black
	var r: Dictionary = p4.record_night("ch8_rested")
	Game.set_flag("ch8_rested")
	_start_chapter9(false)
	if p4.flashlight:
		p4.flashlight.set_on(false)
	await get_tree().create_timer(0.6, false).timeout
	await hud.chapter_present(10, "THE SUPERMARKET  -  THE LAST MORNING")
	player.set("controls_enabled", true)
	p4.show_night_report(r)
	p4.rest.interactable.prompt_text = "[E] Sleep"


# ------------------------------------------------------------------ first-person helpers
## The temporary survivor's fate is settled: she died (not rescued) or was pulled free. Everything that waited for "the attack is over" waits for this.
func _resolved() -> bool:
	return Game.has_flag("ch8_temp_survivor_died") or Game.has_flag("ch8_temp_survivor_saved") or Game.has_flag("ch8_nobody_at_the_door")


func _hold(on: bool) -> void:
	player.set("controls_enabled", not on)
	player.velocity = Vector3.ZERO


## Turn the first-person view toward a world point (yaw + pitch eased), control stays held by the caller.
func _turn_to(at: Vector3, seconds: float) -> void:
	var eye: Vector3 = player.camera.global_position
	var v := (at - eye).normalized()
	var yaw1 := atan2(-v.x, -v.z)
	var pitch1 := clampf(asin(clampf(v.y, -1.0, 1.0)), -0.7, 0.5)
	var yaw0: float = player.rotation.y
	var pitch0: float = player.head.rotation.x
	seconds = maxf(seconds, absf(angle_difference(yaw0, yaw1)) / 3.6)        # never a jerk round
	var t := 0.0
	while t < seconds:
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, clampf(t / seconds, 0.0, 1.0))
		player.set_yaw_pitch(lerp_angle(yaw0, yaw1, k), lerpf(pitch0, pitch1, k))
		await Game.clock.frame
	player.set_yaw_pitch(yaw1, pitch1)


func _dust(at: Vector3, amount: int) -> void:
	if amount <= 0:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = amount
	p.lifetime = 1.6
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.6, 0.05, 0.1)
	p.direction = Vector3(0, -1, 0)
	p.spread = 25.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0, -2.2, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.55, 0.52, 0.48, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = m
	p.mesh = q
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(2.5, false).timeout.connect(p.queue_free)


func _bark(at: Vector3) -> void:
	if c6.has_method("_play") and c6._streams.has("bark"):
		c6._play("bark", at, 0.0)


# ------------------------------------------------------------------ per tick
func _process(delta: float) -> void:
	if Game.has_flag("ch9_started"):
		return                                    # the next chapter owns the NPCs and the marker from here on
	if world.door_call.live:
		return                                    # somebody is at the doors
	_guard_tick(delta)
	_tick -= delta
	if _tick > 0.0 or player == null:
		return
	_tick = 0.2
	_attack_tick()
	_gather_tick()
	_guide()
	if hound and is_instance_valid(hound) and not _busy.get("attack", false):
		var g := hound.get_node_or_null("Growl") as AudioStreamPlayer3D
		if g and not g.playing and g.stream:
			g.play()


# ------------------------------------------------------------------ sounds (synthesised)
func _make_sounds() -> void:
	_streams["creak"] = Sfx._make(1.6, _creak_wave)
	_streams["hum"] = Sfx._make(2.6, _hum_wave)
	_streams["spark"] = Sfx._make(0.8, _spark_wave)


## old wood under strain: a slow, irregular groan
func _creak_wave(t: float, i: int) -> float:
	var env := sin(PI * clampf(t / 1.6, 0.0, 1.0))
	var f := 95.0 + 40.0 * sin(t * 3.1) + 15.0 * sin(t * 11.0)
	return (sin(TAU * f * t) * 0.35 + Sfx._noise(i) * 0.12) * env * (0.6 + 0.4 * sin(t * 23.0))


## mains hum rising, then sagging as the power goes
func _hum_wave(t: float, i: int) -> float:
	var env := clampf(t * 3.0, 0.0, 1.0) * clampf((2.6 - t) * 1.5, 0.0, 1.0)
	var sag := 1.0 - clampf((t - 1.6) / 1.0, 0.0, 0.4)
	return (sin(TAU * 60.0 * sag * t) * 0.5 + sin(TAU * 120.0 * sag * t) * 0.25 + Sfx._noise(i) * 0.04) * env


func _spark_wave(t: float, i: int) -> float:
	var crack := exp(-fposmod(t * 9.0, 1.0) * 20.0)
	return Sfx._noise(i) * 0.7 * crack * exp(-t * 2.5)


func _play(id: String, at: Vector3, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[id]
	p.volume_db = db
	p.unit_size = 8.0
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
