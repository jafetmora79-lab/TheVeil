extends Node
## THE VEIL - a person's face that lives: they blink, their brows and the corners of the mouth go with what they feel, the mouth opens with their voice. It is their own face, bent; only the eyebrows are painted anew and lie on it
## (living_face.gdshader on a copy of the front of the head; the picture and the marks: game/npc/faces/<slug>, made by game/tools/make_face_maps.py).
## The same calls as the older face controllers: `expression`, `talking`, `blink()`, `auto_blink`; new: `syllable(k)`. Moods: MOODS (brow, inner ends of the brows, lids, mouth, corners).
const DIR := "res://game/npc/faces/"
const MOODS := {
	"neutral": [0.0, 0.0, 0.0, 0.0, 0.0], "scared": [0.9, 0.8, 0.0, 0.28, -0.7], "shocked": [1.2, 0.6, 0.0, 0.95, -0.4], "angry": [-0.7, -1.0, 0.0, 0.0, -0.6], "worried": [0.35, 1.0, 0.08, 0.0, -0.9],
	"hurt": [-0.4, 0.7, 0.55, 0.45, -1.0], "asleep": [0.0, 0.1, 1.0, 0.0, 0.0], "warm": [0.3, 0.1, 0.0, 0.0, 0.8]}
const FAR := 22.0                                 ## metres: further off than that nobody sees it
static var _made := {}
var expression := "neutral"
var talking := false
var auto_blink := true
var now := [0.0, 0.0, 0.0, 0.0, 0.0]              ## where the face is (tests)
var patch: MeshInstance3D
var _mat: ShaderMaterial
var _next := 2.0
var _blink := -1.0
var _mouth := 0.0
var _goal := 0.0
var _shown := []
var _own_t := 0.0
var _voiced := 0.0
var _anim: Node


func setup(model: Node, slug: String) -> bool:
	var src: MeshInstance3D = null
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.skin != null:
			src = m
			break
	if src == null or not FileAccess.file_exists(DIR + slug + ".json") and not ResourceLoader.exists(DIR + slug + ".png"):
		return false
	if not _made.has(slug):
		_made[slug] = _make(src, slug)
	var made: Dictionary = _made[slug]
	if made.is_empty():
		return false
	patch = MeshInstance3D.new()
	patch.name = "LivingFace"
	patch.mesh = made["mesh"]
	patch.skin = src.skin
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visible = false
	src.get_parent().add_child(patch)
	patch.transform = src.transform
	patch.skeleton = src.skeleton
	_mat = (made["mat"] as ShaderMaterial).duplicate() as ShaderMaterial
	patch.material_override = _mat
	_next = randf_range(0.6, 4.5)
	return true


## The triangles at the front of the head, each corner with its place in the picture. Once for each model.
static func _make(src: MeshInstance3D, slug: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(DIR + slug + ".json"))
	if not d is Dictionary:
		return {}
	var mk: Array = d["marks"]
	var a := src.mesh.surface_get_arrays(0)
	if a.is_empty():
		return {}
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var B = a[Mesh.ARRAY_BONES]
	var W = a[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var per: int = B.size() / P.size()
	var side: float = d["front"]
	var size: float = d["size"]
	var uv := PackedVector2Array()
	uv.resize(P.size())
	for i in P.size():
		uv[i] = Vector2((P[i].x - float(d["cx"])) * side / size + 0.5, 1.0 - (P[i].y - float(d["y0"])) / size)
	var box := Rect2(float(mk[4][0]) - 0.2, minf(mk[2][1], mk[3][1]) - 0.09, 0.4, 0.0)
	box.end.y = float(mk[4][1]) + 0.10
	var keep := {}
	var idx := PackedInt32Array()
	for t in range(0, I.size(), 3):
		var tri := Rect2(uv[I[t]], Vector2.ZERO).expand(uv[I[t + 1]]).expand(uv[I[t + 2]])
		if tri.size.x > 0.5 or not box.intersects(tri):
			continue
		var n := (P[I[t + 2]] - P[I[t]]).cross(P[I[t + 1]] - P[I[t]])            # (Godot's front: clockwise)
		var c := (uv[I[t]] + uv[I[t + 1]] + uv[I[t + 2]]) / 3.0
		var by_brow := false                                                       # (some brows stand out of the head: their undersides are skin now, too)
		for i in [2, 3]:
			by_brow = by_brow or (absf(c.x - float(mk[i][0])) < float(mk[i][2]) * 1.4 and absf(c.y - float(mk[i][1])) < float(mk[i][3]) * 2.0)
		if n.z * side < n.length() * (-0.6 if by_brow else 0.12):
			continue
		for k in 3:
			var v := I[t + k]
			if not keep.has(v):
				keep[v] = keep.size()
			idx.append(keep[v])
	if idx.is_empty():
		return {}
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var u2 := PackedVector2Array()
	var z2 := PackedVector2Array()
	var b2 := PackedInt32Array()
	var w2 := PackedFloat32Array()
	var round := {}                                                               # (the corners of one place go out together: no cracks at the edges)
	for v in keep:
		round[P[v].snapped(Vector3.ONE * 0.0002)] = round.get(P[v].snapped(Vector3.ONE * 0.0002), Vector3.ZERO) + N[v]
	for v in keep:
		v2.append(P[v] + (round[P[v].snapped(Vector3.ONE * 0.0002)] as Vector3).normalized() * 0.0006 + Vector3(0, 0, side * 0.0008))
		n2.append(N[v])
		u2.append(uv[v])
		z2.append(Vector2(1.0 - (float(d["top"]) - P[v].z * side) / 0.30 * 253.0 / 255.0, 0.0))
		for k in per:
			b2.append(B[v * per + k])
			w2.append(W[v * per + k])
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_TEX_UV] = u2
	out[Mesh.ARRAY_TEX_UV2] = z2
	out[Mesh.ARRAY_BONES] = b2
	out[Mesh.ARRAY_WEIGHTS] = w2
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://game/npc/living_face.gdshader")
	m.set_shader_parameter("face_map", load(DIR + slug + ".png"))
	for i in 4:
		m.set_shader_parameter(["eye_l", "eye_r", "brow_l", "brow_r"][i], Vector4(mk[i][0], mk[i][1], mk[i][2], mk[i][3]))
	m.set_shader_parameter("mouth", Vector3(mk[4][0], mk[4][1], mk[4][2]))
	m.set_shader_parameter("brow_map", load(DIR + slug + "_brow.png"))
	for i in 2:
		var c: Array = d["brow"][i]
		m.set_shader_parameter(["brow_l_colour", "brow_r_colour"][i], Color(c[0], c[1], c[2]))
	return {"mesh": mesh, "mat": m, "tris": idx.size() / 3}


func blink(_seconds := 0.13) -> void:
	_blink = 0.0


## One sound of the voice: the mouth opens that far and falls shut again.
func syllable(k := 1.0) -> void:
	_goal = clampf(k, 0.0, 1.25)
	_voiced = 0.4


func _process(dt: float) -> void:
	if patch == null or not patch.is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(patch.global_position) > FAR * FAR:
		patch.visible = false
		return
	var goal: Array = MOODS.get(_mood(), MOODS["neutral"])
	var k := 1.0 - exp(-9.0 * dt)
	for i in 5:
		now[i] = lerpf(now[i], goal[i], k)
	# the lids
	if _blink >= 0.0:
		_blink += dt
		if _blink > 0.24:
			_blink = -1.0
	elif auto_blink and goal[2] < 0.9:
		_next -= dt
		if _next <= 0.0:
			_blink = 0.0
			_next = 0.22 if randf() < 0.12 else randf_range(1.6, 3.2) if expression in ["scared", "shocked"] else randf_range(2.4, 6.0)
	var shut := clampf(1.0 - absf(_blink - 0.10) / 0.09, 0.0, 1.0) if _blink >= 0.0 else 0.0
	# the mouth: with the voice; without one (a line nobody voices) by itself
	_voiced = maxf(_voiced - dt, 0.0)
	if talking and _voiced <= 0.0:
		_own_t -= dt
		if _own_t <= 0.0:
			_own_t = randf_range(0.10, 0.19)
			_goal = randf_range(0.25, 0.8)
	_mouth = lerpf(_mouth, _goal, 1.0 - exp(-32.0 * dt))
	_goal = move_toward(_goal, 0.0, dt * 7.0)
	var m := maxf(_mouth, now[3])
	var lid := maxf(shut, now[2])
	patch.visible = true                                 # (at rest, too: the eyebrows are on it)
	var shown := [now[0], now[1], lid, m, now[4]]
	if shown != _shown:
		_shown = shown
		_mat.set_shader_parameter("brow", now[0])
		_mat.set_shader_parameter("inner", now[1])
		_mat.set_shader_parameter("lid", lid)
		_mat.set_shader_parameter("open", m if m > 0.05 else 0.0)
		_mat.set_shader_parameter("corner", now[4])


## What the face shows: what a scene has set, else what the body is going through.
func _mood() -> String:
	if expression != "neutral":
		return expression
	if _anim == null or not is_instance_valid(_anim):
		_anim = get_parent().find_child("Animator", true, false)
		if _anim == null:
			return "neutral"
	if String(_anim.get("downed")) != "":
		return "hurt"
	return "neutral"
