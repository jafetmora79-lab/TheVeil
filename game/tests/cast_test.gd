extends SceneTree
## Nobody is ever played by an old character: every name the code spawns has a new model that loads.
##   godot --headless --path . --script res://game/tests/cast_test.gd
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fails := 0
	var tall := {}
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
		if b:                                                          # hair and collars are open sheets: both sides are drawn, or one sees into the head
			for m in b.find_children("*", "MeshInstance3D", true, false):
				for i in (m as MeshInstance3D).get_surface_override_material_count():
					var mat := (m as MeshInstance3D).get_active_material(i)
					if mat is BaseMaterial3D and (mat as BaseMaterial3D).cull_mode != BaseMaterial3D.CULL_DISABLED and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
						print("TEST both_sides_drawn_%s FAIL %s" % [n, m.name])
						fails += 1
		if b and n in ["Noah", "Marcus"]:
			root.add_child(b)
			tall[n] = _height(b)
		if b:
			b.free()
	var kid: bool = tall["Noah"] > 1.42 and tall["Noah"] < 1.54 and tall["Marcus"] > 1.68
	print("TEST noah_is_a_boy %s %s" % ["PASS" if kid else "FAIL", tall])
	fails += 0 if kid else 1
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)


## Sole to crown as it stands, from the skinned mesh's own vertices in the rest pose.
func _height(b: Node3D) -> float:
	var lo := INF
	var hi := -INF
	for m in b.find_children("*", "MeshInstance3D", true, false):
		var sk := m.get_node(m.skeleton) as Skeleton3D
		var skin: Skin = m.skin
		var arr: Array = m.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var per := bones.size() / v.size()
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var mats: Array = []
		for i in skin.get_bind_count():
			var bi := skin.get_bind_bone(i) if skin.get_bind_name(i) == &"" else sk.find_bone(skin.get_bind_name(i))
			mats.append(sk.global_transform * sk.get_bone_global_rest(bi) * skin.get_bind_pose(i))
		for i in v.size():
			var y := 0.0
			for j in per:
				if w[i * per + j] > 0.0:
					y += w[i * per + j] * (mats[bones[i * per + j]] * v[i]).y
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return hi - lo
