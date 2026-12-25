extends Node
## THE VEIL - local fog: Greyhaven's outdoor mist stays as the chapters set it, but
##   * below the town (any underground area: the camera under y -1) the height fog - which thickens with depth
##     below its 3 m line and swallowed the tunnels whole - is off and the distance fog is lighter, so nearby walls
##     read clearly, mid-distance passages are navigable and only the far ones fade;
##   * by the maintenance station the fog is lighter so its entrance and equipment read.
##   * inside the player's car the height fog is off: it lays the same grey over everything lower than its line, however near, so the dashboard, the wheel and the
##     people in the seats stood in thick mist (outside nothing changes: past a few metres the distance fog is the stronger one, and the thicker of the two is what is
##     drawn); the drifting cards of mist fade before they reach the glass.
## Chapters keep setting fog_density at their story moments: whatever they last set is the base this scales.
## Settings follow the camera every 0.1 s, so leaving, entering and loading all restore the right values.

const UNDER_Y := -1.0
const UNDER_MULT := 0.45
const STATION := Vector3(-80.0, 0.0, -28.0)
const STATION_R := 30.0
const STATION_MULT := 0.5

var world: Node
var _t := 0.0
var _base_d := -1.0
var _base_h := -1.0
var _wrote_d := -1.0
var _wrote_h := -1.0
var mode := ""                          ## tests: "", "under", "station"
var cabin := false                      ## the eyes are inside the player's car


func setup(w: Node) -> void:
	world = w


func _env() -> Environment:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.environment:
		return cam.environment
	return world.get_world_3d().environment if world.is_inside_tree() else null     # the active one (there are two nodes)


func _process(delta: float) -> void:
	_t -= delta
	if world == null or _t > 0.0:
		return
	_t = 0.1
	_cabin()
	var env := _env()
	var cam := get_viewport().get_camera_3d()
	if env == null or cam == null or env.has_meta("at_work"):              # (hand_task.gd: the air between the eyes and the hands is its own for a moment)
		return
	# adopt what the chapters (or the night preset) set since our last write
	if not is_equal_approx(env.fog_density, _wrote_d):
		_base_d = env.fog_density
	if not is_equal_approx(env.fog_height_density, _wrote_h):
		_base_h = env.fog_height_density
	var p := cam.global_position
	mode = "under" if p.y < UNDER_Y else ("station" if Vector2(p.x - STATION.x, p.z - STATION.z).length() < STATION_R else "")
	var d := _base_d * (UNDER_MULT if mode == "under" else (STATION_MULT if mode == "station" else 1.0))
	var late: bool = world.get("trips") != null and world.trips.late()                       # (a second run on the same day: darker, thicker)
	if late:
		d *= 1.3
	_dusk(env, late and mode != "under")
	var h := 0.0 if mode == "under" or cabin else _base_h
	if world.get("forest") != null and mode == "":                                    # (up on the lookout the mist lies below)
		d *= lerpf(1.0, 0.3, world.forest.above())
		h *= lerpf(1.0, 0.25, world.forest.above())
	env.fog_density = d
	env.fog_height_density = h
	_wrote_d = env.fog_density
	_wrote_h = env.fog_height_density


var _day := {}
func _dusk(env: Environment, on: bool) -> void:
	if on and _day.is_empty():
		_day = {"env": env, "a": env.ambient_light_energy, "b": env.background_energy_multiplier}
		env.ambient_light_energy *= 0.6
		env.background_energy_multiplier *= 0.6
	elif not on and not _day.is_empty():
		var e: Environment = _day["env"]
		if is_equal_approx(e.ambient_light_energy, float(_day["a"]) * 0.6):        # (nobody else has set it meanwhile)
			e.ambient_light_energy = _day["a"]
		if is_equal_approx(e.background_energy_multiplier, float(_day["b"]) * 0.6):
			e.background_energy_multiplier = _day["b"]
		_day = {}


func _cabin() -> void:
	var cam := get_viewport().get_camera_3d()
	var car = world.get("sedan")
	var now := false
	if cam != null and car != null and is_instance_valid(car):
		var l: Vector3 = car.to_local(cam.global_position)
		now = absf(l.x) < 0.8 and l.y > 0.5 and l.y < 1.5 and l.z > -1.0 and l.z < 1.6
	if now == cabin:
		return
	cabin = now
	var c := world.get_node_or_null("VeilAtmosphere/Mist/FogCards") as CPUParticles3D
	if c != null and c.mesh != null and c.mesh.material is StandardMaterial3D:
		(c.mesh.material as StandardMaterial3D).distance_fade_max_distance = 9.0 if now else 0.02
		(c.mesh.material as StandardMaterial3D).distance_fade_min_distance = 3.0 if now else 0.01


## The fog density as the story set it (before the local scaling): what chapters treat as "normal".
func base_density(env: Environment) -> float:
	return _base_d if _base_d >= 0.0 else env.fog_density
