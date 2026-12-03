class_name SfxBank
extends RefCounted
## The big synthesized sound bank (ui, store, bunot-bunot, patintero, pogs, album, story, ambient loops).
## 22.05 kHz mono. Call it through SfxSynth.make(id) / SfxSynth.play(player, id); do not call this directly.
## Every sound is built on first use from a few helpers: _tone, _noise, _bell, _seq, _hump, _am, _lowpass.

const R: int = 22050
const _PEAK: float = 0.708  # about -3 dB
const _LOOP_SEC: float = 6.0
const _XFADE_SEC: float = 0.3

const IDS: Array[StringName] = [
	&"ui_click", &"ui_hover", &"ui_cancel", &"ui_error", &"ui_open", &"ui_close", &"ui_page", &"ui_toast", &"ui_coin",
	&"transition_flash", &"transition_whoosh", &"sleep_chime", &"dawn_chime", &"night_fall",
	&"store_door_bell", &"store_pick", &"store_coin", &"store_register", &"store_bag", &"store_undo",
	&"store_out_of_stock", &"pila_shuffle", &"pila_singit",
	&"bunot_shuffle", &"bunot_pick", &"bunot_unfold", &"bunot_drumroll", &"bunot_win_small", &"bunot_win_big",
	&"bunot_win_legendary", &"bunot_sayang",
	&"pat_step", &"pat_dash", &"pat_cross_line", &"pat_tag", &"pat_whistle_start", &"pat_whistle_end", &"pat_tick",
	&"pat_countdown", &"pat_win", &"pat_lose",
	&"pogs_shuffle", &"pogs_rps_pick", &"pogs_rps_reveal", &"pogs_aim_lock", &"pogs_power_lock",
	&"pogs_match_win", &"pogs_match_lose", &"pogs_match_tie",
	&"album_stamp", &"album_complete", &"story_text_blip", &"story_sting_intro", &"story_sting_ending",
	&"amb_day", &"amb_night", &"amb_videoke",
]

static var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func render(id: StringName) -> AudioStreamWAV:
	if not IDS.has(id):
		return null
	_rng.seed = hash(String(id))
	var loop: bool = String(id).begins_with("amb_")
	var b: PackedFloat32Array = PackedFloat32Array()
	b.resize(int(_length(id) * R))
	if loop:
		_ambient(id, b)
	else:
		_sound(id, b)
	return _finish(b, 0.5 if loop else _PEAK, loop)


## Buffer length in seconds (loops: loop length plus the crossfade tail).
static func _length(id: StringName) -> float:
	match id:
		&"ui_click", &"ui_hover", &"pat_tick", &"story_text_blip", &"pat_step":
			return 0.06
		&"store_pick", &"bunot_pick", &"pat_cross_line", &"pogs_rps_pick", &"pogs_aim_lock":
			return 0.16
		&"ui_cancel", &"ui_open", &"ui_close", &"ui_page", &"ui_toast", &"store_undo", &"pat_dash", &"pat_tag", &"pogs_power_lock":
			return 0.26
		&"ui_error", &"ui_coin", &"store_coin", &"store_out_of_stock", &"pila_singit", &"pogs_rps_reveal", &"album_stamp":
			return 0.5
		&"transition_flash", &"store_bag", &"pat_whistle_start", &"pat_whistle_end", &"bunot_unfold", &"bunot_win_small":
			return 0.6
		&"transition_whoosh", &"pila_shuffle", &"bunot_shuffle", &"pogs_shuffle", &"pogs_match_tie", &"store_register":
			return 1.0
		&"bunot_drumroll", &"pat_win", &"pat_lose", &"pogs_match_lose", &"bunot_win_big", &"dawn_chime":
			return 1.5
		&"sleep_chime", &"night_fall", &"pat_countdown", &"bunot_sayang", &"pogs_match_win", &"store_door_bell":
			return 2.0
		&"bunot_win_legendary", &"album_complete", &"story_sting_intro", &"story_sting_ending":
			return 3.0
		_:
			return _LOOP_SEC + _XFADE_SEC


# ---------------------------------------------------------------- helpers

static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, float(midi - 69) / 12.0)


static func _wv(wave: int, p: float) -> float:
	match wave:
		0:
			return sin(TAU * p)
		1:
			return 1.0 if p < 0.5 else -1.0
		2:
			return 4.0 * absf(p - 0.5) - 1.0
		3:
			return 2.0 * p - 1.0
		_:
			return 1.0 if p < 0.25 else -1.0


## Adds one tone: pitch glides f0 -> f1 (exponential), wave 0 sine / 1 square / 2 triangle / 3 saw / 4 pulse.
## decay is the envelope time constant; the tone stops early once it is inaudible (7 time constants).
static func _tone(b: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, wave: int, amp: float, decay: float) -> void:
	var i0: int = int(t0 * R)
	var n: int = mini(mini(int(dur * R), int(decay * 7.0 * R)), b.size() - i0)
	var rel: int = int(dur * R) - int(0.005 * R)  # last 5 ms fade out
	var ph: float = 0.0
	var step: float = f0 / R
	var mul: float = pow(f1 / f0, 1.0 / (dur * R))  # per-sample pitch ratio
	var k: float = exp(-1.0 / (decay * R))
	var env: float = 1.0
	for i: int in range(n):
		ph += step
		ph -= floorf(ph)
		step *= mul
		env *= k
		var g: float = env
		if i < 11:
			g *= float(i) / 11.0
		if i > rel:
			g *= float(rel + int(0.005 * R) - i) / (0.005 * R)
		var v: float = sin(TAU * ph) if wave == 0 else _wv(wave, ph)
		b[i0 + i] += v * amp * g


## Adds noise. lp0 -> lp1 is a one-pole lowpass coefficient (0..1, bigger = brighter); hp keeps the highs instead.
static func _noise(b: PackedFloat32Array, t0: float, dur: float, amp: float, decay: float, lp0: float, lp1: float = -1.0, hp: bool = false) -> void:
	var i0: int = int(t0 * R)
	var n: int = mini(mini(int(dur * R), int(decay * 7.0 * R)), b.size() - i0)
	var rel: int = int(dur * R) - int(0.005 * R)
	var y: float = 0.0
	var k: float = exp(-1.0 / (decay * R))
	var env: float = 1.0
	var a: float = lp0
	var da: float = 0.0 if lp1 < 0.0 else (lp1 - lp0) / (dur * R)
	for i: int in range(n):
		var x: float = _rng.randf() * 2.0 - 1.0
		y += a * (x - y)
		var s: float = (x - y) if hp else y * sqrt((2.0 - a) / a)
		a += da
		env *= k
		var g: float = env
		if i < 11:
			g *= float(i) / 11.0
		if i > rel:
			g *= float(rel + int(0.005 * R) - i) / (0.005 * R)
		b[i0 + i] += s * amp * g


## Bell: a sine plus two inharmonic partials.
static func _bell(b: PackedFloat32Array, t0: float, f: float, amp: float, decay: float) -> void:
	_tone(b, t0, decay * 5.0, f, f, 0, amp, decay)
	_tone(b, t0, decay * 2.0, f * 2.76, f * 2.76, 0, amp * 0.35, decay * 0.4)
	_tone(b, t0, decay, f * 5.4, f * 5.4, 0, amp * 0.12, decay * 0.2)


## A run of notes (MIDI numbers), one every `step` seconds.
static func _seq(b: PackedFloat32Array, t0: float, notes: Array, step: float, wave: int, amp: float, decay: float, hold: float = 1.6) -> void:
	for k: int in range(notes.size()):
		_tone(b, t0 + k * step, step * hold, _hz(int(notes[k])), _hz(int(notes[k])), wave, amp, decay)


static func _bells(b: PackedFloat32Array, t0: float, notes: Array, step: float, amp: float, decay: float) -> void:
	for k: int in range(notes.size()):
		_bell(b, t0 + k * step, _hz(int(notes[k])), amp, decay)


static func _hump(b: PackedFloat32Array, t0: float, dur: float) -> void:
	var i0: int = int(t0 * R)
	for i: int in range(mini(int(dur * R), b.size() - i0)):
		b[i0 + i] *= sin(PI * float(i) / (dur * R))


## Amplitude modulation (tremolo / trill).
static func _am(b: PackedFloat32Array, t0: float, dur: float, hz: float, depth: float) -> void:
	var i0: int = int(t0 * R)
	for i: int in range(mini(int(dur * R), b.size() - i0)):
		b[i0 + i] *= 1.0 - depth * 0.5 * (1.0 + sin(TAU * hz * float(i) / R))


static func _lowpass(b: PackedFloat32Array, a: float) -> void:
	var y: float = 0.0
	for i: int in range(b.size()):
		y += a * (b[i] - y)
		b[i] = y


static func _mix(b: PackedFloat32Array, src: PackedFloat32Array, t0: float, gain: float) -> void:
	var i0: int = int(t0 * R)
	for i: int in range(mini(src.size(), b.size() - i0)):
		b[i0 + i] += src[i] * gain


## Random tiny bursts (paper, plastic, clacks) spread over [t0, t0 + span].
static func _crinkle(b: PackedFloat32Array, t0: float, span: float, count: int, amp: float, bright: float) -> void:
	for k: int in range(count):
		_noise(b, t0 + _rng.randf() * span, 0.012 + _rng.randf() * 0.02, amp * (0.3 + 0.7 * _rng.randf()), 0.012, bright, -1.0, true)


static func _clack(b: PackedFloat32Array, t0: float, amp: float) -> void:
	var f: float = 1400.0 + _rng.randf() * 1600.0
	_tone(b, t0, 0.03, f, f * 0.8, 0, amp, 0.008)
	_noise(b, t0, 0.015, amp * 0.5, 0.005, 0.6, -1.0, true)


## Normalizes to `peak`; one-shots get a short fade in/out, loops are crossfaded so the end flows into the start.
static func _finish(b: PackedFloat32Array, peak: float, loop: bool) -> AudioStreamWAV:
	var n: int = b.size()
	var out: PackedFloat32Array = b
	if loop:
		n = int(_LOOP_SEC * R)
		var x: int = b.size() - n
		out = b.slice(0, n)
		for i: int in range(x):
			var w: float = float(i) / x
			out[i] = b[i] * sqrt(w) + b[n + i] * sqrt(1.0 - w)
	var loudest: float = 0.0001
	for s: float in out:
		loudest = maxf(loudest, absf(s))
	var fade_in: float = 0.002 * R
	var fade_out: float = 0.012 * R
	var data: PackedByteArray = PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var g: float = peak / loudest
		if not loop:
			g *= minf(float(i) / fade_in, 1.0) * minf(float(n - 1 - i) / fade_out, 1.0)
		data.encode_s16(i * 2, roundi(out[i] * g * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = R
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


# ---------------------------------------------------------------- one-shots

static func _sound(id: StringName, b: PackedFloat32Array) -> void:
	match id:
		# ---- ui
		&"ui_click":
			_tone(b, 0.0, 0.04, 1800.0, 1200.0, 1, 0.5, 0.015)
			_noise(b, 0.0, 0.01, 0.3, 0.004, 0.5, -1.0, true)
		&"ui_hover":
			_tone(b, 0.0, 0.04, 1200.0, 1300.0, 0, 0.4, 0.02)
		&"ui_cancel":
			_tone(b, 0.0, 0.07, 700.0, 650.0, 2, 0.6, 0.06)
			_tone(b, 0.07, 0.15, 500.0, 420.0, 2, 0.6, 0.08)
		&"ui_error":
			_tone(b, 0.0, 0.12, 190.0, 180.0, 1, 0.5, 0.2)
			_tone(b, 0.15, 0.2, 150.0, 140.0, 1, 0.5, 0.2)
		&"ui_open":
			_tone(b, 0.0, 0.14, 400.0, 1000.0, 2, 0.5, 0.2)
			_noise(b, 0.0, 0.14, 0.15, 0.2, 0.3, 0.7, true)
		&"ui_close":
			_tone(b, 0.0, 0.14, 1000.0, 400.0, 2, 0.5, 0.2)
			_noise(b, 0.0, 0.14, 0.15, 0.2, 0.7, 0.3, true)
		&"ui_page":
			_noise(b, 0.0, 0.2, 0.5, 0.1, 0.25, 0.6)
			_hump(b, 0.0, 0.2)
			_crinkle(b, 0.02, 0.15, 5, 0.3, 0.5)
		&"ui_toast":
			_tone(b, 0.0, 0.1, 988.0, 988.0, 0, 0.5, 0.06)
			_tone(b, 0.08, 0.17, 1319.0, 1319.0, 0, 0.5, 0.08)
		&"ui_coin":
			_tone(b, 0.0, 0.07, 988.0, 988.0, 4, 0.4, 0.2)
			_tone(b, 0.07, 0.4, 1319.0, 1319.0, 4, 0.4, 0.12)
		# ---- transitions / time
		&"transition_flash":
			for k: int in range(4):
				_tone(b, k * 0.1, 0.1, 300.0 + k * 150.0, 1400.0 + k * 300.0, 1, 0.35, 0.2)
				_noise(b, k * 0.1, 0.06, 0.3, 0.05, 0.6, -1.0, true)
			_noise(b, 0.38, 0.22, 0.8, 0.2, 0.7, 0.05)
		&"transition_whoosh":
			_noise(b, 0.0, 0.8, 0.8, 100.0, 0.04, 0.5)
			_hump(b, 0.0, 0.8)
		&"sleep_chime":
			_bells(b, 0.0, [79, 76, 72, 67], 0.28, 0.5, 0.3)
			_tone(b, 0.0, 1.8, _hz(48), _hz(48), 0, 0.3, 0.8)
		&"dawn_chime":
			_bells(b, 0.0, [72, 76, 79, 84], 0.17, 0.5, 0.35)
		&"night_fall":
			_tone(b, 0.0, 1.8, 220.0, 110.0, 0, 0.5, 5.0)
			_tone(b, 0.0, 1.8, 330.0, 165.0, 0, 0.3, 5.0)
			_noise(b, 0.0, 1.8, 0.1, 100.0, 0.03)
			_hump(b, 0.0, 1.8)
		# ---- store
		&"store_door_bell":
			_bell(b, 0.0, 2093.0, 0.5, 0.22)
			_bell(b, 0.22, 1568.0, 0.5, 0.3)
		&"store_pick":
			_tone(b, 0.0, 0.07, 900.0, 1300.0, 0, 0.5, 0.04)
			_noise(b, 0.0, 0.01, 0.2, 0.005, 0.5, -1.0, true)
		&"store_coin":
			_bell(b, 0.0, 2637.0, 0.4, 0.04)
			_bell(b, 0.05, 3136.0, 0.4, 0.09)
		&"store_register":
			_noise(b, 0.0, 0.03, 0.6, 0.01, 0.5, -1.0, true)
			_noise(b, 0.08, 0.2, 0.3, 0.2, 0.1, 0.3)
			_noise(b, 0.3, 0.02, 0.5, 0.008, 0.5, -1.0, true)
			_bell(b, 0.32, 2349.0, 0.5, 0.3)
			_bell(b, 0.32, 3520.0, 0.25, 0.3)
		&"store_bag":
			_crinkle(b, 0.0, 0.5, 18, 0.7, 0.7)
		&"store_undo":
			_tone(b, 0.0, 0.08, 800.0, 400.0, 0, 0.5, 0.06)
			_tone(b, 0.09, 0.12, 500.0, 300.0, 0, 0.5, 0.08)
		&"store_out_of_stock":
			_tone(b, 0.0, 0.14, 240.0, 235.0, 3, 0.5, 0.3)
			_tone(b, 0.15, 0.3, 200.0, 120.0, 3, 0.5, 0.3)
			_lowpass(b, 0.25)
		&"pila_shuffle":
			for k: int in range(7):
				_noise(b, k * 0.125 + (0.02 if k % 2 == 1 else 0.0), 0.07, 0.6 if k % 2 == 0 else 0.4, 0.03, 0.3)
		&"pila_singit":
			_noise(b, 0.0, 0.17, 0.5, 100.0, 0.9, -1.0, true)
			_hump(b, 0.0, 0.17)
			_tone(b, 0.22, 0.07, 1400.0, 1800.0, 4, 0.4, 0.2)
			_tone(b, 0.31, 0.1, 2000.0, 2400.0, 4, 0.4, 0.2)
		# ---- bunot-bunot
		&"bunot_shuffle":
			_crinkle(b, 0.0, 0.7, 45, 0.5, 0.6)
			_noise(b, 0.0, 0.75, 0.15, 100.0, 0.2, -1.0, true)
		&"bunot_pick":
			_noise(b, 0.0, 0.03, 0.6, 0.015, 0.5, -1.0, true)
			_tone(b, 0.0, 0.03, 600.0, 500.0, 0, 0.4, 0.02)
		&"bunot_unfold":
			_crinkle(b, 0.0, 0.2, 8, 0.5, 0.7)
			_crinkle(b, 0.2, 0.2, 12, 0.8, 0.5)
		&"bunot_drumroll":
			for k: int in range(34):
				var t: float = k * 0.028
				_noise(b, t, 0.03, 0.2 + 0.6 * float(k) / 34.0, 0.02, 0.5)
			_tone(b, 0.0, 1.0, 180.0, 160.0, 0, 0.3, 100.0)
			_am(b, 0.0, 1.0, 0.0, 0.0)
		&"bunot_win_small":
			_seq(b, 0.0, [72, 76, 79], 0.09, 2, 0.6, 0.2)
			_tone(b, 0.27, 0.3, _hz(84), _hz(84), 2, 0.5, 0.15)
		&"bunot_win_big":
			_seq(b, 0.0, [72, 76, 79, 84, 88], 0.09, 4, 0.35, 0.2)
			for m: int in [72, 76, 79, 84]:
				_tone(b, 0.5, 0.9, _hz(m), _hz(m), 2, 0.3, 0.4)
		&"bunot_win_legendary":
			_seq(b, 0.0, [67, 72, 76, 79, 84, 79, 84, 88], 0.1, 4, 0.3, 0.3)
			for m: int in [72, 76, 79, 84]:
				_tone(b, 0.9, 1.4, _hz(m), _hz(m), 2, 0.25, 0.8)
			for k: int in range(10):
				_bell(b, 0.95 + k * 0.17, _hz(96 + (k * 5) % 12), 0.2, 0.12)
		&"bunot_sayang":
			_tone(b, 0.0, 0.35, 233.0, 220.0, 3, 0.5, 100.0)
			_tone(b, 0.38, 0.35, 220.0, 207.0, 3, 0.5, 100.0)
			_tone(b, 0.76, 0.35, 207.0, 196.0, 3, 0.5, 100.0)
			_tone(b, 1.14, 0.8, 196.0, 120.0, 3, 0.5, 1.0)
			_am(b, 1.14, 0.8, 6.0, 0.4)
			_lowpass(b, 0.2)
		# ---- patintero
		&"pat_step":
			_noise(b, 0.0, 0.05, 0.6, 0.02, 0.25)
			_tone(b, 0.0, 0.04, 160.0, 100.0, 0, 0.4, 0.02)
		&"pat_dash":
			_noise(b, 0.0, 0.2, 0.7, 100.0, 0.1, 0.6)
			_hump(b, 0.0, 0.2)
		&"pat_cross_line":
			_tone(b, 0.0, 0.07, 700.0, 1100.0, 1, 0.4, 0.08)
			_noise(b, 0.0, 0.01, 0.3, 0.004, 0.5, -1.0, true)
		&"pat_tag":
			_noise(b, 0.0, 0.05, 0.9, 0.012, 0.6, -1.0, true)
			_tone(b, 0.0, 0.08, 320.0, 110.0, 0, 0.6, 0.04)
		&"pat_whistle_start":
			_tone(b, 0.0, 0.5, 2850.0, 2950.0, 0, 0.6, 100.0)
			_noise(b, 0.0, 0.5, 0.08, 100.0, 0.9, -1.0, true)
			_am(b, 0.0, 0.5, 32.0, 0.6)
		&"pat_whistle_end":
			_tone(b, 0.0, 0.17, 2900.0, 2900.0, 0, 0.6, 100.0)
			_tone(b, 0.24, 0.3, 2900.0, 2800.0, 0, 0.6, 100.0)
			_am(b, 0.0, 0.6, 32.0, 0.6)
		&"pat_tick":
			_tone(b, 0.0, 0.02, 1000.0, 900.0, 1, 0.5, 0.008)
		&"pat_countdown":
			for k: int in range(3):
				_tone(b, k * 0.5, 0.14, 880.0, 880.0, 1, 0.4, 0.2)
			_tone(b, 1.5, 0.4, 1760.0, 1760.0, 1, 0.45, 0.4)
		&"pat_win":
			_seq(b, 0.0, [72, 76, 79, 84], 0.1, 2, 0.6, 0.2)
			_tone(b, 0.4, 0.8, _hz(84), _hz(84), 2, 0.5, 0.5)
			_tone(b, 0.4, 0.8, _hz(79), _hz(79), 2, 0.4, 0.5)
		&"pat_lose":
			_seq(b, 0.0, [67, 65, 64, 60], 0.17, 2, 0.6, 0.3, 1.8)
			_tone(b, 0.68, 0.7, _hz(60), _hz(55), 2, 0.5, 0.6)
		# ---- pogs
		&"pogs_shuffle":
			for k: int in range(26):
				_clack(b, _rng.randf() * 0.85, 0.5)
		&"pogs_rps_pick":
			_tone(b, 0.0, 0.06, 500.0, 480.0, 0, 0.5, 0.04)
			_tone(b, 0.06, 0.08, 760.0, 740.0, 0, 0.5, 0.05)
		&"pogs_rps_reveal":
			_tone(b, 0.0, 0.2, 220.0, 90.0, 0, 0.7, 0.1)
			_noise(b, 0.0, 0.05, 0.3, 0.02, 0.4)
			_tone(b, 0.12, 0.3, 784.0, 784.0, 1, 0.3, 0.2)
			_tone(b, 0.12, 0.3, 988.0, 988.0, 1, 0.2, 0.2)
		&"pogs_aim_lock":
			_tone(b, 0.0, 0.04, 1760.0, 1760.0, 1, 0.4, 0.02)
			_tone(b, 0.04, 0.1, 2349.0, 2349.0, 1, 0.4, 0.04)
		&"pogs_power_lock":
			_tone(b, 0.0, 0.15, 150.0, 55.0, 0, 0.8, 0.08)
			_tone(b, 0.0, 0.05, 1100.0, 1000.0, 1, 0.3, 0.02)
			_noise(b, 0.0, 0.02, 0.4, 0.008, 0.5, -1.0, true)
		&"pogs_match_win":
			_seq(b, 0.0, [67, 72, 76, 79, 84], 0.11, 2, 0.5, 0.25)
			for m: int in [72, 76, 79, 84]:
				_tone(b, 0.6, 1.1, _hz(m), _hz(m), 2, 0.35, 0.6)
		&"pogs_match_lose":
			_seq(b, 0.0, [64, 62, 60, 55], 0.2, 2, 0.6, 0.3, 1.7)
			_tone(b, 0.8, 0.6, _hz(55), _hz(48), 2, 0.5, 0.5)
		&"pogs_match_tie":
			_tone(b, 0.0, 0.13, _hz(72), _hz(72), 4, 0.5, 0.2)
			_tone(b, 0.16, 0.13, _hz(72), _hz(72), 4, 0.5, 0.2)
			_tone(b, 0.34, 0.4, _hz(67), _hz(67), 4, 0.5, 0.3)
		# ---- album / story
		&"album_stamp":
			_tone(b, 0.0, 0.12, 130.0, 55.0, 0, 0.9, 0.06)
			_noise(b, 0.0, 0.04, 0.6, 0.015, 0.4)
			_noise(b, 0.0, 0.02, 0.4, 0.006, 0.6, -1.0, true)
		&"album_complete":
			_seq(b, 0.0, [60, 64, 67, 72, 76, 79, 84, 88], 0.1, 2, 0.4, 0.25)
			for m: int in [72, 76, 79, 84]:
				_tone(b, 0.85, 1.3, _hz(m), _hz(m), 2, 0.25, 0.9)
			for k: int in range(9):
				_bell(b, 0.9 + k * 0.2, _hz(93 + (k * 7) % 14), 0.18, 0.14)
		&"story_text_blip":
			_tone(b, 0.0, 0.03, 900.0, 860.0, 4, 0.5, 0.012)
		&"story_sting_intro":
			_seq(b, 0.0, [60, 64, 67, 72, 76, 79, 84], 0.12, 0, 0.4, 0.2)
			_bells(b, 0.0, [60, 64, 67, 72, 76, 79, 84], 0.12, 0.15, 0.2)
			for m: int in [72, 76, 79, 84]:
				_bell(b, 0.9, _hz(m), 0.3, 0.5)
		&"story_sting_ending":
			for m: int in [48, 64]:
				_tone(b, 0.0, 1.4, _hz(m), _hz(m), 0, 0.25, 100.0)
			_hump(b, 0.0, 1.4)
			_bells(b, 0.3, [72, 76, 79, 84, 79, 84, 88], 0.18, 0.3, 0.22)
			for m: int in [72, 76, 79, 84]:
				_bell(b, 1.6, _hz(m), 0.3, 0.35)


# ---------------------------------------------------------------- ambient loops (events stay inside 0.3 .. 8.0 s)

static func _ambient(id: StringName, b: PackedFloat32Array) -> void:
	var n: int = b.size()
	match id:
		&"amb_day":
			var y1: float = 0.0
			var y2: float = 0.0
			var ph: float = 0.0
			for i: int in range(n):
				var t: float = float(i) / R
				var x: float = _rng.randf() * 2.0 - 1.0
				y1 += 0.2 * (x - y1)
				y2 += 0.03 * (x - y2)
				var talk: float = (maxf(sin(TAU * 2.3 * t), 0.0) + maxf(sin(TAU * 3.1 * t + 1.0), 0.0) + maxf(sin(TAU * 1.7 * t + 2.0), 0.0)) * 0.4
				ph += (55.0 + 3.0 * sin(TAU * 0.4 * t)) / R
				ph -= floorf(ph)
				var swell: float = maxf(sin(TAU * t / _LOOP_SEC), 0.0)
				b[i] = (y1 - y2) * 2.5 * talk + (4.0 * absf(ph - 0.5) - 1.0) * (0.06 + 0.2 * swell * swell)
			for t0: float in [0.6, 0.72, 0.85, 2.9, 3.02, 4.4, 4.52, 4.65, 5.4]:
				var f: float = 3000.0 + _rng.randf() * 1400.0
				_tone(b, t0, 0.07, f, f * 1.35, 0, 0.3, 0.04)
		&"amb_night":
			var ph1: float = 0.0
			var ph2: float = 0.0
			var y: float = 0.0
			for i: int in range(n):
				var t: float = float(i) / R
				var g1: float = clampf(sin(TAU * 2.6 * t) * 4.0, 0.0, 1.0) * clampf(sin(TAU * 31.0 * t) * 3.0, 0.0, 1.0)
				var g2: float = clampf(sin(TAU * 2.1 * t + 1.3) * 4.0, 0.0, 1.0) * clampf(sin(TAU * 27.0 * t) * 3.0, 0.0, 1.0)
				ph1 += 4300.0 / R
				ph2 += 4650.0 / R
				ph1 -= floorf(ph1)
				ph2 -= floorf(ph2)
				y += 0.02 * ((_rng.randf() * 2.0 - 1.0) - y)
				b[i] = sin(TAU * ph1) * g1 * 0.25 + sin(TAU * ph2) * g2 * 0.2 + y * 0.15
			var bark: PackedFloat32Array = PackedFloat32Array()
			bark.resize(int(0.4 * R))
			_tone(bark, 0.0, 0.14, 480.0, 300.0, 3, 0.6, 0.08)
			_noise(bark, 0.0, 0.1, 0.15, 0.05, 0.3)
			_lowpass(bark, 0.15)
			for t0: float in [1.2, 1.55, 3.9, 4.28, 4.66]:
				_mix(b, bark, t0, 1.0)
		&"amb_videoke":
			var m: PackedFloat32Array = PackedFloat32Array()
			m.resize(n)
			var notes: Array = [67, 69, 72, 69, 67, 64, 67, 69, 72, 76, 74, 72]
			var lens: Array = [1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2]
			var t: float = 0.4
			for k: int in range(notes.size()):
				var d: float = int(lens[k]) * 0.33
				_tone(m, t, d * 0.95, _hz(int(notes[k])), _hz(int(notes[k])), 3, 0.3, 100.0)
				t += d
			_tone(m, 0.4, 2.6, _hz(48), _hz(48), 2, 0.25, 100.0)
			_tone(m, 3.0, 2.6, _hz(53), _hz(53), 2, 0.25, 100.0)
			for k: int in range(8):
				_tone(m, 0.4 + k * 0.66, 0.15, 90.0, 45.0, 0, 0.8, 0.06)
			_lowpass(m, 0.1)
			_mix(b, m, 0.0, 1.0)
