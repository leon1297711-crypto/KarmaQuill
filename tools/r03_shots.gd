extends SceneTree
## R03 temporary screenshot probe: launch / home / campaign / studio / archive / real / settings / adventure (v4 skin).
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r03_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.refresh_header()
	await _shot("launch")
	game.show_screen("home")
	await _shot("home")
	game.show_screen("campaign")
	await _shot("campaign")
	game.show_screen("studio", {"stage": 0})
	await _frames(6)
	game._demo_fill_text()
	await _shot("studio")
	game.show_screen("archive")
	await _shot("archive")
	game.show_screen("real")
	await _shot("real")
	game.show_screen("adventure")
	await _frames(30)
	await _shot("adventure")
	game.show_settings_modal()
	await _shot("settings")
	print("[r03_shots] DONE")
	quit(0)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _shot(tag: String) -> void:
	await _frames(6)
	await create_timer(0.35).timeout
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = SHOT_DIR + "v4_round-03_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r03_shots] %s size=%s err=%d" % [path, str(img.get_size()), err])