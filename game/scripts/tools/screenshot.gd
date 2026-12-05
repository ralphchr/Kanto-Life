extends SceneTree
## Saves a screenshot of any scene, so you (or an AI tool) can look at it without opening the editor.
## Needs rendering, so do NOT use --headless. Run from the repo folder:
##
##   <godot> --path game --resolution 1280x720 --script res://scripts/tools/screenshot.gd -- <scene> <out.png> [frames] [demo]
##
## <scene>   a scene path, for example res://scenes/store/store_view.tscn
## <out.png> where to save. A relative path is relative to the repo folder (the folder with SConstruct).
## [frames]  how many frames to wait before the picture (default 30)
## [demo]    the word "demo": calls the scene's demo() method first, if it has one (the activity screens do)
## Example:   godot --path game --resolution 1280x720 --script res://scripts/tools/screenshot.gd -- res://scenes/store/store_view.tscn shots/store.png 30 demo

func _initialize() -> void:
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("Usage: -- <scene path> <out.png> [frames] [demo]")
		quit(2)
		return
	var packed: PackedScene = load(args[0]) as PackedScene
	if packed == null:
		printerr("Could not load scene: %s" % args[0])
		quit(2)
		return
	var frames: int = int(args[2]) if args.size() > 2 and args[2].is_valid_int() else 30
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	await process_frame  # let the scene finish _ready() before touching it
	if args.has("demo") and scene.has_method("demo"):
		scene.call("demo")
	for i: int in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var out: String = args[1]
	if not out.is_absolute_path():
		out = ProjectSettings.globalize_path("res://").path_join("..").path_join(out).simplify_path()
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var err: int = root.get_viewport().get_texture().get_image().save_png(out)
	print("SCREENSHOT %s (error code %d)" % [out, err])
	quit(0 if err == OK else 1)
