class_name SfxVoices
extends RefCounted
## Reusable sound-building blocks for the SFX bank (no Godot nodes, no audio server, just float buffers).
## Every function ADDS into a mono buffer `b` at time `t0` (seconds) at the sample rate in `sr`.
## Amplitudes are rough linear levels; SfxVoices.finish() normalizes the whole sound to its loudness target.
## Everything uses the seeded `rng`, so a sound is identical on every run.

static var sr: float = 22050.0
static var rng: RandomNumberGenerator = RandomNumberGenerator.new()

const LIMIT: float = 0.875  # about -1.2 dBFS peak ceiling
const _ATTACK: float = 0.0012  # every voice fades in over >= 1 ms, so nothing clicks

## Vowel formants (F1, F2, F3 in Hz).
const VOWELS: Dictionary = {
	&"a": [800.0, 1150.0, 2800.0], &"e": [450.0, 1750.0, 2600.0], &"i": [300.0, 2200.0, 3000.0],
	&"o": [480.0, 850.0, 2800.0], &"u": [330.0, 750.0, 2600.0],
}


static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


static func buf(seconds: float) -> PackedFloat32Array:
	var b: PackedFloat32Array = PackedFloat32Array()
	b.resize(maxi(int(seconds * sr), 1))
	return b


## Adds src into b starting at t0.
static func mix(b: PackedFloat32Array, src: PackedFloat32Array, t0: float, gain: float = 1.0) -> void:
	var i0: int = int(t0 * sr)
	for i: int in range(mini(src.size(), b.size() - i0)):
		b[i0 + i] += src[i] * gain


## Resonant body (wood, metal, plastic, bells): a sum of exponentially decaying sines.
static func modal(b: PackedFloat32Array, t0: float, freqs: PackedFloat32Array, gains: PackedFloat32Array, decays: PackedFloat32Array, amp: float) -> void:
	var i0: int = int(t0 * sr)
	var na: int = maxi(int(_ATTACK * sr), 2)
	for p: int in range(freqs.size()):
		var w: float = TAU * freqs[p] / sr
		var k: float = exp(-1.0 / (decays[p] * sr))
		var c: float = cos(w) * k
		var s: float = sin(w) * k
		var n: int = mini(int(decays[p] * 7.0 * sr), b.size() - i0)
		var x: float = 1.0
		var y: float = 0.0
		var g: float = amp * gains[p]
		for i: int in range(n):
			var nx: float = x * c - y * s
			y = x * s + y * c
			x = nx
			b[i0 + i] += y * g * (float(i) / na if i < na else 1.0)


## Metal-ish bell (additive, inharmonic partials). decay = time constant of the fundamental.
static func ding(b: PackedFloat32Array, t0: float, f: float, amp: float, decay: float) -> void:
	modal(b, t0, PackedFloat32Array([f, f * 2.76, f * 5.4, f * 8.93]), PackedFloat32Array([1.0, 0.45, 0.2, 0.08]),
		PackedFloat32Array([decay, decay * 0.55, decay * 0.3, decay * 0.15]), amp)


## FM bell: carrier f, modulator f*ratio, the modulation index dies away faster than the tone (bright strike, soft ring).
static func fm_bell(b: PackedFloat32Array, t0: float, f: float, amp: float, decay: float, ratio: float = 1.41, index: float = 2.4) -> void:
	var i0: int = int(t0 * sr)
	var n: int = mini(int(decay * 5.5 * sr), b.size() - i0)
	var k: float = exp(-1.0 / (decay * sr))
	var ki: float = exp(-1.0 / (decay * 0.3 * sr))
	var env: float = 1.0
	var idx: float = index
	var wc: float = TAU * f / sr
	var wm: float = wc * ratio
	var na: int = maxi(int(_ATTACK * sr), 2)
	for i: int in range(n):
		b[i0 + i] += sin(wc * i + idx * sin(wm * i)) * env * amp * (float(i) / na if i < na else minf(float(n - i) / na, 1.0))
		env *= k
		idx *= ki


## Karplus-Strong plucked string. decay ~ seconds to fade; bright 0..1 (lowpass of the initial burst).
static func pluck(b: PackedFloat32Array, t0: float, f: float, amp: float, decay: float, bright: float = 0.6) -> void:
	var i0: int = int(t0 * sr)
	var nd: int = maxi(int(sr / f), 2)
	var line: PackedFloat32Array = PackedFloat32Array()
	line.resize(nd)
	var lp: float = 0.0
	for i: int in range(nd):
		lp += bright * ((rng.randf() * 2.0 - 1.0) - lp)
		line[i] = lp * 2.0
	var loss: float = exp(-1.0 / (decay * f))
	var n: int = mini(int(decay * 5.0 * sr), b.size() - i0)
	var idx: int = 0
	var na: int = maxi(int(_ATTACK * sr), 2)
	for i: int in range(n):
		var nxt: int = idx + 1 if idx + 1 < nd else 0
		var y: float = 0.5 * (line[idx] + line[nxt]) * loss
		line[idx] = y
		idx = nxt
		b[i0 + i] += y * amp * (float(i) / na if i < na else 1.0)


## Band-passed noise (biquad, constant peak gain) with a swept center fc0 -> fc1. Output level is about `amp` rms before the envelope.
## shape: 0 = attack then exponential decay (dec = time constant), 1 = smooth hump over `dur`.
static func bandnoise(b: PackedFloat32Array, t0: float, dur: float, amp: float, fc0: float, fc1: float, q: float, att: float, dec: float, shape: int = 0) -> void:
	var i0: int = int(t0 * sr)
	var total: int = int(dur * sr)
	var n: int = mini(total, b.size() - i0)
	var xa: float = 0.0  # x[n-1]
	var xb: float = 0.0  # x[n-2]
	var y1: float = 0.0
	var y2: float = 0.0
	var k0: float = 0.0  # b0 = -b2
	var c1: float = 0.0  # a1
	var c2: float = 0.0  # a2
	var norm: float = 1.0
	var k: float = exp(-1.0 / (maxf(dec, 0.0005) * sr))
	var env: float = 1.0
	var na: int = maxi(int(maxf(att, _ATTACK) * sr), 2)
	var nr: int = maxi(int(0.002 * sr), 2)
	for i: int in range(n):
		if i % 16 == 0:
			var fc: float = minf(lerpf(fc0, fc1, float(i) / maxf(total, 1)), sr * 0.45)
			var w0: float = TAU * fc / sr
			var alpha: float = sin(w0) / (2.0 * q)
			var a0: float = 1.0 + alpha
			k0 = alpha / a0
			c1 = -2.0 * cos(w0) / a0
			c2 = (1.0 - alpha) / a0
			norm = sqrt(3.0 * q * sr / (PI * fc))
		var x: float = rng.randf() * 2.0 - 1.0
		var y: float = k0 * (x - xb) - c1 * y1 - c2 * y2
		xb = xa
		xa = x
		y2 = y1
		y1 = y
		var g: float
		if shape == 1:
			g = sin(PI * float(i) / total)
		else:
			g = env
			env *= k
		if i < na:
			g *= float(i) / na
		if i > total - nr:
			g *= float(total - i) / nr
		b[i0 + i] += y * norm * amp * g


## A sung or murmured vowel: voiced saw (f0a -> f0b Hz, with vibrato) or noise (f0a <= 0) through three formant filters.
static func vowel(b: PackedFloat32Array, t0: float, dur: float, amp: float, f0a: float, f0b: float, v: StringName, att: float = 0.03, rel: float = 0.05, vib_hz: float = 5.5, vib: float = 0.012, breath: float = 0.05, shift: float = 1.0, q: float = 7.0) -> void:
	var i0: int = int(t0 * sr)
	var total: int = int(dur * sr)
	var n: int = mini(total, b.size() - i0)
	var fm: Array = VOWELS[v]
	var fs: PackedFloat32Array = PackedFloat32Array()
	for k: int in range(3):
		fs.append(2.0 * sin(PI * minf(float(fm[k]) * shift, sr * 0.3) / sr))
	var q1: float = 1.0 / q
	var l1: float = 0.0
	var b1: float = 0.0
	var l2: float = 0.0
	var b2: float = 0.0
	var l3: float = 0.0
	var b3: float = 0.0
	var ph: float = 0.0
	var na: int = maxi(int(att * sr), 2)
	var nr: int = maxi(int(rel * sr), 2)
	for i: int in range(n):
		var t: float = float(i) / sr
		var x: float
		if f0a > 0.0:
			var f0: float = lerpf(f0a, f0b, float(i) / total) * (1.0 + vib * sin(TAU * vib_hz * t) * minf(t / 0.2, 1.0))
			ph += f0 / sr
			ph -= floorf(ph)
			x = (2.0 * ph - 1.0) * 0.6 + (rng.randf() * 2.0 - 1.0) * breath
		else:
			x = rng.randf() * 2.0 - 1.0
		l1 += fs[0] * b1
		var h1: float = x - l1 - q1 * b1
		b1 += fs[0] * h1
		l2 += fs[1] * b2
		var h2: float = x - l2 - q1 * b2
		b2 += fs[1] * h2
		l3 += fs[2] * b3
		var h3: float = x - l3 - q1 * b3
		b3 += fs[2] * h3
		var g: float = 1.0
		if i < na:
			g = float(i) / na
		elif i > total - nr:
			g = float(total - i) / nr
		b[i0 + i] += (b1 + b2 * 0.7 + b3 * 0.35) * 0.35 * amp * g


## Brass-like tone: two detuned saws through a resonant low-pass whose cutoff moves (a "wah").
## wob_hz > 0 wobbles the cutoff and adds vibrato; otherwise the cutoff opens and closes once over the note.
static func brass(b: PackedFloat32Array, t0: float, dur: float, amp: float, f0a: float, f0b: float, cut_lo: float, cut_hi: float, wob_hz: float = 0.0, vib: float = 0.0, q: float = 2.2) -> void:
	var i0: int = int(t0 * sr)
	var total: int = int(dur * sr)
	var n: int = mini(total, b.size() - i0)
	var q1: float = 1.0 / q
	var low: float = 0.0
	var band: float = 0.0
	var p1: float = 0.0
	var p2: float = 0.0
	var na: int = int(0.03 * sr)
	var nr: int = int(minf(0.08, dur * 0.4) * sr)
	var f: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / total
		var t: float = float(i) / sr
		if i % 8 == 0:
			var m: float = 0.5 + 0.5 * sin(TAU * wob_hz * t - PI * 0.5) if wob_hz > 0.0 else sin(PI * u)
			f = 2.0 * sin(PI * minf(lerpf(cut_lo, cut_hi, m), sr * 0.28) / sr)
		var f0: float = f0a * pow(f0b / f0a, u) * (1.0 + vib * sin(TAU * 5.6 * t))
		f0 *= 1.0 - 0.03 * exp(-t / 0.04)  # lip scoop up into the note
		p1 += f0 / sr
		p1 -= floorf(p1)
		p2 += f0 * 1.005 / sr
		p2 -= floorf(p2)
		var x: float = (p1 + p2) - 1.0
		low += f * band
		var high: float = x - low - q1 * band
		band += f * high
		var g: float = 1.0
		if i < na:
			g = float(i) / na
		elif i > total - nr:
			g = float(total - i) / nr
		b[i0 + i] += low * amp * g


## Short bird chirp: a sine whose pitch glides f0 -> f1 with a bend, plus a quiet 2nd harmonic.
static func chirp(b: PackedFloat32Array, t0: float, dur: float, amp: float, f0: float, f1: float, bend: float = 0.0) -> void:
	var i0: int = int(t0 * sr)
	var total: int = int(dur * sr)
	var n: int = mini(total, b.size() - i0)
	var ph: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / total
		var f: float = lerpf(f0, f1, u) * (1.0 + bend * sin(PI * u))
		ph += TAU * f / sr
		var g: float = sin(PI * u)
		b[i0 + i] += (sin(ph) + 0.25 * sin(2.0 * ph)) * g * g * amp


## Simple one-pole low-pass in place (a: 0..1, bigger = brighter; cutoff about a * sr / 6.28 for small a).
static func lowpass(b: PackedFloat32Array, a: float) -> void:
	var y: float = 0.0
	for i: int in range(b.size()):
		y += a * (b[i] - y)
		b[i] = y


## Removes lows: b = b - lowpass(b).
static func highpass(b: PackedFloat32Array, a: float) -> void:
	var y: float = 0.0
	for i: int in range(b.size()):
		y += a * (b[i] - y)
		b[i] -= y


## Cheap room: one feedback echo (delay in seconds, gain < 1). Use reverb() when a real tail is worth the time.
static func echo(b: PackedFloat32Array, delay: float, gain: float) -> void:
	var d: int = maxi(int(delay * sr), 1)
	for i: int in range(d, b.size()):
		b[i] += b[i - d] * gain


## Schroeder room: 4 combs + 2 all-passes. size scales the room (1.0 small room), mix = wet level. The buffer needs spare room at the end for the tail.
## (The comb lines share one array and are unrolled by hand: copying a packed array per sample would be very slow.)
static func reverb(b: PackedFloat32Array, mix_amt: float, size: float = 1.0, damp: float = 0.35, feedback: float = 0.74) -> void:
	var n0: int = maxi(int(0.0297 * size * sr), 4)
	var n1: int = maxi(int(0.0371 * size * sr), 4)
	var n2: int = maxi(int(0.0411 * size * sr), 4)
	var n3: int = maxi(int(0.0437 * size * sr), 4)
	var o1: int = n0
	var o2: int = o1 + n1
	var o3: int = o2 + n2
	var mem: PackedFloat32Array = PackedFloat32Array()
	mem.resize(o3 + n3)
	var p0: int = 0
	var p1: int = 0
	var p2: int = 0
	var p3: int = 0
	var s0: float = 0.0
	var s1: float = 0.0
	var s2: float = 0.0
	var s3: float = 0.0
	var a1: PackedFloat32Array = PackedFloat32Array()
	a1.resize(maxi(int(0.005 * sr), 2))
	var a2: PackedFloat32Array = PackedFloat32Array()
	a2.resize(maxi(int(0.0017 * sr), 2))
	var m1: int = a1.size()
	var m2: int = a2.size()
	var j1: int = 0
	var j2: int = 0
	var lpk: float = 1.0 - damp
	for i: int in range(b.size()):
		var x: float = b[i]
		var y0: float = mem[p0]
		var y1: float = mem[o1 + p1]
		var y2: float = mem[o2 + p2]
		var y3: float = mem[o3 + p3]
		s0 += lpk * (y0 - s0)
		s1 += lpk * (y1 - s1)
		s2 += lpk * (y2 - s2)
		s3 += lpk * (y3 - s3)
		mem[p0] = x + s0 * feedback
		mem[o1 + p1] = x + s1 * feedback
		mem[o2 + p2] = x + s2 * feedback
		mem[o3 + p3] = x + s3 * feedback
		p0 = p0 + 1 if p0 + 1 < n0 else 0
		p1 = p1 + 1 if p1 + 1 < n1 else 0
		p2 = p2 + 1 if p2 + 1 < n2 else 0
		p3 = p3 + 1 if p3 + 1 < n3 else 0
		var wet: float = (y0 + y1 + y2 + y3) * 0.25
		var d1: float = a1[j1]
		var v1: float = wet - 0.5 * d1
		a1[j1] = v1
		wet = d1 + 0.5 * v1
		j1 = j1 + 1 if j1 + 1 < m1 else 0
		var d2: float = a2[j2]
		var v2: float = wet - 0.5 * d2
		a2[j2] = v2
		wet = d2 + 0.5 * v2
		j2 = j2 + 1 if j2 + 1 < m2 else 0
		b[i] = x + wet * mix_amt


## Linear resampler: factor > 1 plays faster and higher (shorter), < 1 slower and lower.
static func resample(src: PackedFloat32Array, factor: float) -> PackedFloat32Array:
	var n: int = maxi(int((src.size() - 1) / factor), 1)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var p: float = i * factor
		var j: int = int(p)
		var fr: float = p - j
		out[i] = src[j] * (1.0 - fr) + src[mini(j + 1, src.size() - 1)] * fr
	return out


## RMS (linear) of the active part of the sound: 10 ms windows within 40 dB of the loudest window.
static func active_rms(s: PackedFloat32Array, rate: float) -> float:
	var wn: int = maxi(int(0.01 * rate), 1)
	var wins: PackedFloat32Array = PackedFloat32Array()
	var top: float = 0.0
	@warning_ignore("integer_division")
	for k: int in range(s.size() / wn):
		var a: float = 0.0
		for i: int in range(k * wn, k * wn + wn):
			a += s[i] * s[i]
		a /= wn
		wins.append(a)
		top = maxf(top, a)
	var sum: float = 0.0
	var cnt: int = 0
	for e: float in wins:
		if e > top * 0.0001:
			sum += e
			cnt += 1
	return sqrt(sum / maxf(cnt, 1))


static func _limit(x: float) -> float:
	var a: float = absf(x)
	if a <= 0.5:
		return x
	var y: float = 0.5 + (LIMIT - 0.5) * tanh((a - 0.5) / (LIMIT - 0.5))
	return y if x > 0.0 else -y


## Normalizes the buffer to `target_db` active-RMS (through a soft limiter that never exceeds LIMIT, then a
## second pass to win back the level the limiter took) and returns a 16-bit stream.
## loop: the last bit is crossfaded into the start so it repeats without a click.
## One-shots get a 1.5 ms fade in and an 8 ms fade out.
static func finish(b: PackedFloat32Array, rate: float, target_db: float, loop: bool = false, loop_sec: float = 6.0) -> AudioStreamWAV:
	var out: PackedFloat32Array = b
	var n: int = b.size()
	if loop:
		n = int(loop_sec * rate)
		var x: int = b.size() - n
		out = b.slice(0, n)
		for i: int in range(x):
			var w: float = float(i) / x
			out[i] = b[i] * sqrt(w) + b[n + i] * sqrt(1.0 - w)
	var mean: float = 0.0
	for s: float in out:
		mean += s
	mean /= n
	for i: int in range(n):
		out[i] -= mean
	if not loop:
		var fi: int = maxi(int(0.0015 * rate), 2)
		var fo: int = maxi(int(0.008 * rate), 2)
		for i: int in range(mini(fi, n)):
			out[i] *= float(i) / fi
		for i: int in range(mini(fo, n)):
			out[n - 1 - i] *= float(i) / fo
	var want: float = pow(10.0, target_db / 20.0)
	var gain: float = want / maxf(active_rms(out, rate), 1e-6)
	var peak: float = 0.0
	for s: float in out:
		peak = maxf(peak, absf(s))
	if peak * gain > 0.5:  # the limiter will engage: gain once, measure, correct, limit again
		var lim: PackedFloat32Array = PackedFloat32Array()
		lim.resize(n)
		for i: int in range(n):
			lim[i] = _limit(out[i] * gain)
		gain *= clampf(want / maxf(active_rms(lim, rate), 1e-6), 0.5, 2.0)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var v: float = out[i] * gain
		if v > 0.5 or v < -0.5:
			v = _limit(v)
		data.encode_s16(i * 2, roundi(v * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(rate)
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav
