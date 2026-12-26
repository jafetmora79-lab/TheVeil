extends SceneTree
## Whatever somebody asks for (trips.gd) lies where a person can get at it: in every house of the supply runs, for every one of the things, the drawer or cupboard has room to stand before it and nothing between the eye and its front.
var fails := 0


func ok(n: String, c: bool, d: Variant = "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var game = root.get_node("Game")
	load("res://game/chapters/setups/dev_chapter6.gd").prepare(game)
	game.no_save = true
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	for i in 90: await physics_frame
	var tr = w.trips
	var places := 0
	var none: Array = []
	var bad: Array = []
	var kinds := {}
	for h in tr._houses():
		for who in tr.WANTS.keys() + ["kit"]:
			var item: String = tr.KIT[0] if who == "kit" else tr.WANTS[who][0]
			var c = h._pick_container(item, "%s/exp/request_%d" % [h.house.name, places], h._loot_container.values())
			if c == null:
				none.append([h.house.name, item])
				continue
			places += 1
			var why: String = h.reach(c)
			var m := String(h._containers.filter(func(e): return e["it"] == c)[0]["model"])
			kinds[m] = kinds.get(m, 0) + 1
			if why != "":
				bad.append([h.house.name, m, why])
	ok("a_place_in_every_house", none.is_empty(), none)
	ok("all_within_reach", bad.is_empty() and places > 20, "%d places %s %s" % [places, kinds, bad])
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
