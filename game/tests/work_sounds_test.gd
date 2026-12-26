extends SceneTree
## Nothing in the game is high-pitched (the owner's rule, 2026-12-26): every sound id has a sound, and whatever is made in code or used for work done by hand keeps its strength below 1.2 kHz.
##   godot --headless --path . --script res://game/tests/work_sounds_test.gd
var fails := 0


func ok(n: String, c: bool, d: Variant = "") -> void:
	if not c:
		fails += 1
	print("TEST %s %s %s" % [n, "PASS" if c else "FAIL", d])


## How high it sits: the rate at which the wave crosses zero, halved (a whistle of 2700 Hz crosses 5400 times a second), of its loud parts only.
func height(w: AudioStreamWAV) -> float:
	var d := w.data
	if w.format != AudioStreamWAV.FORMAT_16_BITS:
		return -1.0
	var step := 4 if w.stereo else 2
	var n := mini(d.size() / step, 90000)
	var crosses := 0.0
	var weight := 0.0
	var i := 0
	while i + 512 < n:
		var e := 0.0
		var c := 0
		var last := 0.0
		for k in 512:
			var v := d.decode_s16((i + k) * step) / 32768.0
			e += v * v
			if v * last < 0.0:
				c += 1
			if v != 0.0:
				last = v
		crosses += c * e
		weight += e
		i += 512
	return crosses / maxf(weight, 1e-9) / 512.0 * w.mix_rate * 0.5


func waves(s: AudioStream) -> Array:
	if s is AudioStreamWAV:
		return [s]
	var out: Array = []
	if s is AudioStreamRandomizer:
		for i in (s as AudioStreamRandomizer).streams_count:
			out.append((s as AudioStreamRandomizer).get_stream(i))
	return out


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var sfx := root.get_node("Sfx")
	for i in 5: await process_frame
	var none: Array = []
	for id in sfx.ID_BANK:
		if sfx.bank(sfx.ID_BANK[id][0]) == null:
			none.append(id)
	ok("every_id_has_a_sound", none.is_empty(), none)
	var cs = load("res://game/audio/car_sounds.gd")
	var all := {}
	for id in cs.BANK: all["car " + id] = cs.stream(id)
	for id in ["starter", "catch"]: all["car " + id] = cs.stream(id)
	for id in sfx._streams: all["sfx " + id] = sfx._streams[id]
	for id in sfx.ID_BANK:
		if String(sfx.ID_BANK[id][0]).begins_with("wk_"): all["bank " + id] = sfx.bank(sfx.ID_BANK[id][0])
	var high: Array = []
	var empty: Array = []
	var top := 0.0
	for id in all:
		var ws := waves(all[id])
		if ws.is_empty(): empty.append(id)
		for w in ws:
			if w is AudioStreamWAV:
				var h := height(w)
				top = maxf(top, h)
				if h > 1200.0: high.append("%s %.0f" % [id, h])
	ok("none_is_missing", empty.is_empty(), empty)
	ok("nothing_is_high", high.is_empty(), "%d sounds, the highest %.0f Hz  %s" % [all.size(), top, high])
	for id in ["horn", "liquid"]:
		ok("goes_on_" + id, waves(cs.stream(id)).all(func(w): return w.loop_mode == AudioStreamWAV.LOOP_FORWARD))
	print("RESULT %s (%d failures)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit()
