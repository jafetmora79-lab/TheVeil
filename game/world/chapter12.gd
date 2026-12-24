extends Node
class_name VeilChapter12
## THE VEIL - displayed CHAPTER 13 "The Truth Beneath Greyhaven" (internal ids keep the file numbering: chapter12.gd,
## flags ch12_*, chapter_12_complete). Starts right after "The Farm Road" (flag chapter_11_complete), created by
## chapter11.gd. State: story flags + Game.world_state["ch12"].
##
## Back at the mill-worker house (No Safe Road's refuge, before dawn): the symbol on Noah's message is also on an old
## municipal utility map Eddie found (Marcus's lines only if he survived) -> prepare (a supply summary; Eddie comes
## along, the others stay) -> across the road to the old maintenance station (a small public-works block on the
## field south of the road; a flickering streetlight, distant metal sounds) -> inside (the station's own interior,
## built below the field: office, corridor, storage, control room, access chamber): a worker's radio, an inspection
## report, a maintenance log, an old map of the passages -> the main fuse from the storage locker, the control
## room panel: limited power (lights, a sound from below) -> the access door, a ramp down to the service tunnels
## (pipes, drips, mist on the floor, scratches on the walls), a locker (a battery, painkillers) -> the sealed
## chamber: older stonework behind the concrete, the symbol carved again and again, an ancient sealed passage ->
## the records; scratching in the service shaft; a Skitter comes out through the vent grate -> the run back up,
## the access door shut -> the sound from below (first person; nothing shown) -> take the supplies or leave now ->
## back to the mill house -> the map -> "CHAPTER 13 COMPLETE". Chapter 14 is not started.

const STATE := "ch12"
const CHAPTER := 13
const SKITTER_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Skitter.tscn"
const HOUND_PATH := "res://THE_VEIL_ASSETS_V2/07_Creatures/Godot_Scenes/CRT_Hound.tscn"
const HOUND_AI := preload("res://game/enemies/hound_ai.gd")
const A := "res://THE_VEIL_ASSETS_V2/"
# ---- the world: the station stands on the field south of the main road, across from the mill-worker house
const STATION := Vector3(-80.0, 0.0, -28.0)           # building centre (x -84..-76, z -31..-25), door on the north face
const STATION_DOOR := Vector3(-80.0, 1.2, -24.85)
const OUTSIDE_SPOT := Vector3(-80.0, 0.15, -23.4)
const ROUTE := [Vector3(-91.4, 0.2, 9.0), Vector3(-88.0, 0.2, 0.0), Vector3(-82.0, 0.2, -12.0), Vector3(-80.0, 0.2, -22.0)]
const STREETLIGHTS := [Vector3(-86.5, 0.0, -5.5), Vector3(-74.5, 0.0, -23.0)]
const HURRY_PROPS := [["09_Horror_Atmosphere/Abandoned_Props/ABN_PersonalBelongings.tscn", Vector3(-84.5, 0.0, -9.0), 0.6],
	["09_Horror_Atmosphere/Abandoned_Props/ABN_FallenBicycle.glb", Vector3(-81.2, 0.0, -16.5), 2.1],
	["09_Horror_Atmosphere/Abandoned_Props/ABN_ScatteredPapers.glb", Vector3(-78.6, 0.0, -21.0), 0.0]]
# ---- the station's interior (facility-local, origin FAC; the upper floor is y 0, the tunnels y -6)
const FAC := Vector3(-80.0, -40.0, -28.0)
const ENTRY := Vector3(0.0, 0.1, 1.5)
const EXIT_DOOR := Vector3(0.0, 1.2, 0.2)
const LOCKER := Vector3(-6.4, 0.0, 12.0)
const PANEL := Vector3(6.55, 0.0, 12.0)
const ACCESS := Vector3(0.0, 1.3, 28.0)
const DOOR_BUTTON := Vector3(-1.75, 1.2, 26.95)       # the yellow post on the right of the access door
const FUSE_BOX := Vector3(6.73, 1.45, 13.65)          # on the wall beside the power cabinet
const CABINET := Vector3(2.55, 0.0, 26.2)
const LOW_LOCKER := Vector3(-0.85, -6.0, 48.0)
const SEAL := Vector3(16.0, -4.8, 61.0)
const RECORDS := Vector3(20.0, -6.0, 56.0)
const VENT := Vector3(24.0, -5.5, 64.7)
const SKITTER_DEN := Vector3(25.9, -6.0, 64.7)
const MARKS := Vector3(8.0, -4.6, 59.95)
const CHASE := [Vector3(22.6, -6.0, 64.4), Vector3(19.0, -6.0, 61.4), Vector3(16.0, -6.0, 61.0), Vector3(0.0, -6.0, 61.0),
	Vector3(0.0, -6.0, 40.2), Vector3(0.0, 0.0, 28.5), Vector3(0.0, 0.0, 26.0)]
const RECORDS_STAND := Vector3(20.0, -5.95, 57.7)      # where the player took the records: a retry of the chase begins here
const EDDIE_RUN := [Vector3(16.6, -6.0, 61.0), Vector3(0.0, -6.0, 61.0), Vector3(0.0, -6.0, 40.5), Vector3(0.0, 0.0, 28.0),
	Vector3(-1.6, 0.0, 24.0)]
const CLUES := {"radio": [Vector3(2.7, 1.15, 2.2), "Examine the Radio"], "report": [Vector3(2.7, 1.1, 3.8), "Read the Inspection Report"],
	"log": [Vector3(-6.3, 1.0, 14.3), "Read the Maintenance Log"], "map": [Vector3(4.0, 1.0, 14.3), "Examine the Old Map"],
	"marks": [MARKS + Vector3(0, 0, 0.3), "Examine the Markings"], "stone": [Vector3(20.0, -4.6, 66.7), "Examine the Stonework"]}
# ---- the mill-worker house (house-local, chapter10.gd): where the map is spread on the floor
const MAP_SPOT := Vector3(0.3, 0.63, 6.0)

var world: Node
var c11: Node
var c10: Node
var c9: Node
var c8: Node
var p4: Node
var player: Node3D
var hud: Node
var fac: Node3D
var its := {}
var lights: Array = []
var low_lights: Array = []
var access_door: Node3D
var seal_door: Node3D
var grate: Node3D
var records_prop: Node3D
var map_prop: Node3D
var skitter: Node3D                         ## the first of the pack (skitter_pack.gd)
var pack: Node
var hound: Node3D
var street_lamps: Array = []
var report := {"chase_runs": 0, "hits": 0, "below_runs": 0, "ending_runs": 0, "skitter_max_step": 0.0, "power_runs": 0}
var _busy := {}
var _tick := 0.0
var _route_i := 0
var _noise_t := 8.0
var _drip_t := 3.0
var _flicker_t := 0.0
var _streams := {}
var _mats := {}
var noah: Node                              ## the Noah rescue (13.0)
const SPREAD_MAP := preload("res://game/world/spread_map.gd")
const PACK := preload("res://game/enemies/skitter_pack.gd")
const NOAH := preload("res://game/world/chapter12_noah.gd")


func begin(w: Node, chapter11: Node, restoring: bool) -> void:
	world = w
	c11 = chapter11
	c10 = c11.c10
	c9 = c11.c9
	c8 = c11.c8
	p4 = c11.p4
	player = w.player
	hud = w.hud
	if not Game.world_state.has(STATE):
		Game.world_state[STATE] = {"roster": group(), "companion": "Eddie", "expedition": "story", "clues": {}}
	_streams["clank"] = Sfx._make(1.1, func(t, i): return (sin(TAU * 410.0 * t) * 0.4 + sin(TAU * 655.0 * t) * 0.3 + Sfx._noise(i) * 0.2) * exp(-t * 5.0))
	_streams["scratch"] = Sfx._make(1.4, func(t, i): return Sfx._noise(i) * 0.5 * (0.5 + 0.5 * sin(TAU * 11.0 * t)) * minf(t * 6.0, 1.0) * minf((1.4 - t) * 5.0, 1.0))
	_streams["below"] = Sfx._make(5.0, func(t, i): return (sin(TAU * 22.0 * t) * 0.7 + sin(TAU * 33.0 * t + sin(t * 2.0)) * 0.45 + Sfx._noise(i) * 0.1) * minf(t * 0.8, 1.0) * exp(-maxf(t - 3.4, 0.0) * 2.0))
	_streams["hum"] = Sfx._make(2.0, func(t, i): return sin(TAU * 60.0 * t) * 0.12 + sin(TAU * 120.0 * t) * 0.05, true)
	_build_exterior()
	_build_facility()
	noah = NOAH.new()                                  # 13.0: the Noah rescue (chapter12_noah.gd)
	noah.name = "NoahRescue"
	add_child(noah)
	noah.setup(self)
	var it: Interactable = p4.its.get("npc_Eddie")
	if it:
		it.used.connect(_talk)
		its["npc_Eddie"] = it
	var fresh := not Game.has_flag("ch12_started")
	if fresh:
		Game.set_flag("ch12_started")
		_opening.call_deferred()
	else:
		_apply()
		noah.restore.call_deferred()
		if Game.has_flag("chapter_12_complete"):
			_start_chapter13.call_deferred(true)
	Game.refresh_objective()


func st() -> Dictionary:
	return Game.world_state[STATE]


func L(p: Vector3) -> Vector3:
	return FAC + p


func alive() -> bool:
	return c10.alive()


func group() -> Array:
	return c10.group()


func _node(k: String) -> Node3D:
	return c10._node(k)


## The companion for the story expedition: Eddie (never lost in the story so far); Ruth if he ever is not here.
func companion() -> String:
	var k := String(st().get("companion", "Eddie"))
	return k if k in group() else "Ruth"


func _comp() -> Node3D:
	return _node(companion())


# ------------------------------------------------------------------ building (simple boxes, existing textures)
func _mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.roughness = 0.95
	match key:
		"concrete":
			m.albedo_texture = load(A + "01_Textures/Architecture/T_Arch_ConcreteFoundation.png")
			m.uv1_scale = Vector3.ONE * 0.4
		"damp":
			m.albedo_texture = load(A + "01_Textures/Horror/T_Hor_DampWall.png")
			m.uv1_scale = Vector3.ONE * 0.35
		"stone":
			m.albedo_texture = load(A + "01_Textures/Architecture/T_Arch_BrickWeatheredBrown.png")
			m.albedo_color = Color(0.62, 0.6, 0.55)
			m.uv1_scale = Vector3.ONE * 0.5
		"grime":
			m.albedo_texture = load(A + "01_Textures/Horror/T_Hor_GrimeAbandoned.png")
			m.uv1_scale = Vector3.ONE * 0.3
		"steel":
			m.albedo_color = Color(0.33, 0.35, 0.34)
			m.metallic = 0.4
			m.roughness = 0.7
		"rust":
			m.albedo_color = Color(0.36, 0.22, 0.15)
			m.roughness = 0.9
		"pipe":
			m.albedo_color = Color(0.28, 0.3, 0.27)
			m.metallic = 0.3
	_mats[key] = m
	return m


## A solid box (mesh + collision on layer 1). `at` is the centre in `frame`-less world space.
func _box(parent: Node3D, n: String, at: Vector3, size: Vector3, mat: String, collide := true, basis := Basis()) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = n
	b.collision_layer = 1 if collide else 0
	parent.add_child(b)
	b.global_transform = Transform3D(basis, at)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size + Vector3(0.06, 0.06 if size.y > 0.5 else 0.0, 0.06)      # (neighbouring boxes overlap a hair: no light-gap seams between walls, floors and roofs)
	mi.mesh = bm
	mi.material_override = _mat(mat)
	b.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		b.add_child(cs)
	return b


## Wall along x (z = const) from x0 to x1, floor y0, height h (facility-local). The walls, floors and ceilings here are what is walked on and run into; what is SEEN is the place built round them
## (game/prototypes/places/station.glb, make_places.py): change both together.
func _wz(z: float, x0: float, x1: float, y0: float, h: float, mat := "concrete") -> void:
	VeilPlaces.undraw(_box(fac, "Wall", L(Vector3((x0 + x1) * 0.5, y0 + h * 0.5, z)), Vector3(absf(x1 - x0), h, 0.3), mat))


func _wx(x: float, z0: float, z1: float, y0: float, h: float, mat := "concrete") -> void:
	VeilPlaces.undraw(_box(fac, "Wall", L(Vector3(x, y0 + h * 0.5, (z0 + z1) * 0.5)), Vector3(0.3, h, absf(z1 - z0)), mat))


func _slab(x0: float, x1: float, z0: float, z1: float, y: float, mat := "concrete") -> void:
	VeilPlaces.undraw(_box(fac, "Slab", L(Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)), Vector3(x1 - x0, 0.3, z1 - z0), mat))


func _prop(path: String, n: String, at: Vector3, yaw: float, scale := 1.0) -> Node3D:
	var ps := load(A + path) as PackedScene
	if ps == null:
		return null
	var o := ps.instantiate() as Node3D
	o.name = n
	world.add_child(o)
	o.global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at)
	return o


func _light(at: Vector3, energy: float, rng: float, col := Color(1.0, 0.9, 0.75)) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	world.add_child(l)
	l.global_position = at
	return l


func _spot(n: String, at: Vector3, size: Vector3, cb: Callable) -> Interactable:
	return c10._spot(n, at, size, cb)


func _set_prompt(k: String, t: String) -> void:
	var it: Interactable = its.get(k)
	if it:
		it.prompt_text = t
		it.collision_layer = 8 if t != "" else 0


## The symbol (Noah's message, the utility map, the carvings): a ring crossed by a stem with two hooked branches.
static func symbol_image(size: int, ink: Color, paper: Color) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(paper)
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var p := Vector2(x, y) - c
			var r := p.length() / (size * 0.5)
			var on := absf(r - 0.72) < 0.07
			on = on or (absf(p.x) < size * 0.035 and absf(p.y) < size * 0.42)
			for s in [-1.0, 1.0]:
				var q := p - Vector2(0, -size * 0.12)
				if absf(q.y + s * q.x * 0.9) < size * 0.035 and q.x * s > 0 and q.x * s < size * 0.26:
					on = true
			if on:
				img.set_pixel(x, y, ink)
	return img


func _decal(at: Vector3, normal: Vector3, size: float, ink: Color, paper := Color(0, 0, 0, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(symbol_image(48, ink, paper))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	world.add_child(mi)
	mi.global_position = at
	if absf(normal.y) > 0.9:
		mi.rotation = Vector3(-PI * 0.5, 0, 0)
	else:
		mi.look_at(at - normal, Vector3.UP)
	return mi


func _build_exterior() -> void:
	var ext := Node3D.new()
	ext.name = "C12_Station"
	world.add_child(ext)
	var s := STATION
	VeilPlaces.put(ext, "station_ext", Transform3D(Basis(), s))
	var sign := Label3D.new()
	sign.text = "GREYHAVEN PUBLIC WORKS\nMAINTENANCE STATION 3"
	sign.font_size = 28
	sign.pixel_size = 0.0058
	sign.modulate = Color(0.86, 0.84, 0.74)
	ext.add_child(sign)
	# the door is on the building's +z face: the sign faces +z (where the player stands), just proud of the door -
	# it used to be turned away and set behind the door, so it read backwards through it
	sign.double_sided = false
	sign.global_transform = Transform3D(Basis(), STATION_DOOR + Vector3(0, 1.52, 0.01))
	_light(STATION_DOOR + Vector3(0.95, 0.75, 0.5), 0.7, 6.0, Color(1.0, 0.85, 0.6))
	_decal(STATION_DOOR + Vector3(1.55, 0.1, -0.13), Vector3(0, 0, -1), 0.45, Color(0.12, 0.1, 0.09))
	_prop("02_Town/Utilities/UT_Transformer_PadMount.glb", "C12_Transformer", s + Vector3(5.5, 0.0, 1.0), PI * 0.5)
	_prop("02_Town/Utilities/UT_ElectricalCabinet.glb", "C12_Cabinet", s + Vector3(-4.6, 0.0, 2.6), -PI * 0.5)
	for i in STREETLIGHTS.size():
		_prop("02_Town/Street_Props/SP_UtilityPole_Streetlight.glb", "C12_Pole%d" % i, STREETLIGHTS[i], 0.0)
		street_lamps.append(_light(STREETLIGHTS[i] + Vector3(0, 6.5, 0), 1.2, 14.0, Color(1.0, 0.82, 0.6)))
	for h in HURRY_PROPS:
		_prop(h[0], "C12_Left", h[1], h[2])
	its["station"] = _spot("C12_StationDoor", STATION_DOOR, Vector3(1.4, 2.2, 0.5), _enter)


func _build_facility() -> void:
	fac = Node3D.new()
	fac.name = "C12_Facility"
	world.add_child(fac)
	station = VeilPlaces.put(fac, "station", Transform3D(Basis(), FAC))
	VeilPlaces.show_part(station, "MainFuse", false)
	# --- upper floor (y 0..3.2): office, corridor, storage, control room, access chamber
	_slab(-7.5, 7.5, -0.4, 28.4, -0.15)
	_slab(-7.5, 7.5, -0.4, 28.4, 3.35)
	_wz(0.0, -4.0, 4.0, 0.0, 3.2)
	_wx(-4.0, 0.0, 6.0, 0.0, 3.2)
	_wx(4.0, 0.0, 6.0, 0.0, 3.2)
	_wz(6.0, -4.0, -1.0, 0.0, 3.2)
	_wz(6.0, 1.0, 4.0, 0.0, 3.2)
	for side in [-1.0, 1.0]:
		_wx(side, 6.0, 11.0, 0.0, 3.2)
		_wx(side, 12.6, 22.0, 0.0, 3.2)
		_wz(9.0, side, side * 7.0, 0.0, 3.2)
		_wz(15.0, side, side * 7.0, 0.0, 3.2)
		_wx(side * 7.0, 9.0, 15.0, 0.0, 3.2)
		_wz(22.0, side, side * 3.0, 0.0, 3.2)
		_wx(side * 3.0, 22.0, 28.0, 0.0, 3.2)
		_wz(28.0, side, side * 3.0, 0.0, 3.2)
	# --- the ramp down (z 28..40, y 0 -> -6)
	_wx(-1.15, 28.0, 40.0, -6.0, 9.2)
	_wx(1.15, 28.0, 40.0, -6.0, 9.2)
	# (its top surface runs from the floor slab's edge at z 28.4, y 0, to the tunnel floor at z 40, y -6: no lip at either end;
	#  it used to start at z 28 and left a 13-20 cm step under the slab edge that the player could not climb on a slope)
	var ramp_run := 40.0 - 28.4
	var ang := atan2(6.0, ramp_run)
	VeilPlaces.undraw(_box(fac, "Ramp", L(Vector3(0, -3.0 - 0.15 / cos(ang), (28.4 + 40.0) * 0.5)), Vector3(2.2, 0.3, sqrt(36.0 + ramp_run * ramp_run)), "concrete", true, Basis(Vector3.RIGHT, ang)))
	_slab(-1.3, 1.3, 28.2, 40.2, 3.35)
	# the ceiling that is seen comes down with the ramp (make_places.py: 3.2 at z 28.15 to -3.4 at z 39.85): solid there too, or a jump puts the eyes through it (note #142)
	var cl := Vector2(39.85 - 28.15, 6.6)
	var ca := atan2(cl.y, cl.x)
	VeilPlaces.undraw(_box(fac, "RampCeiling", L(Vector3(0, -0.1 + 0.15 / cos(ca), 34.0)), Vector3(2.2, 0.3, cl.length()), "concrete", true, Basis(Vector3.RIGHT, ca)))
	_wz(40.0, -1.2, 1.2, -3.4, 6.6)
	# --- the tunnels (y -6..-3.4) and the sealed chamber (y -6..-2.4)
	_slab(-2.0, 28.0, 39.0, 69.0, -6.15, "damp")
	_slab(-1.4, 16.0, 39.8, 62.4, -3.25, "damp")
	_slab(15.8, 24.3, 54.7, 67.3, -2.25, "stone")
	_slab(23.8, 27.3, 63.4, 66.0, -4.85, "damp")
	_wx(-1.2, 40.0, 62.2, -6.0, 2.6, "damp")
	_wx(1.2, 40.0, 59.8, -6.0, 2.6, "damp")
	_wz(62.2, -1.2, 16.0, -6.0, 2.6, "damp")
	_wz(59.8, 1.2, 16.0, -6.0, 2.6, "damp")
	_wx(16.0, 55.0, 59.8, -6.0, 3.6, "stone")
	_wx(16.0, 62.2, 67.0, -6.0, 3.6, "stone")
	VeilPlaces.undraw(_box(fac, "SealTop", L(Vector3(16.0, -2.95, 61.0)), Vector3(0.3, 0.9, 2.4), "stone"))
	_wx(24.0, 55.0, 64.0, -6.0, 3.6, "stone")
	_wx(24.0, 65.4, 67.0, -6.0, 3.6, "stone")
	VeilPlaces.undraw(_box(fac, "VentTop", L(Vector3(24.0, -3.7, 64.7)), Vector3(0.3, 2.6, 1.4), "stone"))
	_wz(55.0, 16.0, 24.0, -6.0, 3.6, "stone")
	_wz(67.0, 16.0, 24.0, -6.0, 3.6, "stone")
	_wz(63.6, 24.0, 27.0, -6.0, 1.0, "damp")
	_wz(65.8, 24.0, 27.0, -6.0, 1.0, "damp")
	_wx(27.0, 63.6, 65.8, -6.0, 1.0, "damp")
	# the ancient sealed passage: a stone slab in its arch in the far wall, the symbol cut into it
	VeilPlaces.undraw(_box(fac, "AncientSeal", L(Vector3(20.0, -4.4, 66.75)), Vector3(2.4, 3.2, 0.3), "stone"))
	var slab := _prop_abs(PROPS + "ANC_DoorwaySlab.glb", "C12_AncientSlab", L(Vector3(20.0, -6.0, 66.72)), PI)
	if slab:
		slab.scale = Vector3(0.63, 0.8, 0.6)
	for i in 5:
		_decal(L(Vector3(17.2 + i * 1.6, -3.4 - (i % 2) * 0.9, 55.215)), Vector3(0, 0, 1), 0.5, Color(0.08, 0.07, 0.06, 1))
	_decal(L(Vector3(20.0, -4.4, 66.53)), Vector3(0, 0, -1), 1.3, Color(0.06, 0.05, 0.05, 1))
	_decal(L(Vector3(23.785, -3.6, 59.0)), Vector3(-1, 0, 0), 0.7, Color(0.08, 0.07, 0.06, 1))
	# low mist on the tunnel floors
	for m in [[Vector3(0, -6.0, 51.0), Vector2(1.6, 21.0)], [Vector3(8.6, -6.0, 61.0), Vector2(14.0, 1.6)], [Vector3(20.0, -6.0, 61.0), Vector2(6.8, 10.8)]]:
		VeilLowMist.fill(fac, L(m[0]), m[1], 0.13)
	# doors and moving parts
	# metal sliding doors: a frame that fills the opening up to the ceiling (nothing open above it), two leaves that slide apart
	access_door = _door_model("FAC_SlidingDoor.glb", "AccessDoor", L(Vector3(0.0, 0.0, 28.0)), PI, 1.0, 3.2)
	seal_door = _door_model("FAC_SlidingDoor_Rust.glb", "SealDoor", L(Vector3(16.0, -6.0, 61.0)), -PI * 0.5, 1.2, 2.9)
	# the vent the Skitters live behind: a duct with a hinged grate (faces west, into the chamber)
	vent_node = _prop_abs(PROPS + "FAC_VentDuct.glb", "C12_Vent", L(Vector3(24.0, -5.98, 64.7)), -PI * 0.5)
	for h in [[vent_node, "PlateB"], [vent_node, "PlateT"], [vent_node, "PlateL"], [vent_node, "PlateR"], [seal_door, "Status"]]:            # (these are inside the wall or over the ceiling here)
		var hn := (h[0] as Node).find_child(h[1], true, false) as Node3D if h[0] else null
		if hn:
			hn.visible = false
	grate = vent_node.find_child("Grate", true, false) if vent_node else null
	for dx in [4.5, 7.5, 10.5]:                          # a duct run hung from the tunnel ceiling beside the way through (shorter, so there is headroom)
		var run := _prop_abs(PROPS + "FAC_DuctRun_3m.glb", "C12_DuctRun", L(Vector3(dx, -3.4 - 0.5, 60.55)), 0.0)
		if run:
			run.scale = Vector3(1.0, 0.7, 0.7)
	# furniture and clues (existing props)
	_prop("04_Commercial/Shared_Props/COM_ReceptionDesk.glb", "C12_Desk", L(Vector3(3.0, 0.0, 3.0)), -PI * 0.5)
	_prop("04_Commercial/Shared_Props/COM_FilingCabinet.glb", "C12_Filing", L(Vector3(-3.4, 0.0, 5.3)), PI * 0.5)
	_prop("04_Commercial/Shared_Props/COM_PalletRack.glb", "C12_Rack", L(Vector3(-4.0, 0.0, 14.3)), 0.0)
	_prop("04_Commercial/Shared_Props/COM_DocumentBoxes.glb", "C12_Boxes", L(Vector3(-6.2, 0.0, 9.8)), 0.0)
	panel_node = _prop_abs(PROPS + "FAC_PowerControl.glb", "C12_Panel", L(Vector3(6.5, 0.0, 12.0)), -PI * 0.5)       # the control cabinet (levers, breakers, gauges, lamps)
	_panel_idle()
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_BrokenElectricalBox.tscn", "C12_Broken", L(Vector3(6.6, 0.0, 9.8)), -PI * 0.5)
	_prop("04_Commercial/Shared_Props/COM_ReadingTable.glb", "C12_MapTable", L(Vector3(4.0, 0.0, 14.0)), 0.0)
	records_prop = VeilPlaces.part(station, "Records")
	_prop("09_Horror_Atmosphere/Supernatural_Details/SUP_Markings_Wall.glb", "C12_Marks", L(MARKS + Vector3(0, 0, 0.02)), 0.0)
	_prop("09_Horror_Atmosphere/Abandoned_Props/ABN_ScatteredPapers.glb", "C12_Papers", L(Vector3(-1.6, 0.0, 2.6)), 0.4)
	# lights: a dim emergency lamp in the office until the power is back
	lights.append(_light(L(Vector3(0.0, 2.7, 5.3)), 0.45, 8.0, Color(1.0, 0.35, 0.25)))
	for p in [Vector3(0, 2.8, 2.0), Vector3(0, 2.8, 14.0), Vector3(-4.0, 2.8, 12.0), Vector3(4.0, 2.8, 12.0), Vector3(0, 2.8, 25.0)]:
		lights.append(_light(L(p), 0.0, 8.0))
	for p in [Vector3(0.4, -1.1, 34.0), Vector3(0, -3.9, 46.0), Vector3(0, -3.8, 56.0), Vector3(8.0, -3.8, 61.0), Vector3(20.0, -3.0, 61.0)]:
		low_lights.append(_light(L(p), 0.0, 9.0, Color(0.85, 0.9, 1.0)))
	# interactions
	its["exit"] = _spot("C12_Exit", L(EXIT_DOOR + Vector3(0, 0, 0.3)), Vector3(1.4, 2.2, 0.5), _leave)
	its["locker"] = _spot("C12_LockerUse", L(LOCKER + Vector3(0.2, 1.0, 0)), Vector3(0.7, 2.0, 0.9), _search_locker)
	its["panel"] = _spot("C12_PanelUse", L(PANEL + Vector3(-0.3, 1.1, 0)), Vector3(0.6, 1.6, 1.2), _use_panel)
	its["access"] = _spot("C12_AccessUse", L(Vector3(0.0, 1.3, 27.6)), Vector3(2.0, 2.4, 0.6), _use_access)
	its["access_btn"] = _spot("C12_AccessButton", L(DOOR_BUTTON), Vector3(0.5, 0.7, 0.4), _use_access)
	its["low_locker"] = _spot("C12_LowLockerUse", L(LOW_LOCKER + Vector3(0.35, 0.95, 0)), Vector3(0.7, 1.9, 1.0), _search_low_locker)
	its["cabinet"] = _spot("C12_CabinetUse", L(CABINET + Vector3(-0.25, 1.0, 0)), Vector3(0.8, 2.0, 1.2), _take_supplies)
	its["seal"] = _spot("C12_SealUse", L(SEAL + Vector3(-0.3, 0, 0)), Vector3(0.6, 2.4, 2.4), _force_seal)
	its["records"] = _spot("C12_RecordsUse", L(RECORDS + Vector3(0, 0.6, 0)), Vector3(1.2, 1.2, 1.2), _take_records)
	for k in CLUES:
		its["clue_" + k] = _spot("C12_Clue_" + k, L(CLUES[k][0]), Vector3(0.9, 0.9, 0.9), _examine.bind(k))
	_dress()
	_hum_player = AudioStreamPlayer3D.new()
	_hum_player.stream = _streams["hum"]
	_hum_player.volume_db = -14.0
	world.add_child(_hum_player)
	_hum_player.global_position = L(PANEL + Vector3(-0.5, 1.2, 0))


var _hum_player: AudioStreamPlayer3D
var station: Node3D                                ## what is seen of the inside (place_kit.gd)
var vent_node: Node3D
var panel_node: Node3D
const PROPS := "res://game/prototypes/story_props/"


func _prop_abs(path: String, n: String, at: Vector3, yaw: float) -> Node3D:
	var ps := load(path) as PackedScene
	if ps == null:
		return null
	var o := ps.instantiate() as Node3D
	o.name = n
	world.add_child(o)
	o.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	return o


## A sliding door model in a wall opening: its own solid body closes the opening until it slides open.
func _door_model(file: String, n: String, at: Vector3, yaw: float, half: float, height: float) -> Node3D:
	var d := _prop_abs(PROPS + file, n, at, yaw)
	if d == null:
		return null
	var body := StaticBody3D.new()
	body.name = "Block"
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(half * 2.0, height, 0.22)
	cs.shape = sh
	cs.position = Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	d.add_child(body)
	d.set_meta("half", half)
	d.set_meta("block", cs)
	for lf in ["LeafL", "LeafR"]:
		var l := d.find_child(lf, true, false) as Node3D
		if l:
			var mb: AABB = (l as MeshInstance3D).mesh.get_aabb() if l is MeshInstance3D else AABB()
			if mb.size.x > 0.0:                          # the leaves meet in the middle; they lay 6 cm over each other in one plane, and flickered (note #147)
				l.position.x = (-mb.end.x - 0.002) if lf == "LeafL" else (-mb.position.x + 0.002)
			l.set_meta("x0", l.position.x)
	return d


func _slide_now(door: Node3D, open: bool) -> void:
	if door == null:
		return
	var half: float = door.get_meta("half", 1.0)
	for lf in ["LeafL", "LeafR"]:
		var l := door.find_child(lf, true, false) as Node3D
		if l:
			l.position.x = float(l.get_meta("x0", l.position.x)) + ((half + 0.08) * (-1.0 if lf == "LeafL" else 1.0) if open else 0.0)
	var cs: CollisionShape3D = door.get_meta("block")
	cs.disabled = open


## The cabinet as the state says: lamps green, gauges up, breakers and lever thrown once the power is on.
func _panel_state(on: bool) -> void:
	if panel_node == null:
		return
	for i in 6:
		_lamp(i + 1, Color(0.2, 1.0, 0.35) if on else Color(0.25, 0.03, 0.02))
	for i in 3:
		var nd := panel_node.find_child("Needle%d" % (i + 1), true, false) as Node3D
		if nd:
			nd.rotation.z = 0.0 if on else deg_to_rad(70.0)
		var sw := panel_node.find_child("Switch%d" % (i + 1), true, false) as Node3D
		if sw:
			sw.rotation.x = deg_to_rad([35.0, 0.0, 0.0][i] if on else -35.0)
	var lever := panel_node.find_child("MainLever", true, false) as Node3D
	if lever:
		lever.rotation.x = deg_to_rad(35.0 if on else -40.0)


func _slide(door: Node3D, open: bool, secs: float) -> void:
	if door == null:
		return
	var half: float = door.get_meta("half", 1.0)
	var cs: CollisionShape3D = door.get_meta("block")
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for lf in ["LeafL", "LeafR"]:
		var l := door.find_child(lf, true, false) as Node3D
		if l == null:
			continue
		var x0: float = l.get_meta("x0", l.position.x)
		var dx := (half + 0.08) * (-1.0 if lf == "LeafL" else 1.0)
		tw.tween_property(l, "position:x", x0 + (dx if open else 0.0), secs)
	if open:
		cs.set_deferred("disabled", true)
	else:
		tw.chain().tween_callback(func(): cs.disabled = false)
	await tw.finished


## Wall pictures: a flat quad with a poster / schedule / pin board on it, a dark backing behind (`yaw` turns it to face a direction: 0 = +Z).
func _art(tex: String, at: Vector3, yaw: float, size: Vector2) -> void:
	var path := PROPS + "tex/" + tex
	if not ResourceLoader.exists(path):
		return
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bk := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = size + Vector2(0.06, 0.06)
	bk.mesh = bq
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.05, 0.045, 0.04)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bk.material_override = bm
	bk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fac.add_child(bk)
	fac.add_child(mi)
	bk.global_transform = Transform3D(Basis(Vector3.UP, yaw), at - Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.004))
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)


## Paper everywhere it would be: on the desks, strewn across the floors, drifted against the walls (Blender sheets / piles).
func _paper(kind: String, at: Vector3, yaw := 0.0) -> void:
	_prop_abs(PROPS + "PRP_Paper_%s.glb" % kind, "C12_Paper", L(at), yaw)


func _dress() -> void:
	# the office: the rota and the grid map over the desk, safety poster by the door, a pin board of the crew, paper all over
	_art("art_schedule.png", L(Vector3(-3.84, 1.7, 2.6)), PI * 0.5, Vector2(0.75, 1.0))
	_art("art_grid.png", L(Vector3(3.84, 1.75, 4.2)), -PI * 0.5, Vector2(1.1, 0.82))
	_art("art_pinboard.png", L(Vector3(3.84, 1.6, 1.5)), -PI * 0.5, Vector2(1.0, 0.75))
	_art("art_safety.png", L(Vector3(-1.7, 1.7, 0.16)), 0.0, Vector2(0.7, 0.93))
	_paper("Pile_A", Vector3(3.25, 1.06, 2.42), 0.5)
	_paper("Pile_B", Vector3(3.25, 1.06, 3.58), 2.0)
	_paper("Sheet_A", Vector3(-1.2, 0.008, 2.2), 0.9)
	_paper("Pile_C", Vector3(-1.9, 0.008, 3.4), 1.4)
	_paper("Pile_A", Vector3(0.6, 0.008, 4.6), 3.0)
	_paper("Pile_B", Vector3(-2.8, 0.008, 4.9), 0.2)
	_paper("Sheet_A", Vector3(0.1, 0.008, 1.2), 2.4)
	# the corridor and storage
	_art("art_warning.png", L(Vector3(-0.84, 1.7, 8.0)), PI * 0.5, Vector2(0.6, 0.75))
	_art("art_safety.png", L(Vector3(0.84, 1.7, 17.0)), -PI * 0.5, Vector2(0.7, 0.93))
	_paper("Pile_C", Vector3(0.2, 0.008, 8.2), 0.3)
	_paper("Sheet_A", Vector3(-0.4, 0.008, 10.2), 1.2)
	_paper("Pile_B", Vector3(0.5, 0.008, 12.6), 2.2)
	_paper("Pile_A", Vector3(-0.3, 0.008, 18.4), 0.7)
	_paper("Sheet_A", Vector3(0.3, 0.008, 21.0), 3.0)
	_paper("Pile_A", Vector3(-5.6, 0.008, 12.6), 1.0)
	_paper("Pile_B", Vector3(-4.8, 0.008, 10.6), 2.6)
	_paper("Pile_C", Vector3(5.2, 0.008, 12.6), 0.4)
	# the stores and the control room
	_art("art_schedule.png", L(Vector3(-6.84, 1.7, 14.0)), PI * 0.5, Vector2(0.75, 1.0))
	_art("art_warning.png", L(Vector3(6.84, 2.1, 9.7)), -PI * 0.5, Vector2(0.55, 0.69))
	_art("art_safety.png", L(Vector3(6.84, 1.7, 14.4)), -PI * 0.5, Vector2(0.7, 0.93))
	# the access chamber and the way down
	_art("art_warning.png", L(Vector3(-2.84, 1.7, 25.0)), PI * 0.5, Vector2(0.6, 0.75))
	_paper("Pile_C", Vector3(1.4, 0.008, 24.2), 2.1)
	_paper("Sheet_A", Vector3(-1.5, 0.008, 26.4), 0.4)
	# below: what the crew left behind
	_paper("Pile_B", Vector3(1.0, -5.992, 46.0), 0.8)
	_paper("Pile_A", Vector3(-0.6, -5.992, 52.4), 2.2)
	_paper("Pile_C", Vector3(0.4, -5.992, 58.2), 1.1)
	_paper("Pile_A", Vector3(7.0, -5.992, 61.0), 0.6)
	_paper("Sheet_A", Vector3(12.0, -5.992, 60.6), 1.9)
	_paper("Pile_B", Vector3(18.0, -5.992, 62.5), 0.3)
	_paper("Sheet_A", Vector3(21.6, -5.992, 58.4), 2.7)
	_art("art_safety.png", L(Vector3(-1.04, -4.5, 44.5)), PI * 0.5, Vector2(0.7, 0.93))
	_art("art_warning.png", L(Vector3(1.04, -4.5, 50.5)), -PI * 0.5, Vector2(0.55, 0.69))


# ------------------------------------------------------------------ state from flags (fresh start and loads)
func _apply() -> void:
	_node("Marcus").visible = alive()
	if Game.has_flag("ch13_started"):
		_set_power(Game.has_flag("ch12_power_on"), true)
		_panel_state(Game.has_flag("ch12_power_on"))
		_things_state()
		if records_prop and Game.has_flag("ch12_records_taken"):
			records_prop.visible = false
		_place_map()
		_refresh_prompts()
		return                                       # the next chapter places the group from here on
	var power := Game.has_flag("ch12_power_on")
	_set_power(power, true)
	var open_access := Game.has_flag("ch12_access_open") and not Game.has_flag("ch12_door_secured")
	_slide_now(access_door, open_access)
	if Game.has_flag("ch12_chamber_open"):
		_slide_now(seal_door, true)
	if Game.has_flag("ch12_chase_started") and is_instance_valid(grate):
		grate.rotation.x = deg_to_rad(-100.0)             # (torn off its hinge, hanging open)
		grate.position.y -= 0.25
		_grate_burst = true
	_panel_state(power)
	_things_state()
	if records_prop and Game.has_flag("ch12_records_taken"):
		records_prop.visible = false
	var out := Game.has_flag("ch12_set_out") and not Game.has_flag("ch12_returned")
	if out:
		var k := companion()
		c9._start_follow(k)
		for other in group():
			if other != k:
				_stay_inside(other)
		if not (Game.has_flag("ch12_chase_started") and not Game.has_flag("ch12_door_secured")):
			_rejoin.call_deferred(k)
	else:
		c10._place_inside()
	if Game.has_flag("ch12_chase_started") and not Game.has_flag("ch12_door_secured"):
		_start_chase(true)                             # a load or a retry mid-escape: from the moment they came out
	if Game.has_flag("ch12_supplies_taken") and Game.has_flag("ch12_left_station") and not Game.has_flag("ch12_returned"):
		_spawn_prowler()
	if Game.has_flag("chapter_12_complete"):
		_place_map()
	_refresh_prompts()
	_guide()


## The things that were worked or searched, as the flags say (a load).
func _things_state() -> void:
	var fuse := Game.has_flag("ch12_fuse_found")
	VeilPlaces.swing(station, "FuseLockerDoor", -108.0 if fuse or _opened("fuse") else 0.0)
	VeilPlaces.show_part(station, "FuseItem", not fuse)
	VeilPlaces.show_part(station, "MainFuse", Game.has_flag("ch12_power_on"))
	var low := Game.has_flag("ch12_low_locker")
	VeilPlaces.swing(station, "LowLockerDoor", -100.0 if low or _opened("low") else 0.0)
	VeilPlaces.show_part(station, "LowLockerItems", not low)
	VeilPlaces.show_part(station, "LogBook", not Game.has_item("maintenance_log"))
	_supplies_door(Game.has_flag("ch12_supplies_taken"), 0.0)
	VeilPlaces.show_part(station, "SuppliesItems", not Game.has_flag("ch12_supplies_taken"))


## A locker is opened first, and what is in it is taken with a second [E] (owner's notes #141, #144).
func _opened(k: String) -> bool:
	return st().get("opened", {}).get(k, false)


func _open_locker(k: String, door: String, deg: float, at: Vector3) -> void:
	if _busy.get("locker_" + k, false):
		return
	_busy["locker_" + k] = true
	VeilPlaces.swing(station, door, deg, 0.6)
	Sfx.play("door_open", at, -6.0, 1.5)
	await get_tree().create_timer(0.55, false).timeout
	var o: Dictionary = st().get("opened", {})
	o[k] = true
	st()["opened"] = o
	_busy["locker_" + k] = false
	_refresh_prompts()


func _supplies_door(open: bool, secs: float) -> void:
	VeilPlaces.swing(station, "SuppliesDoorL", -105.0 if open else 0.0, secs)
	VeilPlaces.swing(station, "SuppliesDoorR", 105.0 if open else 0.0, secs)


## What is taken comes off its shelf to the player and is gone in their hand; its own place is kept for a new game or a load.
func _to_hand(part: String) -> void:
	var n := VeilPlaces.part(station, part)
	if n == null or not n.visible:
		return
	var home := n.global_position
	var tw := n.create_tween()
	tw.tween_method(func(k: float): n.global_position = home.lerp(player.camera.global_position + Vector3(0, -0.35, 0), k * 0.85), 0.0, 1.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	n.visible = false
	n.global_position = home


## The button on the post by the access door: it goes in, its lamp answers (red: no power).
func _push_button() -> void:
	var b := VeilPlaces.part(station, "DoorButton")
	if b == null:
		return
	if not b.has_meta("rest"):
		b.set_meta("rest", b.position)
	var rest: Vector3 = b.get_meta("rest")
	var tw := b.create_tween()
	tw.tween_property(b, "position", rest + Vector3(0, 0, 0.022), 0.08)
	tw.tween_property(b, "position", rest, 0.18)
	Sfx.play("pickup", b.global_position, -2.0, 0.55)


func _door_lamp(on: bool) -> void:
	var l := VeilPlaces.part(station, "DoorLamp") as MeshInstance3D
	if l == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.1, 0.4, 0.14) if on else Color(0.4, 0.05, 0.03)
	m.emission_enabled = true
	m.emission = Color(0.25, 1.0, 0.4) if on else Color(1.0, 0.12, 0.06)
	m.emission_energy_multiplier = 1.6
	l.material_override = m


## A load during the trip (the screen is still black): the companion stands just behind the player again.
func _rejoin(k: String) -> void:
	var f: VeilCompanionFollow = c9.follows[k]
	f.stop()
	for i in 3:                                      # after the world has put the player back where the save says
		await Game.clock.tick
	var back: Vector3 = player.global_transform.basis.z * Vector3(1, 0, 1)
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var placed := false
	for d in [1.6, 1.0]:
		for i in 8:
			if not placed and world.place_survivor(_node(k), player.global_position + back.rotated(Vector3.UP, i * PI * 0.25) * d):
				placed = true
	f.start()


func _stay_inside(k: String) -> void:
	var n := _node(k)
	(c9.follows[k] as VeilCompanionFollow).stop()
	c9.c5._reparent(n, world)
	n.visible = true
	world.place_survivor(n, c10.hl(c10.SPOTS[k]))


func _refresh_prompts() -> void:
	if its.has("npc_Eddie"):
		var talk: bool = Game.has_flag("ch12_started") and not Game.has_flag("ch12_set_out") and companion() == "Eddie"
		_set_prompt("npc_Eddie", "[E] Talk" if talk else "")
	var out := Game.has_flag("ch12_set_out") and not Game.has_flag("ch12_left_station")
	_set_prompt("station", "[E] Enter the Maintenance Station" if out else "")
	_set_prompt("exit", "[E] Leave the Station" if Game.has_flag("ch12_station_reached") and not Game.has_flag("ch12_left_station") else "")
	_set_prompt("locker", "[E] Search the Locker" if Game.has_flag("ch12_station_reached") and not Game.has_flag("ch12_fuse_found") else "")
	_set_prompt("panel", "[E] Check the Power Panel" if Game.has_flag("ch12_station_reached") and not Game.has_flag("ch12_power_on") else "")
	if not Game.has_flag("ch12_fuse_found"):
		_set_prompt("locker", ("[E] Take the Main Fuse" if _opened("fuse") else "[E] Open the Fuse Locker") if Game.has_flag("ch12_station_reached") else "")
	if its.has("panel") and its["panel"].prompt_text != "":
		_set_prompt("panel", "[E] Put the Main Fuse In" if Game.has_item("station_fuse") else "[E] Check the Power Cabinet")
	var acc := ""
	if Game.has_flag("ch12_station_reached") and not Game.has_flag("ch12_access_open"):
		acc = "[E] Push the Door Button"
	elif Game.has_flag("ch12_chase_started") and not Game.has_flag("ch12_door_secured"):
		acc = "[E] HIT THE BUTTON - SHUT THE DOOR"
	_set_prompt("access", acc if not Game.has_flag("ch12_access_open") else "")
	_set_prompt("access_btn", acc)
	_set_prompt("low_locker", ("[E] Take the Batteries and Painkillers" if _opened("low") else "[E] Open the Locker") if Game.has_flag("ch12_descended") and not Game.has_flag("ch12_low_locker") else "")
	_set_prompt("cabinet", "[E] Take Everything" if _busy.get("cabinet", false) else "")
	_set_prompt("seal", "[E] Pull the Rusted Doors Apart" if Game.has_flag("ch12_descended") and not Game.has_flag("ch12_chamber_open") else "")
	_set_prompt("records", "[E] Take the Records Off the Table" if Game.has_flag("ch12_chamber_open") and not Game.has_flag("ch12_records_taken") else "")
	var seen: Dictionary = st().get("clues", {})
	for k in CLUES:
		var on: bool = Game.has_flag("ch12_station_reached") and not seen.get(k, false)
		if k in ["marks", "stone"]:
			on = on and Game.has_flag("ch12_descended") and not (Game.has_flag("ch12_chase_started") and not Game.has_flag("ch12_door_secured"))
		_set_prompt("clue_" + k, ("[E] " + String(CLUES[k][1])) if on else "")


func _guide() -> void:
	if chapter13 != null:
		return
	var t: Variant = null
	var label := ""
	var p := player.global_position
	if noah.active():
		t = noah.goal_point()
		label = "EDDIE" if not Game.has_flag("ch12_ribbon_read") else ("HOUSE 19" if not Game.has_flag("ch12_noah_found") else "MILL HOUSE")
	elif not Game.has_flag("ch12_talk_done"):
		t = _node("Eddie")
		label = "EDDIE"
	elif not Game.has_flag("ch12_set_out"):
		t = _node("Eddie")
		label = "GET READY"
	elif not Game.has_flag("ch12_station_reached"):
		while _route_i < ROUTE.size() - 1 and Vector2(p.x - ROUTE[_route_i].x, p.z - ROUTE[_route_i].z).length() < 4.0:
			_route_i += 1
		t = (ROUTE[_route_i] if _route_i < ROUTE.size() - 1 else STATION_DOOR) + Vector3(0, 1.2, 0)
		label = "MAINTENANCE STATION"
	elif not Game.has_flag("ch12_fuse_found"):
		t = L(LOCKER + Vector3(0, 1.5, 0))
		label = "STORES - FUSE LOCKER"
	elif not Game.has_flag("ch12_power_on"):
		t = L(PANEL + Vector3(0, 1.4, 0))
		label = "CONTROL ROOM - POWER CABINET"
	elif not Game.has_flag("ch12_descended"):
		var opened := Game.has_flag("ch12_access_open")
		t = L(ACCESS if opened else DOOR_BUTTON + Vector3(0, 0.1, 0))
		label = "LOWER ACCESS" if opened else "DOOR BUTTON"
	elif not Game.has_flag("ch12_chamber_open"):
		t = L(SEAL)
		label = "RUSTED DOORS"
	elif not Game.has_flag("ch12_records_taken"):
		t = L(RECORDS + Vector3(0, 0.8, 0))
		label = "RECORDS"
	elif not Game.has_flag("ch12_door_secured"):
		var at_door := (p - FAC).y > -0.6 and (p - FAC).z < 28.6
		t = (L(DOOR_BUTTON + Vector3(0, 0.1, 0)) if at_door else L(ACCESS)) if not _busy.get("records", false) else null
		label = "HIT THE BUTTON" if at_door else "GET OUT"
	elif not Game.has_flag("ch12_left_station"):
		t = L(EXIT_DOOR) if Game.has_flag("ch12_supply_choice") else null
		label = "EXIT"
	elif not Game.has_flag("ch12_returned"):
		t = c10.hl(c10.PORCH) + Vector3(0, 1.4, 0)
		label = "MILL HOUSE"
	if hud.has_method("set_marker"):
		hud.set_marker(t, label)


# ------------------------------------------------------------------ scene 1: the symbol (the mill-worker house)
func _opening() -> void:
	_busy["opening"] = true
	_hold(true)
	await hud.fade_to(1.0, 1.0)
	# the group walked back to the refuge in the dark (the screen is black while everyone is put in the room)
	c10._place_inside()
	_node("Marcus").visible = alive()
	player.global_position = c10.hl(Vector3(0.6, 0.7, 5.2))
	player.velocity = Vector3.ZERO
	var v: Vector3 = _node("Eddie").global_position - player.global_position
	player.set_yaw_pitch(atan2(-v.x, -v.z), 0.0)
	await hud.chapter_present(CHAPTER, "THE MILL HOUSE  -  FIRST LIGHT" if noah.rescue_open() else "THE MILL HOUSE  -  BEFORE DAWN")
	_hold(false)
	_busy["opening"] = false
	_apply()
	world.save_checkpoint("chapter13_start")            # its own file, never the player's save slot
	if not Game.has_flag("ch12_talk_done"):
		_hint("Eddie has something to show you.")


func _talk(_b: Node) -> void:
	if not Game.has_flag("ch12_started") or _busy.get("talk", false) or _busy.get("opening", false):
		return
	if noah.eddie_talk():
		return                                      # 13.0: the ribbon, or a reminder while the rescue is on
	if Game.has_flag("ch12_talk_done"):
		if not Game.has_flag("ch12_set_out"):
			_prepare()
		return
	_busy["talk"] = true
	if not Game.has_item("utility_map"):
		Game.add_item("utility_map")
	var npcs: Array = [_node("Eddie"), _node("Ruth")]
	await c9._talk_group("c12_symbol", npcs)
	if alive():
		await c9._talk_group("c12_symbol_marcus_noah" if Game.has_flag("ch12_noah_home") else "c12_symbol_marcus", [_node("Marcus"), _node("Eddie")])
	Game.set_flag("ch12_talk_done")
	_busy["talk"] = false
	_guide()
	_prepare()


## Before leaving: what the player is carrying (a check, not a requirement), then set out with the companion.
func _prepare() -> void:
	if _busy.get("prep", false) or Game.has_flag("ch12_set_out"):
		return
	_busy["prep"] = true
	var fl := get_tree().get_first_node_in_group("veil_flashlight")
	var spares: int = int(fl.get("spares")) if fl else 0
	var food := 0
	var water := 0
	for id in Game.inventory:
		var r := Game.shelter_resource(id)
		food += 1 if r == "food" else 0
		water += 1 if r == "water" else 0
	var text := "BEFORE YOU GO  -  dark rooms, maybe tunnels, a long walk back\nFlashlight spares %d    Painkillers %d    Food %d    Water %d    Items carried %d" % [
		spares, Game.inventory.count("painkillers"), food, water, Game.inventory.size()]
	var k := companion()
	var i: int = await p4.choice.ask(text, ["Set out with %s" % k, "Check my things first (talk to %s when ready)" % k], player)
	_busy["prep"] = false
	if i != 0:
		if hud.has_method("toggle_inventory") and not hud.inv_panel.visible:
			hud.toggle_inventory()
		return
	Game.set_flag("ch12_set_out")
	st()["expedition"] = "story"
	c9._start_follow(k)
	Dialogue.say("c12_setout", false, true)
	_refresh_prompts()
	_guide()


# ------------------------------------------------------------------ scene 2: the station
func _enter(_b: Node) -> void:
	if not Game.has_flag("ch12_set_out") or Game.has_flag("ch12_left_station") or _busy.get("door", false):
		return
	var c := _comp()
	if c.global_position.distance_to(player.global_position) > 14.0:
		_hint("Wait for %s." % companion())
		return
	_busy["door"] = true
	Sfx.play("door_open", STATION_DOOR, -4.0, 0.7)
	await _move_through(L(ENTRY), PI, L(Vector3(0.9, 0.05, 0.9)))
	_busy["door"] = false
	if not Game.has_flag("ch12_station_reached"):
		Game.set_flag("ch12_station_reached")
		world.save_checkpoint("chapter13_facility")
		await c9._talk_group("c12_inside", [c])
	_refresh_prompts()
	_guide()


func _leave(_b: Node) -> void:
	if not Game.has_flag("ch12_station_reached") or Game.has_flag("ch12_left_station") or _busy.get("door", false):
		return
	if Game.has_flag("ch12_records_taken") and not Game.has_flag("ch12_supply_choice"):
		return
	if Game.has_flag("ch12_records_taken"):
		Game.set_flag("ch12_left_station")
	_busy["door"] = true
	await _move_through(OUTSIDE_SPOT, 0.0, OUTSIDE_SPOT + Vector3(0.9, 0.0, 1.2))
	_busy["door"] = false
	if Game.has_flag("ch12_left_station") and Game.has_flag("ch12_supplies_taken"):
		_spawn_prowler()
	_refresh_prompts()
	_guide()


## Through a door that leads somewhere else: the screen dips to black, the player and the companion are moved while
## nothing can be seen, then it fades back in.
## `who`: the one who comes along. Chapter 14 uses this too, with the partner chosen THERE (it used to bring this chapter's Eddie down the stairs and leave Sarah in the yard).
func _move_through(to: Vector3, yaw: float, comp_at: Vector3, who := "") -> void:
	_hold(true)
	await hud.fade_to(1.0, 0.5)
	player.global_position = to
	player.velocity = Vector3.ZERO
	player.set_yaw_pitch(yaw, 0.0)
	var k := who if who != "" else companion()
	var f: VeilCompanionFollow = c9.follows[k]
	f.stop()
	world.place_survivor(_node(k), comp_at)
	f.start()
	await get_tree().create_timer(0.3, false).timeout
	await hud.fade_to(0.0, 0.6)
	_hold(false)


func _examine(_b: Node, k: String) -> void:
	var seen: Dictionary = st().get("clues", {})
	if seen.get(k, false) or Dialogue.is_busy():
		return
	seen[k] = true
	st()["clues"] = seen
	if k == "log" and not Game.has_item("maintenance_log"):
		Game.add_item("maintenance_log")
		VeilPlaces.show_part(station, "LogBook", false)
		Sfx.play("pickup", player.global_position, -8.0)
	if k == "marks":
		await c9._talk_group("c12_scratches", [_comp()])
	else:
		Dialogue.say("c12_clue_" + k, false, true)
	_refresh_prompts()


func _search_locker(_b: Node) -> void:
	if Game.has_flag("ch12_fuse_found"):
		return
	if not _opened("fuse"):
		_open_locker("fuse", "FuseLockerDoor", -108.0, L(LOCKER + Vector3(0, 1.0, 0)))
		return
	Game.add_item("station_fuse")
	Sfx.play("pickup", player.global_position, -4.0)
	Game.set_flag("ch12_fuse_found")
	await _to_hand("FuseItem")
	Dialogue.say("c12_fuse", false, true)
	_refresh_prompts()
	_guide()


func _use_panel(_b: Node) -> void:
	if Game.has_flag("ch12_power_on") or _busy.get("power", false):
		return
	if not Game.has_item("station_fuse"):
		Dialogue.say("c12_panel_nofuse", false, true)
		return
	_busy["power"] = true
	report["power_runs"] += 1
	_hold(true)
	await _panel_sequence()
	Game.remove_item("station_fuse")
	Game.set_flag("ch12_power_on")
	# the lights come back; a deep sound from below; the building shakes; the companion reacts
	_set_power(true, false)
	await get_tree().create_timer(1.2, false).timeout
	_play("below", L(Vector3(8.0, -8.0, 50.0)), 4.0)
	await _shake(1.6, 0.05)
	await c9._talk_group("c12_power", [_comp()])
	_hold(false)
	_busy["power"] = false
	_refresh_prompts()
	_guide()


func _lamp(i: int, col: Color) -> void:
	if panel_node == null:
		return
	var mi := panel_node.find_child("Lamp%d" % i, true, false) as MeshInstance3D
	if mi == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = col * 0.5
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.4 if col.g > 0.4 or col.r > 0.4 else 0.2
	mi.material_override = m


func _panel_idle() -> void:
	for i in 6:
		_lamp(i + 1, Color(0.25, 0.03, 0.02))
	if panel_node == null:
		return
	for i in 3:
		var nd := panel_node.find_child("Needle%d" % (i + 1), true, false) as Node3D
		if nd:
			nd.rotation.z = deg_to_rad(70.0)


## The control cabinet, step by step (first person, the camera close on the panel): the fuse goes in, the three breakers are thrown one by one
## (a lamp and a gauge answer each), then the main lever comes down: a clunk, a spark, and the building hums.
func _panel_sequence() -> void:
	var cam := Camera3D.new()
	cam.name = "PanelCam"
	world.add_child(cam)
	cam.fov = 52.0
	cam.global_transform = player.camera.global_transform
	cam.current = true
	# the main fuse, into the box on the wall beside the cabinet
	var from := cam.global_transform
	var at_box := Transform3D(Basis(), L(FUSE_BOX) + Vector3(-1.05, 0.12, -0.12)).looking_at(L(FUSE_BOX), Vector3.UP)
	var tw := create_tween()
	tw.tween_method(func(k: float): cam.global_transform = from.interpolate_with(at_box, k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	var fuse := VeilPlaces.part(station, "MainFuse")
	if fuse:
		var home := fuse.position
		fuse.visible = true
		fuse.position = home + Vector3(-0.3, 0.02, 0.0)
		var tf := create_tween()
		tf.tween_property(fuse, "position", home, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await tf.finished
	Sfx.play("door_close", L(FUSE_BOX), -2.0, 1.9)
	_lamp(1, Color(1.0, 0.7, 0.1))
	await get_tree().create_timer(0.45, false).timeout
	# across to the cabinet
	# (far enough back that the needles, the lamps and the three breakers stand above the plate at the foot of the screen, breaker_puzzle.gd)
	var front := L(PANEL) + Vector3(-2.35, 1.3, 0.0)
	var look := L(PANEL) + Vector3(0.0, 0.74, 0.0)
	create_tween().tween_property(cam, "fov", 62.0, 1.2)
	var at_panel := Transform3D(Basis(), front).looking_at(look, Vector3.UP)
	var tw2 := create_tween()
	tw2.tween_method(func(k: float): cam.global_transform = at_box.interpolate_with(at_panel, k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	# the load on the three lines has to be right before the main lever holds: the player's own work (breaker_puzzle.gd)
	var lever := panel_node.find_child("MainLever", true, false) as Node3D
	var pz := VeilBreakerPuzzle.new()
	for part in ["Switch1", "Switch2", "Switch3", "MainLever"]:
		pz.spots.append(panel_node.find_child(part, true, false))
	add_child(pz)
	pz.moved.connect(func(i: int, at: int, ln: Array):
		_breaker(i, at, ln)
		Sfx.play("door_close", L(PANEL) + Vector3(-0.2, 0.8, -0.5 + 0.5 * i), -4.0, 1.5 + 0.15 * at))
	pz.tripped.connect(func():
		_spark(L(PANEL) + Vector3(-0.2, 0.3, 0.0))
		Sfx.play("door_close", L(PANEL), 6.0, 0.8)
		if lever:
			var tl := create_tween()
			tl.tween_property(lever, "rotation:x", deg_to_rad(20.0), 0.18)
			tl.tween_property(lever, "rotation:x", deg_to_rad(-40.0), 0.35).set_trans(Tween.TRANS_BOUNCE)
		for i in 3:
			_breaker(i, 0, [0, 0, 0])
		report["trips"] = int(report.get("trips", 0)) + 1)
	await pz.run()
	pz.queue_free()
	# the main lever holds
	if lever:
		var t3 := create_tween()
		t3.tween_property(lever, "rotation:x", deg_to_rad(35.0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await t3.finished
	Sfx.play("door_close", L(PANEL), 6.0, 0.55)
	_spark(L(PANEL) + Vector3(-0.2, 0.3, 0.0))
	for i in 6:
		_lamp(i + 1, Color(0.2, 1.0, 0.35))
	for i in 3:
		var nd := panel_node.find_child("Needle%d" % (i + 1), true, false) as Node3D
		if nd:
			create_tween().tween_property(nd, "rotation:z", 0.0, 0.4)
	await get_tree().create_timer(0.8, false).timeout
	player.camera.current = true
	cam.queue_free()


func _breaker(i: int, at: int, ln: Array) -> void:
	var sw := panel_node.find_child("Switch%d" % (i + 1), true, false) as Node3D
	if sw:
		create_tween().tween_property(sw, "rotation:x", deg_to_rad(-35.0 + 35.0 * at), 0.16).set_trans(Tween.TRANS_BACK)
	for k in 3:
		var nd := panel_node.find_child("Needle%d" % (k + 1), true, false) as Node3D
		if nd:
			create_tween().tween_property(nd, "rotation:z", deg_to_rad(70.0 - 140.0 * float(ln[k]) / 6.0), 0.4).set_trans(Tween.TRANS_BACK)
		_lamp(2 + k, Color(0.2, 1.0, 0.35) if int(ln[k]) == VeilBreakerPuzzle.GOAL else (Color(1.0, 0.2, 0.1) if int(ln[k]) > VeilBreakerPuzzle.GOAL else Color(0.25, 0.03, 0.02)))


func _spark(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 18
	p.lifetime = 0.5
	p.direction = Vector3(-1, 0.4, 0)
	p.spread = 50.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -9.0, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.radial_segments = 4
	sm.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.3)
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.5, false).timeout.connect(p.queue_free)
	var l := _light(at, 4.0, 4.0, Color(0.7, 0.8, 1.0))
	get_tree().create_timer(0.25, false).timeout.connect(l.queue_free)


func _set_power(on: bool, instant: bool) -> void:
	if instant:
		VeilPlaces.light(station, "lamp_pw", on)
		VeilPlaces.light(station, "lamp_em", not on)
		VeilPlaces.light(station, "lamp_lo", on)
		_door_lamp(on)
		for i in lights.size():
			(lights[i] as OmniLight3D).light_energy = (1.1 if i > 0 else 0.35) if on else (0.35 if i == 0 else 0.0)
		for l in low_lights:
			(l as OmniLight3D).light_energy = 0.55 if on else 0.0
		if on and not _hum_player.playing:
			_hum_player.play()
		return
	_hum_player.play()
	for k in 6:
		VeilPlaces.light(station, "lamp_pw", 1.0 if k % 2 == 1 else 0.12)
		for i in lights.size():
			(lights[i] as OmniLight3D).light_energy = (1.1 if k % 2 == 1 else 0.15) if i > 0 else 0.35
		await get_tree().create_timer(0.12 + 0.05 * k, false).timeout
	_set_power(true, true)


func _use_access(_b: Node) -> void:
	if Game.has_flag("ch12_chase_started") and not Game.has_flag("ch12_door_secured"):
		_secure_door()
		return
	if Game.has_flag("ch12_access_open") or _busy.get("access", false):
		return
	_push_button()
	if not Game.has_flag("ch12_power_on"):
		Dialogue.say("c12_access_locked", false, true)
		return
	_busy["access"] = true
	Game.set_flag("ch12_access_open")
	Sfx.play("door_open", L(ACCESS), -2.0, 0.5)
	await _slide(access_door, true, 2.0)
	_busy["access"] = false
	_refresh_prompts()
	_guide()


func _search_low_locker(_b: Node) -> void:
	if Game.has_flag("ch12_low_locker"):
		return
	if not _opened("low"):
		_open_locker("low", "LowLockerDoor", -100.0, L(LOW_LOCKER + Vector3(0, 1.0, 0)))
		return
	Game.add_item("batteries")
	Game.add_item("painkillers")
	Game.set_flag("ch12_low_locker")
	Sfx.play("pickup", player.global_position, -4.0)
	await _to_hand("LowLockerItems")
	Dialogue.say("c12_low_locker", false, true)
	_refresh_prompts()


func _force_seal(_b: Node) -> void:
	if Game.has_flag("ch12_chamber_open") or _busy.get("seal", false):
		return
	var c := _comp()
	if c.global_position.distance_to(player.global_position) > 8.0:
		_hint("It won't move alone. Wait for %s." % companion())
		return
	_busy["seal"] = true
	_hold(true)
	Sfx.play("door_open", L(SEAL), 0.0, 0.4)
	await _slide(seal_door, true, 2.6)
	Game.set_flag("ch12_chamber_open")
	world.save_checkpoint("chapter13_underground")
	_hold(false)
	_busy["seal"] = false
	await c9._talk_group("c12_chamber", [c])
	_refresh_prompts()
	_guide()


# ------------------------------------------------------------------ scene 3: the records, the Skitter
func _take_records(_b: Node) -> void:
	if Game.has_flag("ch12_records_taken") or _busy.get("records", false):
		return
	_busy["records"] = true
	_hold(true)
	# scratching in the shaft, movement behind the grate; "not yet"
	_play("scratch", L(VENT), 2.0)
	await c8._turn_to(L(VENT), 1.0)
	_shake_grate()
	await c9._talk_group("c12_not_yet", [_comp()])
	_hold(true)                                      # (a talk gives the controls back)
	await c8._turn_to(L(RECORDS + Vector3(0, 0.6, 0)), 0.6)
	if not Game.has_item("underground_records"):
		Game.add_item("underground_records")
	if records_prop:
		records_prop.visible = false
	Sfx.play("pickup", player.global_position, -4.0)
	Game.set_flag("ch12_records_taken")
	# the nest comes out of the vent (a cinematic: the grate tears off, the Skitters pour out and scatter), then the one that hunts: the companion shouts, control is back
	await _vent_cinematic()
	_start_chase(false)
	Dialogue.say("c12_move", false, true)
	_hold(false)
	_busy["records"] = false
	_refresh_prompts()
	_guide()


func _shake_grate() -> void:
	if not is_instance_valid(grate):
		return
	var tw := create_tween()
	for i in 8:
		tw.tween_property(grate, "rotation:x", deg_to_rad(-3.0 if i % 2 == 0 else 1.5), 0.07)
	tw.tween_property(grate, "rotation:x", 0.0, 0.08)


var _grate_burst := false


## The Skitters in the vent, in three shots: the eyes go to the rattling grate and creep towards it, straight on; a beat of nothing; then from the floor of the chamber, wide, as it is torn off and
## three of them come out and turn; then through the player's own eyes, facing them, and round to the way out. The three that are seen are the three that hunt: nothing appears or goes.
func _vent_cinematic() -> void:
	var vent := L(Vector3(24.0, -5.45, 64.7))
	_make_pack()
	for i in 3:
		pack.add(L(Vector3(24.9 + 0.75 * i, -5.98, [64.7, 64.35, 65.05][i])), -PI * 0.5)
	skitter = pack.lead()
	var cam := Camera3D.new()
	cam.name = "VentCam"
	world.add_child(cam)
	cam.fov = player.camera.fov
	cam.near = 0.03
	var from: Transform3D = player.camera.global_transform
	cam.global_transform = from
	cam.current = true
	# shot 1: a slow, level push from the player's eyes to in front of the grate
	var end := L(Vector3(21.7, -5.0, 64.0))
	var via := Vector3(end.x, from.origin.y, from.origin.z).lerp(from.origin, 0.35)
	var fov0 := cam.fov
	var q0 := from.basis.get_rotation_quaternion()
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var at := from.origin.lerp(via, k).lerp(via.lerp(end, k), k)
		var look := Transform3D(Basis(), at).looking_at(vent, Vector3.UP).basis.get_rotation_quaternion()
		cam.global_transform = Transform3D(Basis(q0.slerp(look, smoothstep(0.0, 0.35, k))), at)
		cam.fov = lerpf(fov0, 48.0, k), 0.0, 1.0, 2.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play("scratch", vent, 3.0)
	await get_tree().create_timer(0.9, false).timeout
	_shake_grate()
	Sfx.bank_at("sk_stalk", vent, 2.0)
	await get_tree().create_timer(1.1, false).timeout
	_play("scratch", vent, 6.0)
	_shake_grate()
	if tw.is_running():
		await tw.finished
	await get_tree().create_timer(0.75, false).timeout           # ...and nothing
	# shot 2 (cut): low in the chamber, wide: the grate goes, they pour out side by side and find the player
	var c2 := L(Vector3(17.6, -4.95, 62.9))
	var mid := L(Vector3(23.2, -5.35, 64.2))
	cam.fov = 60.0
	cam.global_transform = Transform3D(Basis(), c2).looking_at(mid, Vector3.UP)
	_grate_burst = true
	if is_instance_valid(grate):
		var g := create_tween().set_parallel(true)
		g.tween_property(grate, "rotation:x", deg_to_rad(-100.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		g.tween_property(grate, "position:y", grate.position.y - 0.25, 0.35)
	Sfx.jumpscare("burst")
	Sfx.play("door_close", vent, 8.0, 1.3)
	_play("clank", vent, 8.0)
	_dust_at(vent + Vector3(-0.6, 0.0, 0.0))
	_shake_cam(cam, 0.7, 0.05)
	var pl := player.global_position
	var out := [[Vector3(23.2, -6.0, 64.7), Vector3(21.7, -6.0, 64.3)], [Vector3(23.2, -6.0, 64.5), Vector3(22.4, -6.0, 62.8)], [Vector3(23.2, -6.0, 64.9), Vector3(21.9, -6.0, 65.7)]]
	for i in 3:
		_run_out(pack.members[i]["n"], out[i].map(func(p): return L(p)), 4.6 - 0.5 * i, 0.12 + 0.3 * i, pl)
	Sfx.bank_at("sk_fury", vent, 6.0, 12.0)
	var push := create_tween()
	push.tween_property(cam, "global_position", c2 + Vector3(-0.35, 0.06, -0.1), 1.9)
	await get_tree().create_timer(1.95, false).timeout
	# shot 3 (cut): the player's own eyes, already on them; then round to the only way out
	var l: Vector3 = (skitter.global_position + Vector3(0, 0.5, 0) - player.camera.global_position).normalized()
	player.set_yaw_pitch(atan2(-l.x, -l.z), clampf(asin(l.y), -0.7, 0.5))
	player.camera.current = true
	cam.queue_free()
	Sfx.bank_at("ss_hiss", skitter.global_position, 4.0)
	await get_tree().create_timer(0.6, false).timeout
	await c8._turn_to(L(Vector3(15.0, -4.6, 61.0)), 0.45)


## One Skitter leaves the duct by these points and stops, turned to the one it has found.
func _run_out(sk: Node3D, pts: Array, speed: float, delay: float, prey: Vector3) -> void:
	await get_tree().create_timer(delay, false).timeout
	for p in pts:
		if not is_instance_valid(sk):
			return
		VeilCreatureLook.skitter_anim(sk, "scuttle", speed)
		var from := sk.global_position
		var d: Vector3 = (p as Vector3) - from
		var secs := maxf(d.length() / speed, 0.05)
		var yaw := atan2(d.x, d.z)
		var y0 := sk.rotation.y
		var t := 0.0
		while t < secs:
			await Game.clock.frame
			if not is_instance_valid(sk):
				return
			t += get_process_delta_time()
			sk.global_position = from.lerp(p, minf(t / secs, 1.0))
			sk.rotation.y = lerp_angle(y0, yaw, minf(t / 0.18, 1.0))
	VeilCreatureLook.skitter_anim(sk, "idle")
	var y1 := sk.rotation.y
	var to := prey - sk.global_position
	var t2 := create_tween()
	t2.tween_method(func(k: float): sk.rotation.y = lerp_angle(y1, atan2(to.x, to.z), k), 0.0, 1.0, 0.3)


func _make_pack() -> void:
	pack = PACK.new()
	pack.name = "C12_Pack"
	world.add_child(pack)
	pack.setup(world, CHASE.map(func(p): return L(p)))
	pack.room = AABB(L(Vector3(16.5, -7.0, 55.5)), Vector3(7.0, 4.0, 11.0))
	pack.slow_from = pack.project(L(Vector3(0.0, -6.0, 41.2)))
	pack.cap = pack.project(L(Vector3(0.0, 0.0, 28.75)))
	pack.reached.connect(_pack_through)


func _shake_cam(cam: Camera3D, seconds: float, amp: float) -> void:
	var t := 0.0
	while t < seconds and is_instance_valid(cam):
		cam.h_offset = randf_range(-amp, amp)
		cam.v_offset = randf_range(-amp, amp)
		await Game.clock.frame
		t += get_process_delta_time()
	if is_instance_valid(cam):
		cam.h_offset = 0.0
		cam.v_offset = 0.0


func _dust_at(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 30
	p.lifetime = 2.2
	p.direction = Vector3(-1, 0.2, 0)
	p.spread = 70.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -0.15, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	var sm := SphereMesh.new()
	sm.radius = 0.18
	sm.height = 0.36
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.28, 0.24, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(3.5, false).timeout.connect(p.queue_free)


## The three hunt. `restoring`: a load or a retry in the middle of it: always the same fair beginning, the records just taken, the way out ahead.
func _start_chase(restoring: bool) -> void:
	if pack != null and pack.active:
		return
	report["chase_runs"] += 1
	Game.set_flag("ch12_chase_started")
	var k := companion()
	if restoring:
		_make_pack()
		for i in 3:
			pack.add(L([Vector3(21.7, -6.0, 64.3), Vector3(22.4, -6.0, 62.8), Vector3(21.9, -6.0, 65.7)][i]), PI)
		skitter = pack.lead()
		_grate_burst = true
		_restart_chase(k)
	else:
		pack.start(0.55)
		_companion_runs(k)
	Sfx.play_music(CHASE_MUSIC, true, -3.0, 0.3)
	_refresh_prompts()


func _companion_runs(k: String) -> void:
	(c9.follows[k] as VeilCompanionFollow).stop()
	var an = world.animators.get(k)
	if an:
		var n := _node(k)
		var pts: Array = EDDIE_RUN.map(func(p): return L(p))
		var f := n.get_parent_node_3d()
		an.walk_to(pts.map(func(p): return f.to_local(p)) if f else pts, 5.0)


func _restart_chase(k: String) -> void:
	_hold(true)
	for i in 3:                                      # after the world has put the player back where the save says
		await Game.clock.tick
	player.global_position = L(RECORDS_STAND)
	player.velocity = Vector3.ZERO
	player.health = maxf(player.health, 60.0)
	player.health_changed.emit(player.health, player.MAX_HEALTH)
	var d := L(Vector3(15.0, -6.0, 61.0)) - player.global_position
	player.set_yaw_pitch(atan2(-d.x, -d.z), 0.0)
	(c9.follows[k] as VeilCompanionFollow).stop()
	world.place_survivor(_node(k), L(Vector3(17.8, -6.0, 60.2)))
	await get_tree().create_timer(1.6, false).timeout       # (the picture comes back)
	_hold(false)
	Dialogue.say("c12_move", false, true)
	_companion_runs(k)
	pack.start(0.9)


var _late_t := 0.0
var _called_button := false


func _chase_tick(delta: float) -> void:
	if pack == null or not is_instance_valid(pack) or not pack.active:
		return
	report["hits"] = pack.report["hits"]
	report["skitter_max_step"] = pack.report["max_step"]
	var z := (player.global_position - FAC).z
	var up := (player.global_position - FAC).y > -0.6
	# nobody dies because the companion was slow: the pack is held on the ramp until they are both through, and a companion who is stuck is brought up
	var c := _comp()
	var through := (c.global_position - FAC).z < 27.6 and (c.global_position - FAC).y > -0.6
	pack.hold_at = INF if through else pack.cap - 4.5
	if up and z < 27.6 and not through:
		_late_t += delta
		if _late_t > 2.5:
			_late_t = 0.0
			world.place_survivor(c, L(Vector3(-0.6, 0.0, 23.6)))
	if up and z < 28.4 and not _called_button:
		_called_button = true
		Dialogue.say("c12_button", false, true)


## The first of them is through the open door: the player was too late.
func _pack_through() -> void:
	if Game.has_flag("ch12_door_secured") or _busy.get("secure", false) or _busy.get("caught", false):
		return
	_busy["caught"] = true
	report["caught"] = int(report.get("caught", 0)) + 1
	_hold(true)
	var l: Node3D = pack.lead()
	VeilCreatureLook.skitter_anim(l, "attack")
	Sfx.jumpscare("skitter")
	var eye: Vector3 = player.camera.global_position
	c8._turn_to(l.global_position + Vector3(0, 0.6, 0), 0.22)
	var from := l.global_position
	var to := eye + (from - eye).normalized() * 0.75 - Vector3(0, 0.75, 0)
	var t := 0.0
	while t < 0.42:
		await Game.clock.frame
		t += get_process_delta_time()
		var k := minf(t / 0.42, 1.0)
		l.global_position = from.lerp(to, k * k) + Vector3(0, sin(k * PI) * 0.35, 0)
		var d := eye - l.global_position
		l.rotation = Vector3(0, atan2(d.x, d.z), 0)
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 1.0)
	player.damage(9999.0, l.global_position)          # YOU DIED; RETRY starts the chase again (_restart_chase)


func _clear(a: Vector3, b: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.5, 0), b + Vector3(0, 0.5, 0), 1, [player.get_rid()])
	return space.intersect_ray(q).is_empty()


## The yellow button: the only thing that shuts it. The pack is on the other side of the steel, or this is never reached.
func _secure_door() -> void:
	if Game.has_flag("ch12_door_secured") or _busy.get("secure", false) or _busy.get("caught", false):
		return
	var lp := player.global_position - FAC
	if lp.z > 27.6 or lp.y < -0.5:
		_hint("Get through the door first!")
		return
	var c := _comp()
	if (c.global_position - FAC).z > 27.6:
		_hint("Wait for %s!" % companion())
		return
	_busy["secure"] = true
	_push_button()
	var pk := pack
	if pk != null and is_instance_valid(pk):
		pk.shut_out()                                # they run at it, and it is shut on them
		pk.on_blow = _door_blow
	await _slide(access_door, false, 0.5)
	Sfx.play("door_close", L(ACCESS), 6.0, 0.6)
	Game.set_flag("ch12_door_secured")
	Sfx.play_music(Sfx.MUSIC_GAMEPLAY, true, -14.0, 4.0)
	skitter = null
	pack = null
	_refresh_prompts()
	await c8._turn_to(L(ACCESS), 0.5)
	await get_tree().create_timer(4.2 if pk != null else 0.3, false).timeout
	_busy["secure"] = false
	_sound_below()


## One of them throws itself at the shut door: it jumps in its frame, dust comes down.
func _door_blow(i: int) -> void:
	Sfx.play("door_close", L(ACCESS), 9.0, 0.42 + 0.05 * i)
	_play("clank", L(ACCESS), 2.0)
	Sfx.bank_at("sk_fury", L(ACCESS + Vector3(0, -0.6, 0.8)), -2.0)
	_dust_at(L(ACCESS + Vector3(0, 1.5, -0.3)))
	_shake(0.3, 0.03)
	var z := access_door.position.z
	var tw := create_tween()
	tw.tween_property(access_door, "position:z", z - 0.05, 0.04)
	tw.tween_property(access_door, "position:z", z, 0.16)


## The quiet, then something enormous moves far below (first person; nothing is shown).
func _sound_below() -> void:
	report["below_runs"] += 1
	_hold(true)
	var k := companion()
	var an = world.animators.get(k)
	if an:
		an.walk_to([])
	Sfx.stop_ambience()
	_hum_player.stop()
	await get_tree().create_timer(2.2, false).timeout
	_play("below", L(Vector3(0.0, -14.0, 40.0)), 8.0)
	_dust()
	_shake(3.0, 0.035)
	await c8._turn_to(L(Vector3(0.0, 1.3, 28.0)), 3.0)
	await get_tree().create_timer(0.4, false).timeout
	await c9._talk_group("c12_below", [_comp()])
	Sfx.start_ambience()
	_hum_player.play()
	world.save_checkpoint("chapter13_escaped")
	_hold(false)
	_supply_choice()


func _dust() -> void:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 2.2
	p.one_shot = true
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.5, 0.05, 3.0)
	p.gravity = Vector3(0, -1.2, 0)
	var m := QuadMesh.new()
	m.size = Vector2(0.04, 0.04)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.68, 0.62)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.material = mat
	p.mesh = m
	world.add_child(p)
	p.global_position = L(Vector3(0.0, 3.1, 25.0))
	p.emitting = true
	get_tree().create_timer(4.0, false).timeout.connect(p.queue_free)


func _shake(seconds: float, amp: float) -> void:
	var cam: Camera3D = player.camera
	var t := 0.0
	while t < seconds:
		cam.h_offset = randf_range(-amp, amp)
		cam.v_offset = randf_range(-amp, amp)
		await Game.clock.frame
		t += get_process_delta_time()
	cam.h_offset = 0.0
	cam.v_offset = 0.0


# ------------------------------------------------------------------ scene 4: take the supplies or leave now
func _supply_choice() -> void:
	if Game.has_flag("ch12_supply_choice") or _busy.get("choice", false):
		return
	_busy["choice"] = true
	await c8._turn_to(L(CABINET + Vector3(0, 1.0, 0)), 0.8)
	var i: int = await p4.choice.ask("An equipment cabinet, still shut. Dust is still falling.", ["Take the supplies (it will take a minute)", "Leave now"], player)
	if i == 0:
		_supplies_door(true, 0.7)
		Sfx.play("door_open", L(CABINET + Vector3(0, 1.0, 0)), -4.0, 1.3)
		await get_tree().create_timer(0.7, false).timeout
		_busy["cabinet"] = true                              # it stands open: the player empties it with their own hand
		_refresh_prompts()
		_hint("Empty the cabinet.")
		while _busy.get("cabinet", false) and is_inside_tree():
			await Game.clock.frame
		await _to_hand("SuppliesItems")
		Game.set_flag("ch12_supplies_taken")
		st()["supplies"] = "taken"
		Dialogue.say("c12_took", false, true)
	else:
		Game.set_flag("ch12_left_now")
		st()["supplies"] = "left"
		Dialogue.say("c12_left", false, true)
	Game.set_flag("ch12_supply_choice")
	var k := companion()
	c9._start_follow(k)
	_busy["choice"] = false
	_refresh_prompts()
	_guide()


## Everything that is on its shelves goes into the bag: what is seen is what is had (owner's note #148).
const CHASE_MUSIC := "res://game/audio/library/music_spider_run_LOOP.wav"
const SUPPLIES := ["batteries", "batteries", "painkillers", "painkillers", "painkillers", "water_bottle", "water_bottle", "canned_food", "canned_food"]


func _take_supplies(_b: Node) -> void:
	if not _busy.get("cabinet", false):
		return
	for item in SUPPLIES:
		Game.add_item(item)
	Sfx.play("pickup", player.global_position, -3.0)
	Sfx.play("pickup", player.global_position, -5.0, 0.8)
	_hint("2 batteries, 3 painkillers, 2 water, 2 cans of food.")
	_busy["cabinet"] = false
	_refresh_prompts()


## Taking the supplies cost time: something is out by the road on the way back (it can be avoided).
func _spawn_prowler() -> void:
	if hound != null:
		return
	var at := Vector3(-97.0, 0.1, -12.0)
	hound = (load(VeilMeshyNpcs.monster_scene(HOUND_PATH)) as PackedScene).instantiate() as Node3D
	hound.name = "C12_Hound"
	world.add_child(hound)
	hound.global_position = at
	VeilCreatureLook.apply_skitter(hound, at.y)
	var ai: Node = HOUND_AI.new()
	ai.name = "AI"
	hound.add_child(ai)
	ai.leash = 16.0
	ai.setup(hound, player, [at, at + Vector3(6.0, 0.0, -6.0)])


# ------------------------------------------------------------------ scene 5: back at the mill house, the map
func _return_tick() -> void:
	if not Game.has_flag("ch12_left_station") or Game.has_flag("ch12_returned") or _busy.get("return", false):
		return
	if not c10.inside_room(player):
		return
	_busy["return"] = true
	Game.set_flag("ch12_returned")
	if hound and is_instance_valid(hound):
		hound.queue_free()
		hound = null
	var k := companion()
	(c9.follows[k] as VeilCompanionFollow).stop()
	world.npc_walk(k, c10.hl(c10.SPOTS[k]), 1.6)
	var a = world.animators.get(k)
	if a:
		a.set_mood("calm")
	world.save_checkpoint("chapter13_return")
	await get_tree().create_timer(1.5, false).timeout
	await c9._talk_group("c12_return", [_node("Ruth"), _node("Eddie")])
	_busy["return"] = false
	_ending()


func _place_map() -> void:
	if map_prop != null:
		return
	map_prop = SPREAD_MAP.new()
	map_prop.name = "C12_Map"
	world.add_child(map_prop)
	# its foot towards whoever looks at it, squared to the room; the same way round after a load
	if not st().has("map_turn"):
		var d: Vector3 = c10.house.to_local(player.global_position) - MAP_SPOT
		st()["map_turn"] = snappedf(atan2(d.x, d.z), PI * 0.5) if Game.has_flag("ch12_returned") and Vector2(d.x, d.z).length() < 6.0 else 0.0
	map_prop.global_transform = Transform3D(c10.house.global_transform.basis * Basis(Vector3.UP, float(st()["map_turn"]) + 0.06), c10.hl(MAP_SPOT))


func _ending() -> void:
	if Game.has_flag("chapter_12_complete") or _busy.get("ending", false):
		return
	_busy["ending"] = true
	report["ending_runs"] += 1
	_hold(true)
	var cam: Camera3D = player.camera
	var fov0 := cam.fov
	await c8._turn_to(c10.hl(MAP_SPOT), 1.0)
	if map_prop == null:                             # spread out on the floor under their eyes, not simply there
		_place_map()
		await map_prop.unfold()
	var tz := create_tween()
	tz.tween_property(cam, "fov", fov0 * 0.7, 1.4).set_trans(Tween.TRANS_SINE)
	await tz.finished
	_hold(false)
	var npcs: Array = [_node("Ruth"), _node("Eddie")]
	await c9._talk_group("c12_map", npcs)
	_hold(true)
	await c8._turn_to(map_prop.global_position, 0.4)
	_play("below", map_prop.global_position + Vector3(0, -6.0, 0), -6.0)
	var tm := create_tween()
	tm.tween_property(cam, "fov", fov0 * 0.42, 4.0).set_trans(Tween.TRANS_SINE)
	await tm.finished
	await hud.fade_to(1.0, 1.5)
	cam.fov = fov0
	report["ending_fov_restored"] = absf(cam.fov - fov0) < 0.01
	Game.set_flag("chapter_12_complete")             # Chapter 14 is NOT started here
	st()["completed"] = {"roster": group(), "records": Game.has_item("underground_records"), "supplies": st().get("supplies", "")}
	world.save_checkpoint("chapter13_end")
	await hud.chapter_complete(CHAPTER)
	_busy["ending"] = false
	_guide()
	_start_chapter13(false)                          # displayed Chapter 14 starts at the mill house


## The next chapter (displayed CHAPTER 14 "Into the Veil", internally chapter13.gd).
var chapter13: Node
func _start_chapter13(restoring: bool) -> void:
	if chapter13 != null:
		return
	if not Game.has_flag("ch12_noah_found"):
		Game.set_flag("ch12_noah_na")                  # a storyline that went on without the rescue (older saves, chapter select): it does not apply any more
	chapter13 = load("res://game/world/chapter13.gd").new()
	chapter13.name = "Chapter13"
	add_child(chapter13)
	chapter13.begin(world, self, restoring)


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
	p.unit_size = 18.0
	p.max_distance = 120.0
	world.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _process(delta: float) -> void:
	_chase_tick(delta)
	_flicker_t -= delta
	if _flicker_t <= 0.0:
		_flicker_t = randf_range(0.08, 0.6)
		for l in street_lamps:
			(l as OmniLight3D).light_energy = 0.15 if randf() < 0.3 else 1.2
	_tick -= delta
	if _tick > 0.0 or player == null:
		return
	_tick = 0.2
	noah.tick(0.2)
	if its.has("npc_Eddie") and chapter13 == null:
		var talk: bool = Game.has_flag("ch12_started") and not Game.has_flag("ch12_set_out") and not _busy.get("talk", false) \
			and not _busy.get("prep", false) and not _busy.get("opening", false)
		_set_prompt("npc_Eddie", "[E] Talk" if talk else "")
	var p := player.global_position
	var outside: bool = Game.has_flag("ch12_set_out") and not Game.has_flag("ch12_returned") and p.y > -20.0
	# the journey: distant metal sounds, Eddie on the fog (once)
	if outside:
		_noise_t -= 0.2
		if _noise_t <= 0.0:
			_noise_t = randf_range(14.0, 26.0)
			var a := randf() * TAU
			_play("clank", p + Vector3(cos(a), 0.0, sin(a)) * 32.0 + Vector3(0, 3, 0), -2.0)
		if not Game.has_flag("ch12_fog_talk") and not Game.has_flag("ch12_station_reached") and p.distance_to(c10.hl(c10.PORCH)) > 14.0 \
				and not Dialogue.is_busy() and not world.conversing:
			Game.set_flag("ch12_fog_talk")
			Dialogue.say("c12_fog", false, true)
	# drips in the tunnels
	if p.y < -40.0:
		_drip_t -= 0.2
		if _drip_t <= 0.0:
			_drip_t = randf_range(2.5, 6.0)
			Sfx.play("splash", p + Vector3(randf_range(-4, 4), 2.0, randf_range(-4, 4)), -18.0, randf_range(1.4, 2.2))
	if Game.has_flag("ch12_power_on") and not Game.has_flag("ch12_descended") and (p - FAC).z > 30.0 and (p - FAC).y < -2.0:
		Game.set_flag("ch12_descended")
		_refresh_prompts()
	_return_tick()
	if not _busy.get("records", false) and not _busy.get("ending", false):
		_guide()
