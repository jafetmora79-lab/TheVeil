extends Node
class_name VeilTrips
## THE VEIL - what makes a supply trip a choice (world.trips; supplies step 2). Only while a run is on (expedition.active()); the story's own steps are untouched.
##   the bag       BAG kilos of supplies (food, water, medicine, boards; nothing else counts). Full: what is too much goes to whoever came along, else one puts something down for it.
##   the trunk     of the player's car: far more room. Emptied into the stores by itself when the car is back at the shelter; if it was left out in town, so is what lies in it.
##   a request     once a day somebody asks for something that keeps them alive (WANTS: what it does from then on: _good) before the player goes. It lies in a cupboard of one of the houses, marked on the map. Brought: trust. Promised and not brought by night: some of it lost.
##   who comes     Marcus shoots, if he is lent the gun (the player's own rounds), and pulls things off; Eddie carries 10 kg; Ruth knows where medicine lies; Sarah hears them first (and what sits over a door).
##   going late    a second run on the same day: it begins where the first would be after ten minutes, more often, darker, and better things lie about. Whoever went is tired tonight.
## Skitters over doorways: game/world/door_ambush.gd. How hard they bite: `bite()` (Settings > Scare intensity).      Test: trips_test

const BAG := 8.0
const TRUNK := 30.0
const BULK := ["food", "water", "medical", "boards"]
const LATE_AT := 600.0                   ## seconds of danger a late run begins with
const LATE_FINDS := ["painkillers", "barricade_boards", "handgun_rounds", "canned_food", "painkillers"]
const HELP_R := 7.0
## who: [the thing, what they call it, how they ask, what they say when it is there, what they say when it is not, what it is good for (GOOD does it)]
## The owner's rule (2026-12-26): nobody is sent out there for a trinket. What is asked for keeps people alive, and does something in the game from then on.
const WANTS := {
	"Ruth": ["want_pills", "antibiotics", "One dirty cut, that's all it takes in here, and I've got nothing for it. Somebody out there never finished their antibiotics.",
		"Real antibiotics. Do you know what this is worth? Thank you.", "Then nobody gets cut. Nobody.", "Everybody who is hurt gets better, and there is medicine for two more."],
	"Sarah": ["want_radio", "a pair of two-way radios", "I can see half the town from the roof. I watch them come at you, and I can't say a word. If we had a pair of radios...",
		"Testing. You hear me? Good. From now on I see it, you know it.", "Then I'll keep watching. And hope you look up.", "From the roof she tells you what is coming, on every supply run."],
	"Eddie": ["want_nails", "a hammer and nails", "Those boards on the back door? They're leaning. We're calling it a barricade and they're leaning. I need a hammer and nails.",
		"Now that's a door. Let them come and knock.", "No nails. So we lean them again. Harder.", "The back door holds better, every night."],
	"Marcus": ["want_rounds", "a box of rounds", "I counted what's left for that gun. It isn't enough for one bad night. Half this town kept a box in a drawer somewhere.",
		"That's more like it. Make them count.", "Then we don't miss. That's the plan.", "12 rounds for the handgun."],
	"Survivor": ["want_tablets", "water tablets", "The tap in the back still runs. It runs brown. With purification tablets we could drink that. Campers have them, hunters too.",
		"Smells like a swimming pool. Best thing I ever drank.", "Bottles, then. As long as there are bottles.", "Four days of water for one person, out of the tap."],
}
const KIT := ["want_kit", "a first aid kit", "%s isn't getting better by itself. Painkillers won't do it. Somebody out there must have had a proper first aid kit.",
	"Hold still, %s. This is the real thing.", "We'll have to make do for %s.", "%s gets better."]

static var on := true                     ## (tests) off: as it was before
var world: Node
var ex: Node
var report := {"swaps": 0, "handed": 0, "shots": 0, "unloaded": 0}
var ambush: VeilDoorAmbush
var _trunk_it: Interactable
var _tick := 0.0
var _late_nodes: Array = []
var _said: Array = []                     ## what the end of the trip adds to its summary
var _gun: VeilNpcGun
var _aim: Node3D
var _aim_t := 0.0
var _shot_t := 0.0
var _stopped := false
var _ruth := {}
var _was := false
var _put_n := 0


static func of(node: Node) -> VeilTrips:
	return node.get_tree().get_first_node_in_group("veil_trips") as VeilTrips if node.is_inside_tree() else null


## How hard whatever hunts on a supply trip bites.
static func bite() -> float:
	return [0.6, 1.0, 1.4][clampi(int(Game.settings.get("scare", 1)), 0, 2)]


func setup(w: Node) -> void:
	world = w
	ex = w.expedition
	add_to_group("veil_trips")
	ambush = VeilDoorAmbush.new()
	ambush.name = "DoorAmbush"
	add_child(ambush)
	ambush.setup(w)
	var old := String(st()["req"].get("item", ""))      # (a save from before what they ask for was changed)
	if old != "" and Game.item_info(old).is_empty():
		st()["req"] = {}
	for id in Game.inventory.duplicate():
		if String(id).begins_with("want_") and Game.item_info(String(id)).is_empty():
			Game.inventory.erase(id)
	for i in 6:                                # (after the houses have been opened)
		await Game.clock.frame
	_lay_out()


func st() -> Dictionary:
	if not Game.world_state.has("trips"):
		Game.world_state["trips"] = {"req": {}, "req_day": -1, "late_day": -1, "late": false, "left": []}
	return Game.world_state["trips"]


func running() -> bool:
	return on and ex != null and ex.active()


func late() -> bool:
	return running() and bool(st()["late"])


func _process(delta: float) -> void:
	if world == null or ex == null:
		return
	if running():
		_marcus(delta)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.25
	var now := running()
	if _was and not now:
		_gun_back()
		_ruth = {}
	_was = now
	if not now and lent():
		_gun_back()
	_trunk_tick()
	if now:
		_ruth_tick()
		_radio()


# ------------------------------------------------------------------ the bag
static func bulky(id: String) -> bool:
	return Game.shelter_resource(id) in BULK


static func kilos(id: String) -> float:
	return float(Game.item_info(id).get("weight", 0.0))


static func used() -> float:
	var w := 0.0
	for id in Game.inventory:
		if bulky(String(id)):
			w += kilos(String(id))
	return w


func room() -> float:
	return BAG - used()


## Whoever came along, when near enough to take something out of the player's hands.
func _hands(id: String) -> String:
	var sv = world.survivors
	var n := String(sv.st()["companion"])
	if n == "" or sv.follow == null or not is_instance_valid(sv.follow) or not sv._pack_fits(n, id) or not sv._packable(id):
		return ""
	var b: Node3D = sv.follow.npc
	return n if b.global_position.distance_to(world.player.global_position) < 10.0 else ""


## Asked by every pickup (interactable.gd) before it is taken: true = it stays where it is (and a sheet asks what to put down for it).
func too_much(it: Interactable, by: Node) -> bool:
	if not running() or by != world.player or not bulky(it.item_id) or room() >= kilos(it.item_id) - 0.001 or _hands(it.item_id) != "":
		return false
	if not _asking:
		_swap(it)
	return true


func picked(id: String, by: Node) -> void:
	if not running() or by != world.player or not bulky(id):
		return
	if room() < -0.001:
		var n := _hands(id)
		if n != "" and world.survivors._give(n, id):
			report["handed"] += 1
			ex._hint("%s takes it:  %.1f of %.0f kg" % [VeilNights.called(n), world.survivors.pack_weight(n), world.survivors.capacity(n)])
			return
	ex._hint("Supplies in your bag:  %.1f of %.0f kg" % [used(), BAG])


var _asking := false


func _swap(it: Interactable) -> void:
	var choice: Node = world.phase4.choice if world.phase4 else null
	if choice == null or choice.is_open():
		return
	_asking = true
	var id := it.item_id
	var short := kilos(id) - room()
	var opts: Array = ["Leave It"]
	var acts: Array = [[]]
	var seen: Array = [id]
	for h in Game.inventory:
		var o := String(h)
		if o in seen or not bulky(o):
			continue
		seen.append(o)
		var k := maxi(ceili((short - 0.001) / maxf(kilos(o), 0.01)), 1)
		if Game.inventory.count(o) >= k:
			opts.append("Put Down %s x%d  (%.1f kg)" % [Game.item_info(o).get("name", o), k, kilos(o) * k])
			acts.append([o, k])
	var i: int = await choice.ask("YOUR BAG IS FULL:  %.1f of %.0f kg\n%s weighs %.1f kg." % [used(), BAG, Game.item_info(id).get("name", id), kilos(id)], opts, world.player)
	_asking = false
	if i > 0 and i < acts.size():
		for n in int(acts[i][1]):
			put_down(String(acts[i][0]))
		report["swaps"] += 1
		if is_instance_valid(it) and not it.taken:
			it.interact(world.player)


## Out of the bag and on the floor by the player's feet. It lies there for the rest of the day.
func put_down(id: String) -> bool:
	if not running() or not Game.has_item(id) or not bulky(id):
		return false
	Game.remove_item(id)
	var p: Node3D = world.player
	var at := p.global_position
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	for k in 8:                                 # beside the feet, where nothing stands
		var o := p.global_position + (-p.global_basis.z).rotated(Vector3.UP, 0.5 + (_put_n + k) * 0.8) * 0.62
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 0.4, 0), o + Vector3(0, 0.4, 0), 1, [p.get_rid()])).is_empty():
			at = o
			break
	_put_n += 1
	var n := int(st().get("n", 0)) + 1
	st()["n"] = n
	var e := {"id": id, "pos": [at.x, at.y + 0.3, at.z], "key": "exp/left_%d" % n, "day": ex._today()}
	st()["left"].append(e)
	_lay(e, false)
	Sfx.play("pickup", at, -4.0, 0.8)
	return true


func _lay(e: Dictionary, high := true) -> void:
	if (Game.world_state.get(e["key"], {}) as Dictionary).get("taken", false):
		return
	ex._cache({"pos": e["pos"]}, String(e["key"]), String(e["id"]), "", "", 1.0)
	if not high and ex.its.has(e["key"]):       # (settling looks from 1.5 m up: a table over it would catch it)
		var node: Node3D = ex.its[e["key"]].get_parent()
		var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(node.global_position, node.global_position - Vector3(0, 2, 0), 1, [world.player.get_rid()]))
		if h:
			node.global_position.y = (h["position"] as Vector3).y + 0.002


# ------------------------------------------------------------------ the trunk
func trunk() -> Array:
	if not Game.world_state.has("car_trunk"):
		Game.world_state["car_trunk"] = []
	return Game.world_state["car_trunk"]


func trunk_weight() -> float:
	var w := 0.0
	for id in trunk():
		w += kilos(String(id))
	return w


func _trunk_tick() -> void:
	var car: Node3D = world.sedan
	if _trunk_it == null:
		if car == null:
			return
		_trunk_it = ex._spot("TripTrunk", car.global_transform * Vector3(0, 0.9, 2.65), Vector3(1.6, 1.1, 0.8), _use_trunk)
		_trunk_it.reparent(car, true)
		_trunk_it.transform = Transform3D(Basis(), Vector3(0, 0.9, 2.65))
	var show: bool = running() and Game.has_flag("vehicle_repaired") and not world.in_car and car.visible and absf(float(car.speed)) < 0.3
	_trunk_it.prompt_text = "[E] Trunk  (%.0f of %.0f kg)" % [trunk_weight(), TRUNK] if show else ""
	_trunk_it.collision_layer = 8 if show else 0


func _use_trunk(_b: Node) -> void:
	var choice: Node = world.phase4.choice if world.phase4 else null
	if choice == null or choice.is_open() or not running():
		return
	var opts: Array = []
	var acts: Array = []
	var sv = world.survivors
	var n := String(sv.st()["companion"])
	if used() > 0.0:
		opts.append("Put Your Supplies In  (%.1f kg)" % used())
		acts.append("in")
	if n != "" and not sv.pack(n).is_empty() and sv.follow and sv.follow.npc.global_position.distance_to(world.player.global_position) < 12.0:
		opts.append("Put In What %s Carries  (%.1f kg)" % [n, sv.pack_weight(n)])
		acts.append("theirs")
	if not trunk().is_empty():
		opts.append("Take Out What Fits")
		acts.append("out")
	opts.append("Close")
	acts.append("")
	var i: int = await choice.ask("THE TRUNK:  %.1f of %.0f kg\n%s" % [trunk_weight(), TRUNK, listed(trunk())], opts, world.player)
	var act := String(acts[i]) if i >= 0 and i < acts.size() else ""
	if act != "":
		load_trunk(act, n)
		Sfx.play("door_close", _trunk_it.global_position, -4.0, 0.8)


func load_trunk(act: String, n := "") -> void:
	match act:
		"in":
			for id in Game.inventory.duplicate():
				if bulky(String(id)) and trunk_weight() + kilos(String(id)) <= TRUNK + 0.001:
					Game.remove_item(String(id))
					trunk().append(String(id))
		"theirs":
			for id in world.survivors.pack(n).duplicate():
				if trunk_weight() + kilos(String(id)) <= TRUNK + 0.001 and world.survivors._take_back(n, String(id)):
					Game.remove_item(String(id))
					trunk().append(String(id))
		"out":
			for id in trunk().duplicate():
				if room() >= kilos(String(id)) - 0.001:
					trunk().erase(id)
					Game.add_item(String(id))


static func listed(a: Array) -> String:
	var c := {}
	for id in a:
		c[id] = int(c.get(id, 0)) + 1
	var out: Array = []
	for id in c:
		out.append("%s x%d" % [Game.item_info(String(id)).get("name", id), c[id]])
	return ", ".join(out) if not out.is_empty() else "Empty."


# ------------------------------------------------------------------ somebody asks for something
func _asker() -> Array:
	var sv = world.survivors
	for n in sv.NAMES:                          # somebody is hurt: that first
		if n in world.shelter_roster() and sv.health(n) in ["injured", "serious"]:
			for by in ["Ruth", "Eddie", "Marcus", "Sarah"]:
				if by != n and by in world.shelter_roster():
					return [by, n]
	var who: Array = world.shelter_roster().filter(func(k): return WANTS.has(k) and not gear(WANTS[k][0]) and (k != "Marcus" or (world.sidearm != null and world.sidearm.has_gun())))
	if who.is_empty():
		return []
	return [who[ex._today() % who.size()], ""]


func request() -> Dictionary:
	return st()["req"]


func _words(k: int) -> String:
	var r := request()
	return String((KIT[k] as String) % r["for"] if r["for"] != "" and "%s" in String(KIT[k]) else KIT[k]) if r["for"] != "" else String(WANTS[r["by"]][k])


## At the doors, before a run: once a day.
func ask(choice: Node) -> void:
	if not request().is_empty() and int(request()["day"]) != ex._today():
		_forget_it()
	if not on or not VeilNights.on or not world.nights.running() or int(st()["req_day"]) == ex._today() or not st()["req"].is_empty():
		return
	var a := _asker()
	st()["req_day"] = ex._today()
	if a.is_empty():
		return
	st()["req"] = {"by": a[0], "for": a[1], "day": ex._today(), "item": KIT[0] if a[1] != "" else WANTS[a[0]][0]}
	if not _hide_it():
		st()["req"] = {}
		return
	var i: int = await choice.ask("%s ASKS YOU SOMETHING\n\"%s\"\n\n%s:  %s" % [VeilNights.called(a[0]).to_upper(), _words(2), _words(1).capitalize(), _words(5)], ["I'll Look for It", "I Can't Promise That"], world.player)
	if i != 0:
		_forget_it()
		return
	if String(Game.world_state.get("map_dest", "")) == "":
		Game.world_state["map_dest"] = "part:request"


## In a cupboard of a house not too far off; the same one after a load.
func _hide_it() -> bool:
	var r := request()
	if r.is_empty() or Game.has_item(String(r["item"])):
		return false
	var hs := _houses()
	if hs.is_empty():
		return false
	var k: int = absi(("req%d%s" % [r["day"], r["by"]]).hash())
	for i in hs.size():
		var h = hs[(k + i) % hs.size()] if not r.has("house") else hs.filter(func(x): return String(x.house.name) == r["house"])[0]
		if h.add_find("request", String(r["item"]), "exp/request_%d" % int(r["day"]), String(r.get("at", ""))) != null:
			r["house"] = String(h.house.name)
			var c: Interactable = h._loot_container["request"]
			r["at"] = String(h.house.get_path_to(c))
			c.ajar()                                       # (a hand open: the eye goes to it)
			return true
		if r.has("house"):
			break
	return false


func _houses() -> Array:
	var c: Vector3 = ex.shelter_spot()
	var out: Array = []
	for k in ex.houses:
		var h = ex.houses[k]
		if h is Node and is_instance_valid(h) and h.ok:
			var d: float = (h.house as Node3D).global_position.distance_to(c)
			if d > 30.0 and d < 170.0:
				out.append(h)
	out.sort_custom(func(a, b): return a.house.global_position.distance_to(c) < b.house.global_position.distance_to(c))
	return out


func _forget_it() -> void:
	var r := request()
	for h in _houses():
		h.drop_find("request")
	if Game.has_item(String(r.get("item", ""))):
		Game.remove_item(String(r["item"]))
	if String(Game.world_state.get("map_dest", "")) == "part:request":
		Game.world_state.erase("map_dest")
	st()["req"] = {}


## The three nearest lots of planks, as long as the back door needs any.
func _board_leads() -> Array:
	var ns = world.nights
	if ns == null or not ns.running() or ns.boards() + int(ns.stock()["boards"]) + Game.inventory.count("barricade_boards") >= 3:
		return []
	var from: Vector3 = world.player.global_position
	var out: Array = []
	for h in _houses():
		if h.boards != null and is_instance_valid(h.boards) and not h.boards.taken:
			out.append(["part:boards_" + String(h.house.name), "LOOSE BOARDS", (h.boards.get_parent() as Node3D).global_position])
	for k in ex.its:
		var it = ex.its[k]
		if String(k).begins_with("exp/cache_boards") and is_instance_valid(it) and not it.taken and String(it.item_id) == "barricade_boards":
			out.append(["part:" + String(k).get_file(), "LOOSE BOARDS", (it as Node3D).global_position])
	out.sort_custom(func(a, b): return from.distance_squared_to(a[2]) < from.distance_squared_to(b[2]))
	return out.slice(0, 3)


func leads() -> Array:
	var out: Array = []
	if not on:
		return out
	var r := request()
	if not r.is_empty() and not Game.has_item(String(r["item"])):
		for h in _houses():
			if h.loot.has("request") and not h.loot["request"].taken:
				out.append(["part:request", "FOR %s: %s" % [VeilNights.called(r["by"]).to_upper(), String(_words(1)).to_upper()], (h.loot["request"] as Node3D).global_position])
	out.append_array(_board_leads())
	if late():
		for i in _late_nodes.size():
			var it = _late_nodes[i]
			if is_instance_valid(it) and not it.taken:
				out.append(["part:late_%d" % i, "WORTH A LOOK", (it as Node3D).global_position])
	return out


# ------------------------------------------------------------------ the thing itself: up into the hands, turned over, and to whoever asked, there and then if they came along
const HELD := preload("res://game/interaction/inspect_case.gd")
static var hands := true                  ## (tests) false = straight into the bag
var held: Node = null
var _looked: Interactable = null


## Asked by the pickup before it is taken: true = it is being looked at, and comes back here when the player keeps it.
func look_over(it: Interactable, by: Node) -> bool:
	if held != null:
		return true
	if _looked == it:
		_looked = null
		return false
	var p = world.player
	if not hands or by != p or not p.controls_enabled or world.in_talk() or ex.hunted() or (world.peril and world.peril.busy()):
		return false
	var mis := it.target.find_children("*", "MeshInstance3D", true, false) if it.target else []
	if mis.is_empty():
		return false
	var mi: MeshInstance3D = mis[0]
	var c := HELD.new()
	c.name = "InspectCase"
	c.tilt = 1.15
	c.most = 2.0
	c.take_word = "Keep it"
	held = c
	add_child(c)
	it.set_focus(false)
	it.target.visible = false
	c.finished.connect(func(took: bool):
		held = null
		if not is_instance_valid(it):
			return
		it.target.visible = true
		if took:
			_looked = it
			it.interact(p))
	c.open(p, mi.mesh, mi.global_transform, String(Game.item_info(it.item_id).get("name", it.item_id)), true)
	return true


## It is in the bag: what the player thinks of it, and if whoever asked is right there they have it now. The run goes on.
func found(id: String, by: Node) -> void:
	var r := request()
	if by != world.player or r.is_empty() or String(r["item"]) != id:
		return
	if String(Game.world_state.get("map_dest", "")) == "part:request":
		Game.world_state.erase("map_dest")
	var who := String(r["by"])
	if r["for"] != "":
		Dialogue.say("want_found_kit", false, true)
		return
	if companion() == who and _near(12.0) and not ex.hunted():
		var a = world.animators.get(who)
		if a != null:
			a.face_towards(world.player.global_position)
		Dialogue.say("want_given_" + who.to_lower(), false, true)
		_hand_over()
		_said.clear()                               # (it has been said)
		ex._hint(String(WANTS[who][5]))
		return
	Dialogue.say("want_found_" + who.to_lower(), false, true)


func _hand_over() -> void:
	var r := request()
	if r.is_empty() or not Game.has_item(String(r["item"])):
		return
	var by := String(r["by"])
	Game.remove_item(String(r["item"]))
	_said.append("%s:  \"%s\"\n%s" % [VeilNights.called(by), _words(3), _words(5)])
	world.survivors.award("request:%d" % int(r["day"]), {by: 8}, 3)
	world.survivors.remember(by, "brought_it")
	if r["for"] != "":
		world.survivors.set_health(String(r["for"]), "recovering")
		world.survivors.award("request_for:%d" % int(r["day"]), {String(r["for"]): 6})
	else:
		_good(by)
	st()["req"] = {}
	if String(Game.world_state.get("map_dest", "")) == "part:request":
		Game.world_state.erase("map_dest")


## What somebody asked for once is there for good: {item: true}.
static func gear(id: String) -> bool:
	return bool((Game.world_state.get("trips_gear", {}) as Dictionary).get(id, false))


## What it is good for, from now on (gear() is asked by nights.gd::holds and _radio).
func _good(by: String) -> void:
	var g: Dictionary = Game.world_state.get("trips_gear", {})
	g[String(WANTS[by][0])] = true
	Game.world_state["trips_gear"] = g
	var stock := Game.shelter_stock()
	match by:
		"Ruth":
			for n in world.survivors.NAMES:
				if n in world.shelter_roster() and world.survivors.health(n) in ["injured", "serious"]:
					world.survivors.set_health(n, "recovering")
			stock["medical"] = int(stock.get("medical", 0)) + 2
		"Survivor":
			stock["water"] = int(stock.get("water", 0)) + 4
		"Marcus":
			world.sidearm.st()["reserve"] = world.sidearm.reserve() + 12
	Game.world_state["shelter_stock"] = stock


## Sarah on the roof with the other radio: she sees what comes, and says from where. Not when she came along (survivors.gd: then she hears it), and nothing from under a roof.
var _told := {}


func _radio() -> void:
	if not gear("want_radio") or companion() == "Sarah" or not "Sarah" in world.shelter_roster() or world.in_talk() or (world.fear and is_finite(world.fear.ceiling_over(world.player.global_position))):
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	for c in ex.creatures:
		var n := c.get("node") as Node3D
		if n == null or not is_instance_valid(n) or not n.is_inside_tree() or _told.has(n.get_instance_id()):
			continue
		var d: float = world.player.global_position.distance_to(n.global_position)
		if d < 45.0 and not (d < 22.0 and cam != null and cam.is_position_in_frustum(n.global_position + Vector3(0, 0.8, 0))):
			_told[n.get_instance_id()] = true
			report["radio"] = int(report.get("radio", 0)) + 1
			ex._hint("Sarah, on the radio: \"Something's coming, %s.\"" % world.survivors._dir_word(n.global_position))
			return


## The night has come (nights.gd): what was promised and is not there. Returns a line for the morning, or "".
func night() -> String:
	var r := request()
	if r.is_empty():
		return ""
	var by := String(r["by"])
	var t := "%s:  \"%s\"" % [VeilNights.called(by), _words(4)]
	world.survivors.award("forgot:%d" % int(r["day"]), {by: -4})
	world.survivors.remember(by, "forgot_it")
	_forget_it()
	return t


# ------------------------------------------------------------------ out again, late
func late_available() -> bool:
	return on and VeilNights.on and world.nights.running() and ex.can_scavenge() and ex.story_first() == "" and int(ex.st().get("scavenged_day", -1)) == ex._today() and int(st()["late_day"]) != ex._today()


func begin_late() -> void:
	st()["late"] = true
	st()["late_day"] = ex._today()
	st()["late_at"] = []
	ex.st()["elapsed"] = LATE_AT
	ex.st()["level"] = 2
	ex._reset_director(LATE_AT)
	_lay_out()
	ex._hint("It's getting dark, and they're out already. What nobody else would go out for is marked on the map.")


## What lies about on a late run: five places of the day's caches that stand empty.
func _lay_out() -> void:
	for e in (st()["left"] as Array).duplicate():
		if int(e["day"]) != ex._today():
			st()["left"].erase(e)
		elif not ex.its.has(e["key"]):
			_lay(e)
	if not request().is_empty():
		_hide_it()
	if not late() or not _late_nodes.is_empty():
		return
	if (st().get("late_at", []) as Array).is_empty():
		st()["late_at"] = _late_places()
	for i in mini((st()["late_at"] as Array).size(), LATE_FINDS.size()):
		var key := "exp/late_%d_%d" % [ex._today(), i]
		ex._cache({"pos": st()["late_at"][i]}, key, LATE_FINDS[i], "", "", 1.0)
		if ex.its.has(key):
			_late_nodes.append(ex.its[key])


## The day's empty cache places first, then right beside one that is full.
func _late_places() -> Array:
	var full: Array = []
	for n in ex._cache_nodes:
		if is_instance_valid(n) and n.is_inside_tree() and (n as Node3D).is_visible_in_tree():
			full.append((n as Node3D).global_position)
	var empty: Array = []
	var beside: Array = []
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.35
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	for c in ex.cfg.get("caches", []):
		var p := Vector3(c["pos"][0], c["pos"][1], c["pos"][2])
		var d: float = p.distance_to(ex.shelter_spot())
		if c.get("home", false) or c["item"] == "fuel_can" or d < 25.0 or d > 95.0:
			continue
		if not full.any(func(f): return Vector2(f.x - p.x, f.z - p.z).length() < 1.5):
			empty.append([p.x, p.y, p.z])
			continue
		for k in 8:
			var o := p + Vector3(1.3, 0, 0).rotated(Vector3.UP, k * TAU / 8.0)
			q.transform.origin = o + Vector3(0, 0.5, 0)
			if space.intersect_shape(q, 1).is_empty() and world.point_outdoors(o):
				beside.append([o.x, o.y, o.z])
				break
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("late%d" % ex._today())
	var out: Array = []
	for l: Array in [empty, beside]:
		while not l.is_empty() and out.size() < LATE_FINDS.size():
			out.append(l.pop_at(rng.randi() % l.size()))
	return out


# ------------------------------------------------------------------ inside again (expedition.secure, before anything is counted). Returns what came out of the trunk: {item: number}
func home() -> Dictionary:
	var out := {}
	_said = []
	_gun_back()
	if not on:
		return out
	if not trunk().is_empty():
		if ex.car_away():
			_said.append("Still in the trunk of the car, %s:  %s" % [ex.car_place(), listed(trunk())])
		else:
			var stock := Game.shelter_stock()
			for id in trunk():
				var r := Game.shelter_resource(String(id))
				stock[r] = int(stock.get(r, 0)) + 1
				out[id] = int(out.get(id, 0)) + 1
				report["unloaded"] += 1
			Game.world_state["shelter_stock"] = stock
			_said.append("Out of the trunk, into the stores:  %s" % listed(trunk()))
			trunk().clear()
	_hand_over()
	if bool(st()["late"]):
		st()["late"] = false
		var n := String(world.survivors.st()["companion"])
		if n != "" and world.nights:
			world.nights.st()["tired"] = n
		for it in _late_nodes:
			if is_instance_valid(it) and not it.taken:
				it.get_parent().queue_free()
		_late_nodes.clear()
	ambush.clear()
	return out


func summary() -> String:
	return "\n".join(_said)


# ------------------------------------------------------------------ who came along
func companion() -> String:
	return String(world.survivors.st()["companion"]) if world.survivors else ""


## How much the player's clicks do in a fight: somebody strong is there to pull.
func pull() -> float:
	if running() and _near(HELP_R) and not (world.peril and world.peril.busy()):
		return 1.5 if companion() == "Marcus" else 1.15
	return 1.0


func _near(r: float) -> bool:
	var f = world.survivors.follow
	return f != null and is_instance_valid(f) and f.npc.global_position.distance_to(world.player.global_position) < r


func lent() -> bool:
	return bool((Game.world_state.get("sidearm", {}) as Dictionary).get("lent", false))


## Before the door: Marcus asks for the gun. With it he shoots and the player does not.
func ask_gun(n: String, choice: Node) -> void:
	var sa = world.sidearm
	if not on or n != "Marcus" or sa == null or not sa.has_gun() or sa.ammo() <= 0:
		return
	var i: int = await choice.ask("MARCUS\n\"Let me take the gun. You search, I'll keep them off you.\"\n%d rounds. He shoots when something comes at you; you can't." % sa.ammo(), ["Give Him the Gun", "Keep It Yourself"], world.player)
	if i == 0:
		sa.set_drawn(false)
		sa.st()["lent"] = true


func _gun_back() -> void:
	if lent():
		world.sidearm.st()["lent"] = false
	if _gun != null and is_instance_valid(_gun):
		_gun.lower()
		_gun.queue_free()
	_gun = null
	_aim = null
	_stopped = false


## The nearest one that is after the player and that he can see.
func _target(from: Vector3) -> Node3D:
	var best: Node3D = null
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for c in ex.creatures:
		var ai = c.get("ai")
		var n = c.get("node")
		if ai == null or not is_instance_valid(ai) or not is_instance_valid(n) or String(ai.state) != "CHASE" or ai.get("flee") == true or String(c.get("role", "")) == "leaving":
			continue
		var at: Vector3 = n.global_position + Vector3(0, 0.6, 0)
		if from.distance_to(at) > 15.0 or (best != null and from.distance_to(best.global_position) < from.distance_to(at)):
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, at, 1, [world.player.get_rid(), n.get_rid()]))
		if hit.is_empty():
			best = n
	return best


func _marcus(delta: float) -> void:
	_shot_t -= delta
	if not lent():
		return
	if companion() != "Marcus":
		_gun_back()
		return
	var f = world.survivors.follow
	if f == null or not is_instance_valid(f) or world.in_car or world.player_held():
		return
	if world.peril and world.peril.busy():
		if _gun != null and is_instance_valid(_gun) and _stopped:
			_stopped = false
			_gun.lower()
		return
	var sg := world.get_node_or_null("Struggle")
	if sg != null and sg.active:                      # (not with the player in the way: he pulls)
		return
	if _gun == null or not is_instance_valid(_gun):
		_gun = VeilNpcGun.of(world, "Marcus")
		if _gun == null:
			return
	var body: Node3D = f.npc
	if _aim == null or not is_instance_valid(_aim) or Engine.get_process_frames() % 12 == 0:
		_aim = _target(body.global_position + Vector3(0, 1.4, 0))
	if _aim == null or world.sidearm.ammo() <= 0:
		_aim_t = 0.0
		if _stopped:
			_stopped = false
			_gun.lower()
			f.start()
		return
	if not _stopped:
		_stopped = true
		f.stop()
		var at := _aim
		_gun.aim(func() -> Vector3: return _aim.global_position + Vector3(0, 0.6, 0) if _aim != null and is_instance_valid(_aim) else (at.global_position if is_instance_valid(at) else Vector3.INF))
	_aim_t += delta
	if _aim_t > 0.75 and _shot_t <= 0.0:
		var sa = world.sidearm
		if sa.mag() <= 0:                              # a magazine takes him a moment
			var k := mini(sa.reserve(), sa.MAG_SIZE)
			sa.st()["mag"] = k
			sa.st()["reserve"] = sa.reserve() - k
			_shot_t = 2.2
			return
		_shot_t = 1.5
		sa.st()["mag"] = sa.mag() - 1
		_gun.shoot()
		sa._hit(_aim)
		sa._gunshot_noise()
		report["shots"] += 1
		if sa.ammo() <= 0:
			ex._hint("Marcus: \"That was the last one.\"")


## In a house with Ruth: she knows where people keep their medicine. Once a run (twice on a late one).
func _ruth_tick() -> void:
	if companion() != "Ruth" or _ruth.size() >= (2 if late() else 1) or not _near(9.0):
		return
	var p: Vector3 = world.player.global_position
	for h in ex.houses.values():
		if not h is Node or not is_instance_valid(h) or not h.ok or _ruth.has(h) or h.house.global_position.distance_to(p) > 20.0 or not h._inside(h.house.to_local(p)):
			continue
		_ruth[h] = true
		var it: Interactable = h.add_find("ruth", "painkillers", "exp/ruth_%s_%d_%d" % [h.house.name, ex._today(), int(late())])
		if it != null:
			ex._hint("Ruth: \"People always forget what's at the back of the cabinet. Look there.\"")
			world.survivors._mark("sv_ruth", it.global_position, 45.0, it)
		return
