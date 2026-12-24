extends Node
## THE VEIL - the game's own clock (Game.clock). `get_tree().process_frame` and `create_timer(s)` go on while the game is paused: every scene, chase and minigame written with them ran on behind the pause
## menu. Scenes wait with `await Game.clock.frame` / `await Game.clock.tick` (one per physics step) and `create_timer(s, false)` instead: all three stand still while the tree is paused.
## What a minigame draws is in the group "veil_overlay" (VeilMiniUI.sheet does it): out of sight while a menu is open. Checked by game/tests/pause_test.gd.
signal frame
signal tick


func _init() -> void:
	name = "Clock"
	process_mode = Node.PROCESS_MODE_PAUSABLE                    # (its parent, Game, never stops)
	process_priority = -1000
	process_physics_priority = -1000


func _process(_dt: float) -> void:
	frame.emit()


func _physics_process(_dt: float) -> void:
	tick.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		for o in get_tree().get_nodes_in_group("veil_overlay"):
			if o.visible:
				o.visible = false
				o.set_meta("veil_held", true)
	elif what == NOTIFICATION_UNPAUSED and is_inside_tree():
		for o in get_tree().get_nodes_in_group("veil_overlay"):
			if o.has_meta("veil_held"):
				o.remove_meta("veil_held")
				o.visible = true
