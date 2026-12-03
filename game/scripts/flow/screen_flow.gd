extends RefCounted
## Glue for TransitionFx: made under the root (so it survives a scene change), wired to SoundBank,
## and swallowing all input until it is freed. The caller frees it after play_out.


class InputBlocker extends Node:
	func _input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()


static func new_fx(tree: SceneTree) -> TransitionFx:
	var fx: TransitionFx = TransitionFx.new()
	tree.root.add_child(fx)
	fx.add_child(InputBlocker.new())
	# sounds go under the root so freeing the transition does not cut them off
	fx.sfx.connect(SoundBank.play_sfx.bind(tree.root))
	return fx


## Fade out, switch scenes, fade in. Static, so it keeps running after the calling scene is freed.
static func change_scene(tree: SceneTree, path: String) -> void:
	var fx: TransitionFx = new_fx(tree)
	await fx.play_in(&"fade")
	tree.change_scene_to_file(path)
	await tree.scene_changed
	await tree.process_frame  # building a scene stalls a frame; do not let the fade skip over it
	await fx.play_out(&"fade")
	fx.queue_free()
