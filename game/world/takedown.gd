extends Node
class_name VeilTakedown
## THE VEIL - how a creature kills (game/world/death_sequence.gd, game/world/world_edge.gd):
##   down  - the view is torn round to it, it hits, over on the back with the head on the floor
##   on it - it is over them and bites, three times, everything further and further away
##   drag  - black for a breath; the eyes come open once more where they fell: their own body, face down, being dragged off by the ankles, in jerks, away
##           from the view: down the room and out of the light, or out of doors into the mist
## Whatever killed them does it: the very creature that stood there, not another one. A room too small for the drag ends with the bites.
## The caller owns the camera, the last fade and YOU DIED. Nothing here is undone: a death is always followed by a load.

const HOUND := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const SKITTER := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const GAIT := preload("res://game/prototypes/monsters_meshy/hound_gait.gd")
const NEAR := 5.5                          ## what is this close to the player when they die is what killed them

var world: Node
var cam: Camera3D
var report := {}


## {node, kind} of whatever is on the player now; {} when no creature is.
static func killer_of(w: Node) -> Dictionary:
	var at: Vector3 = w.player.global_position
	var best := {}
	var d0 := NEAR
	for ai in w.get_tree().get_nodes_in_group("veil_hunter"):
		var b = ai.get("body")
		if b is Node3D and is_instance_valid(b) and (b as Node3D).is_visible_in_tree():
			var d := (b as Node3D).global_position.distance_to(at)
			if d < d0:
				d0 = d
				best = {"node": b, "kind": String(ai.sound_kind)}
	if not best.is_empty():
		return best
	for n in w.find_children("*", "Node3D", true, false):              # a scene's own, with no hunter's mind (the pack from the vent, the one from the ceiling)
		var f := String(n.scene_file_path).get_file()
		if f == "" or not (f.contains("Hound") or f.contains("hound") or f.contains("kitter") or f.contains("hellcrawler")):
			continue
		if not (n as Node3D).is_visible_in_tree():
			continue
		var d := (n as Node3D).global_position.distance_to(at)
		if d < minf(d0, 3.2):
			d0 = d
			best = {"node": n, "kind": "skitter" if f.contains("kitter") else ("crab" if f.contains("hellcrawler") else "hound")}
	return best


## One made for it, out of the player's sight (behind them): a death with nothing near, inside a building.
static func bring(w: Node, parent: Node) -> Dictionary:
	var eye: Vector3 = w.player.camera.global_position
	var back: Vector3 = (w.player.camera.global_basis.z * Vector3(1, 0, 1)).normalized()
	var dir := back
	for k in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
		if _free(w, eye - Vector3(0, 0.8, 0), back.rotated(Vector3.UP, k), 3.4) > 3.2:
			dir = back.rotated(Vector3.UP, k)
			break
	var n := (load(VeilMeshyNpcs.monster_scene(SKITTER)) as PackedScene).instantiate() as Node3D
	n.name = "DeathSkitter"
	parent.add_child(n)
	n.global_position = eye + dir * 3.0 + Vector3(0, -1.2, 0)
	VeilCreatureLook.apply_skitter(n, eye.y - 1.6)
	return {"node": n, "kind": "skitter"}


static func _free(w: Node, from: Vector3, dir: Vector3, far: float) -> float:
	var h: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * far, 1, [w.player.get_rid()]))
	return from.distance_to(h["position"]) if h else far


func _snd(id: String, at: Vector3, db := 0.0) -> void:
	if Sfx.bank(id):
		Sfx.bank_at(id, at, db, 10.0)
	else:
		Sfx.play(id, at, db)


func _behind(foot: Vector3, e: Vector3) -> float:
	return maxf(_free(world, foot, -e, 3.0) - 0.4, 0.0)


func _floor(p: Vector3) -> Vector3:
	var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), p - Vector3(0, 3.0, 0), 1, [world.player.get_rid()]))
	return h["position"] if h else p


## Whoever drove it may go on doing so: from here on it is a double of it, exactly where it stood, and the other is not seen any more.
func _mine(was: Node3D, kind: String) -> Node3D:
	if was.get_parent() == get_parent() and String(was.name).begins_with("DeathSkitter"):
		still(was)
		return was
	var path: String = was.scene_file_path if was.scene_file_path != "" else VeilMeshyNpcs.monster_scene(SKITTER if kind == "skitter" else HOUND)
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.name = "DeathCreature"
	add_child(n)
	still(n)
	n.global_transform = was.global_transform
	n.set_meta("mist", 0.0)                                               # (it was there: it does not come out of the mist again)
	if kind == "skitter":
		VeilCreatureLook.apply_skitter(n, was.global_position.y)
	else:
		VeilCreatureLook.apply_ground(n, was.global_position.y)
	still(was)
	was.visible = false
	return n


## Nothing but this moves it now.
static func still(n: Node3D) -> void:
	for ai in n.get_tree().get_nodes_in_group("veil_hunter"):
		if ai.get("body") == n:
			ai.process_mode = Node.PROCESS_MODE_DISABLED
	if n.has_meta("tween") and (n.get_meta("tween") as Tween).is_valid():
		(n.get_meta("tween") as Tween).kill()
	n.set_physics_process(false)
	n.set_process(false)
	for c in [n] + n.find_children("*", "CollisionObject3D", true, false):
		if c is CollisionObject3D:
			(c as CollisionObject3D).collision_layer = 0
			(c as CollisionObject3D).collision_mask = 0


func _anim(n: Node) -> AnimationPlayer:
	return n.find_child("AnimationPlayer", true, false) as AnimationPlayer


func _clip(n: Node3D, names: Array, speed := 1.0, blend := 0.1) -> void:
	var ap := _anim(n)
	if ap == null:
		return
	for c in names:
		if ap.has_animation(c):
			ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
			ap.play(c, blend)
			ap.speed_scale = speed
			return


func _tick() -> float:
	await Game.clock.frame
	return minf(get_process_delta_time(), 0.05)


## `drag`: which way they are dragged (ZERO: wherever the way is longest); `others`: more of its kind that take the other ankle.
func play(w: Node, camera: Camera3D, killer: Dictionary, drag := Vector3.ZERO, others: Array = []) -> void:
	world = w
	cam = camera
	var n: Node3D = killer["node"]
	var kind: String = killer["kind"]
	report["kind"] = kind
	n = _mine(n, kind)
	var eye0 := cam.global_position
	var ground := _floor(eye0 - Vector3(0, 0.6, 0)).y
	var d := ((n.global_position - eye0) * Vector3(1, 0, 1)).normalized()
	if d.length() < 0.5:
		d = (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(-d.x, -d.z)
	var back := minf(_free(world, Vector3(eye0.x, ground + 0.4, eye0.z), -d, 1.2) - 0.35, 0.75)      # they fall away from it, never into a wall
	var lie := Vector3(eye0.x, ground + 0.34, eye0.z) - d * maxf(back, 0.0)
	var lamp := OmniLight3D.new()                                          # (the torch, rolling somewhere: a face has to be seen)
	lamp.light_color = Color(0.86, 0.9, 1.0)
	lamp.light_energy = 1.5
	lamp.omni_range = 4.5
	add_child(lamp)
	lamp.global_position = lie + Vector3(0, 0.9, 0) - d * 0.2
	# their own body, made now, far below, so that it lies by the time it is seen
	var me: Node3D = world._spawn_npc(load(world.PROTAG_PATH), load(world.PROTAG_FACE_PATH), world, Vector3(eye0.x, ground - 30.0, eye0.z), 0.0, "Protagonist")
	me.name = "DeathBody"
	still(me)
	me.set_process(true)
	var ma = world.animators.get("Protagonist")
	if ma:
		ma.set_downed("drag")
	VeilYells.player("fear", 1.0)
	Sfx.jumpscare(kind)
	# ---- down, and it is on them
	var q0 := cam.global_basis.get_rotation_quaternion()
	var from := n.global_transform
	var size := n.global_basis.get_scale()
	var right := d.cross(Vector3.UP).normalized()
	match kind:
		"skitter": VeilCreatureLook.skitter_anim(n, "attack", 0.0, 0.05)
		"crab": _clip(n, ["Attack_Grasp"])
		_: _clip(n, ["Attack_Bite", "Snap"], 1.25, 0.08)
	var reach: float = GAIT.grip(n.get_child(0).scale.x if n.get_child(0) is Node3D else 2.1) * size.x if kind == "hound" else 1.5
	var t := 0.0
	var bites := 0
	var kick := 0.0
	var hit := false
	while t < 2.6:
		t += await _tick()
		var fall := smoothstep(0.12, 0.6, t)
		var k := smoothstep(0.0, 1.0, minf(t / 0.3, 1.0))
		if not hit and t > 0.3:
			hit = true
			_snd({"skitter": "ss_impact", "crab": "cs_grab"}.get(kind, "hound_bite"), lie, 4.0)
		if t > 0.75 + bites * 0.62 and bites < 3:                            # it bites, and every bite goes through the view
			bites += 1
			kick = 1.0
			_snd({"skitter": "sk_fury", "crab": "cr_snap"}.get(kind, "hound_bite"), lie + d * 0.4, 4.0 - bites * 2.0)
			Sfx.play("hurt", lie, 2.0 - bites * 2.0, 0.95 - bites * 0.08)
			_red(0.5)
		kick = move_toward(kick, 0.0, get_process_delta_time() * 3.0)
		var pitch := lerpf(0.0, 0.62 if kind == "hound" else 0.86, fall)
		var want := Basis.from_euler(Vector3(pitch + sin(t * 8.0) * 0.02, yaw + sin(t * 6.1) * 0.04, 0.16 * fall + kick * 0.13 * (1 if bites % 2 == 0 else -1)))
		cam.global_basis = Basis(q0.slerp(want.get_rotation_quaternion(), k))
		cam.global_position = eye0.lerp(lie, fall * fall) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (0.006 + 0.03 * kick)
		if kind == "skitter":                                              # as in moments.gd (on_you): reared up over them, its mouth before the eyes
			var tip := Basis(right, lerpf(0.1, 1.0, fall))
			var pose := tip * Basis.from_euler(Vector3(-1.05, yaw, sin(t * 27.0) * 0.12))
			var o := cam.global_position + tip * (d * (0.44 - 0.16 * kick) + Vector3(0, -0.5, 0))
			n.global_transform = Transform3D(from.basis.orthonormalized().slerp(pose, k).scaled(size), from.origin.lerp(o, k))
			VeilCreatureLook.close_up(n, cam.global_position, k)
		else:                                                              # over their legs, its jaws at the chest
			var o := lie + d * (reach + 0.42 - 0.22 * kick)
			o.y = ground
			n.global_position = from.origin.lerp(o, k) + Vector3(0, sin(PI * k) * 0.45, 0)
			if kind == "hound":
				n.global_rotation.y = lerp_angle(from.basis.get_euler().y, atan2(-d.x, -d.z), k)
	report["bites"] = bites
	report["cam_over_floor"] = cam.global_position.y - ground
	# ---- the way they are dragged: `drag`, or wherever it is longest
	var way := drag
	var room := 0.0
	var lead := 0.0
	var foot := Vector3(lie.x, ground + 0.45, lie.z)
	var at := foot
	if way == Vector3.ZERO:
		# (it is dark in between: the eyes may open up to three metres further on, where there is room to be dragged)
		for r: float in [0.0, 1.5, 3.0]:
			if room > 7.0:
				break
			for j in (1 if r == 0.0 else 8):
				var s: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * j / 8.0) * r
				if r > 0.0 and _free(world, foot, s / r, r + 0.5) < r + 0.45:
					continue
				var c: Vector3 = foot + s
				if absf(_floor(c).y - ground) > 0.12:
					continue
				for i in 24:
					var e := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
					var side := e.cross(Vector3.UP) * 0.45
					if _free(world, c, side.normalized(), 0.5) < 0.46 or _free(world, c, -side.normalized(), 0.5) < 0.46:
						continue
					var m := minf(_free(world, c, e, 12.0), minf(_free(world, c + side, e, 12.0), _free(world, c - side, e, 12.0)))
					var b := minf(_behind(c, e), 2.2)                      # (the head may lie further back: what counts is the whole length)
					if m + b > room + 0.2:
						room = m + b
						lead = b
						way = e
						at = c
	else:
		way = (way * Vector3(1, 0, 1)).normalized()
		room = _free(world, foot, way, 16.0)
	report["room"] = room
	await world.hud.fade_to(1.0, 0.14)
	lamp.light_energy = 0.0
	if room < 4.3:
		me.visible = false
		n.visible = false
		return                                                             # no room to be dragged anywhere: the dark
	# ---- the eyes open once more
	var start := 2.3                                                       # (the ankles; the head is a body's length nearer)
	var dogs: Array = [n]
	for o in (others if kind == "hound" else []):
		dogs.append(_mine(o, kind))
	for h in dogs:
		h.global_transform = Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)).scaled(size), h.global_position)
		match kind:
			"skitter": VeilCreatureLook.skitter_anim(h, "crawl", 1.6)
			"crab": _clip(h, ["Crawl_Forward"], -2.0)
			_: _clip(h, ["Tug"])
	var gone := 0.0
	var span := clampf(room - 2.3 - (1.2 if kind == "hound" else 0.8), 0.5, 9.0)
	var seen := false
	t = 0.0
	var scrape := 0.0
	var low := Vector3(at.x, ground + 0.2, at.z) - way * lead
	cam.global_position = low
	await get_tree().create_timer(0.45, false).timeout
	world.hud.fade_to(0.0, 0.9)
	while t < 4.6:
		var dt: float = await _tick()
		t += dt
		if t > 0.5 and gone < span:
			gone += dt * (1.45 + 0.75 * sin(t * 5.0)) * minf(0.4 + t * 0.35, 1.7)      # in jerks
		var a := low + way * (start + maxf(gone, 0.0))
		a.y = ground
		me.global_position = _floor(a)
		if not me.visible:                                                 # (it was made below the ground, and a body hides itself where there is no floor)
			me.set("_placement_valid", true)
			me.show()
		report["body"] = me.is_visible_in_tree()
		if ma:                                                             # face down, the head towards the view
			var fw: Vector3 = ma.body_forward()
			me.global_rotation.y += fw.signed_angle_to(-way, Vector3.UP)
		if t > scrape and t > 0.5:
			scrape = t + 1.15
			_snd("te_ground", me.global_position, -6.0)
			_snd({"skitter": "sk_stalk", "crab": "cr_threat"}.get(kind, "hound_growl"), n.global_position + Vector3(0, 0.5, 0), 0.0)
		for i in dogs.size():
			var h: Node3D = dogs[i]
			var o := (-way).rotated(Vector3.UP, 0.0 if dogs.size() == 1 else (0.5 if i == 0 else -0.5))
			var hold := a + way.cross(Vector3.UP) * (0.0 if dogs.size() == 1 else 0.12 * (1 - 2 * i))
			h.global_position = _floor(hold - o * (reach if kind == "hound" else (0.75 if kind == "skitter" else 1.1)))
			h.global_rotation.y = atan2(o.x, o.z)
		cam.global_position = low + Vector3(0, sin(t * 1.1) * 0.008, 0)
		var look: Vector3 = me.global_position + Vector3(0, 0.35, 0) - low
		cam.global_basis = Basis.looking_at(look, Vector3.UP) * Basis(Vector3.BACK, 0.42 - 0.05 * t)      # the head lies on its side
		seen = seen or t > 1.5
		if t > 3.4 and world.hud.fade.color.a < 0.05:
			world.hud.fade_to(0.35, 1.0)                                      # going
	report["dragged_m"] = gone
	report["dragged"] = seen


func _red(k: float) -> void:
	var f: ColorRect = world.hud.hurt_flash
	if f == null:
		return
	var tw := f.create_tween()
	tw.tween_property(f, "color:a", k, 0.04)
	tw.tween_property(f, "color:a", 0.0, 0.5)
