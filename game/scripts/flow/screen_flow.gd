extends RefCounted
## Glue for LoadingScreen & TransitionFx: made under the root (so it survives a scene change),
## wired to SoundBank, and swallowing all input until it is freed.


class InputBlocker extends Node:
	func _input(event: InputEvent) -> void:
		# GamepadKeys must see the release, or it thinks the button is still held and drops the next press
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			return
		get_viewport().set_input_as_handled()


static func new_fx(tree: SceneTree) -> TransitionFx:
	var fx: TransitionFx = TransitionFx.new()
	tree.root.add_child(fx)
	fx.add_child(InputBlocker.new())
	# sounds go under the root so freeing the transition does not cut them off
	fx.sfx.connect(SoundBank.play_sfx.bind(tree.root))
	return fx


## Shows the dynamic LoadingScreen, threaded-loads the target scene, switches to it, and fades out.
static func change_scene(tree: SceneTree, path: String) -> void:
	var loader: LoadingScreen = LoadingScreen.new()
	tree.root.add_child(loader)
	loader.add_child(InputBlocker.new())
	SoundBank.crossfade_music(&"bgm_loading", loader, 0.6)
	await loader.play_in()

	ResourceLoader.load_threaded_request(path)
	var progress: Array = []
	var elapsed: float = 0.0
	var min_show_time: float = 1.4
	var packed: PackedScene = null

	while true:
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path, progress)
		var raw_p: float = float(progress[0]) if not progress.is_empty() else 0.0
		var time_p: float = clampf(elapsed / min_show_time, 0.0, 1.0)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			loader.set_progress(minf(1.0, time_p))
			if elapsed >= min_show_time:
				packed = ResourceLoader.load_threaded_get(path) as PackedScene
				break
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			break
		else:
			loader.set_progress(minf(raw_p, time_p))
		await tree.process_frame
		elapsed += tree.root.get_process_delta_time()

	if packed != null:
		tree.change_scene_to_packed(packed)
		packed = null  # held through the fade, it outlives the renderer if the game is closed now, and crashes
	else:
		tree.change_scene_to_file(path)
	await tree.scene_changed
	await tree.process_frame  # building a scene stalls a frame; do not let the fade skip over it
	await loader.play_out()
	loader.queue_free()
