extends SceneTree
## The minigames on the screen: the breakers and the lever are worked with the mouse (on the plate and on the cabinet), every word fits its plate, everything is inside the picture.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/minigames_test.gd
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	fails += 0 if c else 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func click(pz: Node, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at
		e.global_position = at
		pz._input(e)
	await frames(16)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var U = load("res://game/minigames/mini_ui.gd")
	# ---- the breakers
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var sw: Array = []
	for i in 4:
		var n := Node3D.new()
		root.add_child(n)
		n.position = Vector3(-0.6 + 0.4 * i, 0.3, -2.0)
		sw.append(n)
	var pz = load("res://game/minigames/breaker_puzzle.gd").new()
	root.add_child(pz)
	pz.spots = sw
	var over := [false]
	(func():
		await pz.run()
		over[0] = true).call()
	await frames(5)
	var view := Rect2(Vector2.ZERO, pz._c.size)
	ok("plate_in_the_picture", view.encloses(pz.plate_rect()) and pz.breaker_rect(0).size.x > 100.0, "%s in %s" % [pz.plate_rect(), view])
	var rects: Array = [pz.breaker_rect(0), pz.breaker_rect(1), pz.breaker_rect(2), pz.lever_rect()]
	var apart := true
	for i in 4:
		apart = apart and pz.plate_rect().encloses(rects[i])
		for j in range(i + 1, 4):
			apart = apart and not rects[i].grow(4).intersects(rects[j])
	ok("breakers_apart", apart)
	await click(pz, rects[1].get_center())
	ok("click_turns", pz.pos == [0, 1, 0], str(pz.pos))
	await click(pz, rects[1].get_center(), MOUSE_BUTTON_RIGHT)
	ok("right_click_turns_back", pz.pos == [0, 0, 0], str(pz.pos))
	await click(pz, cam.unproject_position(sw[2].position) + Vector2(8, 5))
	ok("click_on_the_cabinet", pz.pos == [0, 0, 1], str(pz.pos))
	await click(pz, Vector2(20, 20))
	ok("click_beside_does_nothing", pz.pos == [0, 0, 1])
	await click(pz, rects[3].get_center())
	ok("wrong_load_trips", pz.tries == 1 and pz.pos == [0, 0, 0] and not over[0])
	await frames(80)
	for i in [0, 0, 1, 2]:
		await click(pz, rects[i].get_center())
	ok("right_load", pz.lines() == [3, 3, 3], str(pz.pos))
	await click(pz, rects[3].get_center())
	await frames(60)
	ok("lever_holds", over[0])
	pz.free()
	# ---- every word that is asked for, in its place
	var words := ["NOW - THE DOOR!", "NOW - TO THE NEXT COVER!"]
	var titles := ["WIND THE GATE OPEN", "TURN THE HOIST WHEEL", "TURN THE SEAL WHEEL"]
	for f in ["res://game/world/chapter13.gd", "res://game/world/chapter15.gd"]:
		for m in RegEx.create_from_string("\"title\": \"([^\"]+)\"").search_all(FileAccess.get_file_as_string(f)):
			if not titles.has(m.get_string(1)):
				titles.append(m.get_string(1))
	for w in words:
		var r = load("res://game/minigames/timing_ring.gd").new()
		r._word = w
		root.add_child(r)
		r._go()
		await frames(4)
		r._t = 1.4
		await frames(3)
		r._res = -1
		r.free()
	for t in titles:
		var k = load("res://game/minigames/turn_task.gd").new()
		root.add_child(k)
		k._o = {"title": t}
		k._share = 0.4
		k._ring = U.sheet(k, k._draw_ring)
		await frames(3)
		k.free()
	ok("every_word_fits", U.tight.is_empty() and U.words > 100, "%d drawn %s" % [U.words, str(U.tight)])
	var bar: Array = U.meter_bar(260.0)
	root.add_child(bar[0])
	bar[1].size.x = 130.0
	await frames(3)
	ok("bar", bar[1].size.x == 130.0)
	var icon: Control = U.click_icon()
	root.add_child(icon)
	var n0 := [0]
	icon.draw.connect(func(): n0[0] += 1)
	await frames(60)
	ok("click_icon_blinks", n0[0] >= 10 and n0[0] <= 61, "%d times drawn in a second" % n0[0])
	print("RESULT %s" % ("PASS" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
