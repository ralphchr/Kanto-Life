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
	var frames: int = int(args[2]) if args.size() > 2 and args[2].is_valid_int() else 30
	var scene: Node = null
	if args[0].ends_with(".gd"):
		# a script that makes its own UI (for example res://scripts/ui/loading_screen.gd)
		scene = (load(args[0]) as GDScript).new() as Node
	else:
		var packed: PackedScene = load(args[0]) as PackedScene
		if packed != null:
			scene = packed.instantiate()
	if scene == null:
		printerr("Could not load scene: %s" % args[0])
		quit(2)
		return
	root.add_child(scene)
	await process_frame  # let the scene finish _ready() before touching it
	if args.has("demo") and scene.has_method("demo"):
		scene.call("demo")
	_street_args(scene, args)
	for arg: String in args:
		if arg.begins_with("call=") and scene.has_method(arg.substr(5)):
			scene.call(arg.substr(5))  # for example call=open (pause menu)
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


## Street options (any scene with demo_set_state): hour=18.5 sets the clock, "rain" turns rain on,
## player=4.0 puts the player at that x. Example: ... -- res://scenes/hub/hub.tscn shots/dusk.png 40 hour=18.5
func _street_args(scene: Node, args: PackedStringArray) -> void:
	var hour: float = -1.0
	for arg: String in args:
		if arg.begins_with("hour="):
			hour = float(arg.substr(5))
		elif arg.begins_with("player="):
			var player: Node3D = scene.get_node_or_null("Player") as Node3D
			if player != null:
				player.position.x = float(arg.substr(7))
	if hour >= 0.0 and scene.has_method("demo_set_state"):
		var state: Object = scene.get("_game_state") as Object
		if state != null:
			state.call("set_minute_of_day", int(hour * 60.0))
		scene.call("demo_set_state", hour / 24.0, args.has("rain"))
