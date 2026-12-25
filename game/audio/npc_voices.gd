class_name VeilNpcVoices
extends Node
## The voices of the people, taken over from the owner's game "Worth a Fortune" (they like those): every person has six soft nonsense syllables of their own, and one of them sounds every few letters while the line types
## itself out, at that person's pace, with a breath at commas and full stops. The player's own lines (speaker "") are thoughts and stay silent.
## Sounds: game/audio/voices/<voice>_0..5.wav, unchanged from there (repository Second-Hand, tools/make_polish_audio.py; how they are played: scripts/sound.gd and shop_ui.gd::_babble).
## A new speaker: give them a voice in WHO (anybody not named there gets VOICE_OTHER). Volume: settings "voice_volume".

const WHO := {"Eddie": "youngman", "Marcus": "sheriff", "Ruth": "widow", "Sarah": "craftswoman", "Noah": "kid", "Survivor": "hiker", "Officer": "trapper", "Frank": "mercer",
	"Joan": "collector", "Lena": "collector", "Cashier": "peddler", "Neighbour": "mercer", "Shopper": "decorator", "Passer-by": "drifter", "Radio": "collector_b", "Distant voice": "robber"}
const VOICE_OTHER := "drifter"
const DIR := "res://game/audio/voices/"
const FLAT := ["Radio", "Distant voice"]   ## heard from everywhere / from a loudspeaker, not from a person standing there
const SYLLABLES := 6
## How each voice talks: [letters between two syllables, how far the pitch wanders].
const SPEECH := {"trapper": [6, 0.04], "collector": [5, 0.025], "widow": [5, 0.04], "kid": [3, 0.09], "drifter": [4, 0.03], "collector_b": [5, 0.03], "decorator": [4, 0.07], "sheriff": [5, 0.025],
	"mercer": [5, 0.02], "hiker": [4, 0.06], "peddler": [3, 0.09], "craftswoman": [4, 0.035], "oldwoman": [6, 0.05], "youngman": [3, 0.06], "robber": [3, 0.03]}
const DB := -7.0
const CPS := 48.0                          ## letters a second, as the subtitle types itself out (hud.gd::REVEAL_CPS); in a rushed line at most CPS_MAX
const CPS_MAX := 60.0
const SLIP := 0.02                         ## once the Veil is here: how often a syllable comes out far too low (twice as often late in the story)

var said := 0                              ## tests: syllables spoken
var voice := ""                            ## who is speaking right now
var plan: Array = []                       ## [[time, syllable, pitch, db], ...]
static var _sheets := {}
var _t := 0.0
var _at := 0
var _speaker := ""
var _flat: AudioStreamPlayer
var _near: AudioStreamPlayer3D


static func bus() -> void:
	if AudioServer.get_bus_index("Voices") >= 0:
		return
	var i := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(i, "Voices")
	AudioServer.set_bus_send(i, "Master")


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
	_flat = AudioStreamPlayer.new()
	_flat.bus = "Voices"
	add_child(_flat)
	_near = AudioStreamPlayer3D.new()
	_near.bus = "Voices"
	_near.unit_size = 3.5
	_near.max_db = DB + 3.0
	_near.max_distance = 45.0
	_near.panning_strength = 0.6
	_near.attenuation_filter_cutoff_hz = 5000.0
	add_child(_near)
	Dialogue.line_started.connect(speak)
	Dialogue.line_finished.connect(hush)


func speak(speaker: String, text: String, time := 0.0) -> void:
	hush()
	voice = voice_of(speaker)
	if voice == "":
		return
	_speaker = speaker
	plan = plan_of(voice, text, time)
	_t = 0.0
	_at = 0


## What is said and when: a syllable every few letters, none just past a stop.
static func plan_of(v: String, text: String, time := 0.0) -> Array:
	var out: Array = []
	var t := text.replace("<br>", " ").replace("\n", " ").strip_edges()
	var cps := clampf(t.length() / maxf(0.6 * time, 0.2), CPS, CPS_MAX) if time > 0.0 else CPS
	var pace: int = SPEECH[v][0]
	var wander: float = SPEECH[v][1]
	var mood := [1.1, 0.5] if t.ends_with("!") else ([0.97, -0.5] if "..." in t else [1.0, 0.0])
	var slip := 0.0
	if Game.has_flag("p3_mist"):
		slip = SLIP * (2.0 if Game.chapter_number() >= 10 else 1.0)
	var first := RegEx.create_from_string("[A-Za-z0-9]").search(t)
	if first == null:
		return out
	var last := -1
	var before := -20                       # (the first syllable with the first letter)
	for i in t.length():
		if i < before + pace or i < first.get_start():
			continue
		var stop := false
		for back in 7:
			var k := i - back
			if k >= first.get_start() and (t[k] in ".?!" or (back < 4 and t[k] in ",;:")):
				stop = true
		if stop:
			continue
		before = i
		var n := randi() % SYLLABLES
		if n == last:
			n = (n + 1) % SYLLABLES                # never the same one twice running
		last = n
		out.append([i / cps, n, float(mood[0]) * randf_range(1.0 - wander, 1.0 + wander) * (0.7 if randf() < slip else 1.0), float(mood[1])])
	return out


func hush() -> void:
	plan = []
	voice = ""
	if _flat != null:
		_flat.stop()
		_near.stop()


func _process(delta: float) -> void:
	_t += delta
	while _at < plan.size() and _t >= float(plan[_at][0]):
		if _at == plan.size() - 1 or _t < float(plan[_at + 1][0]):          # (after a hitch: only the latest)
			_say(plan[_at])
		_at += 1


static func sheet(v: String, n: int) -> AudioStream:
	var id := "%s_%d" % [v, n]
	if not _sheets.has(id):
		_sheets[id] = load(DIR + id + ".wav")
	return _sheets[id]


func _say(e: Array) -> void:
	said += 1
	var head := _head()
	var p: Node = _near if head.is_finite() else _flat
	if head.is_finite():
		_near.global_position = head
	p.stream = sheet(voice, e[1])
	p.pitch_scale = e[2]
	p.volume_db = DB + float(e[3])
	p.play()
	var w := get_tree().get_first_node_in_group("veil_world")
	var f = w.faces.get(_speaker) if w != null and "faces" in w else null
	if f != null and is_instance_valid(f) and f.has_method("syllable"):
		f.syllable(randf_range(0.55, 1.0) + maxf(float(e[3]), 0.0) * 0.5)


## Where the mouth is, when the person stands somewhere in the world (INF: heard from nowhere in particular).
func _head() -> Vector3:
	if _speaker in FLAT:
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
