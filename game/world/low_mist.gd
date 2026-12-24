class_name VeilLowMist
extends RefCounted
## THE VEIL - mist that lies on a floor (owner's note #143: one flat sheet of it looked like another kind of floor): soft round puffs that drift and turn a little, low, thin, each fading in and out.
static var _tex: GradientTexture2D


static func fill(parent: Node, at: Vector3, size: Vector2, alpha := 0.16, tint := Color(0.78, 0.81, 0.85), high := 0.35) -> CPUParticles3D:
	if _tex == null:
		_tex = GradientTexture2D.new()
		_tex.width = 64
		_tex.height = 64
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
		_tex.gradient = g
	var p := CPUParticles3D.new()
	p.name = "LowMist"
	p.amount = clampi(int(size.x * size.y * 0.55), 10, 90)
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.randomness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x * 0.5, high * 0.4, size.y * 0.5)
	p.direction = Vector3(1, 0, 0.4)
	p.spread = 180.0
	p.flatness = 1.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.04
	p.initial_velocity_max = 0.16
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -4.0
	p.angular_velocity_max = 4.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.35
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 0.95)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex
	m.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA       # none of it in the face
	m.distance_fade_min_distance = 0.5
	m.distance_fade_max_distance = 2.2
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at + Vector3(0, high * 0.7, 0)
	return p
