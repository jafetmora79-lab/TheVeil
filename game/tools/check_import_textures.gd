extends SceneTree
## THE VEIL - run after --import and before every export: does each imported .glb still have the textures its file asks for?
## (Godot imports in parallel: on a fresh copy a model can be imported before the image files it points to, and then it silently has no texture: white ground, plain walls.)
##   godot --headless --path . --script res://game/tools/check_import_textures.gd            # list; exit code 1 when any is missing
##   ... --script res://game/tools/check_import_textures.gd -- fix                           # also drops their cached imports: run --import again
const SKIP := ["res://.godot", "res://docs", "res://creatures", "res://opening", "res://development-tools"]


func _init() -> void:
	var fix := OS.get_cmdline_user_args().has("fix")
	var files: Array[String] = []
	_walk("res://", files)
	var bad := 0
	for f in files:
		var want := _wanted(f)
		if want.is_empty():
			continue
		var lost := []
		var ps := load(f) as PackedScene
		if ps == null:
			lost = ["(does not load)"]
		else:
			var root := ps.instantiate()
			for n in root.find_children("*", "MeshInstance3D", true, false):
				var mesh := (n as MeshInstance3D).mesh
				for s in (mesh.get_surface_count() if mesh else 0):
					var m := mesh.surface_get_material(s) as BaseMaterial3D
					if m != null and want.has(m.resource_name) and m.albedo_texture == null and not lost.has(m.resource_name):
						lost.append(m.resource_name)
			root.free()
		if not lost.is_empty():
			bad += 1
			print("NO TEXTURE ", f, "  ", lost)
			if fix:
				var c := ConfigFile.new()
				if c.load(f + ".import") == OK:
					var out := String(c.get_value("remap", "path", ""))
					if out.begins_with("res://.godot/imported/"):
						DirAccess.remove_absolute(ProjectSettings.globalize_path(out))
						DirAccess.remove_absolute(ProjectSettings.globalize_path(out.get_basename() + ".md5"))
	print("RESULT %s: %d of %d models without their textures" % ["PASS" if bad == 0 else "FAIL", bad, files.size()])
	quit(0 if bad == 0 else 1)


func _walk(dir: String, out: Array[String]) -> void:
	for d in SKIP:
		if dir.begins_with(d):
			return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb") and FileAccess.file_exists(dir.path_join(f) + ".import"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(d), out)


## names of the materials that have a colour texture in the file itself
func _wanted(path: String) -> Dictionary:
	var fa := FileAccess.open(path, FileAccess.READ)
	fa.seek(12)
	var n := fa.get_32()
	fa.get_32()
	var j = JSON.parse_string(fa.get_buffer(n).get_string_from_utf8())
	var out := {}
	if j is Dictionary:
		for m in j.get("materials", []):
			if m.has("name") and (m.get("pbrMetallicRoughness", {}) as Dictionary).has("baseColorTexture"):
				out[m["name"]] = true
	return out
