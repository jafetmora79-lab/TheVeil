extends Node
class_name VeilSceneStay
## While a scene is talked through, or something is about to come, the player keeps free eyes and feet, but only as far as the scene reaches (owner's note of 2026-12-24: during the radio of Chapter 6 one could walk out by the
## back door and see the thing at the window from outside). `world.stay`, one for the world:
##   stay.room(id, node, rect, doors)   a rectangle in the node's own x / z; `doors` (Interactables) are shut and stay shut meanwhile
##   stay.here(id, r)                   a circle round the place where the player stands now
##   stay.done(id)                      ...is over. Everything ends by itself after LIMIT s: nobody is ever locked in by a scene that broke off
##   await stay.back(id)                for the moment the scene is made for: it waits until the player is inside (they may have been outside already at the beginning)
## The last SOFT metres slow the step down to nothing; there is no wall. Whoever is outside can always walk nearer. Nothing holds anybody who is hunted, in a car, or held by a scene anyway.
## A scene that takes the controls does not need this; one that WAITS for the end of a talk with the player free does (chapter5.gd::_say_wait does it for every line that goes through it).
const SOFT := 0.9
const LIMIT := 150.0
const HINT := "Stay close and listen"

var world: Node
var _areas := {}                  ## id -> {node, rect} or {at, r}; doors, t
var turned_back := 0              ## (tests) how often somebody was stopped at the edge
var _hint_t := 0.0


static func make(w: Node) -> VeilSceneStay:
	var s := VeilSceneStay.new()
	s.name = "SceneStay"
	s.world = w
	w.add_child(s)
	w.player.leash = s.limit
	return s


func room(id: String, node: Node3D, rect: Rect2, doors: Array = []) -> void:
	done(id)
	var a := {"node": node, "rect": rect, "doors": [], "t": LIMIT}
	for d in doors:
		if d == null or not is_instance_valid(d):
			continue
		a["doors"].append([d, d.lock_check])
		if d.is_open:
			d.set_open(false)
			Sfx.play("door_close", (d as Node3D).global_position, -6.0, 0.9)
		d.lock_check = func() -> String:
			_say_hint()
			return "house_stay"
	_areas[id] = a


func here(id: String, r := 5.0) -> void:
	done(id)
	_areas[id] = {"at": world.player.global_position, "r": r, "doors": [], "t": LIMIT}


func done(id: String) -> void:
	if not _areas.has(id):
		return
	for d in _areas[id]["doors"]:
		if is_instance_valid(d[0]):
			d[0].lock_check = d[1]
	_areas.erase(id)
	if _areas.is_empty() and world.hud.hint.text == HINT:
		world.hud.set_hint("")


func has(id: String) -> bool:
	return _areas.has(id)


## How far inside the area a point is, in metres (negative: outside), and the way out from there (world, flat).
func _edge(a: Dictionary, p: Vector3) -> Array:
	if a.has("at"):
		var d: Vector3 = (p - a["at"]) * Vector3(1, 0, 1)
		return [[a["r"] - d.length(), d.normalized()]]
	var n: Node3D = a["node"]
	var l := n.to_local(p)
	var r: Rect2 = a["rect"]
	var b := n.global_basis.orthonormalized()
	return [[l.x - r.position.x, -b.x], [r.end.x - l.x, b.x], [l.z - r.position.y, -b.z], [r.end.y - l.z, b.z]]


func inside(id: String) -> bool:
	return not _areas.has(id) or _edge(_areas[id], world.player.global_position).all(func(e): return e[0] > -0.1)


func back(id: String, longest := 40.0) -> void:
	var t := 0.0
	while not inside(id) and t < longest:
		t += get_process_delta_time()
		_say_hint()
		await Game.clock.frame


## The player's own velocity goes through this (player.gd) before every step.
func limit(p: Vector3, v: Vector3) -> Vector3:
	if _areas.is_empty() or world.in_car or not world.player.controls_enabled or Sfx.struggling:
		return v
	for id in _areas:
		var a: Dictionary = _areas[id]
		if a.has("node") and not is_instance_valid(a["node"]):
			continue
		for e in _edge(a, p):
			var out: Vector3 = e[1]
			var go := v.dot(out)
			if go > 0.0 and e[0] < SOFT:
				v -= out * go * (1.0 - clampf(e[0] / SOFT, 0.0, 1.0))
				if e[0] < 0.25 and go > 0.4:
					turned_back += 1
					_say_hint()
	return v


func _say_hint() -> void:
	if world.hud.hint.text == "" or world.hud.hint.text == HINT:
		world.hud.set_hint(HINT)
		_hint_t = 1.6


func _process(delta: float) -> void:
	for id in _areas.keys():
		_areas[id]["t"] -= delta
		if _areas[id]["t"] <= 0.0:
			push_warning("[stay] %s was never ended" % id)
			done(id)
	if _hint_t > 0.0:
		_hint_t -= delta
		if _hint_t <= 0.0 and world.hud.hint.text == HINT:
			world.hud.set_hint("")
