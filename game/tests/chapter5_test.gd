extends SceneTree
## THE VEIL - Chapter 5 "The First Search" automated playthrough (headless):
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/chapter5_test.gd
## Starts from the developer entry (game/chapters/setups/dev_chapter5.gd = a finished Chapter 4 state), then plays the
## chapter with the real interaction / pickup / dialogue / save systems. The player WALKS the route (physics,
## collisions) and Eddie's companion follow is checked every frame for jumps and wall crossings.
## The Chapter 4 -> 5 hand-over itself is covered by opening_test.gd (c5_starts_after_ch4).

const DEV := preload("res://game/chapters/setups/dev_chapter5.gd")

var fails := 0
var world: Node
var game: Node
var ps: PackedScene
var c5: Node
var p4: Node
var eddie_max_step := 0.0
var eddie_max_lag := 0.0
var eddie_wall_hits := 0
var _eddie_prev := Vector3.ZERO
var _watch := false


func ok(name: String, cond: bool, detail := "") -> void:
	print("TEST %s %s %s" % [name, "PASS" if cond else "FAIL", detail])
	if not cond:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func wait_until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await process_frame
		_physics_watch()                          # the follow check keeps sampling every frame while waiting
	return cond.call()


## Dialogue-heavy waits run the clock faster (dialogue timers only; nobody is walking).
func wait_talk(cond: Callable, max_seconds := 90.0) -> bool:
	Engine.time_scale = 6.0
	var r := await wait_until(cond, int(max_seconds * 60 / 6.0) + 60)
	Engine.time_scale = 1.0
	return r


func _physics_watch() -> void:
	# called every frame while walking: Eddie must never jump or cross a wall between two frames
	if not _watch or c5 == null:
		return
	var e: Vector3 = c5.eddie.global_position
	var step := e.distance_to(_eddie_prev)
	step /= maxf(Engine.time_scale, 1.0)            # per real 1/60 s, so the 6x dialogue clock is not a "jump"
	if step > 0.2 and eddie_max_step <= 0.2:
		print("  eddie jump %.2f m: %s -> %s (player %s)" % [step, _eddie_prev, e, world.player.global_position])
	eddie_max_step = maxf(eddie_max_step, step)
	if step > 0.02:
		var space: PhysicsDirectSpaceState3D = c5.eddie.get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(_eddie_prev + Vector3(0, 0.5, 0), e + Vector3(0, 0.5, 0), 1)
		var wh := space.intersect_ray(q)
		if wh:
			eddie_wall_hits += 1
			print("  eddie wall crossing at %s (%s) eddie %s -> %s doors_open=%s" % [wh["position"], (wh["collider"] as Node).name,
				_eddie_prev, e, c5._doors_open])
	eddie_max_lag = maxf(eddie_max_lag, e.distance_to(world.player.global_position))
	_eddie_prev = e


func watch_frames(n: int) -> void:
	for i in n:
		await process_frame
		_physics_watch()


## Walk the player (real input + physics) to `target`; returns false if stuck.
## A player waits for a talk or a small scene to let go before walking on (Sarah's six rounds, the map, the supply talks can start by themselves after a load).
func idle(max_s := 40.0) -> void:
	var t := 0.0
	while t < max_s and is_instance_valid(world) and world.player.visible:
		var open := false
		for c in get_nodes_in_group("veil_choice_panel"):
			if c.is_open():
				open = true
		if open or not (world.conversing or not world.player.controls_enabled or paused):
			break
		await process_frame
		t += 1.0 / 60.0


## To a place in the house, round whatever stands there now.
func walk_free(at: Vector3) -> bool:
	var to := Vector3(at.x, world.player.global_position.y, at.z)
	for r in [0.0, 0.4, 0.8]:
		for i in 8:
			var way: Array = world.npc_route(world, world.player.global_position, to + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * r, null, false, true)
			if way.size() > 1:
				return await walk_route(way, world)
	return false


## Walks up to a piece of furniture by a real route through the house (its rooms were re-planned: no fixed spots), opening the doors on the way.
func stand_at(it: Interactable) -> bool:
	for door in c5.its.values():
		if door is Interactable and door.kind == "hinge" and not door.is_open and String(door.state_key).contains("INT_Door") and not String(door.state_key).contains("Front") and not String(door.state_key).contains("Back"):
			door.interact(world.player)
	await watch_frames(50)
	var c := it.focus_point()
	for r in [0.8, 0.95, 0.65, 1.2, 1.4]:
		for i in 12:
			var to: Vector3 = Vector3(c.x, world.player.global_position.y, c.z) + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * r
			var way: Array = world.npc_route(world, world.player.global_position, to, null, false, true)
			if way.size() < 2 and world.player.global_position.distance_to(to) > 0.8:
				continue
			var hit = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3(0, 1.5, 0), c, 1))
			if not hit.is_empty() and (hit["position"] as Vector3).distance_to(c) > 0.45:
				continue
			if await walk_route(way, world) and await look(it):
				return true
	return false


func walk_to(target: Vector3, timeout := 30.0) -> bool:
	await idle()
	var player = world.player
	var t := 0.0
	var last: Vector3 = player.global_position
	var still := 0.0
	var way: Array = []
	var detours := 0
	Input.action_press("move_forward")
	while t < timeout:
		while not way.is_empty() and ((way[0] - player.global_position) * Vector3(1, 0, 1)).length() < 0.35:
			way.pop_front()
		var d: Vector3 = ((target if way.is_empty() else way[0]) - player.global_position) * Vector3(1, 0, 1)
		if way.is_empty() and d.length() < 0.5:
			break
		player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
		await process_frame
		_physics_watch()
		t += 1.0 / 60.0
		if player.global_position.distance_to(last) < 0.01:
			still += 1.0 / 60.0
			if still > 0.5 and detours < 5 and still < 0.6:
				detours += 1
				load("res://game/tests/walk_aid.gd").open_door(world)
				way = load("res://game/tests/walk_aid.gd").round_it(world, target)
			if still > 4.0:                 # (somebody in the way is passed after 1.5 s)
				break
		else:
			still = 0.0
		last = player.global_position
	Input.action_release("move_forward")
	await watch_frames(6)
	var left: float = ((target - player.global_position) * Vector3(1, 0, 1)).length()
	if left > 0.8:
		print("  walk stuck at %s (target %s, %.1f m left)" % [player.global_position, target, left])
	return left <= 0.8


func walk_route(pts: Array, frame: Node3D) -> bool:
	for p in pts:
		if not await walk_to(frame.global_transform * (p as Vector3)):
			return false
	return true


func aim(it: Node3D, dirs: Array, frame: Node3D, dist := 1.2) -> bool:
	await idle()
	var player = world.player
	var c: Vector3 = it.global_position
	for cs in it.get_children():
		if cs is CollisionShape3D:
			c = (cs as CollisionShape3D).global_position
	for d in dirs:
		var dir: Vector3 = (frame.global_transform.basis * (d as Vector3)) * Vector3(1, 0, 1)
		if dir.length() < 0.01:
			continue
		var feet := c + dir.normalized() * dist
		var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(feet.x, c.y + 0.3, feet.z), Vector3(feet.x, c.y - 3.0, feet.z), 1))
		player.global_position = Vector3(feet.x, ((hit["position"] as Vector3).y if hit else c.y - 1.0) + 0.06, feet.z)
		player.velocity = Vector3.ZERO
		await frames(3)
		var eye: Vector3 = player.camera.global_position
		var v := (c - eye).normalized()
		player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.y, -1.0, 1.0)))
		await frames(4)
		if player._focus == it:
			return true
	return false


## From where the player already stands (no teleport), look at the interactable's nearest face (where a player
## aims); true if the real ray finds it.
func look(it: Node3D) -> bool:
	await idle()
	var player = world.player
	await frames(2)
	var eye: Vector3 = player.camera.global_position
	var c: Vector3 = it.global_position
	for cs in it.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
			var csn := cs as CollisionShape3D
			var half: Vector3 = (csn.shape as BoxShape3D).size * 0.5 * 0.85
			var le := csn.global_transform.affine_inverse() * eye
			c = csn.global_transform * Vector3(clampf(le.x, -half.x, half.x), clampf(le.y, -half.y, half.y), clampf(le.z, -half.z, half.z))
	var v := (c - eye).normalized()
	player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.y, -1.0, 1.0)))
	await watch_frames(5)
	if player._focus != it and it is Interactable:
		# from a slight angle the nearest face can be the neighbouring door's edge: aim at the box centre instead
		v = ((it as Interactable).focus_point() - eye).normalized()
		player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.y, -1.0, 1.0)))
		await watch_frames(5)
	return player._focus == it


## Aim deliberately OFF the item (by `off` metres sideways) - the aim assist must still select it.
func look_near(it: Interactable, off: float) -> bool:
	var player = world.player
	await frames(2)
	var eye: Vector3 = player.camera.global_position
	var c: Vector3 = it.focus_point()
	var v := (c - eye).normalized()
	var side := v.cross(Vector3.UP).normalized()
	v = (c + side * off - eye).normalized()
	player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.y, -1.0, 1.0)))
	await watch_frames(5)
	return player._focus == it


## The loot sits inside its container: within the container piece's footprint and below its top.
func _inside(item: Interactable, container: Interactable) -> bool:
	var piece := container.get_parent().get_parent() as Node3D
	var a: AABB = Interactable.aabb_of(piece).grow(0.02)
	var p := piece.to_local(item.target.global_position + Vector3(0, 0.03, 0))
	if container.kind == "slide":
		p = piece.to_local(item.target.global_position + Vector3(0, 0.03, 0))
	return a.has_point(p)


func walk_world(pts: Array) -> bool:
	for p in pts:
		if not await walk_to(p as Vector3):
			return false
	return true


func reload() -> void:
	world.save()
	world.free()
	game.load_game()
	game.load_requested = true
	world = ps.instantiate()
	root.add_child(world)
	await frames(40)
	c5 = world.phase4.chapter5 if world.phase4 else null
	p4 = world.phase4


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child(load("res://game/tests/choice_hand.gd").new())
	game = root.get_node("Game")
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	ps = load("res://game/scenes/World.tscn")
	root.get_node("Dialogue").auto_confirm = true     # the "player" confirms each conversation line
	DEV.prepare(game)
	world = ps.instantiate()
	root.add_child(world)
	await frames(60)
	p4 = world.phase4
	c5 = p4.chapter5 if p4 else null
	var mk: Node3D = world.market
	var X := Vector3(1, 0, 0)
	var Z := Vector3(0, 0, 1)
	ok("c5_entry", c5 != null and game.has_flag("c5_started") and game.current_step().get("id", "") == "c5_talk",
		game.current_step().get("id", ""))
	ok("c5_no_colossus", world.get_node_or_null("Colossus") == null and not world.find_children("*Colossus*", "", true, false).any(func(n): return n.is_visible_in_tree() if n is Node3D else false))
	ok("c5_npcs_present", c5.eddie.visible and c5.marcus.visible and c5.eddie.get_parent() == mk)
	var inv0: Array = game.inventory.duplicate()
	var spares0: int = p4.flashlight.spares if p4.flashlight else -1
	# ---- scene 1: talk to both
	ok("c5_cant_leave_yet", c5.its["exit"].prompt_text.begins_with("NOT YET"), c5.its["exit"].prompt_text)
	ok("c5_eddie_reach", await aim(c5.its["npc_Eddie"], [Z, -Z, X, -X], mk, 1.4))
	c5.its["npc_Eddie"].interact(world.player)
	await frames(30)
	var c5cam := root.get_viewport().get_camera_3d()
	ok("c5_talk_camera_zoom", c5cam != null and c5cam.name == "TalkCam" and not world.player.controls_enabled
		and c5cam.global_position.distance_to(world.player.camera.global_position) < 0.03
		and absf(1.0 - c5cam.fov / world.player.camera.fov - 0.1) < 0.025, c5cam.name if c5cam else "-")
	ok("c5_eddie_talk", await wait_talk(func(): return game.has_flag("c5_eddie_talked")))
	ok("c5_talk_camera_released", await wait_until(func(): return root.get_viewport().get_camera_3d() == world.player.camera and world.player.controls_enabled, 60 * 20))
	ok("c5_marcus_reach", await aim(c5.its["npc_Marcus"], [Z, -Z, X, -X], mk, 1.4))
	c5.its["npc_Marcus"].interact(world.player)
	ok("c5_marcus_talk", await wait_talk(func(): return game.has_flag("c5_marcus_talked")))
	ok("c5_objective_prepare", game.has_flag("c5_talked_both") and game.current_step().get("id", "") == "c5_prepare",
		game.current_step().get("id", ""))
	ok("c5_hud_objective", world.hud.step_l.text == "Prepare for the search" or await wait_until(func(): return world.hud.step_l.text == "Prepare for the search", 90),
		world.hud.step_l.text)
	# ---- scene 2: prepare
	# (the supplies are checked at the shelter's supply crate now, its own page; the step itself is tested here)
	c5.its["stash"].interact(world.player)
	await frames(5)
	ok("c5_inventory_shown", game.has_flag("c5_supplies_checked") and world.hud.inv_panel.visible)
	ok("c5_no_duplicate_gear", game.inventory == inv0, str(game.inventory))
	ok("c5_inventory_holds_input", not world.player.controls_enabled)
	world.hud.toggle_inventory()                   # the player closes the screen (Tab / CLOSE)
	await frames(3)
	ok("c5_exit_on_doors", mk.to_local(c5.its["exit"].global_position).z < 1.0, str(mk.to_local(c5.its["exit"].global_position)))
	ok("c5_eddie_clear_of_counter", c5.EDDIE_SHELTER.z < 4.5 and c5.stash_gap != INF and absf(c5.stash_gap) < 0.3, "gap %.3f" % c5.stash_gap)
	ok("c5_exit_reach", await aim(c5.its["exit"], [Z, -Z], mk, 1.2) or world.player._focus != null and (world.player._focus is Interactable), "%s ctl %s" % [world.player._focus, world.player.controls_enabled])   # (one door, one page: the trip planner or the door itself has the story step first)
	c5.its["exit"].interact(world.player)
	ok("c5_exit_confirm", await wait_until(func(): return p4.choice.is_open(), 60))
	p4.choice.pick(0)
	ok("c5_prepared", await wait_talk(func(): return game.has_flag("c5_prepared"), 40.0)
		and c5.st()["eddie"] == "following" and c5.eddie_follow.active)
	ok("c5_doors_open", c5._doors_open)
	await reload()
	ok("c5_door_sensor_off_after_load", world._doors_powered == false)
	ok("c5_load_following", c5 != null and c5.eddie_follow.active and c5.eddie.get_parent() == world
		and c5.eddie.global_position.distance_to(world.player.global_position) < 4.0
		and world.find_children("Eddie", "", true, false).size() == 1)
	# ---- scene 3: the street (player walks, Eddie follows) - route measured with a collision map:
	# out of the front doors, west along the store front, south down the x = 11.5 m lane, through the gap in the
	# back-yard fence row (z = -58) to the cottage's front path. No teleports from here until the report.
	mk = world.market
	_eddie_prev = c5.eddie.global_position
	_watch = true
	var out_store := [Vector3(1.5, 0.2, 4.4), Vector3(1.5, 0.2, 1.8), Vector3(0.3, 0.2, 1.0), Vector3(0.3, 0.2, -3.5)]
	var walked := await walk_route(out_store, mk)
	await watch_frames(20)
	ok("c5_leave_then_house", game.has_flag("c5_left_store") and game.current_step().get("id", "") == "c5_reach", game.current_step().get("id", ""))
	ok("c5_marker_house", c5.marker_target is Vector3 and (c5.marker_target as Vector3).distance_to(c5.hl(Vector3(-1.6, 1.6, 3.0))) < 0.1
		and world.hud.marker_visible)
	walked = walked and await walk_world([Vector3(11.5, 0.2, -23.5), Vector3(11.5, 0.2, -60.5), Vector3(15.6, 0.2, -62.5),
		Vector3(15.6, 0.2, -66.6)])
	ok("c5_house_reachable_walk", walked, str(world.player.global_position))
	ok("c5_left_store_objective", game.has_flag("c5_left_store"))
	ok("c5_doors_shut_behind", not c5._doors_open)
	ok("c5_street_line", game.has_flag("c5_street_said"))
	ok("c5_eddie_kept_up", await wait_until(func(): return c5.eddie.global_position.distance_to(world.player.global_position) < 4.5, 60 * 20),
		"lag %.1f m" % c5.eddie.global_position.distance_to(world.player.global_position))
	# ---- scene 4: the house (walked room to room; doors opened through the real ray)
	var h: Node3D = c5.house
	var fd: Interactable = c5.its["c5/HOUSE_04/INT_Door_Front"]
	ok("c5_front_door_reach", await look(fd))
	fd.interact(world.player)
	await watch_frames(40)
	ok("c5_enter_house", await walk_route([Vector3(-1.6, 0.8, 2.6), Vector3(-1.6, 0.8, 4.6)], h) and game.has_flag("c5_house_reached"))
	var fr: Interactable = c5.scav.parts.get("RES_Fridge_Retro/INT_ApplianceDoor_Fridge")
	if fr:
		# hinge on the leaf's left edge, leaf along +x, front +z: opening must swing the free edge forward
		var swung: Vector3 = Basis(fr.hinge_axis, deg_to_rad(fr.open_deg)) * Vector3(1, 0, 0)
		ok("c5_fridge_opens_forward", swung.z > 0.5, "open_deg %.0f" % fr.open_deg)
	for k in ["food", "batteries", "medical"]:
		var item: Interactable = c5.its["item_" + k]
		ok("c5_item_in_closed_container_" + k, item.collision_layer == 0 and not item.taken)
	for k in ["food", "medical", "batteries"]:
		var sk: Interactable = c5.scav._loot_container[k]
		var reached := await stand_at(sk)
		var item: Interactable = c5.its["item_" + k]
		ok("c5_container_reach_" + k, reached and await look(sk), "%s %s focus %s" % [h.to_local(world.player.global_position), sk.get_parent().name,
			(world.player._focus as Node).get_parent().name if world.player._focus else "-"])
		ok("c5_cant_take_through_closed_" + k, item.collision_layer == 0)
		sk.interact(world.player)
		await watch_frames(30)
		ok("c5_container_open_" + k, sk.is_open)
		ok("c5_item_inside_" + k, _inside(item, sk), str(item.target.global_position))
		ok("c5_marker_container_" + k, c5.marker_target is Vector3)
		ok("c5_item_assist_" + k, await look_near(item, 0.09), "focus %s" % world.player._focus)
		ok("c5_item_reach_" + k, await look(item))
		var geo: Array = item.target.find_children("*", "GeometryInstance3D", true, false)
		ok("c5_item_highlight_" + k, geo.size() > 0 and (geo[0] as GeometryInstance3D).material_overlay != null)
		ok("c5_item_prompt_" + k, world.player._prompt.contains("TAKE " + String(game.item_info(item.item_id)["name"]).to_upper()), world.player._prompt)
		item.interact(world.player)
		await watch_frames(10)
		if k == "food":
			ok("c5_eddie_follows_inside", await wait_until(func(): return c5._in_house(c5.eddie.global_position), 60 * 20),
				"eddie %s" % h.to_local(c5.eddie.global_position))
	ok("c5_food_in_inventory", game.has_item("canned_food"))
	# the inventory screen: grid shows every carried item, real quantities, weight, and holds the world's input
	world.hud.toggle_inventory()
	await frames(5)
	var inv: VeilInventoryPanel = world.hud.inv_panel
	var occupied := 0
	for b in inv._slots:
		if not (b as Button).disabled:
			occupied += 1
	var usable_n: int = game.inventory.filter(func(id): return VeilInventoryPanel.usable(id)).size()
	ok("inv_grid", inv.visible and occupied == usable_n and usable_n > 0 and not world.player.controls_enabled, "%d slots for %d usable items" % [occupied, usable_n])
	# (painkillers at full health show no button on purpose: the shelter's no-waste healing rule)
	ok("inv_only_usable", inv._ids.all(func(id): return not inv.actions_for(id).is_empty() or id == "batteries" or game.item_info(id).get("category", "") == "medical")
		and not inv._ids.has("groceries") and not inv._ids.has("horror_game"), str(inv._ids))
	ok("inv_square", inv.get_child(1).get_child(0).size.x > 200.0,
		str(inv.get_child(1).get_child(0).size))
	inv.select(0)
	inv.inspect()
	await frames(30)
	var yaw0: float = inv._insp_pivot.rotation.y if inv._insp_pivot else 0.0
	await frames(30)
	ok("inv_inspect_turns", inv.is_inspecting() and inv._insp_pivot != null and absf(inv._insp_pivot.rotation.y - yaw0) > 0.05)
	inv.close_inspect()
	ok("inv_battery_qty", VeilInventoryPanel.quantity("batteries") == p4.flashlight.spares)
	ok("inv_weight", inv._weight.text.contains("%.1f /" % VeilInventoryPanel.carried_weight()), inv._weight.text)
	inv.select(inv._ids.find("flashlight"))           # the panel's own list (usable items only), not the raw inventory
	ok("inv_details", inv._name.text == "FLASHLIGHT" and inv._actions.get_child_count() >= 1, inv._name.text)
	world.hud.toggle_inventory()
	await frames(5)
	ok("inv_closes", not inv.visible and world.player.controls_enabled)
	# quick slots: flashlight in slot 1, key 1 switches it (the existing flashlight action); saved in world_state
	VeilQuickSlots.assign(0, "flashlight")
	var was_on: bool = p4.flashlight.on
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_1
	ev.pressed = true
	root.push_input(ev)
	await frames(3)
	ok("quickslot_use", p4.flashlight.on != was_on and game.world_state.get("quickslots", [])[0] == "flashlight")
	p4.flashlight.set_on(was_on)
	_eddie_prev = c5.eddie.global_position          # the inventory frames above were not watched
	ok("c5_medical_in_inventory", game.has_item("painkillers"))
	ok("c5_batteries_real", game.has_item("batteries") and p4.flashlight.spares == spares0 + 2, "spares %d -> %d" % [spares0, p4.flashlight.spares])
	ok("c5_supplies_done", game.has_flag("c5_supplies_done") and game.current_step().get("id", "") == "c5_radio")
	ok("c5_found_line", game.has_flag("c5_found_said"))
	# ---- scene 5: the radio (from the bedroom back to the living-room side of the dining table)
	ok("c5_walk_to_radio", await stand_at(c5.its["radio"]))
	_watch = false
	await reload()
	ok("c5_load_no_dupes", game.inventory.count("canned_food") == 1 and p4.flashlight.spares == spares0 + 2
		and c5.its["item_food"].taken and not c5.its["item_food"].target.visible and c5.eddie_follow.active)
	_eddie_prev = c5.eddie.global_position
	_watch = true
	h = c5.house
	var rit: Interactable = c5.its["radio"]
	ok("c5_radio_static", c5._static.playing)
	ok("c5_radio_reach", await look(rit))
	ok("c5_radio_prompt", world.player._prompt.contains("INVESTIGATE RADIO"), world.player._prompt)
	ok("c5_marker_radio", c5.marker_target == c5.radio)
	rit.interact(world.player)
	await frames(30)
	ok("c5_radio_lit_while_playing", c5.radio.on and c5.radio._m_led.emission_energy_multiplier > 1.0)
	ok("c5_radio_done", await wait_talk(func(): return game.has_flag("c5_radio_done"), 120.0) and not c5._static.playing and not c5.radio.on)
	rit.interact(world.player)
	await frames(5)
	ok("c5_radio_once", c5.radio_runs == 1 and rit.prompt_text == "")
	_watch = false
	await reload()
	ok("c5_radio_persists", game.has_flag("c5_radio_done") and not c5._static.playing and c5.its["radio"].prompt_text == "")
	# ---- scene 6: survivor (choice A in the main run; B and C are checked from the same save below)
	var snap := {"flags": game.flags.duplicate(true), "ws": game.world_state.duplicate(true), "inv": game.inventory.duplicate(),
		"ps": game.player_state.duplicate(true)}
	_eddie_prev = c5.eddie.global_position
	_watch = true
	h = c5.house
	ok("c5_leave_house", await walk_free(h.to_global(Vector3(-1.6, 0.8, 4.4))) and await walk_route([Vector3(-1.6, 0.8, 2.4), Vector3(-1.6, 0.4, 1.0)], h))
	ok("c5_survivor_cues", c5._surv_sound.playing and c5._surv_lamp.light_energy > 0.0)
	ok("c5_walk_to_neighbour", await walk_world([Vector3(15.6, 0.2, -62.5), Vector3(22.0, 0.2, -62.0), Vector3(30.9, 0.2, -64.6)]))
	for i in 60 * 12:                                              # (once what is said about the house has been said)
		if game.has_flag("c5_david_called"):
			break
		await physics_frame
	ok("c5_david_called", game.has_flag("c5_david_called"))
	ok("c5_survivor_choice_offered", await wait_talk(func(): return p4.choice.is_open(), 40.0))
	ok("c5_survivor_visible", c5.survivor.visible)
	var sp2: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var bh := sp2.intersect_ray(PhysicsRayQueryParameters3D.create(c5.shouse.global_transform * Vector3(-0.3, 1.5, 1.0),
		c5.shouse.global_transform * Vector3(-0.3, 1.5, 6.0), 1))
	ok("c5_survivor_house_enterable", bh.is_empty() and c5.its["c5/HOUSE_05/INT_Door_Front"].collision_layer == 8,
		str((bh["collider"] as Node).name) if bh else "clear")
	# no basement any more: the foyer floor under the flight is solid
	var sh := sp2.intersect_ray(PhysicsRayQueryParameters3D.create(c5.shouse.global_transform * Vector3(0.56, 1.2, 8.8),
		c5.shouse.global_transform * Vector3(0.56, -0.5, 8.8), 1))
	ok("c5_survivor_foyer_floor_solid", not sh.is_empty() and (sh["position"] as Vector3).y > (c5.shouse.global_transform * Vector3(0, 0.4, 0)).y,
		str(sh.get("position", "nothing")))
	p4.choice.pick(0)
	ok("c5_survivor_helped", await wait_talk(func(): return game.has_flag("c5_survivor_helped") and c5.survivor_follow.active, 30.0))
	# ---- scene 7: back to the supermarket (out through the neighbour's front path gap at x 29-32)
	mk = world.market
	ok("c5_walk_back", await walk_world([Vector3(30.6, 0.2, -61.5), Vector3(30.6, 0.2, -50.0), Vector3(11.5, 0.2, -50.0),
		Vector3(11.5, 0.2, -23.5), Vector3(32.7, 0.2, -23.5)]) and await walk_route([Vector3(0.3, 0.2, -2.5), Vector3(0.3, 0.2, 1.2),
		Vector3(1.5, 0.2, 1.8), Vector3(1.5, 0.2, 4.6), Vector3(-0.5, 0.2, 6.2)], mk), str(mk.to_local(world.player.global_position)))
	ok("c5_return_line", game.has_flag("c5_return_said"))
	ok("c5_returned", await wait_until(func(): return game.has_flag("c5_returned"), 60 * 20),
		"eddie local %s" % mk.to_local(c5.eddie.global_position))
	_watch = false
	ok("c5_eddie_no_teleport", eddie_max_step < 0.2, "max step %.3f m/frame" % eddie_max_step)
	ok("c5_eddie_no_wall_crossing", eddie_wall_hits == 0, "%d crossings" % eddie_wall_hits)
	ok("c5_eddie_lag_reasonable", eddie_max_lag < 14.0, "max %.1f m" % eddie_max_lag)
	ok("c5_eddie_inside", mk.to_local(c5.eddie.global_position).z > 1.0 and c5.eddie.get_parent() == mk)
	ok("c5_survivor_inside", c5.st()["survivor"] == "shelter" and c5.survivor.get_parent() == mk)
	await frames(100)
	ok("c5_doors_closed_home", not c5._doors_open)
	# ---- scene 8: report
	ok("c5_report_prompt", c5.its["npc_Marcus"].prompt_text.ends_with("TALK TO MARCUS"), c5.its["npc_Marcus"].prompt_text)
	ok("c5_marcus_reach_back", await aim(c5.its["npc_Marcus"], [Z, -Z, X, -X], mk, 1.4))
	c5.its["npc_Marcus"].interact(world.player)
	ok("c5_reported", await wait_talk(func(): return game.has_flag("c5_reported") and game.has_flag("c5_complete"), 90.0))
	ok("c5_complete_card", world.hud.chapter_l.text == game.chapter_label(6, true) and world.hud.chapter_l.text.begins_with("CHAPTER 6 COMPLETE"), world.hud.chapter_l.text)
	await frames(3)
	ok("c5_marker_cleared", c5.marker_target == null and not world.hud.marker_visible)
	ok("c5_no_chapter6", not game.has_flag("ch6_started") and game.current_step().get("id", "") == "c5_complete")
	ok("c5_sleep_available", p4.rest.interactable.prompt_text == "[E] Sleep")
	await reload()
	ok("c5_load_complete", game.has_flag("c5_complete") and c5.eddie.get_parent() == world.market
		and c5.survivor.visible and c5.st()["survivor"] == "shelter" and world.phase4.rest.interactable.prompt_text == "[E] Sleep"
		and game.has_item("painkillers") and world.find_children("Eddie", "", true, false).size() == 1)
	# the survival rule: enough food and water for everyone tonight (deposited supplies)
	game.world_state["shelter_stock"] = {"food": 12, "water": 12, "medical": int(game.shelter_stock().get("medical", 0)), "batteries": 0}
	p4.rest.interactable.interact(world.player)
	ok("c5_rest_confirm", await wait_until(func(): return p4.choice.is_open(), 60))
	p4.choice.pick(0)
	ok("c5_rest", await wait_until(func(): return game.has_flag("c5_rested"), 60 * 8)
		and not game.has_flag("c6_started") and await wait_until(func(): return world.player.controls_enabled, 60 * 20))
	# ---- survivor choices B and C persist (from the snapshot taken before the encounter)
	for pick in [[1, "c5_survivor_informed"], [2, "c5_survivor_left"]]:
		world.free()
		game.flags = snap["flags"].duplicate(true)
		game.world_state = snap["ws"].duplicate(true)
		game.inventory = snap["inv"].duplicate()
		game.player_state = snap["ps"].duplicate(true)
		game.save_game()
		game.load_game()
		game.load_requested = true
		world = ps.instantiate()
		root.add_child(world)
		await frames(40)
		c5 = world.phase4.chapter5
		await walk_route([Vector3(-2.0, 0.8, 7.4), Vector3(-2.0, 0.8, 6.0), Vector3(-1.6, 0.8, 4.6), Vector3(-1.6, 0.8, 2.4),
			Vector3(-1.6, 0.4, 1.0)], c5.house)
		await walk_world([Vector3(15.6, 0.2, -62.5), Vector3(22.0, 0.2, -62.0), Vector3(30.9, 0.2, -64.6)])
		var offered := await wait_talk(func(): return world.phase4.choice.is_open(), 40.0)
		world.phase4.choice.pick(pick[0])
		var set := await wait_talk(func(): return game.has_flag(pick[1]), 20.0)
		await reload()
		ok("c5_choice_persists_" + pick[1].trim_prefix("c5_survivor_"), offered and set and game.has_flag(pick[1])
			and not game.has_flag("c5_survivor_helped") and c5.st()["survivor"] == "house" and not c5.survivor_follow.active)
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
