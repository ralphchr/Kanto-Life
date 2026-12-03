class_name MusicSynth
extends RefCounted
## Tiny chiptune / rondalla-style synth that renders the game's music (22.05 kHz mono).
## Loops are rendered with wrap-around (notes ringing past the end continue at the start),
## so the end flows into the start with no seam. Run game/scripts/tools/bake_music.gd to write the WAVs.
## A piece = a few layers (arpeggio, bass, stabs, melody, drums) written as short note strings.
## Melody text: "E5.2 G5.1 r.1" = note name + "." + length in eighth notes; "r" is a rest. 8 eighths = 1 bar.

const R: int = 22050
const LOOPS: Array[StringName] = [&"bgm_hub_day", &"bgm_hub_night", &"bgm_minigame", &"bgm_store", &"bgm_pogs"]
const STINGERS: Array[StringName] = [&"bgm_story_intro", &"bgm_story_ending"]

# voices
const PLUCK: int = 0  # bright rondalla-like pluck
const PULSE: int = 1  # chiptune square lead
const TRI: int = 2  # triangle bass
const PAD: int = 3  # soft sine pad
const SOFT: int = 4  # mellow pluck
const BELL: int = 5  # bell

# chords: [bass, tone1, tone2, tone3] as MIDI numbers
const C_: Array = [36, 60, 64, 67]
const AM: Array = [33, 57, 60, 64]
const F_: Array = [41, 57, 60, 65]
const G_: Array = [43, 59, 62, 67]
const EM: Array = [40, 59, 64, 67]
const DM: Array = [38, 57, 62, 65]
const D_: Array = [38, 57, 62, 66]
const BB: Array = [34, 58, 62, 65]
const E_: Array = [40, 56, 59, 64]
const C2: Array = [36, 55, 60, 64]
const G2: Array = [43, 55, 59, 62]

static var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func ids() -> Array[StringName]:
	var all: Array[StringName] = LOOPS.duplicate()
	all.append_array(STINGERS)
	return all


static func is_loop(id: StringName) -> bool:
	return LOOPS.has(id)


static func render(id: StringName) -> AudioStreamWAV:
	if not ids().has(id):
		return null
	_rng.seed = hash(String(id))
	var bpm: float = 100.0
	var bars: int = 8
	var tail: float = 0.0  # stingers only: extra seconds after the last bar
	match id:
		&"bgm_hub_day":
			bpm = 96.0
		&"bgm_hub_night":
			bpm = 72.0
			bars = 6
		&"bgm_minigame":
			bpm = 120.0
		&"bgm_store":
			bpm = 112.0
		&"bgm_pogs":
			bpm = 116.0
		&"bgm_story_intro":
			bpm = 120.0
			bars = 3
			tail = 1.5
		&"bgm_story_ending":
			bpm = 112.0
			bars = 3
			tail = 1.4
	var loop: bool = is_loop(id)
	var e: float = 30.0 / bpm  # one eighth note in seconds
	var b: PackedFloat32Array = PackedFloat32Array()
	b.resize(int((bars * 8 * e + tail) * R))
	match id:
		&"bgm_hub_day":
			_hub_day(b, loop, bpm)
		&"bgm_hub_night":
			_hub_night(b, loop, bpm)
		&"bgm_minigame":
			_minigame(b, loop, bpm)
		&"bgm_store":
			_store(b, loop, bpm)
		&"bgm_pogs":
			_pogs(b, loop, bpm)
		&"bgm_story_intro":
			_intro(b, bpm)
		&"bgm_story_ending":
			_ending(b, bpm)
	return _finish(b, loop)


# ---------------------------------------------------------------- pieces

static func _hub_day(b: PackedFloat32Array, w: bool, bpm: float) -> void:
	var ch: Array = [C_, AM, F_, G_, C_, EM, F_, G_]
	_arp(b, w, bpm, 0, ch, [0, 1, 2, 4, 2, 1, 2, 1], 1.0, SOFT, 0.12)
	_bass(b, w, bpm, 0, ch, [Vector3i(0, 3, 0), Vector3i(4, 3, 1)], TRI, 0.3)
	_mel(b, w, bpm, 0, "E5.3 G5.1 E5.2 D5.2 C5.3 E5.1 D5.2 C5.2 A5.3 G5.1 F5.2 E5.2 D5.4 G5.2 B4.2 " \
		+ "E5.3 G5.1 C6.2 B5.2 G5.3 E5.1 G5.2 A5.2 A5.2 G5.2 F5.2 E5.2 D5.4 B4.2 D5.2", PLUCK, 0.3)
	_drums(b, w, bpm, 0, 8, "o.......o.......", "", "..o...o...o...o.")


static func _hub_night(b: PackedFloat32Array, w: bool, bpm: float) -> void:
	var ch: Array = [AM, F_, C2, G2, AM, F_]
	_arp(b, w, bpm, 0, ch, [0, 1, 2, 1, 2, 1, 2, 4], 1.0, SOFT, 0.14)
	_bass(b, w, bpm, 0, ch, [Vector3i(0, 8, 0)], TRI, 0.25)
	_stab(b, w, bpm, 0, ch, [0], 8.0, PAD, 0.07)
	_mel(b, w, bpm, 0, "E5.4 r.1 D5.1 C5.2 C5.4 A4.2 r.2 E5.3 G5.1 E5.2 r.2 D5.4 B4.2 r.2 " \
		+ "C5.2 E5.2 A5.4 G5.4 F5.2 E5.2", BELL, 0.18)
	_drums(b, w, bpm, 0, 6, "", "", "..o...o...o...o.")


static func _minigame(b: PackedFloat32Array, w: bool, bpm: float) -> void:
	var ch: Array = [G_, D_, EM, C_, G_, D_, C_, D_]
	_arp(b, w, bpm, 0, ch, [0, 1, 2, 1, 0, 1, 2, 1, 0, 1, 2, 1, 4, 2, 1, 2], 0.5, PULSE, 0.05)
	_bass(b, w, bpm, 0, ch, [Vector3i(0, 1, 0), Vector3i(1, 1, 2), Vector3i(2, 1, 0), Vector3i(3, 1, 1),
		Vector3i(4, 1, 0), Vector3i(5, 1, 2), Vector3i(6, 1, 0), Vector3i(7, 1, 1)], TRI, 0.32)
	_mel(b, w, bpm, 0, "B5.1 D6.1 B5.1 G5.1 A5.2 B5.2 A5.1 F#5.1 A5.1 D6.1 C#6.2 A5.2 " \
		+ "G5.1 B5.1 E6.1 B5.1 G5.2 B5.2 E5.1 G5.1 C6.1 G5.1 E6.2 D6.2 " \
		+ "B5.1 D6.1 G6.2 F#6.1 D6.1 B5.2 A5.1 D6.1 F#6.2 E6.1 D6.1 C#6.2 " \
		+ "E6.2 C6.2 G5.2 E5.2 F#5.2 A5.2 D6.4", PULSE, 0.16)
	_drums(b, w, bpm, 0, 8, "x...x...x...x...", "....x.......x...", "x.x.x.x.x.x.x.x.")


static func _store(b: PackedFloat32Array, w: bool, bpm: float) -> void:
	var ch: Array = [F_, C_, DM, BB, F_, C_, BB, C_]
	_bass(b, w, bpm, 0, ch, [Vector3i(0, 1, 0), Vector3i(2, 1, 1), Vector3i(4, 1, 0), Vector3i(6, 1, 1)], TRI, 0.32)
	_stab(b, w, bpm, 0, ch, [2, 6], 1.0, PLUCK, 0.1)
	_mel(b, w, bpm, 0, "A5.1 C6.1 A5.1 F5.1 G5.1 A5.1 C6.2 G5.1 E5.1 G5.1 C6.1 B5.2 G5.2 " \
		+ "F5.1 A5.1 D6.1 A5.1 F5.1 A5.1 D6.2 D6.1 C6.1 Bb5.1 A5.1 Bb5.2 D6.2 " \
		+ "A5.1 C6.1 F6.2 E6.1 C6.1 A5.2 G5.1 C6.1 E6.2 D6.1 C6.1 G5.2 " \
		+ "D6.2 Bb5.2 D6.2 F6.2 E6.1 D6.1 C6.1 B5.1 C6.4", PULSE, 0.14)
	_drums(b, w, bpm, 0, 8, "o.......o.......", "....o.......o...", "x.x.x.x.x.x.x.x.")


static func _pogs(b: PackedFloat32Array, w: bool, bpm: float) -> void:
	var ch: Array = [AM, AM, F_, G_, AM, AM, F_, E_]
	var pulse: Array = []
	for k: int in range(8):
		pulse.append(Vector3i(k, 1, 2 if k % 4 == 2 else 0))
	_bass(b, w, bpm, 0, ch, pulse, TRI, 0.3)
	_stab(b, w, bpm, 0, ch, [3, 6], 1.0, PULSE, 0.08)
	_mel(b, w, bpm, 0, "A5.1 r.1 A5.1 C6.1 E6.2 D6.1 C6.1 B5.1 r.1 B5.1 D6.1 C6.2 A5.2 " \
		+ "A5.1 r.1 A5.1 C6.1 F6.2 E6.1 C6.1 D6.1 r.1 D6.1 G6.1 F6.2 D6.2 " \
		+ "A5.1 r.1 A5.1 C6.1 E6.2 D6.1 C6.1 E6.1 r.1 E6.1 C6.1 A5.2 C6.2 " \
		+ "C6.2 A5.2 F5.2 A5.2 G#5.1 B5.1 E6.2 D6.2 B5.2", PULSE, 0.15)
	_drums(b, w, bpm, 0, 8, "x..x..x...x..x..", "....x.......x...", "x.x.x.x.x.x.x.xx")


static func _intro(b: PackedFloat32Array, bpm: float) -> void:
	_arp(b, false, bpm, 0, [C_, F_], [0, 1, 2, 4, 2, 4, 5, 4], 1.0, PLUCK, 0.18)
	_bass(b, false, bpm, 0, [C_, F_], [Vector3i(0, 3, 0), Vector3i(4, 3, 1)], TRI, 0.3)
	_stab(b, false, bpm, 2, [C_], [0], 8.0, PAD, 0.12)
	_bass(b, false, bpm, 2, [C_], [Vector3i(0, 8, 0)], TRI, 0.3)
	_mel(b, false, bpm, 0, "E5.2 G5.2 C6.4 A5.2 C6.2 F6.4 E6.8", BELL, 0.3)
	_kick_at(b, false, 0.0, 0.6)


static func _ending(b: PackedFloat32Array, bpm: float) -> void:
	var ch: Array = [F_, G_]
	var last: float = 2.0 * 8.0 * 30.0 / bpm
	_arp(b, false, bpm, 0, ch, [0, 1, 2, 1, 2, 1, 2, 4], 1.0, PLUCK, 0.18)
	_bass(b, false, bpm, 0, ch, [Vector3i(0, 1, 0), Vector3i(2, 1, 1), Vector3i(4, 1, 0), Vector3i(6, 1, 1)], TRI, 0.32)
	_drums(b, false, bpm, 0, 2, "x...x...x...x...", "....x.......x...", "x.x.x.x.x.x.x.x.")
	_mel(b, false, bpm, 0, "A5.2 C6.2 F6.2 E6.2 D6.2 G6.2 B5.2 D6.2 C6.8", PULSE, 0.14)
	_mel(b, false, bpm, 0, "A5.2 C6.2 F6.2 E6.2 D6.2 G6.2 B5.2 D6.2 C6.8", BELL, 0.14)
	_stab(b, false, bpm, 2, [C_], [0], 8.0, PAD, 0.14)
	_bass(b, false, bpm, 2, [C_], [Vector3i(0, 8, 0)], TRI, 0.3)
	_kick_at(b, false, last, 0.8)
	_noise_at(b, false, last, 0.9, 0.35, 0.6)
	for k: int in range(8):
		_note(b, false, last + 0.25 + k * 0.1, 0.3, 84 + (k * 4) % 12, BELL, 0.07)


# ---------------------------------------------------------------- layers

static func _tones(c: Array) -> Array:
	return [c[1], c[2], c[3], int(c[1]) + 12, int(c[2]) + 12, int(c[3]) + 12]


## pat holds an index into the chord's tones (0..5) or -1 for a rest, one entry every `step` eighths.
static func _arp(b: PackedFloat32Array, w: bool, bpm: float, b0: int, chords: Array, pat: Array, step: float, voice: int, amp: float) -> void:
	var e: float = 30.0 / bpm
	for k: int in range(chords.size()):
		var tones: Array = _tones(chords[k])
		for j: int in range(pat.size()):
			if int(pat[j]) >= 0:
				_note(b, w, ((b0 + k) * 8 + j * step) * e, step * e * 0.9, int(tones[int(pat[j])]), voice, amp)


## pat entries are Vector3i(position in eighths, length in eighths, kind 0 root / 1 fifth / 2 octave).
static func _bass(b: PackedFloat32Array, w: bool, bpm: float, b0: int, chords: Array, pat: Array, voice: int, amp: float) -> void:
	var e: float = 30.0 / bpm
	var kinds: Array = [0, 7, 12]
	for k: int in range(chords.size()):
		var root: int = int(chords[k][0])
		for p: Vector3i in pat:
			_note(b, w, ((b0 + k) * 8 + p.x) * e, p.y * e * 0.9, root + int(kinds[p.z]), voice, amp)


static func _stab(b: PackedFloat32Array, w: bool, bpm: float, b0: int, chords: Array, pos: Array, len_e: float, voice: int, amp: float) -> void:
	var e: float = 30.0 / bpm
	for k: int in range(chords.size()):
		for p: int in pos:
			for t: int in range(1, 4):
				_note(b, w, ((b0 + k) * 8 + p) * e, len_e * e * 0.9, int(chords[k][t]), voice, amp)


static func _mel(b: PackedFloat32Array, w: bool, bpm: float, b0: int, text: String, voice: int, amp: float) -> void:
	var e: float = 30.0 / bpm
	var pos: float = b0 * 8.0
	for tok: String in text.split(" ", false):
		var parts: PackedStringArray = tok.split(".")
		var len_e: float = float(parts[1])
		if parts[0] != "r":
			_note(b, w, pos * e, len_e * e * 0.95, _midi(parts[0]), voice, amp)
		pos += len_e


## 16-character step strings (sixteenths): x = hit, o = soft hit, . = nothing; repeated for each bar.
static func _drums(b: PackedFloat32Array, w: bool, bpm: float, b0: int, bars: int, kick: String, snare: String, hat: String) -> void:
	var s: float = 15.0 / bpm  # one sixteenth
	for bar: int in range(bars):
		for j: int in range(16):
			var t: float = ((b0 + bar) * 16 + j) * s
			if kick.length() == 16 and kick[j] != ".":
				_kick_at(b, w, t, 0.8 if kick[j] == "x" else 0.4)
			if snare.length() == 16 and snare[j] != ".":
				_snare_at(b, w, t, 0.45 if snare[j] == "x" else 0.25)
			if hat.length() == 16 and hat[j] != ".":
				_noise_at(b, w, t, 0.05, 0.14 if hat[j] == "x" else 0.07, 0.5)


# ---------------------------------------------------------------- voices

static func _midi(name: String) -> int:
	var table: Dictionary = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
	var semis: int = int(table[name[0]])
	var i: int = 1
	if name[i] == "#":
		semis += 1
		i += 1
	elif name[i] == "b":
		semis -= 1
		i += 1
	return 12 * (int(name.substr(i)) + 1) + semis


static func _idx(b: PackedFloat32Array, w: bool, i: int) -> int:
	if w:
		return i % b.size()
	return i if i < b.size() else -1


static func _note(b: PackedFloat32Array, w: bool, t0: float, dur: float, midi: int, voice: int, amp: float) -> void:
	var f: float = 440.0 * pow(2.0, float(midi - 69) / 12.0)
	var tail: float = 0.08
	match voice:
		PLUCK:
			tail = 0.6
		SOFT:
			tail = 0.8
		BELL:
			tail = 1.0
		PAD:
			tail = 0.3
	var i0: int = int(t0 * R)
	for i: int in range(int((dur + tail) * R)):
		var idx: int = _idx(b, w, i0 + i)
		if idx < 0:
			break
		var t: float = float(i) / R
		var s: float = 0.0
		var env: float = 1.0
		match voice:
			PLUCK:
				s = sin(TAU * f * t) + 0.5 * sin(TAU * 2.0 * f * t) * exp(-t / 0.1) + 0.25 * sin(TAU * 3.0 * f * t) * exp(-t / 0.05)
				env = exp(-t / 0.3)
			PULSE:
				s = 0.6 if fposmod(f * t, 1.0) < 0.5 else -0.6
				env = 0.6 + 0.4 * exp(-t / 0.12)
			TRI:
				s = 4.0 * absf(fposmod(f * t, 1.0) - 0.5) - 1.0
				env = 0.7 + 0.3 * exp(-t / 0.15)
			PAD:
				s = sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t)
				env = minf(t / 0.05, 1.0)
			SOFT:
				s = sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t) * exp(-t / 0.15)
				env = exp(-t / 0.45)
			BELL:
				s = sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.76 * t) * exp(-t / 0.3) + 0.15 * sin(TAU * f * 5.4 * t) * exp(-t / 0.1)
				env = exp(-t / 0.6)
		env *= minf(t * 400.0, 1.0)
		if t > dur:
			env *= maxf(0.0, 1.0 - (t - dur) / tail)
		b[idx] += s * env * amp


static func _kick_at(b: PackedFloat32Array, w: bool, t0: float, amp: float) -> void:
	var i0: int = int(t0 * R)
	var ph: float = 0.0
	for i: int in range(int(0.2 * R)):
		var idx: int = _idx(b, w, i0 + i)
		if idx < 0:
			break
		var t: float = float(i) / R
		ph += (45.0 + 90.0 * exp(-t / 0.03)) / R
		b[idx] += sin(TAU * ph) * exp(-t / 0.07) * amp * minf(t * 400.0, 1.0) * 0.5


static func _snare_at(b: PackedFloat32Array, w: bool, t0: float, amp: float) -> void:
	_noise_at(b, w, t0, 0.14, amp * 0.5, 0.7, 0.05)
	var i0: int = int(t0 * R)
	for i: int in range(int(0.1 * R)):
		var idx: int = _idx(b, w, i0 + i)
		if idx < 0:
			break
		var t: float = float(i) / R
		b[idx] += sin(TAU * 190.0 * t) * exp(-t / 0.04) * amp * minf(t * 400.0, 1.0) * 0.5


## Short burst of noise (hat / snare body / crash): the highs only, decaying with time constant `tau`.
static func _noise_at(b: PackedFloat32Array, w: bool, t0: float, dur: float, amp: float, bright: float, tau: float = 0.02) -> void:
	var i0: int = int(t0 * R)
	var y: float = 0.0
	for i: int in range(int(dur * R)):
		var idx: int = _idx(b, w, i0 + i)
		if idx < 0:
			break
		var t: float = float(i) / R
		var x: float = _rng.randf() * 2.0 - 1.0
		y += bright * (x - y)
		b[idx] += (x - y) * exp(-t / tau) * amp * minf(t * 400.0, 1.0)


static func _finish(b: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var n: int = b.size()
	var loudest: float = 0.0001
	for s: float in b:
		loudest = maxf(loudest, absf(s))
	var fade_out: float = 0.03 * R
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var g: float = 0.7 / loudest
		if not loop:
			g *= minf(float(i) / 40.0, 1.0) * minf(float(n - 1 - i) / fade_out, 1.0)
		data.encode_s16(i * 2, roundi(b[i] * g * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = R
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav
