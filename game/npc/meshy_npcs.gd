extends RefCounted
class_name VeilMeshyNpcs
## THE VEIL - the Meshy characters stand in for the old ones. ON by default. To play with the OLD characters instead launch with `-- old_npcs`
## (godot --path . -- old_npcs) or set the environment variable VEIL_OLD_NPCS=1.
## world.gd `_spawn_npc(...)` asks `model_for(speaker)`: the Meshy model (with face-texture expressions) when this speaker has one, else the old model.
## Edit MAP to change who plays whom (the slug is a folder name under game/prototypes/npc_meshy, or "protagonist" / "sarah").
const MAP := {
	"Protagonist": "protagonist", "Trailer_Driver": "protagonist", "Reflection": "protagonist",
	"Eddie": "eddie",
	"Marcus": "bearded_man",
	"Noah": "teen_blue_jacket",
	"Ruth": "elderly_woman",
	"Sarah": "police_redhair",                          # the policewoman with the ponytail (Mixamo-rigged, like most of the cast)
	"Lena": "plaid_shirt",
	# "Frank": the white-bearded man (old model only) is no longer in the town; the officer plays his scene (living_town.gd `_frank`)
	"Officer": "police_officer",
	"Cashier": "clerk_burgundy",                       # the new store clerk
	"Survivor": "store_clerk",                          # the old clerk: David (his name is set in hud.gd SPEAKER_NAMES)
	"Civilian_A": "bomber", "Civilian_B": "woman_red_plaid", "Joan": "woman_red_plaid",
	"Res_Walker": "plaid_man", "Res_Neighbour": "tan_jacket", "Res_Driveway": "bomber",
	"LT_Driver": "bomber", "LT_Window": "woman_red_plaid",
}
## Characters that have only their painted neutral face (no expression sheet): plain rigged GLBs `CHR_<slug>_Meshy.glb`, living_face.gd as their face controller.
const PLAIN := ["bomber", "clerk_burgundy", "woman_red_plaid", "tan_jacket", "plaid_man",
	"eddie", "bearded_man", "police_officer", "police_redhair", "teen_blue_jacket", "store_clerk", "police_cap", "elderly_woman"]
## Played by the Mixamo-rigged models (CHR_<slug>_Mixamo.glb): they play their own Walking / Running / Jump / Sit clips (NpcAnimator native mode). Their faces are their own painted face, bent
## by game/npc/living_face.gd (brows, lids, mouth). The old expression-face models (CHR_<slug>_FaceTex.glb) are still in the repo for when it resumes.
const MIXAMO := ["bomber", "woman_red_plaid", "tan_jacket", "eddie", "bearded_man", "police_officer", "police_redhair", "teen_blue_jacket", "store_clerk", "police_cap", "elderly_woman"]
const EXTRAS := ["bomber", "woman_red_plaid", "tan_jacket", "plaid_man"]     # the town's neighbours, walkers and drivers (LT_*)
const PROTAGONIST_GLB := "res://game/prototypes/protagonist_meshy/face/CHR_Protagonist_FaceTex.glb"


static func enabled() -> bool:
	if not FileAccess.file_exists("res://project.godot"):                    # an exported game NEVER shows the old characters, whatever a shortcut or the machine's settings say (the owner met old Ruth and Sarah, 2026-12-24)
		return true
	return not OS.get_cmdline_user_args().has("old_npcs") and OS.get_environment("VEIL_OLD_NPCS") != "1"


static func slug_for(speaker: String) -> String:
	if MAP.has(speaker):
		return String(MAP[speaker])
	if speaker.begins_with("LT_"):                   # the living town's drivers and extras
		return String(EXTRAS[absi(speaker.hash()) % EXTRAS.size()])
	return ""


## The Meshy model for this speaker, or null (old characters selected / no Meshy model for this speaker).
## The models came out 1.64 m tall: the player's eyes (1.62 m) met them at the top of the head, not the eye line. Every character is scaled up so their eyes are where the player's are.
const HEIGHT_K := 1.07
## ... except who is not grown up: Noah is 13, 1.50 m with his hair (Marcus is 1.75 m). His steps are shorter and quicker (npc_animator.gd reads the meta "build").
const BUILD := {"Noah": 0.815}


static var stand_ins: Array = []                    ## (tests) names that had to be played by somebody else: must stay empty


static func model_for(speaker: String) -> Node3D:
	var n := _model_for(speaker)
	if n == null and enabled():                       # no new model for this name, or its file would not load: somebody new all the same, never the old body
		push_warning("VeilMeshyNpcs: no new model for '%s'" % speaker)
		stand_ins.append(speaker)
		for slug in ["bomber", "tan_jacket", "woman_red_plaid"]:
			n = _plain(slug)
			if n != null:
				break
	if n != null:
		n.scale *= HEIGHT_K * float(BUILD.get(speaker, 1.0))
		n.set_meta("build", float(BUILD.get(speaker, 1.0)))
	return n


static func _model_for(speaker: String) -> Node3D:
	var slug := slug_for(speaker)
	if not enabled() or slug == "":
		return null
	match slug:
		"protagonist":
			var n := (load(PROTAGONIST_GLB) as PackedScene).instantiate() as Node3D
			VeilSarahMeshyProto.psx_look(n)
			var f := VeilProtagonistFaceTex.new()
			f.name = "FaceTex"
			n.add_child(f)
			f.setup(n)
			return n
		"sarah":
			return VeilSarahMeshyProto.instantiate(true)                  # her face is the decal face (child "Face")
	if PLAIN.has(slug):
		return _plain(slug)
	return VeilNpcFaceTex.instantiate(slug)


static func _plain(slug: String) -> Node3D:
	var ps := load("res://game/prototypes/npc_meshy/CHR_%s_Mixamo.glb" % slug if MIXAMO.has(slug) else "res://game/prototypes/npc_meshy/CHR_%s_Meshy.glb" % slug) as PackedScene
	if ps == null:
		return null
	var pn := ps.instantiate() as Node3D
	VeilSarahMeshyProto.psx_look(pn)
	var pf: Node = load("res://game/npc/living_face.gd").new()      # (their own face, bent: brows, lids, mouth)
	pf.name = "FaceTex"
	pn.add_child(pf)
	if not pf.setup(pn, slug):
		push_warning("no living face for " + slug)
	return pn


## The node that answers the world's VeilFace calls for a Meshy model.
static func face_for(model_parent: Node) -> Node:
	var ctrl: Node = model_parent.find_child("FaceTex", true, false)
	if ctrl == null:
		ctrl = model_parent.find_child("Face", true, false)
	var a := VeilMeshyNpcFace.new()
	a.setup(ctrl)
	return a


## The Meshy MONSTERS (game/prototypes/monsters_meshy) stand in for the old creatures where a scene has been converted (so far: the roof Skitter). ON by default;
## `-- old_monsters` (or VEIL_OLD_MONSTERS=1) plays with the old creatures.
static func monsters_enabled() -> bool:
	return not OS.get_cmdline_user_args().has("old_monsters") and OS.get_environment("VEIL_OLD_MONSTERS") != "1"


## The Colossus is the Meshy tripod (a searchlight eye that scans the city and locks on). `-- old_colossus` (or VEIL_OLD_COLOSSUS=1) plays the original stomping encounter.
static func tripod_enabled() -> bool:
	return not OS.get_cmdline_user_args().has("old_colossus") and OS.get_environment("VEIL_OLD_COLOSSUS") != "1"


## The Skitter scene to load: the Meshy Skitter (same bones, clip names and metadata as the old one) unless `-- old_monsters`.
static func skitter_scene(old_path: String) -> String:
	return "res://game/prototypes/monsters_meshy/MON_skitter.tscn" if monsters_enabled() else old_path


## Creature scenes: the Meshy version of an old creature scene path (same interface: clip names, metadata, markers), unless `-- old_monsters`.
const MONSTER_SCENES := {
	"CRT_Shellcrawler.tscn": "res://game/prototypes/monsters_meshy/MON_crab.tscn",
	"CRT_Skitter.tscn": "res://game/prototypes/monsters_meshy/MON_skitter.tscn",
	"CRT_Hound.tscn": "res://game/prototypes/monsters_meshy/MON_hound.tscn",
	"CRT_MistTentacle_Thin.tscn": "res://game/prototypes/monsters_meshy/MON_tentacle_thin.tscn",
	"CRT_MistTentacle_Medium.tscn": "res://game/prototypes/monsters_meshy/MON_tentacle_medium.tscn",
	"CRT_MistTentacle_Large.tscn": "res://game/prototypes/monsters_meshy/MON_tentacle_large.tscn",
}


static func monster_scene(old_path: String) -> String:
	if not monsters_enabled():
		return old_path
	return String(MONSTER_SCENES.get(old_path.get_file(), old_path))
