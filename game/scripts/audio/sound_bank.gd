class_name SoundBank
extends RefCounted
## One-line audio for any scene:
##   SoundBank.play_sfx(&"store_coin", self)
##   SoundBank.play_music(&"bgm_hub_day", self)
##   SoundBank.stop_music()            # or stop_music(1.0) to fade out over a second

const MUSIC_DIR: String = "res://assets/audio/music/"

static var _music: AudioStreamPlayer = null
static var _music_id: StringName = &""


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
	player.play()
	_music = player
	_music_id = id
	return player


static func stop_music(fade: float = 0.0) -> void:
	if is_instance_valid(_music):
		var player: AudioStreamPlayer = _music
		if fade > 0.0 and player.is_inside_tree():
			var tween: Tween = player.create_tween()
			tween.tween_property(player, "volume_db", -60.0, fade)
			tween.tween_callback(player.queue_free)
		else:
			player.queue_free()
	_music = null
	_music_id = &""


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
		stream.loop_end = stream.data.size() / 2
	return stream
