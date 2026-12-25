extends Node
class_name VeilBirdSnatch
## Review note #91: while scavenging, the flying monsters (Grimtalons) come down out of the mist all at once and go for the player. A fast, frightening little sequence: a screech, three
## shapes diving, CROUCH at once (the crouch key; WINDOW seconds) and they scream past overhead: out of the mist BEHIND the player and away in front, or head on and away behind; too slow and they rake you (damage); a second miss, or a hit that could kill, and one takes you by the shoulders:
## from first person you are lifted off the ground and carried up into the mist, the screen fades, YOU DIED (the world's death scene, RETRY from the last checkpoint).
const WINDOW := 1.45                      ## from the screech to the contact (it was 3 s of watching them come: the owner's note of 2026-12-25)
const FAR := 46.0
## On a supply trip they may have picked whoever came along instead (peril.gd). Nobody can tell which: the player gets down, and so do they. Else one bird has them by the shoulders (taker.gd).
const THEM := 0.5                         ## how often
static var goes_for := ""                 ## (tests) "them", "you"
static var auto := ""                     ## (tests: "duck" gets down every time)
var world: Node
var player: CharacterBody3D
var busy := false
var misses := 0
var report := {"runs": 0, "ducked": 0, "scratched": 0, "snatched": 0, "took": 0}


func setup(w: Node) -> void:
	world = w
	player = w.player


func can_start() -> bool:
	return not busy and player != null and player.controls_enabled and not world.in_car and not world.conversing and not Dialogue.is_busy() \
		and player.global_position.y > -5.0 and player.health > 0.0 and world._outdoors()


func trigger(no_escape := false) -> void:
	if busy:
		return
	busy = true
	report["runs"] += 1
	var cam: Camera3D = player.camera
	var mate: CharacterBody3D = null
	if not no_escape and goes_for != "you" and world.get("peril") != null and world.peril.exposed() and world.peril.body().global_position.distance_to(player.global_position) < 14.0 and (goes_for == "them" or randf() < THEM):
		mate = world.peril.body()
	var p0: Vector3 = mate.global_position if mate else player.global_position
	var away := -player.global_basis.z
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	if randf() < 0.6 or no_escape:                                          # mostly from where nobody is looking
		away = -away
	report["from"] = "behind" if away.dot(player.global_basis.z) > 0.0 else "ahead"
	Sfx.play("grimtalon", p0 + away * 14.0 + Vector3(0, 5, 0), 5.0, 0.94)   # the screech first, from their side
	world.hud.set_hint("")
	if not no_escape:
		world.hud.title_card("CROUCH!", 0.5)
	var birds: Array = []
	for i in 3:
		var side := (i - 1) * 7.0
		var start: Vector3 = p0 + away * (FAR + 5.0 * absf(i - 1)) + away.cross(Vector3.UP) * side + Vector3(0, 11.0 + 2.0 * i, 0)
		var g := VeilGrimtalon.spawn(world, start, atan2(-away.x, -away.z))
		g.scripted()
		g.flap_rate = 3.0
		g.amp = 1.0
		birds.append(g)
	# the dive: each bird comes down the line to the player and arrives together at WINDOW seconds
	var t := 0.0
	var ducked := false
	while t < WINDOW:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		report["speed"] = FAR / WINDOW
		if player.crouching or auto == "duck":
			ducked = true
		var k := clampf(t / WINDOW, 0.0, 1.0)
		var e := k * (0.45 + 0.55 * k)                                 # fast from the first moment, faster at the end
		for i in birds.size():
			var g: VeilGrimtalon = birds[i]
			var start2: Vector3 = p0 + away * (FAR + 5.0 * absf(i - 1)) + away.cross(Vector3.UP) * ((i - 1) * 7.0) + Vector3(0, 11.0 + 2.0 * i, 0)
			var tgt: Vector3 = (mate if mate else player).global_position + Vector3(0, 1.75 if not ducked else 2.1, 0) + away.cross(Vector3.UP) * ((i - 1) * 0.5)
			var prev := g.global_position
			g.global_position = start2.lerp(tgt, e)
			g.global_position.y = lerpf(start2.y, tgt.y, 1.0 - (1.0 - k) * (1.0 - k))      # low over the ground for the last stretch
			g._look_along(g.global_position - prev if (g.global_position - prev).length() > 0.001 else -away, 0.0)
			g.pitch_angle = -0.15
	# the moment of contact
	var safe: bool = (ducked or bool(player.crouching) or world.player_held()) and not no_escape   # (a talk began under the dive: they pass over)
	report["why"] = [ducked, player.crouching, world.player_held(), player.controls_enabled]
	if safe:
		report["ducked"] += 1
		Sfx.play("colossus_step", player.global_position + Vector3(0, 3, 0), 3.0, 1.8)
		world._shake(cam, 0.5, 0.05)
		world.hud.set_hint("They pass over you.")
		_through(birds, -away)
		misses = 0
		await get_tree().create_timer(2.0, false).timeout
		world.hud.set_hint("")
		busy = false
		return
	if mate != null:                                                        # it is them it came for
		if is_instance_valid(mate) and world.peril.exposed():
			var tk := VeilTaker.Bird.new()
			tk.name = "AI"
			tk.way = -away
			birds[1].add_child(tk)
			if world.peril.seize(tk):
				report["took"] += 1
				Sfx.play("grimtalon", mate.global_position + Vector3(0, 2, 0), 3.0, 1.0)
				world._shake(cam, 0.4, 0.05)
				birds.remove_at(1)
			else:
				tk.queue_free()
		_through(birds, -away)
		await get_tree().create_timer(1.5, false).timeout
		busy = false
		return
	misses += 1
	var lethal: bool = misses >= 2 or player.health <= 40.0 * VeilTrips.bite()
	if not lethal:
		report["scratched"] += 1
		player.damage(18.0 * VeilTrips.bite(), player.global_position + away * 2.0)
		Sfx.play("hurt", player.global_position, 2.0)
		world._shake(cam, 0.6, 0.07)
		world.hud.set_hint("They tear at you. Get down - NOW - the next pass will kill you.")
		_through(birds, -away)
		await get_tree().create_timer(3.0, false).timeout
		world.hud.set_hint("")
		busy = false
		return
	# the final blow: a bird takes you by the shoulders; first person, lifted and carried away into the mist
	report["snatched"] += 1
	Sfx.jumpscare("bird")
	player.controls_enabled = false
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	var lead: VeilGrimtalon = birds[1]
	Sfx.play("hurt", player.global_position, 4.0)
	var up_to: Vector3 = player.global_position + Vector3(0, 16.0, 0) - away * 14.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", up_to, 3.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(k: float): player.set_yaw_pitch(player.rotation.y, lerpf(player.head.rotation.x, 0.6, k)), 0.0, 1.0, 1.4)
	var follow := true
	var tf := create_tween()
	tf.tween_method(func(_v: float):
		if is_instance_valid(lead) and follow:
			lead.global_position = player.global_position + Vector3(0, 1.8, 0.0), 0.0, 1.0, 3.4)
	for k in 6:
		world._shake(cam, 0.4, 0.05)
		Sfx.play("grimtalon", player.global_position, 1.0, 1.03)
		await get_tree().create_timer(0.55, false).timeout
	await world.hud.fade_to(1.0, 0.6)
	follow = false
	for g in birds:
		if is_instance_valid(g):
			g.queue_free()
	player.set_physics_process(true)
	player.damage(9999.0, up_to)                            # the death scene: YOU DIED, RETRY
	busy = false


## Straight on over the player at the speed they came with, climbing, and into the mist on the other side.
func _through(birds: Array, dir: Vector3) -> void:
	var v := FAR / WINDOW * 1.25
	var t := 0.0
	while t < 1.1:
		await Game.clock.frame
		var dt := get_process_delta_time()
		t += dt
		for i in birds.size():
			var g: VeilGrimtalon = birds[i]
			if not is_instance_valid(g):
				continue
			var st: Vector3 = (dir + dir.cross(Vector3.UP) * (i - 1) * -0.18 + Vector3(0, 0.12 + 0.35 * t, 0)) * v * dt
			g.global_position += st
			g._look_along(st, 0.0)
			g.pitch_angle = 0.15
	VeilGrimtalon.retire_all(birds, dir)
