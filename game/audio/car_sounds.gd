extends RefCounted
class_name VeilCarSounds
## THE VEIL - what a car sounds like when somebody works on it or something hits it: made here (no samples), each one the first time it is asked for.
##   VeilCarSounds.play("glass", at)   /   var p := VeilCarSounds.loop(node, "horn")   (free or stop it yourself)
const LOOPS := ["starter", "horn", "liquid"]
const LONG := {"skid": 1.2, "glass": 0.9, "starter": 1.2, "click": 0.12, "catch": 1.6, "horn": 1.0, "liquid": 1.4, "ratchet": 0.13, "metal": 0.5, "slam": 0.8, "hiss": 1.6, "tick": 0.1, "thud": 0.5}
static var _made := {}


static func stream(id: String) -> AudioStreamWAV:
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
		"skid":                                                  # locked tyres on wet tar: a rough band of noise that shudders
			lp[0] = lerpf(lp[0], n, 0.35)
			lp[1] = lerpf(lp[1], lp[0], 0.08)
			return clampf((lp[0] - lp[1]) * 1.3 * (0.75 + 0.25 * sin(t * 210.0)), -1.0, 1.0) * minf(t * 30.0, 1.0) * pow(1.0 - t / 1.2, 0.6)
		"glass":                                                 # laminated glass going: one hard crack, then splinters
			var s := n * exp(-t * 60.0)
			for k in 7:
				var at := 0.03 + 0.09 * k + 0.02 * sin(k * 7.0)
				if t > at:
					s += (n * 0.35 + sin(TAU * (2300.0 + 610.0 * k) * t) * 0.12) * exp(-(t - at) * 90.0)
			return s * 0.8
		"starter":                                               # the starter dragging the engine round: four labouring turns
			lp[0] = lerpf(lp[0], n, 0.25)
			var beat := fmod(t * (10.0 / 3.0), 1.0)
			return (sin(TAU * 92.0 * t + sin(TAU * 184.0 * t)) * 0.3 + lp[0] * 0.5) * (0.35 + 0.65 * pow(sin(PI * beat), 2.0))
		"click":
			return (n * 0.5 + sin(TAU * 1400.0 * t) * 0.3) * exp(-t * 110.0)
		"catch":                                                 # it fires: a rush of explosions that settles into an idle
			lp[0] = lerpf(lp[0], n, 0.3)
			var hz := 24.0 + 46.0 * exp(-pow((t - 0.35) * 3.0, 2.0))
			return (pow(absf(sin(PI * hz * t)), 3.0) * 0.9 - 0.4 + lp[0] * 0.5) * minf(t * 14.0, 1.0) * (1.0 - smoothstep(1.2, 1.6, t))
		"horn":                                                  # two notes against each other, buzzing (it goes on and on)
			var s1 := signf(sin(TAU * 370.0 * t)) * 0.22 + sin(TAU * 740.0 * t) * 0.1
			return s1 + signf(sin(TAU * 440.0 * t)) * 0.2 + sin(TAU * 1320.0 * t) * 0.06
		"liquid":                                                # poured down a pipe
			lp[0] = lerpf(lp[0], n, 0.22)
			var b := 0.5 + 0.5 * sin(TAU * 5.0 * t) * sin(TAU * 10.0 / 1.4 * t)
			return lp[0] * 0.45 * (0.5 + b) + sin(TAU * (260.0 + 70.0 * b) * t) * 0.05 * b
		"ratchet":
			return (n * 0.6 * exp(-t * 120.0)) + (n * 0.4 * exp(-(t - 0.05) * 130.0) if t > 0.05 else 0.0) + sin(TAU * 900.0 * t) * 0.1 * exp(-t * 70.0)
		"metal":                                                 # a stiff thing giving a little
			return (sin(TAU * 510.0 * t) * 0.2 + sin(TAU * 1130.0 * t) * 0.12 + n * 0.3) * absf(sin(t * 95.0)) * exp(-t * 7.0)
		"slam":                                                  # 100 kg on a bonnet: the sheet metal booms and buckles
			return ((n * 0.9 * exp(-t * 34.0)) + sin(TAU * 74.0 * t) * 0.8 * exp(-t * 13.0) + (sin(TAU * 203.0 * t) * 0.3 + sin(TAU * 337.0 * t) * 0.2 + sin(TAU * 641.0 * t) * 0.12) * exp(-t * 9.0)) * minf(t * 500.0, 1.0)
		"hiss":
			return n * 0.22 * minf(t * 10.0, 1.0) * pow(1.0 - t / 1.6, 1.5)
		"tick":
			return (sin(TAU * 2100.0 * t) * 0.3 + n * 0.1) * exp(-t * 90.0)
		"thud":
			lp[0] = lerpf(lp[0], n, 0.12)
			return (lp[0] * 1.6 + sin(TAU * 64.0 * t) * 0.6) * exp(-t * 14.0) * minf(t * 300.0, 1.0)
	return 0.0
