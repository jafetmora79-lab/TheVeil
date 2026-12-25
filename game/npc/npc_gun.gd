class_name VeilNpcGun
extends Node3D
## THE VEIL - the handgun in somebody else's hands (Marcus at the shelves, Chapter 10): both arms come up, it follows what they aim at, it kicks, it is dropped.
##   var g := VeilNpcGun.of(world, "Marcus");  g.aim(func() -> Vector3: return hound.global_position);  g.shoot();  g.lower();  g.drop()
const MODEL := preload("res://THE_VEIL_ASSETS_V2/08_Inventory/Weapons/INV_Handgun.glb")
const LEN := 0.21                         ## metres, grip to muzzle
var world: Node
var an                                    ## the NpcAnimator
var gun: Node3D
var shots := 0
var _at := Callable()
var _flash: MeshInstance3D
var _light: OmniLight3D
var _t := 0.0


static func of(w: Node, who: String) -> VeilNpcGun:
	var a = w.animators.get(who)
	if a == null:
		return null
	var g: VeilNpcGun = a.root.get_node_or_null("NpcGun")
	if g == null:
		g = VeilNpcGun.new()
		g.name = "NpcGun"
		g.world = w
		g.an = a
		g.top_level = true
		a.root.add_child(g)
	return g


func _ready() -> void:
	gun = MODEL.instantiate()
	VeilViewHands.strip_physics(gun)
	add_child(gun)
	var bb := AABB()
	for mi in gun.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		bb = b if bb.size == Vector3.ZERO else bb.merge(b)
	var k := LEN / maxf(bb.size.z, 0.01)
	gun.scale = Vector3.ONE * k
	gun.position = -Vector3(bb.get_center().x, bb.position.y + bb.size.y * 0.35, bb.end.z - bb.size.z * 0.14) * k          # the hand is round the grip
	_flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	_flash.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.72, 0.32, 0.9)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 32
	g.height = 32
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(0, 0, 0, 0))
	m.albedo_texture = g
	_flash.material_override = m
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.position = Vector3(0, 0.05, -LEN - 0.06)
	_flash.visible = false
	add_child(_flash)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.8, 0.5)
	_light.light_energy = 3.5
	_light.omni_range = 7.0
	_light.position = _flash.position
	_light.visible = false
	add_child(_light)


func aim(at: Callable) -> void:
	_at = at


func lower() -> void:
	_at = Callable()
	if an != null:
		an.aim_at = Vector3.INF


func shoot() -> void:
	shots += 1
	an.recoil = 1.0
	_flash.visible = true
	_light.visible = true
	_t = 0.06
	var sa = world.get("sidearm")
	if sa != null and sa.get("_shot_stream") != null:
		var p := AudioStreamPlayer3D.new()
		p.stream = sa._shot_stream
		p.volume_db = -2.0
		p.unit_size = 9.0
		p.pitch_scale = randf_range(0.94, 1.04)
		add_child(p)
		p.finished.connect(p.queue_free)
		p.play()


## Nothing but the hammer.
func dry() -> void:
	an.recoil = 0.15
	Sfx.play("door_close", global_position, -10.0, 2.8)


## Out of the hand, onto the floor, and there it stays until the place is left.
func drop() -> void:
	lower()
	var g := gun
	if g == null:
		return
	gun = null
	var from := g.global_transform
	remove_child(g)
	world.add_child(g)
	g.global_transform = from
	var y: float = an.root.global_position.y + 0.03
	var tw := g.create_tween().set_parallel()
	tw.tween_property(g, "global_position", Vector3(from.origin.x, y, from.origin.z) + from.basis.z.normalized() * -0.5, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(g, "rotation", Vector3(0.0, g.rotation.y + 2.2, PI * 0.5), 0.4)
	Sfx.play("door_close", from.origin, -8.0, 1.9)
	get_tree().create_timer(40.0, false).timeout.connect(g.queue_free)
	queue_free()


func _process(dt: float) -> void:
	_t -= dt
	if _t <= 0.0 and _flash.visible:
		_flash.visible = false
		_light.visible = false
	if an == null or not is_instance_valid(an.root):
		return
	var to := Vector3.INF
	if _at.is_valid():
		to = _at.call()
		an.aim_at = to
		an.face_towards(to)
	var hand: Transform3D = an.hand_at("Right")
	var d: Vector3 = (to - hand.origin) if to.is_finite() else Vector3(0, -1, 0) + an.body_forward() * 0.35
	d = (an.body_forward() as Vector3).lerp(d.normalized(), an.aimed()).normalized() if to.is_finite() else d.normalized()
	global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), hand.origin)
