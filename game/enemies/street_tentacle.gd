extends Node3D
class_name VeilStreetTentacle
## THE VEIL - a tentacle out of the road, from the first crack to the hole it leaves. The ground lifts first (mound: cracks run out, the asphalt breaks into plates that tip up), then the tip breaks through
## and the rest feeds up after it through the same hole; to go, it draws itself back down the hole tip last and the plates sink after it. Nothing appears, nothing blinks out.
## The body is ONE limb (tentacle_limb.gd, upright); a scene moves `want` (where the tip should be, world) and `feed_to` (metres of it above ground) and it gets there by itself, quick or slow (`quick`).
## Stand-alone it fights by itself: child "AI" (street_tentacle_ai.gd).

const LIMB := preload("res://game/enemies/tentacle_limb.gd")
const DOWN := 0.45                       ## its gate lies this far under the road, in the hole

var world: Node
var limb: Node3D
var mound: VeilTentacleMound
var big := 0.85                          ## of the limb: 1 = 9.1 m long, 1 m thick at the root
var state := "under"                     ## under, warn, rise, up, sink
var want := Vector3.INF
var feed_to := 0.0
var quick := 4.0
var stand := 4.2                         ## metres of it above the road when it just stands there
var face := Vector3(0, 0, 1)             ## the way it looks (flat)
var report := {"max_step": 0.0, "rises": 0, "sinks": 0}
var _t := 0.0
var _seed := 0
static var _count := 0


## At a spot of the road. `up`: already standing (a loaded game); else it is still under the road: rise().
static func make(p_world: Node, at: Vector3, p_face: Vector3, p_name: String, p_big := 0.85, up := false) -> VeilStreetTentacle:
	var t := VeilStreetTentacle.new()
	t.name = p_name
	t.world = p_world
	t.big = p_big
	t.stand = 4.9 * p_big
	t.face = (p_face * Vector3(1, 0, 1)).normalized() if p_face.length() > 0.01 else Vector3(0, 0, 1)
	_count += 1
	t._seed = _count
	p_world.add_child(t)
	t.global_position = at
	t._build()
	if up:
		t.state = "up"
		t.visible = true
		t.feed_to = t.stand
		t.limb.feed = t.stand
		t.limb.head = t.to_local(t.idle_spot())
		t.mound.grow(1.0)
	return t


func _build() -> void:
	limb = LIMB.new()
	limb.name = "Limb"
	limb.upright = true
	limb.size = big
	limb.gate = Vector3(0, -DOWN, 0)
	limb.inward = Vector3.UP
	limb.floor_y = 0.0
	limb.point = face
	limb.head = limb.gate
	limb.feed = 0.0
	add_child(limb)
	mound = VeilTentacleMound.make(world, global_position, 300 + _seed, 0.0)
	mound.scale = Vector3.ONE * (1.75 * big)
	limb.visible = false


## Where the tip hangs while it only stands there: reared up, looking the way it faces, swaying.
func idle_spot() -> Vector3:
	var side := face.cross(Vector3.UP)
	return global_position + Vector3.UP * (stand * 0.74 + sin(_t * 1.3 + _seed) * 0.22) + face * (0.75 + sin(_t * 0.9) * 0.3) + side * sin(_t * 0.7 + _seed) * 0.75


## The road lifts for `warn` seconds, then it breaks through (`up` seconds). Awaitable (`whole` = false: only until it breaks through).
func rise(warn := 0.9, up := 0.5, whole := true) -> void:
	if state != "under":
		return
	state = "warn"
	report["rises"] += 1
	Sfx.play("veil_rumble", global_position, 3.0, 1.25)
	_shake(warn, 0.012)
	var t := 0.0
	var spat := 0.0
	while t < warn:
		await Game.clock.frame
		if not is_inside_tree():
			return
		var dt := get_process_delta_time()
		t += dt
		spat -= dt
		var k := minf(t / warn, 1.0)
		mound.grow(0.62 * k * k + 0.035 * sin(t * 31.0) * k)          # it heaves in jerks: something is pushing
		if spat <= 0.0 and k > 0.35:
			spat = 0.28
			VeilGroundDust.puff(world, global_position, 0.45)
	break_through(up)
	if whole:
		await get_tree().create_timer(up, false).timeout


## Up it comes, now.
func break_through(up := 0.5) -> void:
	state = "rise"
	limb.visible = true
	limb.writhe = 0.35
	VeilGroundDust.puff(world, global_position, 1.15)
	world._ground_burst(global_position)
	Sfx.bank_at("te_wet", global_position + Vector3.UP * 0.5, 3.0, 8.0)
	Sfx.bank_at("te_strike", global_position + Vector3.UP, 0.0, 6.0)
	_shake(0.35, 0.04)
	var tw := create_tween().set_parallel()
	tw.tween_method(mound.grow, 0.62, 1.0, up * 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(_push, 0.0, 1.0, up).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func(): state = "up")


## Straight up first (a spear), then it finds its bend.
func _push(k: float) -> void:
	limb.feed = lerpf(0.05, stand, k)
	limb.head = limb.gate + Vector3.UP * limb.feed * 0.98 + face * 0.5 * smoothstep(0.6, 1.0, k)
	limb.point = Vector3.UP.lerp(face, smoothstep(0.5, 1.0, k)).normalized()
	feed_to = limb.feed


## Back down its hole, tip last; the plates sink after it and lie broken. Awaitable; `gone`: this node goes with it (the broken road stays).
func sink(secs := 1.1, gone := false) -> void:
	if state in ["under", "sink"]:
		return
	while state in ["warn", "rise"]:
		await Game.clock.frame
	if not is_inside_tree():
		return
	state = "sink"
	report["sinks"] += 1
	want = Vector3.INF
	Sfx.bank_at("te_retreat", global_position + Vector3(0, 1.0, 0), -2.0, 6.0)
	var f0: float = limb.feed
	var h0: Vector3 = limb.head
	var t := 0.0
	while t < secs:
		await Game.clock.frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		var k := clampf(t / secs, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var f := lerpf(f0, 0.0, e)
		limb.writhe = lerpf(1.0, 0.25, e)
		limb.feed = f
		var over: Vector3 = limb.gate + Vector3.UP * f * 0.96                    # it straightens over the hole as it goes down
		limb.head = h0.lerp(over, smoothstep(0.0, 0.55, k))
		limb.head = limb.gate + (limb.head - limb.gate).limit_length(f * 0.97 + 0.01)
		limb.point = (limb.point as Vector3).lerp(Vector3.UP, 0.08)
	limb.visible = false
	state = "under"
	VeilGroundDust.puff(world, global_position, 0.7)
	Sfx.play("colossus_step", global_position, -10.0, 1.6)
	var tw := mound.create_tween()
	tw.tween_method(mound.grow, 1.0, 0.3, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)      # the plates drop back on the hole and stay broken
	if gone:
		queue_free()


## What the world and the old scenes call it.
func retract() -> void:
	sink()


func emerge() -> void:
	rise()


func reach() -> float:
	return limb.length() * 0.86


func tip() -> Vector3:
	return limb.to_global(limb.tip())


## The tip to a point on the road, whole body behind it: `quick` high = a lash.
func lash(at: Vector3, speed := 17.0) -> void:
	want = at
	quick = speed
	feed_to = clampf(global_position.distance_to(at) * 1.12 + DOWN + 0.3, stand, limb.length() * 0.95)


func ease_up(speed := 4.0) -> void:
	want = Vector3.INF
	quick = speed
	feed_to = stand


func _process(delta: float) -> void:
	_t += delta
	if state != "up":
		return
	var to: Vector3 = to_local(want if want.is_finite() else idle_spot())
	var k := 1.0 - exp(-quick * delta)
	var was: Vector3 = limb.head
	limb.head = was.lerp(to, k)
	limb.feed = lerpf(limb.feed, feed_to, k)
	limb.writhe = lerpf(limb.writhe, 0.45 if want.is_finite() else 1.0, minf(1.0, delta * 4.0))
	var dir: Vector3 = (to - limb.gate) * Vector3(1, 0, 1)
	var aim: Vector3 = face if not want.is_finite() or dir.length() < 0.5 else (dir.normalized() + Vector3(0, -0.25, 0)).normalized()
	limb.point = (limb.point as Vector3).lerp(aim, minf(1.0, delta * 6.0)).normalized()
	report["max_step"] = maxf(report["max_step"], was.distance_to(limb.head))


func _shake(secs: float, amp: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(global_position) < 22.0:
		world._shake(cam, secs, amp)
