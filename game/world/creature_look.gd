extends RefCounted
class_name VeilCreatureLook
## THE VEIL - how the giant creatures are drawn in the town (one place, used by the supermarket encounter and the
## death cinematic). The Colossus (and, with apply_ground, the Hounds) keeps its own Pack 07 textures but goes through colossus_veil.gdshader: dim fixed
## moonlight (street lamps cannot blow its huge low-texel faces out to white), dark dirty bone instead of the
## atlas's light bone colours, contrast and colour sinking into the mist with height and distance, and the upper
## leg dissolving into the mist ceiling. Scene fog still applies on top.

const VEIL_SHADER := preload("res://game/world/colossus_veil.gdshader")


static func apply_colossus(c: Node3D, ground_y: float) -> int:
	return _apply(c, ground_y, {})


## Street-level creatures (Hounds): the same controlled look - their own textures, dim fixed moonlight instead of
## lamp blow-out, fading into the mist with distance - but no height concealment (they are never tall).
static func apply_ground(c: Node3D, ground_y: float) -> int:
	var n := _apply(c, ground_y, {"conceal_start": 50.0, "conceal_end": 60.0, "dissolve_start": 900.0, "dissolve_end": 1000.0,
		"albedo_mul": 0.8, "key_energy": 0.6, "ambient": 0.3, "emission_energy": 0.2})
	_arrive(c)
	return n


## The Skitter: its own textures pushed down to charcoal / dirty dark bone (its atlas reads pale grey-white under
## the street lamps), dim fixed moonlight, no emission glow; it reads in the fog by silhouette and movement.
static func apply_skitter(c: Node3D, ground_y: float) -> int:
	var n := _apply(c, ground_y, {"conceal_start": 50.0, "conceal_end": 60.0, "dissolve_start": 900.0, "dissolve_end": 1000.0,
		"albedo_mul": 0.3, "key_energy": 0.42, "ambient": 0.2, "emission_energy": 0.0, "distance_fade": 0.045})
	_arrive(c)
	return n


# ------------------------------------------------------------------ nothing comes or goes in plain sight
const FAR := 12.0                             ## from here on a creature comes out of the mist, and goes back into it


## 0 = there, 1 = the mist has it.
static func mist(c: Node3D, k: float) -> void:
	c.set_meta("mist", k)
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.get_surface_override_material_count():
			var sm := m.get_surface_override_material(i) as ShaderMaterial
			if sm:
				sm.set_shader_parameter("mist_k", k)


## Newly made, some way off: it comes out of the mist (within FAR it is there at once: a scare).
static func _arrive(c: Node3D) -> void:
	if not c.has_meta("mist"):
		arrive(c)


static func arrive(c: Node3D) -> void:
	if not c.is_inside_tree():
		return
	var cam := c.get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(c.global_position) < FAR:
		c.set_meta("mist", 0.0)
		return
	mist(c, 1.0)
	c.create_tween().tween_method(func(k: float): mist(c, k), 1.0, 0.0, 1.1)


## In place of queue_free for anything that may still be in view: back into the mist, then gone.
static func leave(c: Node, secs := 1.0) -> void:
	if c == null or not is_instance_valid(c) or c.is_queued_for_deletion() or c.has_meta("leaving"):
		return
	if not (c is Node3D) or not c.is_inside_tree() or not (c as Node3D).is_visible_in_tree():
		c.queue_free()
		return
	c.set_meta("leaving", true)
	var tw := c.create_tween()
	tw.tween_method(func(k: float): mist(c, k), float(c.get_meta("mist", 0.0)), 1.0, secs)
	tw.tween_callback(c.queue_free)


## A Skitter on somebody's face: seen by the light in their hand, not by the moon (0.0 - 1.0; its look ignores real lamps). `eye`: whose face.
static func close_up(c: Node3D, eye: Vector3, k: float) -> void:
	var to := (eye - c.global_position).normalized() + Vector3(0.25, 0.45, 0.0)
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.get_surface_override_material_count():
			var sm := m.get_surface_override_material(i) as ShaderMaterial
			if sm:
				sm.set_shader_parameter("key_dir", Vector3(-0.35, 0.8, 0.45).lerp(to, k))
				sm.set_shader_parameter("key_energy", lerpf(0.42, 1.5, k))
				sm.set_shader_parameter("ambient", lerpf(0.2, 0.42, k))
				sm.set_shader_parameter("albedo_mul", lerpf(0.3, 0.9, k))
				sm.set_shader_parameter("distance_fade", lerpf(0.045, 0.0, k))


static func _apply(c: Node3D, ground_y: float, params: Dictionary) -> int:
	var n := 0
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var sm := ShaderMaterial.new()
			sm.shader = VEIL_SHADER
			if src:
				sm.set_shader_parameter("albedo_tex", src.albedo_texture)
				sm.set_shader_parameter("emission_tex", src.emission_texture if src.emission_enabled else null)
			sm.set_shader_parameter("ground_y", ground_y)
			for k in params:
				sm.set_shader_parameter(k, params[k])
			m.set_surface_override_material(i, sm)
			n += 1
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## (QA-005) The Skitter's shipped clips: Crawl (slow), Scuttle_Fast (fast), Idle_Twitch (still), Attack_Lunge.
## Plays the one for `mode` ("idle", "crawl", "scuttle", "attack", "death"; "auto" picks by speed) with its playback speed
## matched to how fast the body actually moves (m/s). Returns the AnimationPlayer (or null).
const SKITTER_CLIPS := {"idle": "Idle_Twitch", "crawl": "Crawl", "scuttle": "Scuttle_Fast", "attack": "Attack_Lunge", "death": "Death"}
const SKITTER_NATIVE := {"Crawl": 1.2, "Scuttle_Fast": 5.0}        # m/s each clip's stride covers at speed 1.0


const DIE := "veil/Die"
const DIE_CLIP := "res://game/prototypes/monsters_meshy/skitter_death.res"      ## (game/tools/build_skitter_death.gd)


## Over on its back, thrashing, the legs drawing in one by one: put beside the clips that came with the model.
static func _dies_like_a_spider(ap: AnimationPlayer) -> bool:
	if ap.has_animation(DIE):
		return true
	var on := ap.get_node_or_null(ap.root_node)
	var a := load(DIE_CLIP) as Animation if ResourceLoader.exists(DIE_CLIP) else null
	if on == null or a == null or not on.get_node_or_null(NodePath(String(a.track_get_path(0)).get_slice(":", 0))) is Skeleton3D:      # (the old model: its own clip)
		return false
	var lib := AnimationLibrary.new()
	lib.add_animation("Die", a)
	ap.add_animation_library("veil", lib)
	return true


static func skitter_anim(c: Node3D, mode: String, speed := 0.0, blend := 0.15) -> AnimationPlayer:
	var aps := c.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return null
	var ap := aps[0] as AnimationPlayer
	if mode == "auto":
		mode = "idle" if speed < 0.15 else ("crawl" if speed < 2.4 else "scuttle")
	var clip: String = SKITTER_CLIPS.get(mode, "Idle_Twitch")
	if mode == "death" and _dies_like_a_spider(ap):
		clip = DIE
	if not ap.has_animation(clip):
		return ap
	var a := ap.get_animation(clip)
	if not clip in ["Attack_Lunge", "Death", DIE] and a.loop_mode == Animation.LOOP_NONE:
		a.loop_mode = Animation.LOOP_LINEAR
	ap.speed_scale = clampf(speed / float(SKITTER_NATIVE[clip]), 0.5, 2.2) if SKITTER_NATIVE.has(clip) else 1.0
	if ap.current_animation != clip:
		ap.play(clip, blend)
	return ap
