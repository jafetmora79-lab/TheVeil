extends SceneTree
## Nobody is ever played by an old character: every name the code spawns has a new model that loads.
##   godot --headless --path . --script res://game/tests/cast_test.gd
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fails := 0
	var names: Array = VeilMeshyNpcs.MAP.keys() + ["LT_Someone", "LT_Other"]
	var re := RegEx.create_from_string("_spawn_npc[\\w\"]*[,(].*\"([A-Za-z_]+)\"\\)\\s*(#.*)?$")
	for f in DirAccess.get_files_at("res://game/world"):
		if f.ends_with(".gd"):
			for line in FileAccess.get_file_as_string("res://game/world/" + f).split("\n"):
				var m := re.search(line)
				if m and not names.has(m.get_string(1)):
					names.append(m.get_string(1))
	for n in names:
		var b: Node3D = VeilMeshyNpcs.model_for(n)
		var ok: bool = b != null and not VeilMeshyNpcs.stand_ins.has(n)
		print("TEST new_model_%s %s" % [n, "PASS" if ok else "FAIL"])
		fails += 0 if ok else 1
		if b:
			b.free()
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
