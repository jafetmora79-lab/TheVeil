extends RefCounted
class_name VeilCarSounds
## THE VEIL - what a car sounds like when somebody works on it or something hits it: recordings (Sfx banks wk_*, game/tools/make_work_audio.py); only the engine is made here.
##   VeilCarSounds.play("glass", at)   /   var p := VeilCarSounds.loop(node, "horn")   (free or stop it yourself)
const LOOPS := ["starter", "horn", "liquid"]
const BANK := {"skid": "wk_skid", "glass": "wk_glass", "click": "wk_click", "horn": "wk_horn", "liquid": "wk_liquid", "ratchet": "wk_ratchet", "metal": "wk_metal", "slam": "wk_slam", "hiss": "wk_hiss", "tick": "wk_tick", "thud": "wk_thud",
	"heave": "wk_heave", "creak": "wk_creak", "rattle": "wk_rattle"}
const LONG := {"starter": 1.2, "catch": 1.6}
static var _made := {}


static func stream(id: String) -> AudioStream:
	if BANK.has(id):
		return Sfx.bank(String(BANK[id]))
	if not _made.has(id):
		if not LONG.has(id):
			push_warning("[car_sounds] no such sound: " + id)
			return null
		var lp := [0.0, 0.0]                                    # (one-pole filters the waves share)
		_made[id] = Sfx._make(float(LONG[id]), func(t, i): return _wave(id, t, i, lp), id in LOOPS)
	return _made[id]


static func play(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var s := stream(id)
	return Sfx.play_stream_at(s, at, db, pitch, 8.0) if s else null


static func loop(parent: Node3D, id: String, db := 0.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(id)
	p.volume_db = db
	p.unit_size = 10.0
	parent.add_child(p)
	p.play()
	return p


static func _wave(id: String, t: float, i: int, lp: Array) -> float:
	var n: float = Sfx._noise(i)
	match id:
		"starter":                                               # the starter dragging the engine round: four labouring turns
			lp[0] = lerpf(lp[0], n, 0.25)
			var beat := fmod(t * (10.0 / 3.0), 1.0)
			return (sin(TAU * 92.0 * t + sin(TAU * 184.0 * t)) * 0.3 + lp[0] * 0.5) * (0.35 + 0.65 * pow(sin(PI * beat), 2.0))
		"catch":                                                 # it fires: a rush of explosions that settles into an idle
			lp[0] = lerpf(lp[0], n, 0.3)
			var hz := 24.0 + 46.0 * exp(-pow((t - 0.35) * 3.0, 2.0))
			return (pow(absf(sin(PI * hz * t)), 3.0) * 0.9 - 0.4 + lp[0] * 0.5) * minf(t * 14.0, 1.0) * (1.0 - smoothstep(1.2, 1.6, t))
	return 0.0
