class_name VeilWho
extends RefCounted
## THE VEIL - who is with us: the ONE place that says who was taken in, who was turned away, who is dead (owner's note of 2026-12-25: the story went on as if everybody had been rescued).
##   Ruth and Sarah: brought back in Chapter 7, or they come to the doors by themselves (game/world/door_call.gd) and are let in or turned away.   David: the same, met in Chapter 6.
## Flags: rs_let_in / rs_refused, david_let_in / david_refused. Whoever is not refused is in the story from Chapter 9 on.
## Everything that lists people asks here: chapter9.roster(), chapter10.group(), the talks (Dialogue.say takes "<id>_nors" when Ruth and Sarah are not with us, and a line of somebody who is not there is never
## spoken), who is hurt in Chapter 9 (hurt()), who gives the gun. A new scene with Ruth or Sarah in it needs its "_nors" lines: `Dialogue.missed` lists what was dropped (who_test fails on any).


static func rs() -> bool:
	return not Game.has_flag("rs_refused")


static func david() -> bool:
	return not Game.has_flag("david_refused")


## Not part of the group any more, or never was.
static func gone(k: String) -> bool:
	if k in Game.world_state.get("ch14", {}).get("missing", []):            # (left behind at the fence in Chapter 15)
		return true
	match k:
		"Ruth", "Sarah":
			return not rs()
		"Marcus":
			return Game.has_flag("ch9_marcus_lost")
		"Survivor", "David":
			return not david() or Game.has_flag("ch9_clerk_dead") or Game.has_flag("ch8_temp_survivor_died")
	return false



## One of the two was killed on a supply trip and the other went out after her (peril.gd): from here on the story is the one without them.
static func lose_rs(who: String) -> void:
	Game.world_state["rs_lost"] = who
	for f in ["ch6_ruth_sarah_choice_invite", "ch6_ruth_sarah_choice_leave", "rs_let_in"]:
		Game.flags.erase(f)
	Game.flags["ch6_ruth_sarah_choice_directions"] = true
	if Game.world_state.has("ch6"):
		Game.world_state["ch6"]["ruth_sarah"] = "house"
		Game.world_state["ch6"]["ruth_sarah_choice"] = "directions"
	if Game.world_state.has("sidearm"):
		Game.world_state["sidearm"]["from"] = "Marcus"
	Game.set_flag("rs_refused")


## Not with us yet, and nobody has decided: they will come to the doors (door_call.gd).
static func waiting(k: String) -> bool:
	if Game.has_flag("ch9_started") or Game.has_flag("ch8_eddie_talked"):      # (older saves: they were simply there by then)
		return false
	if k in ["Survivor", "David"]:
		return Game.has_flag("ch6_started") and not Game.has_flag("david_refused") and not Game.has_flag("david_let_in") and not Game.has_flag("c5_survivor_helped") \
			and not String(Game.world_state.get("c5", {}).get("survivor", "")) in ["shelter", "following"]
	return Game.has_flag("ch6_ruth_sarah_met") and not Game.has_flag("rs_refused") and not Game.has_flag("rs_let_in") \
		and not String(Game.world_state.get("ch6", {}).get("ruth_sarah", "")) in ["shelter", "following"]


static func here(names: Array) -> Array:
	return names.filter(func(k): return not gone(k))


## The one the Hound gets at the back door in Chapter 9, and who needs looking after from then on.
static func hurt() -> String:
	return "Sarah" if rs() else "Eddie"


## To try the other stories without playing up to them (TheVeil_AloneTest.bat, tests): `-- alone` = nobody was let in and Marcus did not make it;  `-- nors`, `-- nodavid`, `-- nomarcus` = one of these.
## It only sets what the chapter reached has already decided.
static func as_told() -> void:
	var a := "_".join(OS.get_cmdline_user_args()).split("_")
	if ("alone" in a or "nodavid" in a) and Game.has_flag("ch7_started") and not Game.has_flag("c5_survivor_helped"):
		Game.flags["david_refused"] = true
		Game.flags.erase("david_let_in")
		if Game.has_flag("ch8_attack_started") or Game.has_flag("ch9_started"):
			Game.flags.erase("ch8_temp_survivor_died")
			Game.flags.erase("ch8_temp_survivor_saved")
			Game.flags["ch8_nobody_at_the_door"] = true
	if ("alone" in a or "nors" in a) and Game.has_flag("ch8_started"):
		for f in ["ch6_ruth_sarah_choice_invite", "ch6_ruth_sarah_choice_leave", "rs_let_in"]:
			Game.flags.erase(f)
		Game.flags["ch6_ruth_sarah_choice_directions"] = true
		Game.flags["rs_refused"] = true
		if Game.world_state.has("ch6"):
			Game.world_state["ch6"]["ruth_sarah"] = "house"
			Game.world_state["ch6"]["ruth_sarah_choice"] = "directions"
		if Game.world_state.has("sidearm"):
			Game.world_state["sidearm"]["from"] = "Marcus"
	if ("alone" in a or "nomarcus" in a) and Game.has_flag("ch10_started"):
		Game.flags["ch9_marcus_lost"] = true
		Game.flags.erase("ch9_marcus_saved")
	for k in ["Ruth", "Sarah", "Marcus"]:                                        # `-- leftruth` ...: left behind at the fence (Chapter 16 on)
		if "left" + k.to_lower() in a and Game.has_flag("chapter_14_complete") and not gone(k):
			var c: Dictionary = Game.world_state.get("ch14", {})
			c["missing"] = c.get("missing", []) + [k]
			Game.world_state["ch14"] = c
			Game.flags["ch14_%s_missing" % k.to_lower()] = true
