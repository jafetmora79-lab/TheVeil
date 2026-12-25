extends SceneTree
## The town from above, for the town map and the small map (game/ui/map/greyhaven_aerial.webp; its place in the world: VeilNavMap.AERIAL). Run it again after houses, roads, trees or ground
## have changed, then --import. It needs a screen:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --script res://game/tests/render_aerial.gd -- <file.webp>
const PX := 4                              ## pixels a metre
const TILES := Vector2i(4, 4)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var area: Rect2 = load("res://game/ui/nav_map.gd").AERIAL
	var w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	RenderingServer.viewport_set_disable_3d(root.get_viewport_rid(), true)
	for i in 150: await process_frame
	paused = true
	for c in w.find_children("*", "CPUParticles3D", true, false) + w.find_children("*", "GPUParticles3D", true, false) + w.find_children("*", "Label3D", true, false):
		c.visible = false
	for l in w.find_children("*", "Light3D", true, false):
		l.visible = false
	for g in w.find_children("*", "GeometryInstance3D", true, false):           # (nothing is left out for being far away)
		g.visibility_range_end = 0.0
		g.visibility_range_begin = 0.0
	for n in [w.player, w.sedan]:
		if n: n.visible = false
	for k in w.animators:
		w.animators[k].root.visible = false
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 35, 0)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 150.0
	w.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.2, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 0.95)
	env.ambient_light_energy = 0.42
	var tile := Vector2i(area.size * PX) / TILES
	var sv := SubViewport.new()
	sv.size = tile
	sv.msaa_3d = Viewport.MSAA_4X
	sv.world_3d = w.get_world_3d()
	root.add_child(sv)
	var cam := Camera3D.new()
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(tile.y) / PX
	cam.far = 140.0
	sv.add_child(cam)
	cam.current = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var out := Image.create(tile.x * TILES.x, tile.y * TILES.y, false, Image.FORMAT_RGB8)
	for y in TILES.y:
		for x in TILES.x:
			var c := area.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Vector2(tile) / PX
			cam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, 90.0, c.y))
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			var im := sv.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			out.blit_rect(im, Rect2i(Vector2i.ZERO, tile), Vector2i(x, y) * tile)
			print("TILE ", x, " ", y)
	out.adjust_bcs(0.92, 1.05, 0.62)                                          # (a quiet picture: the way and the marks are what stands out)
	out.save_webp(OS.get_cmdline_user_args()[0], true, 0.86)
	print("DONE ", out.get_size())
	quit()
