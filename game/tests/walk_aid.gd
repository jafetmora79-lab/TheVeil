extends RefCounted
## A test aid: the way a person would walk round what stands in the street (wrecks and barriers were added after many of the tests' straight lines were written).
## The world's own route search, on the real colliders; empty when there is no way. Longer trips go in legs.
static func round_it(world: Node3D, target: Vector3) -> Array:
	var from: Vector3 = world.player.global_position
	var to := Vector3(target.x, from.y, target.z)
	var d := (to - from) * Vector3(1, 0, 1)
	for leg in [24.0, 15.0, 8.0]:                                  # (the end of a leg may stand inside something: a shorter one then)
		if d.length() > leg + 2.0:
			to = from + d.normalized() * leg
		var pts: Array = world.npc_route(world, from, to, null, false, true)
		if pts.size() > 1:
			return pts
		for i in 8:                                                  # (or the spot itself does: next to it)
			pts = world.npc_route(world, from, to + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 2.0, null, false, true)
			if pts.size() > 1:
				return pts
	return []


static var doors := true                                       ## off while a test proves that a shut door holds


## A shut door in arm's reach that E would open is opened, as a person would.
static func open_door(world: Node3D) -> void:
	if not doors:
		return
	var p: Vector3 = world.player.global_position
	for d in world.get_tree().get_nodes_in_group("veil_door"):
		if d is Interactable and not d.is_open and (d.collision_layer & 8) != 0 and d.get_prompt() != "" \
				and ((d.focus_point() - p) * Vector3(1, 0, 1)).length() < 1.6:
			print("[walk_aid] opens ", d.get_parent().name)
			d.interact(world.player)
