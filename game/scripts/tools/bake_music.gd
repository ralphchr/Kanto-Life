extends SceneTree
## Renders MusicSynth pieces to game/assets/audio/music/<name>.wav (16 kHz mono, loops are circular so they are seamless).
## Run: godot --headless --path game --script res://scripts/tools/bake_music.gd            (all pieces, a few minutes)
##      godot --headless --path game --script res://scripts/tools/bake_music.gd -- bgm_pogs (just one; run several in parallel)
## Then:  godot --headless --path game --import   (and keep the .wav.import files: they set the loop mode)

const OUT_DIR: String = "res://assets/audio/music/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for id: StringName in MusicSynth.ids():
		if wanted.size() > 0 and not wanted.has(String(id)):
			continue
		var started: int = Time.get_ticks_msec()
		var wav: AudioStreamWAV = MusicSynth.render(id)
		var err: Error = wav.save_to_wav(OUT_DIR + String(id) + ".wav")
		print("%s: %.1f s, save=%s, %d ms" % [id, wav.get_length(), error_string(err), Time.get_ticks_msec() - started])
	quit()
