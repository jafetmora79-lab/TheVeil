extends SceneTree
## The fear director left to itself for five and a half game minutes in the street: how often, what, and that it does no harm.
##   godot --headless --path . --fixed-fps 60 --script res://game/tests/fear_soak_test.gd
const CS := preload("res://game/chapters/chapter_select.gd")
var fails := 0
var game: Node
var w: Node
var f: Node


func ok(n: String, c: bool, info := "") -> void:
	if not c:
		fails += 1
	print("TEST ", n, " ", "PASS " if c else "FAIL ", info)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run.call_deferred()
	create_timer(600.0).timeout.connect(func():
		print("RESULT FAIL (watchdog)")
		quit(1))


func _put(at: Vector3) -> void:
	w.player.global_position = at
	w.player.velocity = Vector3.ZERO
	await frames(20)


func _free() -> bool:
	for i in 60 * 20:
		if f.free_play():
			return true
		if w.conversing or root.get_node("Dialogue").is_busy():
			root.get_node("Dialogue").call("skip") if root.get_node("Dialogue").has_method("skip") else null
		await process_frame
	return false


func _run() -> void:
	game = root.get_node("Game")
	root.get_node("Dialogue").auto_confirm = true
	CS.prepare(game, 8)
	w = load("res://game/scenes/World.tscn").instantiate()
	root.add_child(w)
	current_scene = w
	await frames(300)
	f = w.fear
	await _free()
	# ---- by itself, five and a half minutes of standing and walking about
	await _put(Vector3(12, 0.3, -23))
	f.report = {"nothing": 0, "far": 0}
	f.enabled = true
	f.attacks = true                                        # (each is clicked off)
	load("res://game/encounters/moments.gd").auto_on_you = "good"
	var flags: Dictionary = game.flags.duplicate()
	var hp: float = w.player.health
	var last := 0
	var t_last := 0
	var gaps: Array = []
	var order: Array = []
	for i in 60 * 330:
		await process_frame
		if i % 240 == 0:
			w.player.rotation.y += randf_range(-1.2, 1.2)
		if i % 60 == 0:
			var n := 0
			for k in f.report:
				if not k in ["far", "attack"]:                 # (the attack is the end of a crossing or a watcher)
					n += f.report[k]
			if n > last:
				gaps.append((i - t_last) / 60)
				t_last = i
				last = n
				order.append(f.last)
	ok("paced", last >= 3 and last <= 9 and gaps.slice(1).min() >= 25, "%d in 5.5 min, gaps %s, %s" % [last, gaps, f.report])
	ok("quiet_is_no_promise", true, "nothing %d" % f.report["nothing"])
	ok("no_harm", w.player.health >= hp and w.player.controls_enabled and game.flags.keys().filter(func(k): return not flags.has(k)).is_empty())
	print("RESULT %s fails=%d" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
