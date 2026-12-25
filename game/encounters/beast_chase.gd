extends Node
## THE VEIL - something big runs the player down along a way (Chapter 14: the Shellcrawler, from the yard to the main road). The player runs FREELY; the beast keeps to `pts` (clear ground), so it is
## never in a wall. It gains when it is far behind and only just keeps up when it is close: who runs is always about to be caught, who walks is. A blow hurts, throws the player on and holds it up.
## Side by side with the player, `ally` runs a little ahead. `events`: [{"at": metres along the way, "call": Callable}] as the player gets there.
const REACH := 3.6
const HIT := 24.0
const FAR := 6.0                             ## m/s when it is 16 m behind or more
const NEAR := 3.5                            ## and when it is right there (the sprint is 4.3)
const ALLY_AHEAD := 3.0
var world: Node
var player: Node3D
var beast: Node3D
var report := {"hits": 0, "max_step": 0.0, "ally_step": 0.0, "min_gap": INF, "won": false, "seconds": 0.0}
var _pts: Array = []
var _cum: Array = []


func _build(pts: Array) -> void:
	_pts = [pts[0]]
	for i in range(1, pts.size() - 1):           # corners taken round
		var p: Vector3 = pts[i]
		var a := p.move_toward(pts[i - 1], minf(3.0, p.distance_to(pts[i - 1]) * 0.4))
		var b := p.move_toward(pts[i + 1], minf(3.0, p.distance_to(pts[i + 1]) * 0.4))
		for k in 6:
			_pts.append(a.lerp(p, k / 5.0).lerp(p.lerp(b, k / 5.0), k / 5.0))
	_pts.append(pts[-1])
	_cum = [0.0]
	for i in range(1, _pts.size()):
		_cum.append(float(_cum[i - 1]) + (_pts[i] as Vector3).distance_to(_pts[i - 1]))


func length() -> float:
	return _cum[-1]


func at(u: float) -> Array:
	u = clampf(u, 0.0, length())
	for i in range(1, _pts.size()):
		if u <= float(_cum[i]) or i == _pts.size() - 1:
			var a: Vector3 = _pts[i - 1]
			var b: Vector3 = _pts[i]
			return [a.lerp(b, (u - float(_cum[i - 1])) / maxf(float(_cum[i]) - float(_cum[i - 1]), 0.001)), ((b - a) * Vector3(1, 0, 1)).normalized()]
	return [_pts[-1], Vector3.FORWARD]


func project(p: Vector3) -> float:
	var best := INF
	var u := 0.0
	for i in range(1, _pts.size()):
		var a: Vector3 = _pts[i - 1]
		var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, a.y, p.z), a, _pts[i])
		var d := q.distance_to(Vector3(p.x, a.y, p.z))
		if d < best:
			best = d
			u = float(_cum[i - 1]) + q.distance_to(a)
	return u


func _ground(p: Vector3, fallback: float) -> float:
	var h: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, fallback + 1.2, p.z), Vector3(p.x, fallback - 2.0, p.z), 1, [player.get_rid()]))
	return (h["position"] as Vector3).y if h and (h["normal"] as Vector3).y > 0.7 else fallback


## o: play (Callable: the beast's clips), hit (Callable: its sound), ally (NpcAnimator), events. Ends when the player is at the end of the way (won) or dead.
func run(w: Node, b: Node3D, pts: Array, o := {}) -> Dictionary:
	world = w
	player = w.player
	beast = b
	_build(pts)
	var play: Callable = o["play"]
	var ally = o.get("ally")
	var events: Array = o.get("events", [])
	var ub := project(beast.global_position)
	var rest := 0.0
	var step_t := 0.0
	var v := 3.0
	var ally_v := 2.0
	var off := false
	if ally:
		ally.walk_to([])
		ally.physical = true                                  # with a body: walls are walls (it ran through the gate post, and through houses)
		ally.set_mood("scared")
	play.call("Crawl_Forward")
	while is_inside_tree() and player.health > 0.0 and is_instance_valid(beast):
		await Game.clock.tick
		var dt := get_physics_process_delta_time()
		if world.player_held():
			continue
		report["seconds"] += dt
		player.stamina = maxf(player.stamina, 45.0)                    # (nobody gets out of breath with that behind them)
		var up := project(player.global_position)
		if up >= length() - 1.5:
			report["won"] = true
			break
		for ev in events:
			if not ev.get("fired", false) and up >= float(ev["at"]):
				ev["fired"] = true
				(ev["call"] as Callable).call()
		var gap := up - ub
		report["min_gap"] = minf(report["min_gap"], gap)
		rest -= dt
		if rest <= 0.0:
			var want := lerpf(NEAR, FAR, clampf((absf(gap) - 4.0) / 12.0, 0.0, 1.0))
			v = move_toward(v, want, 5.0 * dt)
			var side := (player.global_position - beast.global_position) * Vector3(1, 0, 1)
			if absf(gap) < 2.5 and side.length() > REACH * 0.8 and side.length() < 9.0 and _way_to(side):
				off = true                                    # beside the way, in the open: it goes for them there
				var n := beast.global_position + side.normalized() * minf(v * dt, side.length())
				n.y = lerpf(n.y, _ground(n, n.y), minf(1.0, dt * 10.0))
				report["max_step"] = maxf(report["max_step"], n.distance_to(beast.global_position))
				beast.global_position = n
			elif off:                                         # and back on to it, where it left it
				pass
			elif absf(gap) > 1.2:
				ub += signf(gap) * minf(v * dt, absf(gap))
			play.call("Crawl_Forward")
			var d := (player.global_position - beast.global_position) * Vector3(1, 0, 1)
			# off the way, beside it: it reaches further, if nothing is in between
			if d.length() < REACH or absf(gap) < 1.5 and d.length() < 6.5 and _clear():
				rest = 1.9
				v = 1.0
				report["hits"] += 1
				play.call("Attack_Grasp")
				(o["hit"] as Callable).call()
				Sfx.play("hurt", player.global_position, 2.0)
				player.damage(HIT, beast.global_position)
		var pd := at(ub)
		var was := beast.global_position
		var to: Vector3 = pd[0]
		to.y = lerpf(was.y, _ground(to, was.y), minf(1.0, dt * 10.0))
		if off:
			var there := (player.global_position - was) * Vector3(1, 0, 1)
			if absf(gap) >= 2.5 or not _way_to(there) and there.length() > REACH:
				beast.global_position = was.move_toward(to, v * dt)
				off = beast.global_position.distance_to(to) > 0.3
		else:
			beast.global_position = was.move_toward(to, 9.0 * dt)          # (from where it stood on to the way: no jump)
		report["max_step"] = maxf(report["max_step"], beast.global_position.distance_to(was))
		var face: Vector3 = pd[1] if gap >= 0.0 else -pd[1]
		if rest > 0.0 or off:
			face = (player.global_position - beast.global_position) * Vector3(1, 0, 1)
		beast.rotation.y = lerp_angle(beast.rotation.y, atan2(face.x, face.z), minf(1.0, 7.0 * dt))
		# it is heard and felt: the nearer, the harder
		step_t -= dt * v
		if step_t <= 0.0 and rest <= 0.0:
			step_t = 2.1
			var near := clampf(1.0 - absf(gap) / 18.0, 0.0, 1.0)
			Sfx.play("colossus_step", beast.global_position, lerpf(-12.0, -3.0, near), 1.25)
			world._shake(player.camera, 0.16, 0.012 + 0.03 * near)
		if ally:
			ally_v = _ally(ally, up, dt, ally_v)
	if ally and is_instance_valid(ally):
		ally.walk_to([])
		ally.physical = false
	return report


## Room for its body on the straight line toward `d`?
func _way_to(d: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := SphereShape3D.new()
	c.radius = 1.0
	q.shape = c
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	q.transform = Transform3D(Basis(), beast.global_position + Vector3(0, 1.3, 0))
	q.motion = d.normalized() * maxf(d.length() - 1.6, 0.0)
	return player.get_world_3d().direct_space_state.cast_motion(q)[1] >= 1.0


func _clear() -> bool:
	var q := PhysicsRayQueryParameters3D.create(beast.global_position + Vector3(0, 1.1, 0), player.global_position + Vector3(0, 1.1, 0), 1, [player.get_rid()])
	return player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The companion runs a few steps ahead, on the way, never faster than a person can, round whatever stands between them and it. Its place depends on where the player is ON the way, and a player who is not
## on their own feet (above the ground, or no longer under way) does not draw it on.
var _route: Array = []
var _route_t := 0.0


func _ally(anim, up: float, dt: float, v: float) -> float:
	var n := anim.root as VeilSurvivorBody
	var un := project(n.global_position)
	var want := clampf(3.6 + (up + ALLY_AHEAD - un) * 0.9, 0.0, 6.0)
	v = move_toward(v, want, 9.0 * dt)
	var pd := at(un + 1.2)
	var slot: Vector3 = pd[0] + Vector3(-pd[1].z, 0, pd[1].x) * 0.95
	slot.y = _ground(slot, n.global_position.y)
	anim.walk_speed = maxf(v, 1.0)
	var parent := n.get_parent_node_3d()
	if v < 0.3:
		anim.walk_to([])
		return v
	_route_t -= dt
	var dir := (slot - n.global_position) * Vector3(1, 0, 1)
	if n.test_move(n.global_transform.translated(Vector3(0, 0.1, 0)), dir) and not VeilSurvivorBody.touched_somebody(n):
		if _route_t <= 0.0:                                   # something solid in between: the way round it, to a point further on
			_route_t = 0.6
			var on: Vector3 = at(un + 4.0)[0]
			on.y = _ground(on, n.global_position.y)
			_route = world.npc_route(parent, n.position, parent.to_local(on), n)
			if not _route.is_empty():
				anim.walk_to(_route.duplicate(), v)
		if anim.is_walking():
			return v
	elif _route_t > 0.0 and anim.is_walking():
		return v
	anim.walk_to([parent.to_local(n.global_position + dir.normalized() * 1.5)], v)
	return v


## It goes: back the way it came, and is taken away once the fog has it.
func leave(play: Callable) -> void:
	var ub := project(beast.global_position)
	play.call("Crawl_Forward")
	var t := 0.0
	while is_instance_valid(beast) and is_inside_tree() and t < 14.0:
		await Game.clock.tick
		if not is_instance_valid(beast):
			return                                            # (the scene was over before it was out of sight)
		var dt := get_physics_process_delta_time()
		t += dt
		ub = maxf(ub - 5.5 * dt, 0.0)
		var pd := at(ub)
		beast.rotation.y = lerp_angle(beast.rotation.y, atan2(-pd[1].x, -pd[1].z), minf(1.0, 4.0 * dt))
		if t > 0.5:
			beast.global_position = beast.global_position.move_toward(pd[0], 6.0 * dt)
		var d := beast.global_position.distance_to(player.global_position)
		if d > 34.0 or d > 20.0 and not player.camera.is_position_in_frustum(beast.global_position + Vector3(0, 1, 0)):
			break
	if is_instance_valid(beast):
		VeilCreatureLook.leave(beast)
