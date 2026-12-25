extends SceneTree
## The living faces (game/npc/living_face.gd): everybody who has a name gets one; the copy of the face lies on the head and shows the same colours there as the model does; blinking, the voice, the moods; nothing is
## drawn while the face is at rest.
var fails := 0
func ok(n: String, c: bool, d := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])
	if not c:
		fails += 1
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var M = load("res://game/npc/meshy_npcs.gd")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(0, 1.6, 2)
	cam.current = true
	var done := {}
	for who in M.MAP:
		var slug: String = M.MAP[who]
		if not M.PLAIN.has(slug) or done.has(slug):
			continue
		done[slug] = true
		var n: Node3D = M.model_for(who)
		root.add_child(n)
		var f = n.get_node("FaceTex")
		ok(slug + "_has_one", f.patch != null and f.patch.skeleton != NodePath("") and f.patch.get_node_or_null(f.patch.skeleton) is Skeleton3D)
		if f.patch == null:
			continue
		var made: Dictionary = f._made[slug]
		var src: MeshInstance3D = null
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if m != f.patch and m.skin != null and src == null:
				src = m
		ok(slug + "_small", made["tris"] > 60 and made["tris"] < 1800, "%d triangles" % made["tris"])
		# what moves (the eyes, the brows, the mouth) lies on the head: under each point of it a triangle that looks forward, at the depth the picture was taken at
		var ar: Array = f.patch.mesh.surface_get_arrays(0)
		var img := Image.load_from_file("res://game/npc/faces/%s.png" % slug)
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/npc/faces/%s.json" % slug))
		var uv: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV]
		var dp: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV2]
		var no: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(uv.size()))
		var hit := 0
		var all := 0
		for m: Array in info["marks"]:
			for gx in range(-2, 3):
				for gy in range(-2, 3):
					var q := Vector2(m[0] + m[2] * gx * 0.4, m[1] + (m[3] if m.size() > 3 else m[2] * 0.5) * gy * 0.4)
					var want := img.get_pixelv(Vector2i(q * 512.0)).a
					all += 1
					for t in range(0, ix.size(), 3):
						var a := uv[ix[t]]
						var b := uv[ix[t + 1]]
						var c := uv[ix[t + 2]]
						if not Geometry2D.point_is_inside_triangle(q, a, b, c):
							continue
						var area := (b - a).cross(c - a)
						if absf(area) < 1e-9:
							continue
						var k1 := (q - a).cross(c - a) / area
						var k2 := (b - a).cross(q - a) / area
						var z := dp[ix[t]].x * (1.0 - k1 - k2) + dp[ix[t + 1]].x * k1 + dp[ix[t + 2]].x * k2
						if absf(z - want) < 0.03 and (no[ix[t]] + no[ix[t + 1]] + no[ix[t + 2]]).z * float(info["front"]) > 0.0:
							hit += 1
							break
		ok(slug + "_lies_on_the_face", hit >= all * 0.95, "%d of %d points" % [hit, all])
		f.auto_blink = false
		for i in 5: await process_frame
		ok(slug + "_rests", f.patch.visible and f._shown[2] == 0.0 and f._shown[3] < 0.05 and f.patch.material_override.get_shader_parameter("brow_map") != null)
		f.blink()
		var most := 0.0
		var seen := false
		for i in 20:
			await process_frame
			seen = seen or f._shown[2] > 0.5
			most = maxf(most, float(f._mat.get_shader_parameter("lid") if f._mat.get_shader_parameter("lid") != null else 0.0))
		ok(slug + "_blinks", seen and most > 0.7 and f._shown[2] == 0.0, "%.2f" % most)
		f.syllable(1.0)
		most = 0.0
		for i in 30:
			await process_frame
			most = maxf(most, f._mouth)
		ok(slug + "_speaks", most > 0.45 and f._mouth < 0.05, "%.2f" % most)
		f.expression = "scared"
		for i in 60: await process_frame
		ok(slug + "_fears", f.patch.visible and f.now[0] > 0.8)
		n.queue_free()
		await process_frame
	ok("all", done.size() >= 11, str(done.keys()))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
