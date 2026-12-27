extends SceneTree
## R11 screenshot probe: 五门镇 clue hotspots + 2d6 clue-check modal.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r11_shots.gd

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
	await _settle(0.6)
	game.show_screen("adventure")
	await _settle(1.8)
	var w = game.crpg_world

	# --- 1) world: askhistorians quarter with spot pedestal + thread reading stand + handbook clues
	w.warp_to(Vector2(-2.2, -1.75))
	w.facing_dir = Vector2(-0.25, -0.97)
	w.stop()
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(1.0)
	_dump("hotspots")
	await _shot("hotspots")

	# --- 2) ready modal: historian npc check (opened from dialogue choice)
	w.warp_to(Vector2(-1.9, -1.75))
	w.facing_dir = Vector2(-0.2, -0.98)
	game._crpg_open_dialogue("npc_historian", false)
	await _settle(0.8)
	var chk_btn: Button = _find_button(game.crpg_dialog, "Check · ")
	print("[r11] dialogue check button=", chk_btn.text if chk_btn != null else "<missing>")
	if chk_btn != null:
		chk_btn.pressed.emit()
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.5)
	_dump("ready")
	await _shot("ready")

	# --- 3) rolled crit success: dice 6+6, clue card revealed
	game._crpg_roll_check(false, [6, 6])
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.4)
	_dump("check")
	await _shot("check")

	# --- 4) world hotspot failure: spot check 1+2 -> 5 < easy 6, white retry copy
	if game.crpg_check_active:
		game._crpg_close_check_modal()
		await _settle(0.5)
	game._crpg_close_dialogue()
	await _settle(0.3)
	var spot_id: String = "clue_askhistorians_spot"
	game._crpg_start_clue_check(spot_id, "world")
	await _settle(0.6)
	game._crpg_roll_check(false, [1, 2])
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.4)
	_dump("fail")
	await _shot("fail")

	print("[r11] DONE")
	quit(0)


func _dump(tag: String) -> void:
	print("[r11] ", tag, " viewport=", str(root.get_viewport().get_visible_rect().size), " active=", game.crpg_check_active, " clue=", game.crpg_check_clue_id, " phase=", game.crpg_check_phase, " overlay=", game.overlay_host.get_child_count())
	if game.crpg_check_root != null and is_instance_valid(game.crpg_check_root):
		var paper: Node = game.crpg_check_root.find_child("CheckPaper", true, false)
		if paper != null and paper is Control:
			print("[r11] ", tag, " paper_rect=", (paper as Control).get_global_rect())
	if game.crpg_tracker_box != null:
		print("[r11] ", tag, " tracker_header='", game.crpg_pages_lbl.text if game.crpg_pages_lbl != null else "", "' rows=", game.crpg_tracker_box.get_child_count())


func _find_button(node: Node, prefix: String) -> Button:
	if node is Button:
		var b: Button = node
		if b.is_visible_in_tree() and not b.disabled:
			var txt: String = b.text.replace("×", "").strip_edges()
			if txt.begins_with(prefix):
				return b
	for c in node.get_children():
		var r: Button = _find_button(c, prefix)
		if r != null:
			return r
	return null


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
	var path: String = SHOT_DIR + "v4_round-11_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r11] ", path, " size=", str(img.get_size()), " err=", err)
