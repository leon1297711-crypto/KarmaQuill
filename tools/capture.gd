extends SceneTree
## Dev helper: load Main.tscn, let the 3D + UI settle, save a PNG and quit.
## Usage: godot --path D:/KarmaQuill-godot --script res://tools/capture.gd -- --screen=launch --out=D:/KarmaQuill-godot/docs/screenshots/launch.png

func _initialize() -> void:
	var out_path: String = "res://docs/screenshots/capture.png"
	var wait_frames: int = 16
	var size_arg: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
		elif a.begins_with("--frames="):
			wait_frames = int(a.substr(9))
		elif a.begins_with("--size="):
			size_arg = a.substr(7)
	var packed: PackedScene = load("res://scenes/Main.tscn")
	if packed == null:
		push_error("Cannot load Main.tscn")
		quit(1)
		return
	var main: Node = packed.instantiate()
	root.add_child(main)
	# Park the OS cursor in the header corner so hover tooltips from the previous cursor position
	# (@OS mouse) don't photobomb CRPG screenshots.
	Input.warp_mouse(Vector2(4, 4))
	if size_arg.contains("x"):
		var parts: PackedStringArray = size_arg.split("x")
		root.get_window().size = Vector2i(int(parts[0]), int(parts[1]))
	for i in range(wait_frames):
		await process_frame
	await create_timer(0.35).timeout
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var err: int = img.save_png(out_path)
	print("[capture] saved=%s size=%s err=%d" % [out_path, str(img.get_size()), err])
	quit(0)