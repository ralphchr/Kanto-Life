class_name SfxSynth
extends RefCounted
## Procedural 44.1 kHz 16-bit SFX synthesizer (adapted from Laro, Pogs!).

const MIX_RATE: int = 44100
const _ATTACK: float = 0.001
const _RELEASE: float = 0.01

const _ALIASES: Dictionary = {
	&"pogs_slam": &"slam", &"pogs_flip": &"flip", &"pogs_win_pog": &"win_pog",
}

static var _cache: Dictionary = {}


static func play(player: AudioStreamPlayer, id: StringName) -> void:
	if player == null:
		return
	var stream: AudioStreamWAV = make(id)
	if stream != null:
		player.stream = stream
		player.bus = AudioBuses.bus_for_id(id)
		player.play()


static func make(id: StringName) -> AudioStreamWAV:
	if _cache.has(id):
		return _cache[id] as AudioStreamWAV
	if _ALIASES.has(id):
		return make(_ALIASES[id] as StringName)
	var wav: AudioStreamWAV = null
	match id:
		&"slam":
			wav = _slam()
		&"flip":
			wav = _flutter()
		&"win_pog":
			wav = _notes([1760.0, 2637.0], 0.0, 0.03, 0.12, 0.5)
		&"ui_move":
			wav = _notes([660.0], 0.0, 0.006, 0.03, 0.25)
		&"ui_confirm":
			wav = _notes([880.0], 0.0, 0.012, 0.06, 0.25)
		&"ui_back":
			wav = _notes([440.0], 0.0, 0.015, 0.07, 0.25)
		&"pickup":
			wav = _notes([1319.0, 1760.0], 0.07, 0.08, 0.3, 0.4)
		&"buy":
			wav = _notes([1047.0, 1319.0, 1568.0], 0.08, 0.1, 0.45, 0.45)
		_:
			wav = SfxBank.render(id)  # all the newer ids (22.05 kHz)
	if wav != null:
		_cache[id] = wav
	return wav


## Every id that make() can build: the original ones, the pogs_* aliases and everything in SfxBank.
static func ids() -> Array[StringName]:
	var all: Array[StringName] = [&"slam", &"flip", &"win_pog", &"ui_move", &"ui_confirm", &"ui_back", &"pickup", &"buy"]
	all.append_array(_ALIASES.keys())
	all.append_array(SfxBank.IDS)
	return all


static func _slam() -> AudioStreamWAV:
	var rng: RandomNumberGenerator = _noise_source()
	var samples: PackedFloat32Array = _silence(0.32)
	var phase: float = 0.0
	var last: float = 0.0
	for i: int in range(samples.size()):
		var t: float = float(i) / MIX_RATE
		phase += TAU * (55.0 + 110.0 * exp(-t / 0.025)) / MIX_RATE
		var noise: float = rng.randf_range(-1.0, 1.0)
		var thud: float = sin(phase) * exp(-t / 0.08)
		var snap: float = (noise - last) * 0.5 * exp(-t / 0.012)
		var clack: float = sin(TAU * 850.0 * t) * 0.35 * exp(-t / 0.02)
		last = noise
		samples[i] = tanh(1.6 * (thud + snap + clack))
	return _wav(samples, 0.95)


static func _flutter() -> AudioStreamWAV:
	var rng: RandomNumberGenerator = _noise_source()
	var samples: PackedFloat32Array = _silence(0.22)
	var muffled: float = 0.0
	for i: int in range(samples.size()):
		var t: float = float(i) / MIX_RATE
		muffled = lerpf(muffled, rng.randf_range(-1.0, 1.0), 0.35)
		var flap: float = pow(maxf(sin(TAU * 24.0 * t), 0.0), 2.0)
		samples[i] = muffled * flap * sin(PI * float(i) / float(samples.size()))
	return _wav(samples, 0.35)


static func _notes(pitches: Array, gap: float, decay: float, length: float, peak: float) -> AudioStreamWAV:
	var samples: PackedFloat32Array = _silence(length)
	for n: int in range(pitches.size()):
		var pitch: float = float(pitches[n])
		for i: int in range(roundi(n * gap * MIX_RATE), samples.size()):
			var t: float = float(i) / MIX_RATE - n * gap
			samples[i] += sin(TAU * pitch * t) * exp(-t / decay) * minf(t / _ATTACK, 1.0)
	return _wav(samples, peak)


static func _noise_source() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1996
	return rng


static func _silence(length: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(roundi(length * MIX_RATE))
	return samples


static func _wav(samples: PackedFloat32Array, peak: float) -> AudioStreamWAV:
	var loudest: float = 0.0001
	for sample: float in samples:
		loudest = maxf(loudest, absf(sample))
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var fade: float = minf(float(samples.size() - 1 - i) / (_RELEASE * MIX_RATE), 1.0)
		fade *= minf(float(i) / (_ATTACK * MIX_RATE), 1.0)  # no click on the first sample
		data.encode_s16(i * 2, roundi(samples[i] / loudest * peak * fade * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.data = data
	return wav
