extends Node
## THE VEIL - anything picked up off a shop shelf (a game, a film, a tin, a bag of chips) and turned over in the hands (store_merch.gd::inspect).
## Mouse (or the movement keys / a drag) turns it, the wheel brings it closer, E takes it (when it is the one to buy) or puts it back, right click / Esc puts it back.
## The case flies from its place on the shelf to the hands and back; the player stands still meanwhile. If a scene takes the camera away, it is simply back on its shelf.

signal finished(took: bool)

const HOLD := 0.17                  ## held this close and drawn at SMALL scale: it fills the view the same, but never sinks into the shelf the player stands against
const SMALL := 0.42
const FLY := 0.38
const TURN := 0.010

var player: Node3D
var cam: Camera3D
var view: MeshInstance3D
var can_take := false
var state := "up"                   ## "up" -> "held" -> "down" -> done
var spin := Vector2.ZERO            ## yaw, pitch
var zoom := 0.0
var _t := 0.0
var _from: Transform3D              ## the shelf place (world)
var _mid := Vector3.ZERO            ## the centre of the mesh (its pivot is at the foot)
var _took := false
var _text := ""
var tilt := 0.0                     ## (set before open) how far it is tipped towards the view when it comes up: 1.2 for what lies flat
var most := 1.3                     ## (set before open) how much bigger than its size a small thing is held
var take_word := "Take it"
var _small := SMALL                 ## a big box is held smaller, so all of it can be seen


func open(p: Node3D, mesh: Mesh, shelf: Transform3D, title: String, takeable: bool) -> void:
	player = p
	cam = player.camera
	can_take = takeable
	_from = shelf
	_mid = mesh.get_aabb().get_center()
	_small = SMALL * clampf(0.2 / maxf(mesh.get_aabb().get_longest_axis_size(), 0.05), 0.4, most)
	spin.y = tilt
	player.controls_enabled = false
	player.velocity = Vector3.ZERO
	view = MeshInstance3D.new()
	view.name = "HeldCase"
	view.mesh = mesh
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as StandardMaterial3D
		if m:                                                      # readable in a dim shop
			m = m.duplicate()
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = 0.45
			view.set_surface_override_material(i, m)
	cam.add_child(view)
	_text = title.to_upper() + "\n" + "[Mouse] Turn   [Wheel] Closer   " + ("[E] " + take_word + "   [Right click] Put it back" if can_take else "[E] Put it back")
	Sfx.play("pickup", shelf.origin)
	_place(0.0)


func _process(delta: float) -> void:
	if player == null:
		return
	if get_viewport().get_camera_3d() != cam or not player.visible or player.controls_enabled:
		_end(false, false)                                          # something else took over: no holding on to the player
		return
	if state == "held":
		var k := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		spin += Vector2(k.x, k.y) * delta * 2.4
		spin.y = clampf(spin.y, -1.35, 1.35)
		_place(1.0)
		return
	_t = minf(1.0, _t + delta / FLY)
	_place(_t if state == "up" else 1.0 - _t)
	if _t >= 1.0:
		if state == "up":
			state = "held"
			player.prompt_changed.emit(_text)
		else:
			_end(_took, true)


## k = 0: on its shelf; k = 1: in the hands.
func _place(k: float) -> void:
	k = smoothstep(0.0, 1.0, k)
	var q := Quaternion.from_euler(Vector3(spin.y, 0, 0)) * Quaternion.from_euler(Vector3(0, spin.x, 0))
	var a := cam.global_transform.affine_inverse() * _from
	var a_mid := a * _mid
	var mid := a_mid.lerp(Vector3(0.0, 0.004, -HOLD + zoom), k)
	var b := Basis(a.basis.get_rotation_quaternion().slerp(q, k)).scaled(Vector3.ONE * lerpf(1.0, _small, k))
	view.transform = Transform3D(b, mid - b * _mid)


func _input(event: InputEvent) -> void:
	if player == null:
		return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if state == "held":
			spin.x += event.relative.x * TURN
			spin.y = clampf(spin.y + event.relative.y * TURN, -1.35, 1.35)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(zoom + 0.012, 0.06)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(zoom - 0.012, -0.06)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			close(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		close(can_take)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close(false)
	if event is InputEventKey or event is InputEventAction or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()                       # the bag, the pause menu and the quick slots wait


## Put it back (or, with take, into the bag: it goes the short way, down out of the view).
func close(take: bool) -> void:
	if state != "held":
		return
	_took = take
	state = "down"
	_t = 0.0
	spin.x = wrapf(spin.x, -PI, PI)
	player.prompt_changed.emit("")
	if take:
		_from = cam.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.12, -0.42, -0.34))
	else:
		Sfx.play("pickup", _from.origin)


func _end(took: bool, give_back: bool) -> void:
	var p := player
	player = null
	view.queue_free()
	p.prompt_changed.emit("")
	if give_back:
		p.controls_enabled = true
	finished.emit(took)
	queue_free()
