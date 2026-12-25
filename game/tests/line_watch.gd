extends Node
## Who is there, and who is spoken of: follows a test (or a play-through) and prints everything that does not fit who is with the player.
## Started by the Dialogue autoload when the environment has VEIL_LINES (debug builds only).
##   LINE <flags> speaker | text      every line that is shown
##   POP COMES / GOES  a monster that is there, or is gone, from one frame to the next while the player looks at the place
##   WHO GHOST / FAR / THERE / NAMED / ALL ...  somebody speaks who is not there, speaks from far off, is standing there although gone, is named on the screen although gone, "both of you" with one person ...
const PEOPLE := ["Eddie", "Ruth", "Sarah", "Marcus", "Noah", "Survivor"]
var world: Node
var _t := 0.0
var _told := {}


func _ready() -> void:
	Dialogue.line_started.connect(_line)


func gone(k: String) -> bool:
	return load("res://game/world/who.gd").gone(k)


func _tell(kind: String, what: String) -> void:
	var key := kind + what
	if _told.has(key):
		return
	_told[key] = true
	print("WHO %s %s  [%s]" % [kind, what, Game.current_step().get("id", "")])


func _w() -> Node:
	if world == null or not is_instance_valid(world):
		world = get_tree().root.find_child("World", false, false)
	return world


func _line(sp: String, text: String, _d: float) -> void:
	var w := _w()
	print("LINE %s: %s" % [sp if sp != "" else "You", text])
	if sp in PEOPLE and gone(sp):
		_tell("GHOST", "%s: %s" % [sp, text])
	elif sp in PEOPLE and w != null and w.animators.has(sp) and is_instance_valid(w.animators[sp].root) and w.player != null:
		var r: Node3D = w.animators[sp].root
		if not r.is_visible_in_tree():
			_tell("HIDDEN", "%s: %s" % [sp, text])
		elif r.global_position.distance_to(w.player.global_position) > 22.0:
			_tell("FAR", "%s (%.0f m): %s" % [sp, r.global_position.distance_to(w.player.global_position), text])
	for k in PEOPLE:
		var nm: String = "David" if k == "Survivor" else k
		if gone(k) and nm in text:
			_tell("NAMES", "%s of %s: %s" % [sp, nm, text])


# ------------------------------------------------------------------ monsters that come or go in plain sight
const BEASTS := ["CRT_Skitter", "CRT_Hound", "CRT_Shell", "MON_crab", "MON_hound", "MON_skitter", "MON_grimtalon"]
var _beasts := {}                                  ## instance id -> {n, name, at, seen (last frame), age}
var _cam_was := Transform3D()


func _enter_tree() -> void:
	get_tree().node_added.connect(_added)


func _added(n: Node) -> void:
	if n is Node3D and n.scene_file_path != "" and n.name != "Model" and BEASTS.any(func(b): return b in n.scene_file_path):
		_beasts[n.get_instance_id()] = {"n": n, "name": String(n.name), "at": Vector3.INF, "seen": false, "age": 0}


## The creature a model belongs to (it carries the "mist").
func _carrier(n: Node) -> Node:
	var p := n
	for i in 3:
		if p.has_meta("mist"):
			return p
		p = p.get_parent()
		if p == null:
			break
	return n


## In the picture, nothing solid before it, not lost in the mist, and the picture is not black.
func _in_sight(w: Node, cam: Camera3D, p: Vector3) -> bool:
	if w.hud == null or w.hud.fade.color.a > 0.6:
		return false
	var env: Environment = cam.get_environment() if cam.get_environment() != null else cam.get_world_3d().environment
	if env != null and env.fog_enabled and exp(-env.fog_density * p.distance_to(cam.global_position)) < 0.08:
		return false
	for h in [0.4, 0.9]:
		var q: Vector3 = p + Vector3(0, h, 0)
		if cam.is_position_in_frustum(q):
			var r := PhysicsRayQueryParameters3D.create(cam.global_position, q, 1)
			r.exclude = [w.player.get_rid()]
			var hit := cam.get_world_3d().direct_space_state.intersect_ray(r)
			if hit.is_empty() or (hit["position"] as Vector3).distance_to(q) < 0.25:
				return true
	return false


func _pops(w: Node) -> void:
	var cam := w.get_viewport().get_camera_3d()
	if cam == null:
		return
	var cut := cam.global_position.distance_to(_cam_was.origin) > 1.0 or cam.global_basis.z.angle_to(_cam_was.basis.z) > 0.35      # another shot
	_cam_was = cam.global_transform
	for id in _beasts.keys():
		var b: Dictionary = _beasts[id]
		var n = b["n"]
		var there: bool = is_instance_valid(n) and n.is_inside_tree() and n.is_visible_in_tree()
		var mist: float = float(_carrier(n).get_meta("mist", 0.0)) if there else 0.0        # (coming out of the mist, or going back into it: that is no pop)
		var at: Vector3 = n.global_position if there else b["at"]
		var see: bool = at.is_finite() and _in_sight(w, cam, at)
		if not cut:
			if there and not b.get("there", false) and see and mist < 0.6:
				print("POP COMES %s %.0f m at %s [%s]" % [b["name"], at.distance_to(cam.global_position), at.snapped(Vector3.ONE * 0.1), Game.current_step().get("id", "")])
			elif not there and b.get("there", false) and see and b["seen"] and b.get("mist", 0.0) < 0.6:
				print("POP GOES %s %.0f m at %s [%s]" % [b["name"], at.distance_to(cam.global_position), at.snapped(Vector3.ONE * 0.1), Game.current_step().get("id", "")])
			elif there and b.get("there", false) and see and b["seen"] and at.distance_to(b["at"]) > 1.5:
				print("POP JUMPS %s %.1f m at %s [%s]" % [b["name"], at.distance_to(b["at"]), at.snapped(Vector3.ONE * 0.1), Game.current_step().get("id", "")])
		b["there"] = there
		b["mist"] = mist
		b["seen"] = see
		b["at"] = at
		if not is_instance_valid(n):
			_beasts.erase(id)


func _process(d: float) -> void:
	var w0 := _w()
	if w0 != null and w0.is_node_ready() and w0.player != null:
		_pops(w0)
	_t -= d
	if _t > 0.0:
		return
	_t = 0.4
	var w := _w()
	if w == null or not w.is_node_ready() or w.player == null:
		return
	for k in PEOPLE:
		if not gone(k):
			continue
		var nm: String = "David" if k == "Survivor" else k
		if w.animators.has(k) and is_instance_valid(w.animators[k].root) and (w.animators[k].root as Node3D).is_visible_in_tree() and w.animators[k].root.global_position.distance_to(w.player.global_position) < 45.0:
			_tell("THERE", "%s" % nm)
		for l in w.hud.find_children("*", "Label", true, false):
			if l.is_visible_in_tree() and nm.to_lower() in String(l.text).to_lower() and l != w.hud.get("subtitle_l"):
				_tell("SCREEN", "%s: %s" % [nm, String(l.text).replace("\n", " / ")])
