class_name VeilNpcVoices
extends Node
## The voices of the people: speech that is no language, one voice per person, said in syllables that follow the words of the line (the same word always sounds the same).
## Sounds: game/audio/voices/, made by game/tools/make_voices.py. The player's own lines (speaker "") are thoughts and stay silent.
## A new speaker: give them a voice in WHO (anybody not named there gets VOICE_OTHER). Volume: settings "voice_volume".

const WHO := {"Eddie": "eddie", "Marcus": "marcus", "Ruth": "ruth", "Sarah": "sarah", "Noah": "noah", "Survivor": "david", "Officer": "officer", "Frank": "officer",
	"Joan": "woman", "Lena": "woman", "Cashier": "clerk", "Neighbour": "man", "Shopper": "woman", "Passer-by": "man", "Radio": "radio", "Distant voice": "far"}
const VOICE_OTHER := "man"
const DIR := "res://game/audio/voices/"
const FLAT := ["radio", "far"]             ## heard from everywhere / from a loudspeaker, not from a person standing there
const DB := -7.0
const LONGEST := 3.4                       ## s: after this a long line goes on in writing only
const LETTERS := 3.2                       ## letters to a syllable
const SLIP := 0.045                        ## once the Veil is here: how often a syllable comes out far too low (twice as often late in the story)

var said := 0                              ## tests: syllables spoken
var voice := ""                            ## who is speaking right now
var plan: Array = []                       ## [[time, syllable, pitch, db], ...]
static var _slot := 0.0
static var _len := {}
static var _sheets := {}
var _t := 0.0
var _at := 0
var _speaker := ""
var _flat: Array[AudioStreamPlayer] = []
var _near: Array[AudioStreamPlayer3D] = []
var _ends := [0.0, 0.0]
var _turn := 0


static func bus() -> void:
	if AudioServer.get_bus_index("Voices") >= 0:
		return
	var i := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(i, "Voices")
	AudioServer.set_bus_send(i, "Master")
	var r := AudioEffectReverb.new()
	r.room_size = 0.35
	r.damping = 0.75
	r.wet = 0.10
	r.dry = 1.0
	r.hipass = 0.2
	AudioServer.add_bus_effect(i, r)


static func apply_volume() -> void:
	bus()
	var v := clampf(float(Game.settings.get("voice_volume", 0.8)), 0.0, 1.0)
	var i := AudioServer.get_bus_index("Voices")
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v / 0.8, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


static func voice_of(speaker: String) -> String:
	return "" if speaker == "" or speaker.begins_with("@") else String(WHO.get(speaker, VOICE_OTHER))


func _ready() -> void:
	name = "NpcVoices"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	apply_volume()
	if _len.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "voices.json"))
		_slot = float(d["slot"])
		_len = d["length"]
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.bus = "Voices"
		add_child(a)
		_flat.append(a)
		var b := AudioStreamPlayer3D.new()
		b.bus = "Voices"
		b.unit_size = 3.5
		b.max_db = DB + 3.0
		b.max_distance = 45.0
		b.panning_strength = 0.6
		b.attenuation_filter_cutoff_hz = 5000.0
		add_child(b)
		_near.append(b)
	Dialogue.line_started.connect(speak)
	Dialogue.line_finished.connect(hush)


func speak(speaker: String, text: String, _time := 0.0) -> void:
	hush()
	voice = voice_of(speaker)
	if voice == "":
		return
	_speaker = speaker
	if not _sheets.has(voice):
		_sheets[voice] = load(DIR + voice + ".wav")
	plan = plan_of(voice, text)
	_t = 0.0
	_at = 0
	_ends = [0.03, 0.03]                        # (whoever was speaking is cut off)


## When each syllable is said, which one, how high and how loud.
static func plan_of(v: String, text: String) -> Array:
	var out: Array = []
	var lens: Array = _len[v]
	var words := text.replace("<br>", " ").replace("\n", " ").replace("-", " ").split(" ", false)
	var loud := text.strip_edges().ends_with("!")
	var low := text.begins_with("...") or text.strip_edges().ends_with("...")
	var slip := 0.0
	if Game.has_flag("p3_mist"):
		slip = SLIP * (2.0 if Game.chapter_number() >= 10 else 1.0)
	var at := 0.05
	for wi in words.size():
		var w: String = words[wi]
		var bare := ""
		var h := 5381
		for c in w.to_lower():
			if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
				bare += c
				h = (h * 33 + c.unicode_at(0)) & 0xffffffff
		if bare == "":
			at += 0.15
			continue
		var down := 1.07 - 0.15 * float(wi) / maxf(1.0, words.size() - 1.0)        # a sentence goes down ...
		for k in clampi(roundi(bare.length() / LETTERS), 1, 4):
			var s: int = (h >> (k * 5)) % lens.size()
			var p := down + randf_range(-0.03, 0.03)
			if w.ends_with("?"):
				p *= 1.12                                                           # ... a question up
			if loud:
				p *= 1.09
			if low:
				p *= 0.95
			if randf() < slip:
				p *= 0.6
			out.append([at, s, p, (2.5 if loud else (-4.0 if low else 0.0)) + randf_range(-1.0, 1.0) - (0.0 if k == 0 else 1.5)])
			at += float(lens[s]) / p * (0.95 if low else 0.82)
		at += 0.05
		if w.right(1) in [",", ".", "?", "!", ":", ";"]:
			at += 0.24
			if at > LONGEST:
				break
		if at > LONGEST + 1.0:
			break
	return out


func hush() -> void:
	plan = []
	voice = ""
	for i in 2:
		_ends[i] = minf(_ends[i], _t + 0.03)


func _process(delta: float) -> void:
	_t += delta
	for i in 2:
		if _t >= _ends[i]:                          # the sheet holds the next syllable behind a gap of silence: stop in that gap
			if _flat[i].playing:
				_flat[i].stop()
			if _near[i].playing:
				_near[i].stop()
	if _at < plan.size() and _t >= float(plan[_at][0]):
		_say(plan[_at])
		_at += 1


func _say(e: Array) -> void:
	_turn = 1 - _turn
	said += 1
	var length := float(_len[voice][e[1]]) / float(e[2])
	_ends[_turn] = _t + length + 0.02 / float(e[2])
	var from: float = float(e[1]) * _slot
	var head := _head()
	if head.is_finite():
		var b := _near[_turn]
		_flat[_turn].stop()
		b.stream = _sheets[voice]
		b.global_position = head
		b.pitch_scale = e[2]
		b.volume_db = DB + float(e[3])
		b.play(from)
	else:
		var a := _flat[_turn]
		_near[_turn].stop()
		a.stream = _sheets[voice]
		a.pitch_scale = e[2]
		a.volume_db = DB + float(e[3])
		a.play(from)


## Where the mouth is, when the person stands somewhere in the world (INF: heard from nowhere in particular).
func _head() -> Vector3:
	if voice in FLAT:
		return Vector3.INF
	var w := get_tree().get_first_node_in_group("veil_world")
	var an = w.animators.get(_speaker) if w != null and "animators" in w else null
	if an == null or not is_instance_valid(an) or not (an as Node).is_inside_tree():
		return Vector3.INF
	var body := (an as Node).get_parent() as Node3D
	var cam := get_viewport().get_camera_3d()
	if body == null or cam == null or not body.is_visible_in_tree() or body.global_position.distance_to(cam.global_position) > 25.0:
		return Vector3.INF
	return body.global_position + Vector3(0, 1.55, 0)
