class_name VeilGroundDust
extends RefCounted
## THE VEIL - what flies when the street breaks: a low ring of dust that rolls outward, and grit thrown up that falls back. One shot, gone by itself.


static func puff(world: Node, at: Vector3, big := 1.0) -> void:
	_burst(world, at, 26, 1.7, Vector3(0, 0.35, 0), 80.0, 1.6 * big, 3.4 * big, Vector3(0, -0.4, 0), 0.75 * big, Color(0.33, 0.31, 0.29, 0.34), true)
	_burst(world, at, 34, 1.1, Vector3(0, 1, 0), 32.0, 3.0 * big, 6.5 * big, Vector3(0, -11.0, 0), 0.07, Color(0.12, 0.115, 0.11, 1.0), false)


static func _burst(world: Node, at: Vector3, n: int, life: float, dir: Vector3, spread: float, v0: float, v1: float, g: Vector3, size: float, col: Color, soft: bool) -> void:
	var p := CPUParticles3D.new()
	p.name = "GroundDust"
	p.amount = n
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.damping_min = 1.2 if soft else 0.0
	p.damping_max = 2.0 if soft else 0.0
	p.gravity = g
	p.angle_max = 360.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if soft:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var t := GradientTexture2D.new()
		t.width = 32
		t.height = 32
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		t.gradient = gr
		m.albedo_texture = t
		var c := Curve.new()
		c.add_point(Vector2(0, 0.5))
		c.add_point(Vector2(1, 1.6))
		c.max_value = 2.0
		p.scale_amount_curve = c
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = fade
	q.material = m
	p.mesh = q
	world.add_child(p)
	p.global_position = at + Vector3(0, 0.1, 0)
	p.emitting = true
	world.get_tree().create_timer(life * 2.0 + 0.2, false).timeout.connect(p.queue_free)
