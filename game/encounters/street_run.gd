extends "res://game/encounters/claw_run.gd"
## THE VEIL - the run from the game shop to the supermarket (Chapter 4): the road breaks open along the way. The player runs by itself (claw_run.gd: the same keys, LEFT / RIGHT / DOWN); ahead the road lifts, a
## tentacle breaks through beside the way and comes down across one half of it (get to the other half) or sweeps over it at the height of a head (get down). It sinks back as they pass.
## The straight way is blocked at once by a big one in the middle of the road: they go round it. Others come up further off. Everything that comes up is VeilStreetTentacle.
const BIG_AT := 17.0                     ## metres along the straight line to the supermarket: the one in the way
static var auto_all := ""                ## tests: "good" / "none"
var blocker: VeilStreetTentacle
var _others: Array = []
var _far := [[0.16, -9.0, 9.0], [0.42, 8.5, 9.0], [0.68, -8.0, 7.0]]      ## [how far along, to the side of the way, how far ahead]
var _said := false


## Out of the door, round to the right of the broken road, to the front of the supermarket (clear ground: street_run_test).
func way(w: Node) -> Array:
	var a: Vector3 = (w.game_shop.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var b: Vector3 = (w.market.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var ahead := (b - a).normalized()
	var side := ahead.cross(Vector3.UP).normalized()
	var p: Vector3 = w.player.global_position
	var pts := [p]
	for q in [a + ahead * 9.0 + side * 1.5, a + ahead * 18.0 + side * 15.0, a + ahead * 32.0 + side * 13.5, b + w.market.global_basis * Vector3(0, 0, -6.0)]:
		if pts.size() > 1 or p.distance_to(b) > (q as Vector3).distance_to(b) + 2.0:              # (a game loaded further on starts from there)
			pts.append(q)
	return pts


func run(w: Node, pts: Array, o := {}) -> Dictionary:
	auto = auto_all
	world = w
	player = w.player
	w.hud.allow_pause = true
	var a: Vector3 = (w.game_shop.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var b: Vector3 = (w.market.get_node("Doorways/Entrance_Outside") as Node3D).global_position
	var at_big := a.move_toward(b, BIG_AT)
	if player.global_position.distance_to(at_big) > 9.0:
		blocker = VeilStreetTentacle.make(w, Vector3(at_big.x, _ground(at_big, a.y), at_big.z), player.global_position - at_big, "RUN_Blocker", 1.15)
		blocker.rise(0.7, 0.5)
	var r: Dictionary = await super.run(w, pts, o)
	r["others"] = _others.size()
	for t in _others + [blocker]:
		if is_instance_valid(t):
			t.sink(1.6, true)
	return r


func _along(frac: float, _dt: float) -> void:
	if not _said and frac > 0.09:
		_said = true
		if is_instance_valid(blocker):
			Dialogue.say("p3_run_round", false, true)
	elif _said and frac > 0.8 and not report.has("almost"):
		report["almost"] = true
		Dialogue.say("p3_run_almost", false, true)
	for f in _far:
		if frac >= float(f[0]) and not f.has("done"):
			f.append("done")
			var pd := at(_u + float(f[2]))
			var spot := _free_spot(pd[0] + Vector3(-pd[1].z, 0, pd[1].x) * float(f[1]), 0.9)
			if spot.is_finite():
				var t := VeilStreetTentacle.make(world, spot, player.global_position - spot, "RUN_Far%d" % _others.size(), 1.0)
				t.rise(0.6, 0.5)
				_others.append(t)
	# the ones passed go down behind them
	for t in _others:
		if is_instance_valid(t) and t.state == "up" and (t.global_position - player.global_position).dot(at(_u)[1]) < -7.0:
			t.sink(1.3)
	if is_instance_valid(blocker) and blocker.state == "up":
		blocker.face = ((player.global_position - blocker.global_position) * Vector3(1, 0, 1)).normalized()
		if (blocker.global_position - player.global_position).length() < 8.5 and not blocker.has_meta("tried"):
			blocker.set_meta("tried", true)                               # it reaches for them as they go round it: short
			_reach_for(blocker)


func _reach_for(t: VeilStreetTentacle) -> void:
	t.quick = 6.0
	t.want = t.global_position + Vector3.UP * t.stand - t.face * 1.5
	await get_tree().create_timer(0.45, false).timeout
	if not is_instance_valid(t) or t.state != "up":
		return
	var to: Vector3 = (player.global_position - t.global_position) * Vector3(1, 0, 1)
	t.lash(t.global_position + to.normalized() * minf(to.length() - 2.6, 5.5) + Vector3(0, 0.15, 0), 15.0)
	Sfx.bank_at("te_strike", t.tip(), 1.0, 6.0)
	await get_tree().create_timer(0.28, false).timeout
	if is_instance_valid(t):
		Sfx.bank_at("te_ground", t.tip(), 1.0, 6.0)
		VeilGroundDust.puff(world, t.tip(), 0.7)
		_shake(0.25, 0.04)
		await get_tree().create_timer(0.7, false).timeout
	if is_instance_valid(t):
		t.ease_up(3.0)


func _free_spot(p: Vector3, r: float) -> Vector3:
	p.y = _ground(p, player.global_position.y)
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = 2.6
	q.shape = c
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.6, 0))
	for h in world.get_world_3d().direct_space_state.intersect_shape(q, 4):
		if not (h["collider"] is VeilSurvivorBody):
			return Vector3.INF
	return p


# ------------------------------------------------------------------ one comes up beside the way
func _start_dive(i: int, v: float) -> void:
	var kinds: Array = KEYS.keys().filter(func(k): return k != _last_kind)
	kinds.shuffle()
	var secs := 2.3 if i == 0 else maxf(1.75 - 0.04 * i, 1.55)
	var window := 1.5 if i == 0 else maxf(1.1 - 0.05 * i, 0.85)
	if _u + v * secs > float(_cum[-1]) - 0.5:
		return                                                            # (too near the doors for another)
	var pd := at(_u + v * secs)
	var side := Vector3(-pd[1].z, 0, pd[1].x)
	var s := 1.0
	var spot := Vector3.INF
	for k in kinds:                                                      # (a side with a wall or a car on it is no good: another kind)
		s = {"left": 1.0, "right": -1.0}.get(k, 1.0 if randf() < 0.5 else -1.0)
		spot = _free_spot(pd[0] + side * s * 3.3, 0.6)
		_last_kind = k
		if spot.is_finite():
			break
	if not spot.is_finite():
		return
	var t := VeilStreetTentacle.make(world, spot, -side * s - pd[1] * 0.6, "RUN_Tentacle%d" % i, 0.85)
	t.rise(secs * 0.4, 0.3)
	_dive = {"kind": _last_kind, "bird": t, "t": 0.0, "secs": secs, "window": window, "side": s, "done": false, "wrong": false, "to": pd[0], "dir": pd[1], "let_go": false}
	report["dives"] += 1
	_key.text = KEYS[_last_kind][1]
	_word.text = KEYS[_last_kind][2]


func _dive_tick(dt: float, _v: float) -> void:
	_dive["t"] += dt
	var left: float = float(_dive["secs"]) - float(_dive["t"])
	_ask(left)
	var t: VeilStreetTentacle = _dive["bird"]
	var side := Vector3(-_dive["dir"].z, 0, _dive["dir"].x)
	var s: float = _dive["side"]
	var here: Vector3 = _dive["to"]
	if t.state == "up":
		if left > 0.26:                                                  # drawn back: over its hole, or out along the way for the sweep
			t.quick = 7.0
			t.want = t.global_position + (Vector3.UP * t.stand * 0.95 + side * s * 1.4 if _dive["kind"] != "down" else Vector3.UP * 2.6 + (_dive["dir"] as Vector3) * 2.6)
		elif not _dive["let_go"]:
			_dive["let_go"] = true
			Sfx.bank_at("te_strike", t.tip(), 2.0, 6.0)
			if _dive["kind"] == "down":
				t.lash(here - side * s * 1.9 + Vector3(0, 1.95, 0), 15.0)
			else:
				t.lash(here + side * s * 0.75 + Vector3(0, 0.15, 0), 17.0)
	if left > 0.0:
		return
	if _dive["done"]:
		report["dodged"] += 1
		_shake(0.25, 0.035)
	else:
		_wound(t.global_position)
	if _dive["kind"] != "down":
		Sfx.bank_at("te_ground", here + side * s * 0.75, 2.0, 6.0)
		VeilGroundDust.puff(world, here + side * s * 0.75, 0.7)
	_cap.get_parent().visible = false
	_go_down(t)
	_dive = {}


func _go_down(t: VeilStreetTentacle) -> void:
	await get_tree().create_timer(0.55, false).timeout
	if is_instance_valid(t):
		t.sink(1.1, true)


func _dive_drop() -> void:
	(_dive["bird"] as VeilStreetTentacle).sink(1.0, true)


func _dive_eye() -> Vector3:
	var t: VeilStreetTentacle = _dive["bird"]
	return t.global_position + Vector3(0, 1.0 if t.state in ["warn", "under"] else 2.2, 0)
