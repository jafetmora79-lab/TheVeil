extends SceneTree
## Chapter 6, after the radio: David cannot be missed, and the cottage is not safe to go back into (chapter5.gd).
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/david_test.gd [-- porch|street|told|house]
##   porch   he calls from his porch, the player goes to him and brings him along; he has something to say in the shelter
##   street  the player walks off home: he comes running and the talk is in the street; "come along"
##   told    the same, but he is sent home: he walks back in and shuts his door
##   house   back into the cottage: warned at the steps, killed inside; RETRY starts outside it
const FLAGS := ["c5_started", "c5_eddie_talked", "c5_marcus_talked", "c5_talked_both", "c5_supplies_checked", "c5_prepared", "c5_left_store", "c5_street_said", "c5_house_reached", "c5_found_said",
	"c5_got_food", "c5_got_batteries", "c5_got_medical", "c5_supplies_done", "c5_radio_used", "c5_radio_done", "map_acquired", "map_tutorial_done", "map_first_loot", "scav_container_tip", "chapter_card_6"]
var fails := 0
var w: Node
var c5: Node
var g: Node
var jump := 0.0


func ok(n: String, c: bool, extra := "") -> void:
	if not c:
		fails += 1
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", extra])


func _initialize() -> void:
	_run.call_deferred()


func until(cond: Callable, secs: float) -> bool:
	var last: Vector3 = c5.survivor.global_position
	for i in int(secs * 60):
		if cond.call():
			return true
		await physics_frame
		if c5.survivor.visible:
			jump = maxf(jump, c5.survivor.global_position.distance_to(last))
		last = c5.survivor.global_position
	return cond.call()


## The player walks (no keys: straight at the given speed, on the ground).
func walk(to: Vector3, speed := 3.0, stop := Callable()) -> void:
	for i in 60 * 40:
		if not is_instance_valid(w):
			return
		var d: Vector3 = (to - w.player.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.15 or (stop.is_valid() and stop.call()):
			break
		if w.player.controls_enabled:
			w.player.global_position += d.normalized() * minf(speed / 60.0, d.length())
			w.player.rotation.y = lerp_angle(w.player.rotation.y, atan2(-d.x, -d.z), 0.2)
		await physics_frame


func _run() -> void:
	g = root.get_node("Game")
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	root.get_node("Dialogue").auto_confirm = true
	var modes := OS.get_cmdline_user_args()
	if modes.is_empty() or not modes[0] in ["porch", "street", "told", "house"]:
		modes = PackedStringArray(["porch", "street", "told", "house"])
	for m in modes:
		load("res://game/chapters/setups/dev_chapter5.gd").prepare(g)
		for f in FLAGS:
			g.flags[f] = true
		g.world_state["c5"] = {"eddie": "following", "survivor": "house"}
		g.player_state = {"in_vehicle": false, "pos": [15.6, 0.95, -68.0], "yaw": PI}      # in the living room of HOUSE_04
		w = load("res://game/scenes/World.tscn").instantiate()
		root.add_child(w)
		current_scene = w
		for i in 90:
			await physics_frame
		c5 = w.phase4.chapter5
		var d = root.get_node("Dialogue")
		var ch = w.phase4.choice
		jump = 0.0
		var H: Transform3D = c5.house.global_transform
		var S: Transform3D = c5.shouse.global_transform
		ok(m + "_step_out", g.current_step()["id"] == "c5_out" and c5.marker_target != null, "%s, marker %s" % [g.current_step()["id"], w.hud.marker_visible])
		await until(func(): return not c5.world.player_held(), 5.0)
		w.player.global_position = H * Vector3(-1.6, 0.65, 4.6)
		await walk(H * Vector3(-1.6, 0, 1.0))
		w.player.global_position = H * Vector3(-1.6, 0.05, 0.4)
		await walk(H * Vector3(-1.6, 0, -1.6))
		var called := await until(func(): return g.has_flag("c5_david_called"), 25.0)
		ok(m + "_he_calls", called and g.current_step()["id"] == "c5_david" and c5.survivor.visible, g.current_step()["id"])
		if not called:
			w.queue_free(); await process_frame; continue
		await until(func(): return not d.is_busy(), 20.0)
		var at: Vector3 = S.affine_inverse() * c5.survivor.global_position
		ok(m + "_on_the_porch", at.distance_to(c5.PORCH) < 0.6 and c5._david_door().is_open, str(at))
		ok(m + "_marker_on_him", c5.marker_target is Vector3 and (c5.marker_target as Vector3).distance_to(c5.survivor.global_position) < 2.0)
		match m:
			"porch":
				await walk(Vector3(22.0, 0, -62.0))
				await walk(S * Vector3(-0.4, 0, -0.6), 3.0, func(): return c5._busy.get("survivor", false))
				ok("porch_choice", await until(func(): return ch.is_open(), 60.0))
				ch.pick(0)
				ok("porch_comes_along", await until(func(): return g.has_flag("c5_david_met") and c5.survivor_follow.active, 30.0))
			"street", "told":
				await walk(H * Vector3(-1.6, 0, -4.8), 4.3)
				w.player.global_position = H * Vector3(-1.6, 0.05, -8.0)        # (over the fence)
				await walk(H * Vector3(-1.6, 0, -13.0), 4.3)
				ok(m + "_comes_running", await until(func(): return c5._david_running, 3.0))
				walk(H * Vector3(-1.6, 0, -24.0), 2.0)
				ok(m + "_choice", await until(func(): return ch.is_open(), 70.0), "gap %.1f" % c5.survivor.global_position.distance_to(w.player.global_position))
				ok(m + "_near", c5.survivor.global_position.distance_to(w.player.global_position) < 4.5, "%.1f m, at %s" % [c5.survivor.global_position.distance_to(w.player.global_position), c5.survivor.global_position])
				ch.pick(0 if m == "street" else 1)
				ok(m + "_answered", await until(func(): return g.has_flag("c5_david_met"), 30.0) and c5.survivor_follow.active == (m == "street"))
				if m == "told":
					ok("told_goes_home", await until(func(): return not c5._david_door().is_open, 60.0) and (S.affine_inverse() * c5.survivor.global_position).z > 3.6, str(S.affine_inverse() * c5.survivor.global_position))
			"house":
				await walk(H * Vector3(-1.6, 0, 0.9))
				ok("house_warned", await until(func(): return d.is_busy() or c5._near_t > 10.0, 6.0))
				ok("house_not_outside", not c5.house_report.has("taken"))
				w.player.global_position = H * Vector3(-1.6, 0.65, 3.9)
				await walk(H * Vector3(-1.6, 0, 5.2))
				ok("house_taken", await until(func(): return c5.house_report.has("taken"), 3.0))
				ok("house_died", await until(func(): return w.player.health <= 0.0 and w.death != null, 10.0))
				ok("house_in_view", float(c5.house_report.get("deg", 99.0)) < 12.0, "%.1f deg" % float(c5.house_report.get("deg", -1.0)))
				var sv: Array = JSON.parse_string(FileAccess.get_file_as_string("user://veil_save.json"))["player"]["pos"]
				var l: Vector3 = H.affine_inverse() * Vector3(sv[0], sv[1], sv[2])
				ok("house_retry_outside", l.z < 2.0, str(l))
		if m in ["street", "porch"]:
			# home: into the store with both of them
			w.player.global_position = w.market.global_transform * Vector3(1.5, 0.05, 6.0)
			for n in [c5.eddie, c5.survivor]:
				n.global_position = w.market.global_transform * Vector3(0.5 if n == c5.eddie else 2.5, 0.05, 4.6)
			ok(m + "_returned", await until(func(): return g.has_flag("c5_returned"), 20.0) and c5.st()["survivor"] == "shelter")
			g.set_flag("c5_reported")
			await until(func(): return false, 0.6)
			ok(m + "_talk_offered", c5.its["npc_David"].prompt_text.contains("DAVID"), c5.its["npc_David"].prompt_text)
			await until(func(): return not w.in_talk() and not d.is_busy(), 30.0)
			c5._talk_david(null)
			ok(m + "_talks_once", await until(func(): return g.has_flag("said_c5_david_home"), 2.0) and c5._david_line() == "")
		else:
			ok(m + "_smooth", jump < 0.2, "%.2f m in a frame" % jump)
		w.queue_free()
		current_scene = null
		await process_frame
		await process_frame
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
