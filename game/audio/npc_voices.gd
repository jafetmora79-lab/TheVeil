class_name VeilNpcVoices
extends Node
## The voices of the people: a language that is none, one voice per person, whole clauses at a time, as long as the ones that are written and with their . ? or ! (the same line always sounds the same).
## Sounds: game/audio/voices/<voice>.ogg + voices.json, made by game/tools/make_voices.py. The player's own lines (speaker "") are thoughts and stay silent.
## A new speaker: give them a voice in WHO (anybody not named there gets VOICE_OTHER). Volume: settings "voice_volume".

const WHO := {"Eddie": "eddie", "Marcus": "marcus", "Ruth": "ruth", "Sarah": "sarah", "Noah": "noah", "Survivor": "david", "Officer": "officer", "Frank": "officer",
	"Joan": "woman", "Lena": "woman", "Cashier": "clerk", "Neighbour": "man", "Shopper": "woman", "Passer-by": "man", "Radio": "radio", "Distant voice": "far"}
const VOICE_OTHER := "man"
const DIR := "res://game/audio/voices/"
const FLAT := ["radio", "far"]             ## heard from everywhere / from a loudspeaker, not from a person standing there
const DB := -10.0
const LONGEST := 3.6                       ## s: no new clause begins after this: a long line goes on in writing only
const PAUSE := 0.11                        ## s between two clauses
const SLIP := 0.07                         ## once the Veil is here: how often a clause comes out far too low (twice as often late in the story)

var said := 0                              ## tests: clauses spoken
var voice := ""                            ## who is speaking right now
var plan: Array = []                       ## [[time, clause, pitch, db], ...]
static var _book := {}                     ## voice -> [[from, length, syllables, "." "?" "!"], ...]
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
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(DIR + "voices.json"))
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
		_sheets[voice] = load(DIR + voice + ".ogg")
	plan = plan_of(voice, text)
	_t = 0.0
	_at = 0
	_ends = [0.03, 0.03]                        # (whoever was speaking is cut off)


static func syllables(t: String) -> int:
	var n := 0
	var was := false
	for c in t.to_lower():
		var v := c in "aeiouy0123456789"
		n += int(v and not was)
		was = v
	return maxi(n, 1)


## What is said and when: every clause of the line becomes one of the voice's, of about the same length and tone.
static func plan_of(v: String, text: String) -> Array:
	var out: Array = []
	var rows: Array = _book[v]
	var t := text.replace("<br>", " ").replace("\n", " ").replace(" - ", ", ").replace("...", "~")
	var slip := 0.0
	if Game.has_flag("p3_mist"):
		slip = SLIP * (2.0 if Game.chapter_number() >= 10 else 1.0)
	var at := 0.04
	var part := ""
	var last := -1
	for i in t.length() + 1:
		var c := t[i] if i < t.length() else "."
		if not c in [".", ",", "?", "!", ";", ":", "~"]:
			part += c
			continue
		var heard := part.to_lower().strip_edges()
		part = ""
		if not RegEx.create_from_string("[a-z0-9]").search(heard):
			at += 0.2 if c == "~" and i > 0 else 0.0                             # (a silence that is written is a silence)
			continue
		var want := c if c in ["?", "!"] else "."
		var left := syllables(heard)
		while left > 0 and at < LONGEST:
			var n := mini(left, 10)
			left -= n
			var best := 99
			var fits: Array = []
			for k in rows.size():
				if rows[k][3] != (want if left <= 0 else ".") or k == last:
					continue
				var off := absi(int(rows[k][2]) - n)
				if off < best:
					best = off
					fits = []
				if off == best:
					fits.append(k)
			last = fits[absi((heard + str(left)).hash()) % fits.size()]
			var low := c == "~"
			var p := randf_range(0.985, 1.02) * (0.96 if low else 1.0)
			if randf() < slip:
				p *= 0.74
			out.append([at, last, p, -4.0 if low else (1.5 if want == "!" else 0.0)])
			at += float(rows[last][1]) / p + PAUSE + (0.16 if low else 0.0)
		if at >= LONGEST:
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
		if _t >= _ends[i]:                          # the sheet holds the next clause behind a gap of silence: stop in that gap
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
	var row: Array = _book[voice][e[1]]
	_ends[_turn] = _t + (float(row[1]) + 0.02) / float(e[2])
	var from: float = row[0]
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
