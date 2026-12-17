class_name SoundBank
extends RefCounted
## One-line audio for any scene:
##   SoundBank.play_sfx(&"store_coin", self)
##   SoundBank.play_music(&"bgm_hub_day", self)
##   SoundBank.stop_music()            # or stop_music(1.0) to fade out over a second
##   SoundBank.crossfade_music(&"bgm_hub_night", self, 3.0)   # day <-> night without a cut
##   SoundBank.duck_music()            # music down 6 dB for 0.4 s (story captions, stingers)

const MUSIC_DIR: String = "res://assets/audio/music/"

static var _music: AudioStreamPlayer = null
static var _music_id: StringName = &""
static var _old_music: AudioStreamPlayer = null  # the track that is fading out during a crossfade
static var _duck_db: float = 0.0  # current ducking offset in dB (0 = none)
static var _duck_tween: Tween = null
static var _xfade_tween: Tween = null


## Plays a sound effect (any id from SfxSynth.ids()). The player frees itself when done; looping ambients
## (amb_*) never finish, so keep the returned player and call stop() / queue_free() on it. Null if the id is unknown.
static func play_sfx(id: StringName, parent: Node) -> AudioStreamPlayer:
	var stream: AudioStreamWAV = SfxSynth.make(id)
	if stream == null:
		push_warning("SoundBank: unknown sfx id '%s'" % id)
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = AudioBuses.bus_for_id(id)
	parent.add_child(player)
	if stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		player.finished.connect(player.queue_free)
	player.play()
	return player


## Plays a music piece (bgm_*), replacing whatever music is playing. Asking for the piece that is already
## playing does nothing. Loops loop, stingers play once. Null if the id is unknown.
static func play_music(id: StringName, parent: Node) -> AudioStreamPlayer:
	if is_instance_valid(_music) and _music_id == id and _music.playing:
		return _music
	stop_music()
	var stream: AudioStreamWAV = _load_music(id)
	if stream == null:
		push_warning("SoundBank: unknown music id '%s'" % id)
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = AudioBuses.bus_for_id(id)
	parent.add_child(player)
	if not MusicSynth.is_loop(id):
		player.finished.connect(player.queue_free)
	_refresh(player)
	player.play()
	_music = player
	_music_id = id
	return player


static func stop_music(fade: float = 0.0) -> void:
	_finish_crossfade()
	if is_instance_valid(_music):
		var player: AudioStreamPlayer = _music
		if fade > 0.0 and player.is_inside_tree():
			var tween: Tween = player.create_tween()
			tween.tween_method(_set_gain.bind(player), 1.0, 0.0, fade)
			tween.tween_callback(player.queue_free)
		else:
			player.queue_free()
	_music = null
	_music_id = &""


## Switches to another music piece with an equal-power crossfade (default 3 s; clamped to 2..4 s), e.g. hub day <-> night.
## If both pieces are loops of the same length (day and night are), the new one starts at the same point of the bar
## so the beat carries on. Asking for the piece already playing does nothing. Null if the id is unknown.
static func crossfade_music(id: StringName, parent: Node, seconds: float = 3.0) -> AudioStreamPlayer:
	if is_instance_valid(_music) and _music_id == id and _music.playing:
		return _music
	if not is_instance_valid(_music) or not _music.playing:
		return play_music(id, parent)
	var stream: AudioStreamWAV = _load_music(id)
	if stream == null:
		push_warning("SoundBank: unknown music id '%s'" % id)
		return null
	_finish_crossfade()
	var fade: float = clampf(seconds, 2.0, 4.0)
	var old: AudioStreamPlayer = _music
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = AudioBuses.bus_for_id(id)
	player.set_meta(&"gain", 0.0)
	parent.add_child(player)
	if not MusicSynth.is_loop(id):
		player.finished.connect(player.queue_free)
	_refresh(player)
	var from: float = 0.0
	var old_stream: AudioStreamWAV = old.stream as AudioStreamWAV
	if old_stream != null and is_equal_approx(old_stream.get_length(), stream.get_length()) and MusicSynth.is_loop(id):
		from = old.get_playback_position()
	player.play(from)
	_old_music = old
	_music = player
	_music_id = id
	_xfade_tween = player.create_tween()
	_xfade_tween.tween_method(_crossfade_step, 0.0, 1.0, fade)
	_xfade_tween.tween_callback(_finish_crossfade)
	return player


## Lowers the music by `db` for about `seconds` (quick dip, then a smooth return), e.g. under a story caption or a stinger.
## Does nothing if no music is playing. Calling it again restarts the dip.
static func duck_music(db: float = -6.0, seconds: float = 0.4) -> void:
	if not is_instance_valid(_music) or not _music.is_inside_tree():
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = _music.get_tree().create_tween()  # a tree tween, so a track change mid-dip cannot leave the music ducked
	_duck_tween.tween_method(_set_duck, _duck_db, minf(db, 0.0), 0.08)
	_duck_tween.tween_interval(maxf(seconds, 0.0))
	_duck_tween.tween_method(_set_duck, minf(db, 0.0), 0.0, 0.35)


# ---- internal: every music player has a "gain" (0..1, for fades) and shares one ducking offset
static func _refresh(player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.volume_db = linear_to_db(maxf(float(player.get_meta(&"gain", 1.0)), 0.0001)) + _duck_db


static func _set_gain(value: float, player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.set_meta(&"gain", value)
		_refresh(player)


static func _set_duck(db: float) -> void:
	_duck_db = db
	_refresh(_music)
	_refresh(_old_music)


## Looks the two players up each step instead of binding them: either can be freed mid-fade (for example when
## the Pogs overlay that owns the old track closes), and a freed object bound into the tween breaks the callback.
static func _crossfade_step(t: float) -> void:
	if is_instance_valid(_old_music):
		_set_gain(cos(t * PI * 0.5), _old_music)  # equal power: the two gains always satisfy a^2 + b^2 = 1
	if is_instance_valid(_music):
		_set_gain(sin(t * PI * 0.5), _music)


static func _finish_crossfade() -> void:
	if _xfade_tween != null and _xfade_tween.is_valid():
		_xfade_tween.kill()
	_xfade_tween = null
	if is_instance_valid(_old_music):
		_old_music.queue_free()
	_old_music = null
	if is_instance_valid(_music):
		_set_gain(1.0, _music)


## The baked WAV if it has been imported; otherwise render it now (slow, a few seconds) so nothing is silent.
static func _load_music(id: StringName) -> AudioStreamWAV:
	if not MusicSynth.ids().has(id):
		return null
	var path: String = MUSIC_DIR + String(id) + ".wav"
	var stream: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStreamWAV
	if stream == null:
		return MusicSynth.render(id)
	if MusicSynth.is_loop(id) and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		@warning_ignore("integer_division")
		stream.loop_end = stream.data.size() / 2
	return stream
