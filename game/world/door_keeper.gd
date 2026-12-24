extends Node
class_name VeilDoorKeeper
## A shelter keeps its people in (owner's note of 2026-12-24): while the story has something left to do indoors its door is SHUT, stays shut, and from the inside says so instead of opening; the way out is
## to go on with the story. From the outside it always opens. One keeper per door: `VeilDoorKeeper.keep(world, door, house, inside_z, held, people)`.
##   held():   a dialogue id while the player is in and must stay in, "" when the door is free (only looked at; it changes nothing)
##   people(): everybody who may still be on the way in; the door is never pulled shut on them
const CLEAR := 1.35              ## nobody nearer than this to the doorway when it shuts
const COMING := 14.0             ## somebody of the group still outside, this near: it waits for them

var world: Node
var door: Interactable
var house: Node3D
var inside_z := 0.0              ## house-local z of the wall the door is in (indoors is beyond it)
var out_sign := -1.0             ## -1: outdoors is towards smaller z
var held: Callable
var people: Callable
var after := Callable()          ## called with the door once it has shut (collision that follows the leaf)
var shut_count := 0              ## (tests)
var _t := 0.0


static func keep(w: Node, d: Interactable, h: Node3D, wall_z: float, held_by: Callable, who: Callable, sign_out := -1.0) -> VeilDoorKeeper:
	var k := VeilDoorKeeper.new()
	k.name = "DoorKeeper_%s_%s" % [h.name, d.get_parent().name]
	k.world = w
	k.door = d
	k.house = h
	k.inside_z = wall_z
	k.out_sign = sign_out
	k.held = held_by
	k.people = who
	d.lock_check = k._asked
	w.add_child(k)
	return k


## Is this point past the wall, indoors, and within the house's sides?
func indoors(p: Vector3) -> bool:
	return (house.to_local(p).z - inside_z) * out_sign < 0.0


func why() -> String:
	if not indoors(world.player.global_position) or Vector2(world.player.global_position.x - house.global_position.x, world.player.global_position.z - house.global_position.z).length() > 20.0:
		return ""
	return String(held.call())


func _asked() -> String:
	var id := why()
	if id != "":
		var step := String(Game.current_step().get("text", ""))
		if step != "" and world.hud.has_method("set_hint"):
			var t := "FIRST: " + step
			world.hud.set_hint(t)
			get_tree().create_timer(5.0, false).timeout.connect(func():
				if is_instance_valid(world) and world.hud.hint.text == t:
					world.hud.set_hint(""))
	return id


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.3
	if world.player == null or not is_instance_valid(door) or not door.is_open or door._busy or why() == "":
		return
	var leaf: Node3D = door.target                       # (the middle of the doorway: the leaf's own middle, where it is when shut)
	var mid: Vector3 = (leaf.get_parent() as Node3D).global_transform * (door._base * leaf.to_local(door.focus_point()))
	var at := house.to_global(Vector3(house.to_local(mid).x, house.to_local(world.player.global_position).y, inside_z))
	if _flat(world.player.global_position, at) < CLEAR:
		return
	for n in people.call():
		if n == null or not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree():
			continue
		var d := _flat((n as Node3D).global_position, at)
		if d < CLEAR or d < COMING and not indoors((n as Node3D).global_position):
			return
	door.set_open(false)
	Sfx.play("door_close", at + Vector3(0, 1.0, 0), -4.0, 0.9)
	shut_count += 1
	if after.is_valid():
		after.call(door)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
