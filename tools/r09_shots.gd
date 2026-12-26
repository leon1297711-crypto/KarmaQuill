extends SceneTree
## R09 screenshot probe: v4 dialogue HUD (PortraitFrame + lines/choices + 6 inner voices).
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r09_shots.gd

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

	# --- available state (historian) at 1440x860
	w.warp_to_npc("npc_historian", 1.25)
	game._crpg_open_dialogue("npc_historian", false)
	await _settle(1.1)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.4)
	_dump("available")
	await _shot("dialogue")

	# --- re-render keeps the same frame + live rig alive (问问写作技巧)
	game._crpg_ask_flavor(game.get_node("/root/DataStore").crpg_npc("npc_historian"))
	await _settle(0.6)
	print("[r09] after_flavor frame_valid=", is_instance_valid(game.crpg_portrait_frame), " rig_valid=", is_instance_valid(game.crpg_portrait_rig), " rig_in_frame=", game.crpg_portrait_rig.get_parent() == game.crpg_portrait_frame.get_portrait_slot().get_child(0).get_parent() if game.crpg_portrait_rig.get_parent() != null else false)
	print("[r09] after_flavor extra=", game.crpg_dialog_extra)
	_dump("after_flavor")

	# --- ready state (historian mastered, not claimed)
	game.save.stages["0"]["mastered"] = true
	game.save.stages["0"]["attempts"] = 1
	game.save.stages["0"]["best"] = 92
	game._crpg_open_dialogue("npc_historian", false)
	await _settle(0.9)
	_dump("ready")
	await _shot("dialogue_ready")

	# --- locked state (teacher, karma 0 < 120)
	game.save = game._default_save()
	game._on_crpg_npc_interact("npc_teacher")
	await _settle(0.9)
	_dump("locked")
	await _shot("dialogue_locked")

	# --- 1180x700 readability pass (available historian again)
	game._crpg_close_dialogue()
	if game.crpg_world != null:
		game.crpg_world.stop()
	DisplayServer.window_set_size(Vector2i(1180, 700))
	await _settle(1.2)
	game._crpg_open_dialogue("npc_historian", true)
	await _settle(1.0)
	Input.warp_mouse(Vector2(1170, 694))
	await _settle(0.4)
	_dump("1180")
	await _shot("dialogue_1180")

	print("[r09] DONE")
	quit(0)


func _dump(tag: String) -> void:
	var dlg_rect: Rect2 = game.crpg_dialog.get_global_rect()
	var frame_rect: Rect2 = game.crpg_portrait_frame.get_global_rect()
	var voice_rect: Rect2 = game.crpg_voice_column.get_global_rect()
	var rig_rect: Rect2 = game.crpg_portrait_rig.get_global_rect()
	print("[r09] ", tag, " viewport=", str(root.get_viewport().get_visible_rect().size), " dlg=", dlg_rect, " frame=", frame_rect, " rig=", rig_rect, " voice=", voice_rect)
	print("[r09] ", tag, " frame_text name='", game.crpg_portrait_frame.get_name_text(), "' status='", game.crpg_portrait_frame.get_status_text(), "' sub='", game.crpg_portrait_frame.get_subtitle(), "'")
	print("[r09] ", tag, " voices n=", game.crpg_voice_column.get_voice_count(), " active=", game.crpg_voice_column.get_active_ids(), " ids=", game.crpg_voice_column.get_voice_ids())
	for vid in game.crpg_voice_column.get_voice_ids():
		var row: PanelContainer = game.crpg_voice_column.get_row_panel(vid)
		print("[r09] ", tag, "   voice ", vid, " rect=", row.get_global_rect() if row != null else Rect2(), " line='", game.crpg_voice_column.get_displayed_line(vid), "' active=", game.crpg_voice_column.is_active(vid))
	print("[r09] ", tag, " rig=", game.crpg_portrait_rig.get_debug_info())
	print("[r09] ", tag, " buttons=", _buttons(game.crpg_dialog))


func _buttons(n: Node) -> Array:
	var out: Array = []
	if n is Button and n.visible:
		out.append(str((n as Button).text))
	for c in n.get_children():
		out.append_array(_buttons(c))
	return out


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
	var path: String = SHOT_DIR + "v4_round-09_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r09] ", path, " size=", str(img.get_size()), " err=", err)