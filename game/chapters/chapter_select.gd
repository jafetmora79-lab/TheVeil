extends RefCounted
## THE VEIL - chapter select: start a new playthrough at the beginning of any chapter (1-16, the displayed numbers
## of game/data/chapters.json). Unlocked once the game has been finished (an ending recorded in
## user://veil_endings.json) or by user://veil_chapters.json {"all_chapters": true}.
##
## A chapter start is a complete "everything before this chapter is done" state, never a half-built one:
##   - every objective flag before the chapter's first step, the story flags the game sets on the way;
##   - what the player would carry by then (the car keys from Chapter 2 on: the car needs them; groceries and the
##     game once bought; flashlight, batteries, hammer... from the chapter set-ups);
##   - the car where the story left it: parked in the supermarket stall the auto-park uses (it stays there,
##     dead since the Veil, until the player repairs it - an optional side quest);
##   - the survivors where they belong (the world's own save restore puts them there; Chapters 2-5, which begin in
##     the middle of the opening, get the last placements from the world's chapter-start hook - see
##     world.gd _chapter_start_hook).
## Chapters 6-16 reuse the chapter set-ups the chapter tests are built on (game/chapters/setups/dev_chapterN.gd, N = n - 1).
## Starting a chapter replaces the save slot, as New Game does.

const UNLOCK_PATH := "user://veil_chapters.json"
const ENDINGS_PATH := "user://veil_endings.json"
const COUNT := 16
## the car at rest in the auto-park stall in front of the supermarket (world.gd: PARK_STALL_X -3.7, PARK_FINAL_Z
## 16.6 in the lot module's frame), backed in: its nose (its -Z) to the aisle
const CAR_PARKED := {"pos": [34.7, 0.3, -22.6], "yaw": PI, "fuel": 1.0, "condition": 1.0}
## the first objective of Chapters 2-5 (everything before it is done)
const FIRST_STEP := {2: "buy_groceries", 3: "go_home", 4: "mist_market", 5: "p4_flashlight"}
const EXTRA_FLAGS := {
	2: ["arrival_shot", "auto_parked"],
	3: ["arrival_shot", "auto_parked"],
	4: ["arrival_shot", "auto_parked", "phase2_done", "p3_mist", "p3_market_doors_dead", "p3_two_hours_later"],
	5: ["arrival_shot", "auto_parked", "phase2_done", "p3_mist", "p3_market_doors_dead", "p3_two_hours_later",
		"p3_fled_together"],
}


static func unlocked() -> bool:
	if load("res://game/demo/demo.gd").active():
		return false                                  # (the DEMO build has no chapter select)
	var u := _read(UNLOCK_PATH)
	if u.get("all_chapters", false):
		return true
	return not (_read(ENDINGS_PATH).get("endings", []) as Array).is_empty()


static func unlock_all() -> void:
	var f := FileAccess.open(UNLOCK_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"all_chapters": true}, " "))
		f.close()


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}


## Where the chapter set-ups live (exported with the game: NOT game/tools, which Godot skips - it has a .gdignore).
const SETUPS := "res://game/chapters/setups/dev_chapter%d.gd"


## Build the state for chapter `n` in Game (and write it to the save slot). The world then loads from it.
## False when the chapter could not be built: then the player's own save is put back exactly as it was and nothing
## else changes (never a silent fall-back onto the old save).
static func prepare(game: Node, n: int) -> bool:
	n = clampi(n, 1, COUNT)
	if n >= 6 and not ResourceLoader.exists(SETUPS % (n - 1)):
		push_error("Chapter select: the set-up for chapter %d is missing (%s)" % [n, SETUPS % (n - 1)])
		return false
	var old_save: Variant = FileAccess.get_file_as_string(game.SAVE_PATH) if FileAccess.file_exists(game.SAVE_PATH) else null
	# saving must be on: every step below writes the state and reads it back - with saving off (left so by an
	# interrupted trailer run) the read-back would load the player's OLD save instead of the chapter
	game.no_save = false
	if game.has_meta("trailer_run"):
		game.remove_meta("trailer_run")
	var who := String(game.get("player_name"))
	if n == 1:
		game.new_game(who)                                   # the whole opening, the intro first
		game.load_requested = false
		return true
	if n >= 6:
		load(SETUPS % (n - 1)).prepare(game)
	else:
		game.new_game(who)
		for o in game.objectives:
			if String(o["id"]) == FIRST_STEP[n]:
				break
			game.flags[o["flag"]] = true
		for f in EXTRA_FLAGS[n]:
			game.flags[f] = true
		var inv: Array = []
		if n >= 3:
			inv = ["groceries", "horror_game"]
		game.inventory = inv
		game.player_state = {"in_vehicle": false, "pos": [34.7, 0.3, -18.5], "yaw": 0.0, "health": 100.0}   # placed by the hook
	game.player_name = who
	game.flags["intro_seen"] = true
	# every one-time scene of the chapters before this one has been seen: their chapter cards, the arrival zoom over
	# the supermarket - they never play again in a later chapter (this chapter's own card still shows)
	for f in ["arrival_shot", "auto_parked", "reached_town", "parked", "entered_car", "left_house"]:
		game.flags[f] = true
	for k in range(1, n):
		game.flags["chapter_card_%d" % k] = true
	game.flags.erase("chapter_card_%d" % n)
	# what the player would already carry (and know) by this chapter - a start is "everything before it is done"
	_carry_over(game, n)
	if not game.has_item("car_keys"):
		game.inventory.append("car_keys")                    # the car needs them; nothing in the story takes them away
	if (game.vehicle_state as Dictionary).get("pos", []).is_empty():
		game.vehicle_state = CAR_PARKED.duplicate(true)
	game.world_state["chapter_start"] = n
	game.play_time = 0.0
	var built: bool = game.save_game() and game.load_game() and int(game.world_state.get("chapter_start", 0)) == n 		and float(game.play_time) < 1.0
	if not built:                                             # a step failed: the player's save back, untouched
		push_error("Chapter select: chapter %d could not be written - the save was left as it was" % n)
		if old_save != null:
			var f := FileAccess.open(game.SAVE_PATH, FileAccess.WRITE)
			if f:
				f.store_string(String(old_save))
				f.close()
			game.load_game()
		return false
	game.load_requested = true
	return true


## Everything the story before chapter `n` leaves behind that the objective list and the set-ups do not say. Measured, not guessed: the state of a real
## play-through at each chapter's first moment is in game/tests/data/chapter_starts.json, and game/tests/chapter_state_test.gd compares every start with it.
const BEFORE := {          # from this chapter on: the flags of what has been seen, said and survived by then
	2: ["deer_scare_done", "deer_hit", "said_wake", "said_wake_hint", "said_wash_hungry", "washed_face", "said_fridge_again", "said_left_house", "said_in_car", "said_town"],
	3: ["said_parked", "said_market_enter", "said_shop_enter"],
	4: ["lt_frank_done", "lt_crash_done"],
	5: ["lt_police_done"],
	6: ["phase2_done", "p3_mist", "p3_market_doors_dead", "p3_two_hours_later", "p3_fled_together", "p4_garage_done", "p4_hound_charged",
		"said_p4_back_ajar", "said_p4_loading_gap", "said_p4_staff_door", "p4_choice_noah"],
	7: ["map_acquired", "map_tutorial_done", "map_first_loot", "scav_container_tip", "c5_david_called", "c5_david_met"],
	8: ["ch6_voice_choice_made"],
	9: ["ch7_skitters_seen", "ch7_skitters_gone", "ch7_pack_chase", "ch7_birds_1", "ch7_birds_2"],
	10: ["slow_night"],
	12: ["ch10_skitter_seen", "ch10_ground_started", "ch10_ground_done"],
	13: ["slow_window"],
	14: ["slow_tunnel", "ch12_rescue_started", "ch12_ribbon_read", "ch12_field_scare", "ch12_house19_entered", "ch12_noah_door", "ch12_noah_found", "ch12_noah_home", "ch12_below_explained"],
	15: ["slow_mist", "slow_mist_seen", "ch13_run_started", "ch13_run_done"],
}
## Nights slept in the supermarket, and who ate there (the player is counted on top).
const NIGHTS := [[6, "p4_slept", ["Eddie", "Marcus"]], [7, "c5_rested", ["Eddie", "Marcus"]], [8, "ch6_rested", ["Eddie", "Marcus", "Ruth", "Sarah"]],
	[9, "ch7_rested", ["Eddie", "Marcus", "Ruth", "Sarah"]], [10, "ch8_rested", ["Eddie", "Marcus", "Ruth", "Sarah"]]]
## One-time things already picked up (they would lie there a second time).
const TAKEN := {7: ["scav/HOUSE_04/loot_batteries", "scav/HOUSE_04/loot_food", "scav/HOUSE_04/loot_medical"], 10: ["ch8/boards", "ch8/tape", "ch8/hammer"],
	13: ["ch11/campsite_note", "ch11/noahs_message"]}


static func _carry_over(game: Node, n: int) -> void:
	for k in BEFORE:
		if n >= int(k):
			for f in BEFORE[k]:
				game.flags[f] = true
	for k in TAKEN:
		if n >= int(k):
			for id in TAKEN[k]:
				game.world_state[id] = {"open": false, "taken": true}
	if n >= 6:
		game.flags.erase("p4_choice_wait")                  # one storyline through all chapters: "we can't leave Noah out there"
		_shelter(game, n)
	if n >= 5 and not game.world_state.has("colossus_prints"):    # where it stepped in the street before the game shop (Chapter 4)
		game.world_state["colossus_prints"] = [[-0.91, 0.0, -31.42, -2.77, 7.08, 2]]
	if n >= 6 and "car_ready" in OS.get_cmdline_user_args():     # TheVeil_CarTest.bat: as if the car had been repaired
		for f in ["vehicle_found", "vehicle_repaired"]:
			game.flags[f] = true
	if n == 7:                                         # David was told the way in Chapter 6: he comes to the doors this morning, and the player decides (door_call.gd)
		game.flags.erase("david_let_in")
		game.world_state["c5"] = {"eddie": "shelter", "survivor": "house"}
	# the handgun: Sarah hands it over at the end of Chapter 7 (six rounds in it, a few to spare)
	if n >= 8:
		if not game.has_item("handgun"):
			game.inventory.append("handgun")
		game.world_state["sidearm"] = {"mag": 6, "reserve": 6, "given": true, "drawn": false, "tutorial": "skipped", "from": "Sarah"}
	# Noah's backpack and note: read on the road in Chapter 8, and Marcus keeps them (chapter7.gd _after_note)
	if n >= 9:
		for id in ["noahs_backpack", "noahs_note"]:
			while game.has_item(id):
				game.inventory.erase(id)
	# Noah came home in the first part of Chapter 13
	if n >= 14:
		game.flags.erase("ch12_noah_na")
		game.world_state["noah"] = {"status": "home", "role": "signaller", "companion": "Eddie"}
		for id in ["noahs_ribbon", "farmers_journal"]:
			if not game.has_item(id):
				game.inventory.append(id)


## The shelter's stores and nights, and how the others are: trust and morale from the story's flags are added by survivors.gd when the world loads.
static func _shelter(game: Node, n: int) -> void:
	var ws: Dictionary = game.world_state
	var cfg: Dictionary = _read("res://game/data/survivors.json")
	var s: Dictionary = load("res://game/world/survivors.gd").fresh(cfg)
	var nights := {}
	for e in NIGHTS:
		if n < int(e[0]):
			continue
		var need: int = (e[2] as Array).size() + 1
		nights[e[1]] = {"roster": (e[2] as Array).duplicate(), "extra": 1, "food_needed": need, "food_used": need, "food_left": 7, "water_needed": need, "water_used": need, "water_left": 7}
		s["applied"]["night:" + String(e[1])] = true
		s["nights"] = int(s["nights"]) + 1
	ws["shelter_nights"] = nights
	if n >= 7:
		ws["supply_grace"] = true
	if n >= 7 and n <= 10:
		ws["shelter_stock"] = {"food": 7, "water": 7, "medical": 2 if n == 10 else 0, "batteries": 0}
	if n >= 10:                                              # Sarah's bite: treated that evening, healed by the morning
		for f in ["ch8_sarah_injured", "ch8_sarah_treated"]:
			s["applied"]["health:" + f] = true
	if n >= 15 and game.has_flag("ch13_choice_evidence"):     # the evidence first: Eddie pays for it (chapter13.gd)
		s["applied"]["ch13_evidence_first"] = true
		s["trust"]["Eddie"] = int(s["trust"]["Eddie"]) - 10
		s["memory"]["Eddie"] = ["left_in_collapse"]
		s["health"]["Eddie"] = "injured" if n == 15 else "recovering"
	if n >= 16:
		s["applied"]["ch14_saved_Sarah"] = true
		s["trust"]["Sarah"] = int(s["trust"]["Sarah"]) + 10
		s["memory"]["Sarah"] = ["saved_at_the_door"]
		s["morale"] = int(s["morale"]) + 5
	ws["survivors"] = s


## From a menu: the state, then the world.
static func start(tree: SceneTree, n: int) -> bool:
	tree.paused = false
	Engine.time_scale = 1.0
	if not prepare(tree.root.get_node("Game"), n):
		return false
	tree.change_scene_to_file("res://game/scenes/World.tscn")
	return true
