class_name SoundBank
extends RefCounted
## One-line audio for any scene:
##   SoundBank.play_sfx(&"store_coin", self)
##   SoundBank.play_music(&"bgm_hub_day", self)
##   SoundBank.stop_music()            # or stop_music(1.0) to fade out over a second
##   SoundBank.crossfade_music(&"bgm_hub_night", self, 3.0)   # day <-> night without a cut
##   SoundBank.duck_music()            # music down 6 dB for 0.4 s (story captions, stingers)

const MUSIC_DIR: String = "res://assets/audio/music/"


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


## Plays a music piece (bgm_*), replacing whatever music is playing. Legacy loop ids route to their
## rotating MusicPlayer playlist; stingers and direct tracks play as-is.
static func play_music(id: StringName, parent: Node) -> AudioStreamPlayer:
	if MusicPlayer.LEGACY_CONTEXT.has(id):
		return MusicPlayer.play_context(StringName(MusicPlayer.LEGACY_CONTEXT[id]), parent, 0.0)
	return MusicPlayer.play_track(id, parent, MusicSynth.is_loop(id), 0.0)


## Starts or crossfades to a named rotating playlist context (see MusicPlayer.PLAYLISTS).
static func play_music_context(context: StringName, parent: Node, fade: float = MusicPlayer.CROSSFADE_SECONDS) -> AudioStreamPlayer:
	return MusicPlayer.play_context(context, parent, fade)


static func stop_music(fade: float = 0.0) -> void:
	MusicPlayer.stop(fade)


## Switches to another music piece or playlist context with an equal-power crossfade (1..2 s).
static func crossfade_music(id: StringName, parent: Node, seconds: float = MusicPlayer.CROSSFADE_SECONDS) -> AudioStreamPlayer:
	if MusicPlayer.PLAYLISTS.has(id):
		return MusicPlayer.play_context(id, parent, seconds)
	if MusicPlayer.LEGACY_CONTEXT.has(id):
		return MusicPlayer.play_context(StringName(MusicPlayer.LEGACY_CONTEXT[id]), parent, seconds)
	return MusicPlayer.play_track(id, parent, MusicSynth.is_loop(id), seconds)


## Lowers the music by `db` for about `seconds` (quick dip, then a smooth return), e.g. under a story caption or a stinger.
## Does nothing if no music is playing. Calling it again restarts the dip.
static func duck_music(db: float = -6.0, seconds: float = 0.4) -> void:
	MusicPlayer.duck(db, seconds)
