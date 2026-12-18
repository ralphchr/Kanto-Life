class_name MusicPlayer
extends Node
## Persistent playlist music player attached to the SceneTree root (no project.godot edit needed).
## Keeps playing and crossfading across scene changes and while the game tree is paused.
## Uses the existing AudioBuses.MUSIC bus, so the Settings music volume/mute sliders apply automatically.

const MUSIC_DIR: String = "res://assets/audio/music/"
const CROSSFADE_SECONDS: float = 1.5
const MIN_CROSSFADE: float = 1.0
const MAX_CROSSFADE: float = 2.0

## Context -> list of track ids (each 3+ tracks so shuffle never repeats back-to-back).
const PLAYLISTS: Dictionary = {
	&"title": [&"bgm_title", &"bgm_title_parol", &"bgm_title_simbang"],
	&"hub_morning": [&"bgm_hub_day", &"bgm_morning_pandesal", &"bgm_morning_hamog"],
	&"hub_afternoon": [&"bgm_afternoon_siesta", &"bgm_afternoon_taho", &"bgm_afternoon_banderitas"],
	&"hub_evening": [&"bgm_evening_dapithapon", &"bgm_evening_parol", &"bgm_evening_merienda"],
	&"hub_night": [&"bgm_hub_night", &"bgm_night_carol", &"bgm_night_bituin"],
	&"pogs": [&"bgm_pogs", &"bgm_pogs_taya", &"bgm_pogs_hataw"],
	&"patintero": [&"bgm_minigame", &"bgm_patintero_habol", &"bgm_patintero_linya"],
	&"store": [&"bgm_store", &"bgm_store_tingi", &"bgm_store_sukli"],
	&"bunot": [&"bgm_bunot_swerte", &"bgm_bunot_papel", &"bgm_bunot_premyo"],
}

## Maps legacy single-track ids to their rotating playlist context.
const LEGACY_CONTEXT: Dictionary = {
	&"bgm_title": &"title",
	&"bgm_hub_day": &"hub_morning",
	&"bgm_hub_night": &"hub_night",
	&"bgm_pogs": &"pogs",
	&"bgm_minigame": &"patintero",
	&"bgm_store": &"store",
}

static var _instance: MusicPlayer = null

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _context: StringName = &""
var _track_id: StringName = &""
var _current: AudioStreamPlayer = null
var _old: AudioStreamPlayer = null
var _xfade_tween: Tween = null
var _duck_tween: Tween = null
var _duck_db: float = 0.0
var _bags: Dictionary = {}
var _last_played: Dictionary = {}
var _rotating: bool = false
var _advancing: bool = false
var _play_history: Array[StringName] = []


## Returns the single persistent MusicPlayer node, creating it on tree.root if needed.
static func ensure(owner: Node) -> MusicPlayer:
	if is_instance_valid(_instance):
		return _instance
	if owner == null or not owner.is_inside_tree():
		return null
	var tree: SceneTree = owner.get_tree()
	var existing: Node = tree.root.get_node_or_null("MusicPlayer")
	if existing is MusicPlayer:
		_instance = existing as MusicPlayer
		return _instance
	var mp: MusicPlayer = MusicPlayer.new()
	mp.name = "MusicPlayer"
	mp.process_mode = Node.PROCESS_MODE_ALWAYS
	mp._rng.randomize()
	tree.root.add_child.call_deferred(mp)
	_instance = mp
	return mp


## Maps normalized time_of_day (0.0 = midnight, 0.5 = noon) to a street music context.
static func hub_context_for_time(time_of_day: float) -> StringName:
	var hour: float = fposmod(time_of_day, 1.0) * 24.0
	if hour >= 5.0 and hour < 12.0:
		return &"hub_morning"
	if hour >= 12.0 and hour < 17.5:
		return &"hub_afternoon"
	if hour >= 17.5 and hour < 20.0:
		return &"hub_evening"
	return &"hub_night"


## Starts or crossfades to the shuffled playlist for `context`. No-op if already playing it.
static func play_context(context: StringName, owner: Node, fade: float = CROSSFADE_SECONDS) -> AudioStreamPlayer:
	if not PLAYLISTS.has(context):
		push_warning("MusicPlayer: unknown context '%s'" % context)
		return null
	var mp: MusicPlayer = ensure(owner)
	if mp == null:
		return null
	if mp._context == context and mp._rotating and is_instance_valid(mp._current) and mp._current.playing:
		return mp._current
	mp._context = context
	mp._rotating = true
	var next_id: StringName = mp._draw_next(context)
	return mp._switch_to(next_id, owner, fade, false)


## Plays one exact track id (used by stingers and the audio gallery). Disables playlist rotation.
static func play_track(id: StringName, owner: Node, loop: bool = true, fade: float = 0.0) -> AudioStreamPlayer:
	var mp: MusicPlayer = ensure(owner)
	if mp == null:
		return null
	if not mp._rotating and mp._track_id == id and is_instance_valid(mp._current) and mp._current.playing:
		return mp._current
	mp._context = &""
	mp._rotating = false
	return mp._switch_to(id, owner, fade, loop)


static func stop(fade: float = 0.0) -> void:
	if not is_instance_valid(_instance):
		return
	var mp: MusicPlayer = _instance
	mp._context = &""
	mp._track_id = &""
	mp._rotating = false
	mp._advancing = false
	mp._finish_crossfade()
	if is_instance_valid(mp._current):
		var player: AudioStreamPlayer = mp._current
		mp._current = null
		if fade > 0.0 and player.is_inside_tree():
			var tw: Tween = player.create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_method(mp._set_gain.bind(player), float(player.get_meta(&"gain", 1.0)), 0.0, fade)
			tw.tween_callback(player.queue_free)
		else:
			player.queue_free()


static func duck(db: float = -6.0, seconds: float = 0.4) -> void:
	if not is_instance_valid(_instance) or not is_instance_valid(_instance._current):
		return
	var mp: MusicPlayer = _instance
	var anchor: Node = mp if mp.is_inside_tree() else mp._current
	if not anchor.is_inside_tree():
		return
	if mp._duck_tween != null and mp._duck_tween.is_valid():
		mp._duck_tween.kill()
	mp._duck_tween = anchor.get_tree().create_tween()
	mp._duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	mp._duck_tween.tween_method(mp._set_duck, mp._duck_db, minf(db, 0.0), 0.08)
	mp._duck_tween.tween_interval(maxf(seconds, 0.0))
	mp._duck_tween.tween_method(mp._set_duck, minf(db, 0.0), 0.0, 0.35)


static func current_context() -> StringName:
	return _instance._context if is_instance_valid(_instance) else &""


static func current_track() -> StringName:
	return _instance._track_id if is_instance_valid(_instance) else &""


static func play_history() -> Array[StringName]:
	return _instance._play_history.duplicate() if is_instance_valid(_instance) else []


func _ready() -> void:
	if is_instance_valid(_current) and not _current.playing:
		_current.play()


func _process(_delta: float) -> void:
	if not _rotating or _advancing or not PLAYLISTS.has(_context):
		return
	if not is_instance_valid(_current) or not _current.playing or _current.stream == null:
		return
	var length: float = _current.stream.get_length()
	if length <= CROSSFADE_SECONDS + 0.25:
		return
	var remaining: float = length - _current.get_playback_position()
	if remaining <= CROSSFADE_SECONDS:
		_advance_playlist()


## Draws the next track from the context's shuffle bag without repeating until exhausted
## and without playing the same track twice across the reshuffle boundary.
func _draw_next(context: StringName) -> StringName:
	var pool: Array = PLAYLISTS[context]
	if pool.size() <= 1:
		return StringName(pool[0])
	var bag: Array = _bags.get(context, [])
	if bag.is_empty():
		bag = pool.duplicate()
		for i: int in range(bag.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var tmp: Variant = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		var prev: StringName = StringName(_last_played.get(context, &""))
		if prev != &"" and StringName(bag[0]) == prev and bag.size() > 1:
			var swap_idx: int = _rng.randi_range(1, bag.size() - 1)
			var first: Variant = bag[0]
			bag[0] = bag[swap_idx]
			bag[swap_idx] = first
	var picked: StringName = StringName(bag.pop_front())
	_bags[context] = bag
	_last_played[context] = picked
	return picked


func _advance_playlist() -> void:
	if not _rotating or not PLAYLISTS.has(_context) or _advancing:
		return
	_advancing = true
	var next_id: StringName = _draw_next(_context)
	_switch_to(next_id, self, CROSSFADE_SECONDS, false)


func _switch_to(id: StringName, owner: Node, fade: float, loop: bool) -> AudioStreamPlayer:
	var stream: AudioStream = _load_stream(id, loop)
	if stream == null:
		push_warning("MusicPlayer: unknown or missing music '%s'" % id)
		_advancing = false
		return null
	AudioBuses.ensure()
	var tree: SceneTree = get_tree() if is_inside_tree() else (owner.get_tree() if owner != null and owner.is_inside_tree() else null)
	if tree == null:
		_advancing = false
		return null
	var do_fade: bool = fade > 0.0 and is_instance_valid(_current) and _current.playing
	_finish_crossfade()
	if not do_fade and is_instance_valid(_current):
		_current.queue_free()
		_current = null

	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = "Bgm_" + String(id)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.stream = stream
	player.bus = AudioBuses.MUSIC
	player.set_meta(&"gain", 0.0 if do_fade else 1.0)
	add_child(player)
	if _rotating:
		player.finished.connect(_on_track_finished.bind(player))
	elif not loop:
		player.finished.connect(player.queue_free)
	_refresh(player)
	if is_inside_tree():
		player.play()
	else:
		player.autoplay = true

	var old: AudioStreamPlayer = _current if do_fade else null
	_old = old
	_current = player
	_track_id = id
	_advancing = false
	_play_history.append(id)

	if do_fade and is_instance_valid(old):
		var dur: float = clampf(fade, MIN_CROSSFADE, MAX_CROSSFADE)
		_xfade_tween = tree.create_tween()
		_xfade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_xfade_tween.tween_method(_crossfade_step, 0.0, 1.0, dur)
		_xfade_tween.tween_callback(_finish_crossfade)
	return player


func _on_track_finished(player: AudioStreamPlayer) -> void:
	if player == _current and _rotating:
		_advance_playlist()
	elif is_instance_valid(player) and player != _current and player != _old:
		player.queue_free()


func _refresh(player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.volume_db = linear_to_db(maxf(float(player.get_meta(&"gain", 1.0)), 0.0001)) + _duck_db


func _set_gain(value: float, player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.set_meta(&"gain", value)
		_refresh(player)


func _set_duck(db: float) -> void:
	_duck_db = db
	_refresh(_current)
	_refresh(_old)


func _crossfade_step(t: float) -> void:
	if is_instance_valid(_old):
		_set_gain(cos(t * PI * 0.5), _old)
	if is_instance_valid(_current):
		_set_gain(sin(t * PI * 0.5), _current)


func _finish_crossfade() -> void:
	if _xfade_tween != null and _xfade_tween.is_valid():
		_xfade_tween.kill()
	_xfade_tween = null
	if is_instance_valid(_old):
		_old.queue_free()
	_old = null
	if is_instance_valid(_current):
		_set_gain(1.0, _current)


static func _load_stream(id: StringName, loop: bool) -> AudioStream:
	var ogg_path: String = MUSIC_DIR + String(id) + ".ogg"
	if ResourceLoader.exists(ogg_path):
		var ogg: AudioStream = load(ogg_path) as AudioStream
		if ogg is AudioStreamOggVorbis:
			var dup_ogg: AudioStreamOggVorbis = (ogg as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
			dup_ogg.loop = loop
			return dup_ogg
		if ogg != null:
			return ogg
	var wav_path: String = MUSIC_DIR + String(id) + ".wav"
	if ResourceLoader.exists(wav_path):
		var wav: AudioStreamWAV = load(wav_path) as AudioStreamWAV
		if wav != null:
			var dup_wav: AudioStreamWAV = wav.duplicate() as AudioStreamWAV
			dup_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
			return dup_wav
	if MusicSynth.ids().has(id):
		var rendered: AudioStreamWAV = MusicSynth.render(id)
		if rendered != null:
			rendered.loop_mode = AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
			return rendered
	return null
