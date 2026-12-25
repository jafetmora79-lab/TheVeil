extends Node
class_name VeilCarQuest
## THE VEIL - the car repair as a scavenging quest (a child of the expedition controller).
##
## Four parts, each a real place in town with its own short, hands-on interaction (game/data/expedition.json
## "vehicle_parts", "site"):
##   gas_can  - a red gas canister beside a pump at the gas station: [E] Pick Up Gas Canister (a reach down for it)
##   battery  - the delivery van behind the supermarket, hood up: Inspect Engine -> Disconnect Negative Cable ->
##              Disconnect Positive Cable -> Pull Out Battery (a click effort meter)
##   fuse     - the damaged sedan on the west road: Inspect Vehicle -> Open Driver Door -> Open Fuse Panel ->
##              Inspect Fuse -> Pull Fuse
##   relay    - a pickup out past the lot, its hood up, a Shellcrawler guarding it. A car alarm nearby draws it off
##              to investigate (it really walks there, lingers, comes back); or the player goes straight in and
##              may be grabbed (the shared struggle: BREAK FREE). The Crab is never killed, removed in view or
##              teleported in view; nothing forces the encounter.
## Every step is saved in Game.world_state["car_quest"] (and the parts' "exp/part_<id>" keys of older saves count as
## taken). Fitting the parts and starting the engine happen at the player's own car (expedition.gd: the checklist).

const PARTS := "res://game/props/car_parts/"
const GAS_CAN := preload("res://game/props/car_parts/GasCanister.tscn")
const BATTERY := preload("res://game/props/car_parts/CarBattery.tscn")
const FUSE_PANEL := preload("res://game/props/car_parts/FusePanel.tscn")
const RELAY := preload("res://game/props/car_parts/CAR_StarterRelay.glb")         # (Blender: a plastic relay with a printed label and brass blades; was a black cube)
const RELAY_BOX_MODEL := preload("res://game/props/car_parts/CAR_RelayBox.glb")

const CARDS := {
	"fuel_can": ["GAS CANISTER ACQUIRED", "Contains enough fuel to get the car running."],
	"car_battery": ["CAR BATTERY ACQUIRED", "Heavy, but it should still work."],
	"car_fuse": ["REPLACEMENT FUSE ACQUIRED", "One less thing keeping that car off the road."],
	"starter_relay": ["STARTER RELAY ACQUIRED", "Small. The car won't turn over without it."],
}

const ALARM_SECONDS := 16.0
const ALARM_USES := 3
const ALARM_COOLDOWN := 22.0
const CRAB_LEASH := 30.0
const CRAB_SPAWN_MIN := 30.0          ## never closer than this when it first appears, and never in view

var ex: Node                          ## VeilExpedition
var world: Node
var placed := false
var ready_sites := false
var sites := {}                       ## part id -> {"cfg", "root", ...}
var steps := {}                       ## "<site>/<step>" -> Interactable
var anchors := {}                     ## part item -> the anchor Interactable (map leads, diamonds; taken = acquired)
var crab_ai: Node = null
var busy := false
var _alarm_t := 0.0
var _alarm_cool := 0.0
var _alarm_player: AudioStreamPlayer3D
var _alarm_light: OmniLight3D
var _scrape_t := 6.0
var _save_t := 0.0
var _streams := {}


func setup(e: Node) -> void:
	ex = e
	world = e.world
	name = "CarQuest"
	_streams["click"] = Sfx._make(0.1, func(t: float, i: int) -> float: return (Sfx._lp_noise(i, 4) * 0.5 + sin(TAU * 760.0 * t) * 0.45 + sin(TAU * 1130.0 * t) * 0.2) * exp(-t * 48.0))
	# a car battery coming out: two dull metal clamp releases, a slow wet-rubber heave out of the tray with a faint slosh, then the weight landing and settling (low, nothing like the pallet drag or the pickup)
	_streams["battery_pull"] = Sfx._make(1.7, func(t: float, i: int) -> float:
		var s := 0.0
		for ct in [0.0, 0.13]:
			var d: float = t - ct
			if d > 0.0:
				s += (sin(TAU * 410.0 * d) + sin(TAU * 655.0 * d) * 0.6) * exp(-d * 42.0) * 0.3
		var lift_env := smoothstep(0.2, 0.55, t) * (1.0 - smoothstep(0.95, 1.2, t))
		s += Sfx._lp_noise(i, 18) * 0.28 * lift_env * (0.6 + 0.4 * sin(t * 21.0))
		s += sin(TAU * (96.0 + 55.0 * t) * t) * 0.16 * lift_env
		var slosh := Sfx._lp_noise(i / 3, 10) * 0.12 * smoothstep(0.6, 0.9, t) * (1.0 - smoothstep(1.2, 1.6, t)) * (0.5 + 0.5 * sin(t * 9.0))
		s += slosh
		var d2: float = t - 1.1
		if d2 > 0.0:
			s += (sin(TAU * 58.0 * d2) * 0.75 + Sfx._lp_noise(i, 6) * 0.3) * exp(-d2 * 9.0)
		return s * 0.5)
	_streams["creak"] = Sfx._make(0.9, func(t: float, i: int) -> float: return sin(TAU * (160.0 + 70.0 * sin(t * 6.0)) * t) * 0.22 * (0.55 + 0.45 * sin(t * 95.0)) * minf(t * 8.0, 1.0) * exp(-t * 2.2) + Sfx._noise(i) * 0.03)
	_streams["crank"] = Sfx._make(1.6, func(t: float, i: int) -> float: return (Sfx._noise(i) * 0.25 + sin(TAU * 52.0 * t) * 0.5) * (0.55 + 0.45 * sin(TAU * 7.5 * t)) * minf(t * 10.0, 1.0) * minf((1.6 - t) * 6.0, 1.0))
	_streams["catch"] = Sfx._make(2.4, func(t: float, i: int) -> float: return (sin(TAU * 38.0 * t) * 0.55 + sin(TAU * 76.0 * t) * 0.25 + Sfx._noise(i) * 0.12) * minf(t * 3.0, 1.0) * (1.0 - 0.5 * clampf((t - 0.8) / 1.6, 0.0, 1.0)) * (1.0 + 0.3 * exp(-t * 4.0)))
	_streams["alarm"] = Sfx._make(0.5, func(t: float, _i: int) -> float: return sin(TAU * (880.0 if t < 0.25 else 660.0) * t) * 0.35, true)
	_streams["thud"] = Sfx._make(0.3, func(t: float, i: int) -> float: return (Sfx._noise(i) * 0.4 + sin(TAU * 70.0 * t) * 0.7) * exp(-t * 16.0))
	_restore_fitted.call_deferred()


func _restore_fitted() -> void:
	for i in 3:
		await Game.clock.frame
	fitted_props()                                     # a load: the parts already fitted are back in the car


## The quest state (saved with the game).
func q() -> Dictionary:
	if not Game.world_state.has("car_quest"):
		Game.world_state["car_quest"] = {}
	return Game.world_state["car_quest"]


func part_state(item: String) -> Dictionary:
	var d: Dictionary = q().get(item, {})
	q()[item] = d
	return d


## This part is in the player's hands (or already in the car): the site has nothing more to give.
func acquired(item: String) -> bool:
	if bool(part_state(item).get("taken", false)) or ex.installed(item) or Game.has_item(item):
		return true
	var old: Dictionary = Game.world_state.get("exp/part_" + item, {})
	return bool(old.get("taken", false))                 # (a save from before the quest: the part was picked up)


func _cfg(site: String) -> Dictionary:
	for c in ex.cfg.get("vehicle_parts", []):
		if String(c.get("site", "")) == site:
			return c
	return {}


# ------------------------------------------------------------------ placing the sites
## Once the town is the group's (Chapter 5 on, the supermarket still standing): the wrecks, the canister, the alarm car.
func place() -> void:
	if placed:
		return
	placed = true
	var props := {}
	for c in ex.cfg.get("vehicle_parts", []):
		if c.has("prop"):
			props[String(c["site"])] = _prop(c)
	# their colliders are in the physics space from the next frames on: the parts are seated on them after that
	await Game.clock.tick
	await Game.clock.tick
	for c in ex.cfg.get("vehicle_parts", []):
		var pr: Node3D = props.get(String(c.get("site", "")))
		match String(c.get("site", "")):
			"gas_can":
				_place_gas_can(c)
			"battery":
				if pr:
					_place_battery(c, pr)
			"fuse":
				if pr:
					_place_fuse(c, pr)
			"relay":
				if pr:
					_place_relay(c, pr)
	ready_sites = true
	ex._part_markers()


func _prop(c: Dictionary, key := "prop") -> Node3D:
	var pr: Dictionary = c.get(key, {})
	var ps := load(String(pr.get("scene", ""))) as PackedScene if pr.has("scene") else null
	if ps == null:
		return null
	var o := ps.instantiate() as Node3D
	o.name = "EXP_Wreck_" + String(c["id"]) + ("" if key == "prop" else "_" + key)
	world.add_child(o)
	var p: Array = pr["pos"]
	o.global_transform = Transform3D(Basis(Vector3.UP, float(pr.get("yaw", 0.0))), Vector3(p[0], p[1], p[2]))
	_ground(o)
	return o


## Straight down onto the ground (layer 1) under it, ignoring its own colliders.
func _ground(n: Node3D, at := Vector3.INF) -> void:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var from: Vector3 = n.global_position if not at.is_finite() else at
	var exl: Array[RID] = [ex._player().get_rid()]
	for co in n.find_children("*", "CollisionObject3D", true, false):
		exl.append((co as CollisionObject3D).get_rid())
	if n is CollisionObject3D:
		exl.append((n as CollisionObject3D).get_rid())
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.2, from - Vector3.UP * 3.0, 1, exl))
	if hit:
		n.global_position.y = (hit["position"] as Vector3).y + 0.002


## A use point: a Node3D under `parent` at local `pos` with an [E] box of `size` (custom, prompt per step).
func _step(key: String, parent: Node3D, pos: Vector3, size: Vector3, prompt: String, cb: Callable) -> Interactable:
	var s := Node3D.new()
	s.name = "CQ_" + key.replace("/", "_")
	parent.add_child(s)
	s.position = pos
	var it := Interactable.attach(s, {"kind": "custom", "label": key, "prompt_text": prompt})
	var cs := it.get_child(0) as CollisionShape3D
	(cs.shape as BoxShape3D).size = size
	cs.position = Vector3.ZERO
	it.used.connect(func(_b: Node) -> void:
		if not trip_ok():
			_not_now()
			return
		cb.call())
	steps[key] = it
	return it


## Car parts are a supply-run job: on a story errand (or anywhere outside a scavenging trip) the protagonist
## leaves them for later.
func trip_ok() -> bool:
	return ex != null and ex.active()


func _not_now() -> void:
	_say("I'll come back for this once I'm done with what I'm doing.", 3.0)


## The anchor of a part's site: where its diamond and map lead point; `taken` once the part is in hand.
func _anchor(item: String, parent: Node3D, pos: Vector3) -> Interactable:
	var s := Node3D.new()
	s.name = "CQ_Anchor_" + item
	parent.add_child(s)
	s.position = pos
	var it := Interactable.attach(s, {"kind": "custom", "label": item, "prompt_text": ""})
	it.set_deferred("collision_layer", 0)
	it.taken = acquired(item)
	anchors[item] = it
	ex.its["exp/part_" + item] = it
	return it


func _on(key: String, on: bool) -> void:
	var it: Interactable = steps.get(key)
	if it == null:
		return
	it.collision_layer = 8 if on and not busy else 0
	it.monitorable = on


# ---- the gas canister
func _place_gas_can(c: Dictionary) -> void:
	_pump_kit()
	var can := GAS_CAN.instantiate() as Node3D
	can.name = "CQ_GasCanister"
	world.add_child(can)
	var p: Array = c["pos"]
	can.global_transform = Transform3D(Basis(Vector3.UP, float(c.get("yaw", 0.0))), Vector3(p[0], p[1], p[2]))
	_ground(can)
	sites["fuel_can"] = {"root": can, "cap": (can.get_node("Cap") as Node3D).transform}
	if bool(part_state("fuel_can").get("cap", false)):
		_gas_cap_off(can, true)
	_anchor("fuel_can", can, Vector3(0, 0.2, 0))
	var it := _step("gas/take", can, Vector3(0, 0.2, 0), Vector3(0.6, 0.55, 0.5), "[E] Fill the Gas Canister", _take_gas)
	if acquired("fuel_can"):
		can.visible = false
	_on("gas/take", _can_to_fill())
	_step("gas/car", can, can.to_local(PUMP + Vector3(0.3, -0.1, 0.0)), Vector3(0.7, 1.3, 0.8), "[E] Fill the Tank", _fill_car)
	_on("gas/car", false)
	it.set_meta("veil_car_part", "fuel_can")


## There is a can by the pump, and it is empty. The cap off, the nozzle in, and then it is a matter of nerve: the pump is loud. Let the noise fill up and a Skitter has you
## (game/encounters/moments.gd: on_you), every time; pump in short goes and nothing comes at all.
## Petrol, as often as it is needed (the owner, 2026-12-25). Once the car runs there is always an empty can by the pump again when the last one has been used; and with the car
## standing within the hose's reach its tank is filled right up from the pump. The price is the same every time: the pump is loud.
func _can_to_fill() -> bool:
	return not acquired("fuel_can") or (Game.has_flag("vehicle_repaired") and not Game.has_item("fuel_can"))


const HOSE := 4.6                                                        ## metres from the pump to the filler


func _car_at_pump() -> bool:
	var car = world.sedan
	return Game.has_flag("vehicle_repaired") and car != null and car.visible and not world.in_car and car.survival and car.fuel < 0.97 \
		and (car.global_transform * CAP as Vector3).distance_to(PUMP) < HOSE


func _pump_tick() -> void:
	if busy or not sites.has("fuel_can"):
		return
	_on("gas/car", _car_at_pump())
	var can: Node3D = sites["fuel_can"]["root"]
	if acquired("fuel_can") and _can_to_fill() and not can.visible:
		if ex._player().global_position.distance_to(can.global_position) > 7.0 and world.on_screen(can.global_position + Vector3(0, 0.2, 0)):
			return                                                          # (not before their eyes)
		can.visible = true
		var st := part_state("fuel_can")
		st["filled"] = 0.0
		st["cap"] = false
	_on("gas/take", can.visible and _can_to_fill())


## The nozzle into the car's own filler: the tank, up to the top, out of the pump. As loud as with the can.
func _fill_car() -> void:
	if busy or not _car_at_pump():
		return
	busy = true
	_on("gas/car", false)
	var car = world.sedan
	var cap: Vector3 = car.global_transform * CAP
	var out: Vector3 = -car.global_basis.x
	var aft: Vector3 = car.global_basis.z
	var flap := _fuel_door(car)
	var lid := car.get_node("CQ_FuelDoor/Cap") as Node3D
	var heard := [false]
	var h := VeilHandTask.open(world, HOLSTER + Vector3(1.5, 0.12, -0.35), HOLSTER + Vector3(0.12, -0.12, 0.0))
	await h.ready_()
	var ok: bool = await h.click({"at": func() -> Vector3: return _nozzle.global_transform * Vector3(0.11, 0.24, 0), "title": "TAKE THE NOZZLE", "verb": "CLICK ON IT"})
	var up := (out + Vector3(0, 0.55, 0)).normalized()                        # its spout points in at the car, and down
	var hose := ((PUMP - cap) * Vector3(1, 0, 1)).slide(up).normalized()
	var into := Transform3D(Basis(hose, up, hose.cross(up)), cap + up * 0.02)
	if ok:
		VeilCarSounds.play("metal", HOLSTER, -2.0, 1.3)
		var tn := create_tween().set_trans(Tween.TRANS_SINE)
		tn.tween_method(_move_nozzle.bind(_nozzle.global_transform, Transform3D(into.basis, cap + out * 0.4 + Vector3(0, 0.25, 0))), 0.0, 1.0, 0.9)
		create_tween().tween_property(flap, "rotation:y", deg_to_rad(105.0), 0.35)
		await h.view(cap + out * 0.95 + Vector3(0, 0.62, 0) - aft * 0.5, cap + out * 0.1, 0.9)
		if tn.is_running():
			await tn.finished
		ok = await h.click({"at": lid.global_position, "title": "THE FILLER CAP"})
	if ok:
		lid.visible = false
		VeilCarSounds.play("ratchet", cap, -4.0)
		var t2 := create_tween().set_trans(Tween.TRANS_SINE)
		var from := _nozzle.global_transform
		t2.tween_method(func(k: float): _nozzle.global_transform = from.interpolate_with(into, k), 0.0, 1.0, 0.5)
		await get_tree().create_timer(0.55, false).timeout
		VeilCarSounds.play("click", cap, 2.0, 0.6)
		var o := {"from": float(car.fuel), "secs": 15.0, "at": cap + Vector3(0, 0.15, 0), "pump": PUMP, "title": "FILL THE TANK - QUIETLY",
			"pose": func(f: float):
				_nozzle.global_transform = into.translated(Vector3(0, 0.002, 0) * sin(Time.get_ticks_msec() * 0.06) * f)
				car.fuel = maxf(car.fuel, float(h._job.get("share", 0.0))),
			"warn": func(): _say("Too loud. Let it rest.", 2.0),
			"loud": func():
				heard[0] = true
				h.quit = true}
		ok = await h.fill(o)
		car.fuel = clampf(maxf(car.fuel, float(o["from"])), 0.0, 1.0)             # (left early: what is in is in)
		lid.visible = true
		VeilCarSounds.play("ratchet", cap, -4.0)
		if ok:
			_say("Full. All the way to the top.", 2.6)
	create_tween().tween_property(flap, "rotation:y", 0.0, 0.3)
	if not _nozzle.global_transform.is_equal_approx(_nozzle_home):
		var tb := create_tween().set_trans(Tween.TRANS_SINE)
		tb.tween_method(_move_nozzle.bind(_nozzle.global_transform, _nozzle_home), 0.0, 1.0, 0.8)
	await h.close()
	if heard[0] and float(ex._player().health) > 0.0:
		var m := VeilMoments.of(world)
		m.hold(true)
		await m.on_you()
		m.hold(false)
		_say("It heard the pump. Quietly, now.", 2.6)
	busy = false
	_save()


func _take_gas() -> void:
	if busy or not _can_to_fill():
		return
	busy = true
	_on("gas/take", false)
	var st := part_state("fuel_can")
	var can: Node3D = sites["fuel_can"]["root"]
	var x := can.global_transform
	var out := Vector3(1, 0, 0)                                          # (the pump is to the west of it)
	var cap := can.get_node("Cap") as Node3D
	var h := VeilHandTask.open(world, x.origin + out * 0.72 + Vector3(0, 1.1, 0.3), x.origin + Vector3(0, 0.36, 0))
	await h.ready_()
	if not bool(st.get("told", false)):
		st["told"] = true
		_say("Empty. Of course it is. The pump might still give something.", 3.2)
	var ok := true
	var heard := [false]
	if not bool(st.get("cap", false)):
		ok = await h.click({"at": cap.global_position, "title": "TAKE THE CAP OFF"})
		if ok:
			st["cap"] = true
			VeilCarSounds.play("ratchet", cap.global_position, -4.0)
			_gas_cap_off(can, false)
			await get_tree().create_timer(0.45, false).timeout
	# the nozzle: off its hook, over to the can, into the neck
	var in_neck := _in_the_neck(can)
	if ok and not _nozzle_in:
		await h.view(HOLSTER + Vector3(1.5, 0.12, -0.35), HOLSTER + Vector3(0.12, -0.12, 0.0))
		ok = await h.click({"at": func() -> Vector3: return _nozzle.global_transform * Vector3(0.11, 0.24, 0), "title": "TAKE THE NOZZLE", "verb": "CLICK ON IT"})
		if ok:
			VeilCarSounds.play("metal", HOLSTER, -2.0, 1.3)
			var up := x.origin + Vector3(0.02, 0.82, -0.12)
			var tn := create_tween().set_trans(Tween.TRANS_SINE)
			tn.tween_method(_move_nozzle.bind(_nozzle.global_transform, Transform3D(in_neck.basis, up)), 0.0, 1.0, 0.7)
			await h.view(x.origin + out * 0.95 + Vector3(0, 1.3, 0.5), x.origin + Vector3(-0.05, 0.5, 0), 0.7)
			if tn.is_running():
				await tn.finished
			ok = await h.place({"part": _nozzle, "held": in_neck.basis, "spots": [x * NECK], "right": 0, "title": "INTO THE NECK OF THE CAN", "at_spot": func(_i): return in_neck})
			if ok:
				_nozzle_in = true
				_nozzle.global_transform = in_neck
				VeilCarSounds.play("click", x * NECK, 2.0, 0.6)
			else:
				_nozzle.global_transform = _nozzle_home
	if ok:
		await h.view(x.origin + out * 1.0 + Vector3(0, 1.35, 0.55), x.origin + Vector3(-0.2, 0.45, 0))
		var o := {"from": float(st.get("filled", 0.0)), "secs": 9.0, "at": x * NECK + Vector3(0, 0.2, 0), "pump": PUMP, "title": "FILL IT - QUIETLY",
			"pose": func(f: float): _nozzle.global_transform = in_neck.translated(Vector3(0, 0.002, 0) * sin(Time.get_ticks_msec() * 0.06) * f),
			"warn": func(): _say("Too loud. Let it rest.", 2.0),
			"loud": func():                                                    # something heard that
				st["loud"] = int(st.get("loud", 0)) + 1
				heard[0] = true
				h.quit = true}
		ok = await h.fill(o)
		st["filled"] = float(o["from"])
		if ok:                                                             # full: the nozzle goes back, the cap goes on
			VeilCarSounds.play("click", x * NECK, 0.0, 0.8)
			_nozzle_in = false
			var tb := create_tween().set_trans(Tween.TRANS_SINE)
			tb.tween_method(_move_nozzle.bind(in_neck, _nozzle_home), 0.0, 1.0, 0.8)
			ok = await h.click({"at": cap.global_position + Vector3(0, 0.03, 0), "title": "PUT THE CAP BACK ON"})
			if tb.is_running():
				await tb.finished
			_gas_cap_on(can)                                               # (stopped here: full is full, it goes on all the same)
			ok = true
			await get_tree().create_timer(0.45, false).timeout
	await h.close()
	if ok:
		can.visible = false
		_acquire("fuel_can")
	elif heard[0] and float(ex._player().health) > 0.0:
		var m := VeilMoments.of(world)
		m.hold(true)
		await m.on_you()
		m.hold(false)
		_say("It heard the pump. Quietly, now." if float(st["filled"]) < 0.95 else "Nearly full. Quietly.", 2.6)
	busy = false
	_on("gas/take", not Game.has_item("fuel_can") and _can_to_fill())
	_save()


const PUMP := Vector3(145.4, 1.2, -15.55)
const NECK := Vector3(0.135, 0.38, 0.0)                                   ## of the can (its own)


const HOLSTER := Vector3(145.282, 1.14, -15.2)                          ## on the pump's side towards the can
const BOX := "res://game/prototypes/breaker/"
var _nozzle: Node3D
var _nozzle_home: Transform3D
var _nozzle_in := false                                                 ## it is in the can's neck
var _hose: MeshInstance3D
var _hose_from: Vector3
var _hose_was := Vector3.INF


## The pump's holster, nozzle and hose (game/tools/blender/make_breaker.py), in place of the lumps on the pump's narrow side.
func _pump_kit() -> void:
	var gs := world.find_child("COM_GasStation_Furnishing_Mesh", true, false) as MeshInstance3D
	if gs != null and world is Node3D:
		load("res://game/world/market_fixes.gd")._cut(gs, world, [[144.6, 145.45, 0.42, 1.6, -15.95, -15.305]])
	var root := Node3D.new()
	root.name = "CQ_PumpKit"
	world.add_child(root)
	var hol := (load(BOX + "pump_holster.glb") as PackedScene).instantiate() as Node3D
	root.add_child(hol)
	hol.global_transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), HOLSTER)
	_hose_from = (hol.find_child("HoseFrom", true, false) as Node3D).global_position
	_nozzle = (load(BOX + "gas_nozzle.glb") as PackedScene).instantiate() as Node3D
	root.add_child(_nozzle)
	_nozzle_home = Transform3D(Basis(), (hol.find_child("Hang", true, false) as Node3D).global_position)
	_nozzle.global_transform = _nozzle_home
	_hose = MeshInstance3D.new()
	_hose.top_level = true
	root.add_child(_hose)
	_hose.global_transform = Transform3D()
	_hose_tick()


## Where the nozzle is with its spout in the can.
func _in_the_neck(can: Node3D) -> Transform3D:
	var b := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.18)            # (its hose towards the pump)
	return Transform3D(b, can.global_transform * NECK + b.y * -0.07)


func _move_nozzle(k: float, a: Transform3D, b: Transform3D) -> void:
	var t := a.interpolate_with(b, k)
	t.origin += Vector3(0.25, 0.12, 0) * sin(k * PI)
	_nozzle.global_transform = t


## The hose hangs from the pump to wherever the nozzle is.
func _hose_tick() -> void:
	if _nozzle == null or _nozzle.global_position.is_equal_approx(_hose_was):
		return
	_hose_was = _nozzle.global_position
	var e := (_nozzle.find_child("HoseEnd", true, false) as Node3D).global_position
	var dir := (_nozzle.global_basis.x * Vector3(1, 0.3, 1)).normalized()
	var a := _hose_from
	var low := minf(a.y, e.y) - clampf(0.75 - a.distance_to(e) * 0.3, 0.12, 0.5)
	var m := _tube([a, a + Vector3(0.1, -0.16, 0), Vector3(lerpf(a.x, e.x, 0.5) + 0.06, maxf(low, 0.36), lerpf(a.z, e.z, 0.5) - 0.05), e + dir * 0.13 + Vector3(0, -0.07, 0), e], 0.014, Color(0.05, 0.05, 0.055))
	_hose.mesh = m.mesh
	_hose.material_override = m.material_override
	m.free()


func _gas_cap_off(can: Node3D, instant: bool) -> void:
	var cap := can.get_node("Cap") as Node3D
	var spout := can.get_node_or_null("Spout") as Node3D
	if spout:
		spout.visible = false                                              # (it is turned round inside the neck with the cap)
	var to := Transform3D(Basis(), Vector3(-0.17, 0.02, 0.2))
	if instant:
		cap.transform = to
	else:
		cap.create_tween().set_trans(Tween.TRANS_SINE).tween_property(cap, "transform", to, 0.3)


func _gas_cap_on(can: Node3D) -> void:
	var cap := can.get_node("Cap") as Node3D
	cap.create_tween().set_trans(Tween.TRANS_SINE).tween_property(cap, "transform", sites["fuel_can"]["cap"], 0.3)
	(can.get_node("Spout") as Node3D).visible = true
	VeilCarSounds.play("ratchet", cap.global_position, -4.0)


static func _flat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


## A hose or a cable through `pts` (in the parent's space).
static func _tube(pts: Array, r: float, c: Color) -> MeshInstance3D:
	var curve := Curve3D.new()
	for i in pts.size():
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) / 6.0
		curve.add_point(pts[i], -t, t)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var rings: Array = []
	for i in n + 1:
		var p := curve.sample_baked(curve.get_baked_length() * i / n)
		var q := curve.sample_baked(minf(curve.get_baked_length() * (i + 0.5) / n, curve.get_baked_length()))
		var d := (q - p).normalized() if q.distance_to(p) > 0.0005 else (p - (rings[-1][6] as Vector3)).normalized()
		var s := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var u := s.cross(d)
		var ring: Array = []
		for k in 6:
			ring.append(p + (s * cos(TAU * k / 6.0) + u * sin(TAU * k / 6.0)) * r)
		ring.append(p)
		rings.append(ring)
	for i in n:
		for k in 6:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % 6]
			var e: Vector3 = rings[i + 1][k]
			var f: Vector3 = rings[i + 1][(k + 1) % 6]
			for v in [a, b, e, b, f, e]:
				st.add_vertex(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := _flat(c)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	return m


# ---- the battery (delivery van)
func _place_battery(c: Dictionary, van: Node3D) -> void:
	var hood := van.find_child("Hood", true, false) as Node3D
	if hood:
		hood.rotation.x = deg_to_rad(74.0)               # right up on its stay (it hung over the battery)
	VeilCarInsides.fit(van, "Bay_Van")
	var bat := BATTERY.instantiate() as Node3D
	VeilCarInsides.dress_battery(bat)
	bat.name = "CQ_Battery"
	van.add_child(bat)
	bat.position = VeilCarInsides.VAN_BATTERY
	bat.rotation.y = PI * 0.5                        # its terminals face the front of the van
	sites["car_battery"] = {"root": van, "battery": bat, "base": bat.transform}
	var b := bat.position
	_anchor("car_battery", van, b + Vector3(0, 0.25, 0))
	var box := Vector3(1.0, 0.9, 0.9)
	_step("battery/inspect", van, b + Vector3(0, 0.45, -0.15), box, "[E] Inspect Engine", _battery_inspect)
	_step("battery/neg", bat, Vector3(-0.095, 0.3, 0.05), Vector3(0.32, 0.4, 0.34), "[E] Disconnect Negative Cable", _battery_cable.bind("neg"))
	_step("battery/pos", bat, Vector3(0.095, 0.3, 0.05), Vector3(0.32, 0.4, 0.34), "[E] Disconnect Positive Cable", _battery_cable.bind("pos"))
	_step("battery/pull", van, b + Vector3(0, 0.45, -0.15), box, "[E] Pull Out Battery", _battery_pull)
	for side in ["Neg", "Pos"]:
		_nut(bat, side)
	var st := part_state("car_battery")
	for side in ["neg", "pos"]:
		if bool(st.get(side, false)):
			_unclamp(bat, side, true)
	if acquired("car_battery"):
		bat.visible = false
	_battery_steps()


func _battery_steps() -> void:
	var st := part_state("car_battery")
	var done := acquired("car_battery")
	var ins := bool(st.get("inspected", false))
	_on("battery/inspect", not done and not ins)
	_on("battery/neg", not done and ins and not bool(st.get("neg", false)))
	_on("battery/pos", not done and ins and bool(st.get("neg", false)) and not bool(st.get("pos", false)))
	_on("battery/pull", not done and ins and bool(st.get("neg", false)) and bool(st.get("pos", false)))


func _battery_inspect() -> void:
	if busy:
		return
	part_state("car_battery")["inspected"] = true
	_battery_work(true)


func _battery_cable(side: String) -> void:
	var st := part_state("car_battery")
	if busy or not bool(st.get("inspected", false)) or (side == "pos" and not bool(st.get("neg", false))):
		return
	_battery_work()


func _battery_pull() -> void:
	var st := part_state("car_battery")
	if busy or acquired("car_battery") or not (bool(st.get("neg", false)) and bool(st.get("pos", false))):
		return
	_battery_work()


## All of it with the head in the engine bay, one thing after the other, going on from where it was left: the nut of the black clamp, the nut of the red one, and then the weight of the thing itself.
func _battery_work(first := false) -> void:
	busy = true
	_battery_steps()
	var st := part_state("car_battery")
	var van: Node3D = sites["car_battery"]["root"]
	var bat: Node3D = sites["car_battery"]["battery"]
	var base: Transform3D = sites["car_battery"]["base"]
	var vx := van.global_transform
	var b: Vector3 = base.origin
	var h := VeilHandTask.open(world, vx * (b + Vector3(0.0, 0.72, -0.5)), vx * (b + Vector3(0, 0.16, 0)))
	await h.ready_()
	if first:
		_say("The battery still looks usable. The cables first. Black, then red.", 3.2)
	var ok := true
	for side in ["neg", "pos"]:
		if ok and not bool(st.get(side, false)):
			var sfx := "Neg" if side == "neg" else "Pos"
			var term: Vector3 = (bat.get_node("Terminal" + sfx) as Node3D).global_position
			await h.view(term + vx.basis * Vector3(0.0, 0.34, -0.2), term)
			ok = await h.unscrew({"part": bat.get_node("Clamp" + sfx + "/Nut"), "turns": 2.5, "rise": 0.016, "title": "LOOSEN THE %s CLAMP" % ("BLACK" if side == "neg" else "RED")})
			if ok:
				_snd("click", term, -2.0)
				_unclamp(bat, side, false)
				st[side] = true
				await get_tree().create_timer(0.4, false).timeout
	if ok:
		await h.view(vx * (b + Vector3(0.0, 0.85, -0.62)), vx * (b + Vector3(0, 0.22, 0)))
		var rocked := [false]
		var pose := func(k: float):                                       # up out of its tray, over the lip of the bay
			var lift := smoothstep(0.0, 1.0, k)
			bat.position = b + Vector3(sin(k * 31.0) * 0.004, 0.44 * lift, -0.2 * k * k)
			bat.rotation = Vector3(deg_to_rad(-14.0) * k, base.basis.get_euler().y, deg_to_rad(3.0) * sin(k * 23.0))
			if k > 0.45 and not rocked[0]:                                  # it was not the battery that moved
				rocked[0] = true
				_van_rocks(van)
		ok = await h.slide({"point": func(k: float) -> Vector3: return vx * (b + Vector3(0, 0.21 + 0.44 * k, -0.2 * k * k)), "pose": pose, "speed": 0.7, "back": 0.45, "jams": [0.24, 0.62],
			"title": "HEAVE THE BATTERY OUT", "verb": "GRAB AND LIFT", "sound": "metal"})
		if ok:
			_snd("battery_pull", bat.global_position, -2.0)
			bat.visible = false
		else:
			bat.transform = base
			_snd("thud", bat.global_position, -8.0)                         # it drops back into its tray
	await h.close()
	if ok:
		_acquire("car_battery")
		await _under_the_van(van)
	busy = false
	_battery_steps()
	_save()


## The nut on a clamp, with the two wings one turns it by.
func _nut(bat: Node3D, side: String) -> void:
	var c := bat.get_node("Clamp" + side) as Node3D
	var n := Node3D.new()
	n.name = "Nut"
	c.add_child(n)
	n.position = Vector3(0, 0.022, 0)
	var brass := _flat(Color(0.62, 0.52, 0.28), 0.5)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.009
	hub.bottom_radius = 0.01
	hub.height = 0.016
	hub.radial_segments = 6
	hub.material = brass
	var wing := BoxMesh.new()
	wing.size = Vector3(0.05, 0.012, 0.006)
	wing.material = brass
	for m in [[hub, Vector3.ZERO], [wing, Vector3(0, 0.004, 0)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.position = m[1]
		n.add_child(mi)


func _van_rocks(van: Node3D) -> void:
	var r := van.rotation
	Sfx.hush(5.0)
	_snd("creak", van.global_position + Vector3(0, 0.6, 0), 2.0)
	var tw := van.create_tween().set_trans(Tween.TRANS_SINE)
	for a in [0.014, -0.01, 0.006, 0.0]:
		tw.tween_property(van, "rotation", r + Vector3(0, 0, a), 0.16)


static var auto_grab := false                                              ## tests: it is kicked off by itself
var grabs := 0


## With the thing in both arms: the van shakes again, though nobody touches it. Nothing under it. Then the road beside them: it lifts, it breaks, and what was under the van is under them. All of it is seen
## coming: the hole it comes out of, the whole length of it over them, the blow; it has their leg and pulls, and is kicked off; and it goes back down its hole and leaves the road broken.
## (It was a thin arm out of the dark under the bumper: nobody could tell where it came from. The owner's note of 2026-12-25.)
func _under_the_van(van: Node3D) -> void:
	if bool(q().get("van_grab", false)) or float(ex._player().health) <= 0.0:
		return
	q()["van_grab"] = true
	grabs += 1
	var m := VeilMoments.of(world)
	var p: Node3D = ex._player()
	m.hold(true)
	var gate := van.global_transform * Vector3(0.3, 0.3, -2.1)
	var at := _hole_beside(van)
	Sfx.hush(6.0)
	await get_tree().create_timer(0.6, false).timeout
	_van_rocks(van)
	Sfx.play("veil_rumble", gate, 2.0, 0.8)
	await m.look(gate, 0.6, 0.7)                                            # the dark under the bumper. Nothing
	if not at.is_finite():                                                  # (no room for it: only the scare of it)
		m.hold(false)
		_say("...Something is moving under here. Go. Go!", 2.6)
		return
	var from := van.global_position
	for k in [0.35, 0.7]:                                                   # it goes along under the road, from the van to where it wants to be
		var g: Vector3 = _ground_at(from.lerp(at, k))
		var fm := VeilTentacleMound.make(world, g, 900 + int(k * 100.0), 0.0)
		fm.scale = Vector3.ONE * 0.6
		var ft := fm.create_tween()
		ft.tween_method(fm.grow, 0.0, 0.5, 0.18)
		ft.tween_interval(0.4)
		ft.tween_method(fm.grow, 0.5, 0.0, 0.8)
		ft.tween_callback(fm.queue_free)
		Sfx.play("veil_rumble", g, 0.0, 1.5)
		world._shake(p.camera, 0.25, 0.02)
		await m.look(g + Vector3(0, 0.3, 0), 0.25)
	var t := VeilStreetTentacle.make(world, at, p.global_position - at, "CQ_VanTentacle", 0.72)
	t.rise(0.75, 0.4)
	await m.look(at + Vector3(0, 0.5, 0), 0.4, 0.35)                        # the road lifts, in plain view
	VeilSceneGaze.mark(world, "van_road", at + Vector3(0, 0.5, 0))
	Sfx.jumpscare("hound")
	await m.look(func() -> Vector3: return t.tip().lerp(at + Vector3(0, 1.0, 0), 0.35), 0.3, 0.75)      # and there it stands
	VeilSceneGaze.mark(world, "van_tentacle", at + Vector3(0, 1.8, 0))
	while t.state in ["warn", "rise"]:
		await Game.clock.frame
	Sfx.bank_at("te_strike", at + Vector3.UP * 2.0, 6.0, 8.0)
	var legs := func() -> Vector3: return p.global_position + Vector3(0, 0.3, 0)
	t.lash(legs.call(), 11.0)
	await get_tree().create_timer(0.24, false).timeout
	Sfx.bank_at("te_wet", p.global_position + Vector3.UP * 0.5, 6.0, 6.0)
	world._shake(p.camera, 0.7, 0.07)
	m.lean(Vector3(0, -0.95, 0), 0.2)                                        # off the feet
	var res := {"over": auto_grab, "won": auto_grab}
	var sg = world.get_node_or_null("Struggle")
	if sg != null and not auto_grab:
		(func():
			res["won"] = await sg.rescue("IT HAS YOUR LEG!  KICK IT OFF!", "LEFT CLICK, AGAIN AND AGAIN", 6.0, "hs_hold", 0.085)
			res["over"] = true).call()
	var s := 0.0
	var heave := 0.7
	m.look(func() -> Vector3: return legs.call().lerp(at + Vector3(0, 1.1, 0), 0.55), 0.3, 0.2)
	while (not res["over"] or s < 1.0) and s < 8.0:
		var dt := get_process_delta_time()
		s += dt
		heave -= dt
		t.want = legs.call() + Vector3(sin(s * 15.0) * 0.1, 0.05 + absf(sin(s * 9.0)) * 0.1, 0)
		if heave <= 0.0:                                                     # it pulls
			heave = randf_range(0.7, 1.1)
			world._shake(p.camera, 0.3, 0.035)
			Sfx.bank_at("te_ground", p.global_position, 0.0, 5.0)
		await Game.clock.frame
	if not res["won"]:
		p.hurt_in_scene(14.0, at)
	Sfx.bank_at("te_retreat", at + Vector3.UP, 4.0, 8.0)
	t.ease_up(9.0)
	m.look(at + Vector3(0, 1.4, 0), 0.35, 0.2)
	await m.lean(Vector3.ZERO, 0.6)
	await t.sink(0.9)
	m.hold(false)
	if is_instance_valid(t):
		t.mound.name = "CQ_VanHole"
		t.queue_free()
	_say("It came up through the ROAD. ...Go. Move.", 2.8)


func _ground_at(p: Vector3) -> Vector3:
	var h: Dictionary = (world.get_world_3d() as World3D).direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 2.0, 0), 1, [ex._player().get_rid()]))
	return h["position"] if h else p


## A free piece of open ground near the player, away from the van, that they can see: where it comes up.
func _hole_beside(van: Node3D) -> Vector3:
	var p: Node3D = ex._player()
	var space: PhysicsDirectSpaceState3D = (world.get_world_3d() as World3D).direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.75
	cap.height = 3.0
	var away: Vector3 = ((p.global_position - van.global_position) * Vector3(1, 0, 1)).normalized()
	for r in [3.4, 3.0, 3.9, 2.7]:
		for deg in [50.0, -50.0, 75.0, -75.0, 25.0, -25.0, 0.0, 100.0, -100.0]:
			var g := _ground_at(p.global_position + away.rotated(Vector3.UP, deg_to_rad(deg)) * r)
			if absf(g.y - p.global_position.y) > 0.3:
				continue
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = cap
			sq.collision_mask = 1 | 2 | 4
			sq.exclude = [p.get_rid()]
			sq.transform = Transform3D(Basis(), g + Vector3(0, 1.75, 0))
			if space.intersect_shape(sq, 1).is_empty() and VeilSceneGaze.sees(world, g + Vector3(0, 0.5, 0)) and VeilSceneGaze.sees(world, g + Vector3(0, 2.2, 0)):
				return g
	return Vector3.INF


## The clamp lifts off its post and is laid back along its cable (out of the way).
func _unclamp(bat: Node3D, side: String, instant: bool) -> void:
	var sfx := "Neg" if side == "neg" else "Pos"
	for n in ["Clamp" + sfx, "Cable" + sfx]:
		var m := bat.get_node_or_null(n) as Node3D
		if m == null:
			continue
		var to := m.position + Vector3(0.03 * (-1.0 if side == "neg" else 1.0), 0.07, 0.11)
		var rot := Vector3(deg_to_rad(-35.0), 0.0, 0.0)
		if instant:
			m.position = to
			m.rotation = rot
		else:
			var tw := m.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			tw.tween_property(m, "position", to, 0.35)
			tw.tween_property(m, "rotation", rot, 0.35)


# ---- the fuse (damaged sedan)
func _place_fuse(c: Dictionary, car: Node3D) -> void:
	var door := car.find_child("Door_FL", true, false) as Node3D
	var panel := FUSE_PANEL.instantiate() as Node3D
	panel.name = "CQ_FusePanel"
	car.add_child(panel)
	VeilCarInsides.fit(car, "UnderDash")
	VeilCarInsides.fit(car, "Bay_Sedan")               # (its hood stands half open)
	panel.transform = VeilCarInsides.DASH_FUSES        # under the steering wheel, in the knee panel
	var st := part_state("car_fuse")
	sites["car_fuse"] = {"root": car, "door": door, "door_base": door.transform.basis if door else Basis(), "panel": panel}
	if door:
		door.transform.basis = Basis()                  # shut (the model has it ajar)
		sites["car_fuse"]["door_base"] = Basis()
		if bool(st.get("door", false)):
			door.transform.basis = Basis(Vector3.UP, deg_to_rad(-68.0))
	var cover := panel.get_node("Cover") as Node3D
	if bool(st.get("panel", false)):
		cover.rotation.y = deg_to_rad(-100.0)
	var good := panel.get_node("Fuse_Good") as Node3D
	if acquired("car_fuse"):
		good.visible = false
	_anchor("car_fuse", car, panel.position)
	var outside := Vector3(-1.05, 0.95, -0.35)          # beside the driver's door, in reach from outside
	_step("fuse/inspect", car, outside, Vector3(0.6, 1.2, 1.6), "[E] Inspect Vehicle", _fuse_inspect)
	_step("fuse/door", car, outside, Vector3(0.6, 1.2, 1.6), "[E] Open Driver Door", _fuse_door)
	_step("fuse/panel", car, Vector3(-1.05, 0.8, -0.55), Vector3(0.7, 0.7, 0.7), "[E] Open Fuse Panel", _fuse_panel)
	_step("fuse/look", car, Vector3(-1.05, 0.8, -0.55), Vector3(0.7, 0.7, 0.7), "[E] Inspect Fuse", _fuse_look)
	_step("fuse/pull", car, Vector3(-1.05, 0.8, -0.55), Vector3(0.7, 0.7, 0.7), "[E] Pull Fuse", _fuse_pull)
	_fuse_steps()


func _fuse_steps() -> void:
	var st := part_state("car_fuse")
	var done := acquired("car_fuse")
	var a := bool(st.get("inspected", false))
	var b := bool(st.get("door", false))
	var c := bool(st.get("panel", false))
	var d := bool(st.get("looked", false))
	_on("fuse/inspect", not done and not a)
	_on("fuse/door", not done and a and not b)
	_on("fuse/panel", not done and b and not c)
	_on("fuse/look", not done and c and not d)
	_on("fuse/pull", not done and d)


## The door is opened first, and then one looks in; it stays open (it used to vanish for the look and come back: the owner's note of 2026-12-25).
func _fuse_inspect() -> void:
	if busy:
		return
	busy = true
	_fuse_steps()
	var car: Node3D = sites["car_fuse"]["root"]
	part_state("car_fuse")["inspected"] = true
	await _swing_wreck_door(car)
	await _peek(car.global_transform * Vector3(-0.55, 0.62, -0.42), 0.55, 1.0)
	_say("Dash is intact. If the fuse box is, there's a fuse in there I can use.", 3.2)
	await _peek_back()
	busy = false
	_fuse_steps()
	_save()


func _fuse_door() -> void:                                              # (a save from before: looked at, the door still shut)
	if busy:
		return
	busy = true
	_fuse_steps()
	await _swing_wreck_door(sites["car_fuse"]["root"])
	ex._player().set("controls_enabled", true)
	ex._player().set("look_enabled", true)
	busy = false
	_fuse_steps()
	_save()


## Out of its way, a hand on it, and it swings.
func _swing_wreck_door(car: Node3D) -> void:
	var door: Node3D = sites["car_fuse"]["door"]
	var cx := car.global_transform
	await _walk_player(cx * Vector3(-1.5, 0.0, 0.5), cx * Vector3(-0.7, 0.8, -0.4))
	if door and not bool(part_state("car_fuse").get("door", false)):
		_snd("click", door.global_position, -4.0)
		await get_tree().create_timer(0.15, false).timeout
		_snd("creak", door.global_position, 0.0)
		var tw := door.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(door, "transform:basis", Basis(Vector3.UP, deg_to_rad(-68.0)), 0.9)
		await get_tree().create_timer(1.0, false).timeout
	part_state("car_fuse")["door"] = true


func _fuse_panel() -> void:
	_fuse_work()


func _fuse_look() -> void:
	_fuse_work()


func _fuse_pull() -> void:
	_fuse_work()


const DASH_EYE := Vector3(-0.79, 0.62, 0.03)                                ## the head in at the open door, down beside the seat (the car's space)
const FUSES := ["Fuse_0", "Fuse_1", "Fuse_Good", "Fuse_3", "Fuse_4", "Fuse_5"]
var horn := 0.0                                                            ## seconds it has been going


## Under the dashboard: the cover off, six fuses, five of them burnt black; the good one has rusted into its slot. And as it comes out the old loom shorts, and the horn starts.
func _fuse_work() -> void:
	if busy or acquired("car_fuse"):
		return
	busy = true
	_fuse_steps()
	var st := part_state("car_fuse")
	var car: Node3D = sites["car_fuse"]["root"]
	var panel: Node3D = sites["car_fuse"]["panel"]
	var px := panel.global_transform
	var cx := car.global_transform
	_burnt(panel)
	var h := VeilHandTask.open(world, cx * DASH_EYE, px.origin)
	await h.ready_()
	var ok := true
	if not bool(st.get("panel", false)):
		var cover := panel.get_node("Cover") as Node3D
		ok = await h.slide({"point": func(k: float) -> Vector3: return px * Vector3(0.09 - 0.17 * k, 0.0, 0.05 + 0.1 * sin(k * PI)), "speed": 2.2, "title": "OPEN THE FUSE BOX", "verb": "GRAB AND SWING", "sound": "click",
			"pose": func(k: float): cover.rotation.y = deg_to_rad(-100.0) * k})
		if ok:
			st["panel"] = true
		else:
			cover.rotation.y = 0.0
	if ok and not bool(st.get("looked", false)):
		await h.view(cx * DASH_EYE.lerp(VeilCarInsides.DASH_FUSES.origin, 0.38), px.origin)
		_say("Most of these are burnt out. One of them has to be whole.", 3.0)
		var pts: Array = []
		for n in FUSES:
			pts.append((panel.get_node(n) as Node3D).global_position)
		ok = await h.pick({"points": pts, "right": FUSES.find("Fuse_Good"), "title": "FIND THE ONE THAT IS NOT BURNT", "wrong": func(i: int): _wrong_fuse(panel, String(FUSES[i]))})
		if ok:
			st["looked"] = true
			_snd("click", px.origin, -4.0)
	var good := panel.get_node("Fuse_Good") as Node3D
	if ok:
		var base: Transform3D = good.transform
		await h.view(px * (base.origin + Vector3(-0.06, 0.07, 0.21)), px * base.origin)
		ok = await h.slide({"point": func(k: float) -> Vector3: return px * (base.origin + Vector3(0, 0, 0.01 + 0.075 * k)), "speed": 1.3, "back": 0.5, "jams": [0.2, 0.5], "title": "WORK IT LOOSE", "sound": "click",
			"pose": func(k: float): good.transform = Transform3D(base.basis * Basis(Vector3.BACK, sin(k * 60.0) * 0.12), base.origin + Vector3(0, 0, 0.075 * k))})
		if ok:
			Sfx.play("pickup", good.global_position, -4.0, 1.5)
			good.visible = false
			_acquire("car_fuse")
			ok = await _horn(h, car, panel)
		else:
			good.transform = base
	await h.close()
	busy = false
	_fuse_steps()
	_save()


## Black glass in the five that are gone.
func _burnt(panel: Node3D) -> void:
	for n in FUSES:
		if n != "Fuse_Good" and panel.get_node(n).get_node_or_null("Burn") == null:
			var mi := MeshInstance3D.new()
			mi.name = "Burn"
			var bm := BoxMesh.new()
			bm.size = Vector3(0.011, 0.02, 0.004)
			bm.material = _flat(Color(0.02, 0.018, 0.016), 1.0)
			mi.mesh = bm
			panel.get_node(n).add_child(mi)
			mi.position = Vector3(0, 0, 0.0125)


func _wrong_fuse(panel: Node3D, n: String) -> void:
	var f := panel.get_node(n) as Node3D
	if f.has_meta("out"):
		return
	f.set_meta("out", true)
	VeilCarSounds.play("tick", f.global_position, 0.0)
	_say("Burnt through.", 1.4)
	var z := f.position.z
	var tw := f.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(f, "position:z", z + 0.03, 0.15)
	tw.tween_property(f, "position:z", z, 0.25)
	tw.tween_callback(func(): f.remove_meta("out"))


## The horn: every second of it brings something nearer. There is a red wire hanging out of the box.
func _horn(h: VeilHandTask, car: Node3D, panel: Node3D) -> bool:
	var px := panel.global_transform
	var at := car.global_transform * Vector3(0, 0.7, -2.0)
	horn = 0.0
	Sfx.hush(1.0)
	await get_tree().create_timer(0.55, false).timeout
	var hp := VeilCarSounds.loop(car, "horn", 8.0)
	hp.position = Vector3(0, 0.7, -2.0)
	hp.unit_size = 24.0
	VeilCarSounds.play("glass", px.origin, -10.0, 1.6)
	h.jolt(0.03)
	var lamps: Array = []
	for x in [-0.6, 0.6]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.25)
		l.omni_range = 7.0
		l.light_energy = 2.2
		car.add_child(l)
		l.position = Vector3(x, 0.7, -2.4)
		lamps.append(l)
	_say("No, no, no! The wire - pull the wire!", 2.6)
	var from := Vector3(-0.03, -0.055, 0.03)
	var wire: Array = [null]
	var pose := func(k: float):
		if is_instance_valid(wire[0]):
			wire[0].queue_free()
		var tip := from + Vector3(0.0, -0.05 - 0.05 * k, 0.05 + 0.12 * k)
		wire[0] = _tube([from, from + Vector3(0, -0.03, 0.03), tip], 0.0035, Color(0.7, 0.06, 0.04))
		panel.add_child(wire[0])
	pose.call(0.0)
	var clock := [0.0, true]
	(func():
		while clock[1] and is_instance_valid(car):
			clock[0] += get_process_delta_time()
			for l in lamps:
				if is_instance_valid(l):
					l.visible = fmod(clock[0], 0.44) < 0.24
			await Game.clock.frame).call()
	await h.view(px * Vector3(-0.1, 0.09, 0.34), px * Vector3(-0.02, -0.07, 0.03), 0.25)
	var ok: bool = await h.slide({"point": func(k: float) -> Vector3: return px * (from + Vector3(0.0, -0.05 - 0.05 * k, 0.05 + 0.12 * k)), "pose": pose, "speed": 1.6, "back": 0.8, "jams": [0.3, 0.55, 0.85],
		"title": "TEAR THE WIRE OUT!", "verb": "GRAB AND PULL"})
	horn = clock[0]
	if ok:
		if is_instance_valid(wire[0]):
			wire[0].queue_free()
		VeilCarSounds.play("glass", px.origin, -12.0, 2.0)
	else:                                                                  # left to itself it goes on until the battery is flat
		await h.close()
		var t := 0.0
		while t < 7.0:
			t += await _frame()
			hp.pitch_scale = 1.0 - 0.045 * t
		horn += 7.0
	clock[1] = false
	hp.queue_free()
	for l in lamps:
		l.queue_free()
	if horn > 4.5:
		ex._spawn_hunter("skitter")
		await get_tree().create_timer(0.6, false).timeout
		Sfx.bank_at("sk_stalk", at + Vector3(-14, 0, 6), 6.0, 12.0)
		_say("That was heard. Move.", 2.4)
	else:
		_say("...Quiet. Maybe nothing heard that.", 2.4)
	return ok


func _frame() -> float:
	await Game.clock.frame
	return get_process_delta_time()


# ---- the starter relay (pickup truck, guarded) and the alarm car
func _place_relay(c: Dictionary, truck: Node3D) -> void:
	var hood := truck.find_child("Hood", true, false) as Node3D
	if hood:
		hood.rotation.x = deg_to_rad(52.0)              # up: someone was working on it
	VeilCarInsides.fit(truck, "Bay_Pickup")
	var bx := _relay_box(truck, "CQ_RelayBox", VeilCarInsides.PICKUP_RELAY, true)          # on its bracket on the inner fender
	(bx["root"] as Node3D).rotation.x = PI * 0.5                      # the open face up
	var relay: Node3D = bx["relay"]
	sites["starter_relay"] = {"root": truck, "relay": relay, "box": bx}
	_anchor("starter_relay", truck, (bx["root"] as Node3D).position)
	_step("relay/take", truck, (bx["root"] as Node3D).position + Vector3(0, 0.3, -0.45), Vector3(1.0, 0.9, 0.9), "[E] Take Starter Relay", _take_relay)
	if acquired("starter_relay"):
		relay.visible = false
	_on("relay/take", not acquired("starter_relay"))
	var alarm := _prop(c, "alarm")
	if alarm:
		sites["starter_relay"]["alarm"] = alarm
		_step("relay/alarm", alarm, Vector3(-1.05, 0.95, -0.3), Vector3(0.6, 1.2, 1.8), "[E] Set Off Car Alarm", set_off_alarm)
		_alarm_prompt()
		_alarm_light = OmniLight3D.new()
		_alarm_light.light_color = Color(1.0, 0.62, 0.2)
		_alarm_light.omni_range = 5.0
		_alarm_light.light_energy = 0.0
		alarm.add_child(_alarm_light)
		_alarm_light.position = Vector3(0, 0.9, -2.3)


func _take_relay() -> void:
	if busy or acquired("starter_relay"):
		return
	busy = true
	_on("relay/take", false)
	var truck: Node3D = sites["starter_relay"]["root"]
	var relay: Node3D = sites["starter_relay"]["relay"]
	var bx: Dictionary = sites["starter_relay"]["box"]
	var at := relay.global_position
	var front: Vector3 = -truck.global_basis.z.normalized()
	var h := VeilHandTask.open(world, at + Vector3(0, 0.55, 0) + front * 0.42, at)
	await h.ready_()
	await _relay_lid(bx, true)
	var x0 := relay.global_transform
	var ok: bool = await h.slide({"point": func(k: float) -> Vector3: return at + Vector3(0, 0.03 + 0.2 * k, 0) + front * 0.05 * k, "speed": 1.0, "back": 0.4, "jams": [0.15, 0.4], "title": "PULL THE RELAY OUT", "sound": "click",
		"pose": func(k: float): relay.global_transform = Transform3D(x0.basis, at + Vector3(sin(k * 50.0) * 0.004, 0.2 * k, 0) + front * 0.05 * k)})
	if ok:
		_snd("click", relay.global_position, -4.0)
		relay.visible = false
		_acquire("starter_relay")
	else:
		relay.global_transform = x0
	await _relay_lid(bx, false)
	await h.close()
	busy = false
	_on("relay/take", not ok)


func _alarm_prompt() -> void:
	var used := int(q().get("alarm_uses", 0))
	var it: Interactable = steps.get("relay/alarm")
	if it == null:
		return
	it.prompt_text = "[E] Set Off Car Alarm" if used < ALARM_USES else ""
	_on("relay/alarm", used < ALARM_USES and _alarm_t <= 0.0 and _alarm_cool <= 0.0)


## The beige sedan's alarm: a loud, long whoop. The guard (and anything else hunting nearby) goes to look.
func set_off_alarm() -> void:
	var alarm: Node3D = sites.get("starter_relay", {}).get("alarm")
	if alarm == null or _alarm_t > 0.0 or _alarm_cool > 0.0 or int(q().get("alarm_uses", 0)) >= ALARM_USES:
		return
	q()["alarm_uses"] = int(q().get("alarm_uses", 0)) + 1
	_alarm_t = ALARM_SECONDS
	_alarm_cool = ALARM_COOLDOWN
	_snd("thud", alarm.global_position + Vector3(0, 0.8, 0), -4.0)
	_alarm_player = AudioStreamPlayer3D.new()
	_alarm_player.stream = _streams["alarm"]
	_alarm_player.unit_size = 30.0
	_alarm_player.volume_db = 2.0
	alarm.add_child(_alarm_player)
	_alarm_player.position = Vector3(0, 1.1, 0)
	_alarm_player.play()
	_alarm_prompt()
	var noise := alarm.global_position
	if crab_ai and is_instance_valid(crab_ai):
		crab_ai.investigate(noise + (crab_ai.body.global_position - noise).normalized() * 2.8, 9.0)
	for cr in ex.creatures:
		var ai = cr.get("ai")
		if ai and is_instance_valid(ai) and ai.has_method("investigate") and (ai.body as Node3D).global_position.distance_to(noise) < 45.0:
			ai.investigate(noise, 6.0, 20.0)
	if int(q()["alarm_uses"]) == 1:
		_say("That'll get its attention.", 2.4)
	_save()


# ------------------------------------------------------------------ the guard
## The Shellcrawler that lives round the pickup: it appears (out of view, a fair way off) once the town is open and
## the relay is still there, patrols the truck, and stays. Never killed; never moved while anyone can see it.
func _crab_tick() -> void:
	var c := _cfg("relay")
	if c.is_empty() or not sites.has("starter_relay") or Game.has_flag("vehicle_repaired"):
		return
	var home := _crab_home()
	if crab_ai == null or not is_instance_valid(crab_ai):
		crab_ai = null
		if acquired("starter_relay") and not q().has("crab_pos"):
			return                                       # (taken before it ever came: it does not turn up now)
		if ex.shelter() != "supermarket" or ex.emergency():
			return
		var at := home
		if q().has("crab_pos"):
			var sp: Array = q()["crab_pos"]
			at = Vector3(sp[0], sp[1], sp[2])
		if not _unseen_spot(at):
			if not _unseen_spot(home):
				return
			at = home
		crab_ai = ex.make_hunter("crab", at, _crab_patrol(home), CRAB_LEASH)
		if crab_ai:
			crab_ai.home = home
			crab_ai.state = "PATROL"
			crab_ai.set("awareness", 0.0)
			crab_ai.body.name = "CQ_GuardCrab"
			crab_ai.set_meta("struggle_force", true)    # a grab here is always the struggle (when one can happen)
			q()["crab_pos"] = [at.x, at.y, at.z]
		return
	var b: Node3D = crab_ai.body
	q()["crab_pos"] = [b.global_position.x, b.global_position.y, b.global_position.z]
	# scraping in the fog: the player hears it before seeing it
	_scrape_t -= 0.25
	var d := b.global_position.distance_to(ex._player().global_position)
	if _scrape_t <= 0.0 and d < 55.0 and d > 9.0:
		_scrape_t = randf_range(5.0, 9.0)
		Sfx.bank_at("cr_creak" if randf() < 0.6 else "cr_walk_loop", b.global_position + Vector3(0, 0.4, 0), -4.0, 9.0)


func _crab_home() -> Vector3:
	var c := _cfg("relay")
	var h: Array = c.get("crab_home", [0, 0, 0])
	var v := Vector3(h[0], h[1], h[2])
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(v + Vector3.UP * 3.0, v - Vector3.UP * 3.0, 1))
	if hit:
		v.y = (hit["position"] as Vector3).y
	return v


func _crab_patrol(home: Vector3) -> Array:
	var c := _cfg("relay")
	var out: Array = [home]
	for p in c.get("crab_patrol", []):
		out.append(Vector3(p[0], home.y, p[2]))
	return out


## Far enough from the player and not in the camera's view (fog or not).
func _unseen_spot(at: Vector3) -> bool:
	var p: Vector3 = ex._player().global_position
	if at.distance_to(p) < CRAB_SPAWN_MIN:
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	return not cam.is_position_in_frustum(at + Vector3(0, 0.8, 0)) or at.distance_to(p) > 70.0


# ------------------------------------------------------------------ per tick
var _tick := 0.0


func _process(delta: float) -> void:
	_hose_tick()
	if _alarm_t > 0.0:
		_alarm_t -= delta
		if _alarm_light:
			_alarm_light.light_energy = 1.6 if fmod(_alarm_t, 0.5) < 0.25 else 0.0
		if _alarm_t <= 0.0:
			if _alarm_player and is_instance_valid(_alarm_player):
				_alarm_player.queue_free()
			if _alarm_light:
				_alarm_light.light_energy = 0.0
			_alarm_prompt()
	if _alarm_cool > 0.0:
		_alarm_cool -= delta
		if _alarm_cool <= 0.0:
			_alarm_prompt()
	_tick -= delta
	if _tick > 0.0 or not ready_sites:
		return
	_tick = 0.25
	_crab_tick()
	_pump_tick()


# ------------------------------------------------------------------ shared bits
## A part in hand: the inventory, its card, the site marked as done, the game saved.
func _acquire(item: String) -> void:
	part_state(item)["taken"] = true
	if not Game.has_item(item):
		Game.add_item(item)
	var a: Interactable = anchors.get(item)
	if a:
		a.taken = true
	_snd_ui("pickup")
	var card: Array = CARDS.get(item, [String(Game.item_info(item).get("name", item)).to_upper() + " ACQUIRED", ""])
	world.hud.location_caption("%s\n%s" % [card[0], card[1]], 2.8)
	ex._part_markers()
	_save()


func _save() -> void:
	if world.has_method("save_if_alive"):
		world.save_if_alive()
	elif world.has_method("save"):
		world.save()


func _say(t: String, secs: float) -> void:
	world.hud.show_subtitle(t)
	get_tree().create_timer(secs, false).timeout.connect(func() -> void:
		if is_instance_valid(world) and world.hud.sub.text == t:
			world.hud.show_subtitle(""))


func _snd(id: String, at: Vector3, db := 0.0) -> void:
	var s: AudioStream = _streams.get(id)
	if s == null or get_tree().current_scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = 5.0
	get_tree().current_scene.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _snd_ui(id: String) -> void:
	Sfx.play(id, ex._player().global_position + Vector3(0, 1.0, 0), -2.0)


var _cam_base := Transform3D()
var _cam_from := Transform3D()
var _cam_lock := false


## First person: the view leans towards a point (reaching, peering in), the player held still meanwhile.
func _peek(at: Vector3, closer: float, hold: float, dip := false) -> void:
	var p: Node3D = ex._player()
	var cam := p.get("camera") as Camera3D
	p.set("controls_enabled", false)
	p.set("look_enabled", false)
	p.set("velocity", Vector3.ZERO)
	if cam == null:
		return
	if not _cam_lock:
		_cam_base = cam.transform
		_cam_lock = true
	_cam_from = cam.global_transform
	var eye := _cam_from.origin
	var d := at - eye
	var to_pos := eye + d.normalized() * clampf(d.length() - 0.45, 0.0, closer)
	if dip:
		to_pos.y = minf(to_pos.y, eye.y - 0.45)          # crouching down to it
	var look := at - to_pos
	if look.length() < 0.05:
		look = -_cam_from.basis.z
	var up := Vector3.UP if absf(look.normalized().y) < 0.98 else Vector3.FORWARD
	var to := Transform3D(Basis.looking_at(look, up), to_pos)
	var from := _cam_from
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(cam):
			cam.global_transform = from.interpolate_with(to, t), 0.0, 1.0, 0.5)
	tw.tween_interval(hold)
	await tw.finished


func _peek_back() -> void:
	var p: Node3D = ex._player()
	var cam := p.get("camera") as Camera3D
	if cam and _cam_lock:
		var from := cam.global_transform
		var to := _cam_from
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(func(t: float) -> void:
			if is_instance_valid(cam):
				cam.global_transform = from.interpolate_with(to, t), 0.0, 1.0, 0.4)
		await tw.finished
		if is_instance_valid(cam):
			cam.transform = _cam_base
	_cam_lock = false
	if float(p.get("health")) > 0.0:
		p.set("controls_enabled", true)
		p.set("look_enabled", true)


# ------------------------------------------------------------------ fitting the parts at the player's car
## Hands-on fitting at the player's own car - the item is used up. Called by expedition._fit. The player walks to the
## right place round the car and the part goes where it belongs, and stays there:
##   fuel     - at the filler on the left rear quarter: the can tips, spout in the neck, and empties
##   battery  - at the front: hood up, the battery set down in the engine bay's battery spot, clamps on
##   fuse     - at the driver's door: open, the head in under the steering wheel, the fuse box's cover off, the fuse pressed in, cover back
##   relay    - low at the front: crouched at the relay box on the bumper, lid up, the relay in, lid shut
## (Car-local: the front is -Z, the driver's side -X.)
const CAP := Vector3(-0.9, 0.86, 1.35)                 ## the filler on the left rear quarter


var poured := 1.0                                      ## how much of the last can went into the tank


## False: it was left (stopped, hurt): nothing is used up.
func install(id: String) -> bool:
	var car: Node3D = world.sedan
	var model := car.get("model") as Node3D
	var hood := model.find_child("Hood", true, false) as Node3D if model else null
	if id == "fuel_can":
		return await _fit_fuel(car)
	if id == "car_fuse":
		return await _fit_fuse(car)
	var bay: Vector3 = {"car_battery": VeilCarInsides.SEDAN_BATTERY, "starter_relay": VeilCarInsides.SEDAN_RELAY}[id]
	var cx := car.global_transform
	await _walk_player(cx * Vector3(bay.x, 0.0, -3.2), cx * Vector3(bay.x, 0.6, bay.z))
	await _hood(hood, true)
	var slot := cx * bay
	var front: Vector3 = -car.global_basis.z.normalized()
	var ok := false
	var h: VeilHandTask
	match id:
		"car_battery":
			h = VeilHandTask.open(world, slot + Vector3(0, 0.95, 0) + front * 0.72, slot + Vector3(0, 0.2, 0))
			var bat := BATTERY.instantiate() as Node3D
			VeilCarInsides.dress_battery(bat)
			bat.name = "CQ_Fitted_car_battery"
			car.add_child(bat)
			var bb := car.global_basis * Basis(Vector3.UP, PI * 0.5)
			var pose := func(k: float): bat.global_transform = Transform3D(bb * Basis(Vector3.RIGHT, 0.2 * (1.0 - k)), slot + Vector3(sin(k * 19.0) * 0.006 * (1.0 - k), 0.42 * (1.0 - k), 0) + front * 0.16 * (1.0 - k))
			pose.call(0.0)
			for side in ["Neg", "Pos"]:                                        # its clamps hang on the car's own cables, to the side
				var cl := bat.get_node("Clamp" + side) as Node3D
				var cb := bat.get_node("Cable" + side) as Node3D
				cb.reparent(cl)
				cl.set_meta("home", cl.position)
				cl.visible = false
			await h.ready_()
			ok = await h.slide({"point": func(k: float) -> Vector3: return slot + Vector3(0, 0.21 + 0.42 * (1.0 - k), 0) + front * 0.16 * (1.0 - k), "pose": pose, "speed": 0.8, "jams": [0.7], "title": "LET IT DOWN INTO ITS TRAY", "verb": "GRAB AND LOWER", "sound": "metal"})
			if ok:
				_snd("thud", slot, -4.0)
				h.jolt(0.01)
				_say("Red to plus. Black to minus. In that order.", 3.0)
				await h.view(slot + Vector3(0, 0.66, 0) + front * 0.34, slot + Vector3(0, 0.2, 0))
				var spots := [(bat.get_node("TerminalPos") as Node3D).global_position, (bat.get_node("TerminalNeg") as Node3D).global_position]
				for k in 2:
					if ok:
						ok = await _clamp_on(h, bat, ["Pos", "Neg"][k], spots, k)
			if not ok:
				bat.name = "Gone"
				bat.queue_free()
		"starter_relay":
			var bx := _relay_box_in_bay(car, false)
			var at: Vector3 = (bx["root"] as Node3D).global_position
			h = VeilHandTask.open(world, at + Vector3(0, 0.6, 0) + front * 0.22, at + Vector3(0, 0.04, 0))
			await h.ready_()
			await _relay_lid(bx, true)
			ok = await _seat_it(h, bx["relay"], "PRESS THE RELAY INTO ITS SOCKET", front)
			await _relay_lid(bx, false)
	await h.close()
	await _hood(hood, false)
	if ok:
		fitted_props()
	return ok


## The fuse goes where the wreck had it: in the box under the steering wheel. The driver's door open, down on one knee, the cover, the empty slot.
func _fit_fuse(car: Node3D) -> bool:
	var cx := car.global_transform
	await _walk_player(cx * Vector3(-1.5, 0.0, 0.5), cx * Vector3(-0.6, 0.6, -0.4))
	await car.swing_door(true, 0.6)
	var box := _fuse_box(car)
	var px := box.global_transform.orthonormalized()
	var h := VeilHandTask.open(world, cx * DASH_EYE.lerp(VeilCarInsides.DASH_FUSES.origin, 0.25), px.origin)
	await h.ready_()
	var cover := box.get_node("Cover") as Node3D
	var ok: bool = await h.slide({"point": func(k: float) -> Vector3: return px * Vector3(0.09 - 0.17 * k, 0.0, 0.05 + 0.1 * sin(k * PI)), "speed": 2.2, "title": "OPEN THE FUSE BOX", "verb": "GRAB AND SWING", "sound": "click",
		"pose": func(k: float): cover.rotation.y = deg_to_rad(-100.0) * k})
	if ok:
		await h.view(cx * DASH_EYE.lerp(VeilCarInsides.DASH_FUSES.origin, 0.4), px.origin)
		ok = await _seat_it(h, box.get_node("Fuse_Good") as Node3D, "PRESS THE FUSE INTO THE EMPTY SLOT", px.basis.z)
	var tw := create_tween()
	tw.tween_property(cover, "rotation:y", 0.0, 0.3)
	_snd("click", px.origin, -6.0)
	await get_tree().create_timer(0.35, false).timeout
	await h.close()
	await car.swing_door(false, 0.5)
	if ok:
		fitted_props()
	return ok


## A small part out of the pocket, held over the bay, to be brought to its place.
func _seat_it(h: VeilHandTask, part: Node3D, title: String, front: Vector3) -> bool:
	var into := part.global_transform
	var loc := part.transform
	part.visible = true
	part.global_transform = Transform3D(into.basis, into.origin + Vector3(0, 0.12, 0) + front * 0.1 + front.cross(Vector3.UP) * 0.14)
	var ok: bool = await h.place({"part": part, "spots": [into.origin], "right": 0, "title": title, "at_spot": func(_i): return into})
	part.transform = loc
	part.visible = ok
	if ok:
		_snd("click", into.origin, 0.0)
		await get_tree().create_timer(0.35, false).timeout
	return ok


## One clamp to one of the two posts: on the wrong one it spits.
func _clamp_on(h: VeilHandTask, bat: Node3D, side: String, spots: Array, right: int) -> bool:
	var cl := bat.get_node("Clamp" + side) as Node3D
	var home: Vector3 = cl.get_meta("home")
	var on := func(i: int) -> Transform3D:
		var base := bat.global_transform
		return Transform3D(base.basis, (spots[i] as Vector3) + base.basis * (home - (bat.get_node("Terminal" + side) as Node3D).position))
	cl.position = home + Vector3(0.0, 0.04, 0.16)
	cl.visible = true
	var ok: bool = await h.place({"part": cl, "spots": spots, "right": right, "title": "THE %s CLAMP" % ("RED" if side == "Pos" else "BLACK"), "at_spot": on,
		"wrong": func(i: int):
			VeilCarSounds.play("glass", spots[i], -4.0, 1.8)
			h.jolt(0.02)
			var l := OmniLight3D.new()
			l.light_color = Color(0.7, 0.85, 1.0)
			l.light_energy = 5.0
			l.omni_range = 2.5
			world.add_child(l)
			l.global_position = (spots[i] as Vector3) + Vector3(0, 0.08, 0)
			var tw := l.create_tween()
			tw.tween_property(l, "light_energy", 0.0, 0.25)
			tw.tween_callback(l.queue_free)
			ex._player().hurt_in_scene(3.0, spots[i])
			_say("Ah! Wrong one.", 1.6)})
	if ok:
		_snd("click", spots[right], 0.0)
		VeilCarSounds.play("ratchet", spots[right], -4.0)
	return ok


## The fuel: beside the filler, the cap off, and the can tipped by hand: what runs down the paint is gone.
func _fit_fuel(car: Node3D) -> bool:
	var cap: Vector3 = car.global_transform * CAP
	var out := -car.global_basis.x                                    # the filler's side of the car
	var aft := car.global_basis.z
	var flap := _fuel_door(car)
	await _walk_player(cap + out * 0.8 + Vector3(0, car.global_position.y - cap.y, 0), cap)
	var h := VeilHandTask.open(world, cap + out * 0.62 + Vector3(0, 0.42, 0) - aft * 0.28, cap)
	_snd("click", cap, -6.0)
	create_tween().tween_property(flap, "rotation:y", deg_to_rad(105.0), 0.35)          # the fuel door swings open
	await h.ready_()
	var lid := car.get_node("CQ_FuelDoor/Cap") as Node3D
	var lid0 := lid.transform
	var ok: bool = await h.click({"at": lid.global_position, "title": "THE FILLER CAP"})
	if ok:
		VeilCarSounds.play("ratchet", cap, -4.0)
		lid.visible = false
		var can := GAS_CAN.instantiate() as Node3D
		can.name = "CQ_PouringCan"
		car.add_child(can)
		# the can's spout (+X) points in at the car; tipping is a roll about its own Z
		var face := Basis(Vector3.UP, car.global_rotation.y)                  # the spout points INTO the car (along the car's +X), so it tips away from the player, not sideways (review note #112)
		var tip_local := Vector3(0.165, 0.445, 0.0)
		var pose := func(tilt: float, side: float) -> void:
			var b := face * Basis(Vector3.BACK, -1.3 * tilt)                    # clockwise about Z: the spout (+X, up top) goes DOWN into the neck
			var tip_to: Vector3 = cap + out * (0.05 + 0.14 * (1.0 - tilt)) + Vector3(0, 0.05 * (1.0 - tilt), 0) + aft * side * 0.1
			can.global_transform = Transform3D(b, tip_to - b * tip_local)
		pose.call(0.0, 0.0)
		await h.view(cap + out * 0.95 + Vector3(0, 0.62, 0) - aft * 0.5, cap + out * 0.12 + Vector3(0, 0.02, 0))
		# the spout goes into the neck by hand; then the can is held up and empties itself. Twice it chokes on its own air and has to be shaken. Nothing can be spilt
		# (it was a spout to be kept over the neck while it would not keep still: nobody could make head or tail of it. The owner's note of 2026-12-25)
		var in_it := func(k: float): pose.call(0.0, (1.0 - k) * 1.6)
		in_it.call(0.0)
		ok = await h.slide({"point": func(k: float) -> Vector3: return cap + out * 0.14 + aft * (1.0 - k) * 0.16 + Vector3(0, 0.05, 0), "pose": in_it, "speed": 1.8, "title": "THE SPOUT INTO THE NECK", "verb": "GRAB AND DRAG", "sound": "metal"})
		if ok:
			poured = await h.empty({"pose": func(k: float): pose.call(k, 0.0), "at": cap, "title": "HOLD THE CAN UP"})
		if h.quit and poured < 0.02:
			ok = false                                                    # not a drop yet: the can is still full
		can.queue_free()
		lid.visible = true
		VeilCarSounds.play("ratchet", cap, -4.0)
		if ok:
			_say("Every drop of it." if poured > 0.9 else "That will have to do.", 2.4)
	lid.transform = lid0
	create_tween().tween_property(flap, "rotation:y", 0.0, 0.3)
	await h.close()
	return ok


## The player walks (a short, steady walk, not a jump) to `to`, turning to face `look`.
func _walk_player(to: Vector3, look: Vector3, speed := 1.6) -> void:
	var p: Node3D = ex._player()
	p.set("controls_enabled", false)
	p.set("look_enabled", false)
	p.set("velocity", Vector3.ZERO)
	var g := _ground_y(to, p)
	to.y = g if is_finite(g) else p.global_position.y
	var from := p.global_position
	var d := Vector2(to.x - from.x, to.z - from.z).length()
	var yaw0: float = p.rotation.y
	var dir := look - to
	var yaw1 := atan2(-dir.x, -dir.z)
	var secs := clampf(d / speed, 0.35, 3.5)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float):
		if is_instance_valid(p):
			p.global_position = from.lerp(to, k)
			if p.has_method("set_yaw_pitch"):
				p.set_yaw_pitch(lerp_angle(yaw0, yaw1, minf(k * 1.6, 1.0)), lerpf(0.0, -0.35, k)), 0.0, 1.0, secs)
	await tw.finished


func _ground_y(at: Vector3, p: Node3D) -> float:
	var space: PhysicsDirectSpaceState3D = (world.get_world_3d() as World3D).direct_space_state
	var ex_rid: Array[RID] = [p.get_rid(), (world.sedan as CollisionObject3D).get_rid()]
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 2.0, 0), at - Vector3(0, 3.0, 0), 1, ex_rid))
	return (h["position"] as Vector3).y if h else NAN


## The fuse box under the player's own steering wheel (made once, kept): the wreck's model in the same place; the lid that shut the opening goes.
func _fuse_box(car: Node3D) -> Node3D:
	var box := car.get_node_or_null("CQ_Fitted_fuse_box") as Node3D
	if box:
		return box
	box = FUSE_PANEL.instantiate() as Node3D
	box.name = "CQ_Fitted_fuse_box"
	car.add_child(box)
	box.transform = VeilCarInsides.DASH_FUSES
	var lid := car.find_child("DashLid", true, false) as Node3D
	if lid:
		lid.visible = false
	var good := box.get_node_or_null("Fuse_Good") as Node3D
	if good:
		good.visible = ex.installed("car_fuse")
	return box


## The relay box in the sedan's engine bay (lid up), made once and kept.
func _relay_box_in_bay(car: Node3D, filled: bool) -> Dictionary:
	var bx := _relay_box(car, "CQ_Fitted_relay_box", VeilCarInsides.SEDAN_RELAY, filled)
	(bx["root"] as Node3D).rotation.x = PI * 0.5
	return bx


## A starter relay box (made in code from the relay's own materials): a dark box with a hinged lid, the relay
## inside (drawn twice its tiny model size so it reads). `parent`-local position; its open face toward -Z.
func _relay_box(parent: Node3D, nm: String, local: Vector3, filled: bool) -> Dictionary:
	var root := parent.get_node_or_null(nm) as Node3D
	if root == null:
		root = Node3D.new()
		root.name = nm
		parent.add_child(root)
		root.position = local
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.09, 0.09, 0.1)
		mat.roughness = 1.0
		var shell := MeshInstance3D.new()
		shell.name = "Shell"
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.16, 0.1)
		bm.material = mat
		shell.mesh = bm
		shell.position = Vector3(0, 0, 0.05)
		var parts := RELAY_BOX_MODEL.instantiate()
		var sm := parts.find_child("Shell", true, false) as MeshInstance3D
		var lm2 := parts.find_child("Lid", true, false) as MeshInstance3D
		if sm and lm2:                                                          # the housing and the lid from Blender (ribs, sockets, fuses, a printed lid)
			shell.mesh = sm.mesh
			shell.position = Vector3(0, 0, 0.05)
			shell.set_meta("model", true)
		parts.free()
		root.add_child(shell)
		var hinge := Node3D.new()
		hinge.name = "LidHinge"
		hinge.position = Vector3(0, 0.08, -0.005)
		root.add_child(hinge)
		var lid := MeshInstance3D.new()
		lid.name = "Lid"
		var lm := BoxMesh.new()
		lm.size = Vector3(0.25, 0.17, 0.012)
		lm.material = mat
		lid.mesh = lm
		lid.position = Vector3(0, -0.085, 0)
		if shell.has_meta("model"):
			var parts2 := RELAY_BOX_MODEL.instantiate()
			lid.mesh = (parts2.find_child("Lid", true, false) as MeshInstance3D).mesh
			parts2.free()
		hinge.add_child(lid)
		var relay := RELAY.instantiate() as Node3D
		relay.name = "Relay"
		relay.scale = Vector3.ONE * 3.0
		root.add_child(relay)
		relay.position = Vector3(0, -0.06, 0.04)
		relay.visible = filled
	return {"root": root, "hinge": root.get_node("LidHinge"), "relay": root.get_node("Relay")}


func _relay_lid(bx: Dictionary, open: bool) -> void:
	var h: Node3D = bx["hinge"]
	_snd("creak" if open else "click", (bx["root"] as Node3D).global_position, -8.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(h, "rotation:x", deg_to_rad(-100.0) if open else 0.0, 0.4)
	await tw.finished


## What has been fitted stays fitted, after the scene and after a load: the battery, the fuse in its box, the relay
## in its box on the bumper.
## The fuel door on the left rear quarter (review note #112: the car had no visible filler): a seam frame, the dark recess with the cap, and a hinged flap in the body's own colour that swings open
## for the pour. Built once, a child of the car, flush with the side panel.
func _fuel_door(car: Node3D) -> Node3D:
	var ex_flap := car.get_node_or_null("CQ_FuelDoor")
	if ex_flap != null:
		return ex_flap.get_node_or_null("Flap") as Node3D
	var root := Node3D.new()
	root.name = "CQ_FuelDoor"
	car.add_child(root)
	root.position = CAP + Vector3(-0.012, 0.0, 0.0)            # on the panel (the filler is on the car's local -X side)
	var body_col := Color(0.35, 0.37, 0.4)
	var model := car.get("model") as Node3D
	var body := model.find_child("Body", true, false) as MeshInstance3D if model else null
	if body and body.mesh and body.mesh.get_surface_count() > 0:
		var bm := body.mesh.surface_get_material(0) as StandardMaterial3D
		if bm:
			body_col = bm.albedo_color
	var recess := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.01, 0.24, 0.3)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.03, 0.03, 0.035)
	rm.material = rmat
	recess.mesh = rm
	root.add_child(recess)
	var cap_m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.045
	cm.height = 0.03
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.08, 0.08, 0.09)
	cm.material = cmat
	cap_m.mesh = cm
	cap_m.name = "Cap"
	cap_m.rotation.z = PI * 0.5
	cap_m.position = Vector3(-0.012, 0.0, 0.0)
	root.add_child(cap_m)
	var hinge := Node3D.new()                                  # the flap turns about its front edge
	hinge.name = "Flap"
	hinge.position = Vector3(-0.008, 0.0, 0.15)
	root.add_child(hinge)
	var fl := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.012, 0.22, 0.28)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = body_col
	fmat.roughness = 0.45
	fmat.metallic = 0.3
	fm.material = fmat
	fl.mesh = fm
	fl.position = Vector3(0.0, 0.0, -0.14)
	hinge.add_child(fl)
	return hinge


func fitted_props() -> void:
	var car: Node3D = world.sedan
	if car == null or ex == null:
		return
	_fuel_door(car)
	if ex.installed("car_battery") and car.get_node_or_null("CQ_Fitted_car_battery") == null:
		var bat := BATTERY.instantiate() as Node3D
		VeilCarInsides.dress_battery(bat)
		bat.name = "CQ_Fitted_car_battery"
		car.add_child(bat)
		bat.global_transform = Transform3D(car.global_basis * Basis(Vector3.UP, PI * 0.5), car.global_transform * VeilCarInsides.SEDAN_BATTERY)
	if ex.installed("car_fuse"):
		_fuse_box(car)
	if ex.installed("starter_relay"):
		var bx := _relay_box_in_bay(car, true)
		(bx["relay"] as Node3D).visible = true


func _hood(hood: Node3D, open: bool) -> void:
	if hood == null:
		Sfx.play("door_close", world.sedan.global_position + Vector3(0, 0.8, 0), -8.0, 0.6)
		await get_tree().create_timer(0.4, false).timeout
		return
	if not hood.has_meta("cq_base"):
		hood.set_meta("cq_base", hood.rotation.x)
	var base := float(hood.get_meta("cq_base"))
	_snd("creak" if open else "thud", hood.global_position, -6.0)
	var tw := hood.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(hood, "rotation:x", base + (deg_to_rad(55.0) if open else 0.0), 0.6)
	await tw.finished


## [E] Start Engine, once everything is in: the key, by hand. It catches and dies, twice, before it stays.
func start_engine() -> bool:
	var ok: bool = await ignite(2, "COME ON...")
	if ok:
		world.hud.location_caption("VEHICLE REPAIRED\nLet's hope it stays that way.", 3.0)
	return ok


## At the wheel with the key: hold it over, let go as it fires. `tries`: so often it dies again first. False: left.
func ignite(tries: int, title := "START THE ENGINE", door := true) -> bool:
	var car: Node3D = world.sedan
	var key := _key(car)
	if door:
		await car.swing_door(true, 0.4)
	key.visible = true
	key.rotation = Vector3.ZERO
	var k0 := key.transform
	var eye: Vector3 = (car.driver_cam as Node3D).global_position
	var h := VeilHandTask.open(world, eye.lerp(key.global_position, 0.25) + car.global_basis.x * 0.17, key.global_position + car.global_basis.x * -0.06 + Vector3(0, 0.04, 0))
	await h.ready_()
	var ok: bool = await h.crank({"engine": car.global_transform * Vector3(0, 0.8, -1.5), "at": key.global_position, "tries": tries, "title": title, "band": 0.2 if car.condition > 0.35 else 0.14,
		"pose": func(k: float): key.transform = Transform3D(k0.basis * Basis(Vector3.BACK, -1.0 * k), k0.origin),
		"dead": func(why: String): _say({"died": "It caught! Again. Come on...", "flooded": "Too long. Give it a second.", "early": "Nearly. Longer."}[why], 1.8)})
	key.transform = k0
	key.visible = ok
	car.hot_start = ok
	await h.close()
	if door:
		await car.swing_door(false, 0.4)
	return ok


func _key(car: Node3D) -> Node3D:
	return VeilCarInsides.key(car)


## Why the repaired car will not go right now ("" when it will).
func unusable_reason() -> String:
	var car = world.sedan
	if not Game.has_flag("vehicle_repaired"):
		if not ex.installed("car_battery"):
			return "BATTERY MISSING"
		return "NOT RUNNING YET"
	if car.fuel <= 0.0:
		return "OUT OF FUEL"
	if car.condition <= 0.0:
		return "ENGINE TOO DAMAGED"
	return ""
