extends RefCounted
## The Hound's clips that did not come with its model (which has a gallop, a sniff and two fighting moves, and no walk): made here from its own skeleton, once, by placing the paws and bending the legs to them.
##   Walk   four beats (hind, fore, hind, fore), a paw on the ground stays where it is; the head low, the shoulders rolling, the tail a little behind
##   Alert  standing its ground: low in front, the head down and level, breathing through the teeth
##   Detect the head up and round, one beat, then down into Alert (the ones that came with the model stood turned a quarter to the side)
##   Snap   the head back, the jaws open, and forward into it (0.5 s; shut at SNAP_SHUT)
##   Tug    walking backwards with something in its jaws: low, heavy, the head jerking from side to side
## All lengths are the skeleton's own (the scene shows it 2.1 times as large).
const LEGS := {
	"RL": ["rearLeg.L_01", "rearLwr.L", "rearHorselink.L", "rearFoot.L", "rearToe.L", 0.0],
	"FL": ["frontUpr.L", "frontLwr.L", "frontHorselink.L", "frontFoot.L", "frontToe.L", 0.22],
	"RR": ["rearLeg.R_01", "rearLwr.R", "rearHorselink.R", "rearFoot.R", "rearToe.R", 0.5],
	"FR": ["frontUpr.R", "frontLwr.R", "frontHorselink.R", "frontFoot.R", "frontToe.R", 0.72],
}
const STRIDE := 0.27                     ## how far the body goes over a paw that is down
const DUTY := 0.62                       ## how much of the time it is down
const WALK_T := 0.72                     ## seconds for four steps
const TUG_STRIDE := 0.17
const TUG_T := 0.62
const SNAP_SHUT := 0.27
const JAW_LOW := -0.115                  ## where the jaws are when they have somebody's ankle (0.21 m off the ground at the scene's size)

static var _made := {}
static var _grip := 0.0                  ## how far ahead of its middle it holds what it has in its jaws (Tug)

var sk: Skeleton3D
var _id := {}
var _rest := {}                          ## bone -> its global rest


## Metres a second the walk (or the tug) covers at its own pace, for a hound of scale 1 (`size`: the model's 2.1).
static func pace(tug: bool, size: float) -> float:
	return (TUG_STRIDE / (DUTY * TUG_T) if tug else STRIDE / (DUTY * WALK_T)) * size


static func grip(size: float) -> float:
	return _grip * size


## name -> Animation, with the track paths `like` has.
static func clips(skeleton: Skeleton3D, like: Animation) -> Dictionary:
	if _made.is_empty():
		var g := new()
		g._make(skeleton, String(like.track_get_path(0)).get_slice(":", 0))
	var out := {}
	for k in _made:
		out[k] = (_made[k] as Animation).duplicate()
	return out


## The same bending, for a scene that poses it itself, frame by frame (mimic_hound.gd).
static func rig(skeleton: Skeleton3D) -> RefCounted:
	var g := new()
	g._know(skeleton)
	return g


func _know(skeleton: Skeleton3D) -> void:
	sk = skeleton
	for i in sk.get_bone_count():
		_id[sk.get_bone_name(i)] = i
		_rest[sk.get_bone_name(i)] = sk.get_bone_global_rest(i)


func _make(skeleton: Skeleton3D, path: String) -> void:
	_know(skeleton)
	_made["Walk"] = _bake(path, WALK_T, 20, true, _walk)
	_made["Alert"] = _bake(path, 2.0, 16, true, _alert)
	_made["Detect"] = _bake(path, 1.2, 18, false, _detect)
	_made["Snap"] = _bake(path, 0.5, 15, false, _snap)
	_made["Tug"] = _bake(path, TUG_T, 20, true, _tug)
	for i in 8:
		sk.reset_bone_poses()
		_tug(i / 8.0)
		_grip += (_at("jaw").z + 0.045) / 8.0
	sk.reset_bone_poses()


func _bake(path: String, secs: float, keys: int, loop: bool, pose: Callable) -> Animation:
	var a := Animation.new()
	a.length = secs
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tr := {}
	for n in _id:
		tr[n] = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr[n], "%s:%s" % [path, n])
	var pos := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pos, path + ":root")
	for k in keys + 1:
		sk.reset_bone_poses()
		pose.call(float(k) / keys)
		for n in _id:
			a.rotation_track_insert_key(tr[n], secs * k / keys, sk.get_bone_pose_rotation(_id[n]))
		a.position_track_insert_key(pos, secs * k / keys, sk.get_bone_pose_position(_id["root"]))
	return a


# ------------------------------------------------------------------ bending it
func _at(n: String) -> Vector3:
	return sk.get_bone_global_pose(_id[n]).origin


## Turns a bone (and all that hangs on it) by `q`, given in the skeleton's own directions (x: to its left, y: up, z: ahead).
func _turn(n: String, q: Quaternion) -> void:
	var i: int = _id[n]
	var par := sk.get_bone_parent(i)
	var up := (sk.get_bone_global_pose(par).basis if par >= 0 else Basis()).orthonormalized()
	var b := Basis(q) * sk.get_bone_global_pose(i).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (up.inverse() * b).get_rotation_quaternion())


func _set_basis(n: String, b: Basis) -> void:
	var i: int = _id[n]
	var up := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (up.inverse() * b.orthonormalized()).get_rotation_quaternion())


static func _x(a: float) -> Quaternion:             # (+ : the front goes down)
	return Quaternion(Vector3.RIGHT, a)


static func _y(a: float) -> Quaternion:             # (+ : the front goes to its left)
	return Quaternion(Vector3.UP, a)


static func _z(a: float) -> Quaternion:
	return Quaternion(Vector3.BACK, a)


func _move(by: Vector3) -> void:
	sk.set_bone_pose_position(_id["root"], sk.get_bone_pose_position(_id["root"]) + by)


## The toe of a leg at `toe`, the heel lifted over it by `heel` (radians); the knee and the elbow keep the way they bend.
func _leg(leg: String, toe: Vector3, heel: float) -> void:
	var b: Array = LEGS[leg]
	var rc: Transform3D = _rest[b[2]]
	var re: Transform3D = _rest[b[4]]
	var lift := Basis(_x(heel))
	var c := toe - lift * (re.origin - rc.origin)
	var pa := _at(b[0])
	var l1 := pa.distance_to(_at(b[1]))
	var l2 := _at(b[1]).distance_to(_at(b[2]))
	var d := clampf(pa.distance_to(c), absf(l1 - l2) + 0.01, (l1 + l2) * 0.997)
	# the angle between the two bones first, then the whole leg to where it has to go
	var u := (pa - _at(b[1])).normalized()
	var v := (_at(b[2]) - _at(b[1])).normalized()
	var axis := u.cross(v).normalized()
	_turn(b[1], Quaternion(axis, acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0)) - u.angle_to(v)))
	_turn(b[0], Quaternion((_at(b[2]) - pa).normalized(), (c - pa).normalized()))
	_set_basis(b[2], lift * rc.basis)
	_set_basis(b[4], Basis(_x(minf(heel, 0.0) * 0.4)) * re.basis)         # the toes stay flat


func _toe(leg: String) -> Vector3:
	return (_rest[LEGS[leg][4]] as Transform3D).origin


func _neck(down: float, side := 0.0, roll := 0.0) -> void:
	_turn("neck_01", _x(down * 0.45) * _y(side * 0.4))
	_turn("neck1", _x(down * 0.35) * _y(side * 0.4))
	_turn("head", _x(down * 0.2) * _y(side * 0.2) * _z(roll))


## The neck bent so far that the jaws are at height `y`, the head itself kept near level.
func _neck_to(y: float, side := 0.0, roll := 0.0) -> void:
	var was := {}
	for n in ["neck_01", "neck1", "head"]:
		was[n] = sk.get_bone_pose_rotation(_id[n])
	var lo := -0.6
	var hi := 1.6
	for i in 12:
		for n in was:
			sk.set_bone_pose_rotation(_id[n], was[n])
		var m := (lo + hi) * 0.5
		_neck(m, side, roll)
		if _at("jaw").y > y:
			lo = m
		else:
			hi = m


func _jaw(open: float) -> void:
	_turn("jaw_01", _x(open))


func _tail(up: float, side: Callable) -> void:
	for i in 4:
		_turn(["tail_01", "tail2", "tail4", "tail_04"][i], _x(up * [0.5, 0.25, 0.15, 0.1][i]) * _y(float(side.call(i))))


# ------------------------------------------------------------------ the clips (k: 0 - 1 through them)
## Where a paw is at `k` of its own turn: down and carried back under the body, then up and forward.
func _step(leg: String, k: float, stride: float, mid: float, high: float) -> void:
	var t := _toe(leg)
	k = fposmod(k, 1.0)
	if k < DUTY:
		var s := k / DUTY
		_leg(leg, t + Vector3(0, 0, mid + stride * (0.5 - s)), -0.12 * (1.0 - smoothstep(0.0, 0.12, s)) + 0.55 * smoothstep(0.62, 1.0, s))
	else:
		var s := (k - DUTY) / (1.0 - DUTY)
		var e := s - sin(TAU * s) / TAU * 0.85
		_leg(leg, t + Vector3(0, high * pow(sin(PI * s), 1.2), mid + stride * (e - 0.5)), lerpf(0.55, -0.12, smoothstep(0.35, 1.0, s)) + 0.5 * sin(PI * minf(s * 1.5, 1.0)))


func _body(k: float, low: float, sway: float) -> void:
	_move(Vector3(sin(TAU * k) * 0.006 * sway, -low + cos(TAU * 2.0 * k) * 0.005 * sway, 0))
	_turn("root", _z(sin(TAU * k + 0.4) * 0.05 * sway) * _y(sin(TAU * k) * 0.05 * sway))
	_turn("spine2", _y(-sin(TAU * k) * 0.06 * sway))
	_turn("chest", _y(-sin(TAU * k - 0.5) * 0.05 * sway) * _z(-sin(TAU * k - 0.4) * 0.07 * sway))


func _walk(k: float) -> void:
	_body(k, 0.022, 1.0)
	_shoulders(k, 1.0)
	_neck(0.42 + sin(TAU * 2.0 * k - 0.9) * 0.05, sin(TAU * k + 0.9) * 0.07)
	_jaw(0.1 + 0.05 * sin(TAU * k))
	_tail(0.1, func(i): return sin(TAU * k - 0.7 * i) * 0.13)
	for l in LEGS:
		_step(l, k + float(LEGS[l][5]), STRIDE, -0.05 if l[0] == "F" else 0.0, 0.055 if l[0] == "F" else 0.045)


## The shoulder blades slide with the forelegs.
func _shoulders(k: float, much: float) -> void:
	_turn("clavicle.L", _x(cos(TAU * (k + float(LEGS["FL"][5]) - 0.05)) * -0.13 * much))
	_turn("clavicle.R", _x(cos(TAU * (k + float(LEGS["FR"][5]) - 0.05)) * -0.13 * much))


func _planted(out := 0.0) -> void:
	for l in LEGS:
		var s := 1.0 if l[1] == "L" else -1.0
		_leg(l, _toe(l) + Vector3(s * out, 0, -0.02 if l[0] == "F" else (0.03 if l[1] == "L" else -0.05)), 0.0)


func _detect(k: float) -> void:
	var t := k * 1.2
	_alert(0.0, smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.35, 1.05, t)))


func _alert(k: float, up := 0.0) -> void:
	var br := sin(TAU * 2.0 * k)
	_move(Vector3(sin(TAU * k) * 0.007, -0.04 + br * 0.003 + 0.034 * up, 0.012 - 0.03 * up))
	_turn("root", _x(0.06) * _y(sin(TAU * k) * 0.03))
	_turn("chest", _x(0.05 + br * 0.015))
	_neck(0.3 + br * 0.03 - 0.75 * up, sin(TAU * k + 1.0) * 0.12 + 0.2 * up)
	_turn("head", _x(-0.12))
	_jaw(0.22 + 0.05 * sin(TAU * 6.0 * k) - 0.2 * up)
	_tail(-0.25, func(i): return sin(TAU * k - 0.6 * i) * 0.1)
	_planted(0.012)


func _snap(k: float) -> void:
	var t := k * 0.5
	var back := smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.14, 0.24, t))
	var into := smoothstep(0.14, 0.25, t)
	_move(Vector3(0, -0.035 - 0.02 * into, -0.05 * back + 0.05 * into))
	_turn("root", _x(-0.05 * back + 0.1 * into))
	_turn("chest", _x(0.05 * into))
	_neck_to(lerpf(lerpf(-0.03, 0.05, back), JAW_LOW, into), 0.0, 0.25 * smoothstep(0.3, 0.4, t) * sin((t - 0.3) * 40.0))
	_jaw(0.12 + 0.75 * smoothstep(0.03, 0.15, t) * (1.0 - smoothstep(0.24, SNAP_SHUT, t)))
	_tail(-0.2 * into, func(i): return sin(t * 14.0 - 0.6 * i) * 0.1)
	_planted(0.01)


func _tug(k: float) -> void:
	_body(-k, 0.05, 0.8)
	_turn("root", _x(0.1))                                                 # the haunches up, leaning away from it
	_move(Vector3(0, 0, -0.02 * absf(sin(TAU * k))))
	_neck_to(JAW_LOW, sin(TAU * k) * 0.09, sin(TAU * k + 0.6) * 0.2)
	_jaw(0.14)
	_tail(-0.25, func(i): return sin(TAU * k - 0.6 * i) * 0.16)
	for l in LEGS:
		_step(l, -k + float(LEGS[l][5]), TUG_STRIDE, 0.0 if l[0] == "F" else 0.02, 0.04)
