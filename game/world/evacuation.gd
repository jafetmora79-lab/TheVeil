extends Node
## THE VEIL - displayed Chapter 10: the supermarket evacuation as ONE directed sequence (owner brief, 2026-11-22). Created by chapter9.gd; chapter9.gd keeps the preparation, the flags, the rendezvous.
##
## PREP -> WARNING -> APPROACH -> PULL -> EVACUATE_AND_WALT -> RETURN_TO_PUSH -> PUSH_BACK -> MARCUS_ATTACK -> CHOICE -> SAVED / LOST -> STAFF_EXIT -> REAR_EXIT -> REGROUP
##
## One controller owns the player (locomotion off, physics off, camera written only by `_process` through `_look`) from the instant the last preparation conversation ends until REGROUP, except in the four
## runs that are the player's own (`_free`): to the shelves, back to Marcus, to the staff door, out of the back. What is done by hand: the shelves pulled ([S]) and pushed ([W], push_task.gd), the choice,
## Marcus pulled free (clicks, a tug-of-war), the Hound kicked away (timing_ring.gd). Everything else is directed along routes that are swept against the real colliders with the actor's own radius.
## The Hounds (game/enemies/siege_hound.gd) run in out of the mist, throw themselves at the glass until it gives, and are at somebody from then on: two take David and drag him out of the front; without him
## they are at the gap behind the shelves; the third takes Marcus. Nobody stands about, nobody is put anywhere.
##
## Floor plan (supermarket-local; every number below is a named marker, validated by game/tests/fall_routes_test.gd):
##   the central opening (x 7.6..9.2, wall z 14.3), the staff door (15.0, 14.2), the rear exterior exit (8.0, 17.45) are three separate places; the aisle slides along X from CLOSED_X (across the opening) to OPEN_X.

const HOUND_MUSIC := "res://game/audio/library/music_hound_chase_LOOP.wav"
const LAYER_MUSIC := "res://game/audio/library/music_skitter_chase_LOOP.wav"

enum Phase { IDLE, PREP, WARNING, APPROACH, PULL, EVACUATE_AND_WALT, RETURN_TO_PUSH, PUSH_BACK, MARCUS_ATTACK, CHOICE, SAVED, LOST, STAFF_EXIT, REAR_EXIT, REGROUP, DONE }

## What each phase owns, what the player may do, where the camera looks and what has to be true to advance (also printed / saved with the phase). Recovery is in the phase's own code.
const PHASES := {
	Phase.PREP: {"actors": "player", "doors": "", "input": "none", "camera": "forward", "advance": "controller owns the player (synchronously)"},
	Phase.WARNING: {"actors": "player, hounds", "doors": "", "input": "none", "camera": "front glass", "advance": "three hounds revealed at the glass"},
	Phase.APPROACH: {"actors": "all", "doors": "", "input": "runs to the shelves", "camera": "the player's", "advance": "player + Marcus at the pulling markers, stopped, facing the shelf; the queue formed; Sarah risen"},
	Phase.PULL: {"actors": "player, Marcus, shelf", "doors": "", "input": "S, clicks", "camera": "hands and shelf end", "advance": "shelf fully open"},
	Phase.EVACUATE_AND_WALT: {"actors": "Eddie, Ruth, Sarah, David, hounds, player, Marcus", "doors": "rear exit, front doors", "input": "none", "camera": "David + hound A", "advance": "queue clear of the opening, David's attack done, hound C ready"},
	Phase.RETURN_TO_PUSH: {"actors": "player, Marcus", "doors": "", "input": "none", "camera": "route look-ahead", "advance": "both at the pushing markers, facing the shelf"},
	Phase.PUSH_BACK: {"actors": "player, Marcus, shelf", "doors": "", "input": "W, clicks", "camera": "hands, shelf end, Marcus with the gun beside them", "advance": "shelves shut across the opening"},
	Phase.MARCUS_ATTACK: {"actors": "Marcus, hound C", "doors": "", "input": "none", "camera": "contact, fall, pin", "advance": "Marcus pinned at MARCUS_DOWN, camera settled"},
	Phase.CHOICE: {"actors": "player", "doors": "", "input": "E", "camera": "Marcus", "advance": "E pressed or the trust window ran out"},
	Phase.SAVED: {"actors": "player, Marcus, hound C, shelf", "doors": "", "input": "runs back, rescue struggle, a kick", "camera": "Marcus", "advance": "shelf closed, both at the staff door"},
	Phase.LOST: {"actors": "Marcus, hound C, player", "doors": "", "input": "none", "camera": "Marcus, then the staff door", "advance": "Marcus gone, player at the staff door"},
	Phase.STAFF_EXIT: {"actors": "player (+ Marcus)", "doors": "staff door", "input": "runs", "camera": "the door in use", "advance": "all actors clear of the leaf, door shut"},
	Phase.REAR_EXIT: {"actors": "player (+ Marcus)", "doors": "rear exit", "input": "runs", "camera": "the door in use", "advance": "all actors outside, door shut"},
	Phase.REGROUP: {"actors": "everyone", "doors": "", "input": "none", "camera": "forward", "advance": "player at the regroup marker; chapter 9 takes over"},
}

# ---------------------------------------------------------------- markers (supermarket-local)
const AISLE_Z := 13.62
const AISLE_CLOSED_X := 8.8
const AISLE_OPEN_X := 12.0
const AISLE_HALF := 2.12
const Q_EDDIE := Vector3(8.4, 0.04, 12.15)
const Q_RUTH := Vector3(8.4, 0.04, 11.25)
const Q_SARAH := Vector3(8.4, 0.04, 10.35)
const DAVID_FREEZE := Vector3(9.4, 0.04, 11.3)
const PLAYER_CLOSED := Vector3(11.52, 0.04, 13.78)
const MARCUS_CLOSED := Vector3(11.52, 0.04, 13.12)
const PLAYER_OPEN := Vector3(14.72, 0.04, 13.78)
const MARCUS_OPEN := Vector3(14.72, 0.04, 13.12)
const MARCUS_DOWN := Vector3(10.2, 0.04, 11.7)
const PLAYER_RESCUE := Vector3(11.9, 0.04, 12.1)
## Validated against the collision geometry (fall_routes_test.gd): the staff doorway is only ~0.8 m wide and centred at x 15.5 (the brief had 15.0); the open leaf lies across x 14.8..15.2, z 14.4..15.4, so the
## clearance point is beside its end, not on it.
const STAFF_APPROACH := Vector3(15.5, 0.04, 13.4)
const STAFF_CLEAR := Vector3(15.6, 0.04, 15.9)
const STAFF_DOOR := Vector3(15.5, 0.04, 14.2)
const REAR_DOOR := Vector3(8.1, 0.04, 17.45)         ## the doorway throat is ~0.8 m wide at x 8.1; the open leaf lies across x 7.4..7.8, z 16.4..16.8
const REAR_INSIDE := Vector3(8.1, 0.04, 16.2)
const REAR_CLOSE_POS := Vector3(8.0, 0.04, 18.6)
const PLAYER_REGROUP := Vector3(8.0, 0.04, 19.6)
const MARCUS_OUTSIDE := Vector3(9.8, 0.04, 20.6)
const OPENING_APPROACH := Vector3(8.4, 0.04, 13.0)
const OPENING_CLEAR := Vector3(8.4, 0.04, 15.0)
const VIEW_ROUTE := [Vector3(14.8, 0.04, 12.55), Vector3(11.1, 0.04, 12.55)]    ## round the south-east end of the open shelf to where David's attack can be seen
const MARCUS_VIEW := Vector3(11.8, 0.04, 12.55)
const RECOIL_OPEN := Vector3(14.3, 0.04, 12.6)                                   ## the same while the shelves still stand open (David)
const RECOIL := Vector3(13.7, 0.04, 13.3)                                        ## the player steps back from the attack: from here the pinned Marcus is in plain view past the shelf end
const FRONT_SPAWNS := [Vector3(-2.6, 0.0, -1.55), Vector3(0.0, 0.0, -1.55), Vector3(2.6, 0.0, -1.55)]      ## where they come down in front of the glass
const MIST_SPAWNS := [Vector3(-3.6, 0.0, -30.0), Vector3(0.5, 0.0, -32.0), Vector3(5.0, 0.0, -30.0)]
const INSIDE_DOORS := [Vector3(0.0, 0.04, 1.0), Vector3(1.9, 0.04, 2.2), Vector3(1.9, 0.04, 3.9), Vector3(3.2, 0.04, 6.0)]     ## in through the broken doors and the gap in the vestibule wall
const HOUND_B_POST := Vector3(6.6, 0.04, 12.6)                                   ## at the gap, from the west end of the shelves
const HOUND_C_LURK := Vector3(10.6, 0.04, 8.2)
const HOUND_A_POST := Vector3(9.4, 0.04, 9.6)
const LANE_OUT := [Vector3(9.4, 0.04, 9.4), Vector3(9.2, 0.04, 6.7), Vector3(3.0, 0.04, 6.6), Vector3(1.9, 0.04, 3.9), Vector3(1.9, 0.04, 2.2), Vector3(0.0, 0.04, 0.8), Vector3(0.0, 0.04, -14.0)]   ## the way they drag somebody
const RUN_PERSON := 4.6                                                        ## a survivor's regular running speed (the companion follower's run speed)
const RUN_PLAYER := 4.3                                                        ## the player's sprint
const PERSON_R := 0.28
const PLAYER_R := 0.28
const HOUND_R := 0.4
const HEIGHTS_PERSON := [0.5, 1.3]
const HEIGHTS_HOUND := [0.7]                                                 # the body above the 15-20 cm kerb outside the doors (a hound steps over it)

var c9: Node
var world: Node
var c8: Node
var c5: Node
var p4: Node
var market: Node3D
var player: Node3D
var hud: Node

var phase: int = Phase.IDLE
var running := false
var hound_a: Node3D
var hound_b: Node3D
var hound_c: Node3D
var _hounds_ready := false
var _assault_on := false
var _look_target: Callable = Callable()
var _look_rate := 6.0
var _door_owner := {}
var _shelf_s := 0.0
var _speech: Array = []
var _speaking := false
var _frenzy_player: AudioStreamPlayer
var _shown_hint := ""
var last_route_debug := {}
var mover: Node
var _c_engaged := false
var _c_free := true
var _watch_done := {}
var _drives: Array = []                  ## the three VeilSiegeHounds
var _player_free := false                ## the player runs by themself (`_free`)
var _run_bites := 0.0
static var auto := false                 ## tests: the controller runs the player where they would run themselves


func setup(chapter9: Node) -> void:
	c9 = chapter9
	world = c9.world
	c8 = c9.c8
	c5 = c9.c5
	p4 = c9.p4
	market = c9.market
	player = c9.player
	hud = c9.hud
	mover = load("res://game/world/scene_mover.gd").new()
	mover.name = "Mover"
	add_child(mover)
	mover.setup(world, player)


func ml(p: Vector3) -> Vector3:
	return market.to_global(p)


func st() -> Dictionary:
	return c9.st()


# ================================================================ the one owner of the player and the camera
func _own_player(on: bool) -> void:
	player.set("controls_enabled", not on)
	player.velocity = Vector3.ZERO
	player.set_physics_process(not on)


func _process(delta: float) -> void:
	if not running:
		return
	if _player_free:
		return
	player.set("controls_enabled", false)                    # nothing (a conversation ending, a dialogue, a prompt) may hand the player back mid-sequence
	if _look_target.is_valid():
		var t: Variant = _look_target.call()
		if t is Vector3:
			var eye: Vector3 = player.camera.global_position
			var v: Vector3 = (t as Vector3) - eye
			if v.length() > 0.2:
				v = v.normalized()
				var yaw1 := atan2(-v.x, -v.z)
				var pitch1 := clampf(asin(clampf(v.y, -1.0, 1.0)), -0.85, 0.45)
				var k := 1.0 - exp(-_look_rate * delta)
				var turn := angle_difference(player.rotation.y, yaw1)
				_turn_v = move_toward(_turn_v, clampf(turn * k / maxf(delta, 0.001), -4.2, 4.2), 22.0 * delta)      # it starts and ends softly, and never whips round
				var by := _turn_v * delta
				if absf(by) > absf(turn):
					by = turn
				player.set_yaw_pitch(player.rotation.y + by, lerpf(player.head.rotation.x, pitch1, k))


var _turn_v := 0.0


## The player's own legs: `hint` says where to, a diamond stands there. Until `there` says so (true), or `secs` are over (false); then the controller has them again, where they stand.
func _free(hint: String, mark: Vector3, there: Callable, secs: float) -> bool:
	if auto:
		return false
	_look_target = Callable()
	_player_free = true
	_own_player(false)
	player.set("look_enabled", true)
	player.ray.collision_mask = 1                             # (nothing to pick up or open on the way)
	hud.set_hint(hint)
	world._beacon("evac", ml(mark + Vector3(0, 1.5, 0)))
	var ok := false
	var t := 0.0
	while running and t < secs and player.health > 0.0:
		if there.call():
			ok = true
			break
		await Game.clock.frame
		t += get_process_delta_time()
	world._clear_beacon("evac")
	hud.set_hint("")
	player.ray.collision_mask = 1 | 8
	_turn_v = 0.0
	_player_free = false
	while running and player.health <= 0.0:                    # (dead: the world has them now, and begins again from the save before the warning)
		await Game.clock.frame
	_own_player(true)
	return ok


func _player_near(p: Vector3, d: float) -> bool:
	return _near(_player_actor(), p, d)


## Aim the camera at a world point or a callable that returns one; wait until it is on it (a smooth turn, 0.35 - 0.8 s).
func _look(target: Variant, rate := 6.0, wait := true) -> void:
	_look_rate = rate
	if target is Callable:
		_look_target = target
	else:
		var p: Vector3 = target
		_look_target = func() -> Vector3: return p
	if not wait:
		return
	var t := 0.0
	while t < 1.2 and _look_error() > 0.05:
		await Game.clock.frame
		t += get_process_delta_time()


func _look_error() -> float:
	if not _look_target.is_valid():
		return 0.0
	var tv: Variant = _look_target.call()
	if not (tv is Vector3):
		return 0.0
	var v: Vector3 = ((tv as Vector3) - player.camera.global_position).normalized()
	var fwd: Vector3 = -player.camera.global_transform.basis.z
	return acos(clampf(fwd.dot(v), -1.0, 1.0))


# ================================================================ routes, sweeps and movement (collision-safe, actor-sized)
func _space() -> PhysicsDirectSpaceState3D:
	return world.get_world_3d().direct_space_state


## Is the straight step free for a body of this size? (static world + the moving shelf and doors: layer 1, as they are RIGHT NOW)
func _step_clear(from_local: Vector3, to_local: Vector3, radius: float, heights: Array) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = radius
	q.shape = sph
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var X := market.global_transform
	for h in heights:
		q.transform = Transform3D(Basis(), X * (from_local + Vector3(0, h, 0)))
		q.motion = X.basis * (to_local - from_local)
		if not _space().intersect_shape(q, 1).is_empty():
			return false
		var r := _space().cast_motion(q)
		if r.size() > 0 and r[0] < 1.0:
			return false
	return true


func _free_at(p_local: Vector3, radius: float, heights: Array) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = radius
	q.shape = sph
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	for h in heights:
		q.transform = Transform3D(Basis(), market.global_transform * (p_local + Vector3(0, h, 0)))
		if not _space().intersect_shape(q, 1).is_empty():
			return false
	return true


## A route from `from` to `to` for a body of `radius`: a grid search over the real colliders, string-pulled with swept checks. EMPTY when there is none: nobody falls back to a straight line.
func _route(from: Vector3, to: Vector3, radius: float, heights: Array) -> Array:
	const CELL := 0.2
	var lo := Vector2(minf(from.x, to.x) - 4.0, minf(from.z, to.z) - 4.0)
	var w := int((maxf(from.x, to.x) + 4.0 - lo.x) / CELL) + 1
	var hg := int((maxf(from.z, to.z) + 4.0 - lo.y) / CELL) + 1
	var y := from.y
	var cache := {}
	var free_c := func(c: Vector2i) -> bool:
		if cache.has(c):
			return cache[c]
		var ok := _free_at(Vector3(lo.x + c.x * CELL, y, lo.y + c.y * CELL), radius, heights)
		cache[c] = ok
		return ok
	var cell_of := func(p: Vector3) -> Vector2i: return Vector2i(roundi((p.x - lo.x) / CELL), roundi((p.z - lo.y) / CELL))
	var s: Vector2i = cell_of.call(from)
	var g: Vector2i = cell_of.call(to)
	last_route_debug = {"s": s, "g": g, "g_free": free_c.call(g), "s_free": free_c.call(s), "w": w, "h": hg}
	if not free_c.call(g):                                   # (a spot close to a wall: free itself, its cell is not)
		if not _free_at(to, radius, heights):
			return []
		var near_g := g
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			if free_c.call(g + d) and _step_clear(Vector3(lo.x + (g + d).x * CELL, y, lo.y + (g + d).y * CELL), to, radius, heights):
				near_g = g + d
				break
		if near_g == g:
			return []
		g = near_g
	if not free_c.call(s):                                   # standing a hair inside something (a shelf edge): the nearest free cell round it
		var found_s := false
		for r in range(1, 6):
			for dx in range(-r, r + 1):
				for dz in range(-r, r + 1):
					var c := Vector2i(s.x + dx, s.y + dz)
					if not found_s and c.x >= 0 and c.y >= 0 and c.x < w and c.y < hg and free_c.call(c):
						s = c
						found_s = true
			if found_s:
				break
		if not found_s:
			return []
	var open := {s: 0.0}
	var cost := {s: 0.0}
	var came := {}
	var ok_found := false
	var it := 0
	while not open.is_empty() and it < 60000:
		it += 1
		var cur: Vector2i = s
		var best := INF
		for k in open:
			if open[k] < best:
				best = open[k]
				cur = k
		open.erase(cur)
		if cur == g:
			ok_found = true
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var nb: Vector2i = cur + d
			if nb.x < 0 or nb.y < 0 or nb.x >= w or nb.y >= hg or not free_c.call(nb):
				continue
			if d.x != 0 and d.y != 0 and (not free_c.call(Vector2i(cur.x + d.x, cur.y)) or not free_c.call(Vector2i(cur.x, cur.y + d.y))):
				continue
			var nc: float = cost[cur] + (1.414 if d.x != 0 and d.y != 0 else 1.0)
			if not cost.has(nb) or nc < cost[nb]:
				cost[nb] = nc
				came[nb] = cur
				open[nb] = nc + Vector2(nb - g).length() * 1.25
	last_route_debug["it"] = it
	last_route_debug["found"] = ok_found
	if not ok_found:
		return []
	var cells: Array = [g]
	while cells[0] != s and came.has(cells[0]):
		cells.push_front(came[cells[0]])
	var pts: Array = []
	for c in cells:
		pts.append(Vector3(lo.x + c.x * CELL, y, lo.y + c.y * CELL))
	pts[0] = from
	pts[pts.size() - 1] = to
	var out: Array = []
	var i := 0
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not _step_clear(pts[i], pts[j], radius, heights):
			j -= 1
		out.append(pts[j])
		i = j
	return out


func _actor(node: Node3D, kind: String) -> Dictionary:
	var a = world.animators.get(String(node.name)) if kind == "person" else null
	return {"node": node, "anim": a, "kind": kind, "radius": HOUND_R if kind == "hound" else PERSON_R, "heights": HEIGHTS_HOUND if kind == "hound" else HEIGHTS_PERSON,
		"done": true, "ok": true}


func _player_actor() -> Dictionary:
	return {"node": player, "anim": null, "kind": "player", "radius": PLAYER_R, "heights": HEIGHTS_PERSON, "done": true, "ok": true}


func _pos(a: Dictionary) -> Vector3:
	var n: Node3D = a["node"]
	return market.to_local(n.global_position) if a["kind"] == "player" else n.position


func _set_pos(a: Dictionary, p: Vector3) -> void:
	var n: Node3D = a["node"]
	if a["kind"] == "player":
		var w := ml(p)
		w.y = player.global_position.y
		player.global_position = w
		player.velocity = Vector3.ZERO
	else:
		n.position = Vector3(p.x, n.position.y, p.z)


## Walk an actor to `dest` (after the optional waypoints `via`): swept every frame with its own radius; fire-and-forget through `_go`, or awaited.
func _move(a: Dictionary, dest: Vector3, speed: float, via: Array = []) -> bool:
	var legs: Array = via.duplicate()
	legs.append(dest)
	for leg in legs:
		if not await _leg(a, leg, speed):
			return false
	return true


## A survivor runs its route with its own animator (a real run cycle at a real speed, following the floor); the route is swept for its size first and a stall is reported by the mover.
func _person_leg(a: Dictionary, to_local: Vector3, speed: float) -> bool:
	var wp := ml(to_local)
	var fy: float = mover.floor_at(wp.x, wp.z, wp.y)
	if fy != INF:
		wp.y = fy
	var ma: Dictionary = mover.actor(a["node"], a["anim"], "person")
	ma["radius"] = a["radius"]
	var anim = a["anim"]
	anim.set_mood("scared")
	var ok: bool = await mover.move(ma, wp, speed)
	if not ok and (_pos(a) - to_local).length() < 0.8:                # shoved aside in a doorway, a step away from it: there
		return true
	if not ok:
		_report("walk failed: %s towards %s" % [a["node"].name, str(to_local)])
	return ok


func _leg(a: Dictionary, to: Vector3, speed: float) -> bool:
	if a["kind"] == "person" and a["anim"] != null:
		return await _person_leg(a, to, speed)
	var n: Node3D = a["node"]
	var kind: String = a["kind"]
	var blocked := 0.0
	var pts: Array = _route(_pos(a), to, a["radius"], a["heights"])
	if pts.is_empty():
		_report("no route for %s to %s" % [n.name, str(to)])
		return false
	var idx := 0
	var anim = a["anim"]
	if anim != null:
		anim.free_walk = true
		anim.turn_to_face = true
		anim.set_mood("scared")
	if kind == "hound":
		c8._hplay(n, "Run", speed)
	var rerouted := 0
	while idx < pts.size():
		var cur: Vector3 = _pos(a)
		var tgt: Vector3 = pts[idx]
		var d: Vector3 = tgt - cur
		d.y = 0.0
		if d.length() < 0.08:
			idx += 1
			continue
		var dt := get_process_delta_time()
		var step: Vector3 = d.normalized() * minf(speed * dt, d.length())
		var nxt := cur + step
		if rerouted >= 3 and blocked > 0.5 or _step_clear(cur, nxt, a["radius"], a["heights"]):      # (three ways tried and a shoulder still on a door frame: past it. This loop never ended, and the player stood there for good)
			if rerouted < 3:
				blocked = 0.0
			_set_pos(a, nxt)
			if kind == "player":
				_look_rate = 4.5
				var la: Vector3 = nxt + d.normalized() * 2.0
				if idx < pts.size() - 1:
					la = nxt + (((pts[idx + 1] as Vector3) - nxt).normalized() * 0.5 + d.normalized() * 0.5).normalized() * 2.0      # anticipate the next segment
				var look_p := ml(Vector3(la.x, 1.5, la.z))
				_look_target = func() -> Vector3: return look_p
			elif kind == "hound":
				n.rotation.y = atan2(d.x, d.z)
			elif anim != null:
				anim.walk_speed = speed
				anim.walk_to([nxt + d.normalized() * 1.6], speed)
		else:
			blocked += dt
			if blocked > 0.5 and rerouted < 3:                  # something moved into the way (the shelf, a door leaf): a fresh route from here
				rerouted += 1
				blocked = 0.0
				pts = _route(_pos(a), to, a["radius"], a["heights"])
				idx = 0
				if pts.is_empty():
					_report("blocked for good: %s towards %s" % [n.name, str(to)])
					return false
		await Game.clock.frame
		if not running:
			return false
	if anim != null:
		anim.walk_to([])
	return true


func _go(a: Dictionary, dest: Vector3, speed: float, via: Array = []) -> void:
	a["done"] = false
	a["ok"] = false
	a["ok"] = await _move(a, dest, speed, via)
	a["done"] = true


func _all_done(list: Array) -> bool:
	for a in list:
		if not a["done"]:
			return false
	return true


func _near(a: Dictionary, p: Vector3, d := 0.35) -> bool:
	var c: Vector3 = _pos(a)
	return Vector2(c.x - p.x, c.z - p.z).length() < d


## Wait for a condition with a timeout; a timeout is REPORTED (never silently treated as success).
func _wait_until(label: String, cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await Game.clock.frame
		t += get_process_delta_time()
		if not running:
			return false
	if cond.call():
		return true
	_report("timeout: " + label)
	return false


func _report(msg: String) -> void:
	var r: Array = c9.report.get("failures", [])
	r.append("%s: %s" % [Phase.keys()[phase], msg])
	c9.report["failures"] = r
	push_warning("[evacuation] " + msg)


## An actor that did not arrive is walked again (fresh route); it is NEVER placed: if it still cannot, that is reported and the sequence goes on from where it stands.
func _recover(a: Dictionary, dest: Vector3) -> void:
	if _near(a, dest, 0.6):
		return
	var speed: float = RUN_PLAYER if a["kind"] == "player" else RUN_PERSON
	for i in 2:
		await _move(a, dest, speed)
		if _near(a, dest, 0.6):
			return
		await get_tree().create_timer(0.4, false).timeout
	_report("%s did not reach %s, stands at %s" % [a["node"].name, str(dest), str(_pos(a))])


# ================================================================ phases bookkeeping, speech, music
func _enter(p: int) -> void:
	phase = p
	var d: Dictionary = PHASES.get(p, {})
	st()["evac_phase"] = p
	print("[evacuation] ", Phase.keys()[p], " owns: ", d.get("actors", ""), " doors: ", d.get("doors", ""), " input: ", d.get("input", ""))


## Dialogue is queued and played one at a time (critical lines never overwrite each other); the callers keep moving while the subtitles run.
func _say(id: String) -> void:
	_speech.append(id)
	if not _speaking:
		_speak_loop()


func _speak_loop() -> void:
	_speaking = true
	while not _speech.is_empty() and running:
		while Dialogue.is_busy():
			await Game.clock.frame
		var id: String = _speech.pop_front()
		Dialogue.say(id, false, true)
		_mix(true)
		await Game.clock.frame
		while Dialogue.is_busy():
			await Game.clock.frame
		_mix(false)
	_speaking = false


## The danger music sits under speech: both loops dip while a line is on screen and come back after (a deliberate mix, not two loops at full).
func _mix(speech: bool) -> void:
	if _frenzy_player != null:
		var tw := create_tween()
		tw.tween_property(_frenzy_player, "volume_db", -22.0 if speech else -13.0, 0.25)
	Sfx.trim_music(-7.0 if speech else 0.0)


func _frenzy(on: bool) -> void:
	if on:
		Sfx.play_music(HOUND_MUSIC, true, -5.0, 0.6)
		if _frenzy_player == null:
			_frenzy_player = AudioStreamPlayer.new()
			_frenzy_player.stream = load(LAYER_MUSIC) as AudioStream
			_frenzy_player.volume_db = -13.0
			_frenzy_player.finished.connect(func():
				if _frenzy_player != null and _frenzy_player.has_meta("on"):
					_frenzy_player.play())
			add_child(_frenzy_player)
		_frenzy_player.set_meta("on", true)
		_frenzy_player.play()
	elif _frenzy_player != null:
		_frenzy_player.remove_meta("on")
		_frenzy_player.stop()
		Sfx.trim_music(0.0)


# ================================================================ the shelf
func shelf_set(s_: float) -> void:                      ## 0 = closed across the opening, 1 = open (slid east)
	_shelf_s = s_
	var sp: Node3D = c8._secure_pallet
	sp.position = Vector3(lerpf(AISLE_CLOSED_X, AISLE_OPEN_X, s_), 0.0, AISLE_Z)
	sp.rotation.y = 0.0


func spot(s_: float, who: String) -> Vector3:           ## the contact markers slide with the shelf: east end + 0.6
	var x := lerpf(AISLE_CLOSED_X, AISLE_OPEN_X, s_) + AISLE_HALF + 0.6
	return Vector3(x, 0.04, PLAYER_CLOSED.z if who == "player" else MARCUS_CLOSED.z)


## Marcus at his end of the shelves: he goes with them, on his feet.
func _marcus_along(s_: float, dt: float) -> void:
	if st().get("evac_marcus_down", false):
		return
	var a = world.animators.get("Marcus")
	var m: Node3D = c9.marcus
	var d: Vector3 = (spot(s_, "marcus") - m.position) * Vector3(1, 0, 1)
	m.position += d.limit_length(2.4 * dt)
	if a != null:
		a.free_walk = true
		a.face_towards(c8._secure_pallet.global_position)


## The shelves by hand, from share `a` to share `b` of their way (0 = across the opening, 1 = open), Marcus at the other corner. `key`: "S" pulls, "W" pushes.
func _work_shelf(a: float, b: float, key: String, title: String, catches: Array, metres: float) -> void:
	_look_target = Callable()
	if auto:
		VeilPushTask.auto = true
	await VeilPushTask.run(world, {"thing": c8._secure_pallet, "key": key, "keep": true, "len": metres, "title": title, "catches": catches,
		"pose": func(s: float, rock: float):
			shelf_set(lerpf(a, b, s))
			c8._secure_pallet.rotation.y = rock * 0.5
			_share = 1.0 - lerpf(a, b, s) if b < a else 0.0,
		"feet": func(s: float) -> Vector3: return ml(spot(lerpf(a, b, s), "player")), "look_at": _shelf_hands if key == "S" else func() -> Vector3: return _shelf_hands().lerp(c9.marcus.global_position + Vector3(0, 1.0, 0), 0.3),
		"tick": func(dt: float, s: float): if key == "S": _marcus_along(lerpf(a, b, s), dt)})
	shelf_set(b)
	_own_player(true)


func _shelf_hands() -> Vector3:
	return ml(c8._secure_pallet.position + Vector3(AISLE_HALF - 0.25, 0.95, 0.15))      # the hands on the shelf east end


# ================================================================ doors: arrive, open, passable, cross, clear, close
func _claim(door: String, owner_phase: int) -> bool:
	if _door_owner.has(door) and _door_owner[door] != owner_phase:
		_report("door %s already owned by %s" % [door, Phase.keys()[_door_owner[door]]])
		return false
	_door_owner[door] = owner_phase
	return true


func _release(door: String) -> void:
	_door_owner.erase(door)


func _rear_open_xf() -> Transform3D:
	var bd: Node3D = p4.its.get("back_door")
	var base: Transform3D = p4._base["back"]
	var d: float = world._toward_deg(bd, 88.0, ml(Vector3(8.0, 1.0, 16.4)))
	return Transform3D(base.basis * Basis(Vector3.UP, deg_to_rad(d)), base.origin)


func _rear_passable() -> bool:
	var bd: Node3D = p4.its.get("back_door")
	var base: Transform3D = p4._base["back"]
	return Quaternion(base.basis).angle_to(Quaternion(bd.transform.basis)) > deg_to_rad(70.0)


func _open_rear() -> void:
	_claim("rear", phase)
	var bd: Node3D = p4.its.get("back_door")
	var pal: Node3D = p4._pallets.get("back")
	if pal:
		pal.position = c9.BACK_PALLET_SHOVED
		pal.rotation.y = 0.9
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(bd, "transform", _rear_open_xf(), 0.5)
	Sfx.play("door_open", ml(REAR_DOOR), -2.0, 0.9)
	await tw.finished
	await _wait_until("rear exit passable", _rear_passable, 1.0)


func _close_rear() -> void:
	var bd: Node3D = p4.its.get("back_door")
	var base: Transform3D = p4._base["back"]
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(bd, "transform", base, 0.5)
	Sfx.play("door_close", ml(REAR_DOOR), 2.0, 0.7)
	await tw.finished
	p4._play("impact", ml(REAR_DOOR + Vector3(0, 0.9, -0.5)), 6.0)
	_release("rear")


func _staff() -> Interactable:
	return p4.its.get("INT_Door_Staff")


func _staff_passable() -> bool:
	var sd: Interactable = _staff()
	if sd == null or sd.target == null:
		return true
	return Quaternion(sd._base.basis).angle_to(Quaternion(sd.target.transform.basis)) > deg_to_rad(sd.open_deg) * 0.8


func _open_staff() -> void:
	_claim("staff", phase)
	var sd: Interactable = _staff()
	if sd == null:
		return
	sd.set_open(true)
	Sfx.play("door_open", ml(STAFF_DOOR + Vector3(0, 1.0, 0)), -2.0, 0.9)
	await get_tree().create_timer(sd.anim_time + 0.05, false).timeout
	await _wait_until("staff door passable", _staff_passable, 1.0)


## The staff door may close only when no actor is inside its leaf's swing (a 1.0 m arc round the doorway).
func _clear_of_staff(actors: Array) -> bool:
	for a in actors:
		var p: Vector3 = _pos(a)
		if p.z < 15.4 + a["radius"] + 0.05:                 # the leaf sweeps z 14.2..15.4 on the corridor side: everybody is beyond it
			return false
	return true


func _close_staff(actors: Array) -> void:
	await _wait_until("actors clear of the staff leaf", func(): return _clear_of_staff(actors), 3.0)
	var sd: Interactable = _staff()
	if sd:
		sd.set_open(false)
		Sfx.play("door_close", ml(STAFF_DOOR + Vector3(0, 1.0, 0.6)), 0.0, 0.8)
		await get_tree().create_timer(sd.anim_time + 0.05, false).timeout
		p4._play("impact", ml(STAFF_DOOR + Vector3(0, 1.0, -0.4)), 5.0)
	_release("staff")


# ================================================================ the sequence
func start() -> void:
	if running:
		return
	running = true
	_enter(Phase.PREP)
	_own_player(true)                                   # synchronously: the call that ends the last conversation made this call
	hud.set_marker(null, "")
	hud.set_hint("")
	world.end_conversation()
	for n in [c9.eddie, c9.marcus, c9.ruth, c9.sarah].filter(func(q): return not VeilWho.gone(String(q.name))):
		var a = world.animators.get(String(n.name))
		if a:
			a.set_mood("scared")
	if c8._blocker:
		c8._blocker.collision_layer = 0
	shelf_set(0.0)
	var staff := _staff()
	if staff:
		staff.collision_layer = 0
		if staff.is_open:
			staff.set_open(false, true)
	_burst_done = false
	_watch_done.clear()
	_door_owner.clear()
	world.save()                                        # safe checkpoint before the sequence
	await _warning()
	await _approach()
	await _pull_phase()
	await _evacuate_and_david()
	await _return_to_push()
	await _push_back()
	var helped := await _marcus_attack_and_choice()
	var saved := false
	if helped:
		_enter(Phase.SAVED)
		saved = await _rescue()
	if saved:
		await _saved_finish()
	else:
		await _lost()
	await _staff_exit(saved)
	await _rear_exit(saved)
	await _regroup(saved)


func _warning() -> void:
	_enter(Phase.WARNING)
	_frenzy(true)
	_spawn_hounds()                                              # far out in the mist; nobody has turned to the glass yet
	_look(ml(Vector3(2.0, 1.5, 6.0)), 6.0, false)
	for k in 3:
		p4._play("impact", ml(Vector3(-14.0 + k * 9.0, 2.0, -9.0)), -10.0 + k * 2.0)
		if k == 1:
			for i in 3:
				_charge_the_glass(i)
		await get_tree().create_timer(0.7 + k * 0.3, false).timeout
	p4._play("scrape", ml(Vector3(0.0, 1.0, 0.4)), 2.0)
	p4._flicker_burst(1.0)
	_say("c9_warning")
	await _look(ml(Vector3(0.0, 1.0, -1.0)), 6.0)                 # the front glass: out of the mist, three of them, straight at it
	VeilSceneGaze.mark(world, "c9_glass", ml(Vector3(0.0, 1.0, 0.0)))
	await _wait_until("they are at the glass", func(): return _glass_hits >= 3, 6.0)
	await get_tree().create_timer(0.8, false).timeout


func _spawn_hounds() -> void:
	for h in c9.hounds:
		if is_instance_valid(h):
			h.queue_free()
	c9.hounds.clear()
	_drives.clear()
	_glass_hits = 0
	for i in 3:
		var at: Vector3 = MIST_SPAWNS[i]
		for x in [0.0, 9.0, -9.0, 18.0, -18.0, 27.0, -27.0]:         # (where nobody is looking)
			if not world.on_screen(ml(at + Vector3(x, 0, 0))):
				at.x += x
				break
		var h: Node3D = c8._make_hound(at)
		h.name = "C9_Hound_%s" % ["A", "B", "C"][i]
		h.rotation.y = 0.0
		c9.hounds.append(h)
		_drives.append(VeilSiegeHound.of(world, h))
	hound_a = c9.hounds[0]
	hound_b = c9.hounds[1]
	hound_c = c9.hounds[2]
	c9.hound_in = hound_c
	_assault_on = true


var _glass_hits := 0


func _drive(h: Node3D) -> VeilSiegeHound:
	return VeilSiegeHound.of(world, h) if h != null and is_instance_valid(h) and not h.is_queued_for_deletion() else null


func _w(pts: Array) -> Array:
	return pts.map(func(p): return ml(p))


## Straight at the glass, and at it again, each from its own side, until it gives.
func _charge_the_glass(i: int) -> void:
	var d: VeilSiegeHound = _drives[i]
	var at: Vector3 = FRONT_SPAWNS[i]
	var x: float = at.x
	var s := signf(x) if absf(x) > 0.1 else 1.0
	await d.run(_w([Vector3(x, 0, -4.4)]), 6.8 - 0.3 * i, true)
	if not _assault_on or not d.alive():
		return
	d.maul({"at": ml(at), "to": ml(Vector3(x * 0.4, 0, 3.0)), "from": _w([Vector3(x + s * 0.9, 0, -3.2), Vector3(x + s * 0.7, 0, -5.4), Vector3(x - s * 0.1, 0, -5.6), Vector3(x, 0, -4.2)]), "speed": 5.4 + 0.3 * i, "snaps": 1,
		"hit": func():
			_glass_hits += 1
			p4._play("impact", ml(Vector3(x, 1.0, 0.2)), 4.0)
			if i == 1:
				p4._play("scrape", ml(Vector3(x, 0.8, 0.4)), 0.0)
			if phase == Phase.PULL:
				world._shake(player.camera, 0.18, 0.012)})


func _david() -> Node3D:
	if not Game.has_flag("ch8_temp_survivor_saved") or Game.has_flag("ch9_clerk_dead"):
		return null
	var n: Node3D = c8.temp
	return n if n != null and is_instance_valid(n) else null


func _approach() -> void:
	_enter(Phase.APPROACH)
	var injured_serious: bool = String(c9._injured()) == "serious"
	var pa := _player_actor()
	var ma := _actor(c9.marcus, "person")
	var ea := _actor(c9.eddie, "person")
	var with_rs := VeilWho.rs()                                 # (who.gd: without them Eddie is the hurt one)
	var ra := _actor(c9.ruth, "person") if with_rs else {}
	var sa := _actor(c9.sarah, "person") if with_rs else ea
	var few: Array = [ma, ea, ra, sa] if with_rs else [ma, ea]
	var dn := _david()
	var da: Dictionary = {}
	if dn != null and world.animators.has("Survivor"):
		da = _actor(dn, "person")
	for a in few:
		c5._reparent(a["node"], market)
	# the assault instructions are spoken ONCE, as the movement begins
	_say("c9_front_assault")
	# Sarah rises first and only moves when she is up; she runs with a limp (worse when the injury is serious)
	var sar = sa["anim"]
	if sar:
		sar.set_downed("")
		sar.limp = 1.0 if injured_serious else 0.7
	_go(ma, MARCUS_CLOSED, RUN_PERSON)
	if with_rs:
		_go(ea, Q_EDDIE, RUN_PERSON)
		_go(ra, Q_RUTH, RUN_PERSON)
	if not da.is_empty():
		var dan = da["anim"]
		if dan:
			dan.set_downed("")
			dan.limp = 0.9                                        # David is hurt: he gets up and runs, badly
		_rise_then_go(da, DAVID_FREEZE, 3.4)
	_rise_then_go(sa, Q_SARAH if with_rs else Q_EDDIE, 2.8 if injured_serious else 3.4)
	# the player's own legs: to the end of the shelves. Whoever stands there and stares is led
	await _free("RUN TO MARCUS - THE SHELVES AT THE BACK DOOR", PLAYER_CLOSED, func(): return _player_near(PLAYER_CLOSED, 1.5), 14.0)
	_go(pa, PLAYER_CLOSED, RUN_PLAYER)
	var group: Array = [pa] + few
	if not da.is_empty():
		group.append(da)
	await _wait_until("approach arrivals", func(): return _all_done(group), 20.0)
	var dests := {"Marcus": MARCUS_CLOSED, "Eddie": Q_EDDIE, "Ruth": Q_RUTH, "Sarah": Q_SARAH}
	for a in few:
		await _recover(a, dests[String(a["node"].name)])
	if not da.is_empty():
		await _recover(da, DAVID_FREEZE)
	await _recover(pa, PLAYER_CLOSED)
	# stopped, facing the shelf, hand contact ready
	for a in [ma]:
		if a["anim"]:
			a["anim"].walk_to([])
			a["anim"].face_towards(c8._secure_pallet.global_position)
	for a in few.slice(1):
		if a["anim"]:
			a["anim"].face_towards(ml(Vector3(8.4, 1.0, 14.0)))
	if not da.is_empty() and da["anim"]:
		da["anim"].face_towards(ml(Vector3(0.0, 1.0, 1.0)))
	await _look(func() -> Vector3: return _shelf_hands(), 7.0)
	await _wait_until("facing the shelf", func(): return _look_error() < 0.12, 1.5)
	await get_tree().create_timer(0.3, false).timeout


func _rise_then_go(a: Dictionary, dest: Vector3, speed: float) -> void:
	a["done"] = false
	await get_tree().create_timer(1.3, false).timeout                 # the rise completes before any locomotion
	while a["anim"] != null and a["anim"].getting_up() and running:
		await Game.clock.frame
	a["ok"] = await _move(a, dest, speed)
	a["done"] = true


func _pull_phase() -> void:
	_enter(Phase.PULL)
	await _work_shelf(0.0, 1.0, "S", "PULL THE SHELVES OFF THE DOOR", [0.34, 0.7], 2.5)
	shelf_set(1.0)


## A door opens as the first runner comes up to it (open in time, nobody waits at it); the doors' own leaves are opened by `_open_rear` / `_open_staff`.
func _door_watch(door: String, actors: Array, dist: float) -> void:
	if _watch_done.get(door, false):
		return
	_watch_done[door] = false
	var center: Vector3 = REAR_DOOR if door == "rear" else STAFF_DOOR
	while running and not _watch_done.get(door, false):
		for a in actors:
			var p: Vector3 = _pos(a)
			if Vector2(p.x - center.x, p.z - center.z).length() < dist:
				_watch_done[door] = true
				if door == "rear":
					await _open_rear()
				else:
					await _open_staff()
				return
		await Game.clock.frame


func _evacuate_and_david() -> void:
	_enter(Phase.EVACUATE_AND_WALT)
	var injured_serious: bool = String(c9._injured()) == "serious"
	var ea := _actor(c9.eddie, "person")
	var with_rs := VeilWho.rs()
	var ra := _actor(c9.ruth, "person") if with_rs else {}
	var sa := _actor(c9.sarah, "person") if with_rs else ea
	var out: Array = c9.OUT_WAIT
	c9._out_waiting = VeilWho.here(["Eddie", "Ruth", "Sarah"])
	_say("c9_pass_through")
	_watch_done.erase("rear")
	_door_watch("rear", [ea, ra, sa] if with_rs else [ea], 4.2)                     # the rear exit opens as the first of them reaches it
	# one at a time through the opening, running; the others wait their turn
	_go(ea, out[0], RUN_PERSON if with_rs else (3.0 if injured_serious else 3.6), [OPENING_APPROACH, OPENING_CLEAR, REAR_INSIDE])
	_look(func() -> Vector3: return ea["node"].global_position + Vector3(0, 1.2, 0) if _pos(ea).z < 14.2 else ml(Vector3(9.2, 1.2, 12.6)), 4.0, false)
	var pa := _player_actor()
	var ma := _actor(c9.marcus, "person")
	var with_david := _david() != null
	if with_david:                                              # he is still coming: the two at the shelves go to meet him
		_go(pa, RECOIL_OPEN, 3.0)
		_go(ma, Vector3(13.2, 0.04, 12.45), RUN_PERSON, [VIEW_ROUTE[0]])
	await _wait_until("Eddie through the opening", func(): return _pos(ea).z > OPENING_CLEAR.z, 8.0)
	if with_rs:
		_go(ra, out[1], RUN_PERSON, [OPENING_APPROACH, OPENING_CLEAR, REAR_INSIDE])
		await _wait_until("Ruth through the opening", func(): return _pos(ra).z > OPENING_CLEAR.z, 8.0)
		_go(sa, out[2], 2.8 if injured_serious else 3.4, [OPENING_APPROACH, OPENING_CLEAR, REAR_INSIDE])
	await _wait_until("at the shelves", func(): return pa["done"] and ma["done"], 8.0)
	# the front doors give
	await _front_burst()
	if with_david:
		await _david_attack()
	await _wait_until("queue clear of the opening", func(): return _pos(sa).z > OPENING_CLEAR.z + 0.5, 20.0)


var _burst_done := false


## The front doors burst and they come in at a run, one behind the other.
func _front_burst() -> void:
	_assault_on = false
	c5._set_doors(true)
	c5.doors_smashed = true                                      # (Chapter 6's own tick pulled them shut again behind the player's back: the Hounds never got in)
	_look(ml(Vector3(4.0, 1.0, 5.6)), 5.0, false)
	p4._play("impact", ml(Vector3(0.0, 1.0, 0.3)), 9.0)
	c8._dust(ml(Vector3(0.0, 2.4, 0.3)), 34)
	world._shake(player.camera, 0.4, 0.04)
	Sfx.jumpscare("burst")
	for i in 3:
		_storm_in(i)
	await get_tree().create_timer(0.9, false).timeout
	_burst_done = true


func _storm_in(i: int) -> void:
	var d: VeilSiegeHound = _drives[i]
	d.stop()
	await get_tree().create_timer(0.35, false).timeout           # (the leaves fly apart first)
	if not d.alive():
		return
	var h := d.h
	await d.run(_w([Vector3([-0.9, 0.0, 0.9][i], 0.0, -2.2 - 0.9 * i)]), 5.4, true)
	if _assault_on or not d.alive() or not running:
		return
	var go := _w(INSIDE_DOORS)
	if i == 2:                                                  # the third: down the east side, for the two at the shelves
		await d.run(go + _w([Vector3(12.4, 0.04, 6.1), Vector3(13.2, 0.04, 8.4)]), 6.4, true)
		_c_free = true
		if d.alive() and (not _c_engaged or _covering):                         # its moment has not come: the counter's end stands in its way, it goes round and round it
			d.maul({"at": ml(Vector3(12.6, 0.04, 9.2)), "to": ml(Vector3(13.4, 0.04, 13.0)), "from": _w([Vector3(11.4, 0.04, 8.8), Vector3(10.6, 0.04, 7.4), Vector3(12.0, 0.04, 6.6), Vector3(12.9, 0.04, 7.4)]), "speed": 5.6, "snaps": 1})
	elif _david() != null:
		await d.run(go + _w([Vector3(8.9, 0.04, 6.1), Vector3(9.3, 0.04, 8.6)]), 6.6 - 0.25 * i, true)
		h.set_meta("in", true)
	else:
		await d.run(go + _w([Vector3(8.9, 0.04, 6.1), Vector3(9.2, 0.04, 9.0)]), 6.6 - 0.25 * i, true)
		_at_the_gap(i)


## At what stands between them and the people behind it: one with its head in the gap that is left, one at the face of the shelves.
func _at_the_gap(i: int) -> void:
	var d := _drive(c9.hounds[i])
	if d == null or not running:
		return
	var hit := func() -> void:
		p4._play("impact", ml(c8._secure_pallet.position + Vector3(-1.0, 0.8, -0.5)), 3.0)
		var live := VeilPushTask.live
		if live != null and is_instance_valid(live) and i == 0 and live.share > 0.25 and not live.has_meta("hit%d" % int(live.share * 2.0)):
			live.set_meta("hit%d" % int(live.share * 2.0), true)
			live.shove_back(0.08)
	d.stop()
	if not await d.run(_w(_route_or(d.h.position, Vector3(8.7, 0.04, 11.0) if i == 0 else Vector3(5.0, 0.04, 12.6))), 6.0, true) or phase >= Phase.STAFF_EXIT:
		return
	if i == 0:
		d.maul({"at": ml(Vector3(7.7, 0.04, 12.35)), "to": ml(Vector3(8.0, 0.04, 14.2)), "from": _w([Vector3(8.7, 0.04, 11.0), Vector3(8.9, 0.04, 9.6), Vector3(9.5, 0.04, 9.4), Vector3(8.9, 0.04, 10.8)]), "hit": hit})
	else:
		d.maul({"at": ml(Vector3(6.2, 0.04, 12.75)), "to": ml(Vector3(7.6, 0.04, 13.5)), "from": _w([Vector3(5.0, 0.04, 12.6), Vector3(3.0, 0.04, 12.5), Vector3(2.6, 0.04, 12.9), Vector3(4.4, 0.04, 12.9)]), "hit": hit})


## David (only when the player saved him in the previous chapter) is hurt and cannot run: two of them take him by the ankles in front of the player and drag him the whole way back, out of the front.
func _david_attack() -> void:
	var dn := _david()
	if dn == null:
		return
	var da = world.animators.get("Survivor")
	_say("c9_david_freeze")
	_look(func() -> Vector3: return dn.global_position + Vector3(0, 0.9 if da == null or da.downed == "" else 0.4, 0), 4.0, false)
	if da:
		da.limp = 0.9
		world.npc_walk("Survivor", dn.position + Vector3(1.6, 0, 0.5), 1.4)      # on his bad leg, towards them
	var d1 := _drive(hound_a)
	var d2 := _drive(hound_b)
	await _wait_until("the first of them has David", func(): return hound_a.has_meta("in"), 6.0)
	await d1.run([dn.global_position + (hound_a.global_position - dn.global_position).normalized() * 2.2], 6.6, true)
	await d1.leap(dn.global_position + (hound_a.global_position - dn.global_position).normalized() * 1.1, 0.22)
	Game.set_flag("ch9_clerk_dead")
	_say("c9_clerk_taken")
	Sfx.play("hurt", dn.global_position + Vector3(0, 1.3, 0), 6.0, 1.3)
	Sfx.jumpscare("hound")
	p4._play("impact", dn.global_position + Vector3(0, 1.0, 0), 2.0)
	world._shake(player.camera, 0.3, 0.03)
	if da:
		da.walk_to([])
		da.limp = 0.0
		da.set_downed("drag")                                    # on his face, clawing at the floor
	var ankle := func(b: String) -> Vector3: return c8._bone_at("Survivor", b)
	var fwd := func(a: float) -> Vector3: return ((da.body_forward() if da else Vector3.RIGHT) as Vector3).rotated(Vector3.UP, a)
	d1.seize(ankle.bind("LeftFoot"), fwd.bind(-0.5))
	await d2.run([dn.global_position - (fwd.call(0.5) as Vector3) * 1.9], 6.0)
	d2.seize(ankle.bind("RightFoot"), fwd.bind(0.5))
	await get_tree().create_timer(0.5, false).timeout
	var here := dn.position
	var w := d1.tow(dn, _w([here] + LANE_OUT.map(func(p): return Vector3(p.x, here.y, p.z))), 1.75, da)
	_take_out(dn, w, [d1, d2])
	await get_tree().create_timer(2.4, false).timeout


## Dragged out of the store by those that have hold of him, screaming, until nobody can see him; then they come back for more.
func _take_out(victim: Node3D, w: Dictionary, who: Array) -> void:
	var t := 0.0
	while is_instance_valid(victim) and running and not w["ended"] and (victim.position.z > 4.6 or world.on_screen(victim.global_position)):
		await Game.clock.frame
		t += get_process_delta_time()
		if t > 2.2:
			t = 0.0
			Sfx.play("hurt", victim.global_position + Vector3(0, 0.6, 0), 1.0, randf_range(1.15, 1.4))
	if not is_instance_valid(victim):
		return
	victim.visible = false
	for d in who:
		if d.alive():
			d.holding = false
			d._tow = {}
	if running and phase < Phase.REAR_EXIT:
		await get_tree().create_timer(0.6, false).timeout
		for i in who.size():
			if who[i].alive() and running and phase < Phase.STAFF_EXIT:
				_come_back(who[i], i)


func _come_back(d: VeilSiegeHound, i: int) -> void:
	await d.run(_w([Vector3(3.2, 0.04, 6.0 + 0.4 * i), Vector3(8.9, 0.04, 6.1), Vector3(9.2, 0.04, 9.0)]), 6.0 - 0.3 * i, true)
	if d.alive() and running and phase < Phase.STAFF_EXIT:
		_at_the_gap(c9.hounds.find(d.h) if c9.hounds.find(d.h) < 2 else 0)


func _line_clear(from_w: Vector3, to_w: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from_w, to_w, 1)
	q.exclude = [player.get_rid()]
	return _space().intersect_ray(q).is_empty()


func _return_to_push() -> void:
	_enter(Phase.RETURN_TO_PUSH)
	var pa := _player_actor()
	var ma := _actor(c9.marcus, "person")
	var ea := _actor(c9.eddie, "person")
	var cleared: bool = _pos(ea).z > OPENING_CLEAR.z - 0.5
	if not cleared:
		_report("Eddie had not cleared the opening before the return shove")
	_say("c9_push_back")
	_go(ma, GUARD[0], 4.4)                                        # Marcus does not push this time: he stands before the player with the gun
	if not _near(pa, PLAYER_OPEN, 0.3):
		_go(pa, PLAYER_OPEN, 3.6)
	await _wait_until("both at their places", func(): return pa["done"] and ma["done"], 12.0)
	await _recover(pa, PLAYER_OPEN)
	await _recover(ma, GUARD[0])
	_gun = VeilNpcGun.of(world, "Marcus")
	_covering = true
	_cover()
	await _look(func() -> Vector3: return _shelf_hands(), 7.0)


## Where Marcus stands while the shelves go back: beside the player, further along as the gap closes, between them and what is in the store.
const GUARD := [Vector3(13.5, 0.04, 12.35), Vector3(12.9, 0.04, 12.3), Vector3(12.4, 0.04, 12.3)]
const RUNS := [Vector3(10.7, 0.04, 9.6), Vector3(9.6, 0.04, 11.2), Vector3(12.9, 0.04, 8.6)]           ## where each of them comes at him from
var _gun: VeilNpcGun = null
var _covering := false
var _share := 0.0                         ## how far the shelves are back


## The whole way in one go, by the player alone, while the shots go off beside them.
func _push_back() -> void:
	_enter(Phase.PUSH_BACK)
	await _wait_until("the first of them shot at", func(): return _gun == null or _gun.shots > 0, 4.0)
	await _work_shelf(1.0, 0.0, "W", "SHOVE THE SHELVES BACK ACROSS", [0.36, 0.72], 3.4)
	Sfx.play("door_close", ml(Vector3(AISLE_CLOSED_X, 1.0, AISLE_Z)), 2.0, 0.7)
	p4._play("impact", ml(Vector3(AISLE_CLOSED_X - 1.5, 1.0, AISLE_Z - 0.8)), 6.0)
	_covering = false


## Marcus keeps them off: whichever is free comes at him, he takes aim, fires when it is nearly on him; it is thrown back and goes round for another run.
func _cover() -> void:
	var m: Node3D = c9.marcus
	var a = world.animators.get("Marcus")
	if a == null or _gun == null:
		return
	_c_engaged = true
	a.free_walk = true
	a.set_mood("scared")
	var k := 0
	while _covering and running and _share < 0.93:
		var d: VeilSiegeHound = null
		for i in 3:                                              # the next in turn that has nobody in its jaws and is in the store
			var q := _drive([hound_c, hound_a, hound_b][(k + i) % 3])
			if q != null and not q.holding and q._tow.is_empty() and q.h.position.z > 5.0 and (_c_free or q.h != hound_c):
				d = q
				break
		k += 1
		if d == null:
			await get_tree().create_timer(0.3, false).timeout
			continue
		var h := d.h
		_gun.aim(func() -> Vector3: return h.global_position + Vector3(0, 0.75, 0) if is_instance_valid(h) else m.global_position + a.body_forward() * 3.0)
		d.stop()
		var from: Vector3 = RUNS[k % 3]
		c8._bark(h.global_position + Vector3(0, 0.8, 0))
		if not await d.run(_w(_route_or(h.position, from)), 6.2, true) or not running:
			continue
		var gap := func() -> float: return ((h.position - m.position) * Vector3(1, 0, 1)).length()
		d.run(_w([m.position + ((h.position - m.position) * Vector3(1, 0, 1)).normalized() * 1.9]), 6.2, true)
		var t := 0.0
		while running and d.alive() and float(gap.call()) > 3.1 and t < 2.0:
			await Game.clock.frame
			t += get_process_delta_time()
		_gun.shoot()
		c8._dust(h.global_position + Vector3(0, 0.6, 0), 8)
		await d.let_go()                                         # a yelp, thrown back
		_again(d)
		var g := mini(int(_share * 3.0), 2)
		if (GUARD[g] - m.position).length() > 0.3 and _covering:
			_gun.lower()
			world.npc_walk("Marcus", GUARD[g], 2.2)
			await get_tree().create_timer(0.55, false).timeout
		else:
			await get_tree().create_timer(0.25, false).timeout


## Beaten back, it goes round and at whatever it was at before.
func _again(d: VeilSiegeHound) -> void:
	var i: int = c9.hounds.find(d.h)
	if i == 2:
		d.maul({"at": ml(Vector3(12.6, 0.04, 9.2)), "to": ml(Vector3(13.4, 0.04, 13.0)), "from": _w([Vector3(11.4, 0.04, 8.8), Vector3(10.6, 0.04, 7.4), Vector3(12.0, 0.04, 6.6), Vector3(12.9, 0.04, 7.4)]), "speed": 5.6, "snaps": 1})
	else:
		_at_the_gap(i)


var _marcus_tow := {}


## The shelves are shut, and the gun is empty. A Hound (C) takes Marcus: it has his ankle and pulls him away. The view follows, the player falls back; the choice.
func _marcus_attack_and_choice() -> bool:
	_enter(Phase.MARCUS_ATTACK)
	st()["evac_marcus_down"] = true
	c9.report["pin_runs"] += 1
	var m: Node3D = c9.marcus
	var a = world.animators.get("Marcus")
	var dc := _drive(hound_c)
	_c_engaged = true
	dc.stop()
	var both := func() -> Vector3: return (m.global_position + Vector3(0, 1.1, 0)).lerp(hound_c.global_position + Vector3(0, 0.6, 0), 0.4) if is_instance_valid(hound_c) else m.global_position
	_look(both, 5.0, false)
	_go(_player_actor(), RECOIL, 2.6)                              # the player steps back from the end of the shelves
	c8._bark(hound_c.global_position + Vector3(0, 0.8, 0))
	if _gun != null:
		_gun.aim(func() -> Vector3: return hound_c.global_position + Vector3(0, 0.7, 0) if is_instance_valid(hound_c) else m.global_position + Vector3.FORWARD * 3.0)
	await dc.run(_w(_route_or(hound_c.position, RUNS[0])), 6.2, true)
	dc.run(_w([m.position + ((hound_c.position - m.position) * Vector3(1, 0, 1)).normalized() * 2.3]), 5.6, true)
	if _gun != null:
		_say("c9_marcus_empty")
		_gun.dry()
		await get_tree().create_timer(0.22, false).timeout
		_gun.dry()
	await _wait_until("it is on him", func(): return ((hound_c.position - m.position) * Vector3(1, 0, 1)).length() < 2.5, 1.5)
	var at := func() -> Vector3: return m.global_position + ((hound_c.global_position - m.global_position) * Vector3(1, 0, 1)).normalized() * 1.1
	await dc.leap(at.call(), 0.22)
	_say("c9_marcus_grabbed")                                   # contact
	Sfx.jumpscare("hound")
	world._shake(player.camera, 0.35, 0.04)
	Sfx.play("hurt", m.global_position + Vector3(0, 1.3, 0), 6.0, 1.0)
	p4._play("impact", m.global_position + Vector3(0, 1.0, 0), 2.0)
	if _gun != null:
		_gun.drop()
		_gun = null
	if a:
		a.walk_to([])
		a.free_walk = true
		a.set_downed("drag")
	dc.seize(func() -> Vector3: return c8._bone_at("Marcus", "LeftFoot"), func() -> Vector3: return a.body_forward() if a else Vector3.RIGHT)
	await get_tree().create_timer(0.35, false).timeout
	_marcus_tow = dc.tow(m, _w([m.position, Vector3(11.7, m.position.y, 12.1), Vector3(MARCUS_DOWN.x, m.position.y, MARCUS_DOWN.z)] + LANE_OUT.map(func(p): return Vector3(p.x, m.position.y, p.z))), 1.5, a)
	_look(func() -> Vector3: return m.global_position + Vector3(0, 0.45, 0), 5.0, false)
	await _wait_until("Marcus down", func(): return m.position.x < MARCUS_DOWN.x + 1.1 or float(_marcus_tow["at"]) > 2.6, 5.0)
	_marcus_tow["rate"] = 0.16                                   # he has hold of the foot of a shelf: it does not get on
	await _wait_until("player at the recoil spot", func(): return _near(_player_actor(), RECOIL, 0.4), 3.0)
	if not _line_clear(player.camera.global_position, m.global_position + Vector3(0, 0.5, 0)):
		_report("the pinned Marcus is not in view from the recoil spot")
	await _wait_until("camera settled on Marcus", func(): return _look_error() < 0.12, 1.5)
	VeilSceneGaze.mark(world, "c9_marcus_down", m.global_position + Vector3(0, 0.5, 0))
	while _speaking or Dialogue.is_busy():                       # let the line finish: the player gets the whole window
		await Game.clock.frame
	_enter(Phase.CHOICE)
	# the choice itself (no timer, no key to hit): go back for him or keep running
	hud.set_hint("")
	var idx: int = await p4.choice.ask("MARCUS IS DOWN", ["Go back for Marcus", "Keep running - leave him"], player)
	st()["marcus_choice"] = "help" if idx == 0 else "leave"
	return idx == 0


## A way round what stands there for a Hound (market-local), or straight on where there is none to be found.
func _route_or(from: Vector3, to: Vector3) -> Array:
	var y := to.y
	var r := _route(Vector3(from.x, y, from.z), to, 0.3, HEIGHTS_HOUND)
	return r if not r.is_empty() else [to]


## Back for him: the player runs, it pulls him on meanwhile; then the tug-of-war. Too slow, or let go: he is gone.
func _rescue() -> bool:
	var pa := _player_actor()
	var m: Node3D = c9.marcus
	var a = world.animators.get("Marcus")
	_marcus_tow["rate"] = 0.34
	var by_him := func() -> bool:
		var hands: Vector3 = m.position + (market.global_basis.inverse() * (a.body_forward() as Vector3) if a else Vector3.ZERO) * 1.2
		var p := _pos(pa)
		return Vector2(p.x - hands.x, p.z - hands.z).length() < 1.3 or Vector2(p.x - m.position.x, p.z - m.position.z).length() < 1.3
	if not await _free("RUN TO MARCUS - PULL HIM FREE", MARCUS_DOWN + Vector3(0.8, 0, 0.2), by_him, 9.0):
		if not auto:
			return false
		await _move(pa, Vector3(m.position.x + 1.9, 0.04, m.position.z + 0.4), 4.0)
	_look(func() -> Vector3: return m.global_position + Vector3(0, 0.4, 0), 6.0, false)
	var from: float = _marcus_tow["at"]
	_marcus_tow["want"] = from
	return await c8._tug("CLICK RAPIDLY  -  PULL MARCUS FREE!", 8.0, func(pr: float): _marcus_tow["want"] = maxf(from + 0.5 - 1.3 * pr, 0.0))


## The rescue worked: the Hound is off him, Marcus gets up; it comes again, at the player, and is kicked away. The shelves are shut already: they run.
func _saved_finish() -> void:
	var ma := _actor(c9.marcus, "person")
	var a = ma["anim"]
	var dc := _drive(hound_c)
	_say("c9_marcus_saved")
	world._shake(player.camera, 0.25, 0.035)
	p4._play("impact", hound_c.global_position + Vector3(0, 0.8, 0), 2.0)
	Game.flags.erase("ch9_marcus_lost")
	Game.set_flag("ch9_marcus_saved")
	st()["marcus_outcome"] = "survived"
	if a:
		a.set_downed("back")
	await dc.let_go()
	dc.run(_w([Vector3(9.4, 0.04, 9.8), Vector3(10.6, 0.04, 8.2), Vector3(12.4, 0.04, 8.6), Vector3(12.6, 0.04, 9.6)]), 5.6, true)      # round, for another run at them
	if a:
		a.set_downed("")                                         # hauled up
		a.limp = 0.6
	await get_tree().create_timer(0.7, false).timeout
	await _kick(dc)
	await _wait_until("Marcus is up", func(): return a == null or not a.getting_up(), 3.0)
	st()["evac_marcus_down"] = false


## It comes at the player: one kick, at the right moment (timing_ring.gd). Too early or too late costs blood, never the life.
func _kick(d: VeilSiegeHound) -> void:
	if d == null:
		return
	var h := d.h
	_look(func() -> Vector3: return h.global_position + Vector3(0, 0.6, 0) if is_instance_valid(h) else ml(Vector3(11, 1, 10)), 7.0, false)
	if auto:
		VeilTimingRing.auto = "good"
	var res := [0]
	var ask := func() -> void:
		res[0] = 1 if await VeilTimingRing.ask(world, "KICK IT AWAY", 1.5, 0.36) else -1
	d.stop()
	c8._bark(h.global_position + Vector3(0, 0.8, 0))
	ask.call()
	var me := market.to_local(player.global_position)
	var away := (h.position - me) * Vector3(1, 0, 1)
	d.run(_w([me + away.normalized() * 2.7]), clampf((away.length() - 2.7) / 1.1, 1.2, 6.6), true)
	while res[0] == 0 and running:
		await Game.clock.frame
	me = market.to_local(player.global_position)
	away = ((h.position - me) * Vector3(1, 0, 1)).normalized()
	await d.leap(ml(me + away * (1.75 if res[0] > 0 else 1.35)), 0.2)
	world._shake(player.camera, 0.3, 0.05)
	if res[0] > 0:
		p4._play("impact", h.global_position + Vector3(0, 0.7, 0), 3.0)
		Sfx.bank_at("pl_push", player.global_position + Vector3(0, 1.3, 0), 0.0, 6.0)
	else:
		d.snd("hound_bite", 3.0)
		player.hurt_in_scene(14.0, h.global_position)
	await d.let_go(res[0] > 0)
	if _drive(h) != null:
		_at_the_shelf_end(d)


## C, after that: at the open end of the shelves, again and again, as long as they are behind it.
func _at_the_shelf_end(d: VeilSiegeHound) -> void:
	d.maul({"at": ml(Vector3(10.4, 0.04, 11.9)), "to": ml(Vector3(11.0, 0.04, 13.2)), "from": _w([Vector3(9.8, 0.04, 10.2), Vector3(10.6, 0.04, 8.6), Vector3(11.4, 0.04, 8.8), Vector3(10.9, 0.04, 10.2)]), "speed": 5.4,
		"hit": func(): p4._play("impact", ml(c8._secure_pallet.position + Vector3(0.6, 0.8, -0.5)), 3.0)})


## No help, or the rescue failed: he is dragged away, the length of the store and out; the incomplete shove is abandoned; Eddie stays outside with Ruth and Sarah.
func _lost() -> void:
	_enter(Phase.LOST)
	var m: Node3D = c9.marcus
	_say("c9_marcus_lost")
	Sfx.play("hurt", m.global_position + Vector3(0, 1.0, 0), 6.0, 0.95)
	_marcus_tow["want"] = -1.0
	_marcus_tow["rate"] = 2.1
	Game.flags.erase("ch9_marcus_saved")
	Game.set_flag("ch9_marcus_lost")
	st()["marcus_outcome"] = "lost"
	st()["evac_marcus_down"] = false
	c9.report["lost_runs"] += 1
	_look(func() -> Vector3: return m.global_position + Vector3(0, 0.4, 0), 5.0, false)
	_take_out(m, _marcus_tow, [_drive(hound_c)])
	await get_tree().create_timer(2.6, false).timeout


## They are after the player, all that are in the store, until a door is shut between them: a bite takes health, and they come again.
func _hunt() -> void:
	for i in 3:
		var d := _drive(c9.hounds[i])
		if d != null and not d.holding:
			_hunter(d, 0.7 + 0.8 * i)


func _hunter(d: VeilSiegeHound, wait: float) -> void:
	await get_tree().create_timer(wait, false).timeout
	if not d.alive() or d.holding:
		return
	d.stop()
	while d.alive() and running and phase <= Phase.STAFF_EXIT and not _store_shut:
		var p := _pos(_player_actor())
		if p.z > 14.0:
			p = Vector3(15.5, 0.04, 13.0)
		var gap := (p - d.h.position) * Vector3(1, 0, 1)
		if gap.length() < 2.4:
			await d.leap(ml(p - gap.normalized() * 1.2), 0.24)
			if _player_free and _pos(_player_actor()).distance_to(d.h.position) < 1.9 and _run_bites <= 0.0:
				_run_bites = 1.0
				player.damage(11.0, d.h.global_position)
				d.snd("hound_bite", 2.0)
				get_tree().create_timer(2.0, false).timeout.connect(func(): _run_bites = 0.0)
			await d.snap()
			continue
		var way := _route_or(d.h.position, p)
		d.run(_w(way), 5.0, true)
		await get_tree().create_timer(0.35, false).timeout
	if d.alive() and running:                                     # shut out: at the door
		var x: float = [14.9, 15.6, 14.2][c9.hounds.find(d.h) % 3]
		d.maul({"at": ml(Vector3(x, 0.04, 13.1)), "to": ml(Vector3(15.5, 0.04, 14.2)), "from": _w([Vector3(12.7, 0.04, 12.3), Vector3(x - 3.2, 0.04, 11.2), Vector3(x - 2.6, 0.04, 10.6), Vector3(13.4, 0.04, 11.9)]), "hit": func(): p4._play("impact", ml(STAFF_DOOR + Vector3(0, 1.0, -0.4)), 2.0)})


var _store_shut := false


func _staff_exit(saved: bool) -> void:
	_enter(Phase.STAFF_EXIT)
	var pa := _player_actor()
	var ma := _actor(c9.marcus, "person")
	_watch_done.erase("staff")
	_store_shut = false
	_door_watch("staff", [ma, pa] if saved else [pa], 3.2)
	if saved:                                                    # Marcus runs ahead, opens the staff door as he reaches it and goes through first
		_go(ma, STAFF_CLEAR + Vector3(-1.0, 0, 0.2), RUN_PERSON, [STAFF_APPROACH, STAFF_CLEAR])
	_hunt()
	# (their own legs as far as the frame; through it, 0.8 m wide, they are led: a shoulder catches on it)
	await _free("RUN - THE STAFF DOOR", STAFF_DOOR, func() -> bool: return _pos(pa).z > 13.45 and absf(_pos(pa).x - STAFF_DOOR.x) < 0.9, 12.0)
	if _pos(pa).z < 13.3 or absf(_pos(pa).x - STAFF_DOOR.x) > 0.9:
		await _move(pa, STAFF_APPROACH, RUN_PLAYER)
	await _wait_until("the staff door stands open", _staff_passable, 3.0)
	if not await _move(pa, STAFF_CLEAR, RUN_PLAYER):
		await _recover(pa, STAFF_CLEAR)
	if saved:
		await _wait_until("Marcus across the staff door", func(): return ma["done"], 6.0)
	_look(ml(STAFF_DOOR + Vector3(0, 1.3, 0)), 6.0, false)          # turn back only after crossing, to see it shut
	await _close_staff([pa, ma] if saved else [pa])
	_store_shut = true
	await get_tree().create_timer(0.7, false).timeout


func _rear_exit(saved: bool) -> void:
	_enter(Phase.REAR_EXIT)
	var pa := _player_actor()
	var ma := _actor(c9.marcus, "person")
	# the rear door is still open from the group's run (it opened as Eddie reached it); the corridor, the doorway, the lot
	if saved:
		_go(ma, MARCUS_OUTSIDE, RUN_PERSON, [REAR_INSIDE])
	await _free("OUT OF THE BACK", REAR_DOOR, func() -> bool: return _player_near(REAR_DOOR, 1.25), 14.0)
	await _move(pa, REAR_CLOSE_POS, RUN_PLAYER, [REAR_INSIDE] if _pos(pa).x > 9.4 else [])
	if saved:
		await _wait_until("Marcus outside", func(): return ma["done"], 8.0)
		await _recover(ma, MARCUS_OUTSIDE)
	await _look(ml(REAR_DOOR + Vector3(0, 1.3, 0)), 6.0)
	await _wait_until("everyone clear of the rear leaf", func(): return _pos(pa).z > REAR_DOOR.z + 0.9, 2.0)
	await _close_rear()


func _regroup(saved: bool) -> void:
	_enter(Phase.REGROUP)
	var pa := _player_actor()
	await _move(pa, PLAYER_REGROUP, 4.0)
	_assault_on = false
	c5.doors_smashed = false
	var staff := _staff()
	if staff:
		staff.collision_layer = 8
	for h in c9.hounds:
		if is_instance_valid(h):
			h.queue_free()
	c9.hounds.clear()
	c9.hound_in = null
	_frenzy(false)
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)
	_look_target = Callable()
	Game.set_flag("ch9_fall_started")
	_enter(Phase.DONE)
	running = false
	_own_player(false)                                   # the controller lets go; chapter 9 takes over (its look back holds the player again briefly)
	world.save()                                         # safe checkpoint after regrouping
	c9._busy["warning"] = false
	c9._escaped()


# ================================================================ loads
## A load while the evacuation had not finished replays it from the warning, as the safe checkpoint had it: nobody is placed anywhere (the golden rule), so the outcomes that only exist because the
## sequence got further (David taken, Marcus down) are cleared with it and decided again - never a half-finished scene with people teleported into it, never contradictory flags.
func resume() -> void:
	if running:
		return
	for f in ["ch9_marcus_saved", "ch9_marcus_lost", "ch9_clerk_dead"]:
		Game.flags.erase(f)
	st().erase("marcus_outcome")
	st()["evac_marcus_down"] = false
	start()
