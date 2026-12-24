extends Node
class_name VeilFeeler
## THE VEIL - what a Mist Tentacle does with itself when it comes through an opening and feels its way: the long limb (tentacle_limb.gd) with a head that has weight. A scene says only where the tip should be
## (`goal`) and how quick it is; it gets there on a spring, never in a straight line, tapping and swaying on the way (`stray`), and pays out just the length it needs. `strike` rears, waits a moment, lashes and
## recoils; `back` is snatched home and gone. All points are in the world.  Test: chapter13_test (c13_feelers)
var limb: Node3D
var goal := Vector3.ZERO
var quick := 2.0                       ## how eagerly the head follows (rad/s of its spring)
var stray := 0.35                      ## metres it wanders about its goal
var spare := 0.9                       ## metres of it more than are needed: they rear up in an arch
var hook := 0.0
var still := 0.0                       ## 1: it has frozen, listening
var busy := false                      ## a strike is under way
var gone := false
var report := {"max_step": 0.0, "strikes": 0}
var _v := Vector3.ZERO
var _t := 0.0
var _in := 0.0


static func out(world: Node3D, name_: String, gate: Vector3, inward: Vector3, size: float, floor_y: float, top: float) -> VeilFeeler:
	var f := VeilFeeler.new()
	f.name = name_
	f.limb = preload("res://game/enemies/tentacle_limb.gd").new()
	f.limb.name = "Limb"
	f.limb.size = size
	f.limb.gate = gate
	f.limb.inward = inward.normalized()
	f.limb.point = inward.normalized()
	f.limb.floor_y = floor_y
	f.limb.gap_top = top
	f.limb.head = gate + inward.normalized() * 0.1
	f.limb.feed = 0.05
	f.goal = gate + inward.normalized()
	f._t = absf(gate.x * 1.7 + size * 9.0)
	world.add_child(f)
	f.add_child(f.limb)
	return f


func _process(dt: float) -> void:
	if limb == null or gone:
		return
	dt = minf(dt, 0.05)
	_t += dt
	_in += dt
	var alive := (1.0 - still) * clampf(_in * 0.8, 0.0, 1.0)
	var side: Vector3 = limb.inward.cross(Vector3.UP)
	# not one sine but three that never meet: it searches, it does not wave
	var w := Vector3.ZERO
	if not busy:
		w = (side * (sin(_t * 0.83) + 0.55 * sin(_t * 1.91 + 1.3)) + Vector3.UP * (0.5 * sin(_t * 1.37 + 0.6) + 0.35 * maxf(sin(_t * 3.1), 0.0)) + limb.inward * 0.6 * sin(_t * 0.61 + 2.0)) * stray * alive
	var to := goal + w
	var k := quick * lerpf(1.0, 0.25, still)
	_v += ((to - limb.head) * k * k - _v * 1.7 * k) * dt
	_v = _v.limit_length(16.0)
	var n: Vector3 = limb.head + _v * dt
	n.y = maxf(n.y, limb.floor_y + 0.12)
	report["max_step"] = maxf(report["max_step"], n.distance_to(limb.head))
	limb.head = n
	var need := minf(limb.gate.distance_to(n) * 1.06 + spare * clampf(limb.gate.distance_to(n) * 0.6, 0.05, 1.0), limb.length() - 0.8)
	limb.feed = lerpf(limb.feed, need, 1.0 - exp(-9.0 * dt))
	# the tip looks where it goes; standing, it looks at what it is after
	var aim: Vector3 = _v if _v.length() > 0.7 else goal - limb.gate
	aim = (aim * Vector3(1, 0.6, 1)).normalized() if aim.length() > 0.05 else limb.inward
	if aim.dot(limb.inward) < -0.2:
		aim = limb.inward
	limb.point = (limb.point as Vector3).lerp(aim, 1.0 - exp(-4.0 * dt)).normalized()
	limb.hook = lerpf(limb.hook, hook, 1.0 - exp(-5.0 * dt))
	limb.writhe = lerpf(limb.writhe, lerpf(1.3, 0.12, still), 1.0 - exp(-4.0 * dt))


## It rears up and back (`tell` seconds: time to get away), lashes at where `at` says the mark is by then, and draws off. `landed`: called with the point it comes down on.
func strike(at: Callable, landed: Callable, tell := 0.6) -> void:
	if busy or gone:
		return
	busy = true
	report["strikes"] += 1
	var q0 := quick
	var h0 := hook
	var mark: Vector3 = at.call()
	var back: Vector3 = (limb.gate - mark) * Vector3(1, 0, 1)
	back = back.normalized()
	quick = 5.5
	hook = -0.7                                       # (drawn up like a snake)
	spare = 2.2
	goal = mark + back * 2.1 + Vector3(0, 1.9, 0)
	Sfx.bank_at("te_strike", limb.head, -4.0, 8.0)
	await get_tree().create_timer(tell, false).timeout
	mark = at.call()
	quick = 15.0
	hook = 0.35
	spare = 0.5
	goal = mark + Vector3(0, 0.35, 0) - back * 0.2
	await get_tree().create_timer(0.2, false).timeout
	landed.call(limb.head)
	await get_tree().create_timer(0.25, false).timeout
	quick = 3.0
	hook = h0
	spare = 1.2
	goal = mark + back * 2.6 + Vector3(0, 0.5, 0)
	await get_tree().create_timer(0.9, false).timeout
	quick = q0
	spare = 0.9
	busy = false


## Snatched home, the tip trailing, and gone.
func back(secs := 0.6) -> void:
	busy = true
	still = 0.0
	hook = 0.5
	spare = 0.2
	quick = 5.0 / maxf(secs, 0.2)
	goal = limb.gate - limb.inward * 1.2 + Vector3(0, 0.2, 0)
	await get_tree().create_timer(secs * 1.6, false).timeout
	gone = true
	queue_free()
