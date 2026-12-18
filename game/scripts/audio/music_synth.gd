class_name MusicSynth
extends RefCounted
## Renders the game's music (16 kHz mono) from the hand-written scores in MusicScore, using the instruments in
## MusicVoices. Seeded, so every render is identical. The slow part is done once by game/scripts/tools/bake_music.gd,
## which writes the WAVs; SoundBank only renders at run time if a WAV is missing.
##
## Loops are built circularly: a note (or reverb / chorus tail) that rings past the last bar is added onto the
## start of the loop (an overlap-add, which is the overlap-crossfade of a loop point), so the end flows into the
## start with no seam. Stingers get a few extra seconds for their tail instead.

const R: int = MusicVoices.RATE
const LOOPS: Array[StringName] = [&"bgm_hub_day", &"bgm_hub_night", &"bgm_store", &"bgm_minigame", &"bgm_pogs", &"bgm_title"]
const STINGERS: Array[StringName] = [&"bgm_story_intro", &"bgm_story_ending"]
const TARGET_RMS: float = 0.1  # -20 dBFS
const REVERB_LEVEL: float = 1.1  # puts the room about 13 dB under the dry sound (measured: 0.45 was 21 dB under, too faint)


static func ids() -> Array[StringName]:
	var all: Array[StringName] = LOOPS.duplicate()
	all.append_array(MusicScoreExtra.IDS)
	all.append_array(STINGERS)
	return all


static func is_loop(id: StringName) -> bool:
	return LOOPS.has(id) or MusicScoreExtra.IDS.has(id)


## Tempo, key, bars and form of a piece: {bpm, bars, key, form, swing, tail, loop}. Empty for an unknown id.
static func info(id: StringName) -> Dictionary:
	return MusicScore.meta(id)


static func render(id: StringName) -> AudioStreamWAV:
	if not ids().has(id):
		return null
	var m: Dictionary = MusicScore.meta(id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(String(id))
	var events: Array = MusicScore.events(id, rng)
	var loop: bool = bool(m["loop"])
	var spb: float = 60.0 / float(m["bpm"])
	var swing: float = float(m["swing"])
	var main_len: int = int(round(int(m["bars"]) * 4.0 * spb * R))
	var n: int = main_len if loop else main_len + int(float(m["tail"]) * R)
	var dry: PackedFloat32Array = PackedFloat32Array()
	var send: PackedFloat32Array = PackedFloat32Array()
	var chor: PackedFloat32Array = PackedFloat32Array()
	dry.resize(n)
	send.resize(n)
	chor.resize(n)
	for ev: Array in events:
		var inst: int = int(ev[0])
		var b0: float = float(ev[1])
		var t: float = _warp(b0, swing) * spb
		var d: float = (_warp(b0 + float(ev[2]), swing) - _warp(b0, swing)) * spb
		var jitter: float = 0.003 if inst >= MusicVoices.SHAKER else 0.007  # humanization: a few ms either way
		t += rng.randf_range(-jitter, jitter)
		var vel: float = float(ev[4]) * (1.0 + rng.randf_range(-0.08, 0.08))
		var s: PackedFloat32Array = MusicVoices.note(inst, float(ev[3]), d, vel, rng)
		var g: Array = MusicVoices.MIX[inst]
		_place(dry, send, chor, s, t, float(g[0]), float(g[1]), float(g[2]), loop)
	var wet: PackedFloat32Array = _reverb(send, loop)
	var chorus: PackedFloat32Array = _chorus(chor, loop)
	for i: int in range(n):
		dry[i] += wet[i] * REVERB_LEVEL + chorus[i] * 0.5
	return _finish(dry, loop)


## Swing: the second half of every beat is delayed (0.5 = straight, 0.667 = triplet feel). Piecewise linear.
static func _warp(beat: float, swing: float) -> float:
	var b: float = floorf(beat)
	var f: float = beat - b
	if f < 0.5:
		return b + f * (swing / 0.5)
	return b + swing + (f - 0.5) * ((1.0 - swing) / 0.5)


static func _place(dry: PackedFloat32Array, send: PackedFloat32Array, chor: PackedFloat32Array, s: PackedFloat32Array, t0: float,
		gd: float, gs: float, gc: float, loop: bool) -> void:
	var n: int = dry.size()
	var j: int = int(round(t0 * R))
	if loop:
		j = posmod(j, n)
	else:
		j = maxi(j, 0)
	for k: int in range(s.size()):
		var i: int = j + k
		if i >= n:
			if not loop:
				return
			i -= n
		var v: float = s[k]
		dry[i] += v * gd
		send[i] += v * gs
		chor[i] += v * gc


# Small room: four damped comb filters into two allpasses (Schroeder). Loops run two passes so the tail wraps.
static func _reverb(send: PackedFloat32Array, loop: bool) -> PackedFloat32Array:
	var n: int = send.size()
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lens: Array[int] = [475, 594, 658, 699]
	var bufs: Array[PackedFloat32Array] = []
	var pos: Array[int] = [0, 0, 0, 0]
	var damp: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for l: int in lens:
		var b: PackedFloat32Array = PackedFloat32Array()
		b.resize(l)
		bufs.append(b)
	var ap1: PackedFloat32Array = PackedFloat32Array()
	ap1.resize(80)
	var ap2: PackedFloat32Array = PackedFloat32Array()
	ap2.resize(27)
	var p1: int = 0
	var p2: int = 0
	var passes: int = 2 if loop else 1
	for pass_i: int in range(passes):
		for i: int in range(n):
			var x: float = send[i] * 0.25
			var sum: float = 0.0
			for c: int in range(4):
				var y: float = bufs[c][pos[c]]
				damp[c] = y * 0.7 + damp[c] * 0.3
				bufs[c][pos[c]] = x + damp[c] * 0.74
				sum += y
				pos[c] += 1
				if pos[c] == lens[c]:
					pos[c] = 0
			var a1: float = ap1[p1]
			var v1: float = sum + a1 * 0.5
			ap1[p1] = v1
			var r1: float = a1 - v1 * 0.5
			p1 += 1
			if p1 == 80:
				p1 = 0
			var a2: float = ap2[p2]
			var v2: float = r1 + a2 * 0.5
			ap2[p2] = v2
			p2 += 1
			if p2 == 27:
				p2 = 0
			if pass_i == passes - 1:
				out[i] = a2 - v2 * 0.5
	return out


# Chorus: two slowly wobbling delay taps (the wobble completes whole cycles per loop, so the loop stays seamless).
static func _chorus(src: PackedFloat32Array, loop: bool) -> PackedFloat32Array:
	var n: int = src.size()
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var secs: float = float(n) / R
	var r1: float = maxf(1.0, round(0.45 * secs)) / secs
	var r2: float = maxf(1.0, round(0.31 * secs)) / secs
	for i: int in range(n):
		var t: float = float(i) / R
		var d1: float = (0.014 + 0.004 * sin(TAU * r1 * t)) * R
		var d2: float = (0.020 + 0.004 * sin(TAU * r2 * t + 2.0)) * R
		out[i] = _tap(src, float(i) - d1, loop) + _tap(src, float(i) - d2, loop)
	return out


static func _tap(src: PackedFloat32Array, pos: float, loop: bool) -> float:
	var n: int = src.size()
	var i0: int = int(floorf(pos))
	var f: float = pos - i0
	var a: int = i0
	var b: int = i0 + 1
	if loop:
		a = posmod(a, n)
		b = posmod(b, n)
	else:
		if a < 0:
			return 0.0
		b = mini(b, n - 1)
	return src[a] * (1.0 - f) + src[b] * f


# Normalizes to about -20 dBFS RMS, softly limits the peaks (never above about -1 dBFS), writes 16-bit.
static func _finish(b: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var n: int = b.size()
	var fade_in: int = int(0.004 * R)
	var fade_out: int = int(0.06 * R)
	if not loop:
		for i: int in range(n):
			b[i] *= minf(float(i) / fade_in, 1.0) * minf(float(n - 1 - i) / fade_out, 1.0)
	var gain: float = 1.0
	for round_i: int in range(3):  # the limiter lowers the RMS a little, so settle in a few rounds
		var sq: float = 0.0
		for i: int in range(n):
			var y: float = _limit(b[i] * gain)
			sq += y * y
		gain *= TARGET_RMS / maxf(sqrt(sq / n), 0.00001)
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		data.encode_s16(i * 2, roundi(_limit(b[i] * gain) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = R
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


static func _limit(x: float) -> float:
	var a: float = absf(x)
	if a < 0.6:
		return x
	return signf(x) * (0.6 + 0.29 * tanh((a - 0.6) / 0.29))
