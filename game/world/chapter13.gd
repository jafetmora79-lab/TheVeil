extends Node
class_name VeilChapter13
## THE VEIL - displayed CHAPTER 14 "Into the Veil" (internal ids keep the file numbering: chapter13.gd, flags ch13_*,
## chapter_13_complete). Starts at the mill-worker house after "The Truth Beneath Greyhaven" (flag
## chapter_12_complete), created by chapter12.gd. State: story flags + Game.world_state["ch13"].
##
## The recovered map, the road that is not on modern maps (only speakers who are alive and present) -> preparation and
## a companion (whoever is alive and fit; Eddie first) -> the road west into thicker fog: a broken street sign, and
## later the same sign again -> the abandoned district (built from existing houses, cars, barricades and walls):
## dense mist zones (Mist Exposure: muffled sound, a soft distortion, a heartbeat, misleading sounds; it falls in
## clear air and indoors; it never takes control or health away) -> a Skitter crosses a roof and drops out of sight;
## a second one comes out from behind a car and patrols the street (sneak past; a lunge hurts, it never kills) ->
## the checkpoint gate: the office, the note, the crank, the manual release -> the courtyard: the Shellcrawler comes
## out from behind the collapsed shed (first person), lunges; run round the debris to the maintenance passage, too
## narrow for it -> the passage of echoes (a voice that is not who it sounds like; landmarks mark the way) -> the
## ancient entrance: the winch, the beam, the doorway opens; the mist moves; a vast shape in the dark -> the
## collapse: help the companion (more exposure, a lost supply) or secure the evidence (the companion is hurt, trust
## falls) -> out by the storm drain, through the district in thick fog, back to the mill house -> late that night,
## the window, the mist rolling in -> "CHAPTER 14 COMPLETE", NEXT: CHAPTER 15 - THE LAST SHELTER (not started).

const STATE := "ch13"
const CHAPTER := 14
const A := "res://THE_VEIL_ASSETS_V2/"
const SKITTER_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const CRAB_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Shellcrawler.tscn"
# ---- the district: district-local frame (x across, z away from the road), origin where the old road enters it
const D_ORIGIN := Vector3(-125.0, 0.0, 30.0)
const D_YAW := 0.0
const ROAD := [Vector3(-97.0, 0.2, 2.0), Vector3(-104.0, 0.2, 2.0), Vector3(-114.0, 0.2, 18.0), Vector3(-121.0, 0.2, 31.0)]   # past the town's dead-end sign
const SIGN_1 := Vector3(-101.5, 0.0, 6.0)               # world: by the main road
const SIGN_2 := Vector3(-2.6, 0.0, 6.0)                 # district-local: the same sign again
const HOUSES := [["RES_House_Abandoned", Vector3(-6.8, 0.0, 12.0), -PI * 0.5], ["RES_House_Cottage_B", Vector3(6.8, 0.0, 14.0), PI * 0.5],
	["RES_House_Bungalow", Vector3(-6.8, 0.0, 28.0), -PI * 0.5], ["RES_House_MillWorker_B", Vector3(6.8, 0.0, 31.0), PI * 0.5]]   # backs to the fences
const CARS := [["VEH_Sedan_Damaged", Vector3(-5.0, 0.0, 8.0), 0.3], ["VEH_Pickup_Abandoned", Vector3(-4.5, 0.0, 30.5), -0.2],
	["VEH_Sedan_Damaged", Vector3(-7.2, 0.0, 58.2), 0.12], ["VEH_PoliceCruiser_Abandoned", Vector3(-6.6, 0.0, 65.4), -0.15], ["VEH_Sedan_Dusty", Vector3(-3.6, 0.0, 71.2), 0.3]]
const MIST_ZONES := [[Vector3(-3.5, 0.0, 13.0), 4.5], [Vector3(5.0, 0.0, 26.0), 4.5]]
const CLEAR_ZONES := [[Vector3(0.0, 0.0, 2.0), 4.0], [Vector3(9.0, 0.0, 40.0), 3.5]]     # the old road's lamp; the checkpoint office
const ROOF_RUN := [Vector3(13.5, 7.6, 9.5), Vector3(13.5, 7.6, 18.5), Vector3(18.0, 3.0, 19.0)]
const SKITTER_PATROL := [Vector3(-1.5, 0.0, 34.0), Vector3(-1.5, 0.0, 22.0), Vector3(2.5, 0.0, 19.0), Vector3(-1.5, 0.0, 22.0)]
const WALL_Z := 44.0
const OFFICE := [Vector3(9.0, 0.0, 40.0), Vector3(6.0, 3.0, 6.0)]                     # centre (floor), size
const CRANK_AT := Vector3(10.9, 0.0, 41.6)
const RELEASE_AT := Vector3(3.2, 1.2, 43.5)
const NOTE_AT := Vector3(7.15, 1.08, 42.2)
const CRAB_HIDE := Vector3(11.8, 0.0, 73.4)            # behind the collapsed shed: it cannot see the gate, nor anybody at the gate it
const CRAB_WAY := [Vector3(15.6, 0.0, 71.6), Vector3(14.8, 0.0, 63.5), Vector3(8.0, 0.0, 57.0), Vector3(1.3, 0.0, 55.0)]        # round the far end of the shed: all the way the rubble is between it and the first cover
const CRAB_LANE := [Vector3(0.5, 0.0, 53.5), Vector3(0.6, 0.0, 69.5)]
## the way through the yard, bent low, wreck to wreck (cover_run.gd): where the player kneels
const COVERS := [Vector3(-4.8, 0.0, 52.0), Vector3(-9.5, 0.0, 58.0), Vector3(-9.4, 0.0, 65.3), Vector3(-5.6, 0.0, 71.2)]
const COVER_VIA := [Vector3(-4.8, 0.0, 50.3), Vector3(-9.5, 0.0, 55.0), Vector3(-9.4, 0.0, 61.5), Vector3(-9.4, 0.0, 69.0), Vector3(-5.2, 0.0, 74.6)]        # round the wrecks: a point on the way to each, and to the door (chapter13_test checks that nothing solid is in it)
const COVER_SHIFT := Vector3(-0.25, 0.0, -1.15)         # where the companion kneels, from the player's place
const COVER_END := Vector3(-0.5, 0.0, 74.8)
const SHED := Vector3(9.5, 0.0, 69.0)
const PASSAGE := Vector3(0.0, 1.2, 75.6)
const DRAIN := Vector3(-8.0, 0.0, 47.5)
# ---- the passage and the ancient entrance: underground-local frame (deep below the district)
const U := Vector3(-125.0, -45.0, 120.0)
const U_ENTRY := Vector3(0.0, 0.1, 1.2)
const U_VOICE := Vector3(-9.0, 1.5, 8.0)               # the dead end the voice comes from
const WINCH := Vector3(19.4, 0.0, 33.0)
const BEAM := Vector3(13.6, 0.0, 38.4)
const DOORWAY := Vector3(12.0, 2.0, 40.0)
const PLAQUE := Vector3(4.4, 1.5, 34.0)
const EVIDENCE := Vector3(17.0, 0.05, 38.8)
const FARMER := Vector3(6.2, 0.0, 13.01)              # against the wall of the second gallery: how far the farmer of Noah's journal got
const CRAWL := Vector3(4.0, 0.0, 30.0)                  # the damaged passage out (west wall)
const LADDER := Vector3(-3.82, 0.0, 30.0)               # the red rungs at the end of it, up the shaft (note #159)
const PINNED := Vector3(6.6, 0.0, 30.2)                # where the timber comes down on the companion: in the open, in front of the broken wall
const COLLAPSE := Vector3(12.0, 1.6, 25.2)
const VOID_SHAPE := Vector3(12.0, 4.0, 62.0)
# ---- the mill-worker house (house-local): the window for the last scene
const NIGHT_PLAYER := Vector3(-0.85, 0.7, 4.75)
const NIGHT_BESIDE := Vector3(0.45, 0.61, 4.65)
const NIGHT_REST := {"Eddie": Vector3(-1.5, 0.61, 7.3), "Ruth": Vector3(0.05, 0.61, 7.4), "Sarah": Vector3(1.6, 0.61, 7.3), "Marcus": Vector3(2.1, 0.61, 6.2), "Noah": Vector3(2.2, 0.61, 5.2)}
const NIGHT_LIGHT := Vector3(-60.0, 4.0, -40.0)

var world: Node
var c12: Node
var c10: Node
var c9: Node
var c8: Node
var p4: Node
var player: Node3D
var hud: Node
var dist: Node3D
var under: Node3D
var its := {}
var skitters: Array = []            # {"node", "mode", "i", "t", "cd"}
var crab: CharacterBody3D
var crab_anim: AnimationPlayer
var void_shape: MeshInstance3D
var gate: Node3D
var gate_model: Node3D
var hut_door: Node3D
var collapse_block: Node3D
var doorway_slab: Node3D
var beam: Node3D
var yard: Node3D                                   ## what is seen of the guard office and the yard, of the galleries, and the two winches (place_kit.gd)
var galleries: Node3D
var gate_winch: Node3D
var slab_hoist: Node3D
var joist: Node3D
var veil_shell: Array = []
var night_light: OmniLight3D
var report := {"skitter_hits": 0, "crab_hits": 0, "exposure_max": 0.0, "crab_runs": 0, "mist_runs": 0, "ending_runs": 0, "decision_runs": 0,
	"crab_max_step": 0.0, "sign_seen": false}
var _busy := {}
var _tick := 0.0
var _route_i := 0
var _streams := {}
var _fog0 := -1.0
var _overlay: ColorRect
var _heart: AudioStreamPlayer
var _lp_idx := -1
var _false_t := 9.0
var _crab_prev := Vector3.ZERO
var _crab_burst := 0.0
var _crab_burst_dir := Vector3.ZERO
var _crab_cd := 0.0
var _crab_next_burst := 2.5


func begin(w: Node, chapter12: Node, restoring: bool) -> void:
	world = w
	c12 = chapter12
	c10 = c12.c10
	c9 = c12.c9
	c8 = c12.c8
	p4 = c12.p4
	player = w.player
	hud = w.hud
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"roster": group(), "companion": "", "expedition": "story", "exposure": 0.0, "choice": "", "clues": {}}
	_streams["heart"] = Sfx._make(1.0, func(t, i): return (sin(TAU * 48.0 * t) * exp(-t * 18.0) + sin(TAU * 44.0 * maxf(t - 0.28, 0.0)) * exp(-maxf(t - 0.28, 0.0) * 18.0) * 0.8 * (1.0 if t > 0.28 else 0.0)) * 0.9, true)
	_streams["voice"] = Sfx._make(2.2, func(t, i): return sin(TAU * (190.0 + 30.0 * sin(t * 5.0)) * t) * 0.18 * sin(PI * t / 2.2) * (0.6 + 0.4 * sin(TAU * 7.0 * t)) + Sfx._noise(i) * 0.04)
	_streams["claw"] = Sfx.bank("ve_impact")
	_streams["scrape"] = Sfx.bank("wk_scrape")
	_streams["deep"] = c12._streams["below"]
	_streams["clank"] = c12._streams["clank"]
	_streams["skitter"] = c12._streams["scratch"]
	_build_district()
	_build_under()
	_build_exposure_fx()
	var it: Interactable = p4.its.get("npc_Eddie")
	if it:
		it.used.connect(_talk)
		its["npc_Eddie"] = it
	var fresh := not Game.has_flag("ch13_started")
	if fresh:
		Game.set_flag("ch13_started")
		_opening.call_deferred()
	else:
		_apply()
		if Game.has_flag("chapter_13_complete"):
			_start_chapter14.call_deferred(true)
	Game.refresh_objective()


func st() -> Dictionary:
	return Game.world_state[STATE]


func D(p: Vector3) -> Vector3:
	return D_ORIGIN + Basis(Vector3.UP, D_YAW) * p


func UL(p: Vector3) -> Vector3:
	return U + p


func alive() -> bool:
	return c10.alive()


func group() -> Array:
	return c10.group()


func _node(k: String) -> Node3D:
	return c10._node(k)


## Who can come: alive, here, not seriously hurt (survivor health); Eddie first.
func companion_options() -> Array:
	var out := []
	for k in ["Eddie", "Sarah", "Ruth", "Marcus"]:
		if k in group() and not (world.survivors and world.survivors.health(k) == "serious"):
			out.append(k)
	return out


func companion() -> String:
	var k := String(st().get("companion", ""))
	if k in group():
		return k
	var o := companion_options()
	return o[0] if not o.is_empty() else "Eddie"


func _comp() -> Node3D:
	return _node(companion())


## A line for the companion: their own variant if the dialogue has one, else the shared one (spoken by Eddie's
## lines only when Eddie is the one there).
func _cid(base: String) -> String:
	var k := companion()
	return base + "_" + k if Dialogue.data.has(base + "_" + k) else base


# ------------------------------------------------------------------ building
func _box(parent: Node3D, n: String, at: Vector3, size: Vector3, mat: String, collide := true, basis := Basis()) -> StaticBody3D:
	return c12._box(parent, n, at, size, mat, collide, basis)


## District-local box (yaw of the district applied).
func _dbox(n: String, p: Vector3, size: Vector3, mat: String, collide := true) -> StaticBody3D:
	return _box(dist, n, D(p), size, mat, collide, Basis(Vector3.UP, D_YAW))


const PROPS := "res://game/prototypes/story_props/"


## The box stays as the collision; its own drawing is hidden (the real model is drawn over it).
func _hide(b: StaticBody3D) -> StaticBody3D:
	for c in b.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
	return b


## A model on a spot of the district (district-local position, yaw about Y, optional scale).
func _mdl(file: String, n: String, at: Vector3, yaw := 0.0, sc := Vector3.ONE) -> Node3D:
	var ps := load(PROPS + file) as PackedScene
	if ps == null:
		return null
	var o := ps.instantiate() as Node3D
	o.name = n
	dist.add_child(o)
	o.global_transform = Transform3D(Basis(Vector3.UP, D_YAW + yaw).scaled(sc), D(at))
	return o


## A wall picture: a flat quad with a poster / notice board on it and a dark backing (yaw turns it to face a direction: 0 = +Z).
func _poster(tex: String, at: Vector3, yaw: float, size: Vector2) -> void:
	var path := PROPS + "tex/" + tex
	if not ResourceLoader.exists(path):
		return
	var basis := Basis(Vector3.UP, D_YAW + yaw)
	var bk := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = size + Vector2(0.06, 0.06)
	bk.mesh = bq
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.05, 0.045, 0.04)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bk.material_override = bm
	bk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dist.add_child(bk)
	dist.add_child(mi)
	bk.global_transform = Transform3D(basis, D(at) - basis * Vector3(0, 0, 0.005))
	mi.global_transform = Transform3D(basis, D(at))


## 4 m modules laid end to end along a line (a wall or a fence); `sy` stretches them to the wall's height, `sz` to its thickness.
func _tile(file: String, a: Vector3, b: Vector3, yaw: float, n: String, sy := 1.0, sz := 1.0) -> void:
	var len := a.distance_to(b)
	var count := maxi(int(ceil(len / 4.0)), 1)
	var step := (b - a) / float(count)
	for i in count:
		_mdl(file, "%s%d" % [n, i], a + step * (float(i) + 0.5), yaw, Vector3(step.length() / 4.0, sy, sz))


func _ubox(n: String, p: Vector3, size: Vector3, mat: String, collide := true) -> StaticBody3D:
	return _box(under, n, UL(p), size, mat, collide)


func _prop(path: String, n: String, at: Vector3, yaw: float, scale := 1.0) -> Node3D:
	return c12._prop(path, n, at, yaw, scale)


## A prop with a box collider around its visible bounds (houses and cars placed here have no collision of their own).
func _solid(path: String, n: String, at: Vector3, yaw: float) -> Node3D:
	var o: Node3D = _prop(path, n, at, yaw)
	if o == null:
		return null
	var ab := AABB()
	var first := true
	var inv := o.global_transform.affine_inverse()
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (inv * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		ab = bb if first else ab.merge(bb)
		first = false
	if not first and ab.size.length() > 0.1:
		var b := StaticBody3D.new()
		b.name = "Solid"
		o.add_child(b)
		b.position = ab.get_center()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = ab.size * Vector3(0.94, 1.0, 0.94)
		cs.shape = sh
		b.add_child(cs)
	return o


func _spot(n: String, at: Vector3, size: Vector3, cb: Callable) -> Interactable:
	return c10._spot(n, at, size, cb)


func _set_prompt(k: String, t: String) -> void:
	var it: Interactable = its.get(k)
	if it:
		it.prompt_text = t
		it.collision_layer = 8 if t != "" else 0


static var _soft_tex: GradientTexture2D


func _soft_mist() -> Texture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(0.5, 0.5)
		_soft_tex.fill_to = Vector2(1.0, 0.5)
		_soft_tex.width = 128
		_soft_tex.height = 128
	return _soft_tex


func _mist_quad(parent: Node3D, at: Vector3, size: Vector2, alpha: float, vertical := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = size
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft_mist()                          # (a round soft fade: the square plane edges showed as hard-edged glitchy "blocks" of fog: review notes #74 / #77)
	m.albedo_color = Color(0.82, 0.84, 0.86, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if vertical:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		q.orientation = PlaneMesh.FACE_Z
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	return mi


func _build_district() -> void:
	dist = Node3D.new()
	dist.name = "C13_District"
	world.add_child(dist)
	# the road in: the broken sign (seen again later, inside the district)
	for at in [SIGN_1, D(SIGN_2)]:
		_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_FallenStreetSign.tscn", "C13_Sign", at, 0.35)
	its["sign2"] = _spot("C13_Sign2", D(SIGN_2) + Vector3(0, 1.0, 0), Vector3(4.0, 2.0, 4.0), func(_b): pass)
	_set_prompt("sign2", "")
	# boundary walls (the district was closed off long ago), the checkpoint wall with its gate, the back wall
	for side in [-1.0, 1.0]:
		_hide(_dbox("Fence", Vector3(side * 19.5, 1.6, 40.0), Vector3(0.4, 3.2, 72.0), "grime"))
		_tile("DST_FenceSection_4m.glb", Vector3(side * 19.5, 0.0, 4.0), Vector3(side * 19.5, 0.0, 76.0), -PI * 0.5 * side, "Fence" + ("L" if side < 0 else "R"))
	_hide(_dbox("Wall", Vector3(-11.0, 1.75, WALL_Z), Vector3(17.0, 3.5, 0.5), "concrete"))
	_hide(_dbox("Wall", Vector3(11.0, 1.75, WALL_Z), Vector3(17.0, 3.5, 0.5), "concrete"))
	_tile("DST_ConcreteWall_4m.glb", Vector3(-19.5, 0.0, WALL_Z), Vector3(-2.5, 0.0, WALL_Z), PI, "CheckWallL", 1.09, 1.25)
	_tile("DST_ConcreteWall_4m_Broken.glb", Vector3(2.5, 0.0, WALL_Z), Vector3(19.5, 0.0, WALL_Z), PI, "CheckWallR", 1.09, 1.25)
	# the checkpoint gate: a double steel gate on hinges (the leaves swing open on the crank; the box keeps the opening shut until then)
	gate = _hide(_dbox("Gate", Vector3(0.0, 1.6, WALL_Z), Vector3(5.0, 3.2, 0.3), "steel"))
	gate_model = _mdl("DST_SteelGate.glb", "GateModel", Vector3(0.0, 0.0, WALL_Z), PI)
	for lock in ["Chain", "Padlock"]:                          # the winch holds this gate: its chain and lock hung on neither leaf, and stayed in the air when they swung open
		var ln := gate_model.find_child(lock, true, false) if gate_model else null
		if ln:
			ln.free()
	_hide(_dbox("BackWall", Vector3(-10.5, 2.0, 76.0), Vector3(18.0, 4.0, 0.5), "concrete"))
	_hide(_dbox("BackWall", Vector3(10.5, 2.0, 76.0), Vector3(18.0, 4.0, 0.5), "concrete"))
	_tile("DST_ConcreteWall_4m.glb", Vector3(-19.5, 0.0, 76.0), Vector3(-1.9, 0.0, 76.0), PI, "BackWallL", 1.25, 1.25)
	_tile("DST_ConcreteWall_4m_Broken.glb", Vector3(1.9, 0.0, 76.0), Vector3(19.5, 0.0, 76.0), PI, "BackWallR", 1.25, 1.25)
	# the passage hut: a concrete bunker head over the maintenance stair, its heavy steel door on hinges (the boxes are its collision)
	for hb in [["PassageHut", Vector3(0.0, 3.0, 76.0), Vector3(3.0, 2.0, 0.5), "concrete"], ["PassageSide", Vector3(-1.45, 1.0, 77.2), Vector3(0.3, 2.0, 2.4), "concrete"],
			["PassageSide", Vector3(1.45, 1.0, 77.2), Vector3(0.3, 2.0, 2.4), "concrete"], ["PassageBack", Vector3(0.0, 1.0, 78.4), Vector3(2.6, 2.0, 0.3), "grime"],
			["PassageRoof", Vector3(0.0, 2.1, 77.2), Vector3(3.2, 0.2, 2.6), "concrete"]]:
		_hide(_dbox(hb[0], hb[1], hb[2], hb[3]))
	var hut := _mdl("DST_PassageHut.glb", "PassageHutModel", Vector3(0.0, 0.0, 75.72), PI)
	if hut:
		var hd := hut.find_child("Door", true, false) as Node3D
		if hd:
			hd.rotation.y = deg_to_rad(-75.0)                 # ajar: the way down
			hut_door = hd
	# the back wall carries on over the hut (the hut is lower than the wall: no gap of sky above it)
	_mdl("DST_ConcreteWall_4m.glb", "OverHut", Vector3(0.0, 2.72, 76.0), PI, Vector3(3.9 / 4.0, 1.28 / 3.2, 1.25))
	# the street: houses left in a hurry, cars, barricades, warning signs
	for h in HOUSES:
		_solid("03_Residential/House_Variants/%s.tscn" % h[0], "C13_" + String(h[0]), D(h[1]), D_YAW + float(h[2]))
	for c in CARS:
		_solid("05_Vehicles/Abandoned_Variants/%s.glb" % c[0], "C13_" + String(c[0]), D(c[1]), D_YAW + float(c[2]))
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_EmptyBarricade.tscn", "C13_Barricade", D(Vector3(14.5, 0.0, 35.0)), D_YAW + 0.2)
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_PersonalBelongings.tscn", "C13_Belongings", D(Vector3(-8.5, 0.0, 15.0)), 0.7)
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_RoadCones_Abandoned.tscn", "C13_Cones", D(Vector3(-1.5, 0.0, 41.0)), 0.0)
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_ScatteredPapers.glb", "C13_Papers", D(Vector3(2.0, 0.0, 24.0)), 1.1)
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_DamagedStreetlight.tscn", "C13_Lamp", D(Vector3(-1.8, 0.0, 2.0)), 0.0)
	var lamp: OmniLight3D = c12._light(D(Vector3(-1.0, 4.2, 2.0)), 0.9, 10.0, Color(1.0, 0.8, 0.55))
	lamp.name = "C13_ClearLamp"
	for sg in [["DST_Sign_Restricted.glb", Vector3(-4.6, 0.0, WALL_Z - 1.4), PI], ["DST_Sign_Order.glb", Vector3(-7.6, 0.0, WALL_Z - 1.4), PI],
			["DST_Sign_Danger.glb", Vector3(-12.0, 0.0, 4.0), PI]]:
		_mdl(sg[0], "Sign", sg[1], sg[2])
	# the checkpoint office (south of the wall): a concrete room, its door on the street side
	var o: Vector3 = OFFICE[0]
	# (these boxes are what is run into; what is seen, inside and out, is game/prototypes/places/district.glb)
	for ob in [[Vector3(0, 3.1, 0.3), Vector3(6.2, 0.2, 6.8)], [Vector3(3.0, 1.5, 0.375), Vector3(0.25, 3.0, 6.75)], [Vector3(0, 1.5, -3.0), Vector3(6.25, 3.0, 0.25)],
			[Vector3(-3.0, 1.5, -1.9), Vector3(0.25, 3.0, 2.2)], [Vector3(-3.0, 1.5, 2.275), Vector3(0.25, 3.0, 2.95)]]:
		VeilPlaces.undraw(_dbox("Office", o + ob[0], ob[1], "concrete"))
	yard = VeilPlaces.put(dist, "district", Transform3D(Basis(Vector3.UP, D_YAW), D_ORIGIN))
	# inside: a pin board and the rota on the walls, papers on the desk and the floor
	_poster("art_pinboard.png", o + Vector3(2.83, 1.7, -0.5), -PI * 0.5, Vector2(1.0, 0.75))
	_poster("art_schedule.png", o + Vector3(2.83, 1.7, -1.6), -PI * 0.5, Vector2(0.7, 0.93))
	_poster("art_safety.png", o + Vector3(-1.4, 1.7, -2.83), 0.0, Vector2(0.7, 0.93))
	_mdl("PRP_Paper_Pile_B.glb", "C13_PaperB", Vector3(9.4, 0.008, 41.0), 1.9)
	_mdl("PRP_Paper_Sheet_A.glb", "C13_PaperC", Vector3(9.8, 0.008, 39.0), 0.8)
	_prop("04_Commercial/Shared_Props/COM_ReceptionDesk.glb", "C13_Desk", D(Vector3(7.45, 0.0, 42.3)), D_YAW + PI)
	# the gate's own winch, against the wall beside it: its crank is gone (the socket is empty)
	gate_winch = VeilPlaces.put(dist, "gate_winch", Transform3D(Basis(Vector3.UP, D_YAW + PI), D(Vector3(RELEASE_AT.x, 0.0, 43.25))), true)
	VeilPlaces.light(gate_winch, "lamp_em", true)
	VeilPlaces.show_part(gate_winch, "Crank", false)
	c12._light(D(Vector3(RELEASE_AT.x, 2.1, 42.4)), 0.7, 5.0, Color(1.0, 0.45, 0.3))
	c12._light(D(Vector3(5.2, 2.2, 41.2)), 0.6, 6.0, Color(1.0, 0.85, 0.6))
	c12._light(D(Vector3(1.0, 1.9, 77.0)), 0.5, 4.0, Color(1.0, 0.85, 0.6))
	c12._light(D(o + Vector3(0, 2.6, 0)), 0.5, 6.0, Color(0.9, 0.85, 0.7))
	its["note"] = _spot("C13_Note", D(NOTE_AT), Vector3(0.8, 0.6, 0.8), _read_note)
	its["crank"] = _spot("C13_Crank", D(CRANK_AT + Vector3(0.2, 1.0, 0)), Vector3(0.7, 2.0, 0.9), _take_crank)
	its["release"] = _spot("C13_ReleaseUse", D(RELEASE_AT + Vector3(0, 0, -0.75)), Vector3(1.2, 1.6, 0.6), _use_release)
	# the courtyard: a collapsed shed (the Shellcrawler waits behind it: CRAB_HIDE), debris, a storm drain
	VeilPlaces.undraw(_dbox("Shed", SHED + Vector3(0, 1.3, 0), Vector3(5.0, 2.6, 3.0), "grime"))
	VeilPlaces.undraw(_dbox("Debris", Vector3(3.5, 0.6, 61.5), Vector3(3.0, 1.2, 1.6), "concrete"))
	VeilPlaces.undraw(_dbox("Debris", Vector3(-3.0, 0.5, 52.0), Vector3(2.2, 1.0, 2.0), "concrete"))
	VeilPlaces.undraw(_dbox("Debris", Vector3(-12.0, 0.7, 62.0), Vector3(2.6, 1.4, 1.8), "grime"))
	var fallen: StaticBody3D = _box(dist, "Slab", D(Vector3(6.5, 0.9, 65.0)), Vector3(4.0, 0.25, 2.0), "concrete", true, Basis(Vector3.UP, D_YAW).rotated(Vector3.FORWARD, 0.35))
	VeilPlaces.undraw(fallen)
	VeilPlaces.part(yard, "FallenWall").global_transform = fallen.global_transform
	VeilPlaces.put(dist, "drain_hatch", Transform3D(Basis(Vector3.UP, D_YAW + PI), D(DRAIN)))       # the way out from below: a manhole house with its lid thrown back (note #160)
	its["passage"] = _spot("C13_Passage", D(PASSAGE + Vector3(0, 0, 0.6)), Vector3(2.4, 2.0, 1.2), _enter_passage)
	# dense mist (visible), lighter wisps; the mist the chapter thickens on the way back is the world fog
	for z in MIST_ZONES:
		var c: Vector3 = z[0]
		VeilLowMist.fill(dist, D(c), Vector2.ONE * z[1] * 1.6, 0.34, Color(0.82, 0.84, 0.86), 1.2)
		for k in 4:
			var a := k * PI * 0.5
			_mist_quad(dist, D(c + Vector3(cos(a), 0, sin(a)) * z[1] * 0.5 + Vector3(0, 1.4, 0)), Vector2(z[1] * 1.6, 2.8), 0.28, true)


func _build_under() -> void:
	under = Node3D.new()
	under.name = "C13_Under"
	world.add_child(under)
	# corridors (x -1.2..1.2 wide, 2.8 high): entry south-north z 0..12, a dead end west at z 8 (the voice), east at
	# z 12 to x 12, north to the chamber at z 24, a dead end east at z 18
	VeilPlaces.undraw(_ubox("Floor", Vector3(5.0, -0.15, 22.0), Vector3(40.0, 0.3, 50.0), "damp"))
	VeilPlaces.undraw(_ubox("Ceiling", Vector3(5.0, 3.0, 13.0), Vector3(40.0, 0.3, 26.5), "damp"))
	var walls := [
		[Vector3(-1.2, 1.4, 3.4), Vector3(0.3, 2.8, 6.8)], [Vector3(1.2, 1.4, 5.5), Vector3(0.3, 2.8, 11.0)],
		[Vector3(-1.2, 1.4, 11.2), Vector3(0.3, 2.8, 4.0)], [Vector3(-5.6, 1.4, 6.8), Vector3(9.0, 2.8, 0.3)],
		[Vector3(-5.6, 1.4, 9.2), Vector3(9.0, 2.8, 0.3)], [Vector3(-10.0, 1.4, 8.0), Vector3(0.3, 2.8, 2.6)],
		[Vector3(0.0, 1.4, 0.0), Vector3(2.6, 2.8, 0.3)], [Vector3(4.85, 1.4, 13.2), Vector3(11.9, 2.8, 0.3)],
		[Vector3(6.6, 1.4, 10.8), Vector3(10.8, 2.8, 0.3)], [Vector3(13.2, 1.4, 14.2), Vector3(0.3, 2.8, 6.8)],
		[Vector3(10.8, 1.4, 18.4), Vector3(0.3, 2.8, 11.2)],
		[Vector3(13.2, 1.4, 22.5), Vector3(0.3, 2.8, 3.0)], [Vector3(16.6, 1.4, 16.8), Vector3(7.0, 2.8, 0.3)],
		[Vector3(16.6, 1.4, 19.2), Vector3(7.0, 2.8, 0.3)], [Vector3(20.0, 1.4, 18.0), Vector3(0.3, 2.8, 2.6)],
		# two gaps that let the player see (and walk) out of the tunnels: the south-east corner of the turn north
		# (the z 10.8 wall stopped at x 12.0, the east wall starts at x 13.2) and the east wall beside the z 18 dead end
		[Vector3(12.6, 1.4, 10.8), Vector3(1.5, 2.8, 0.3)], [Vector3(13.2, 1.4, 20.1), Vector3(0.3, 2.8, 2.0)]]
	for w in walls:
		VeilPlaces.undraw(_ubox("Wall", w[0], w[1], "concrete"))
	# what is seen of it: closed rooms of concrete and old stone, one inside the other's openings (galleries.glb, make_places.py: change both together)
	galleries = VeilPlaces.put(under, "galleries", Transform3D(Basis(), UL(Vector3.ZERO)))
	# the chamber (x 4..20, z 24..40, 5 m high): concrete with old stone behind it; the doorway in the far wall
	VeilPlaces.undraw(_ubox("ChamberRoof", Vector3(12.0, 5.2, 32.0), Vector3(16.6, 0.3, 16.6), "stone"))
	VeilPlaces.undraw(_ubox("CWall", Vector3(7.4, 2.5, 24.0), Vector3(6.8, 5.0, 0.3), "concrete"))
	VeilPlaces.undraw(_ubox("CWall", Vector3(16.6, 2.5, 24.0), Vector3(6.8, 5.0, 0.3), "concrete"))
	VeilPlaces.undraw(_ubox("CWallTop", Vector3(12.0, 4.0, 24.0), Vector3(2.4, 2.0, 0.3), "concrete"))
	VeilPlaces.undraw(_ubox("CWall", Vector3(20.0, 2.5, 32.0), Vector3(0.3, 5.0, 16.0), "stone"))
	VeilPlaces.undraw(_ubox("CWall", Vector3(4.0, 2.5, 26.4), Vector3(0.3, 5.0, 4.8), "stone"))
	VeilPlaces.undraw(_ubox("CWall", Vector3(4.0, 2.5, 35.6), Vector3(0.3, 5.0, 8.8), "stone"))
	VeilPlaces.undraw(_ubox("CWallTop", Vector3(4.0, 3.5, 30.0), Vector3(0.3, 3.0, 2.4), "stone"))
	VeilPlaces.undraw(_ubox("FarWall", Vector3(7.0, 2.5, 40.0), Vector3(6.0, 5.0, 0.4), "stone"))
	VeilPlaces.undraw(_ubox("FarWall", Vector3(17.0, 2.5, 40.0), Vector3(6.0, 5.0, 0.4), "stone"))
	VeilPlaces.undraw(_ubox("FarWallTop", Vector3(12.0, 4.6, 40.0), Vector3(4.0, 1.2, 0.4), "stone"))
	doorway_slab = _ubox("Doorway", DOORWAY, Vector3(4.0, 4.0, 0.35), "stone")
	for dc in doorway_slab.get_children():
		if dc is MeshInstance3D:
			(dc as MeshInstance3D).visible = false
	var dm := load(PROPS + "ANC_DoorwaySlab.glb") as PackedScene
	if dm:
		var dn := dm.instantiate() as Node3D
		doorway_slab.add_child(dn)                          # carried with the slab when it is moved
		dn.position = Vector3(0, -2.0, 0)
		dn.rotation.y = PI
	beam = _ubox("Beam", BEAM + Vector3(0, 1.2, 0), Vector3(0.4, 0.4, 3.4), "rust")
	beam.rotation = Vector3(-0.66, 0.0, 0.0)                 # one end on the floor, the other jammed against the slab
	VeilPlaces.undraw(beam)
	VeilPlaces.put(beam, "beam", beam.global_transform, true)
	# the dark beyond the doorway; the vast shape in it (unlit, never detailed)
	_ubox("VoidFloor", Vector3(12.0, -0.15, 60.0), Vector3(30.0, 0.3, 40.0), "damp", false)
	_build_veil_passage()
	var stop: StaticBody3D = _ubox("Threshold", Vector3(12.0, 2.0, 40.9), Vector3(4.0, 4.0, 0.3), "stone")     # not this chapter: an
	(stop.get_child(0) as MeshInstance3D).visible = false                                         # unseen stop past the sill
	void_shape = MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 5.0
	cap.height = 16.0
	void_shape.mesh = cap
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.02, 0.02, 0.025, 0.0)
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	void_shape.material_override = vm
	under.add_child(void_shape)
	void_shape.global_position = UL(VOID_SHAPE)
	void_shape.rotation = Vector3(0, 0, 0.25)
	# the damaged passage out (west wall at z 30): a crawlway, then the storm drain
	VeilPlaces.undraw(_ubox("Crawl", Vector3(0.0, 1.0, 28.8), Vector3(8.0, 2.0, 0.3), "damp"))
	VeilPlaces.undraw(_ubox("Crawl", Vector3(0.0, 1.0, 31.2), Vector3(8.0, 2.0, 0.3), "damp"))
	VeilPlaces.undraw(_ubox("CrawlEnd", Vector3(-4.0, 1.0, 30.0), Vector3(0.3, 2.0, 2.6), "damp"))
	VeilPlaces.undraw(_ubox("CrawlRoof", Vector3(0.65, 2.1, 30.0), Vector3(6.9, 0.2, 2.6), "damp"))
	collapse_block = _ubox("Collapse", COLLAPSE + Vector3(0, 6.0, 0), Vector3(2.6, 3.2, 1.2), "concrete")
	VeilPlaces.undraw(collapse_block)
	VeilPlaces.put(collapse_block, "rubble_plug", collapse_block.global_transform, true)
	collapse_block.visible = false
	collapse_block.collision_layer = 0
	# landmarks on the right way: lamps; the symbol cut into the stone
	for p in [Vector3(0, 2.6, 6.0), Vector3(6.0, 2.6, 12.0), Vector3(12.0, 2.6, 19.0), Vector3(12.0, 4.2, 32.0)]:
		c12._light(UL(p), 0.7, 8.0 if p.y < 3.0 else 13.0, Color(0.85, 0.9, 1.0))
	c12._light(UL(WINCH + Vector3(-1.4, 2.6, 0)), 0.7, 5.0, Color(1.0, 0.85, 0.6))
	for p in [[Vector3(12.0, 2.2, 39.78), Vector3(0, 0, -1), 2.0], [Vector3(19.76, 2.4, 28.0), Vector3(-1, 0, 0), 0.8],
			[Vector3(4.24, 2.6, 37.0), Vector3(1, 0, 0), 0.6], [Vector3(10.97, 1.6, 22.0), Vector3(1, 0, 0), 0.4]]:
		var dec: MeshInstance3D = c12._decal(UL(p[0]), p[1], p[2], Color(0.07, 0.06, 0.05, 1))
		if absf(float(p[0].z) - 39.78) < 0.01 and doorway_slab != null:
			dec.reparent(doorway_slab, true)                       # the symbol on the door moves WITH the door (it floated in the air once the slab sank: review note #76)
	# the plaque: a brass plate bolted flat to the wall (it was text floating in the air: review note #83); the words come from the language table (review note #68)
	VeilLoc.sign_quad(under, "plaque", Vector2(0.9, 0.28), Transform3D(Basis(Vector3.UP, PI * 0.5), UL(PLAQUE) + Vector3(-0.17, 0, 0)))
	_gallery_dressing()
	slab_hoist = VeilPlaces.put(under, "slab_hoist", Transform3D(Basis(Vector3.UP, -PI * 0.5), UL(WINCH)), true)
	VeilPlaces.put(world, "evidence", Transform3D(Basis(Vector3.UP, 0.4), UL(Vector3(EVIDENCE.x, 0.0, EVIDENCE.z))), true).name = "C13_Evidence"
	VeilPlaces.put(under, "farmer", Transform3D(Basis(Vector3.UP, PI), UL(FARMER)), true).name = "C13_Farmer"
	joist = VeilPlaces.put(under, "joist", Transform3D(Basis(Vector3.UP, 0.25), UL(PINNED + Vector3(0.0, 0.12, 0.45))), true)
	joist.visible = false
	for k in [["winch", WINCH + Vector3(-0.4, 1.0, 0), Vector3(0.8, 1.4, 1.2), _use_winch], ["beam", BEAM + Vector3(0, 1.0, 0), Vector3(1.2, 1.6, 2.6), _move_beam],
			["plaque", PLAQUE, Vector3(0.6, 1.0, 1.6), _examine.bind("plaque")], ["markings", Vector3(19.6, 2.0, 28.0), Vector3(0.6, 1.6, 1.6), _examine.bind("markings")],
			["fragments", Vector3(9.0, 0.6, 36.0), Vector3(1.2, 1.0, 1.2), _examine.bind("fragments")], ["farmer", FARMER + Vector3(0, 0.5, -0.35), Vector3(1.4, 1.3, 0.8), _examine.bind("farmer")], ["evidence", EVIDENCE + Vector3(0, 0.3, 0), Vector3(0.9, 0.9, 0.9), _take_evidence],
			["crawl", LADDER + Vector3(0.35, 1.2, 0), Vector3(0.7, 2.4, 1.6), _use_crawl], ["help", PINNED + Vector3(0, 0.6, 0), Vector3(1.6, 1.4, 1.6), _help_companion]]:
		its[k[0]] = _spot("C13_" + String(k[0]), UL(k[1]), k[2], k[3])
	c12._light(UL(LADDER + Vector3(0.45, 3.6, 0)), 1.5, 7.0, Color(0.78, 0.86, 1.0))         # daylight, down the shaft
	# low mist in the gallery
	for m in [[Vector3(0, 0.0, 6.0), Vector2(1.6, 11.0)], [Vector3(6.0, 0.0, 12.0), Vector2(11.0, 1.6)], [Vector3(12.0, 0.0, 32.0), Vector2(13.5, 13.5)]]:
		VeilLowMist.fill(under, UL(m[0]), m[1], 0.12)


## The empty corridors are the old Public Works SERVICE GALLERIES (the plaque says so): pipe runs and a cable tray along the ceiling, stencilled gallery / valve / no-entry signs on the walls,
## caged lamps, a drain grate in the floor (review note #82: they were bare tunnels with no reason to exist).
func _gallery_dressing() -> void:
	for sg in [["gallery7", Vector2(0.7, 0.26), Vector3(-1.04, 1.7, 3.0), PI * 0.5], ["valve", Vector2(0.5, 0.25), Vector3(1.04, 1.5, 7.0), -PI * 0.5],
			["noentry", Vector2(0.7, 0.35), Vector3(-5.5, 1.6, 6.99), 0.0], ["gallery7", Vector2(0.7, 0.26), Vector3(6.0, 1.7, 11.0), 0.0]]:
		VeilLoc.sign_quad(under, String(sg[0]), sg[1], Transform3D(Basis(Vector3.UP, float(sg[3])), UL(sg[2])))


# ------------------------------------------------------------------ Mist Exposure (this chapter's hazard)
## 0..100. Rises in the dense mist zones, falls in clear air, indoors and below ground; soft effects only.
func exposure() -> float:
	return float(st().get("exposure", 0.0))


func _build_exposure_fx() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 5
	cl.name = "C13_ExposureFX"
	add_child(cl)
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float amount = 0.0;
uniform sampler2D screen : hint_screen_texture, filter_linear;
void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 18.0 + TIME * 1.7) * 0.0025 * amount;
	uv.y += cos(uv.x * 14.0 + TIME * 1.3) * 0.0018 * amount;
	vec3 c = texture(screen, uv).rgb;
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(g) * vec3(0.92, 0.96, 1.0), 0.35 * amount);
	float v = smoothstep(0.35, 0.95, distance(SCREEN_UV, vec2(0.5)));
	c = mix(c, vec3(0.78, 0.8, 0.82), v * 0.55 * amount);
	COLOR = vec4(c, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_overlay.material = m
	_overlay.visible = false
	cl.add_child(_overlay)
	_heart = AudioStreamPlayer.new()
	_heart.stream = _streams["heart"]
	_heart.volume_db = -40.0
	add_child(_heart)


func _zone_at(p: Vector3, zones: Array) -> bool:
	for z in zones:
		var c := D(z[0])
		if Vector2(p.x - c.x, p.z - c.z).length() < float(z[1]):
			return true
	return false


func _exposure_tick(delta: float) -> void:
	var p := player.global_position
	var e := exposure()
	var active: bool = Game.has_flag("ch13_set_out") and not Game.has_flag("ch13_returned")
	if active and p.y > -20.0 and _zone_at(p, MIST_ZONES):
		e += 9.0 * delta
		if not Game.has_flag("ch13_mist_warned"):
			Game.set_flag("ch13_mist_warned")
			_hint("The mist is thick here. Stay in it too long and it gets into your head. Clear air helps.")
	elif p.y < -20.0 and Game.has_flag("ch13_entrance_open") and not Game.has_flag("ch13_out_of_passage"):
		e += 1.5 * delta                             # the mist pouring out of the doorway
	elif p.y < -20.0 or _zone_at(p, CLEAR_ZONES) or c10.inside_room(player):
		e -= 14.0 * delta
	else:
		e -= 2.5 * delta
	e = clampf(e, 0.0, 100.0)
	st()["exposure"] = e
	report["exposure_max"] = maxf(float(report["exposure_max"]), e)
	_apply_exposure(e, delta)


func _apply_exposure(e: float, delta := 0.0) -> void:
	var amt := clampf((e - 20.0) / 80.0, 0.0, 1.0)
	_overlay.visible = amt > 0.01
	(_overlay.material as ShaderMaterial).set_shader_parameter("amount", amt)
	# muffled sound (a low-pass on the master bus while exposed; removed when it is gone)
	if amt > 0.01 and _lp_idx < 0:
		var lp := AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(0, lp)
		_lp_idx = AudioServer.get_bus_effect_count(0) - 1
	if _lp_idx >= 0:
		if amt <= 0.01:
			AudioServer.remove_bus_effect(0, _lp_idx)
			_lp_idx = -1
		else:
			(AudioServer.get_bus_effect(0, _lp_idx) as AudioEffectLowPassFilter).cutoff_hz = lerpf(9000.0, 900.0, amt)
	# a heartbeat from moderate exposure; misleading distant sounds at high exposure
	if e > 45.0:
		if not _heart.playing:
			_heart.play()
		_heart.volume_db = lerpf(-22.0, -6.0, clampf((e - 45.0) / 55.0, 0.0, 1.0))
		_heart.pitch_scale = lerpf(1.0, 1.5, clampf((e - 45.0) / 55.0, 0.0, 1.0))
	elif _heart.playing:
		_heart.stop()
	if e > 70.0 and delta > 0.0:
		_false_t -= delta
		if _false_t <= 0.0:
			_false_t = randf_range(5.0, 10.0)
			var a := randf() * TAU
			_play(["skitter", "clank", "voice"][randi() % 3], player.global_position + Vector3(cos(a), 1.0, sin(a)) * 14.0, -6.0)


func _clear_exposure_fx() -> void:
	if _lp_idx >= 0:
		AudioServer.remove_bus_effect(0, _lp_idx)
		_lp_idx = -1
	if _overlay:
		_overlay.visible = false
	if _heart:
		_heart.stop()


func _exit_tree() -> void:
	_clear_exposure_fx()
	_set_fog(false)


## The world fog thickens near the district and while the mist spreads (restored afterwards).
func _set_fog(thick: bool, amount := 1.0) -> void:
	var env: Environment = player.camera.environment if player and player.camera else null
	if env == null:
		var we := world.find_child("WorldEnvironment", true, false) as WorldEnvironment
		env = we.environment if we else null
	if env == null:
		return
	if _fog0 < 0.0:
		_fog0 = world.fog_zones.base_density(env) if world.get("fog_zones") else env.fog_density    # (unscaled by the local fog)
	env.fog_density = _fog0 * (1.0 + 1.6 * amount) if thick else _fog0


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply() -> void:
	if Game.has_flag("ch13_crank_found") and not Game.has_flag("ch13_gate_open") and not Game.has_item("gate_crank") and not st().get("fitted", false):
		Game.add_item("gate_crank")                # (QA-002) repair: a save with the crank marked found but missing
	_node("Marcus").visible = alive()
	if Game.has_flag("ch14_started"):
		_clear_exposure_fx()
		if Game.has_flag("ch13_gate_open"):
			_open_gate(true)
		_refresh_prompts()
		return                                       # the next chapter places the group from here on
	if Game.has_flag("ch13_gate_open"):
		_open_gate(true)
	if Game.has_flag("ch13_beam_moved"):
		beam.rotation = Vector3(0, 0, 0)
		beam.position = UL(BEAM + Vector3(-2.0, 0.2, -2.0))
	if Game.has_flag("ch13_entrance_open"):
		doorway_slab.position = UL(DOORWAY + Vector3(0, -4.2, 0))
	if Game.has_flag("ch13_collapsed"):
		_drop_collapse(true)
		if not Game.has_flag("ch13_out_of_passage"):
			_door_light(3.2)
			_limb_out()
	_where_the_story_is.call_deferred()
	var out: bool = Game.has_flag("ch13_set_out") and not Game.has_flag("ch13_returned")
	var k := companion()
	var pinned: bool = Game.has_flag("ch13_collapsed") and not Game.has_flag("ch13_choice_made")
	if out:
		c9._start_follow(k)
		for other in group():
			if other != k:
				c12._stay_inside(other)
		if pinned:
			_pinned_again.call_deferred()
		else:
			c12._rejoin.call_deferred(k)
		if Game.has_flag("ch13_choice_evidence"):
			_slow_companion()
	else:
		c10._place_inside()
	if Game.has_flag("ch13_district_reached") and not Game.has_flag("ch13_returned"):
		_set_fog(true, 0.6)
	_home_chase.call_deferred(true)
	if st().get("fitted", false) and not Game.has_flag("ch13_gate_open"):
		_gate_at(float(st().get("gate_share", 0.0)))
	if Game.has_flag("ch13_street_seen") and not Game.has_flag("ch13_crank_found") and not Game.has_flag("ch13_returned") and not Game.has_flag("ch13_in_passage"):
		_spawn_patroller()
	if Game.has_flag("ch13_gate_open") and not Game.has_flag("ch13_in_passage"):
		_spawn_crab(true)
		if Game.has_flag("ch13_crab_seen"):
			_cover_run.call_deferred()                       # (a load in the yard: from the first cover)
	_apply_exposure(exposure())
	_refresh_prompts()
	_guide()


## A load at the choice: they lie under the timber (they used to be sent to the player's side with the rest, and the timber was lifted off nobody), and only then is it asked.
func _pinned_again() -> void:
	var k := companion()
	(c9.follows[k] as VeilCompanionFollow).stop()
	for i in 4:                                      # (after the world has put everybody where the save says)
		await Game.clock.tick
	var body := _comp() as VeilSurvivorBody
	c9.c5._reparent(body, world)
	world.animators[k].walk_to([])
	body.place_at(UL(PINNED))
	body.show()
	world.animators[k].set_downed("back")
	_pinned_light(UL(PINNED))
	_decide()


## A save in which they have gone down the stairs and the player still stands in the yard (builds up to 14 wrote those): down to where the story is; the stairs are shut behind them.
func _where_the_story_is() -> void:
	for i in 2:                                      # (after the world has put the player where the save says, before the companion joins them: c12._rejoin)
		await Game.clock.tick
	if Game.has_flag("ch13_in_passage") and not Game.has_flag("ch13_out_of_passage") and player.global_position.y > -20.0:
		player.global_position = UL(U_ENTRY)
		player.velocity = Vector3.ZERO
		player.set_yaw_pitch(PI, 0.0)


## What was taken, opened or worked, as the flags say.
func _things_state() -> void:
	if yard == null:
		return
	var got := Game.has_flag("ch13_crank_found")
	if not _busy.get("crank", false):
		VeilPlaces.swing(yard, "CrankDoor", -110.0 if got or st().get("crank_open", false) else 0.0)
		VeilPlaces.show_part(yard, "CrankItem", not got)
	VeilPlaces.show_part(yard, "NoteSheet", not Game.has_item("checkpoint_note"))
	VeilPlaces.show_part(gate_winch, "Crank", Game.has_flag("ch13_gate_open") or st().get("fitted", false))
	if joist:
		joist.visible = Game.has_flag("ch13_collapsed")
		if Game.has_flag("ch13_choice_made") and not _busy.get("lift", false):      # lifted off, beside the place
			joist.global_transform = Transform3D(Basis(Vector3.UP, 1.2), UL(PINNED + Vector3(1.3, 0.0, 1.5)))


func _refresh_prompts() -> void:
	if its.has("npc_Eddie"):
		var talk: bool = Game.has_flag("ch13_started") and not Game.has_flag("ch13_set_out") and not _busy.get("talk", false) \
			and not _busy.get("prep", false) and not _busy.get("opening", false)
		_set_prompt("npc_Eddie", "[E] Talk" if talk else "")
	var d := Game.has_flag("ch13_district_reached")
	_set_prompt("note", "[E] Read the Note" if d and not Game.has_item("checkpoint_note") else "")
	_set_prompt("crank", ("[E] Take the Gate Crank" if st().get("crank_open", false) else "[E] Open the Crank Locker") if d and not Game.has_flag("ch13_crank_found") else "")
	_set_prompt("release", ("[E] Turn the Crank" if st().get("fitted", false) else "[E] Fit the Crank and Turn It" if Game.has_flag("ch13_crank_found") else "[E] Look at the Gate Winch") if d and not Game.has_flag("ch13_gate_open") else "")
	_set_prompt("passage", "[E] Go Down the Stairs" if Game.has_flag("ch13_crab_seen") and not _busy.get("crab", false) and not Game.has_flag("ch13_in_passage") else "")
	var u := Game.has_flag("ch13_in_passage")
	var seen: Dictionary = st().get("clues", {})
	_set_prompt("farmer", "[E] Look at What Was Left" if u and not Game.has_flag("ch13_collapsed") and not seen.get("farmer", false) else "")
	for k in ["plaque", "markings", "fragments"]:
		_set_prompt(k, ("[E] Examine the " + k.capitalize()) if u and Game.has_flag("ch13_chamber_reached") and not seen.get(k, false) else "")
	_set_prompt("winch", "[E] Turn the Hoist Wheel" if Game.has_flag("ch13_chamber_reached") and not Game.has_flag("ch13_winch_turned") else "")
	_set_prompt("beam", "[E] Shift the Fallen Girder" if Game.has_flag("ch13_chamber_reached") and not Game.has_flag("ch13_beam_moved") else "")
	_things_state()
	var deciding: bool = Game.has_flag("ch13_collapsed") and not Game.has_flag("ch13_choice_made")
	_set_prompt("evidence", "[E] Secure the Evidence" if deciding else "")
	_set_prompt("help", "[E] Lift the Timber off %s" % companion() if deciding else "")
	_set_prompt("crawl", "[E] Climb the Ladder" if Game.has_flag("ch13_choice_made") and not Game.has_flag("ch13_out_of_passage") else "")


func _guide() -> void:
	if chapter14 != null:
		return
	var t: Variant = null
	var label := ""
	var p := player.global_position
	if not Game.has_flag("ch13_talk_done") or not Game.has_flag("ch13_set_out"):
		t = _node("Eddie")
		label = "THE MAP"
	elif not Game.has_flag("ch13_district_reached"):
		while _route_i < ROAD.size() - 1 and Vector2(p.x - ROAD[_route_i].x, p.z - ROAD[_route_i].z).length() < 4.0:
			_route_i += 1
		t = ROAD[_route_i] + Vector3(0, 1.2, 0)
		label = "THE OLD ROAD"
	elif not Game.has_flag("ch13_gate_open"):
		# first the office, inside it the locker; then the winch by the gate
		var in_office := p.distance_to(D(OFFICE[0])) < 3.6
		if Game.has_flag("ch13_crank_found"):
			t = D(RELEASE_AT + Vector3(0, -0.2, -0.45))
			label = "GATE WINCH"
		elif in_office:
			t = D(CRANK_AT + Vector3(0.45, 1.3, 0))
			label = "CRANK LOCKER"
		else:
			t = D(OFFICE[0] + Vector3(-3.0, 1.2, 0.0))
			label = "GUARD OFFICE - FIND THE GATE CRANK"
	elif not Game.has_flag("ch13_in_passage"):
		t = D(PASSAGE)
		label = "STAIRS DOWN"
	elif not Game.has_flag("ch13_chamber_reached"):
		t = UL(Vector3(12.0, 1.6, 26.0))
		label = "FOLLOW THE LAMPS"
	elif not Game.has_flag("ch13_entrance_open"):
		if not Game.has_flag("ch13_winch_turned"):
			t = UL(WINCH + Vector3(-0.3, 1.1, 0))
			label = "SLAB HOIST - TURN THE WHEEL"
		elif not Game.has_flag("ch13_beam_moved"):
			t = UL(BEAM + Vector3(0, 1.2, 0))
			label = "FALLEN GIRDER - BLOCKS THE DOORWAY"
		else:
			t = UL(DOORWAY)
			label = "SEALED DOORWAY"
	elif Game.has_flag("ch13_choice_made") and not Game.has_flag("ch13_out_of_passage"):
		t = UL(LADDER + Vector3(0.3, 1.6, 0))
		label = "RED LADDER - WAY OUT"
	elif Game.has_flag("ch13_out_of_passage") and not Game.has_flag("ch13_returned"):
		t = c10.hl(c10.PORCH) + Vector3(0, 1.4, 0)
		label = "MILL HOUSE"
	if hud.has_method("set_marker"):
		hud.set_marker(t, label)


# ------------------------------------------------------------------ scene 1: the map, preparation
func _opening() -> void:
	_busy["opening"] = true
	_hold(true)
	await hud.fade_to(1.0, 0.8)
	c10._place_inside()
	c10.shut_doors()
	_node("Marcus").visible = alive()
	c12._place_map()
	var mp: Vector3 = c12.map_prop.global_position
	player.global_position = c10.hl(Vector3(0.6, 0.7, 4.9))
	player.velocity = Vector3.ZERO
	var v: Vector3 = mp - player.camera.global_position
	player.set_yaw_pitch(atan2(-v.x, -v.z), asin(clampf(v.normalized().y, -1.0, 1.0)))
	await hud.chapter_present(CHAPTER, "THE MILL HOUSE  -  THE NEXT DAY")
	_hold(false)
	_busy["opening"] = false
	_apply()
	world.save_checkpoint("chapter14_start")
	if not Game.has_flag("ch13_talk_done"):
		_talk(null)                                      # (nobody wanders off first: note #150)


func _talk(_b: Node) -> void:
	if not Game.has_flag("ch13_started") or _busy.get("talk", false) or _busy.get("opening", false) or Game.has_flag("ch13_set_out"):
		return
	if Game.has_flag("ch13_talk_done"):
		_prepare()
		return
	_busy["talk"] = true
	await c9._talk_group("c13_road", [_node("Eddie"), _node("Ruth")])
	if alive():
		await c9._talk_group("c13_road_marcus_noah" if Game.has_flag("ch12_noah_home") else "c13_road_marcus", [_node("Marcus")])
	Game.set_flag("ch13_talk_done")
	_busy["talk"] = false
	_hold(true)
	await _prepare()
	_hold(false)


func _prepare() -> void:
	if _busy.get("prep", false) or Game.has_flag("ch13_set_out"):
		return
	_busy["prep"] = true
	var opts := companion_options()
	var fl := get_tree().get_first_node_in_group("veil_flashlight")
	var food := 0
	var water := 0
	for id in Game.inventory:
		food += 1 if Game.shelter_resource(id) == "food" else 0
		water += 1 if Game.shelter_resource(id) == "water" else 0
	var text := "INTO THE VEIL  -  thick mist, the old district, maybe a long way back\nFlashlight spares %d    Painkillers %d    Food %d    Water %d    Items carried %d" % [
		int(fl.get("spares")) if fl else 0, Game.inventory.count("painkillers"), food, water, Game.inventory.size()]
	var labels := []
	for k in opts:
		var h: String = world.survivors.HEALTH_TEXT[world.survivors.health(k)] if world.survivors else "Healthy"
		labels.append("Set out with %s (%s)" % [k, h.to_lower()])
	labels.append("Not yet (check my things)")
	var i: int = await p4.choice.ask(text, labels, player)
	_busy["prep"] = false
	if i < 0 or i >= opts.size():
		_hint("Talk to Eddie when you are ready to go.")
		if hud.has_method("toggle_inventory") and not hud.inv_panel.visible:
			hud.toggle_inventory()
		return
	st()["companion"] = opts[i]
	Game.set_flag("ch13_set_out")
	c9._start_follow(opts[i])
	Dialogue.say(_cid("c13_setout"), false, true)
	_refresh_prompts()
	_guide()


# ------------------------------------------------------------------ scene 2-3: the road, the district
func _journey_tick() -> void:
	var p := player.global_position
	if not Game.has_flag("ch13_set_out") or Game.has_flag("ch13_returned"):
		return
	var dl := Basis(Vector3.UP, D_YAW).inverse() * (p - D_ORIGIN)
	if not Game.has_flag("ch13_sign1") and p.distance_to(SIGN_1) < 7.0:
		Game.set_flag("ch13_sign1")
	if not Game.has_flag("ch13_district_reached") and dl.z > -2.0 and absf(dl.x) < 19.0 and dl.z < 40.0 and p.y > -10.0:
		Game.set_flag("ch13_district_reached")
		world.save_checkpoint("chapter14_district")
		hud.location_caption("THE OLD DISTRICT", 2.4)
		_set_fog(true, 0.6)
		_refresh_prompts()
	if Game.has_flag("ch13_sign1") and not Game.has_flag("ch13_sign_again") and p.distance_to(D(SIGN_2)) < 6.0 and not Dialogue.is_busy() and not world.conversing:
		Game.set_flag("ch13_sign_again")
		report["sign_seen"] = true
		c9._talk_group(_cid("c13_sign"), [_comp()])
	if Game.has_flag("ch13_district_reached") and not Game.has_flag("ch13_street_seen") and dl.z < 40.0 and absf(dl.x) < 19.0 and p.y > -10.0 \
			and load("res://game/encounters/slow_scares.gd").of(world).mist_tick(self, dl, 0.2):
		return                                                   # somebody stands there in the mist: the street waits for that
	if Game.has_flag("ch13_district_reached") and not Game.has_flag("ch13_street_seen") and dl.z > 9.0 and dl.z < 30.0 and not Dialogue.is_busy() \
			and not world.conversing:
		_roof_skitter()


## A Skitter crosses the roofline (seen), then drops out of sight behind it; a second comes out from behind the
## pickup and starts to walk the street.
func _roof_skitter() -> void:
	if _busy.get("roof", false) or Game.has_flag("ch13_street_seen"):
		return
	_busy["roof"] = true
	Game.set_flag("ch13_street_seen")
	var sk := _make_skitter("C13_RoofSkitter", D(ROOF_RUN[0]))
	var tw := create_tween()
	tw.tween_property(sk, "global_position", D(ROOF_RUN[1]), 2.6)
	tw.tween_property(sk, "global_position", D(ROOF_RUN[2]), 0.7)
	sk.rotation.y = D_YAW
	Dialogue.say(_cid("c13_roof"), false, true)
	await tw.finished
	sk.queue_free()                                  # behind the house, below the roofline: out of sight
	await get_tree().create_timer(1.4, false).timeout
	_spawn_patroller(true)
	_busy["roof"] = false


func _make_skitter(n: String, at: Vector3) -> Node3D:
	var sk := (load(VeilMeshyNpcs.monster_scene(SKITTER_PATH)) as PackedScene).instantiate() as Node3D
	sk.name = n
	world.add_child(sk)
	if sk is CollisionObject3D:
		(sk as CollisionObject3D).collision_layer = 0
		(sk as CollisionObject3D).collision_mask = 0
	sk.set_physics_process(false)
	sk.global_position = at
	VeilCreatureLook.apply_skitter(sk, at.y)
	VeilCreatureLook.skitter_anim(sk, "scuttle", 5.0)       # (QA-005) the real clip names
	return sk


func _spawn_patroller(emerge := false) -> void:
	for s in skitters:
		if s["kind"] == "patrol":
			return
	var at := D(SKITTER_PATROL[0] + Vector3(-1.5, 0, 1.5)) if emerge else D(SKITTER_PATROL[0])
	var sk := _make_skitter("C13_StreetSkitter", at)
	skitters.append({"node": sk, "kind": "patrol", "i": 1, "mode": "patrol", "t": 0.0, "cd": 0.0})


## The street Skitter walks its round; it notices the player close in front of it (farther in thick mist / when
## exposed), lunges, and goes back to its round. A hit hurts (never lethal on its own: it backs off).
func _skitter_tick(delta: float) -> void:
	skitters = skitters.filter(func(q): return is_instance_valid(q["node"]) and not (q["node"] as Node).is_queued_for_deletion())
	for s in skitters:
		var sk: Node3D = s["node"]
		s["cd"] = maxf(float(s["cd"]) - delta, 0.0)
		var sp := sk.global_position
		var pp := player.global_position
		var to_p := (pp - sp) * Vector3(1, 0, 1)
		var fwd := Vector3(sin(sk.rotation.y), 0, cos(sk.rotation.y))
		var sense := 7.0 + (4.0 if exposure() > 70.0 else 0.0)
		var crouch: bool = bool(player.get("crouching")) if player.get("crouching") != null else false
		if crouch:
			sense *= 0.55
		var held: bool = world.player_held()
		if String(s["mode"]) == "leave":
			# called off, away down the street; gone once nobody can see it (it used to walk its round for ever and ignore them: note #153)
			var way := (D(Vector3(0.0, 0.0, -14.0)) - sp) * Vector3(1, 0, 1)
			var nx := sp + way.normalized() * 6.5 * delta
			sk.global_position = Vector3(nx.x, sp.y, nx.z)
			sk.rotation.y = lerp_angle(sk.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 8.0))
			if way.length() < 1.5 or sp.distance_to(pp) > 12.0 and not _in_view(sp + Vector3(0, 0.6, 0)):
				sk.queue_free()
			continue
		if held and String(s["mode"]) == "chase":
			s["mode"] = "patrol"                             # never on someone in a talk or a scene
			s["cd"] = 2.0
		var noticed: bool = not held and to_p.length() < sense and (fwd.dot(to_p.normalized()) > 0.2 or to_p.length() < 2.5) and absf(pp.y - sp.y) < 2.0
		var target: Vector3
		var speed := 1.6
		match String(s["mode"]):
			"patrol":
				target = D(SKITTER_PATROL[int(s["i"])])
				if Vector2(sp.x - target.x, sp.z - target.z).length() < 0.5:
					s["i"] = (int(s["i"]) + 1) % SKITTER_PATROL.size()
				if noticed and float(s["cd"]) <= 0.0:
					s["mode"] = "chase"
					s["t"] = 4.0
					_play("skitter", sp, 0.0)
			"chase":
				target = pp
				speed = 4.4
				s["t"] = float(s["t"]) - delta
				if to_p.length() < 1.2 and float(s["cd"]) <= 0.0:
					player.damage(10.0, sp)
					report["skitter_hits"] += 1
					s["cd"] = 3.0
					s["mode"] = "patrol"
				elif float(s["t"]) <= 0.0:
					s["mode"] = "patrol"
					s["cd"] = 2.0
		var d := (target - sp) * Vector3(1, 0, 1)
		if d.length() > 0.05:
			var nxt := sp + d.normalized() * minf(speed * delta, d.length())
			if c12._clear(sp, nxt):
				sk.global_position = Vector3(nxt.x, sp.y, nxt.z)
			sk.rotation.y = atan2(d.x, d.z)


# ------------------------------------------------------------------ scene 4: the checkpoint gate
func _read_note(_b: Node) -> void:
	if Game.has_item("checkpoint_note"):
		return
	Game.add_item("checkpoint_note")
	Sfx.play("pickup", player.global_position, -6.0)
	Dialogue.say("c13_note", false, true)
	_refresh_prompts()


func _take_crank(_b: Node) -> void:
	if Game.has_flag("ch13_crank_found") or _busy.get("crank", false):
		return
	if not st().get("crank_open", false):                # first the door, then what hangs in it (note #151)
		_busy["crank"] = true
		VeilPlaces.swing(yard, "CrankDoor", -110.0, 0.6)
		Sfx.play("door_open", D(CRANK_AT + Vector3(0.4, 1.0, 0)), -4.0, 1.5)
		await get_tree().create_timer(0.55, false).timeout
		st()["crank_open"] = true
		_busy["crank"] = false
		_refresh_prompts()
		return
	Game.add_item("gate_crank")                    # (QA-002) the crank first, so a save on the flag always holds it
	_busy["crank"] = true
	Game.set_flag("ch13_crank_found")
	for s in skitters:                                       # the one in the street has gone after something else by the time they come out
		s["mode"] = "leave"
	if not skitters.is_empty():
		_play("skitter", D(Vector3(0, 1, 20)), 2.0)
	Sfx.play("pickup", player.global_position, -4.0)
	var item := VeilPlaces.part(yard, "CrankItem")
	if item:
		var home := item.global_position
		var tw := item.create_tween()
		tw.tween_method(func(q: float): item.global_position = home.lerp(player.camera.global_position + Vector3(0, -0.35, 0), q * 0.85), 0.0, 1.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		item.visible = false
		item.global_position = home
	_busy["crank"] = false
	Dialogue.say("c13_crank", false, true)
	_refresh_prompts()
	_guide()


## The gate is opened by the player's own hand (note #152): the crank goes on, and is turned round and round; the leaves go with it. Let go, and it stays where it is, give or take.
func _use_release(_b: Node) -> void:
	if Game.has_flag("ch13_gate_open") or _busy.get("gate", false):
		return
	if not st().get("fitted", false):
		if not Game.has_item("gate_crank"):
			Dialogue.say("c13_release_jammed", false, true)
			return
		st()["fitted"] = true
		Game.remove_item("gate_crank")
		VeilPlaces.show_part(gate_winch, "Crank", true)
		Sfx.play("pickup", D(RELEASE_AT), 0.0, 0.6)
	_busy["gate"] = true
	_refresh_prompts()
	var done: bool = await VeilTurnTask.run(world, {"part": VeilPlaces.part(gate_winch, "Crank"), "grip": VeilTurnTask.GRIP_CRANK, "turns": 6.0, "title": "WIND THE GATE OPEN", "from": float(st().get("gate_share", 0.0)), "back": 0.03, "pitch": 0.9,
		"on_turn": func(k: float):
			st()["gate_share"] = k
			_gate_at(k)})
	_busy["gate"] = false
	if not done:
		_refresh_prompts()
		return
	Sfx.play("door_open", D(Vector3(0, 1.5, WALL_Z)), 2.0, 0.45)
	_open_gate(true)
	Game.set_flag("ch13_gate_open")
	_spawn_crab(false)
	world.save_checkpoint("chapter14_courtyard")
	_refresh_prompts()
	_guide()


func _gate_at(k: float) -> void:                       # (the crank is turned by the hand on it: turn_task.gd)
	var d := VeilPlaces.part(gate_winch, "Drum")
	if d:
		d.rotation.x = TAU * 2.0 * k
	var l := gate_model.find_child("GateL", true, false) as Node3D if gate_model else null
	var rr := gate_model.find_child("GateR", true, false) as Node3D if gate_model else null
	if l:
		l.rotation.y = deg_to_rad(100.0 * k)
	if rr:
		rr.rotation.y = deg_to_rad(-100.0 * k)


## Turns a crank, a wheel or a drum about its own axis.
func _turn(n: Node3D, axis: String, turns: float, secs: float) -> void:
	if n:
		n.create_tween().tween_property(n, "rotation:" + axis, n.rotation[axis] + TAU * turns, secs).set_trans(Tween.TRANS_SINE)


func _open_gate(_instant: bool) -> void:
	gate.global_position = D(Vector3(5.2, 1.6, WALL_Z + 0.4))
	_gate_at(1.0)


# ------------------------------------------------------------------ scene 5: the Shellcrawler
## The one of the old district is no beach crab: 3.8 m across, as high as a man (those the town's supply runs meet stay as they are).
const CRAB_SIZE := 1.6


static func grow_crab(c: Node3D) -> void:
	var m := c.get_node_or_null("Model") as Node3D
	if m:
		m.scale *= CRAB_SIZE


func _spawn_crab(restoring: bool) -> void:
	if crab != null:
		return
	crab = (load(VeilMeshyNpcs.monster_scene(CRAB_PATH)) as PackedScene).instantiate() as CharacterBody3D
	crab.name = "C13_Shellcrawler"
	world.add_child(crab)
	crab.collision_layer = 0
	crab.collision_mask = 1
	crab.global_position = D(CRAB_HIDE)
	crab.rotation.y = D_YAW + PI
	grow_crab(crab)
	crab.set_meta("hidden", not restoring and not Game.has_flag("ch13_crab_seen"))
	VeilCreatureLook.apply_ground(crab, crab.global_position.y)
	crab_anim = crab.get_node_or_null("Model/AnimationPlayer") as AnimationPlayer
	_crab_play("Idle")
	_crab_prev = crab.global_position
	if Game.has_flag("ch13_crab_seen"):
		crab.global_position = D(CRAB_LANE[0].lerp(CRAB_LANE[1], 0.5))


func _crab_play(n: String) -> void:
	if crab_anim and crab_anim.has_animation(n) and crab_anim.current_animation != n:
		crab_anim.play(n)


## It is heard before it is seen, behind the collapsed shed at the far end of the yard: from there it cannot see the gate, nor the gate it. There is time to get behind the rubble; it comes out only once
## they are down (it used to stand beside the gate, looking at whoever came through). Whoever is not hidden in time is pulled down, and that is the one mistake it forgives (cover_run.gd).
const HIDE_TIME := 8.0


func _crab_reveal() -> void:
	if _busy.get("crab", false) or Game.has_flag("ch13_crab_seen"):
		return
	_busy["crab"] = true
	report["crab_runs"] += 1
	_hold(true)
	var k := companion()
	var an: NpcAnimator = world.animators[k]
	(c9.follows[k] as VeilCompanionFollow).stop()
	_play("scrape", D(CRAB_HIDE + Vector3(0, 0.5, 0)), 8.0)
	await c8._turn_to(D(SHED + Vector3(0, 1.4, 0)), 0.9)
	Dialogue.say(_cid("c13_hide"), false, true)
	var par := an.root.get_parent_node_3d()
	an.walk_to([Vector3(-0.8, 0.0, 46.5), COVER_VIA[0], COVERS[0] + COVER_SHIFT].map(func(q): return par.to_local(D(q)) if par else D(q)), 3.4)
	await get_tree().create_timer(0.9, false).timeout
	_hold(false)
	_hint("HIDE!  Behind the rubble, before it comes out.")
	hud.set_marker(D(COVERS[0] + Vector3(0, 0.9, 0)), "HIDE HERE")
	var t := 0.0
	var next := 1.2
	var hidden := false
	while t < HIDE_TIME and not hidden:
		await Game.clock.tick
		t += get_physics_process_delta_time()
		if t > next:
			next += 1.5
			_play("scrape", D(CRAB_HIDE + Vector3(0, 0.5, 0)), 8.0 + t)
		var l: Vector3 = Basis(Vector3.UP, D_YAW).inverse() * (player.global_position - D_ORIGIN)
		hidden = _at_cover(0)
		if not hidden and (l.z > 57.0 or l.z < WALL_Z or l.x > 6.0):
			break
	_hold(true)
	hud.set_marker(null, "")
	report["hid_in_time"] = hidden
	if not hidden:
		Dialogue.say(_cid("c13_hide_late"), false, true)
	_cover_run(true, not hidden)


func _at_cover(i: int) -> bool:
	return ((player.global_position - D(COVERS[i])) * Vector3(1, 0, 1)).length() < 1.7


## Through the yard under its nose, from wreck to wreck (note #154); at the end of it the door, and in: no walking about with it at one's heels.
var auto_cover := ""                                     ## (tests)


## It is out, and they are down: from here a load begins at the first cover.
func _crab_is_out() -> void:
	Game.set_flag("ch13_crab_seen")
	crab.set_meta("hidden", false)
	_busy["crab"] = false
	Dialogue.say("c13_cover_" + ("Eddie" if companion() == "Eddie" else "other"), false, true)
	_hint("Stay low, behind the wrecks. Go when it turns away.")


## `enter`: it is still behind the shed and comes out once they are down. `late`: they were not hidden in time.
func _cover_run(enter := false, late := false) -> void:
	if _busy.get("cover", false) or Game.has_flag("ch13_in_passage"):
		return
	_busy["cover"] = true
	_hold(true)
	var k := companion()
	(c9.follows[k] as VeilCompanionFollow).stop()
	var an: NpcAnimator = world.animators[k]
	if not enter and (player.global_position.distance_to(D(COVERS[0])) > 14.0 or _comp().global_position.distance_to(player.global_position) > 12.0):       # (a load, or an old save from the far end of the yard)
		await hud.fade_to(1.0, 0.3)
		player.global_position = D(COVERS[0] + Vector3(0, 0.1, 0))
		world.place_survivor(_comp(), D(COVERS[0] + Vector3(-0.3, 0.0, -1.2)))
		await hud.fade_to(0.0, 0.6)
	if enter:
		var lamp := c12._light(D(Vector3(11.5, 3.4, 61.0)), 1.4, 12.0, Color(0.82, 0.88, 1.0)) as OmniLight3D        # what it is seen by as it comes round the shed
		var tl := lamp.create_tween()
		tl.tween_interval(16.0)
		tl.tween_property(lamp, "light_energy", 0.0, 3.0)
		tl.tween_callback(lamp.queue_free)
	else:
		_crab_is_out()
	Sfx.play_music("res://game/audio/score/crab.ogg", true, -9.0, 1.0)
	var wrecks: Array = _wreck_boxes(preload("res://game/encounters/cover_run.gd").SOLID_LAYER)
	var cr := preload("res://game/encounters/cover_run.gd").new()
	cr.name = "CoverRun"
	add_child(cr)
	var on_ground := func(p: Vector3) -> Vector3: return Vector3(D(p).x, player.global_position.y, D(p).z)
	var first: Array = [on_ground.call(COVERS[0])]                 # the way to the first cover, from wherever the player is
	if not _at_cover(0):
		first = VeilSceneWalk.way(world, on_ground.call(COVER_VIA[0])) + first
	var r: Dictionary = await cr.run(world, {"beast": crab, "covers": COVERS.map(on_ground), "via": COVER_VIA.map(on_ground), "last": on_ground.call(COVER_END), "lane": [D(CRAB_LANE[0]), D(CRAB_LANE[1])], "shift": Basis(Vector3.UP, D_YAW) * COVER_SHIFT, "first": first, "late": late, "enter": CRAB_WAY.map(D) if enter else [],
		"entered": _crab_is_out, "out": func(): Dialogue.say(_cid("c13_crab"), false, true), "companion": an, "play": _crab_play})
	report["cover"] = r
	report["crab_hits"] = int(r["caught"])
	report["crab_max_step"] = float(r["max_step"])
	cr.queue_free()
	player.set_physics_process(true)
	for b in wrecks:
		b.queue_free()
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 3.0)
	_busy["cover"] = false
	if player.health <= 0.0:
		return
	_enter_passage(null)


## A box round each car of the yard, doors, bonnet and all (their own collision is the body alone), for the Shellcrawler only.
func _wreck_boxes(layer: int) -> Array:
	var out: Array = []
	for car: Node3D in world.find_children("*C13_VEH_*", "Node3D", true, false):
		if not String(car.name).contains("C13_VEH_") or (Basis(Vector3.UP, D_YAW).inverse() * (car.global_position - D_ORIGIN)).z < WALL_Z:
			continue
		var ab := AABB()
		var first := true
		var inv: Transform3D = car.global_transform.affine_inverse()
		for m in car.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (inv * (m as MeshInstance3D).global_transform) * (m as MeshInstance3D).get_aabb()
			ab = bb if first else ab.merge(bb)
			first = false
		var b := StaticBody3D.new()
		b.collision_layer = layer
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = ab.size
		cs.shape = sh
		b.add_child(cs)
		world.add_child(b)
		b.global_transform = car.global_transform.orthonormalized() * Transform3D(Basis(), ab.get_center() * car.global_transform.basis.get_scale())
		b.add_to_group("c13_wreck")
		out.append(b)
	return out


# ------------------------------------------------------------------ scene 6: the passage of echoes
func _enter_passage(_b: Node) -> void:
	if Game.has_flag("ch13_in_passage") or _busy.get("passage", false) or not Game.has_flag("ch13_gate_open"):
		return
	_busy["passage"] = true
	if hut_door:                                         # the heavy door is pushed wide as they go in
		create_tween().tween_property(hut_door, "rotation:y", deg_to_rad(-105.0), 0.9).set_trans(Tween.TRANS_SINE)
	# its claws strike the mouth of the passage as they squeeze in; then it gives up
	if crab and is_instance_valid(crab) and crab.global_position.distance_to(player.global_position) < 14.0:
		_crab_play("Attack_Grasp")
		_play("claw", D(PASSAGE), 1.0)
		c12._shake(0.5, 0.04)
	await hud.fade_to(1.0, 0.5)
	preload("res://game/encounters/cover_run.gd").stand(player, world.animators[companion()])       # (bent double until it is black)
	await c12._move_through(UL(U_ENTRY), PI, UL(U_ENTRY + Vector3(0.6, 0.0, -0.6) + Vector3(0, 0, 0.9)), companion())
	Game.set_flag("ch13_in_passage")                 # (saved only now that they ARE down there: a retry of a save made at the top found the stairs closed for good)
	if crab and is_instance_valid(crab):
		crab.queue_free()                            # it went back behind the shed while nobody could see it
		crab = null
	for s in skitters:
		if is_instance_valid(s["node"]):
			s["node"].queue_free()
	skitters.clear()
	_set_fog(false)
	_busy["passage"] = false
	await get_tree().create_timer(2.0, false).timeout
	_voice()
	_refresh_prompts()
	_guide()


## Overhead it is at the door they came through: it does not fit, and it does not give up either. There is one way on, and the companion says so (a voice from a dead end used to call here: there was nothing
## to follow and nowhere to go, note #155).
func _voice() -> void:
	if Game.has_flag("ch13_voice_heard"):
		return
	Game.set_flag("ch13_voice_heard")
	for i in 3:
		_play("claw", UL(U_ENTRY + Vector3(0, 3.2, 0)), 1.0)
		c12._shake(0.3, 0.02)
		await get_tree().create_timer(0.55, false).timeout
	await c9._talk_group(_cid("c13_voice_react"), [_comp()])


func _passage_tick() -> void:
	if not Game.has_flag("ch13_in_passage") or Game.has_flag("ch13_out_of_passage"):
		return
	var l := player.global_position - U
	if not Game.has_flag("ch13_chamber_reached") and l.z > 24.6 and l.x > 4.5 and l.x < 19.5:
		Game.set_flag("ch13_chamber_reached")
		c9._talk_group(_cid("c13_chamber"), [_comp()])
		_refresh_prompts()


func _examine(_b: Node, k: String) -> void:
	var seen: Dictionary = st().get("clues", {})
	if seen.get(k, false) or Dialogue.is_busy():
		return
	seen[k] = true
	st()["clues"] = seen
	Dialogue.say("c13_clue_" + k + ("_known" if k == "farmer" and Game.has_item("farmers_journal") else ""), false, true)
	_refresh_prompts()


func _use_winch(_b: Node) -> void:
	if Game.has_flag("ch13_winch_turned") or _busy.get("winch", false):
		return
	_busy["winch"] = true
	var d := VeilPlaces.part(slab_hoist, "Drum")
	var done: bool = await VeilTurnTask.run(world, {"part": VeilPlaces.part(slab_hoist, "Wheel"), "rim": true, "turns": 5.0, "title": "TURN THE HOIST WHEEL", "from": float(st().get("winch_share", 0.0)), "back": 0.05, "pitch": 0.7,
		"on_turn": func(k: float):
			st()["winch_share"] = k
			if d:
				d.rotation.x = TAU * 2.0 * k})
	_busy["winch"] = false
	if not done:
		return
	Game.set_flag("ch13_winch_turned")
	Sfx.play("door_open", UL(WINCH), 0.0, 0.5)
	c12._shake(0.3, 0.02)
	Dialogue.say("c13_winch", false, true)
	_refresh_prompts()
	_check_entrance()


## The girder is as heavy as it looks (note #157): both of them at it, and the player's own effort moves it, click by click.
func _move_beam(_b: Node) -> void:
	if Game.has_flag("ch13_beam_moved") or _busy.get("beam", false):
		return
	if _comp().global_position.distance_to(player.global_position) > 8.0:
		_hint("Too heavy alone. Wait for %s." % companion())
		return
	_busy["beam"] = true
	_hold(true)
	var k := companion()
	(c9.follows[k] as VeilCompanionFollow).stop()
	world.npc_walk(k, UL(BEAM + Vector3(0.9, 0.0, 0.2)), 1.8)
	world.animators[k].face_towards(UL(BEAM))
	await VeilSceneWalk.lead(world, [UL(BEAM + Vector3(1.15, 0.0, -1.5))], UL(BEAM + Vector3(0, 0.8, 0)), 1.6)
	_hold(true)
	var a := beam.transform
	var b := Transform3D(Basis(), under.to_local(UL(BEAM + Vector3(-2.0, 0.2, -2.0))))
	var groan := [0.0]
	var won: bool = await _heave("HEAVE!  GET IT OFF THE DOOR", 14.0, 0.06, func(q: float, s: float):
		beam.transform = a.interpolate_with(b, smoothstep(0.0, 1.0, q)).translated(Vector3(sin(s * 23.0) * 0.012, 0, 0))
		world.animators[k].crouch = 0.45 + 0.3 * sin(s * 5.0)
		if s - float(groan[0]) > 0.8:
			groan[0] = s
			_play("scrape", UL(BEAM), 2.0))
	world.animators[k].crouch = 0.0
	if won:
		beam.transform = b
		_play("clank", UL(BEAM), 8.0)
		c12._shake(0.5, 0.05)
		Game.set_flag("ch13_beam_moved")
	else:
		var tw := create_tween()
		tw.tween_property(beam, "transform", a, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_play("clank", UL(BEAM), 4.0)
		_hint("It slipped back. Again, together.")
	c9._start_follow(k)
	_hold(false)
	_busy["beam"] = false
	_refresh_prompts()
	_check_entrance()


## The click struggle with something heavy: `each(progress, seconds)` moves it, every frame, with how far they have got.
static var auto_heave := ""                              ## (tests)


func _heave(title: String, secs: float, per_click: float, each: Callable) -> bool:
	var sg = world.get_node_or_null("Struggle")
	if sg == null:
		sg = load("res://game/encounters/struggle.gd").new()
		sg.name = "Struggle"
		world.add_child(sg)
		sg.setup(world)
	var res := {"over": false, "won": false}
	var go := func():
		res["won"] = await sg.rescue(title, "LEFT CLICK, AGAIN AND AGAIN", secs, "hs_hold", per_click)
		res["over"] = true
	go.call()
	var s := 0.0
	while not res["over"]:
		await Game.clock.frame
		var dt := get_process_delta_time()
		s += dt
		if auto_heave == "good":
			sg._prog = minf(sg._prog + dt * 0.6, 1.0)
		each.call(sg.rescue_progress(), s)
	return res["won"]


func _check_entrance() -> void:
	if Game.has_flag("ch13_winch_turned") and Game.has_flag("ch13_beam_moved") and not Game.has_flag("ch13_entrance_open"):
		_mist_reacts()


## The doorway opens: stillness, the mist drawn toward it, a deep sound, the flashlight flickers, the companion
## steps back; a vast shape in the dark, gone; then the mist flows out. Control comes back.
func _mist_reacts() -> void:
	if _busy.get("mist", false):
		return
	_busy["mist"] = true
	report["mist_runs"] += 1
	world.save_checkpoint("chapter14_entrance")
	_hold(true)
	Sfx.stop_ambience()
	var tw := create_tween()
	tw.tween_property(doorway_slab, "global_position", UL(DOORWAY + Vector3(0, -4.2, 0)), 3.5).set_trans(Tween.TRANS_SINE)
	_play("scrape", UL(DOORWAY), 4.0)
	await c8._turn_to(UL(DOORWAY), 1.6)
	if tw.is_running():                       # (one that is over already never says so: the wait would not end)
		await tw.finished
	Game.set_flag("ch13_entrance_open")
	_door_light(3.2)
	_veil_tentacles()
	var flow: CPUParticles3D = _mist_flow(UL(Vector3(12.0, 1.0, 34.0)), Vector3(0, 0, 1))
	var cam: Camera3D = player.camera
	var fov0 := cam.fov
	var tz := create_tween()
	tz.tween_property(cam, "fov", fov0 * 0.62, 3.0).set_trans(Tween.TRANS_SINE)
	_play("deep", UL(VOID_SHAPE), 10.0)
	_flashlight_flicker(2.4)
	var k := companion()
	var an = world.animators.get(k)
	if an:
		(c9.follows[k] as VeilCompanionFollow).stop()
		an.walk_to([_comp().global_position + Vector3(0, 0, -1.4)], 0.9)
	await tz.finished
	await c8._turn_to(UL(VOID_SHAPE + Vector3(0, -2.0, 0)), 1.0)
	var vm := void_shape.material_override as StandardMaterial3D
	_feelers_back()
	var ts := create_tween()
	ts.tween_property(vm, "albedo_color:a", 0.75, 1.6)
	ts.tween_interval(1.2)
	ts.tween_property(void_shape, "global_position", UL(VOID_SHAPE + Vector3(9.0, 0, 6.0)), 2.4).set_trans(Tween.TRANS_SINE)
	ts.parallel().tween_property(vm, "albedo_color:a", 0.0, 2.4)
	await ts.finished
	await c9._talk_group(_cid("c13_shadow"), [_comp()])
	flow.queue_free()
	_mist_flow(UL(Vector3(12.0, 1.0, 42.0)), Vector3(0, 0, -1))
	var tb := create_tween()
	tb.tween_property(cam, "fov", fov0, 1.0)
	await tb.finished
	cam.fov = fov0
	report["mist_fov_restored"] = absf(cam.fov - fov0) < 0.01
	Sfx.start_ambience()
	_hold(false)
	_busy["mist"] = false
	_collapse()


## Everything at the doorway is black on black: from the moment it opens a cold light stands in it, and another over the floor before it (note #158: nothing could be seen).
var _dl: Array = []


func _door_light(e: float) -> void:
	if _dl.is_empty():
		for p in [Vector3(12.0, 3.3, 38.6), Vector3(12.0, 0.7, 40.2), Vector3(9.0, 3.4, 31.5)]:
			var l := c12._light(UL(p), 0.0, 10.0, Color(0.62, 0.8, 0.95)) as OmniLight3D
			_dl.append(l)
	for i in _dl.size():
		create_tween().tween_property(_dl[i], "light_energy", e * [1.0, 0.8, 0.5][i], 1.2)


## The limb that stays (tentacle_limb.gd): out of the doorway, over the floor of the chamber, feeling its way to whoever is still there. It is why they have to run: whoever is in its reach is struck.
var feeler: VeilFeeler
var limb: Node3D                       ## the body of it (tentacle_limb.gd)
var _limb_t := 0.0
var _limb_cd := 0.0


func _limb_out() -> void:
	if feeler != null and is_instance_valid(feeler):
		return
	feeler = VeilFeeler.out(world, "C13_Limb", UL(Vector3(12.0, 1.1, 40.4)), Vector3(0, 0, -1), 1.7, U.y, U.y + 3.6)
	feeler.stray = 0.9
	feeler.quick = 1.6
	feeler.spare = 1.4
	limb = feeler.limb
	_limb_t = 0.0
	_play("deep", UL(DOORWAY), 8.0)


## It feels its way further in the longer they stay; within reach of the player it rears, and that is the moment to get away from under it.
func _limb_tick(dt: float) -> void:
	if feeler == null or not is_instance_valid(feeler):
		return
	if Game.has_flag("ch13_out_of_passage"):
		feeler.queue_free()
		feeler = null
		limb = null
		return
	var l := player.global_position - U
	var held: bool = _busy.get("fall", false) or _busy.get("decide", false) and not _busy.get("lift", false) or world.in_talk() and not _busy.get("lift", false)
	feeler.still = move_toward(feeler.still, 0.5 if held else 0.0, dt)
	if feeler.busy:
		return
	if not held:
		_limb_t += dt
	var reach := clampf(2.5 + _limb_t * 0.42, 2.5, 13.0)
	var mark: Vector3 = l if l.x > 4.3 else Vector3(5.2, 0, 30.0)                      # (into the broken wall it does not fit)
	var from: Vector3 = limb.gate - U
	var d := (mark - from) * Vector3(1, 0, 1)
	var h := from + d.normalized() * minf(d.length(), reach)
	feeler.goal = UL(Vector3(h.x, 0.55, h.z))
	feeler.hook = 0.3 * sin(_limb_t * 0.7)
	_limb_cd -= dt
	if not held and l.x > 4.3 and _limb_cd <= 0.0 and d.length() < reach + 1.5 and (player.global_position - limb.head).length() < 3.2:
		_limb_cd = 3.0
		# with both hands under the girder they cannot get away: it comes down beside them (nothing strikes somebody a scene is holding; what a slip costs is in _free_companion)
		var beside: Vector3 = Vector3(1.9 if randf() < 0.5 else -1.9, 0, 0.6) if _busy.get("lift", false) else Vector3.ZERO
		feeler.strike(func() -> Vector3: return player.global_position + beside, _limb_lands, 0.7)


func _limb_lands(at: Vector3) -> void:
	c12._shake(0.4, 0.05)
	_play("impact" if _streams.has("impact") else "clank", at, 2.0)
	_limb_t = maxf(_limb_t - 5.0, 0.0)                         # it draws back for the next one
	if _busy.get("fall", false) or _busy.get("lift", false) or ((player.global_position - at) * Vector3(1, 0, 1)).length() > 1.5:
		return                                                 # (it came down where they were)
	Sfx.play("hurt", player.global_position, 2.0)
	report["limb_hits"] = int(report.get("limb_hits", 0)) + 1
	player.damage(14.0, at)


## Beyond the doorway: the passage into the Veil. An enclosed, lightless space (nothing of the world above can show
## through) behind layers of dark mist that thicken with depth until nothing past the threshold can be seen.
const VEIL_BLACK := Color(0.012, 0.013, 0.016)
var veil_fog: Array = []


func _build_veil_passage() -> void:
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = VEIL_BLACK
	for b in [[Vector3(4.0, 3.6, 49.0), Vector3(0.3, 7.2, 18.0)], [Vector3(20.0, 3.6, 49.0), Vector3(0.3, 7.2, 18.0)],
			[Vector3(12.0, 3.6, 58.0), Vector3(16.3, 7.2, 0.3)], [Vector3(12.0, 7.2, 49.0), Vector3(16.3, 0.3, 18.0)],
			[Vector3(12.0, 0.02, 49.0), Vector3(16.0, 0.05, 18.0)]]:
		var body := _ubox("VeilShell", b[0], b[1], "stone", false)
		veil_shell.append(body)
		for m in body.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = black
	for i in 7:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(16.0, 7.2)
		q.mesh = qm
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.albedo_color = Color(0.035, 0.04, 0.045, minf(0.3 + i * 0.12, 0.97))
		q.material_override = fm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.add_child(q)
		q.global_position = UL(Vector3(12.0, 3.6, 40.8 + i * 1.1))
		veil_fog.append(q)


## The doorway opens, and three of them come out of the dark to see who did it: one along the floor, tapping; one feels its way up the door post; and the thick one, over the others, comes on until it hangs
## before the two of them, and stops, and listens. Then something goes by behind them, and they are snatched back. (Three stiff models used to slide up through the floor and rock from side to side.)
var veil_tentacles := 0                ## tests
var feelers: Array = []


func _veil_tentacles() -> void:
	for f in [["Low", Vector3(10.7, 0.35, 41.0), 0.62], ["High", Vector3(12.1, 2.2, 41.4), 1.0], ["Post", Vector3(13.4, 0.8, 41.0), 0.72]]:
		var v := VeilFeeler.out(world, "C13_Feeler" + String(f[0]), UL(f[1]), Vector3(0, 0, -1), f[2], U.y, U.y + 3.75)
		feelers.append(v)
		veil_tentacles += 1
	var low: VeilFeeler = feelers[0]
	var high: VeilFeeler = feelers[1]
	var post: VeilFeeler = feelers[2]
	low.quick = 1.5
	low.stray = 0.55
	low.goal = UL(Vector3(10.3, 0.2, 38.6))
	high.goal = UL(Vector3(12.1, 2.4, 41.0))
	post.goal = UL(Vector3(13.75, 0.6, 39.9))
	_play("deep", UL(Vector3(12.0, 1.0, 43.0)), 6.0)
	Sfx.bank_at("te_strike", UL(Vector3(10.6, 0.4, 40.0)), -4.0, 8.0)
	await get_tree().create_timer(0.7, false).timeout
	post.quick = 1.7
	post.stray = 0.22
	post.hook = -0.35
	post.goal = UL(Vector3(13.8, 1.7, 39.6))
	await get_tree().create_timer(0.7, false).timeout
	high.quick = 1.4
	high.stray = 0.3
	high.hook = 0.45
	high.goal = UL(Vector3(12.0, 2.5, 38.4))
	low.goal = UL(Vector3(11.2, 0.18, 37.0))
	_play("deep", UL(Vector3(12.0, 2.0, 40.0)), 2.0)
	await get_tree().create_timer(1.1, false).timeout
	post.goal = UL(Vector3(13.6, 2.7, 39.3))
	# the thick one comes down to the height of a face, a good way off, turned to them
	var to := (player.global_position - UL(Vector3(12.0, 0, 38.4))) * Vector3(1, 0, 1)
	high.quick = 1.8
	high.hook = -0.2
	high.goal = UL(Vector3(12.0, 1.5, 38.4)) + to.normalized() * clampf(to.length() - 3.4, 0.0, 2.6)


## They hear it before anybody does: not one of them moves. Then they are gone.
func _feelers_back() -> void:
	var fs: Array = feelers.filter(func(f): return is_instance_valid(f))
	feelers = []
	for f in fs:
		create_tween().tween_property(f, "still", 1.0, 0.25)
	await get_tree().create_timer(1.5, false).timeout
	for f in fs:
		if is_instance_valid(f):
			Sfx.bank_at("te_strike", f.limb.head, 0.0, 8.0)
			f.back(0.55)
			await get_tree().create_timer(0.16, false).timeout


func _mist_flow(at: Vector3, dir: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.0, 1.0, 4.0)
	p.direction = dir
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.4
	var m := QuadMesh.new()
	m.size = Vector2(1.2, 1.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(A + "01_Textures/Horror/T_Hor_GroundMistCorrupted.png")
	mat.albedo_color = Color(0.85, 0.86, 0.9, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.material = mat
	p.mesh = m
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	return p


func _flashlight_flicker(seconds: float) -> void:
	var fl := get_tree().get_first_node_in_group("veil_flashlight")
	var lights: Array = fl.find_children("*", "Light3D", true, false) if fl else []
	if lights.is_empty():
		return
	var e0: Array = lights.map(func(l): return (l as Light3D).light_energy)
	var t := 0.0
	while t < seconds:
		for i in lights.size():
			(lights[i] as Light3D).light_energy = e0[i] * (0.1 if randf() < 0.45 else 1.0)
		await get_tree().create_timer(0.09, false).timeout
		t += 0.09
	for i in lights.size():
		(lights[i] as Light3D).light_energy = e0[i]


# ------------------------------------------------------------------ scene 7: the collapse, the decision
func _collapse() -> void:
	if Game.has_flag("ch13_collapsed"):
		return
	_busy["fall"] = true
	_hold(true)
	var k := companion()
	(c9.follows[k] as VeilCompanionFollow).stop()
	var an: NpcAnimator = world.animators[k]
	an.set_mood("scared")
	# 1: the way they came in: the view is on it when it goes
	_play("deep", UL(COLLAPSE), 6.0)
	c12._shake(1.4, 0.04)
	Dialogue.say(_cid("c13_run"), false, true)
	world.npc_walk(k, UL(PINNED), 3.6)                         # the companion runs for the hole in the west wall
	await c8._turn_to(UL(COLLAPSE + Vector3(0, -0.4, 0)), 0.8)
	await _drop_collapse(false)
	c12._shake(0.7, 0.08)
	_play("clank", UL(COLLAPSE), 8.0)
	await get_tree().create_timer(0.7, false).timeout
	# 2: the companion, nearly there; the ceiling gives over their head
	var t := 0.0
	while t < 6.0 and an.is_walking() and _comp().global_position.distance_to(UL(PINNED)) > 0.5:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		_look(_comp().global_position + Vector3(0, 1.0, 0), dt)
	an.walk_to([])
	if _comp().global_position.distance_to(UL(PINNED)) > 1.6:      # (held up on the way: where they are is where it falls, unless that is out of reach)
		world.place_survivor(_comp(), UL(PINNED))
	var under_it := _comp().global_position
	joist.visible = true
	_busy["lift"] = true
	var down := Transform3D(Basis(Vector3.UP, 0.25), under_it + Vector3(0.0, 0.12, 0.45))
	joist.global_transform = Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 0.7), under_it + Vector3(0.3, 4.6, 0.3))
	_play("deep", under_it + Vector3(0, 4, 0), 4.0)
	await c8._turn_to(under_it + Vector3(0, 1.2, 0), 0.3)
	var tj := create_tween()
	tj.tween_property(joist, "global_transform", down, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.3, false).timeout
	an.set_downed("back")
	await get_tree().create_timer(0.14, false).timeout
	_play("clank", under_it, 9.0)
	Sfx.jumpscare("generic")
	c12._shake(0.8, 0.09)
	c12._dust()
	_pinned_light(under_it)
	_busy["lift"] = false
	Game.set_flag("ch13_collapsed")
	world.save_checkpoint("chapter14_decision")
	await c8._turn_to(under_it + Vector3(0, 0.4, 0), 0.4)
	await _say_now(_cid("c13_trapped"))
	# 3: and in the doorway something has started to feel its way in
	_limb_out()
	await c8._turn_to(UL(Vector3(12.0, 1.0, 38.0)), 0.7)
	Sfx.bank_at("te_strike", UL(DOORWAY), 5.0, 10.0)
	await get_tree().create_timer(1.3, false).timeout
	_busy["fall"] = false
	_hold(false)
	_refresh_prompts()
	_decide()


func _say_now(id: String) -> void:
	Dialogue.say(id, false, true)
	await Game.clock.frame
	while Dialogue.is_busy():
		await Game.clock.frame


func _look(at: Vector3, dt: float) -> void:
	var v: Vector3 = (at - player.camera.global_position).normalized()
	var q := 1.0 - exp(-6.0 * dt)
	player.set_yaw_pitch(lerp_angle(player.rotation.y, atan2(-v.x, -v.z), q), lerpf(player.head.rotation.x, clampf(asin(v.y), -0.7, 0.5), q))


func _pinned_light(at: Vector3) -> void:
	var l := c12._light(at + Vector3(0.4, 2.2, -0.6), 1.3, 6.0, Color(1.0, 0.86, 0.66)) as OmniLight3D
	l.name = "C13_PinnedLight"


func _in_view(p: Vector3) -> bool:
	var cam: Camera3D = world.get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(p) and c12._clear(cam.global_position - Vector3(0, 0.5, 0), p - Vector3(0, 0.5, 0))


func _drop_collapse(instant: bool) -> void:
	collapse_block.visible = true
	collapse_block.collision_layer = 1
	if instant:
		collapse_block.global_position = UL(COLLAPSE)
		return
	var tw := create_tween()
	tw.tween_property(collapse_block, "global_position", UL(COLLAPSE), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	c12._dust()


## The choice itself (mandatory: the panel stays until one is picked).
func _decide() -> void:
	if Game.has_flag("ch13_choice_made") or _busy.get("decide", false):
		return
	_busy["decide"] = true
	report["decision_runs"] += 1
	var k := companion()
	var i: int = -1
	while i < 0 and is_inside_tree():
		i = await p4.choice.ask("The passage is coming down.", ["Get the timber off %s" % k, "Save the evidence first"], player)
	if i == 0:
		await _help_companion(null)
	else:
		await _take_evidence(null)
	_busy["decide"] = false


func _help_companion(_b: Variant) -> void:
	if Game.has_flag("ch13_choice_made") or _busy.get("lift", false):
		return
	_busy["lift"] = true
	_hold(true)
	await _free_companion("LIFT IT OFF %s!" % companion().to_upper())
	if player.health <= 0.0:                              # (struck down over it: the last save takes over, nothing is written)
		_busy["lift"] = false
		return
	Game.set_flag("ch13_choice_help")
	st()["choice"] = "help"
	# it takes time in the mist: exposure rises; something in the packs is lost in the rubble
	st()["exposure"] = minf(exposure() + 30.0, 95.0)
	for item in ["water_bottle", "canned_food", "energy_snack", "chocolate_bar", "cola_bottle"]:
		if Game.has_item(item):
			Game.remove_item(item)
			st()["lost_item"] = item
			break
	if world.survivors:
		world.survivors.award("ch13_helped", {companion(): 5})
		world.survivors.remember(companion(), "helped_in_collapse")
	Game.set_flag("ch13_choice_made")
	_busy["lift"] = false
	c9._start_follow(companion())
	_hold(false)
	Dialogue.say(_cid("c13_helped"), false, true)
	_refresh_prompts()
	_guide()


## The player goes to them, gets both hands under it, and lifts: it comes up with the clicks, the one beneath pulls the leg out and gets up. It slips and has to be begun again; and the thing in the doorway
## does not wait (note #158: it used to go dark and be over).
func _free_companion(title: String) -> void:
	var k := companion()
	var an: NpcAnimator = world.animators[k]
	var at := _comp().global_position
	var side := at + Vector3(1.5, 0, 0.5)
	await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, side), at + Vector3(0, 0.3, 0), 3.4)
	_hold(true)
	var low := Transform3D(Basis(Vector3.UP, 0.25), at + Vector3(0.0, 0.12, 0.45))
	var high := Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, 0.42), at + Vector3(0.1, 0.75, 0.45))
	var won := false
	var tries := 0
	while not won and player.health > 0.0:
		tries += 1
		var creak := [0.0]
		won = await _heave(title, 11.0, 0.065, func(q: float, s: float):
			joist.global_transform = low.interpolate_with(high, q).translated(Vector3(sin(s * 27.0) * 0.008, 0, 0))
			player.camera.v_offset = lerpf(player.camera.v_offset, -0.55 + 0.35 * q, 0.1)
			_look(at + Vector3(0, 0.35 + 0.3 * q, 0.2), get_process_delta_time())
			if s - float(creak[0]) > 0.9:
				creak[0] = s
				_play("scrape", at, -2.0))
		if not won:
			joist.global_transform = low
			_play("clank", at, 5.0)
			Sfx.play("hurt", at, -4.0)
			player.hurt_in_scene(10.0, at)
	report["lift_tries"] = tries
	# up, and out from under it
	an.set_downed("")
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_property(joist, "global_transform", Transform3D(Basis(Vector3.UP, 1.2), at + Vector3(1.3, 0.0, 1.5)), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(player.camera, "v_offset", 0.0, 0.3)
	if tw.is_running():
		await tw.finished
	_play("clank", at, 5.0)
	# on to hands and knees, a foot under them, up (game/animation/get_up.gd): seen to the end, with nothing striking at them
	_busy["fall"] = true
	var up := 0.0
	while an.getting_up() and up < 4.0:
		await Game.clock.frame
		up += get_process_delta_time()
		_look(_comp().global_position + Vector3(0, 0.5 + 0.8 * clampf(up / 2.5, 0.0, 1.0), 0), get_process_delta_time())
	_busy["fall"] = false


func _take_evidence(_b: Variant) -> void:
	if Game.has_flag("ch13_choice_made"):
		return
	if _busy.get("lift", false):
		return
	Game.set_flag("ch13_choice_evidence")
	st()["choice"] = "evidence"
	_hold(true)
	await VeilSceneWalk.lead(world, VeilSceneWalk.way(world, UL(EVIDENCE + Vector3(-0.2, 0, -1.0))), UL(EVIDENCE), 3.4)
	_hold(true)
	await c8._turn_to(UL(EVIDENCE), 0.4)
	if not Game.has_item("ancient_rubbing"):
		Game.add_item("ancient_rubbing")
	Sfx.play("pickup", player.global_position, -4.0)
	var ev := world.get_node_or_null("C13_Evidence")
	if ev:
		ev.visible = false
	# meanwhile more of it has come down on the companion: hurt (not killed), and they saw who came first; and it still has to be lifted
	var at := _comp().global_position
	_play("deep", at + Vector3(0, 2.0, 0), 6.0)
	_play("clank", at, 6.0)
	c12._shake(0.6, 0.05)
	c12._dust()
	Sfx.play("hurt", at, 2.0)
	await c8._turn_to(at + Vector3(0, 0.4, 0), 0.5)
	_busy["lift"] = true
	await _free_companion("LIFT IT OFF %s!" % companion().to_upper())
	if player.health <= 0.0:                              # (struck down over it: the last save takes over, nothing is written)
		_busy["lift"] = false
		return
	Game.set_flag("ch13_choice_made")
	_busy["lift"] = false
	if world.survivors:
		world.survivors.set_health(companion(), "injured")
		world.survivors.award("ch13_evidence_first", {companion(): -10})
		world.survivors.remember(companion(), "left_in_collapse")
	c9._start_follow(companion())
	_hold(false)
	Dialogue.say(_cid("c13_hurt"), false, true)
	_slow_companion()
	_refresh_prompts()
	_guide()


func _slow_companion() -> void:
	var f: VeilCompanionFollow = c9.follows[companion()]
	f.walk_speed = 1.5
	f.run_speed = 3.4
	var a = world.animators.get(companion())
	if a:
		a.set_mood("scared")


# ------------------------------------------------------------------ scene 8: out, the district in the mist, back
func _use_crawl(_b: Node) -> void:
	if not Game.has_flag("ch13_choice_made") or Game.has_flag("ch13_out_of_passage") or _busy.get("crawl", false):
		return
	_busy["crawl"] = true
	_hold(true)
	# up the red rungs, hand over hand, toward the light; dark; and out of the manhole in the yard
	await VeilSceneWalk.lead(world, [UL(LADDER + Vector3(0.42, 0, 0))], UL(LADDER + Vector3(-0.1, 2.4, 0)), 1.8)
	_hold(true)
	player.set_physics_process(false)
	var y0: float = player.global_position.y
	var t := 0.0
	while t < 2.6:
		await Game.clock.frame
		var dt := get_process_delta_time()
		if int(t / 0.55) != int((t + dt) / 0.55):
			_play("clank", player.global_position + Vector3(0, 1, 0), -14.0)
			Sfx.play("step", player.global_position, -4.0, 1.3)
		t += dt
		player.global_position.y = y0 + 2.6 * (t / 2.6) + sin(t * TAU / 1.1) * 0.05
		_look(player.camera.global_position + Vector3(-0.5, 0.75, 0), dt)
	Game.set_flag("ch13_out_of_passage")
	var out := D(DRAIN + Vector3(0.0, 0.15, -1.9))
	await hud.fade_to(1.0, 0.4)
	player.set_physics_process(true)
	await c12._move_through(out, D_YAW + PI, out + Basis(Vector3.UP, D_YAW) * Vector3(1.3, 0.0, 0.4), companion())
	Sfx.play("door_close", D(DRAIN), 3.0, 0.5)
	_set_fog(true, 1.0)
	hud.location_caption("THE MIST IS SPREADING", 2.4)
	_busy["crawl"] = false
	_refresh_prompts()
	_guide()
	_home_chase(false)


# ------------------------------------------------------------------ the way home: 111 m with the Shellcrawler behind (game/encounters/beast_chase.gd)
## It never went away: it comes the length of the yard as they stand at the manhole, through the gate and down the whole street, throws a car after them, and stops dead at the main road, where something
## bigger is walking.
const HOME_START := Vector3(-5.6, 0.15, 46.2)
var chase: Node


func _home_way() -> Array:
	var y: float = D(Vector3.ZERO).y + 0.15
	var out: Array = []
	for p in [Vector3(1.6, 0, 69.5), Vector3(1.2, 0, 53.5), Vector3(0.0, 0, 46.4), Vector3(0.0, 0, 38.0), Vector3(0.0, 0, 4.0)]:
		out.append(D(p))
	out.append_array([Vector3(-121.0, y, 31.0), Vector3(-114.0, y, 18.0), Vector3(-104.0, y, 2.0), Vector3(-97.5, y, 2.4)])
	return out


func _home_chase(restoring: bool) -> void:
	if not Game.has_flag("ch13_out_of_passage") or Game.has_flag("ch13_returned") or Game.has_flag("ch13_run_done") or _busy.get("run", false):
		return
	_busy["run"] = true
	var start := D(HOME_START)
	var p := player.global_position
	if restoring and p.y > -5.0 and p.distance_to(start) > 34.0 and not Game.has_flag("ch13_run_started"):
		Game.set_flag("ch13_run_done")                      # (an older save, already on the way home)
		_busy["run"] = false
		return
	_hold(true)
	var k := companion()
	var f: VeilCompanionFollow = c9.follows[k]
	if restoring:
		await hud.fade_to(1.0, 0.2)
		player.global_position = start
		player.set_yaw_pitch(D_YAW, 0.0)
		world.place_survivor(_comp(), D(HOME_START + Vector3(1.4, 0.0, -0.4)))
		await get_tree().create_timer(0.3, false).timeout
		await hud.fade_to(0.0, 0.6)
	else:
		await VeilSceneWalk.lead(world, [start], Vector3.INF, 1.8)
	_hold(true)
	if not Game.has_flag("ch13_run_started"):
		Game.set_flag("ch13_run_started")
		world.save_checkpoint("chapter14_run")
	f.stop()
	_play("scrape", D(CRAB_LANE[1]), 4.0)
	await get_tree().create_timer(0.7, false).timeout
	var way := _home_way()
	_spawn_crab(true)
	crab.set_meta("hidden", false)
	crab.global_position = Vector3(way[0].x, crab.global_position.y, way[0].z)
	crab.rotation.y = atan2(way[1].x - way[0].x, way[1].z - way[0].z)
	var eye := c12._light(D(Vector3(-0.5, 3.4, 57.0)), 0.0, 14.0, Color(0.82, 0.88, 1.0)) as OmniLight3D
	create_tween().tween_property(eye, "light_energy", 1.5, 0.5)
	await c8._turn_to(crab.global_position + Vector3(0, 1.0, 0), 0.55)
	Sfx.jumpscare("burst")
	_crab_play("Crawl_Forward")
	Dialogue.say(_cid("c13_home_run"), false, true)
	var go := (way[1] - way[0]) as Vector3
	var t := 0.0
	while t < 1.7:                                          # it comes: over the yard, straight at them
		await Game.clock.frame
		var dt := minf(get_process_delta_time(), 0.05)
		t += dt
		crab.global_position += go.normalized() * lerpf(3.0, 6.5, t / 1.7) * dt
		_look(crab.global_position + Vector3(0, 1.0, 0), dt)
	chase = preload("res://game/encounters/beast_chase.gd").new()
	chase.name = "BeastChase"
	add_child(chase)
	chase._build(way)
	await c8._turn_to(D(Vector3(0.0, 1.4, 38.0)), 0.35)
	_hold(false)
	_hint("RUN!  Through the gate, down the street. Don't stop.")
	Sfx.play_music("res://game/audio/score/crab.ogg", true, -5.0, 0.4)
	create_tween().tween_property(eye, "light_energy", 0.0, 3.0)
	var r: Dictionary = await chase.run(world, crab, way, {"play": _crab_play, "hit": func(): _play("claw", crab.global_position, 0.0), "ally": world.animators[k], "events": [
		{"at": chase.project(D(Vector3(0, 0, 36.0))), "call": _gate_smashed},
		{"at": chase.project(D(Vector3(0, 0, 25.5))), "call": _car_thrown},
		{"at": chase.project(D(Vector3(0, 0, 12.0))), "call": func(): Dialogue.say(_cid("c13_home_on"), false, true)}]})
	report["home"] = r
	if player.health <= 0.0:
		return                                              # YOU DIED: RETRY begins at the manhole
	Game.set_flag("ch13_run_done")
	_hint("")
	# at the main road it stops: something bigger is walking, out there
	_crab_play("Defend")
	for i in 3:
		Sfx.play("colossus_step", player.global_position + Vector3(-46.0, 0, -20.0), 6.0 - i, 0.55)
		world._shake(player.camera, 0.6, 0.045 - 0.01 * i)
		if i == 0:
			Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 2.5)
			f.start()
		await get_tree().create_timer(1.3, false).timeout
		if i == 1:
			Dialogue.say(_cid("c13_home_stopped"), false, true)
			if is_instance_valid(crab):
				chase.leave(_crab_play)
	_busy["run"] = false
	_guide()


## As it comes through: the gate takes the blow.
func _gate_smashed() -> void:
	await get_tree().create_timer(0.8, false).timeout
	Sfx.play("impact", D(Vector3(0, 1.5, WALL_Z)), 8.0, 0.6)
	_play("claw", D(Vector3(0, 1.0, WALL_Z)), 1.0)
	world._shake(player.camera, 0.5, 0.05)


## The pickup by the kerb goes over their heads and comes down in the street ahead, on the right: the left stays free.
const CAR_LANDS := Vector3(3.1, 0.0, 9.0)


func _car_thrown() -> void:
	var car := world.find_child("C13_VEH_Pickup_Abandoned", true, false) as Node3D
	if car == null or report.get("thrown", false):
		return
	report["thrown"] = true
	var bodies: Array = car.find_children("*", "StaticBody3D", true, false)
	if car is StaticBody3D:
		bodies.append(car)
	var layers: Array = bodies.map(func(b): return b.collision_layer)
	for b in bodies:
		b.collision_layer = 0
	Sfx.play("impact", car.global_position, 8.0, 0.7)
	var a := car.global_position
	var b := D(CAR_LANDS)
	b.y = a.y
	var q0 := car.global_basis
	var axis := (b - a).cross(Vector3.UP).normalized()
	var t := 0.0
	while t < 1.15 and is_instance_valid(car):
		await Game.clock.frame
		t = minf(t + get_process_delta_time(), 1.15)
		var k := t / 1.15
		car.global_position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 5.2, 0)
		car.global_basis = Basis(axis, -TAU * k) * q0
	if not is_instance_valid(car):
		return
	car.global_basis = q0
	Sfx.play("impact", b, 10.0, 0.5)
	Sfx.play("colossus_step", b, 2.0, 1.2)
	world._shake(player.camera, 0.6, 0.06)
	# nobody is ever shut inside it
	while is_instance_valid(car) and ((player.global_position - b) * Vector3(1, 0, 1)).length() < 3.4 and absf(player.global_position.x - b.x) < 1.6:
		await Game.clock.tick
	for i in bodies.size():
		if is_instance_valid(bodies[i]):
			bodies[i].collision_layer = layers[i]


func _escape_tick() -> void:
	if not Game.has_flag("ch13_out_of_passage") or Game.has_flag("ch13_returned"):
		return
	var p := player.global_position
	if randf() < 0.04:
		var a := randf() * TAU
		_play("skitter", p + Vector3(cos(a), 0.5, sin(a)) * 22.0, -8.0)
	if c10.inside_room(player) and not _busy.get("return", false):
		_return_home()


func _return_home() -> void:
	_busy["return"] = true
	Game.set_flag("ch13_returned")
	_set_fog(false)
	for s in skitters:
		if is_instance_valid(s["node"]):
			s["node"].queue_free()
	skitters.clear()
	var k := companion()
	(c9.follows[k] as VeilCompanionFollow).stop()
	if crab and is_instance_valid(crab):
		crab.queue_free()
		crab = null
	world.npc_walk(k, c10.hl(c10.SPOTS[k]), 1.4)
	world.save_checkpoint("chapter14_return")
	await get_tree().create_timer(1.5, false).timeout
	if k == "Eddie":
		await c9._talk_group("c13_return", [_node("Ruth"), _node("Eddie")])
	else:
		await c9._talk_group("c13_return_other", [_node("Eddie"), _comp()])
	var ex := "c13_explain_" + String(st().get("choice", "help"))
	await c9._talk_group(ex + ("_alt" if k == "Ruth" else ""), [_node("Eddie" if k == "Ruth" or not VeilWho.rs() else "Ruth")])       # (Ruth does not ask about what she saw herself)
	_settle_group()
	_busy["return"] = false
	_night()


## Anyone who ended the walk back below their spot's floor (the mill house's basement stair opening lies close to
## Eddie's spot) is put back on it (the same safe placement the house uses on load).
var settled := 0                       ## tests


func _settle_group() -> void:
	for k in c10.group():
		var n := _node(k)
		var want: Vector3 = c10.hl(c10.SPOTS[k])
		if n.visible and n.global_position.y < want.y - 0.3:
			world.place_survivor(n, want)
			var a = world.animators.get(k)
			if a:
				a.face_towards(c10.hl(Vector3(0.0, 1.5, 6.0)))
			settled += 1


# ------------------------------------------------------------------ scene 9: late that night, the window
func _night() -> void:
	if Game.has_flag("chapter_13_complete") or _busy.get("night", false):
		return
	_busy["night"] = true
	report["ending_runs"] += 1
	_hold(true)
	await hud.fade_to(1.0, 1.2)
	st()["exposure"] = 0.0
	_apply_exposure(0.0)
	# (note #162) the player alone at the window; the one who was down there with them comes to stand beside; the others are asleep, away from it, and nobody is in the picture who is not in the scene
	c10._place_inside()
	c10.shut_doors()
	player.global_position = c10.hl(NIGHT_PLAYER)
	player.velocity = Vector3.ZERO
	var k := companion()
	for o in c10.group():
		if o != k:
			world.place_survivor(_node(o), c10.hl(NIGHT_REST[o]))
	if c12.noah.noah != null and is_instance_valid(c12.noah.noah):
		c12.noah.noah.global_position = c10._hfloor(NIGHT_REST["Noah"])       # (behind black)
	world.place_survivor(_comp(), c10.hl(NIGHT_BESIDE))
	world.animators[k].face_towards(c10.hl(c10.WINDOW))
	night_light = c12._light(NIGHT_LIGHT, 0.0, 40.0, Color(1.0, 0.85, 0.6))
	var wv: Vector3 = c10.hl(c10.WINDOW) - player.camera.global_position
	player.set_yaw_pitch(atan2(-wv.x, -wv.z), 0.0)
	hud.location_caption("LATE THAT NIGHT", 2.2)
	Sfx.stop_ambience()
	await get_tree().create_timer(1.2, false).timeout
	await hud.fade_to(0.0, 1.2)
	_play("deep", NIGHT_LIGHT + Vector3(0, -2, 0), 6.0)
	await c8._turn_to(c10.hl(c10.WINDOW) + (c10.hl(c10.WINDOW) - player.camera.global_position).normalized() * 30.0, 2.4)
	var cam: Camera3D = player.camera
	var fov0 := cam.fov
	_set_fog(true, 0.4)
	for i in 6:
		night_light.light_energy = 2.4 if i % 2 == 0 else 0.2
		await get_tree().create_timer(0.25, false).timeout
	var roll: CPUParticles3D = _mist_flow(NIGHT_LIGHT.lerp(c10.hl(c10.WINDOW), 0.5) + Vector3(0, -2.5, 0), (c10.hl(c10.WINDOW) - NIGHT_LIGHT).normalized())
	roll.emission_box_extents = Vector3(14.0, 1.0, 10.0)
	var tz := create_tween()
	tz.tween_property(cam, "fov", fov0 * 0.75, 3.0).set_trans(Tween.TRANS_SINE)
	_play("deep", NIGHT_LIGHT + Vector3(20, 0, -10), 2.0)
	await tz.finished
	# one steady look at the one beside, for the few words there are; then the window again, and dark
	var tn := create_tween()
	tn.tween_property(cam, "fov", fov0 * 0.92, 0.8)
	world.animators[k].face_towards(player.global_position)
	await c8._turn_to(_comp().global_position + Vector3(0, 1.45, 0), 1.0)
	await _say_now(_cid("c13_night"))
	await c8._turn_to(c10.hl(c10.WINDOW) + (c10.hl(c10.WINDOW) - player.camera.global_position).normalized() * 30.0, 1.2)
	Dialogue.say("c13_ready", false, true)
	while Dialogue.is_busy():
		await Game.clock.frame
	await hud.fade_to(1.0, 1.6)
	cam.fov = fov0
	report["ending_fov_restored"] = absf(cam.fov - fov0) < 0.01
	roll.queue_free()
	_set_fog(false)
	night_light.light_energy = 0.0
	Game.set_flag("chapter_13_complete")             # Chapter 15 is NOT started here
	st()["completed"] = {"roster": group(), "companion": k, "choice": st().get("choice", ""), "evidence": Game.has_item("ancient_rubbing")}
	world.save_checkpoint("chapter14_end")
	await hud.chapter_complete(CHAPTER)
	Sfx.start_ambience()
	_busy["night"] = false
	_guide()
	_start_chapter14(false)                          # displayed Chapter 15 starts in the same house, at dawn


## The next chapter (displayed CHAPTER 15 "The Last Shelter", internally chapter14.gd).
var chapter14: Node
func _start_chapter14(restoring: bool) -> void:
	if chapter14 != null:
		return
	chapter14 = load("res://game/world/chapter14.gd").new()
	chapter14.name = "Chapter14"
	add_child(chapter14)
	chapter14.begin(world, self, restoring)


# ------------------------------------------------------------------ helpers, per tick
func _hint(t: String) -> void:
	c10._hint(t)


func _hold(on: bool) -> void:
	player.set("controls_enabled", not on)
	player.velocity = Vector3.ZERO


func _play(id: String, at: Vector3, db := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _streams[id]
	p.volume_db = db
	p.unit_size = 16.0
	p.max_distance = 120.0
	world.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _physics_process(delta: float) -> void:
	_limb_tick(delta)


func _process(delta: float) -> void:
	if world == null:
		return
	_skitter_tick(delta)
	_exposure_tick(delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.2
	if its.has("npc_Eddie") and chapter14 == null:
		var talk: bool = Game.has_flag("ch13_started") and not Game.has_flag("ch13_set_out") and not _busy.get("talk", false) \
			and not _busy.get("prep", false) and not _busy.get("opening", false)
		_set_prompt("npc_Eddie", "[E] Talk" if talk else "")
	_journey_tick()
	# the courtyard: it shows itself once the player is through the gate
	if crab and is_instance_valid(crab) and crab.get_meta("hidden", false) and not _busy.get("crab", false) and not Dialogue.is_busy() \
			and not world.conversing:
		var dl := Basis(Vector3.UP, D_YAW).inverse() * (player.global_position - D_ORIGIN)
		if dl.z > WALL_Z + 3.0 and player.global_position.y > -10.0:
			_crab_reveal()
	_passage_tick()
	_escape_tick()
	if not _busy.get("mist", false) and not _busy.get("night", false) and not _busy.get("crab", false):
		_guide()
