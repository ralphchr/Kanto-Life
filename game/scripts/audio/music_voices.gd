class_name MusicVoices
extends RefCounted
## The instruments of the game's music (16 kHz mono). Every voice returns the finished samples of ONE note;
## MusicSynth places them in time, adds chorus and a small room reverb. No recordings: plucked strings are
## Karplus-Strong, mallets and bells are modal (a few decaying sine partials), the rest is sines and noise.

const RATE: int = 16000

# instrument ids
const BANDURRIA: int = 0  # bright rondalla pluck (Karplus-Strong)
const GUITAR: int = 1  # warm nylon pluck
const UKE: int = 2  # one string of a ukulele strum (short, soft)
const PIZZ: int = 3  # pizzicato (damped Karplus-Strong)
const MARIMBA: int = 4
const KALIMBA: int = 5
const BASS: int = 6  # warm round bass
const BELL: int = 7  # glockenspiel-like bell
const SOFTBELL: int = 8  # muted, slow-attack bell for the night
const PAD: int = 9  # airy pad
const GONG: int = 10  # kulintang-flavoured gong accent
const SHAKER: int = 11
const WOOD: int = 12  # woodblock
const KICK: int = 13  # soft thump
const RIM: int = 14  # soft rim tick
const SLEIGH: int = 15  # a small cluster of sleigh bells (a quick jingle)
const COUNT: int = 16

# per instrument [dry gain, reverb send, chorus send]
const MIX: Array = [
	[0.60, 0.20, 0.35],  # BANDURRIA
	[0.55, 0.15, 0.45],  # GUITAR
	[0.40, 0.12, 0.40],  # UKE
	[0.55, 0.10, 0.0],  # PIZZ
	[0.55, 0.22, 0.0],  # MARIMBA
	[0.50, 0.30, 0.0],  # KALIMBA
	[0.85, 0.0, 0.0],  # BASS
	[0.32, 0.40, 0.0],  # BELL
	[0.45, 0.45, 0.0],  # SOFTBELL
	[0.30, 0.35, 0.60],  # PAD
	[0.40, 0.45, 0.0],  # GONG
	[0.20, 0.08, 0.0],  # SHAKER
	[0.35, 0.10, 0.0],  # WOOD
	[0.70, 0.02, 0.0],  # KICK
	[0.22, 0.12, 0.0],  # RIM
	[0.26, 0.22, 0.0],  # SLEIGH
]


## One note of instrument `inst`. midi = pitch (percussion mostly ignores it), dur = written length in seconds.
static func note(inst: int, midi: float, dur: float, vel: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out: PackedFloat32Array = _note(inst, midi, dur, vel, rng)
	for i: int in range(mini(12, out.size())):  # a 0.75 ms ramp so no pluck or hit starts with a click
		out[i] *= float(i) / 12.0
	return out


static func _note(inst: int, midi: float, dur: float, vel: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var f: float = 440.0 * pow(2.0, (midi - 69.0) / 12.0)
	match inst:
		BANDURRIA:
			return _ks(f, clampf(dur + 0.25, 0.3, 1.1), vel, 0.9, 0.55, rng)
		GUITAR:
			return _ks(f, clampf(dur + 0.4, 0.4, 1.8), vel, 1.6, 0.32, rng)
		UKE:
			return _ks(f, clampf(dur + 0.1, 0.25, 0.7), vel, 0.55, 0.40, rng)
		PIZZ:
			return _ks(f, clampf(dur, 0.12, 0.3), vel, 0.2, 0.30, rng)
		MARIMBA:
			return _modal(f, clampf(dur + 0.1, 0.25, 0.7), vel, [1.0, 3.99, 9.9], [1.0, 0.35, 0.12], [0.5, 0.14, 0.05], 0.003)
		KALIMBA:
			return _modal(f, clampf(dur + 0.4, 0.5, 1.2), vel, [1.0, 5.4, 11.6], [1.0, 0.22, 0.05], [0.85, 0.18, 0.05], 0.002)
		BASS:
			return _bass(f, clampf(dur, 0.12, 1.2), vel)
		BELL:
			return _modal(f, clampf(dur + 0.6, 0.8, 1.6), vel, [1.0, 2.76, 5.4, 8.93], [1.0, 0.5, 0.25, 0.12], [1.2, 0.7, 0.35, 0.2], 0.002)
		SOFTBELL:
			return _modal(f, clampf(dur + 1.0, 1.2, 2.6), vel, [1.0, 2.0, 3.01], [1.0, 0.3, 0.1], [1.6, 0.6, 0.25], 0.018)
		PAD:
			return _pad(f, dur, vel)
		GONG:
			return _modal(f, 2.4, vel, [1.0, 1.47, 2.09, 2.54, 3.2], [1.0, 0.6, 0.5, 0.35, 0.25], [2.4, 1.9, 1.4, 1.0, 0.6], 0.004)
		SHAKER:
			return _noise_hit(0.09, vel, 0.008, 0.035, 1.0, rng)
		WOOD:
			return _wood(f, vel)
		KICK:
			return _kick(vel)
		RIM:
			return _noise_hit(0.07, vel, 0.002, 0.02, 0.55, rng)
		SLEIGH:
			# three small bells a little out of tune with each other, then a hiss of the shaking
			var jingle: PackedFloat32Array = _modal(3050.0, 0.3, vel, [1.0, 1.28, 1.63], [0.8, 0.6, 0.5], [0.16, 0.12, 0.09], 0.0015)
			var hiss: PackedFloat32Array = _noise_hit(0.1, vel * 0.5, 0.004, 0.03, 1.0, rng)
			for k: int in range(mini(hiss.size(), jingle.size())):
				jingle[k] += hiss[k]
			return jingle
	return PackedFloat32Array()


# Karplus-Strong string: a noise burst circulating in a delay line with a lowpass; t60 = ring time to -60 dB.
static func _ks(f: float, ring: float, vel: float, t60: float, bright: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var count: int = int(ring * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	# loop delay = n - 0.5 (the 2-point average of the oldest two samples) + frac (allpass) must equal one period.
	# frac stays in 0.5..1.5, where a first-order allpass is accurate and stable.
	var d: float = float(RATE) / f + 0.5
	var n: int = maxi(int(d - 0.5), 3)
	var frac: float = d - n
	var ap: float = (1.0 - frac) / (1.0 + frac)
	var g: float = pow(10.0, -3.0 / (t60 * f))
	var line: PackedFloat32Array = PackedFloat32Array()
	line.resize(n)
	var lp: float = 0.0
	var peak: float = 0.0001
	for i: int in range(n):
		lp += (rng.randf_range(-1.0, 1.0) - lp) * bright
		line[i] = lp
		peak = maxf(peak, absf(lp))
	var scale: float = vel / peak
	for i: int in range(n):
		line[i] *= scale
	var p: int = 0
	var ax: float = 0.0
	var ay: float = 0.0
	for k: int in range(count):
		var cur: float = line[p]
		var q: int = p + 1
		if q == n:
			q = 0
		var avg: float = (cur + line[q]) * 0.5 * g
		var y: float = ap * (avg - ay) + ax
		ax = avg
		ay = y
		line[p] = y
		out[k] = cur
		p = q
	return _fade_end(out, 0.02)


# Mallet / bell: a few decaying sine partials. ratios/amps/t60s are per partial.
static func _modal(f: float, ring: float, vel: float, ratios: Array, amps: Array, t60s: Array, attack: float) -> PackedFloat32Array:
	var count: int = int(ring * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var att: int = maxi(int(attack * RATE), 2)
	for pi: int in range(ratios.size()):
		var fr: float = f * float(ratios[pi])
		if fr > 7000.0:
			continue
		var w: float = TAU * fr / RATE
		var decay: float = pow(10.0, -3.0 / (float(t60s[pi]) * RATE))
		var env: float = float(amps[pi]) * vel
		for k: int in range(count):
			var a: float = minf(float(k) / att, 1.0)
			out[k] += sin(w * k) * env * a
			env *= decay
	return _fade_end(out, 0.03)


# Warm bass: a sine with a little 2nd/3rd harmonic that fades quickly (a soft "thum").
static func _bass(f: float, dur: float, vel: float) -> PackedFloat32Array:
	var count: int = int((dur + 0.08) * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var w: float = TAU * f / RATE
	var hold: int = int(dur * RATE)
	for k: int in range(count):
		var t: float = float(k) / RATE
		var e: float = minf(t / 0.006, 1.0) * exp(-t * 2.2)
		if k > hold:
			e *= maxf(0.0, 1.0 - float(k - hold) / (0.08 * RATE))
		var h: float = exp(-t * 9.0)
		out[k] = (sin(w * k) + 0.45 * h * sin(2.0 * w * k) + 0.2 * h * sin(3.0 * w * k)) * e * vel * 0.8
	return out


# Airy pad: two slightly detuned sines per note + a quiet octave, slow attack and release, a gentle breath.
static func _pad(f: float, dur: float, vel: float) -> PackedFloat32Array:
	var rel: float = 0.7
	var count: int = int((dur + rel) * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var w1: float = TAU * f * 0.997 / RATE
	var w2: float = TAU * f * 1.003 / RATE
	var att: float = minf(0.5, dur * 0.4)
	var hold: float = dur
	for k: int in range(count):
		var t: float = float(k) / RATE
		var e: float = minf(t / att, 1.0)
		if t > hold:
			e *= maxf(0.0, 1.0 - (t - hold) / rel)
		e *= 0.85 + 0.15 * sin(TAU * 0.3 * t)
		out[k] = (sin(w1 * k) + sin(w2 * k) + 0.18 * sin(2.0 * w1 * k)) * 0.5 * e * vel
	return out


# Shaker / rim tick: highpassed noise with an attack and an exponential decay. bright 1.0 = pure hiss, lower = rounder.
static func _noise_hit(ring: float, vel: float, attack: float, tau: float, bright: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var count: int = int(ring * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var prev: float = 0.0
	var lp: float = 0.0
	for k: int in range(count):
		var t: float = float(k) / RATE
		var x: float = rng.randf_range(-1.0, 1.0)
		var hp: float = x - prev  # first-difference highpass
		prev = x
		lp += (hp - lp) * (0.35 + 0.65 * bright)
		out[k] = lp * minf(t / attack, 1.0) * exp(-t / tau) * vel * 0.8
	return _fade_end(out, 0.01)


# Woodblock: two quick-decaying hollow modes plus a tiny click. midi sets the pitch (use ~ 76..84).
static func _wood(f: float, vel: float) -> PackedFloat32Array:
	var count: int = int(0.11 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var w1: float = TAU * f / RATE
	var w2: float = TAU * f * 1.51 / RATE
	for k: int in range(count):
		var t: float = float(k) / RATE
		out[k] = (sin(w1 * k) * exp(-t / 0.022) + 0.5 * sin(w2 * k) * exp(-t / 0.011)) * vel * minf(t / 0.0008, 1.0)
	return _fade_end(out, 0.01)


# Soft thump: a sine that falls from 130 Hz to 52 Hz.
static func _kick(vel: float) -> PackedFloat32Array:
	var count: int = int(0.2 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	var phase: float = 0.0
	for k: int in range(count):
		var t: float = float(k) / RATE
		phase += TAU * (52.0 + 78.0 * exp(-t * 28.0)) / RATE
		out[k] = sin(phase) * exp(-t * 17.0) * vel * minf(t / 0.002, 1.0)
	return _fade_end(out, 0.02)


static func _fade_end(out: PackedFloat32Array, secs: float) -> PackedFloat32Array:
	var n: int = out.size()
	var m: int = mini(int(secs * RATE), n)
	for i: int in range(m):
		out[n - 1 - i] *= float(i) / m
	return out
