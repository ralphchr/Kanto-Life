class_name SfxSynth
extends RefCounted
## Procedural SFX synthesizer (adapted from Laro, Pogs!). make(id) builds a stream on first use and caches it;
## every sound is normalized to its loudness category (see SfxBank.category) and peaks under -1 dBFS.
## The eight original ids are built here at 44.1 kHz; everything else comes from SfxBank / SfxWorld at 22.05 kHz.

const MIX_RATE: int = 44100

const _ALIASES: Dictionary = {
	&"pogs_slam": &"slam", &"pogs_flip": &"flip", &"pogs_win_pog": &"win_pog",
	&"step_road": &"step_road_1", &"step_sidewalk": &"step_sidewalk_1", &"step_grass": &"step_grass_1",
}
const _LEGACY: Array[StringName] = [&"slam", &"flip", &"win_pog", &"ui_move", &"ui_confirm", &"ui_back", &"pickup", &"buy"]
## Original ids that also get id_v2, id_v3 ... variants.
const _LEGACY_VARIANTS: Dictionary = {&"flip": 3, &"slam": 3, &"ui_move": 3, &"pickup": 2}

static var _cache: Dictionary = {}
static var _last: Dictionary = {}
static var _pick: RandomNumberGenerator = _seeded_picker()


static func _seeded_picker() -> RandomNumberGenerator:
	var r: RandomNumberGenerator = RandomNumberGenerator.new()
	r.seed = 4242
	return r


static func play(player: AudioStreamPlayer, id: StringName) -> void:
	if player == null:
		return
	var stream: AudioStreamWAV = make(id)
	if stream != null:
		player.stream = stream
		player.bus = AudioBuses.bus_for_id(id)
		player.play()


## Like play(), but picks one of the id's variants (never the same twice in a row) and nudges pitch and volume a little.
static func play_varied(player: AudioStreamPlayer, id: StringName) -> void:
	if player == null:
		return
	var stream: AudioStreamWAV = make_varied(id)
	if stream != null:
		player.stream = stream
		player.bus = AudioBuses.bus_for_id(id)
		player.pitch_scale = 1.0 + _pick.randf_range(-0.03, 0.03)
		player.volume_db = _pick.randf_range(-1.0, 0.0)
		player.play()


## A random variant of `id` (see variants_of), never the one returned last time. Same as make() for ids without variants.
static func make_varied(id: StringName) -> AudioStreamWAV:
	var list: Array[StringName] = variants_of(id)
	if list.size() <= 1:
		return make(id)
	var key: StringName = list[0]
	var k: int = _pick.randi() % list.size()
	if k == int(_last.get(key, -1)):
		k = (k + 1 + _pick.randi() % (list.size() - 1)) % list.size()
	_last[key] = k
	return make(list[k])


## [id, id_v2, ...] for sounds with variants; the three step_* sounds give their _1 _2 _3 ids; otherwise just [id].
static func variants_of(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var base: StringName = _ALIASES.get(id, id)
	var s: String = String(base)
	if s.begins_with("step_") and s.ends_with("_1"):
		for k: int in range(1, 4):
			out.append(StringName(s.trim_suffix("_1") + "_%d" % k))
		return out
	var count: int = int(SfxBank.VARIANTS.get(base, _LEGACY_VARIANTS.get(base, 1)))
	out.append(base)
	for k: int in range(2, count + 1):
		out.append(StringName("%s_v%d" % [base, k]))
	return out


static func make(id: StringName) -> AudioStreamWAV:
	if _cache.has(id):
		return _cache[id] as AudioStreamWAV
	if _ALIASES.has(id):
		return make(_ALIASES[id] as StringName)
	var wav: AudioStreamWAV = _legacy(id)
	if wav == null:
		wav = SfxBank.render(id)  # all the newer ids (22.05 kHz)
	if wav != null:
		_cache[id] = wav
	return wav


## Every id that make() can build: the original ones (and their variants), the aliases and everything in SfxBank.
static func ids() -> Array[StringName]:
	var all: Array[StringName] = []
	all.append_array(_LEGACY)
	for base: StringName in _LEGACY_VARIANTS:
		for k: int in range(2, int(_LEGACY_VARIANTS[base]) + 1):
			all.append(StringName("%s_v%d" % [base, k]))
	all.append_array(_ALIASES.keys())
	all.append_array(SfxBank.all_ids())
	return all


## The original eight sounds (and their variants); null for any other id.
static func _legacy(id: StringName) -> AudioStreamWAV:
	var s: String = String(id)
	var at: int = s.rfind("_v")
	var base: StringName = id
	var k: int = 1
	if at > 0 and s.substr(at + 2).is_valid_int() and _LEGACY_VARIANTS.has(StringName(s.substr(0, at))):
		base = StringName(s.substr(0, at))
		k = s.substr(at + 2).to_int()
	var samples: PackedFloat32Array
	match base:
		&"slam":
			samples = _slam()
		&"flip":
			samples = _flutter()
		&"win_pog":
			samples = _notes([1760.0, 2637.0], 0.0, 0.03, 0.12)
		&"ui_move":
			samples = _notes([660.0], 0.0, 0.006, 0.03)
		&"ui_confirm":
			# a small soft bell: the note and a quiet bright overtone
			samples = _notes([1047.0], 0.0, 0.05, 0.3)
			var overtone: PackedFloat32Array = _notes([2890.0], 0.0, 0.018, 0.3)
			for i: int in range(samples.size()):
				samples[i] += overtone[i] * 0.3
		&"ui_back":
			samples = _notes([440.0], 0.0, 0.015, 0.07)
		&"pickup":
			samples = _notes([1319.0, 1760.0], 0.07, 0.08, 0.3)
		&"buy":
			samples = _notes([1047.0, 1319.0, 1568.0], 0.08, 0.1, 0.45)
		_:
			return null
	SfxVoices.rng.seed = hash(String(id))
	if k > 1:
		samples = SfxVoices.resample(samples, [1.0, 1.05, 0.95, 1.09][(k - 1) % 4])
	return SfxVoices.finish(samples, float(MIX_RATE), SfxBank.target_db(SfxBank.category(base)))


static func _slam() -> PackedFloat32Array:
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
	return samples


static func _flutter() -> PackedFloat32Array:
	var rng: RandomNumberGenerator = _noise_source()
	var samples: PackedFloat32Array = _silence(0.22)
	var muffled: float = 0.0
	for i: int in range(samples.size()):
		var t: float = float(i) / MIX_RATE
		muffled = lerpf(muffled, rng.randf_range(-1.0, 1.0), 0.35)
		var flap: float = pow(maxf(sin(TAU * 24.0 * t), 0.0), 2.0)
		samples[i] = muffled * flap * sin(PI * float(i) / float(samples.size()))
	return samples


static func _notes(pitches: Array, gap: float, decay: float, length: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = _silence(length)
	for n: int in range(pitches.size()):
		var pitch: float = float(pitches[n])
		for i: int in range(roundi(n * gap * MIX_RATE), samples.size()):
			var t: float = float(i) / MIX_RATE - n * gap
			samples[i] += sin(TAU * pitch * t) * exp(-t / decay) * minf(t / 0.001, 1.0)
	return samples


static func _noise_source() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1996
	return rng


static func _silence(length: float) -> PackedFloat32Array:
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(roundi(length * MIX_RATE))
	return samples
