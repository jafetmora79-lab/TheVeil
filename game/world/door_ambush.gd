extends Node
class_name VeilDoorAmbush
## THE VEIL - a Skitter that sits on the ceiling behind a doorway of a house and waits (supply trips only; trips.gd). It is there before the player comes in, never in view when it is put there, and one can hear it.
##   seen in time (looked up at, from a few steps off): it drops and hunts: then the shut door, the gun and the legs are what they always are
##   walked under: it is on them (moments.on_you): clicked off, or it bites
## Sarah hears it and says over which door. How often: CHANCE by Settings > Scare intensity, one a run (two on a late one).

const CHANCE := [0.15, 0.35, 0.55]
var world: Node
var node: Node3D
var at := Vector3.ZERO                    ## on the ceiling
var under := Vector3.ZERO                 ## the doorway, on the floor
var where: Node                           ## the house
var report := {"set": 0, "seen": 0, "caught": 0, "unseen": true}
static var force := false                 ## (tests)
var _done := {}
var _count := 0
var _t := 0.0
var _voice := 2.0
var _look := 0.0
var _busy := false
var _warned := false
var trees := false                        ## not over a doorway: up a trunk by the way through the woods (forest_trail.gd puts it there: `hang`)
var foot := Vector3.ZERO                  ## where it comes down


func setup(w: Node) -> void:
	world = w


func clear() -> void:
	if node != null and is_instance_valid(node) and not _busy:
		node.queue_free()
		node = null
	_done.clear()
	_count = 0


func _calm() -> bool:
	for c in world.expedition.creatures:
		var ai = c.get("ai")
		if ai != null and is_instance_valid(ai) and String(ai.state) == "CHASE":
			return false
	return not world.player_held() and not world.in_car and not world.player.get("hiding")


func _process(delta: float) -> void:
	if world == null or _busy or world.expedition == null:
		return
	var tr: VeilTrips = world.trips
	if tr == null or not tr.running():
		if node != null or not _done.is_empty():
			clear()
		return
	if node != null and is_instance_valid(node):
		_wait(delta)
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	if trees:
		return
	if _count >= (2 if tr.late() else 1) or (world.expedition.level() < 1 and not force) or not _calm():
		return
	var p: Vector3 = world.player.global_position
	for h in world.expedition.houses.values():
		if not h is Node or not is_instance_valid(h) or not h.ok or _done.has(h):
			continue
		var d: float = (h.house as Node3D).global_position.distance_to(p)
		if d > 24.0 or d < 9.0 or h._inside(h.house.to_local(p)):
			continue
		_done[h] = true
		if force or randf() < CHANCE[clampi(int(Game.settings.get("scare", 1)), 0, 2)]:
			place(h)
		return


## Over an inner doorway, on the side one comes out of when walking in from the front door.
func place(h: Node) -> bool:
	var hunt: VeilHunt = world.expedition.hunt
	var n = hunt._nav(h)
	var outer = null
	for d in n.doors:
		if not _both(n, d["at"]):
			outer = d
			break
	if outer == null:
		return false
	var best := {}
	for d in n.doors:
		var b := _both(n, d["at"])
		if b == Vector2.ZERO:
			continue
		var a: Vector2 = d["at"]
		if a.distance_to(outer["at"]) > (a + b * 0.8).distance_to(outer["at"]):
			b = -b
		var s := a + b * 0.72
		var room := _room(n, s)
		if room.size.x < 1.7 or room.size.y < 1.7:                    # (a cupboard: no room for its legs)
			continue
		if best.is_empty() or a.distance_to(outer["at"]) < best["a"].distance_to(outer["at"]):
			best = {"a": a, "s": s, "b": b}
	if best.is_empty():
		return false
	var floor_at: Vector3 = n.house.to_global(Vector3(best["s"].x, n.floor_y, best["s"].y))
	var top: float = world.fear.ceiling_over(floor_at + Vector3(0, 0.3, 0)) if world.fear else floor_at.y + 2.6
	if not is_finite(top) or top - floor_at.y > 3.6:
		top = floor_at.y + 2.6
	var m := VeilMoments.of(world)
	at = Vector3(floor_at.x, top, floor_at.z)
	under = n.house.to_global(Vector3(best["a"].x, n.floor_y, best["a"].y))
	var face: Vector3 = (under - floor_at).normalized()
	foot = Vector3(at.x, under.y, at.z)
	node = m._make(Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)) * Basis(Vector3.BACK, PI), at))
	node.name = "DoorSkitter"
	node.set_meta("mist", 0.0)
	VeilCreatureLook.skitter_anim(node, "idle")
	where = h
	_count += 1
	_look = 0.0
	_warned = false
	report["set"] += 1
	report["unseen"] = not _sees(0.0)
	return true


## Up a trunk, its head down, where `under` on the way is what it watches.
func hang(xf: Transform3D, p_under: Vector3, p_foot: Vector3) -> void:
	at = xf.origin
	under = p_under
	foot = p_foot
	node = VeilMoments.of(world)._make(xf)
	node.name = "TreeSkitter"
	node.set_meta("mist", 0.0)
	VeilCreatureLook.skitter_anim(node, "idle")
	_look = 0.0
	_warned = false
	report["set"] += 1
	report["unseen"] = not _sees(0.0)


func _room(n, p: Vector2) -> Rect2:
	for r: Rect2 in n.rooms:
		if r.has_point(p):
			return r
	return Rect2()


## The way through a door that has a room on both sides (ZERO: the front door).
func _both(n, a: Vector2) -> Vector2:
	for d: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
		var r1 := _room(n, a + d * 0.6)
		var r2 := _room(n, a - d * 0.6)
		if r1.size != Vector2.ZERO and r2.size != Vector2.ZERO and r1 != r2:
			return d
	return Vector2.ZERO


## Is it in view: `deg` 0 = anywhere on the screen, else within that of the middle.
func _sees(deg: float) -> bool:
	var cam := world.get_viewport().get_camera_3d()
	var c := at - Vector3(0, 0.3, 0)
	if cam == null or (not cam.is_position_in_frustum(c) if deg <= 0.0 else rad_to_deg((-cam.global_basis.z).angle_to(c - cam.global_position)) > deg):
		return false
	return world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, c, 1, [world.player.get_rid()])).is_empty()


func _wait(delta: float) -> void:
	var p: Vector3 = world.player.global_position
	var flat := Vector2(p.x - at.x, p.z - at.z).length()
	if flat > (70.0 if trees else 40.0) and not _sees(0.0):
		node.queue_free()
		node = null
		return
	var same: bool = p.y < at.y and p.y > at.y - 3.4
	_voice -= delta
	if _voice <= 0.0 and flat < 9.0 and same:
		_voice = randf_range(3.5, 6.0)
		Sfx.bank_at("sk_stalk", at, -9.0, 3.5)
	if not _warned and flat < (15.0 if trees else 9.0) and same and world.trips.companion() == "Sarah" and world.trips._near(12.0):
		_warned = true
		world.expedition._hint("Sarah: \"Stop. There's something above that door.\"" if not trees else "Sarah: \"Don't move. Up there. In the tree.\"")
		world.survivors._mark("sv_sarah", under + Vector3(0, 1.9, 0) if not trees else at, 12.0)
	if not _calm() or not same:
		return
	if flat < (4.3 if trees else 1.3):
		_drop_on()
		return
	if flat < (13.0 if trees else 7.0) and flat > 2.0 and _sees(17.0 if not trees else 11.0):
		_look += delta
		if _look > 0.45:
			_come_down()
	else:
		_look = maxf(_look - delta, 0.0)


func _drop_on() -> void:
	_busy = true
	report["caught"] += 1
	var n := node
	node = null
	var m := VeilMoments.of(world)
	m.hold(true)
	Sfx.jumpscare("skitter")
	await m.on_you(n)
	if world.player.health > 0.0:
		m.hold(false)
	_busy = false


## It has been seen: down onto its feet, and after them.
func _come_down() -> void:
	_busy = true
	report["seen"] += 1
	var n := node
	node = null
	Sfx.bank_at("sk_fury", at, 2.0, 6.0)
	var to := foot
	var face: Vector3 = ((world.player.global_position - to) * Vector3(1, 0, 1)).normalized()
	var q0 := n.global_basis.get_rotation_quaternion()
	var q1 := Basis(Vector3.UP, atan2(face.x, face.z)).get_rotation_quaternion()
	var size := n.global_basis.get_scale()
	var t := 0.0
	while t < 0.38:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.38, 1.0)
		n.global_transform = Transform3D(Basis(q0.slerp(q1, smoothstep(0.0, 0.8, k))).scaled(size), at.lerp(to, k * k))
	Sfx.bank_at("ss_ground", to, 0.0, 6.0)
	var ex = world.expedition
	var ai: Node = ex.make_hunter("skitter", to, [to], 70.0) if ex.active() else null
	if ai != null:
		ai.body.set_meta("mist", 0.0)
		ai.body.global_basis = Basis(q1).scaled(ai.body.global_basis.get_scale())
		ai.mind = ex.hunt
		ex.creatures.append({"node": ai.body, "ai": ai, "kind": "skitter", "role": "hunter", "exit": to, "born_el": float(ex.st().get("elapsed", 0.0)), "born": Game.play_time, "ref": to, "ref_t": 0.0})
		ai.told(world.player.global_position, true)
	n.queue_free()
	_busy = false
