extends Node3D
## THE VEIL - one long Mist Tentacle, driven as ONE living limb (2026-12-24). It wears the Meshy tentacle, uncoiled (MON_tentacle_long.glb, game/tools/blender/unroll_tentacle.py: the
## coiled original crumples when it is stretched out, its bones hold pieces of two different turns).
##
## A scene places it as a child of some frame (all points below are in the parent's frame) and moves only this:
##   gate / inward   the opening it comes through and the way in; everything behind the gate lies straight outside
##   feed            metres of it inside
##   head            where the tip is wanted; the length that is not needed to get there rears up in an arch over it
##   point           the way the tip points as it gets there
##   writhe, hook    how much it squirms along its length; how much the tip curls under
##   wrap, wrap_at   0..1: the end of it winds round an upright thing at wrap_at (a leg)
## The rest makes itself: the arch, the lag of the middle behind a fast head (a whip), a slow roll, swallowing bulges, the floor and the edge of the opening.

const MODEL := "res://game/prototypes/monsters_meshy/MON_tentacle_long.glb"
const TEXTURE := "res://game/prototypes/monsters_meshy/MON_tentacle_medium_Image_0.png"
const SHADER := preload("res://game/enemies/tentacle_limb.gdshader")
const MODEL_LEN := 9.14
const RADII := [1.0, 0.8, 0.59, 0.59, 0.59, 0.57, 0.57, 0.46, 0.45, 0.4, 0.32, 0.2, 0.16, 0.11, 0.06]      ## of the model, evenly along it

var size := 0.62
var upright := false                      ## it comes up out of the ground (gate below it, inward = up): no edge to pass under, no side of the opening
var gate := Vector3.ZERO
var inward := Vector3(-1, 0, 0)
var gap_top := 0.9                        ## the opening's upper edge (parent's y)
var floor_y := 0.0
var feed := 0.0
var head := Vector3.ZERO
var point := Vector3(-1, 0, 0)
var writhe := 1.0
var hook := 0.0
var wrap := 0.0
var wrap_at := Vector3.ZERO
var wrap_r := 0.07
var skel: Skeleton3D
var points: PackedVector3Array = []       ## where the bones are now (parent's frame), root to tip
var report := {}
var _step := 0.0
var _t := 0.0
var _hv := Vector3.ZERO
var _last_head := Vector3.INF
var _arch := 0.5


func _ready() -> void:
	var m := (load(MODEL) as PackedScene).instantiate() as Node3D
	m.name = "Model"
	add_child(m)
	skel = m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_step = MODEL_LEN / (skel.get_bone_count() - 1)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("albedo_tex", load(TEXTURE))
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).extra_cull_margin = 60.0
	points.resize(skel.get_bone_count())
	_t = randf() * 10.0
	pose(0.0)


func length() -> float:
	return MODEL_LEN * size


func radius_at(s: float) -> float:
	var k := clampf(s / length(), 0.0, 1.0) * (RADII.size() - 1)
	var i := mini(int(k), RADII.size() - 2)
	return lerpf(RADII[i], RADII[i + 1], k - i) * size


func tip() -> Vector3:
	return points[points.size() - 1]


func _process(delta: float) -> void:
	if is_visible_in_tree():
		pose(delta)


static func _bez(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return a * (u * u * u) + b * (3.0 * u * u * t) + c * (3.0 * u * t * t) + d * (t * t * t)


func pose(delta: float) -> void:
	if skel == null:
		return
	_t += delta
	if delta > 0.0 and _last_head.is_finite():
		_hv = _hv.lerp((head - _last_head) / delta, minf(delta * 14.0, 1.0)).limit_length(16.0)
	_last_head = head
	var total := length()
	var n := points.size()
	var inside := clampf(feed, 0.0, total - 0.3)
	var s_gate := total - inside
	var side := inward.cross(Vector3.UP).normalized()
	if upright:
		side = (point * Vector3(1, 0, 1)).cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
	# ---- the wound end
	var wound := minf(wrap * 1.15, inside * 0.6)
	var to_gate := (gate - wrap_at) * Vector3(1, 0, 1)
	to_gate = to_gate.normalized() if to_gate.length() > 0.01 else -inward
	var e1 := -to_gate                                         # it arrives beside the leg, going past it, and turns round it
	var e0 := e1.cross(Vector3.UP).normalized()
	var reach := maxf(inside - wound, 0.05)
	var h := head
	var aim := Vector3(point.x, minf(point.y, 0.15), point.z).normalized()      # (it hangs over things like a snake: it never points at the ceiling, that folds it)
	if wrap > 0.001:
		h = head.lerp(wrap_at + e0 * (wrap_r + 0.05), minf(wrap * 3.0, 1.0))
		aim = aim.lerp(e1, minf(wrap * 3.0, 1.0)).normalized()
	# ---- the curve from the gate to the head: the arch takes up the length that is left over
	var d := gate.distance_to(h)
	if d > reach * 0.97:
		h = gate + (h - gate) * (reach * 0.97 / maxf(d, 0.001))
		d = reach * 0.97
	var arm := clampf(d * 0.45, 0.12, 1.2)
	var lo := 0.0
	var hi := 5.0
	var table := PackedVector3Array()
	table.resize(33)
	var lens := PackedFloat32Array()
	lens.resize(33)
	for it in 9:
		_arch = (lo + hi) * 0.5
		var c1 := gate + inward * arm + Vector3.UP * _arch * 0.75
		var c2 := h - aim * arm + Vector3.UP * _arch
		var sum := 0.0
		for i in 33:
			table[i] = _bez(gate, c1, c2, h, i / 32.0)
			if i > 0:
				sum += table[i].distance_to(table[i - 1])
			lens[i] = sum
		if sum > reach:
			hi = _arch
		else:
			lo = _arch
	var got := maxf(lens[32], 0.001)
	# ---- the bones
	var ti := 1
	for i in n:
		var s := i * _step * size
		var u := s - s_gate                                    # metres in from the gate
		var p: Vector3
		var r := radius_at(s)
		if u <= 0.0:
			p = gate - inward * -u
		elif u <= reach or wrap <= 0.001:
			var want := minf(u / reach, 1.0) * got
			while ti < 32 and lens[ti] < want:
				ti += 1
			p = table[ti - 1].lerp(table[ti], clampf((want - lens[ti - 1]) / maxf(lens[ti] - lens[ti - 1], 0.0001), 0.0, 1.0))
			var k := u / maxf(inside, 0.01)
			p -= (_hv * 0.045).limit_length(d * 0.16) * sin(PI * clampf(u / reach, 0.0, 1.0))                              # the middle trails a fast head: a whip, not a stick
			var a := writhe * 0.13 * smoothstep(0.0, 0.7, u) * (0.45 + 0.55 * k) * (1.0 - wrap * 0.8)
			p += side * (sin(u * 3.6 - _t * 5.2) + 0.45 * sin(u * 7.9 - _t * 8.3 + 1.0)) * a
			p.y += sin(u * 4.4 - _t * 6.1 + 2.0) * a * 0.55
		else:
			var th := (u - reach) / (wrap_r + r + 0.02)
			p = wrap_at + (e0 * cos(th) + e1 * sin(th)) * (wrap_r + r) + Vector3.UP * minf(th * 0.022, 0.4)
		if not upright:
			p.y = maxf(p.y, floor_y + maxf(r * 0.85, 0.08))
		elif u > 1.2:                                          # clear of its hole: it lies on the road, not in it
			p.y = maxf(p.y, lerpf(p.y, floor_y + maxf(r * 0.85, 0.08), smoothstep(1.2, 2.2, u)))
		var near := 1.0 - smoothstep(0.35, 0.8, u)              # under the edge of the opening
		if not upright and u > -0.6 and near > 0.0:
			p.y = lerpf(p.y, minf(p.y, maxf(gap_top - r - 0.03, floor_y + r * 0.6)), near)
		points[i] = p
	# ---- no elbows: two passes of smoothing along the part that is in the open
	if wrap < 0.3:
		for pass_i in 2:
			var prev := points[0]
			for i in range(1, n - 1):
				var here := points[i]
				if points[i].distance_to(gate) > 0.45 and i * _step * size > s_gate:
					points[i] = here * 0.5 + (prev + points[i + 1]) * 0.25
				prev = here
	# ---- the tip curls under (or up)
	if absf(hook) > 0.01 and wrap < 0.3:
		var k0 := n - 9
		var ax := (points[k0] - points[k0 - 1]).cross(Vector3.UP)
		ax = ax.normalized() if ax.length() > 0.02 else side
		var old := points.duplicate()
		for i in range(k0 + 1, n):
			points[i] = points[i - 1] + (old[i] - old[i - 1]).rotated(ax, -hook * 0.11 * (i - k0))
			if not upright or i * _step * size - s_gate > 1.2:
				points[i].y = maxf(points[i].y, floor_y + 0.08)
	# ---- the frames along it, carried without twist, and the whole of it slowly rolling
	var x := side
	var roll := sin(_t * 0.9) * 0.5
	var glob := Transform3D()
	var bad := 0.0
	for i in n:
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, n - 1)]
		var y := (b - a).normalized() if a.distance_to(b) > 0.0001 else inward
		x = (x - y * x.dot(y))
		x = x.normalized() if x.length() > 0.001 else y.cross(Vector3.UP).normalized()
		var z := x.cross(y)
		var rx := x * cos(roll) + z * sin(roll)
		var swell := 1.0 + 0.07 * maxf(sin(i * 0.75 - _t * 7.0), 0.0)            # something being swallowed, or pushed along
		glob = Transform3D(Basis(rx * size * swell, y * size, rx.cross(y) * size * swell), points[i])
		skel.set_bone_global_pose_override(i, glob, 1.0, true)
		if i > 1 and i < n - 5:                                 # (the thin end may curl as it likes)
			bad = maxf(bad, (points[i] - points[i - 1]).normalized().angle_to((points[i + 1] - points[i]).normalized()))
	if bad > float(report.get("sharpest_bend", 0.0)):
		report["sharpest_bend"] = bad
		report["sharpest_at"] = "head %s feed %.2f arch %.2f d %.2f wrap %.2f hv %s" % [head, feed, _arch, d, wrap, _hv]
