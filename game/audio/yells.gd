class_name VeilYells
extends RefCounted
## THE VEIL - people who cry out: each in the voice they talk with (game/audio/yells/<voice>_<fear|pain>_<0|1>.wav, made by game/tools/make_yells.py; who has which voice: npc_voices.gd WHO).
## `Sfx.play("hurt", at)` comes here by itself: whoever stands at that place cries out, the player too. Fear (dragged off, carried away): `cry(body, "fear")`.

const PLAYER := "peddler"          ## the player's own (nobody in the story knows them by it: the cashier talks with it for one scene)
const REST := 0.9                  ## seconds before the same person cries out again
static var _last := {}
static var cried: Array = []       ## tests: [voice, kind]


static func cry_at(at: Vector3, db := 0.0) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var w := tree.get_first_node_in_group("veil_world")
	if w == null:
		return false
	var best := ""
	var d := 2.2
	for k in w.animators:
		var an = w.animators[k]
		if an == null or not is_instance_valid(an) or not (an as Node).is_inside_tree():
			continue
		var b := (an as Node).get_parent() as Node3D
		if b == null or not b.is_visible_in_tree():
			continue
		var gap: float = minf(b.global_position.distance_to(at), (b.global_position + Vector3(0, 1.4, 0)).distance_to(at))
		if gap < d:
			d = gap
			best = String(k)
	var p = w.player
	if p != null and is_instance_valid(p) and minf(p.global_position.distance_to(at), p.camera.global_position.distance_to(at)) < minf(d, 1.2):
		return _play(PLAYER, "pain", at, db)
	return best != "" and _play(VeilNpcVoices.voice_of(best), "pain", at, db, w.faces.get(best) if "faces" in w else null)


## `body`: the person's node (its Animator tells who it is by the world's list; a passer-by has the voice of the many).
static func cry(body: Node3D, kind := "fear", db := 0.0) -> bool:
	if body == null or not body.is_inside_tree():
		return false
	var w := body.get_tree().get_first_node_in_group("veil_world")
	var who := "Passer-by"
	var face = null
	if w != null:
		for k in w.animators:
			var an = w.animators[k]
			if is_instance_valid(an) and an is Node and (an as Node).get_parent() == body:
				who = String(k)
				face = w.faces.get(k) if "faces" in w else null
	return _play(VeilNpcVoices.voice_of(who), kind, body.global_position + Vector3(0, 1.5, 0), db, face)


## The player, in fear.
static func player(kind := "fear", db := 0.0) -> void:
	var w := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("veil_world")
	if w != null and w.player != null and w.player.is_inside_tree():
		_play(PLAYER, kind, w.player.camera.global_position, db)


## Something is after them: whoever walks with the player cries out (the nearest within 9 m).
static func companion() -> void:
	var w := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("veil_world")
	if w == null or w.player == null or w.in_talk():
		return
	var best: Node3D = null
	for k in w.animators:
		var an = w.animators[k]
		var b := (an as Node).get_parent() as Node3D if is_instance_valid(an) and an is Node else null
		if b != null and b.is_visible_in_tree() and b.global_position.distance_to(w.player.global_position) < (9.0 if best == null else best.global_position.distance_to(w.player.global_position)):
			best = b
	if best != null:
		cry(best, "fear", -2.0)


static func _play(voice: String, kind: String, at: Vector3, db: float, face = null) -> bool:
	var now := Time.get_ticks_msec() * 0.001
	if now - float(_last.get(voice, -9.0)) < REST:
		return true                                       # (they are at it already)
	var path := "res://game/audio/yells/%s_%s_%d.wav" % [voice, kind, randi() % 2]
	var tree := Engine.get_main_loop() as SceneTree
	var scene: Node = tree.current_scene if tree.current_scene != null else tree.get_first_node_in_group("veil_world")
	if not ResourceLoader.exists(path) or scene == null:
		return false
	_last[voice] = now
	cried.append([voice, kind])
	VeilNpcVoices.bus()
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.bus = "Voices"
	p.volume_db = clampf(db, -4.0, 3.0) - 3.0
	p.max_db = 0.0
	p.unit_size = 6.0
	p.pitch_scale = randf_range(0.97, 1.03)
	p.attenuation_filter_cutoff_hz = 4500.0
	scene.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	if face != null and is_instance_valid(face) and face.has_method("syllable"):
		face.syllable(1.25)
		if face.has_method("feel"):
			face.feel("hurt" if kind == "pain" else "shocked", 1.4)
	return true
