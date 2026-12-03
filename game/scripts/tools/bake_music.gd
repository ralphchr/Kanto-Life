extends SceneTree
## Renders every MusicSynth piece to game/assets/audio/music/<name>.wav.
## Run: godot --headless --path game --script res://scripts/tools/bake_music.gd

const OUT_DIR: String = "res://assets/audio/music/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for id: StringName in MusicSynth.ids():
		var started: int = Time.get_ticks_msec()
		var wav: AudioStreamWAV = MusicSynth.render(id)
		var err: Error = wav.save_to_wav(OUT_DIR + String(id) + ".wav")
		print("%s: %.1f s, save=%s, %d ms" % [id, wav.get_length(), error_string(err), Time.get_ticks_msec() - started])
	quit()
