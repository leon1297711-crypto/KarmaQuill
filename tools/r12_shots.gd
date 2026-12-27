extends SceneTree
## R12 screenshot probe: 角色面板 (4 attributes / 6 skills / XP bar / 5-gate reputation) + allocation feedback.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r12_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	_setup_showcase_save()
	game.refresh_header()
	await _settle(0.6)
	game.show_screen("adventure")
	await _settle(1.8)
	var w = game.crpg_world
	w.warp_to(Vector2(0.1, 1.7))
	w.facing_dir = Vector2(0.0, -1.0)
	w.stop()
	await _settle(0.6)

	# --- 1) character panel with 2 skill points + 1 attribute point available
	game.show_character_panel()
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.4)
	_dump("character")
	await _shot("character")

	# --- 2) after clicking + on 考据 (4 -> 5): rebuilt rows + toast feedback
	var erow = game.char_skill_rows.get("evidence")
	if erow != null:
		erow.press_plus()
	await _settle(0.6)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.25)
	_dump("spent")
	await _shot("character_spent")

	print("[r12] DONE")
	quit(0)


func _setup_showcase_save() -> void:
	game.save["karma"] = 820
	game.save["coins"] = 46
	game.save["inspiration"] = 3
	game.save["xp"] = 312
	game.save["save_version"] = 4
	game.save["streak"] = 4
	game.save["best_streak"] = 6
	var rpg: Dictionary = game.save["rpg"]
	rpg["xp"] = 420
	rpg["level"] = 4
	rpg["skill_points"] = 2
	rpg["attr_points"] = 1
	rpg["skill_points_spent"] = 2
	rpg["attr_points_spent"] = 0
	rpg["rewards_claimed_level"] = 4
	rpg["migrated_from"] = "v3.1"
	rpg["milestones"] = ["Lv2 · 2 thought slot(s)", "Lv3 · All four stationery slots open", "Lv4 · 3 thought slot(s)"]
	rpg["attributes"] = {"intellect": 2, "psyche": 1, "expression": 1, "composure": 1}
	rpg["skills"] = {"evidence": 4, "logic": 3, "rhetoric": 3, "empathy": 2, "oratory": 2, "composure": 3}
	rpg["reputation"] = {
		"askhistorians": 44, "neutralpolitics": 22, "amitheasshole": 30,
		"explainlikeimfive": 8, "historymemes": 3
	}
	var clues: Dictionary = rpg.get("clues", {})
	if clues.is_empty():
		rpg["clues"] = {"clue_askhistorians_npc": true, "clue_askhistorians_spot": true, "clue_askhistorians_thread": true}
	game.save["crpg"]["met"] = {"npc_historian": true, "npc_mod": true}


func _dump(tag: String) -> void:
	print("[r12] ", tag, " viewport=", str(root.get_viewport().get_visible_rect().size), " panel_open=", game.char_panel_open, " overlay=", game.overlay_host.get_child_count())
	if game.char_panel_paper != null and is_instance_valid(game.char_panel_paper):
		print("[r12] ", tag, " paper_rect=", game.char_panel_paper.get_global_rect(), " min=", game.char_panel_paper.get_combined_minimum_size())
	if game.char_skill_points_lbl != null:
		print("[r12] ", tag, " points='", game.char_skill_points_lbl.text, "' / '", game.char_attr_points_lbl.text, "' xp_caption='", game.char_xp_info_lbl.text, "'")
	if game.char_xp_bar != null:
		print("[r12] ", tag, " xpbar lv=", game.char_xp_bar.level, " xp=", game.char_xp_bar.xp, "/", game.char_xp_bar.xp_needed, " ratio=", game.char_xp_bar.get_ratio())
	if game.toast_label != null:
		print("[r12] ", tag, " toast_visible=", game.toast_panel.visible, " toast='", game.toast_label.text, "'")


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
	var path: String = SHOT_DIR + "v4_round-12_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r12] ", path, " size=", str(img.get_size()), " err=", err)