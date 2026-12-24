extends SceneTree
## The voices of the people: every speaker has one, they speak the length of a line, stop with it, and the player's thoughts stay silent.
var fails := 0
func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1
func frames(n: int) -> void:
	for i in n:
		await process_frame
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var game = root.get_node("Game")
	var dlg = root.get_node("Dialogue")
	game.new_game()
	game.flags["intro_seen"] = true
	var V = load("res://game/audio/npc_voices.gd")
	var v = V.new()
	root.add_child(v)
	await frames(2)
	# every speaker of the story: a voice with its sheet, nobody left to the voice for strangers
	var who := {}
	var worst := 0.0
	var empty := []
	for id in dlg.data:
		if not (dlg.data[id] is Dictionary):
			continue
		for l in dlg.data[id].get("lines", []):
			var s := String(l.get("speaker", ""))
			if s == "" or s.begins_with("@"):
				continue
			who[s] = true
			var p: Array = V.plan_of(V.voice_of(s), String(l["text"]))
			if p.is_empty():
				if String(l["text"]).strip_edges().replace(".", "") == "":
					continue                                  # (says nothing: is silent)
				empty.append(l["text"])
			else:
				worst = maxf(worst, float(p[-1][0]) + float(V._book[V.voice_of(s)][p[-1][1]][1]))
	var unknown := who.keys().filter(func(k): return not V.WHO.has(k))
	ok("everybody_has_a_voice", unknown.is_empty() and V.voice_of("") == "", "%d speakers, without: %s" % [who.size(), unknown])
	ok("every_line_is_spoken", empty.is_empty(), str(empty.slice(0, 5)))
	ok("never_too_long", worst < V.LONGEST + 2.4, "%.1f s" % worst)
	var sheets := []
	for s in V.WHO.values() + [V.VOICE_OTHER]:
		var st: AudioStream = load(V.DIR + s + ".ogg")
		var rows: Array = V._book[s]
		if st == null or rows.size() < 30 or absf(st.get_length() - float(rows[-1][0]) - float(rows[-1][1])) > 0.2 or not rows.any(func(r): return r[3] == "?") or not rows.any(func(r): return r[3] == "!"):
			sheets.append(s)
	ok("sheets", sheets.is_empty(), str(sheets))
	var a: Array = V.plan_of("eddie", "Noah was here").map(func(e): return e[1])
	var b: Array = V.plan_of("eddie", "Noah was here").map(func(e): return e[1])
	ok("same_line_same_sound", a == b and a.size() >= 1, str(a))
	# a line: spoken, then cut off with it
	var n0: int = v.said
	dlg.line_started.emit("Eddie", "Did you hear that? It came from the roof, right over there.", 3.0)
	await frames(60)
	ok("speaks", v.said > n0, "%d clauses in a second" % (v.said - n0))
	dlg.line_finished.emit()
	n0 = v.said
	await frames(20)
	ok("stops_with_the_line", v.said == n0 and not v._flat.any(func(p): return p.playing) and not v._near.any(func(p): return p.playing))
	dlg.line_started.emit("", "What was that?", 2.0)
	await frames(30)
	ok("thoughts_are_silent", v.said == n0)
	# paused: they wait
	dlg.line_started.emit("Marcus", "Stay close to me, and do not make a sound.", 3.0)
	await frames(2)
	paused = true
	n0 = v.said
	await frames(30)
	ok("waits_behind_the_menu", v.said == n0)
	paused = false
	await frames(120)
	ok("goes_on_after", v.said > n0)
	v.queue_free()
	# in the world: from the person's own mouth
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	await frames(30)
	var h = w.hud.get_node_or_null("NpcVoices")
	ok("the_game_has_it", h != null)
	var e: Node3D = w.animators["Eddie"].get_parent()
	w.player.global_position = e.global_position + Vector3(1.5, 0, 0)
	await frames(3)
	dlg.line_started.emit("Eddie", "Over here, quickly.", 3.0)
	await frames(12)
	var near = h._near.filter(func(p): return p.playing)
	ok("from_the_mouth", not near.is_empty() and near[0].global_position.distance_to(e.global_position + Vector3(0, 1.55, 0)) < 0.1)
	dlg.line_finished.emit()
	game.settings["voice_volume"] = 0.0
	game.apply_settings()
	ok("can_be_turned_off", AudioServer.is_bus_mute(AudioServer.get_bus_index("Voices")))
	game.settings["voice_volume"] = 0.8
	game.apply_settings()
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(fails)
