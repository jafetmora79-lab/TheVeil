extends Node
## THE VEIL - nobody is ever left outside (world.roll). Whoever belongs to the shelter in the supermarket and still stands outside once the player is in and no supply run is on comes in by themselves: the doors are opened for
## them and they walk to their place; where nobody is looking they are simply there. When the player goes to bed everybody IS inside (`now`, behind black), and a save never holds a place out there (world.save / _place).
## Not while a story scene or an attack has people out there on purpose (`_quiet`).           Test: game/tests/roll_call_test.gd
const WAIT := 2.0                        ## seconds the player has been in before anybody is called
const PATIENCE := 14.0                   ## for one walk to the doors
const SPOTS := [Vector3(1.6, 0.04, 5.2), Vector3(-1.6, 0.04, 5.2), Vector3(3.4, 0.04, 6.0), Vector3(-3.4, 0.04, 6.0), Vector3(0.0, 0.04, 7.2)]
var world: Node
var report := {"walked": 0, "placed": 0}
var _t := 0.0
var _in := 0.0
var _busy := false
var _hold_open := false                   ## (the run's own open doors, to be shut behind them)


func setup(w: Node) -> void:
	world = w
	add_to_group("veil_roll")


func _inside(p: Vector3) -> bool:
	return world.inside_market(p)


## Those who have been in here with them.
func _roll() -> Array:
	return Game.world_state.get("roll", [])


func outside() -> Array:
	var out: Array = []
	for n in _roll():
		var a = world.animators.get(n)
		if a == null or not is_instance_valid(a.root) or not a.root.is_visible_in_tree() or VeilWho.gone(n):
			continue
		if not _inside(a.root.global_position):
			out.append(n)
	return out


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or world == null or world.expedition == null:
		return
	_t = 0.5
	if world.expedition.shelter() != "supermarket" or not world.expedition.in_store():
		_in = 0.0
		return
	var roll := _roll()
	for n in world.shelter_roster():
		if not n in roll and _inside(world.animators[n].root.global_position):
			roll.append(n)
	Game.world_state["roll"] = roll
	if not _quiet():
		_in = 0.0
		return
	_in += 0.5
	if _in >= WAIT and not _busy:
		var who := outside()
		if not who.is_empty():
			_fetch(who)


func _quiet() -> bool:
	var ex = world.expedition
	return not (ex.active() or ex.emergency() or world.in_car or world.player_held() or (world.peril and world.peril.active()) or world.screen_dark())


## At once (a run is over and whoever came along is a step behind). True = the doors stay open for them.
func soon() -> bool:
	if world.expedition.shelter() != "supermarket" or world.screen_dark():
		return false
	var who := outside()
	if who.is_empty():
		return false
	_in = WAIT
	_hold_open = true
	if not _busy:
		_fetch(who)
	return true


func _place_of(n: String) -> Vector3:
	var body: Node3D = world.animators[n].root
	var home: Vector3 = body.get_meta("shelter_feet", Vector3.INF)
	return home if home.is_finite() and _inside(home) else world.market.to_global(SPOTS[_roll().find(n) % SPOTS.size()])


func _mine(n: String) -> Node3D:
	var body: Node3D = world.animators[n].root
	if body.get_parent() != world.market:
		body.reparent(world.market, true)
	for f in get_tree().get_nodes_in_group("veil_companion_follow"):
		if f.npc == body and f.active:
			f.stop()
	return body


func _fetch(who: Array) -> void:
	_busy = true
	var c5 = world.expedition._c5()
	var opened := false
	for n in who:
		if not is_instance_valid(world.animators[n].root):
			continue
		var body := _mine(n)
		var to := _place_of(n)
		if not world.on_screen(body.global_position + Vector3.UP) and not world.on_screen(to + Vector3.UP) and body.global_position.distance_to(to) > 14.0:
			_put(n, to)
			continue
		if c5 and not c5._doors_open:
			c5._set_doors(true, true)
			opened = true
			await get_tree().create_timer(0.9, false).timeout
		_walk_in(n, body, to)
		report["walked"] += 1
		var t := 0.0
		while t < PATIENCE and is_instance_valid(body) and not _inside(body.global_position):
			await get_tree().create_timer(0.25, false).timeout
			t += 0.25
			if world.expedition.active():                             # (the player is off again: whoever is not with them still comes in)
				t += 0.25
		if is_instance_valid(body) and not _inside(body.global_position):
			t = 0.0
			while t < 20.0 and (world.on_screen(body.global_position + Vector3.UP) or world.on_screen(to + Vector3.UP)) and not world.screen_dark():
				await get_tree().create_timer(0.1, false).timeout
				t += 0.1
			if t < 20.0:
				_put(n, to)
	if c5 and c5._doors_open and not world.expedition.active() and (opened or _hold_open):
		c5._set_doors(false)
	_hold_open = false
	_in = 0.0
	_busy = false


## To the doors, through them, round the wall behind them, and on to their place.
func _walk_in(n: String, body: Node3D, to: Vector3) -> void:
	var m: Node3D = world.market
	var dz: float = world.expedition._c5()._door_spot().z if world.expedition._c5() else 0.0
	var front := Vector3(0.0, 0.04, dz - 1.6)
	var way: Array = []
	if body.position.z < dz - 1.8:
		way = world.npc_route(m, body.position, front, body as VeilSurvivorBody, true)
		way.append(front)
	way.append_array([Vector3(0.0, 0.04, dz), Vector3(1.1, 0.04, 1.4), Vector3(1.5, 0.04, 3.0), Vector3(1.8, 0.04, 5.4)])
	way.append_array(world.npc_route(m, way[-1], m.to_local(to), body as VeilSurvivorBody, true))
	world.animators[n].walk_to(way, 2.6)


## They are there, whatever stands in the way of it.
func _put(n: String, to: Vector3) -> void:
	var body := _mine(n)
	var an = world.animators[n]
	an.walk_to([])
	an.set_downed("")
	report["placed"] += 1
	var places: Array = [to] + SPOTS.map(func(s): return world.market.to_global(s))
	for p in places:
		if body.has_method("place_at") and body.place_at(p) and _inside(body.global_position):
			return
	body.global_position = places[1 + _roll().find(n) % SPOTS.size()]


## Behind black, before the night: everybody.
func now() -> void:
	if world.expedition == null or world.expedition.shelter() != "supermarket":
		return
	for n in outside():
		_put(n, _place_of(n))
