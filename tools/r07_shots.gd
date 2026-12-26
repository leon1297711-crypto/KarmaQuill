extends SceneTree
## R07 temporary screenshot probe: painted study/town/archive scenes + classic fallback.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r07_shots.gd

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
	await _settle(0.8)
	await _shot("launch")
	game.show_screen("home")
	await _settle(0.8)
	await _shot("home")
	game.show_screen("studio", {"stage": 0})
	await _frames(6)
	game._demo_fill_text()
	await _settle(0.8)
	await _shot("studio")
	game.show_screen("campaign")
	await _settle(1.2)
	await _shot("campaign")
	game.show_screen("archive")
	await _settle(1.2)
	await _shot("archive")
	game.show_screen("real")
	await _settle(1.0)
	await _shot("real")
	game.show_screen("adventure")
	await _settle(1.6)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.5)
	await _shot("adventure")
	print("[r07_shots] debug=", game.scene3d.get_debug_info())
	# fallback check: classic v3.1 GLBs still work through set_backdrop("classic")
	game.scene3d.set_backdrop("classic")
	await _settle(1.2)
	await _shot("classic_adventure")
	print("[r07_shots] classic debug=", game.scene3d.get_debug_info())
	game.scene3d.set_backdrop("painted")
	await _settle(0.4)
	print("[r07_shots] painted debug=", game.scene3d.get_debug_info())
	print("[r07_shots] DONE")
	quit(0)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _settle(seconds: float) -> void:
	await create_timer(seconds).timeout
	await _frames(8)


func _shot(tag: String) -> void:
	await _frames(6)
	await create_timer(0.35).timeout
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = SHOT_DIR + "v4_round-07_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r07_shots] %s size=%s err=%d" % [path, str(img.get_size()), err])