extends Node
class_name VeilRoadLoop
## THE VEIL - why nobody drives out of Greyhaven. Every road that leaves the town runs into the mist, and the mist brings whoever goes on back in on the same road, facing
## the other way, without the wheel having been turned. (Eddie has heard it happen to somebody: cq_eddie_ready.) What does lead out is under the ground: Chapter 16.
## Only in the player's own car, once the Veil is up and it runs again. On foot nobody comes back: world_edge.gd.
##   near an end of a road, heading out: the mist closes in; at the end of the paving the car drives on by itself, all goes white, and out of the white comes the same corner.

const MIST_FROM := 30.0                  ## metres before the end the mist begins to close in
const GO := 5.5
const PRICE := 0.04                      ## of a tank: it was a longer drive than it seemed

var world: Node
var exits: Array = []                    ## [point (x, z), direction out]
var running := false
var report := {"loops": 0}
var _white: ColorRect
var _misty := false
var _tick := 0.0


func setup(w: Node) -> void:
	world = w
	var cl := CanvasLayer.new()
	cl.layer = 9                          # (under the words)
	add_child(cl)
	_white = ColorRect.new()
	_white.color = Color(0.62, 0.65, 0.66, 0.0)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_white)


## The ends of the roads: a crossing with a side on which no road goes on and nothing is built.
func find_exits() -> void:
	exits.clear()
	var roads: Array = world.nav._roads
	for a in roads:
		var r: Rect2 = a
		if absf(r.size.x - 12.0) > 0.6 or absf(r.size.y - 12.0) > 0.6:
			continue
		for s: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var c := r.get_center() + s * 7.5
			if roads.any(func(b): return b != a and (b as Rect2).grow(0.5).has_point(c)):
				continue
			var p := c + s * 35.0
			var e := [r.get_center() + s * 6.0, s]
			if world.world_edge.distance(Vector3(p.x, 0, p.y)) > 18.0 and _open(e):
				exits.append(e)


## Nothing stands on it (two of the ends are closed off with cones: they say so themselves).
func _open(e: Array) -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 1.0, 5.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	q.exclude = [world.sedan.get_rid()]
	for m in [0.0, 2.6]:
		var x := back_in(e, 0.0)
		q.transform = Transform3D(x.basis, x.origin + Vector3(e[1].x, 0, e[1].y) * m + Vector3(0, 1.0, 0))
		if not world.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return false
	return true


func on() -> bool:
	return world.in_car and world.sedan.driven and world.sedan.survival and Game.has_flag("p3_doors_shut") and not Game.has_flag("ch9_supermarket_lost") \
		and not world.sedan.drive_script.is_valid() and world.get("death") == null


func _process(delta: float) -> void:
	if world == null or running:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.1
	if not on():
		_clear()
		return
	if exits.is_empty():
		if world.world_edge.points.is_empty() or world.nav._roads.is_empty():
			return
		find_exits()
	var car: Node3D = world.sedan
	var at := Vector2(car.global_position.x, car.global_position.z)
	var f := Vector2(-car.global_basis.z.x, -car.global_basis.z.z).normalized()
	for e in exits:
		var s: Vector2 = e[1]
		var to: Vector2 = e[0] - at
		var along := to.dot(s)
		if along < -3.0 or along > MIST_FROM or absf(to.dot(s.orthogonal())) > 6.5 or f.dot(s) < 0.75:
			continue
		_misty = true
		world.world_edge._set_fog(0.05 + 1.5 * (1.0 - clampf(along / MIST_FROM, 0.0, 1.0)))
		if along < GO and (car.speed > 0.8 or Input.is_action_pressed("move_forward")):
			_go(e)
		return
	_clear()


func _clear() -> void:
	if _misty and world.world_edge.state == "idle":
		_misty = false
		world.world_edge._set_fog(0.0)


func _go(e: Array) -> void:
	running = true
	var car = world.sedan
	var s: Vector2 = e[1]
	world.set_meta("road_loop", true)
	var pace := clampf(car.speed, 4.0, 8.0)
	car.drive_script = func(_d: float) -> Vector2: return Vector2(pace, 0.0)
	Sfx.play("colossus_call", car.global_position + Vector3(s.x, 0, s.y) * 80.0 + Vector3(0, 10, 0), -6.0, 0.6)
	var tw := create_tween()
	tw.tween_property(_white, "color:a", 1.0, 1.1)
	await get_tree().create_timer(1.25, false).timeout
	# in the white: only the engine, for a while. Then the same corner, from the other side
	car.global_transform = back_in(e, car.global_position.y)
	car.velocity = Vector3.ZERO
	car.speed = 3.0
	car.steer = 0.0
	pace = 3.0
	car.reset_physics_interpolation()
	car.fuel = maxf(car.fuel - PRICE, minf(car.fuel, 0.03))
	var stopped := [false]
	car.drive_script = func(_d: float) -> Vector2: return Vector2(0.0 if stopped[0] else 1.2, 0.0)
	await get_tree().create_timer(1.6, false).timeout
	report["loops"] += 1
	var out := create_tween().set_parallel(true)
	out.tween_property(_white, "color:a", 0.0, 2.2)
	out.tween_method(func(k: float): world.world_edge._set_fog(k), 1.5, 0.05, 3.0)
	await get_tree().create_timer(1.0, false).timeout
	stopped[0] = true
	var first := not Game.flags.has("road_out_seen")
	Game.flags["road_out_seen"] = true
	Dialogue.say("road_out_first" if first else "road_out_again", false, true)
	await get_tree().create_timer(1.4, false).timeout
	car.drive_script = Callable()                                             # theirs again
	world.remove_meta("road_loop")
	await get_tree().create_timer(0.8, false).timeout
	_misty = true
	running = false


## Coming in on the same road, on its right-hand side.
func back_in(e: Array, y: float) -> Transform3D:
	var s: Vector2 = e[1]
	var side := (-s).orthogonal() * -1.0                                          # (to the right of the way in: +x to the right of -z ahead)
	var p: Vector2 = e[0] - s * 4.0 + side * 2.4
	return Transform3D(Basis(Vector3.UP, atan2(s.x, s.y)), Vector3(p.x, y, p.y))
