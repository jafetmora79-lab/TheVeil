class_name VeilMic
extends Node
## THE VEIL - the player's own microphone (Settings > Microphone, off until they turn it on). Only while they are out scavenging, in a hiding place, or looking at the settings, it measures HOW LOUD it is: `level` 0 .. 1, against the
## quiet of the room, which it learns by itself. Nothing is recorded, kept or sent anywhere, and nobody hears themselves (its bus is muted). Who makes use of it: hunt.gd (`_microphone`, `_nose`).
## A game with the sound on the loudspeakers would hear itself, so its own noise is taken off (`_own`).

const QUIET := 0.2                 ## more than that is heard by something that has its ear at the door
const LOUD := 0.35                 ## from here on it is a voice; 1 = a shout
static var level := 0.0
static var fake := -1.0            ## tests: this is the level
static var fake_alive := false     ## tests: a microphone is there
static var _it: VeilMic
static var _sound_at := -9.0       ## when something last came in at all (a missing, muted or forbidden microphone gives nothing but zeros)
var _mic: AudioStreamPlayer
var _capture: AudioEffectCapture
var _floor := -50.0
var _t := 0.0


static func wanted() -> bool:
	return bool(Game.settings.get("microphone", false))


## There is a microphone and it hears something: switched on, plugged in and allowed.
static func works() -> bool:
	if fake >= 0.0:
		return fake_alive and wanted()
	return wanted() and is_instance_valid(_it) and Time.get_ticks_msec() * 0.001 - _sound_at < 1.0


## Listen (or stop listening); called again and again by whoever needs it.
static func listen(who: Node, on: bool) -> void:
	if fake >= 0.0:
		level = fake if on else 0.0
		return
	if is_instance_valid(_it):
		if on:
			_it._idle = 0.0
		return
	if on and who.is_inside_tree():
		_it = VeilMic.new()
		_it.name = "VeilMic"
		_it.process_mode = Node.PROCESS_MODE_ALWAYS
		who.get_tree().root.add_child(_it)


var _idle := 0.0


func _ready() -> void:
	var b := AudioServer.get_bus_index("Microphone")
	if b < 0:
		b = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(b, "Microphone")
		AudioServer.set_bus_mute(b, true)
		AudioServer.add_bus_effect(b, AudioEffectCapture.new())
	_capture = AudioServer.get_bus_effect(b, 0) as AudioEffectCapture
	_capture.clear_buffer()
	_mic = AudioStreamPlayer.new()
	_mic.stream = AudioStreamMicrophone.new()
	_mic.bus = "Microphone"
	add_child(_mic)
	_mic.play()


func _process(delta: float) -> void:
	_idle += delta
	_t += delta
	if _idle > 0.5:                                       # nobody asks any more: the microphone is let go
		level = 0.0
		_it = null
		_mic.stop()
		queue_free()
		return
	var n := _capture.get_frames_available()
	if n < 256:
		return
	var sum := 0.0
	var before := 0.0
	var buf := _capture.get_buffer(n)
	for i in range(0, buf.size(), 2):
		var x := (buf[i].x + buf[i].y) * 0.5
		sum += (x - before) * (x - before) * 0.5 + x * x * 0.1          # (less of the hum of a room or a fan)
		before = x
	if sum > 0.0:
		_sound_at = Time.get_ticks_msec() * 0.001
	var db := linear_to_db(sqrt(sum / (buf.size() * 0.5)) + 0.00001)
	_floor = lerpf(_floor, db, 0.4) if _t < 0.4 else (lerpf(_floor, db, 0.2) if db < _floor else move_toward(_floor, db, delta * 1.5))
	_floor = clampf(_floor, -75.0, -32.0)
	var over := db - _floor - 6.0 - _own()
	var l := clampf(over / 34.0, 0.0, 1.0)
	level = maxf(l, level - delta * 4.0)


## What the game itself sounds like just now, as far as it may come back in from the loudspeakers.
func _own() -> float:
	return clampf((AudioServer.get_bus_peak_volume_left_db(0, 0) + 26.0) * 0.45, 0.0, 12.0)
