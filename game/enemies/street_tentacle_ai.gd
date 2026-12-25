extends Node
## THE VEIL - a street tentacle left to itself: it sways, turns to whoever comes near, draws back (WIND-UP: the tell), lashes at the spot where they stood when it let go, and lies there a moment. Harm only at
## the moment it lands, only to somebody who is still there. Nobody near for a while: down into its hole; back when somebody comes. (The model of game/enemies/tentacle_ai.gd, for VeilStreetTentacle.)

signal struck(tentacle: Node3D, damage: float)

var detect_range := 8.0
var damage := 22.0
var windup_time := 0.8
var contact_time := 0.24                 ## from letting go to landing
var strike_len := 0.75
var recover_time := 1.1
var retract_after := 5.0                 ## seconds with the player beyond `lose_range`
var lose_range := 16.0
var emerge_range := 11.0
var reach := 6.0
var target: Node3D
var tentacle: VeilStreetTentacle
var state := "search"
var pick := Callable()                   ## whom it turns to now (expedition.gd: the player or whoever is with them); else always `target`
var taker: VeilTaker = null              ## it has somebody (game/world/taker.gd)
var _t := 0.0
var _far := 0.0
var _hit := false
var _spot := Vector3.ZERO


func _ready() -> void:
	tentacle = get_parent() as VeilStreetTentacle
	reach = tentacle.reach()


func _flat(v: Vector3) -> Vector3:
	return v * Vector3(1, 0, 1)


## Hit: it lets go of whoever it has, or draws back before it can strike.
func shot() -> void:
	Sfx.bank_at("te_retreat", tentacle.global_position + Vector3(0, 1.0, 0), 0.0, 6.0)
	if taker != null and is_instance_valid(taker):
		taker.shot()
	elif state in ["search", "windup"]:
		state = "recover"
		_t = -0.8
		tentacle.ease_up(8.0)


func _process(delta: float) -> void:
	if state == "search" and pick.is_valid():
		target = pick.call()
	if target == null or not is_instance_valid(target) or not tentacle.is_visible_in_tree():
		return
	var d := _flat(target.global_position - tentacle.global_position)
	var dist := d.length()
	if state == "hidden":
		if dist < emerge_range and tentacle.state == "under":
			_far = 0.0
			state = "search"
			tentacle.rise()
		return
	if tentacle.state != "up":
		return
	var active: bool = target.get("survival_active") == true or target is VeilSurvivorBody
	_t += delta
	match state:
		"search":
			_turn(d, 0.8, delta)
			_far = _far + delta if dist > lose_range else 0.0
			if active and dist < detect_range:
				state = "windup"
				_t = 0.0
				Sfx.bank_at("te_wet", tentacle.tip(), -4.0, 5.0)
			elif _far > retract_after:
				state = "hidden"
				tentacle.sink()
		"windup":
			_turn(d, 3.0, delta)
			tentacle.want = tentacle.global_position + Vector3.UP * tentacle.stand * 0.92 - tentacle.face * 1.5       # drawn up and back
			tentacle.quick = 5.0
			if _t >= windup_time:
				state = "strike"
				_t = 0.0
				_hit = false
				_spot = target.global_position
				var g := _flat(_spot - tentacle.global_position).limit_length(reach)
				_spot = tentacle.global_position + g + Vector3(0, 0.12, 0)
				tentacle.lash(_spot)
				Sfx.bank_at("te_strike", tentacle.tip(), 0.0, 5.0)
		"strike":
			if not _hit and _t >= contact_time:
				_hit = true
				Sfx.bank_at("te_ground", _spot, 0.0, 5.0)
				VeilGroundDust.puff(tentacle.world, _spot, 0.5)
				if _flat(target.global_position - _spot).length() < 1.25 and _clear():
					struck.emit(tentacle, damage)
			if _t >= strike_len:
				state = "recover"
				_t = 0.0
				tentacle.ease_up(3.0)
		"recover":
			if _t >= recover_time:
				state = "search"
				_t = 0.0


func _turn(d: Vector3, rate: float, delta: float) -> void:
	if d.length() > 0.2:
		tentacle.face = tentacle.face.slerp(d.normalized(), clampf(rate * delta, 0.0, 1.0)).normalized() if tentacle.face.dot(d.normalized()) > -0.98 else tentacle.face.rotated(Vector3.UP, rate * delta)


## Nothing solid between it and them: a wall or a shut door stops it.
func _clear() -> bool:
	var q := PhysicsRayQueryParameters3D.create(tentacle.global_position + Vector3(0, 1.0, 0), target.global_position + Vector3(0, 0.9, 0), 1, [target.get_rid()])
	return tentacle.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
