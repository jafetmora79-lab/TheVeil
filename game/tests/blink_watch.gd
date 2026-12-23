extends Node
## A test aid (never in the game): added under the world, it reports every person who is on screen and moves further in one physics tick than anyone can run - a "blink".
## game/tests/no_blink_test.gd plays scenes with it.
const STEP := 0.55                  ## metres in one tick (a run is 0.09; tests speed the clock up six times)
var world: Node
var blinks: Array = []              ## {"who", "from", "to", "seen", "flag", "t"}
var _at := {}
var _last_flag := ""
var _n := 0


func _ready() -> void:
	world = get_parent()
	process_physics_priority = 1000
	get_node("/root/Game").flag_set.connect(func(f): _last_flag = str(f))


func _covered() -> bool:
	var h = world.get("hud")
	if h == null:
		return false
	var r = h.get("fade")
	return r is ColorRect and r.is_visible_in_tree() and r.color.a * r.modulate.a > 0.9


func _physics_process(_d: float) -> void:
	_n += 1
	var dark := _covered()
	var cam := get_viewport().get_camera_3d()
	for k in world.animators:
		var a = world.animators[k]
		var r: Node3D = a.root if is_instance_valid(a) else null
		if r == null or not is_instance_valid(r) or not r.is_inside_tree():
			continue
		var p := r.global_position
		var vis := r.is_visible_in_tree()
		if _at.has(k) and vis and _at[k][1] and _at[k][2] == _n - 1:
			var from: Vector3 = _at[k][0]
			if from.distance_to(p) > STEP * maxf(1.0, Engine.time_scale / 3.0) and not dark and cam != null:
				var seen := ""
				for q in [["from", from], ["to", p]]:
					var c: Vector3 = q[1] + Vector3(0, 1.1, 0)
					if cam.is_position_in_frustum(c) and cam.global_position.distance_to(c) < 45.0:
						var h := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, c, 1))
						if h.is_empty() or (h["position"] as Vector3).distance_to(c) < 0.6:
							seen += q[0] + " "
				blinks.append({"who": k, "from": from, "to": p, "seen": seen, "flag": _last_flag, "t": _n})
				print("BLINK %s %s%.1f m  %s -> %s  after %s  cam %s %.0f m  %s" % [k, ("SEEN(" + seen.strip_edges() + ") ") if seen != "" else "unseen ", from.distance_to(p), from.snappedf(0.1), p.snappedf(0.1),
					_last_flag, cam.name, cam.global_position.distance_to(p), "controls" if world.player.controls_enabled else "scene"])
		_at[k] = [p, vis, _n]
