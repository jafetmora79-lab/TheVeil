extends Node
## THE VEIL - a Skitter posed by hand, frame by frame, out of its own skeleton (hound_gait.gd's bending): for what no clip does. Every leg by itself, between drawn in (1) and reaching out (0): `legs`.
## Used by the slow scares (game/encounters/slow_scares.gd) and by the tool that makes its death (game/tools/build_skitter_death.gd).
const GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const LEGS := ["Leg0_L", "Leg1_R", "Leg2_L", "Leg3_R", "Leg4_L", "Leg5_R"]
## the bends of a leg from straight out (degrees; down = towards the belly): upper, lower, foot
const REACH := [38.0, -14.0, -58.0]                 ## standing wide
const TUCKED := [66.0, -84.0, -112.0]               ## the knees up beside the body, the feet under it: as small as it gets
const HUG := [-22.0, -88.0, -150.0]                 ## round something it holds to its belly

static var _known := {}
var n: Node3D
var ap: AnimationPlayer
var sk: Skeleton3D
var g
var m := {}
var legs := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]          ## how far each is drawn in
var small: Array = TUCKED                            ## what "drawn in" is
var wide: Array = REACH
var tilt := 0.0                                      ## the head to one side
var nod := 0.0
var restless := 0.0                                  ## a tremor in the legs (0 = dead still)
var _now := [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var _t := 0.0
var _tilt := 0.0


static func of(skitter: Node3D) -> Node:
	var p = load("res://game/enemies/skitter_pose.gd").new()
	p.name = "Pose"
	p.n = skitter
	skitter.add_child(p)
	return p


func _ready() -> void:
	sk = n.find_children("*", "Skeleton3D", true, false)[0]
	ap = n.find_children("*", "AnimationPlayer", true, false)[0]
	ap.stop(true)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	g = GAIT.rig(sk)
	m = measure(n, sk)
	process_priority = 5
	pose()


## At once as `legs` says, without the way there.
func now() -> void:
	_now = legs.duplicate()
	pose()


## Back to its clips.
func done() -> void:
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	queue_free()


func face() -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(sk.find_bone("Head")) * (m["face"] as Vector3))


func tip(i: int) -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(sk.find_bone(LEGS[i] + "_Foot")) * (m["tips"][LEGS[i]] as Vector3))


func _process(dt: float) -> void:
	_t += dt
	for i in 6:
		_now[i] = lerpf(_now[i], legs[i], minf(1.0, dt * 9.0))
	_tilt = lerpf(_tilt, tilt, minf(1.0, dt * 7.0))
	pose()


func pose() -> void:
	sk.reset_bone_poses()
	for i in 6:
		var a := []
		for s in 3:
			a.append(deg_to_rad(lerpf(wide[s], small[s], _now[i]) + restless * (3.0 + 2.0 * s) * sin(_t * (9.0 + i) + i * 2.1 - s)))
		leg(g, sk, m, LEGS[i], m["outs"][LEGS[i]], a, 1.0)
	g._turn("Head", Quaternion(Vector3.BACK, _tilt) * Quaternion(Vector3.RIGHT, nod))


## A leg along `out`, each of its three parts at its own angle to the floor; k: from where it was (0) to there (1).
static func leg(rig, s3: Skeleton3D, about: Dictionary, l: String, out: Vector3, a: Array, k: float) -> void:
	var names := [l + "_Up", l + "_Lo", l + "_Foot"]
	for s in 3:
		var here := s3.get_bone_global_pose(s3.find_bone(names[s]))
		var end: Vector3 = s3.get_bone_global_pose(s3.find_bone(names[s + 1])).origin if s < 2 else here * (about["tips"][l] as Vector3)
		var want := out * cos(a[s]) + Vector3.UP * sin(a[s])
		rig._turn(names[s], Quaternion.IDENTITY.slerp(Quaternion((end - here.origin).normalized(), want.normalized()), k))


## What the model is like: "tips" (the end of each leg, in its foot bone), "outs" (which way each stands from the body), "hull" (points of the body, in the bone "Body"), "face" (the front of the head, in its bone). Once.
static func measure(node: Node3D, s3: Skeleton3D) -> Dictionary:
	if not _known.is_empty():
		return _known
	var tips := {}
	var outs := {}
	var hull: PackedVector3Array = []
	var face_at := Vector3.ZERO
	var best_z := -INF
	for l in LEGS:
		tips[l] = Vector3.ZERO
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var b = arr[Mesh.ARRAY_BONES]
			var w = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = b.size() / v.size()
			for i in v.size():
				var best := 0
				for k in per:
					if w[i * per + k] > w[i * per + best]:
						best = k
				var bind: int = b[i * per + best]
				var bone := mi.skin.get_bind_bone(bind)
				if bone < 0:
					bone = s3.find_bone(mi.skin.get_bind_name(bind))
				var nm := s3.get_bone_name(bone)
				var p := mi.skin.get_bind_pose(bind) * v[i]
				if nm == "Body" and i % 9 == 0:
					hull.append(p)
				elif nm == "Head":
					var z := (s3.get_bone_global_rest(bone) * p).z
					if z > best_z:
						best_z = z
						face_at = p
				elif nm.ends_with("_Foot"):
					var l := nm.trim_suffix("_Foot")
					if p.length() > (tips[l] as Vector3).length():
						tips[l] = p
	var mid := s3.get_bone_global_rest(s3.find_bone("Body")).origin
	for l in LEGS:
		var t: Vector3 = s3.get_bone_global_rest(s3.find_bone(l + "_Foot")) * (tips[l] as Vector3)
		outs[l] = ((t - mid) * Vector3(1, 0, 1)).normalized()
	_known = {"tips": tips, "outs": outs, "hull": hull, "face": face_at}
	return _known
