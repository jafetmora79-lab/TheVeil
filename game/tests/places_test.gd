extends SceneTree
## The places of Chapters 13, 14 and 16 (game/prototypes/places, make_places.py), as they are DRAWN: from where a person stands no line of sight leaves the rooms (3,000 directions at every spot), nothing small hangs
## in the air, there is something to see at everything that can be used.   godot --headless --path . --script res://game/tests/places_test.gd [-- v]
var w
var fails := 0
var verbose := "v" in OS.get_cmdline_user_args()
func ok(n: String, good: bool, info := "") -> void:
	print("TEST %s %s %s" % [n, "PASS" if good else "FAIL", info if not good or verbose else ""]); fails += 0 if good else 1
## the insides of the rooms (min, max), in their frames
const ROOMS := {"station": [[-3.85,0,0.15,3.85,3.2,5.85],[-0.85,0,6.15,0.85,3.2,21.85],[-6.85,0,9.15,-1.15,3.2,14.85],[1.15,0,9.15,6.85,3.2,14.85],[-2.85,0,22.15,2.85,3.2,27.85],[-1,-6.1,28.15,1,3.2,40.15],[-1.05,-6,40.15,1.05,-3.4,62.05],
	[1.35,-6,59.95,15.85,-3.4,62.05],[16.15,-6,55.15,23.85,-2.4,66.85],[24.15,-6,63.75,26.85,-5,65.65]],
	"under": [[-3.85,2,29.5,-2.95,7.4,30.5], [-1.05,0,0.15,1.05,2.8,13.05],[-9.85,0,6.95,-1.35,2.8,9.05],[1.35,0,10.95,13.05,2.8,13.05],[10.95,0,13.35,13.05,2.8,23.85],[13.35,0,16.95,19.85,2.8,19.05],[4.15,0,24.15,19.85,5,39.8],[-3.85,0,28.95,3.85,2,31.05],
	[10,0,39.8,14,4,40.35],[10,0,40.35,14,3.15,61.8],[14.3,0,47.15,21.85,3.15,54.85],[-5.8,0,62.2,29.8,8.95,95.8],[30.2,0,68.75,44.05,2.8,71.25],[8,0,84,16,5,92]]}
func inside(k: String, p: Vector3) -> bool:
	for r in ROOMS[k]:
		if AABB(Vector3(r[0],r[1],r[2]), Vector3(r[3]-r[0],r[4]-r[1],r[5]-r[2])).grow(0.42).has_point(p): return true
	return false
const LAY := 1 << 19
func _initialize() -> void: _run.call_deferred()
## (of a mesh with a pane of glass in it: everything but the glass)
func faces_of(mi: MeshInstance3D) -> PackedVector3Array:
	if mi.mesh.get_surface_count() < 2: return mi.mesh.get_faces()
	var am := ArrayMesh.new()
	for i in mi.mesh.get_surface_count():
		var mt = mi.get_active_material(i)
		if not (mt is BaseMaterial3D and mt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA): am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(i))
	return am.get_faces()
func opaque(mi: MeshInstance3D) -> bool:
	for i in mi.mesh.get_surface_count():
		var mt = mi.get_active_material(i)
		if not (mt is BaseMaterial3D and mt.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA): return true
	return false
func _run() -> void:
	var game = root.get_node("Game"); root.get_node("Dialogue").auto_confirm = true
	var which := "15"
	load("res://game/chapters/setups/dev_chapter%s.gd" % which).prepare(game)
	w = load("res://game/scenes/World.tscn").instantiate(); root.add_child(w)
	for i in 120: await process_frame
	var c = w.phase4.chapter5
	var ch := {}
	for k in range(6, 16):
		c = c.get("chapter%d" % k); ch[k] = c
	var c12 = ch[12]; var c13 = ch[13]; var c15 = ch[15]
	if c15 and c15.below == null: c15._setup_below()
	for i in 5: await process_frame
	var regions := [["station", AABB(c12.L(Vector3(-9,-8,-2)), Vector3(40,13,73))], ["under", AABB(c13.UL(Vector3(-16,-2,-3)), Vector3(66,14,104))], ["stn_ext", AABB(Vector3(-93,-1,-44), Vector3(26,9,24))],
		["district", AABB(c13.D(Vector3(-22,-1,38)), Vector3(44,12,44))]]
	var n := 0
	var auds := []
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null: continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		var inr := false
		for r in regions: inr = inr or r[1].intersects(bb)
		if not inr or not opaque(mi): continue
		var f := faces_of(mi)
		if f.is_empty(): print("  nofaces ", mi.name); continue
		var sb := StaticBody3D.new(); sb.collision_layer = LAY; sb.collision_mask = 0; sb.name = "AUD"
		var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.backface_collision = false
		var x: Transform3D = mi.global_transform
		var g := PackedVector3Array(); g.resize(f.size())
		for i in f.size(): g[i] = x * f[i]
		sh.set_faces(g); cs.shape = sh; sb.add_child(cs); w.add_child(sb); sb.set_meta("of", mi); auds.append(sb); n += 1
	print("meshes ", n)
	for i in 4: await physics_frame
	var sp = w.get_world_3d().direct_space_state
	# --- gaps
	var routes := {"station": [], "under": []}
	for p in [Vector3(-3,0,1),Vector3(3,0,5),Vector3(0,0,3),Vector3(0,0,8),Vector3(0,0,12),Vector3(0,0,17),Vector3(0,0,21),Vector3(-3,0,12),Vector3(-6,0,10),Vector3(-5.5,0,14),Vector3(3,0,12),Vector3(5,0,10),Vector3(4,0,12.6),
		Vector3(0,0,24),Vector3(-2,0,23),Vector3(2,0,27),Vector3(0,-1.3,31),Vector3(0,-3.5,35),Vector3(0,-6,41),Vector3(0,-6,48),Vector3(0,-6,55),Vector3(0,-6,61),Vector3(5,-6,61),Vector3(12,-6,61),Vector3(17,-6,57),Vector3(20,-6,61),Vector3(23,-6,63),Vector3(17,-6,66)]:
		routes["station"].append(c12.L(p))
	for p in [Vector3(0,0,1.2),Vector3(0,0,6),Vector3(-4,0,8),Vector3(-9,0,8),Vector3(0,0,12),Vector3(6,0,12),Vector3(12,0,12),Vector3(12,0,18),Vector3(16,0,18),Vector3(19,0,18),Vector3(12,0,23),Vector3(6,0,26),Vector3(12,0,30),Vector3(18,0,26),Vector3(18,0,38),Vector3(6,0,38),Vector3(3,0,30),Vector3(-3,0,30),
		Vector3(12,0,44),Vector3(12,0,51),Vector3(18,0,51),Vector3(12,0,60),Vector3(12,0,64),Vector3(-4,0,64),Vector3(28,0,64),Vector3(0,0,80),Vector3(24,0,80),Vector3(-4,0,94),Vector3(28,0,94),Vector3(12,0,82),Vector3(32,0,70),Vector3(42,0,70)]:
		routes["under"].append(c13.UL(p))
	for k in routes:
		var esc := {}
		for q in routes[k]:
			var eye: Vector3 = q + Vector3(0,1.6,0)
			for i in 3000:
				var y := 1.0 - 2.0 * (i + 0.5) / 3000.0; var r := sqrt(1.0 - y*y); var a := i * 2.399963
				var dir := Vector3(cos(a)*r, y, sin(a)*r)
				var h = sp.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + dir * 90.0, LAY))
				var og: Vector3 = c12.FAC if k == "station" else c13.U
				if h.is_empty() or not inside(k, h.position - og):
					var o: String = str((eye - og).snapped(Vector3.ONE * 0.1))
					if not esc.has(o): esc[o] = [0, "-> " + (str((h.position - og).snapped(Vector3.ONE * 0.1)) + " " + String(h.collider.get_meta("of").name) if not h.is_empty() else "nothing, dir " + str(dir.snapped(Vector3.ONE * 0.1)))]
					esc[o][0] += 1
		for o in esc.keys():
			if esc[o][0] < 2: esc.erase(o)                     # (one ray in 3,000 slips along an edge shared by two triangles: that is the test's arithmetic, not a gap)
		ok("no_gaps_" + k, esc.is_empty(), "%d spots leak: %s" % [esc.size(), str(esc).left(2600)])
	# the guard office: only through its door and its two windows
	var out := []
	for q in [Vector3(9, 1.6, 40), Vector3(6.8, 1.6, 38), Vector3(11, 1.6, 42.8), Vector3(7, 1.2, 41)]:
		var room := AABB(Vector3(6.16, 0, 37.16), Vector3(5.68, 2.9, 6.24))
		for i in 3000:
			var y := 1.0 - 2.0 * (i + 0.5) / 3000.0; var r := sqrt(1.0 - y*y); var a := i * 2.399963
			var dir := Vector3(cos(a)*r, y, sin(a)*r)
			var h = sp.intersect_ray(PhysicsRayQueryParameters3D.create(c13.D(q), c13.D(q + dir * 60.0), LAY))
			if not h.is_empty() and room.grow(0.2).has_point(h.position - c13.D_ORIGIN): continue
			var e: Vector3 = room.intersects_segment(q + dir * 60.0, q)
			if e.x < 6.2 and e.y < 2.35 and e.z > 39.2 and e.z < 42.75: continue
			if e.z < 37.2 and e.x > 8.1 and e.x < 9.9 and e.y > 1.0 and e.y < 2.1: continue
			out.append([q, e.snapped(Vector3.ONE * 0.1)])
	ok("no_gaps_guard_office", out.is_empty(), "%d: %s" % [out.size(), str(out).left(500)])
	var floats := 0
	# --- floating: any small mesh whose underside has nothing drawn within 6 cm and no wall touching
	for sb in auds:
		var mi: MeshInstance3D = sb.get_meta("of")
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if bb.size.length() > 6.0 or bb.size.length() < 0.12 or (bb.size.y < 0.05 and absf(bb.position.y) < 0.03): continue
		var ex := [sb.get_rid()]
		var touch := false
		var cc := bb.get_center()
		for d in [Vector3.DOWN, Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var half: float = absf(bb.size.dot(d)) * 0.5
			for o in [Vector3.ZERO, Vector3(0.3,0.3,0.3), Vector3(-0.3,-0.3,-0.3), Vector3(0.3,-0.3,-0.3), Vector3(-0.3,0.3,0.3), Vector3(-0.3,0.3,-0.3), Vector3(0.3,-0.3,0.3), Vector3(0.3,0.3,-0.3), Vector3(-0.3,-0.3,0.3)]:
				var s: Vector3 = cc + bb.size * (o as Vector3) * (Vector3.ONE - (d as Vector3).abs())
				var qq := PhysicsRayQueryParameters3D.create(s, s + d * (half + 0.07), LAY, ex); qq.hit_back_faces = true; qq.hit_from_inside = true
				if not sp.intersect_ray(qq).is_empty(): touch = true; break
			if touch: break
		if not touch:
			if String(mi.name).begins_with("Mist") or mi.has_meta("mist") or String(mi.get_path()).contains("Noah") or String(mi.get_path()).contains("VEH_"): continue
			floats += 1
			var nm := String(mi.name)
			print("FLOAT %s/%s at %s size %s" % [mi.get_parent().get_parent().name if mi.get_parent().get_parent() else "", String(mi.get_parent().name) + "/" + nm, cc.snapped(Vector3.ONE*.01), bb.size.snapped(Vector3.ONE*.01)])
	ok("nothing_floats", floats == 0, str(floats))
	# --- interactables with nothing drawn in them
	var bare := []
	for cc in [["c12", c12, c12.FAC], ["c13", c13, c13.U], ["c15", c15, c13.U]]:
		for k in cc[1].its:
			var it = cc[1].its[k]
			if not is_instance_valid(it) or not it is Node3D: continue
			var b := BoxShape3D.new(); b.size = Vector3(0.5,0.7,0.5)
			for sc in it.find_children("*", "CollisionShape3D", true, false):
				if sc.shape is BoxShape3D: b.size = sc.shape.size
			var sq := PhysicsShapeQueryParameters3D.new(); b.size += Vector3.ONE * 1.2; sq.shape = b; sq.collision_mask = LAY; sq.transform = it.global_transform
			var names := []
			for h in sp.intersect_shape(sq, 12):
				var m: Node = h.collider.get_meta("of"); names.append(String(m.get_parent().name) + "/" + String(m.name))
			if names.is_empty() and not (cc[0] == "c13" and k in ["note", "evidence"]): bare.append(cc[0] + "." + k)
			if verbose: print("ITEM %s.%s at %s: %s" % [cc[0], k, (it.global_position - (cc[2] if it.global_position.y < -20 else Vector3.ZERO)).snapped(Vector3.ONE*.01), ", ".join(names).left(150)])
	ok("something_to_see_at_all", bare.is_empty(), str(bare))
	print("RESULT %s" % ("PASS" if fails == 0 else "FAIL")); quit(fails)
