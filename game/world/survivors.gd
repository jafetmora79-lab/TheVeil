extends Node
## THE VEIL - survivor relationships & consequences (built on the survival expansion, game/world/expedition.gd).
##   trust 0..100 per survivor, group morale 0..100, survivor health (healthy / injured / seriously injured /
##   recovering), deterministic shelter activities, a companion for scavenging trips, short overnight events and
##   remembered consequences. Everything lives in Game.world_state["survivors"] (saved with the game).
## Rules: every change is keyed and applied once (no farming); nothing here sets a story flag, kills, revives,
## duplicates or teleports a survivor in view; trust and morale only change dialogue, never block the story.
## Hooks for story chapters: trust(), morale(), health(), remember(), memory(), award(), set_health(), alive().
## Tuning: game/data/survivors.json.

const CFG := "res://game/data/survivors.json"
const NAMES := ["Eddie", "Marcus", "Ruth", "Sarah"]
const HEALTH_TEXT := {"healthy": "Healthy", "injured": "Injured", "serious": "Seriously injured", "recovering": "Recovering"}
## deterministic shelter activities (market-local floor spots); the schedule turns with each night and trip
const SPOTS := {"check_shelves": Vector3(8.6, 0.04, 6.8), "watch_entrance": Vector3(1.2, 0.04, 5.4),
	"examine_equipment": Vector3(6.2, 0.04, 4.9)}
const SCHEDULE := {"Eddie": ["examine_equipment", "watch_entrance", "talk", "rest"],
	"Ruth": ["check_shelves", "rest", "check_shelves", "talk"],
	"Sarah": ["rest", "talk", "watch_entrance", "rest"],
	"Marcus": ["watch_entrance", "rest", "examine_equipment", "watch_entrance"]}

var world: Node
var cfg := {}
var follow: VeilCompanionFollow           # the scavenging companion's follow (null when none)
var _act_t := 2.0
var _event_t := 0.0
var _hint_t := 0.0
var _early := {}
var _busy := false
var _recovered := false                   # one out-of-sight recovery per trip; a second separation is abandonment
var report := {"walks": 0, "events": [], "talks": 0, "recoveries": 0}   ## tests


func setup(w: Node) -> void:
	world = w
	var f := FileAccess.open(CFG, FileAccess.READ)
	cfg = JSON.parse_string(f.get_as_text()) if f else {}
	var s := st()
	# JSON loads numbers as floats: keep trust / morale / nights whole numbers
	for n in s["trust"]:
		s["trust"][n] = int(s["trust"][n])
	s["morale"] = int(s["morale"])
	s["nights"] = int(s["nights"])
	s["empty_trips"] = int(s["empty_trips"])
	# an older save: story flags already set count once (silently); past nights are not replayed
	for flag in Game.flags:
		_apply_flag(String(flag), true)
	Game.flag_set.connect(_on_flag)
	# a save made mid-trip with a companion: they are behind the player again (the load is faded in)
	if String(s["companion"]) != "":
		if world.expedition and world.expedition.active() and _available(String(s["companion"]), true):
			_start_follow(String(s["companion"]), true)
			if world.in_car:
				board_car.call_deferred(true)            # saved while driving: back in the passenger seat
		else:
			s["companion"] = ""


func st() -> Dictionary:
	if not Game.world_state.has("survivors"):
		Game.world_state["survivors"] = fresh(cfg)
	return Game.world_state["survivors"]


## The state of a new story (also the ground a chapter start builds on: game/chapters/chapter_select.gd).
static func fresh(c: Dictionary) -> Dictionary:
	var trust := {}
	var health := {}
	for n in NAMES:
		trust[n] = int(c.get("start_trust", 50))
		health[n] = "healthy"
	return {"trust": trust, "morale": int(c.get("start_morale", 50)), "health": health,
		"treated_since_night": {}, "memory": {}, "applied": {}, "events": [], "pending_event": "", "nights": 0,
		"companion": "", "activities": {}, "free": false, "empty_trips": 0, "good_trip": false, "requests": {}, "hunger": {}}


# ------------------------------------------------------------------ public hooks
func alive(n: String) -> bool:
	if VeilWho.gone(n):
		return false
	return n in NAMES


func trust(n: String) -> int:
	return int(st()["trust"].get(n, 50))


func morale() -> int:
	return int(st()["morale"])


func health(n: String) -> String:
	return String(st()["health"].get(n, "healthy"))


func memory(n: String) -> Array:
	return st()["memory"].get(n, [])


func remember(n: String, what: String) -> void:
	var m: Array = st()["memory"].get(n, [])
	if what not in m:
		m.append(what)
	st()["memory"][n] = m


## Applied once per key (a second call with the same key does nothing): the anti-farming rule.
func award(key: String, who: Dictionary, morale_delta := 0) -> bool:
	var s := st()
	if s["applied"].has(key):
		return false
	s["applied"][key] = true
	for n in who:
		if alive(String(n)):
			s["trust"][n] = clampi(trust(String(n)) + int(who[n]), 0, 100)
	s["morale"] = clampi(morale() + morale_delta, 0, 100)
	return true


## Nights in a row without food (nights.gd). Weak: nobody who is hungry or hurt goes out, and it shows while nothing else is going on (`_show_it`).
func hunger(n: String) -> int:
	return int((st().get("hunger", {}) as Dictionary).get(n, 0))


func set_hunger(n: String, k: int) -> void:
	var h: Dictionary = st().get("hunger", {})
	h[n] = k
	st()["hunger"] = h


func weak(n: String) -> bool:
	return hunger(n) > 0 or health(n) in ["injured", "serious"]


## Something to eat now, out of the stores: they are themselves again.
func can_feed(n: String) -> bool:
	return hunger(n) > 0 and int(Game.shelter_stock().get("food", 0)) > 0 and int(Game.shelter_stock().get("water", 0)) > 0


func feed(n: String) -> void:
	if not can_feed(n):
		return
	var stock := Game.shelter_stock()
	for r in ["food", "water"]:
		stock[r] = int(stock[r]) - 1
	Game.world_state["shelter_stock"] = stock
	set_hunger(n, 0)
	award("fed:%s:%d" % [n, int(st()["nights"])], {n: 3})


var _show_t := 0.0
func _show_it(delta: float) -> void:
	_show_t -= delta
	if _show_t > 0.0:
		return
	_show_t = 0.7
	var free: bool = bool(st()["free"]) and world.expedition != null and world.expedition.shelter() == "supermarket" and String(st()["companion"]) == ""
	for n in NAMES + ["Survivor"]:
		if not world.animators.has(n):
			continue
		var an = world.animators[n]
		var it: bool = free and n in world.shelter_roster() and weak(n)
		if it and not an.has_meta("sv_weak"):
			an.set_meta("sv_weak", an.limp)
			an.limp = maxf(an.limp, 0.55)
		elif not it and an.has_meta("sv_weak"):
			an.limp = float(an.get_meta("sv_weak"))
			an.remove_meta("sv_weak")
		if it:
			var f = world.faces.get(n)
			if f != null and is_instance_valid(f) and f.has_method("feel") and not Dialogue.is_busy():
				f.feel("hurt", 1.2)


func set_health(n: String, h: String) -> void:
	if alive(n) and h in HEALTH_TEXT:
		st()["health"][n] = h


## Present in the shelter right now (alive, visible in the store).
func _available(n: String, ignore_roster := false) -> bool:
	if not alive(n):
		return false
	return ignore_roster or n in world.shelter_roster()


func trust_text(n: String) -> String:
	var t := trust(n)
	return "trusts you" if t >= 70 else ("warming to you" if t >= 55 else ("wary of you" if t >= 35 else "doesn't trust you"))


func morale_text() -> String:
	var m := morale()
	return "Hopeful" if m >= 65 else ("Holding together" if m >= 40 else ("Strained" if m >= 20 else "Close to breaking"))


# ------------------------------------------------------------------ story flags -> consequences
func _on_flag(f: String) -> void:
	_apply_flag(f, false)
	if f in cfg.get("night_flags", []):
		_night(f)
	elif not (f.begins_with("exp") or f.begins_with("sv_") or f.begins_with("chapter_card")):
		_end_free_time()                                    # the story moves: everyone goes back to their place


func _apply_flag(f: String, silent: bool) -> void:
	var s := st()
	if f in cfg.get("night_flags", []):
		if silent:
			s["applied"]["night:" + f] = true
		return
	match f:
		"ch8_sarah_injured":
			if not s["applied"].has("health:" + f):
				s["applied"]["health:" + f] = true
				set_health(VeilWho.hurt(), "injured")                  # (Sarah, or Eddie when she is not with us)
		"ch8_sarah_treated":
			s["applied"]["health:ch8_sarah_injured"] = true
			if not s["applied"].has("health:" + f):
				s["applied"]["health:" + f] = true
				set_health(VeilWho.hurt(), "recovering")
				s["treated_since_night"][VeilWho.hurt()] = true
		"ch8_sarah_untreated":
			if not s["applied"].has("health:" + f):
				s["applied"]["health:" + f] = true
				set_health(VeilWho.hurt(), "serious")
	var eff: Dictionary = cfg.get("flag_effects", {}).get(f, {})
	if eff.is_empty():
		return
	if award("flag:" + f, eff.get("trust", {}), int(eff.get("morale", 0))):
		var mem: Dictionary = eff.get("memory", {})
		for n in mem:
			remember(String(n), String(mem[n]))


# ------------------------------------------------------------------ nights
func _night(f: String) -> void:
	var s := st()
	if s["applied"].has("night:" + f):
		return
	s["applied"]["night:" + f] = true
	s["nights"] = int(s["nights"]) + 1
	var aw: Dictionary = cfg.get("awards", {})
	# untreated injuries get worse; treated ones heal (nobody dies of it)
	for n in NAMES:
		if not alive(n):
			continue
		var h := health(n)
		var treated: bool = s["treated_since_night"].get(n, false)
		if h == "recovering":
			set_health(n, "healthy")
		elif h == "injured" and not treated:
			set_health(n, "serious")
			remember(n, "worsened")
	# a medicine request that went unanswered for a whole night
	for req in s["requests"].keys():
		var r: Dictionary = s["requests"][req]
		if health(String(r["patient"])) in ["injured", "serious"] and int(r["night"]) < int(s["nights"]):
			award("ignored:" + String(req), {String(r["by"]): int(aw.get("ignored", -5))})
	s["treated_since_night"] = {}
	# morale: was there enough to eat, did anyone get hurt, was the last trip any good
	var rep: Dictionary = Game.world_state.get("shelter_latest_report", {})
	var short: bool = not rep.is_empty() and (int(rep.get("food_used", 0)) < int(rep.get("food_needed", 0))
		or int(rep.get("water_used", 0)) < int(rep.get("water_needed", 0)))
	var md := int(aw.get("short_night_morale", -8)) if short else int(aw.get("safe_night_morale", 3))
	for n in NAMES:
		if alive(n) and health(n) == "serious":
			md -= 3
	award("night_morale:" + f, {}, md)
	s["pending_event"] = _pick_event()
	_event_t = 4.0
	s["free"] = true
	_act_t = 1.0


## One short overnight event, chosen by the group's situation; each is used once (never repeated).
func _pick_event() -> String:
	var s := st()
	var used: Array = s["events"]
	var need: Dictionary = world.expedition.supply_need() if world.expedition else {"need": 0, "food": 99, "water": 99}
	var hurt := ""
	for n in NAMES:
		if alive(n) and health(n) in ["injured", "serious"]:
			hurt = n
	var c := []
	if hurt != "":
		c.append("sv_night_medicine" if _available("Ruth", true) and hurt != "Ruth" else "sv_night_medicine_eddie")
	if int(need["food"]) < int(need["need"]) or int(need["water"]) < int(need["need"]):
		c.append("sv_night_food")
	if morale() < 35:
		c.append("sv_night_argue")
	if bool(s["good_trip"]):
		c.append("sv_night_thanks")
		c.append("sv_night_thanks_ruth")
	for id in c:
		if id not in used and _speakers_ok(id):
			if id.begins_with("sv_night_medicine"):
				s["requests"][id] = {"by": "Ruth" if id == "sv_night_medicine" else "Eddie", "patient": hurt, "night": int(s["nights"])}
			s["good_trip"] = false if id.begins_with("sv_night_thanks") else s["good_trip"]
			return id
	return ""


func _speakers_ok(id: String) -> bool:
	var entry: Dictionary = Dialogue.data.get(id, {})
	for l in entry.get("lines", []):
		var sp := String(l.get("speaker", ""))
		if sp != "" and not _available(sp, true):
			return false
	if id == "sv_night_medicine_eddie" and not _available("Eddie", true):
		return false
	return true


## The overnight event plays once the player is up and nothing else is happening (never in an emergency).
func _deliver_event(delta: float) -> void:
	var s := st()
	var id := String(s["pending_event"])
	if id == "":
		return
	if world.expedition == null or world.expedition.shelter() == "":
		s["pending_event"] = ""                               # the shelter is gone: the moment passed
		return
	_event_t -= delta
	if _event_t > 0.0 or not _quiet():
		return
	s["pending_event"] = ""
	if id in s["events"]:
		return
	s["events"].append(id)
	report["events"].append(id)
	Dialogue.say(id, false, true)


## No cinematic, talk, encounter, emergency, menu or dialogue in progress.
func _quiet() -> bool:
	if world.conversing or world.get("_encounter_running") == true or Dialogue.is_busy() or world._choice_open():
		return false
	if world._cine and is_instance_valid(world._cine):
		return false
	if world.hud.is_paused() or not world.player.visible or not world.player.controls_enabled:
		return false
	return world.expedition != null and not world.expedition.emergency()


# ------------------------------------------------------------------ treatment
func can_treat(n: String) -> String:
	if not alive(n) or not (health(n) in ["injured", "serious"]):
		return ""
	var cost := treat_cost(n)
	if int(Game.shelter_stock().get("medical", 0)) + Game.inventory.count("painkillers") < cost:
		return ""
	return "Treat %s (%d medicine)" % [n, cost]


func treat_cost(n: String) -> int:
	return 2 if health(n) == "serious" else 1


## Uses the shelter's medicine first, then carried painkillers. serious -> injured, injured -> recovering.
func treat(n: String) -> bool:
	if can_treat(n) == "":
		return false
	var cost := treat_cost(n)
	var stock := Game.shelter_stock()
	for i in cost:
		if int(stock.get("medical", 0)) > 0:
			stock["medical"] = int(stock["medical"]) - 1
		else:
			Game.remove_item("painkillers")
	Game.world_state["shelter_stock"] = stock
	var s := st()
	set_health(n, "recovering" if health(n) == "injured" else "injured")
	s["treated_since_night"][n] = true
	award("treated:%s:%d:%s" % [n, int(s["nights"]), health(n)], {n: int(cfg.get("awards", {}).get("treated", 5))})
	for req in s["requests"].keys():
		if String(s["requests"][req]["patient"]) == n and health(n) == "recovering":
			s["applied"]["ignored:" + String(req)] = true          # answered in time
	return true


# ------------------------------------------------------------------ the shelter status panel
func status_text() -> String:
	var t := "THE GROUP  -  morale: %s" % morale_text()
	for n in NAMES:
		if not alive(n) or not (n in world.shelter_roster() or String(st()["companion"]) == n):
			continue
		var where := "with you" if String(st()["companion"]) == n else "in the shelter"
		var h := health(n)
		var warn := ""
		if h == "injured" and not st()["treated_since_night"].get(n, false):
			warn = " (getting worse without medicine)"
		if hunger(n) > 0:
			warn += ", weak from hunger"
		t += "\n%s  -  %s%s  -  %s  -  %s" % [n, HEALTH_TEXT[h], warn, where, trust_text(n)]
	return t


func open_panel(choice: Node) -> void:
	if _busy:
		return
	_busy = true
	while is_inside_tree():
		var opts := []
		var acts := []
		for n in NAMES:
			var tr := can_treat(n) if _available(n) else ""
			if tr != "":
				opts.append(tr)
				acts.append(["treat", n])
			if _available(n) and can_feed(n):
				opts.append("Give %s Something to Eat (1 food, 1 water)" % n)
				acts.append(["feed", n])
		for n in NAMES:
			if _available(n):
				opts.append("Talk to " + n)
				acts.append(["talk", n])
		opts.append("Back")
		var i: int = await choice.ask(status_text(), opts, world.player)
		if i < 0 or i >= acts.size():
			break
		if acts[i][0] == "feed":
			feed(acts[i][1])
			Sfx.play("pickup", world.player.global_position, -8.0, 0.8)
		elif acts[i][0] == "treat":
			if treat(acts[i][1]):
				Sfx.play("pickup", world.player.global_position, -8.0, 0.8)
		else:
			_busy = false
			await talk(acts[i][1])
			return
	_busy = false


## One remark that fits this survivor right now: a remembered consequence first, then health, then trust.
func remark_for(n: String) -> String:
	var s := st()
	var m := memory(n)
	if hunger(n) > 0:
		return "sv_%s_hungry" % n
	if n == "Marcus" and "rescued" in m and not s["applied"].has("said:mem_rescued"):
		return "sv_mem_rescued_Marcus"
	if n == "Ruth" and int(s["empty_trips"]) >= 2 and not s["applied"].has("said:ruth_empty"):
		return "sv_ruth_empty_trips"
	if n == "Ruth" and world.expedition:
		var need: Dictionary = world.expedition.supply_need()
		if int(need["food"]) < int(need["need"]) or int(need["water"]) < int(need["need"]):
			return "sv_Ruth_supplies"
	if n == "Sarah" and health(n) in ["injured", "serious"]:
		return "sv_Sarah_hurt"
	if n == "Sarah" and "saw_death" in m and trust(n) < 60:
		return "sv_Sarah_low"
	if n == "Eddie" and world.expedition and world.expedition.level() >= 2:
		return "sv_Eddie_danger"
	return "sv_%s_%s" % [n, "high" if trust(n) >= 55 else "low"]


func talk(n: String) -> void:
	var id := remark_for(n)
	if id == "sv_mem_rescued_Marcus":
		st()["applied"]["said:mem_rescued"] = true
	elif id == "sv_ruth_empty_trips":
		st()["applied"]["said:ruth_empty"] = true
	report["talks"] += 1
	var body: Node3D = world.animators[n].root if world.animators.has(n) else null
	if body == null or not await world.converse([id], [body]):
		Dialogue.say(id, false, true)


# ------------------------------------------------------------------ scavenging companions
func companion_options() -> Array:
	var out := []
	for n in NAMES:
		if _available(n) and not weak(n):      # the hurt stay at the shelter (review note #110)
			out.append(n)
	return out


## Asked after "Scavenge for Supplies" (on foot). Returns "" for going alone.
func pick_companion(choice: Node) -> String:
	var names := companion_options()
	if names.is_empty():
		return ""
	var opts := ["Go alone"]
	for n in names:
		opts.append("Take %s (%s)" % [n, {"Eddie": "carries 10 kg", "Ruth": "finds medicine", "Sarah": "hears danger first",
			"Marcus": "covers you, looks for signs of Noah"}[n]])
	var i: int = await choice.ask("WHO COMES ALONG?", opts, world.player)
	return names[i - 1] if i >= 1 and i <= names.size() else ""


func begin_trip(n: String) -> void:
	var s := st()
	s["companion"] = n
	_early = {}
	_recovered = false
	_hint_t = 3.0
	if n == "":
		return
	_end_free_time()
	_start_follow(n, false)
	Dialogue.say("sv_companion_" + n if trust(n) >= 35 else "sv_companion_reluctant", false, true)


func _start_follow(n: String, recover: bool) -> void:
	var body: Node3D = world.animators[n].root
	follow = body.get_node_or_null("SV_Follow") as VeilCompanionFollow
	if follow == null:
		follow = VeilCompanionFollow.new()
		follow.name = "SV_Follow"
		follow.set_meta("sv_companion", true)
		body.add_child(follow)
	follow.setup(body, world.player)
	follow.gap = 2.6
	follow.start()
	_add_helper(n)
	if recover:
		follow.recover_behind.call_deferred(3.0)


## Trip over (expedition.secure()): rewards, bonuses and, if the companion was left far behind, the cost of that.
func end_trip(got: Dictionary) -> void:
	var s := st()
	var trip := int(world.expedition.st().get("trips", 0))
	var n := String(s["companion"])
	var aw: Dictionary = cfg.get("awards", {})
	var total := 0
	for k in got:
		if k in ["canned_food", "water_bottle", "energy_snack", "chocolate_bar", "cola_bottle", "painkillers", "batteries"]:
			total += int(got[k])
	_remove_helper()
	leave_car()
	if n != "" and follow:
		var far: bool = follow.lag() > float(cfg.get("abandon_distance", 35))
		follow.stop()
		follow = null
		if far:
			award("abandoned:%d" % trip, {n: int(aw.get("abandoned", -15))}, -5)
			remember(n, "abandoned")
			_send_home(n)                                    # they make their own way back (out of sight)
		else:
			if total > 0:
				award("together:%d" % trip, {n: int(aw.get("trip_together", 2))})
			var added := deposit_pack(n)                     # back inside together: what they carried goes to the stores
			if not added.is_empty():
				_return_summary.call_deferred(n, added)
			_send_home(n)
	s["companion"] = ""
	if total > 0:
		s["empty_trips"] = 0
		s["good_trip"] = true
		award("trip:%d" % trip, cfg.get("awards", {}).get("supplies_brought", {}), int(aw.get("good_trip_morale", 4)))
	else:
		s["empty_trips"] = int(s["empty_trips"]) + 1
		award("trip:%d" % trip, {}, int(aw.get("empty_trip_morale", -4)))
	s["free"] = true
	_act_t = 2.0


## SCAVENGING COMPLETE: what the companion brought back and what went into the shelter stores (the real counts).
func _return_summary(n: String, added: Dictionary) -> void:
	var lines: Array = []
	for r in ["food", "water", "medical", "boards"]:
		if int(added.get(r, 0)) > 0:
			lines.append("%s +%d" % [{"food": "Food", "water": "Water", "medical": "Medicine", "boards": "Boards"}[r], int(added[r])])
	var text := "SCAVENGING COMPLETE\n%s returned and stored what they carried:\n%s" % [n, "    ".join(lines)]
	var stock := Game.shelter_stock()
	text += "\nShelter stores now: Food %d  Water %d  Medicine %d" % [int(stock.food), int(stock.water), int(stock.medical)]
	var choice: Node = world.phase4.choice if world.phase4 else null
	if choice and not choice.is_open():
		await choice.ask(text, ["Continue"], world.player)
	else:
		world.expedition._hint(text.replace("\n", "  "))
	world.save()


func _send_home(n: String) -> void:
	var body: Node3D = world.animators[n].root
	if not body.has_meta("shelter_feet") or not _home(body).is_finite():
		return                                               # (no place of their own yet: roll_call.gd has one for them)
	var home := _home(body)
	var c5: Node = world.expedition._c5()
	if body.get_parent() == world.market and c5 and c5._in_store(body.position):
		world.npc_walk(n, home, 1.4)
	elif body.get_parent() == world.market and world.roll:
		pass                                                 # still outside: the doors stay open for them (expedition.secure > roll_call.gd)
	else:
		world._place_unseen(body, home)


## While a companion is out: keep them close (never a visible jump) and apply their modest bonus.
func _companion_tick(delta: float) -> void:
	var n := String(st()["companion"])
	if n == "" or follow == null or not is_instance_valid(follow):
		return
	if not world.expedition.active() or (world.peril and world.peril.busy()):
		return
	var cam := world.get_viewport().get_camera_3d()
	var seen: bool = cam != null and cam.is_position_in_frustum(follow.npc.global_position + Vector3(0, 1, 0))
	if follow.lag() > 22.0 and not seen and not world.in_car and passenger == "" and not _recovered:
		_recovered = true
		follow.rejoin_unseen(3.0)                            # separated (stuck or lost): back on the trail, unseen
		report["recoveries"] += 1
	_hint_t -= delta
	if _hint_t <= 0.0 and not Dialogue.is_busy():
		_hint_t = 45.0
		if n == "Ruth":
			var c := _nearest_cache()
			var loot := _search_target(world.player.global_position, 25.0, false)
			if loot != null and (c == Vector3.INF or world.player.global_position.distance_to(loot.global_position) < world.player.global_position.distance_to(c)):
				c = loot.global_position
			if c != Vector3.INF:
				world.expedition._hint("Ruth: \"Over there - %s, maybe %d metres.\"" % [_dir_word(c), int(world.player.global_position.distance_to(c))])
				_mark("sv_ruth", c, 20.0, loot if (loot != null and c == loot.global_position) else null)
		elif n == "Marcus":
			var clue := _nearest_clue()
			if clue != Vector3.INF:
				world.expedition._hint("Marcus: \"Wait - %s. Could be something of Noah's.\"" % _dir_word(clue))
				_mark("sv_marcus", clue, 20.0)
	# Sarah hears it coming: a creature that is really out there (this trip's), close but not yet in view
	if n == "Sarah":
		for c in world.expedition.creatures:
			var node: Node3D = c.get("node") as Node3D
			if node == null or not is_instance_valid(node) or not node.is_inside_tree() or _warned.has(node.get_instance_id()):
				continue
			var d: float = world.player.global_position.distance_to(node.global_position)
			var in_view: bool = cam != null and d < 22.0 and cam.is_position_in_frustum(node.global_position + Vector3(0, 0.8, 0))
			if d < 55.0 and not in_view:
				_warned[node.get_instance_id()] = true
				world.expedition._hint("Sarah: \"Shh - something's moving, %s.\"" % _dir_word(node.global_position))
				if not Dialogue.is_busy():
					Dialogue.say("sv_sarah_early", false, false)
				break


# ------------------------------------------------------------------ riding in the repaired car
var passenger := ""                         ## the first rider ("" = nobody in the car)
var _riders: Array = []                     ## {"name", "body", "parent", "follow", "door"} one per occupied seat
const SEATS := [["Marker_Seat_Passenger", Vector3(1.6, 0.0, -0.3)], ["Marker_Seat_Rear_R", Vector3(1.6, 0.0, 1.0)],
	["Marker_Seat_Rear_L", Vector3(-1.6, 0.0, 1.0)]]
const SEAT_DROP := 0.51                     ## body root below the seat's hip point (the animator's pelvis sits 0.51 above it)


## The living companions who are with the player right now: the trip companion first, then anyone following on a
## story trip. They take the free seats in order; nobody else boards.
func _boarders(instant: bool) -> Array:
	var out: Array = []
	var n := String(st()["companion"])
	if n != "" and follow != null and is_instance_valid(follow) and alive(n):
		out.append([n, follow])
	if instant:
		return out                                       # a load inside the car: only the saved trip companion
	for f in world.expedition._followers():
		var nm := String((f as VeilCompanionFollow).npc.name)
		if f != follow and world.animators.has(nm) and alive(nm):
			out.append([nm, f])
	return out


## The player got in: everyone with them (alive, not far off) walks to a door and takes a seat; the car is not driven
## off until they are in (at most a few seconds). instant: a load inside the car.
func board_car(instant := false) -> void:
	if not _riders.is_empty():
		return
	var car: Node3D = world.sedan
	var walking: Array = []
	for who in _boarders(instant):
		if walking.size() >= SEATS.size():
			break                                        # the car is full: the others stay on foot behind it
		var n: String = who[0]
		var body := world.animators[n].root as Node3D
		var seat_def: Array = SEATS[walking.size()]
		if car.find_child(String(seat_def[0]), true, false) == null or body.global_position.distance_to(car.global_position) > 25.0:
			continue
		(who[1] as VeilCompanionFollow).stop()
		var door: Vector3 = car.global_transform * (seat_def[1] as Vector3)
		door.y = body.global_position.y
		walking.append([n, body, seat_def, who[1], door])
		if not instant:
			world.npc_walk(n, body.get_parent_node_3d().to_local(door), 2.2)
	var t := 0.0
	while not instant and t < 8.0 and walking.any(func(w): return Vector2((w[1] as Node3D).global_position.x - (w[4] as Vector3).x, (w[1] as Node3D).global_position.z - (w[4] as Vector3).z).length() > 0.7):
		await Game.clock.frame
		t += get_process_delta_time()
	for w in walking:
		_seat(w[0], w[1], w[2], w[3])


func _seat(n: String, body: Node3D, seat_def: Array, fol: Node) -> void:
	var car: Node3D = world.sedan
	var seat := car.find_child(String(seat_def[0]), true, false) as Node3D
	if passenger == "":
		passenger = n
	_riders.append({"name": n, "body": body, "parent": body.get_parent_node_3d(), "follow": fol, "door": seat_def[1]})
	body.collision_layer = 0
	body.collision_mask = 0
	body.reparent(seat, false)
	# on the seat, facing the way the car drives (its -Z): measured on the body's own skeleton forward, so every
	# rig sits facing the windscreen whatever way its model was built
	body.global_transform = Transform3D(car.global_basis, seat.global_position - Vector3(0, SEAT_DROP, 0))
	var an = world.animators.get(n)
	if an:
		face_forward(body, an, car)
		an.walk_to([])
		an.hold_facing = true                            # no turning round in the seat to look at the player
		an.set_seated(true, 0.45)


## The player got out: each rider gets out on their own side, onto clear ground, and follows again.
func leave_car() -> void:
	if _riders.is_empty():
		return
	var car: Node3D = world.sedan
	var riders := _riders
	_riders = []
	passenger = ""
	for r in riders:
		var n := String(r["name"])
		var body: Node3D = r["body"]
		if not is_instance_valid(body):
			continue
		var parent: Node3D = r["parent"] if r["parent"] and is_instance_valid(r["parent"]) else world as Node3D
		body.reparent(parent, true)
		var out: Vector3 = car.global_transform * (r["door"] as Vector3)
		var vb := body as VeilSurvivorBody
		if vb:
			body.global_transform = Transform3D(Basis(Vector3.UP, car.global_rotation.y), out)
			var safe := vb.nearest_safe(out, 4.0)
			if safe.is_finite():
				body.global_position = safe
			body.collision_layer = VeilSurvivorBody.LAYER
			body.collision_mask = VeilSurvivorBody.SOLIDS
		var an = world.animators.get(n)
		if an:
			an.hold_facing = false
			an.set_seated(false)
		var fol = r["follow"]
		if fol and is_instance_valid(fol):
			fol.start()


# ------------------------------------------------------------------ companion help on a trip
## Companion packs: real items (food, water, medicine) carried by each survivor, by the items' own weights, saved in
## Game.world_state["companion_packs"] (so they survive a load whether or not that companion is out). Eddie carries
## more. Nothing goes into a pack by itself: the player hands it over, or asks the companion to search.
const PACKS_KEY := "companion_packs"
const OLD_PACK_KEY := "eddie_pack"          ## older saves: Eddie's pack alone (moved into the new store once)
const CAPACITY := {"Eddie": 10.0}           ## kg; everyone else DEFAULT_CAP
const DEFAULT_CAP := 4.0
const SEARCH_RANGE := 9.0
var _helper: Interactable = null
var _searching := false
var _warned := {}


func packs() -> Dictionary:
	if not Game.world_state.has(PACKS_KEY):
		var d := {}
		var old: Array = Game.world_state.get(OLD_PACK_KEY, [])
		if not old.is_empty():
			d["Eddie"] = old.duplicate()
		Game.world_state[PACKS_KEY] = d
		Game.world_state.erase(OLD_PACK_KEY)
	return Game.world_state[PACKS_KEY]


func pack(n := "Eddie") -> Array:
	return (packs().get(n, []) as Array)


func capacity(n: String) -> float:
	return float(CAPACITY.get(n, DEFAULT_CAP))


func pack_weight(n := "Eddie") -> float:
	var w := 0.0
	for id in pack(n):
		w += float(Game.item_info(String(id)).get("weight", 0.0))
	return w


func _pack_fits(n: String, id: String) -> bool:
	return pack_weight(n) + float(Game.item_info(id).get("weight", 0.0)) <= capacity(n) + 0.001


static func _packable(id: String) -> bool:
	return Game.shelter_resource(id) in ["food", "water", "medical", "boards"]


func _pack_put(n: String, id: String) -> void:
	var d := packs()
	var a: Array = (d.get(n, []) as Array).duplicate()
	a.append(id)
	d[n] = a


func _give(n: String, id: String) -> bool:
	if not Game.has_item(id) or not _packable(id) or not _pack_fits(n, id):
		return false
	Game.remove_item(id)
	_pack_put(n, id)
	Game.inventory_changed.emit()
	return true


func _take_back(n: String, id: String) -> bool:
	var d := packs()
	var a: Array = (d.get(n, []) as Array).duplicate()
	if not (id in a):
		return false
	a.erase(id)
	d[n] = a
	Game.add_item(id)
	return true


func _pack_text(n: String) -> String:
	var counts := {}
	for id in pack(n):
		counts[id] = int(counts.get(id, 0)) + 1
	var parts: Array = []
	for id in counts:
		parts.append("%s x%d" % [Game.item_info(String(id)).get("name", id), counts[id]])
	return "CARRYING  %.1f / %.1f kg (%.1f free)\n%s" % [pack_weight(n), capacity(n), maxf(capacity(n) - pack_weight(n), 0.0),
		", ".join(parts) if not parts.is_empty() else "nothing yet"]


## Back at the shelter together: what the companion carried goes into the shelter stores (food / water / medicine),
## counted exactly once (the pack is emptied as it is stored). Returns {resource: units} added.
func deposit_pack(n: String) -> Dictionary:
	var d := packs()
	var a: Array = (d.get(n, []) as Array).duplicate()
	var added := {}
	if a.is_empty():
		return added
	var stock := Game.shelter_stock()
	var keep: Array = []
	for id in a:
		var r := Game.shelter_resource(String(id))
		if r in ["food", "water", "medical", "boards"]:
			stock[r] = int(stock.get(r, 0)) + 1
			added[r] = int(added.get(r, 0)) + 1
		else:
			keep.append(id)                          # (nothing else is ever packed; kept, never destroyed)
	Game.world_state["shelter_stock"] = stock
	d[n] = keep
	return added


func _add_helper(n: String) -> void:
	_remove_helper()
	var body: Node3D = world.animators[n].root
	_helper = Interactable.attach(body, {"kind": "custom", "label": n,
		"prompt_text": Interactable.key_hint() + "%s: Pack / Search Nearby" % n})
	_helper.name = "SV_Help"
	_helper.used.connect(func(_b): _help_menu(n))


func _remove_helper() -> void:
	if _helper and is_instance_valid(_helper):
		_helper.queue_free()
	_helper = null


## The nearest unlooted food / water / medicine pickup (inside an unlocked container or loose) on the same floor.
func _search_target(from: Vector3, rng: float, same_floor := true) -> Interactable:
	var best: Interactable = null
	for nd in get_tree().get_nodes_in_group("veil_pickup"):
		var it := nd as Interactable
		if it == null or it.taken or not it.is_visible_in_tree() or not _packable(it.item_id):
			continue
		if same_floor and absf(it.global_position.y - from.y) > 1.6:
			continue
		var c := it.container
		if c and c.lock_check.is_valid() and String(c.lock_check.call()) != "":
			continue
		var d := from.distance_to(it.global_position)
		if d <= rng and (best == null or d < from.distance_to(best.global_position)):
			best = it
	return best


## [E] on the trip companion: their pack (what, weight, room left), give / take back, search nearby, wait / follow.
func _help_menu(n: String) -> void:
	var choice: Node = world.phase4.choice if world.phase4 else null
	if choice == null or choice.is_open() or _searching or String(st()["companion"]) != n or (world.peril and world.peril.busy()):
		return
	var body: Node3D = world.animators[n].root
	while true:
		var title := n.to_upper() + "\n" + _pack_text(n)
		var opts: Array = []
		var acts: Array = []
		var target := _search_target(body.global_position, SEARCH_RANGE)
		if target:
			opts.append("Search Nearby (up to 3 containers)")
			acts.append(["search_all", null])
			opts.append("Search that %s" % (String(target.container.label).to_lower() if target.container else "spot"))
			acts.append(["search", target])
		var seen: Array = []
		for id in Game.inventory:
			if _packable(String(id)) and not (id in seen):
				seen.append(id)
				if _pack_fits(n, String(id)):
					opts.append("Give %s: %s (%d carried)" % [n, Game.item_info(String(id)).get("name", id), Game.inventory.count(id)])
					acts.append(["give", id])
		seen.clear()
		for id in pack(n):
			if not (id in seen):
				seen.append(id)
				opts.append("Take back: %s (x%d)" % [Game.item_info(String(id)).get("name", id), pack(n).count(id)])
				acts.append(["take", id])
		if follow and is_instance_valid(follow):
			opts.append("Wait Here" if follow.active else "Follow Me")
			acts.append(["wait" if follow.active else "follow", null])
		opts.append("Close")
		acts.append(["close", null])
		var i: int = await choice.ask(title, opts, world.player)
		var act: Array = acts[clampi(i, 0, acts.size() - 1)] if i >= 0 else ["close", null]
		match String(act[0]):
			"give":
				_give(n, String(act[1]))
			"take":
				_take_back(n, String(act[1]))
			"wait":
				follow.stop()
			"follow":
				follow.start()
			"search":
				_search(n, act[1] as Interactable)
				return
			"search_all":
				_search_many(n, 3)
				return
			_:
				return


## The companion walks to the container, opens it and takes what is there - into their own pack when it fits,
## otherwise handed to the player - and says so. Nothing is found that the container does not hold; an unreachable
## one is left. Companions never search on their own.
func _search(n: String, it: Interactable) -> void:
	_searching = true
	var body := world.animators[n].root as Node3D
	var f := follow
	var was_following: bool = f != null and f.active
	if f:
		f.stop()
	var spot := Vector3(it.global_position.x, body.global_position.y, it.global_position.z)
	var vb := body as VeilSurvivorBody
	if vb:
		var safe := vb.nearest_safe(spot, 1.6)
		if safe.is_finite():
			spot = safe
	world.npc_walk(n, body.get_parent_node_3d().to_local(spot), 1.4)
	var t := 0.0
	while t < 9.0 and is_instance_valid(it) and not it.taken and Vector2(body.global_position.x - it.global_position.x,
			body.global_position.z - it.global_position.z).length() > 1.25:
		await Game.clock.frame
		t += get_process_delta_time()
	if is_instance_valid(it) and not it.taken and t < 9.0:
		if it.container and not it.container.is_open:
			it.container.set_open(true)
			Sfx.play("door_open", it.container.global_position, -6.0, 1.3)
		await get_tree().create_timer(0.6, false).timeout
		if is_instance_valid(it) and not it.taken:
			var id := it.item_id
			var nm: String = Game.item_info(id).get("name", id)
			if not _pack_fits(n, id) and world.trips and world.trips.running() and world.trips.room() < VeilTrips.kilos(id):
				world.expedition._hint("%s: \"There's %s here, but neither of us can carry it.\"" % [n, String(nm).to_lower()])
				_searching = false
				if f and is_instance_valid(f) and f == follow and was_following:
					f.start()
				return
			it.interact(body)                                  # the container's own pickup: taken, saved, added
			if _give(n, id):
				world.expedition._hint("%s collected %s." % [n, nm])
			else:
				world.expedition._hint("%s found %s - no room to carry it, handed to you." % [n, nm])
	else:
		world.expedition._hint("%s: \"Can't get to it.\"" % n)
	_searching = false
	if f and is_instance_valid(f) and f == follow and was_following:
		f.start()


## Search Nearby: the companion works through up to `count` reachable containers with supplies, one after the
## other, and stops when their pack is full or nothing is left close by.
func _search_many(n: String, count: int) -> void:
	var body: Node3D = world.animators[n].root
	var done := 0
	while done < count:
		if pack_weight(n) >= capacity(n) - 0.2:
			world.expedition._hint("%s: \"My pack's full.\"" % n)
			break
		var t := _search_target(body.global_position, SEARCH_RANGE)
		if t == null:
			if done == 0:
				world.expedition._hint("%s: \"Nothing else here.\"" % n)
			break
		await _search(n, t)
		done += 1
		if not t.taken:
			break                                         # could not reach that one: stop rather than loop on it


## A small diamond over what the companion pointed at, for a while (the HUD's own world markers).
func _mark(key: String, at: Vector3, seconds: float, watch: Node = null) -> void:
	var old := world.get_node_or_null(key) as Node3D
	if old:
		old.queue_free()
	var m := Node3D.new()
	m.name = key
	world.add_child(m)
	m.global_position = at
	world.hud.world_diamond(key, m)
	# it goes as soon as the thing is taken (or the player has stood on the spot): the marker used to hang in the air after the pickup (review note #40)
	var t := 0.0
	while t < seconds and is_instance_valid(m):
		await get_tree().create_timer(0.3, false).timeout
		t += 0.3
		if watch != null and (not is_instance_valid(watch) or bool(watch.get("taken"))):
			break
		if is_instance_valid(m) and world.player.global_position.distance_to(at) < 1.4:
			break
	if is_instance_valid(m):
		world.hud.world_diamond(key, null)
		m.queue_free()


func _nearest_cache() -> Vector3:
	var best := Vector3.INF
	var p: Vector3 = world.player.global_position
	for k in world.expedition.its:
		if String(k).begins_with("exp/") and is_instance_valid(world.expedition.its[k]):
			var it: Node3D = world.expedition.its[k]
			if it.is_visible_in_tree() and (best == Vector3.INF or p.distance_to(it.global_position) < p.distance_to(best)):
				best = it.global_position
	return best


func _nearest_clue() -> Vector3:
	var p: Vector3 = world.player.global_position
	var best := Vector3.INF
	for it in world.find_children("*", "Interactable", true, false):
		var l := String(it.get("label")).to_lower() + " " + String(it.get("prompt_text")).to_lower()
		if it.is_visible_in_tree() and String(it.get("prompt_text")) != "" and ("noah" in l or "backpack" in l or "note" in l) \
				and p.distance_to(it.global_position) < 30.0:
			if best == Vector3.INF or p.distance_to(it.global_position) < p.distance_to(best):
				best = it.global_position
	return best


func _dir_word(at: Vector3) -> String:
	var to: Vector3 = at - world.player.global_position
	var fwd: Vector3 = -world.player.global_transform.basis.z
	var a := rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)))
	return "straight ahead" if absf(a) < 35 else ("behind us" if absf(a) > 135 else ("to the right" if a > 0 else "to the left"))


# ------------------------------------------------------------------ shelter activities (free time only)
func activity(n: String) -> String:
	var s := st()
	if not alive(n):
		return ""
	if weak(n):
		return "rest"
	for m in NAMES:
		if n == "Ruth" and m != n and alive(m) and health(m) in ["injured", "serious"]:
			return "tend:" + m
	var sched: Array = SCHEDULE[n]
	return String(sched[(int(s["nights"]) + int(world.expedition.st().get("trips", 0)) if world.expedition else 0) % sched.size()])


func _activity_target(n: String, act: String, body: Node3D) -> Vector3:
	if act == "rest" or not body.has_meta("shelter_feet"):
		return _home(body)
	if act.begins_with("tend:") or act == "talk":
		var other := act.get_slice(":", 1) if act.begins_with("tend:") else ("Ruth" if n == "Eddie" else "Eddie")
		if not _available(other):
			return _home(body)
		var ob: Node3D = world.animators[other].root
		var off := Vector3(0.9, 0, 0.3) if n < other else Vector3(-0.9, 0, -0.3)
		return ob.position + off
	return SPOTS.get(act, Vector3.INF)


func _activities(delta: float) -> void:
	_act_t -= delta
	if _act_t > 0.0:
		return
	_act_t = 3.0
	var s := st()
	if not bool(s["free"]) or world.expedition == null or world.expedition.shelter() == "" or not _quiet():
		return
	for n in NAMES:
		if not _available(n) or String(s["companion"]) == n:
			continue
		var an = world.animators.get(n)
		var body: Node3D = an.root
		if an.is_walking() or body.get_node_or_null("Follow") and (body.get_node("Follow") as VeilCompanionFollow).active:
			continue
		var act := activity(n)
		var to := _activity_target(n, act, body)
		s["activities"][n] = act
		if to.is_finite() and body.position.distance_to(to) > 1.2:
			world.npc_walk(n, to, 1.2)
			report["walks"] += 1


## The story needs everyone where it left them: walk back (never placed in view).
func _end_free_time() -> void:
	var s := st()
	if not bool(s["free"]):
		return
	s["free"] = false
	s["activities"] = {}
	for n in NAMES:
		if not _available(n) or String(s["companion"]) == n:
			continue
		var body: Node3D = world.animators[n].root
		var home := _home(body)
		if home.is_finite() and body.position.distance_to(home) > 0.6:
			world.npc_walk(n, home, 1.4)


## The story's own spot for this survivor (market-local), where the chapter last placed them.
func _home(body: Node3D) -> Vector3:
	if not body.has_meta("shelter_feet") or body.get_parent() != world.market:
		return Vector3.INF
	return world.market.to_local(body.get_meta("shelter_feet"))


func _process(delta: float) -> void:
	if world == null or not Game.world_state.has("survivors"):
		return
	_deliver_event(delta)
	_show_it(delta)
	_companion_tick(delta)
	_activities(delta)



## Turn a seated body (about its own origin) so its skeleton's forward points along the car's driving direction.
static func face_forward(body: Node3D, an: Node, car: Node3D) -> void:
	var want := -car.global_basis.z
	want.y = 0.0
	var have: Vector3 = an.world_forward() if an and an.has_method("world_forward") else -body.global_basis.z
	if want.length() < 0.01 or have.length() < 0.01:
		return
	body.global_rotate(Vector3.UP, have.normalized().signed_angle_to(want.normalized(), Vector3.UP))
