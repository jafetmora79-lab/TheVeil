extends RefCounted
class_name VeilGetUp
## THE VEIL - getting up off the floor, the way a hurt person does: from lying on the front, the hands come under and push back on to all fours; one foot is brought forward and set down; a hand on that knee,
## the back comes up; and the weight goes over it until the other foot is beside it. It is worked out, not played (no model came with a clip for it): where the hips, the back, the hands and the feet are at each
## moment is in KEYS, and the arms and legs are bent to reach (two-bone IK), so a foot or a hand that is down stays where it is. It fits any of our skeletons. Used by NpcAnimator.set_downed("").
## All places: right, up, forward of the character's own spot, in hip heights.  Test: game/tests/get_up_test.gd
const SECONDS := 2.5
const BLEND := 0.24                     ## the share of it in which the lying pose goes over into this one
const CLEAR := 0.93                     ## from here on they can walk off
## share: hips, back (degrees forward), head (degrees forward), hands L / R with how flat on the ground they are, ankles L / R with how far the toes point down
const KEYS := [
	{"t": 0.0, "hips": Vector3(0.0, 0.25, 0.05), "back": 88.0, "head": 60.0, "hl": Vector3(-0.27, 0.07, 0.40), "hr": Vector3(0.27, 0.07, 0.42), "flat_l": 1.0, "flat_r": 1.0, "fl": Vector3(-0.12, 0.12, -0.68), "fr": Vector3(0.12, 0.12, -0.68), "tl": 80.0, "tr": 80.0, "kl": 1.0, "kr": 1.0},
	{"t": 0.14, "hips": Vector3(0.0, 0.30, -0.03), "back": 90.0, "head": 45.0, "hl": Vector3(-0.23, 0.07, 0.24), "hr": Vector3(0.23, 0.07, 0.26), "flat_l": 1.0, "flat_r": 1.0, "fl": Vector3(-0.12, 0.12, -0.70), "fr": Vector3(0.12, 0.12, -0.70), "tl": 80.0, "tr": 80.0, "kl": 1.0, "kr": 1.0},
	{"t": 0.32, "hips": Vector3(0.0, 0.49, -0.30), "back": 113.0, "head": 55.0, "hl": Vector3(-0.21, 0.07, 0.13), "hr": Vector3(0.21, 0.07, 0.15), "flat_l": 1.0, "flat_r": 1.0, "fl": Vector3(-0.12, 0.12, -0.70), "fr": Vector3(0.12, 0.12, -0.70), "tl": 80.0, "tr": 80.0, "kl": 1.0, "kr": 1.0},
	{"t": 0.40, "hips": Vector3(-0.03, 0.51, -0.32), "back": 110.0, "head": 42.0, "hl": Vector3(-0.21, 0.07, 0.13), "hr": Vector3(0.24, 0.10, 0.14), "flat_l": 1.0, "flat_r": 1.0, "fl": Vector3(-0.12, 0.12, -0.70), "fr": Vector3(0.17, 0.22, -0.36), "tl": 80.0, "tr": 35.0, "kl": 1.0, "kr": 0.35},
	{"t": 0.48, "hips": Vector3(-0.02, 0.50, -0.31), "back": 86.0, "head": 28.0, "hl": Vector3(-0.21, 0.16, 0.10), "hr": Vector3(0.20, 0.42, 0.02), "flat_l": 1.0, "flat_r": 0.6, "fl": Vector3(-0.12, 0.12, -0.70), "fr": Vector3(0.14, 0.16, -0.06), "tl": 80.0, "tr": 0.0, "kl": 1.0, "kr": 0.0},
	{"t": 0.60, "hips": Vector3(0.0, 0.49, -0.30), "back": 34.0, "head": 14.0, "hl": Vector3(-0.17, 0.42, -0.02), "hr": Vector3(0.17, 0.58, 0.06), "flat_l": 0.4, "flat_r": 0.7, "fl": Vector3(-0.12, 0.12, -0.70), "fr": Vector3(0.14, 0.16, -0.06), "tl": 80.0, "tr": 0.0, "kl": 1.0, "kr": 0.0},
	{"t": 0.70, "hips": Vector3(0.03, 0.59, -0.20), "back": 46.0, "head": 20.0, "hl": Vector3(-0.17, 0.50, 0.10), "hr": Vector3(0.17, 0.60, 0.10), "flat_l": 0.3, "flat_r": 0.7, "fl": Vector3(-0.12, 0.14, -0.66), "fr": Vector3(0.14, 0.16, -0.06), "tl": 70.0, "tr": 0.0, "kl": 0.6, "kr": 0.0},
	{"t": 0.83, "hips": Vector3(0.05, 0.86, -0.06), "back": 24.0, "head": 12.0, "hl": Vector3(-0.23, 0.80, 0.10), "hr": Vector3(0.22, 0.78, 0.14), "flat_l": 0.0, "flat_r": 0.2, "fl": Vector3(-0.15, 0.25, -0.34), "fr": Vector3(0.14, 0.16, -0.06), "tl": 32.0, "tr": 0.0, "kl": 0.0, "kr": 0.0},
	{"t": 0.92, "hips": Vector3(0.01, 0.97, -0.02), "back": 9.0, "head": 6.0, "hl": Vector3(-0.23, 0.93, 0.04), "hr": Vector3(0.23, 0.92, 0.06), "flat_l": 0.0, "flat_r": 0.0, "fl": Vector3(-0.16, 0.16, -0.06), "fr": Vector3(0.14, 0.16, -0.06), "tl": 0.0, "tr": 0.0, "kl": 0.0, "kr": 0.0},
	{"t": 1.0, "hips": Vector3(0.0, 0.995, 0.0), "back": 2.0, "head": 2.0, "hl": Vector3(-0.21, 0.95, 0.02), "hr": Vector3(0.21, 0.95, 0.02), "flat_l": 0.0, "flat_r": 0.0, "fl": Vector3(-0.16, 0.16, -0.06), "fr": Vector3(0.14, 0.16, -0.06), "tl": 0.0, "tr": 0.0, "kl": 0.0, "kr": 0.0}]
var a: NpcAnimator
var sk: Skeleton3D
var F := Vector3.BACK
var U := Vector3.UP
var R := Vector3.RIGHT
var t := 0.0
var _h := 1.0                           ## hip height
var _from_rot := {}
var _from_hips := Vector3.ZERO
var _from := {}                         ## hands and feet as they lay


func begin(an: NpcAnimator) -> void:
	a = an
	sk = an.skel
	F = an.F
	R = an.R
	_h = sk.get_bone_global_rest(a.bone("Hips")).origin.y
	for i in sk.get_bone_count():
		_from_rot[i] = sk.get_bone_pose_rotation(i)
	_from_hips = sk.get_bone_pose_position(a.bone("Hips")) + Vector3(0, sk.position.y, 0)
	for side in ["Left", "Right"]:
		for l in [["UpperArm", "LowerArm", "Hand"], ["UpperLeg", "LowerLeg", "Foot"]]:
			var p0 := a._gp(side + l[0]).origin
			var p1 := a._gp(side + l[1]).origin
			var p2 := a._gp(side + l[2]).origin
			_from[side + l[2]] = {"at": p2, "pole": (p1 - (p0 + p2) * 0.5).normalized(), "basis": a._gp(side + l[2]).basis.orthonormalized().get_rotation_quaternion()}


static func key(share: float) -> Dictionary:
	var i := 0
	while i < KEYS.size() - 2 and share > float(KEYS[i + 1]["t"]):
		i += 1
	var p: Dictionary = KEYS[i]
	var q: Dictionary = KEYS[i + 1]
	var k := smoothstep(0.0, 1.0, clampf((share - float(p["t"])) / (float(q["t"]) - float(p["t"])), 0.0, 1.0))
	var out := {}
	for n in p:
		out[n] = lerp(p[n], q[n], k)
	return out


func _at(v: Vector3) -> Vector3:
	return (R * v.x + U * v.y + F * v.z) * _h


func _rest(n: String) -> Transform3D:
	return sk.get_bone_global_rest(a.bone(n))


## The turn that takes one direction, with one side of it, to another.
static func _turn(d0: Vector3, s0: Vector3, d1: Vector3, s1: Vector3) -> Basis:
	var f := func(d: Vector3, s: Vector3) -> Basis:
		var x := d.normalized()
		var y := (s - x * s.dot(x)).normalized()
		return Basis(x, y, x.cross(y))
	return (f.call(d1, s1) as Basis) * (f.call(d0, s0) as Basis).transposed()


## Sets bone `n` to `b` (skeleton space), its parents being set already; returns where it is.
func _place(n: String, b: Basis) -> void:
	var i := a.bone(n)
	if i < 0:
		return
	var p := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * b).get_rotation_quaternion())


## An arm or a leg from where it hangs to `goal`, its elbow / knee toward `pole`. `pole0`: which way that joint bends in the model's own pose.
func _limb(up: String, low: String, tip: String, goal: Vector3, pole: Vector3, pole0: Vector3) -> void:
	var s := a._gp(up).origin
	var l1 := _rest(up).origin.distance_to(_rest(low).origin)
	var l2 := _rest(low).origin.distance_to(_rest(tip).origin)
	var d := goal - s
	var len := clampf(d.length(), absf(l1 - l2) * 1.02, (l1 + l2) * 0.995)
	var dir := d.normalized()
	var side := (pole - dir * pole.dot(dir)).normalized()
	var c := clampf((l1 * l1 + len * len - l2 * l2) / (2.0 * l1 * len), -1.0, 1.0)
	var mid := s + dir * l1 * c + side * l1 * sqrt(1.0 - c * c)
	var end := s + dir * len
	var u0 := _rest(low).origin - _rest(up).origin
	var v0 := _rest(tip).origin - _rest(low).origin
	_place(up, _turn(u0, pole0, mid - s, side) * _rest(up).basis.orthonormalized())
	_place(low, _turn(v0, pole0, end - mid, side) * _rest(low).basis.orthonormalized())


## One frame. False once they stand.
func step(dt: float) -> bool:
	t += dt / SECONDS
	var share := minf(t, 1.0)
	var k := key(share)
	var hips := a.bone("Hips")
	for i in sk.get_bone_count():                                    # (fingers, and whatever is not named below: at ease)
		sk.set_bone_pose_rotation(i, (a._rest[i] as Basis).get_rotation_quaternion())
	var pi := sk.get_bone_parent(hips)
	var px := sk.get_bone_global_pose(pi) if pi >= 0 else Transform3D()
	sk.set_bone_pose_position(hips, px.affine_inverse() * _at(k["hips"]))
	var w := smoothstep(0.0, 1.0, minf(share / BLEND, 1.0))          # out of the lying pose
	var ax := U.cross(F).normalized()
	var back := deg_to_rad(k["back"])
	var bend := func(n: String, ang: float) -> void:
		if a.bone(n) >= 0:
			_place(n, Basis(ax, ang) * _rest(n).basis.orthonormalized())
	bend.call("Hips", back * 0.82)
	bend.call("Spine", back * 0.92)
	bend.call("Chest", back * 1.0)
	bend.call("UpperChest", back * 1.06)
	bend.call("Neck", lerpf(back, deg_to_rad(k["head"]), 0.6))
	bend.call("Head", deg_to_rad(k["head"]))
	if w < 1.0:
		for n in ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"]:
			var i := a.bone(n)
			if i >= 0:
				sk.set_bone_pose_rotation(i, (_from_rot[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), w))
		sk.set_bone_pose_position(hips, _from_hips.lerp(sk.get_bone_pose_position(hips), w))
	for side in ["Left", "Right"]:
		var o := -1.0 if side == "Left" else 1.0
		var s := "l" if side == "Left" else "r"
		if a.bone(side + "Shoulder") >= 0:
			_place(side + "Shoulder", Basis(ax, back * 1.06) * _rest(side + "Shoulder").basis.orthonormalized())
		var flat: float = k["flat_" + s]
		_limb(side + "UpperArm", side + "LowerArm", side + "Hand", _goal(side + "Hand", _at(k["h" + s]), w, 0.055), _pole(side + "Hand", -F + R * o * lerpf(0.25, 0.7, flat) + U * 0.2 * flat, w), -F)
		# the hand: flat on the floor (or on the knee), fingers forward; else it goes with the forearm
		var h: String = side + "Hand"
		var m: String = side + "MiddleProximal"
		if a.bone(m) >= 0 and flat > 0.01:
			var d0 := _rest(m).origin - _rest(h).origin
			var loose := a._gp(h).basis.orthonormalized()
			var down := _turn(d0, -U, F + R * o * 0.2 - U * (0.0 if flat > 0.9 else 0.35), -U + F * -0.05) * _rest(h).basis.orthonormalized()
			_place(h, Basis(loose.get_rotation_quaternion().slerp(down.get_rotation_quaternion(), smoothstep(0.0, 1.0, flat))))
		var kneel: float = k["k" + s]
		_limb(side + "UpperLeg", side + "LowerLeg", side + "Foot", _goal(side + "Foot", _at(k["f" + s]), w, 0.06), _pole(side + "Foot", F * lerpf(1.0, 0.45, kneel) - U * kneel + R * o * 0.12, w), F)
		_place(side + "Foot", Basis(ax, deg_to_rad(k["t" + s])) * _rest(side + "Foot").basis.orthonormalized())
		if w < 1.0:
			for n in [h, side + "Foot"]:
				_place(n, Basis((_from[n]["basis"] as Quaternion).slerp(a._gp(n).basis.orthonormalized().get_rotation_quaternion(), w)))
		if a.bone(side + "Toes") >= 0:
			_place(side + "Toes", Basis(ax, deg_to_rad(maxf(k["t" + s] - 70.0, 0.0))) * _rest(side + "Toes").basis.orthonormalized())
	# the twist of the limbs in the lying clip is not quite this one's: a moment's blend; and at the end into the way they stand
	var v := smoothstep(0.0, 1.0, minf(share / 0.1, 1.0))
	var e := smoothstep(0.9, 1.0, share)
	if v < 1.0 or e > 0.0:
		for i in sk.get_bone_count():
			var q := (_from_rot[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), v)
			sk.set_bone_pose_rotation(i, q.slerp((a._rest[i] as Basis).get_rotation_quaternion(), e))
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips).lerp(a._rest_pos.get(hips, Vector3.ZERO), e))
	var knees := minf(a._gp("LeftLowerLeg").origin.y, a._gp("RightLowerLeg").origin.y)
	if share < 0.8 and knees < 0.05 * _h:
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + px.basis.inverse() * U * (0.05 * _h - knees))
	return t < 1.0


## Where a hand or a foot is on its way from where it lay to `to`: never in the floor.
func _goal(n: String, to: Vector3, w: float, least: float) -> Vector3:
	var p := (_from[n]["at"] as Vector3).lerp(to, w)
	return Vector3(p.x, maxf(p.y, least * _h * w), p.z) if w < 1.0 else p


func _pole(n: String, to: Vector3, w: float) -> Vector3:
	return (_from[n]["pole"] as Vector3).slerp(to.normalized(), w) if w < 1.0 else to
