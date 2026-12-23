extends Node
## A test aid: the hand that answers a page nobody in the test answers. The page about Sarah's handgun comes up whenever she is near and there is a quiet moment
## (so at a different place in every run): it is read and closed at once. Any other choice still open after twelve seconds gets its first answer, and is printed.
## It also clicks its way out of the click-fast struggles (six clicks a second). `answers`: which answer to give to a page, by a part of its title.
## Tests add it to the root: root.add_child(load("res://game/tests/choice_hand.gd").new())
var held := {}
var answered: Array = []
var answers := {}
var clicking := true
var patience := 12.0
var _click_t := 0.0


func _ready() -> void:
	name = "ChoiceHand"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(d: float) -> void:
	_click_t -= d
	var w = get_tree().get_first_node_in_group("veil_world")
	var sg = w.get_node_or_null("Struggle") if w != null else null
	if clicking and sg != null and sg.active and _click_t <= 0.0:
		_click_t = 1.0 / 6.0
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		sg._input(e)
	for c in get_tree().get_nodes_in_group("veil_choice_panel"):
		if not c.is_open():
			held.erase(c)
			continue
		held[c] = float(held.get(c, 0.0)) + d
		var gun: bool = c._title.text == "THE HANDGUN"
		if gun or held[c] > patience:
			held.erase(c)
			if not gun:
				answered.append(c._title.text)
				print("[choice_hand] first answer to: ", c._title.text)
			var i := 1 if gun else 0
			for k in answers:
				if String(k) in c._title.text:
					i = int(answers[k])
			c.pick(i)
