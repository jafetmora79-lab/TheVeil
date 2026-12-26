extends SceneTree
## Makes the Skitter's death (game/prototypes/monsters_meshy/skitter_death.res) out of its own skeleton, the way a real spider dies: over on to its back, the legs thrashing in the air and tiring, then drawing in over
## the belly one after another, in jerks, a last weak twitch or two, still.    godot --headless --path . --script res://game/tools/build_skitter_death.gd
const POSE := preload("res://game/enemies/skitter_pose.gd")
const LEGS := POSE.LEGS
const SECS := 5.2
const FPS := 30.0
const OUT := "res://game/prototypes/monsters_meshy/skitter_death.res"
## when each leg begins to draw in, and how long it takes over it
const CURL := [[1.75, 0.9], [1.30, 1.0], [2.15, 0.8], [1.55, 0.7], [1.05, 1.1], [2.45, 0.75]]
## [when, which leg, how far it opens again, how long]
const TWITCH := [[3.35, 3, 0.30, 0.34], [3.45, 0, 0.16, 0.26], [4.05, 2, 0.20, 0.30], [4.62, 5, 0.09, 0.22], [4.70, 3, 0.05, 0.2]]
## the bends of a leg, from straight out (degrees, down = towards the belly): upper, lower, foot
const DRAWN := [8.0, -118.0, -168.0]
const WILD := [-28.0, -62.0, -84.0]
var sk: Skeleton3D
var about := {}
var rig: RefCounted
var hull: PackedVector3Array = []                     # points of the body, in the frame of the bone "Body"
var tips := {}                                         # leg -> the end of it, in the frame of its foot bone
var outs := {}                                         # leg -> which way it stands from the body


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var n := (load("res://game/prototypes/monsters_meshy/MON_skitter.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(n)
	await process_frame
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.stop()
	sk.reset_bone_poses()
	rig = load("res://game/prototypes/monsters_meshy/hound_gait.gd").rig(sk)
	about = POSE.measure(n, sk)
	hull = about["hull"]
	tips = about["tips"]
	outs = about["outs"]
	var box := AABB(sk.get_bone_global_rest(sk.find_bone("Body")) * hull[0], Vector3.ZERO)
	for p in hull:
		box = box.expand(sk.get_bone_global_rest(sk.find_bone("Body")) * p)
	print("  the body: ", box, "  the face: ", sk.get_bone_global_rest(sk.find_bone("Head")) * (about["face"] as Vector3))
	var like := ap.get_animation("Death")
	var path := String(like.track_get_path(0)).get_slice(":", 0)
	var a := Animation.new()
	a.length = SECS
	var tr := {}
	for i in sk.get_bone_count():
		tr[i] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr[i], "%s:%s" % [path, sk.get_bone_name(i)])
	var pos := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pos, path + ":Body")
	var body := sk.find_bone("Body")
	var keys := int(SECS * FPS)
	var ys: Array = []
	for k in keys + 1:
		sk.reset_bone_poses()
		_pose(k / FPS)
		ys.append(-_lowest())
		for i in sk.get_bone_count():
			a.rotation_track_insert_key(tr[i], k / FPS, sk.get_bone_pose_rotation(i))
	for k in keys + 1:                                  # on the floor in every frame; how high that is changes smoothly
		var y := 0.0
		for j in range(-2, 3):
			y += float(ys[clampi(k + j, 0, keys)]) / 5.0
		y = maxf(y, float(ys[k]))
		var p := sk.get_bone_rest(body).origin
		a.position_track_insert_key(pos, k / FPS, p + Vector3(-0.34 * smoothstep(0.05, 0.5, k / FPS), y, 0.0))
	print("SKITTER DEATH saved ", ResourceSaver.save(a, OUT, ResourceSaver.FLAG_COMPRESS), " keys ", keys)
	for t in [0.0, 0.2, 0.35, 0.6, 1.2, 2.0, 3.2, 5.2]:
		sk.reset_bone_poses()
		_pose(t)
		var c := sk.get_bone_global_pose(body)
		var far := 0.0
		var high := INF
		var mid := Vector3.ZERO
		for l in LEGS:
			mid += sk.get_bone_global_pose(sk.find_bone(l + "_Up")).origin / LEGS.size()
		for l in LEGS:
			var tip: Vector3 = sk.get_bone_global_pose(sk.find_bone(l + "_Foot")) * (tips[l] as Vector3)
			far = maxf(far, Vector2(tip.x - mid.x, tip.z - mid.z).length())
			high = minf(high, tip.y - mid.y)
		print("  %.2f s  up.y %.2f  tips within %.2f m of the middle, lowest %.2f over it  lifts %.2f" % [t, c.basis.y.y, far, high, -_lowest()])
	for q in [["reach", POSE.REACH], ["tucked", POSE.TUCKED], ["hug", POSE.HUG]]:
		sk.reset_bone_poses()
		var b2 := box
		for l in LEGS:
			POSE.leg(rig, sk, about, l, outs[l], q[1].map(func(x): return deg_to_rad(x)), 1.0)
			for part in ["_Up", "_Lo", "_Foot"]:
				b2 = b2.expand(sk.get_bone_global_pose(sk.find_bone(l + part)).origin)
			b2 = b2.expand(sk.get_bone_global_pose(sk.find_bone(l + "_Foot")) * (tips[l] as Vector3))
		print("  %s: %s" % [q[0], b2])
	quit()


## How low anything of it reaches (skeleton space; the floor is 0).
func _lowest() -> float:
	var y := INF
	var b := sk.get_bone_global_pose(sk.find_bone("Body"))
	for p in hull:
		y = minf(y, (b * p).y)
	for l in LEGS:
		var f := sk.get_bone_global_pose(sk.find_bone(l + "_Foot"))
		y = minf(y, minf((f * (tips[l] as Vector3)).y, f.origin.y))
		y = minf(y, sk.get_bone_global_pose(sk.find_bone(l + "_Lo")).origin.y)
	return y


func _pose(t: float) -> void:
	var into := smoothstep(0.0, 0.22, t)
	# over: it goes down on its left side and on to its back, and rocks there
	var roll := PI * (1.0 - pow(1.0 - clampf((t - 0.04) / 0.42, 0.0, 1.0), 2.0))
	if t > 0.46:
		roll += 0.20 * exp(-2.6 * (t - 0.46)) * sin((t - 0.46) * 11.0)
	var tired := exp(-0.75 * maxf(t - 0.4, 0.0))
	for i in LEGS.size():
		var l: String = LEGS[i]
		var c := _curl(i, t)
		# thrashing: each leg to its own beat, less and less
		var ph := i * 2.1
		var f := 15.0 - i * 0.9
		var kick := tired * (1.0 - c)
		var a := [0.0, 0.0, 0.0]
		for s in 3:
			var wild: float = WILD[s] + kick * [30.0, 40.0, 46.0][s] * sin(t * f + ph - s * 0.8)
			a[s] = deg_to_rad(lerpf(wild, DRAWN[s] + (4.0 * (i % 3) - 4.0), c))
		var out: Vector3 = (outs[l] as Vector3).rotated(Vector3.UP, 0.34 * kick * sin(t * f * 0.61 + ph * 1.7))
		POSE.leg(rig, sk, about, l, out, a, into)
	rig._turn("Head", Quaternion(Vector3.RIGHT, 0.22 * tired * sin(t * 12.0) * into))
	rig._turn("Body", Quaternion(Vector3.BACK, roll) * Quaternion(Vector3.RIGHT, 0.10 * sin(roll)))


## How far a leg has drawn in: in three pulls, each a little further than it can hold.
func _curl(i: int, t: float) -> float:
	var k := clampf((t - float(CURL[i][0])) / float(CURL[i][1]), 0.0, 1.0)
	var c := 0.0
	for s in 3:
		var u := clampf(k * 3.0 - s, 0.0, 1.0)
		c += (1.0 - pow(1.0 - u, 3.0)) / 3.0
		c -= 0.07 * sin(PI * clampf(u * 1.4 - 0.4, 0.0, 1.0)) * (1.0 if s < 2 else 0.4)
	for w in TWITCH:
		if w[1] == i:
			var u := (t - float(w[0])) / float(w[3])
			if u > 0.0 and u < 1.0:
				c -= float(w[2]) * sin(PI * pow(u, 0.55))
	return clampf(c, 0.0, 1.0)
