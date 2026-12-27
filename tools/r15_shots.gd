extends SceneTree
## R15 screenshot probe: 思维阁（8 条思绪 / 3 槽位 / 已解锁与锁定条件 / 装备后 toast）.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r15_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.save_path = "res://.cache/r15_shot_save.json"
	_setup_showcase_save()
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	await _settle(1.8)
	game.refresh_header()
	game._crpg_refresh_all()
	await _settle(0.5)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.2)

	# --- 1) thought cabinet: 2/3 equipped (iron + warm), 6 unlocked / 2 locked, 8 cards + 3 slot cards
	game.show_thought_cabinet()
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.25)
	_dump_panel("thoughts")
	await _shot("thoughts")

	# --- 2) click 装备 on night_lamp: slot 3/3 filled, remaining unlocked cards flip to 槽位已满, toast + summary
	if game.thought_cards.has("night_lamp"):
		game.thought_cards["night_lamp"].btn.pressed.emit()
		await _settle(0.45)
		Input.warp_mouse(Vector2(1432, 854))
		await _settle(0.15)
	_dump_panel("equipped")
	await _shot("thoughts_equipped")

	game.close_thought_cabinet()
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r15_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r15] DONE")
	quit(0)


func _setup_showcase_save() -> void:
	game.save["karma"] = 820
	game.save["coins"] = 46
	game.save["inspiration"] = 3
	game.save["xp"] = 312
	game.save["save_version"] = 4
	game.save["streak"] = 4
	game.save["best_streak"] = 6
	game.save["mastered_questions"] = ["h1", "h2", "p1", "a1"]
	game.save["stats"] = {"submissions": 7, "total_words": 820, "warnings": 2, "sum_score": 560}
	var rpg: Dictionary = game.save["rpg"]
	rpg["xp"] = 360
	rpg["level"] = 4
	rpg["skill_points"] = 2
	rpg["attr_points"] = 1
	rpg["skill_points_spent"] = 2
	rpg["attr_points_spent"] = 1
	rpg["rewards_claimed_level"] = 4
	rpg["migrated_from"] = "v3.1"
	rpg["milestones"] = ["Lv2 · 2 thought slot(s)", "Lv3 · All four stationery slots open", "Lv4 · 3 thought slot(s)"]
	rpg["attributes"] = {"intellect": 2, "psyche": 1, "expression": 1, "composure": 1}
	rpg["skills"] = {"evidence": 4, "logic": 3, "rhetoric": 3, "empathy": 2, "oratory": 2, "composure": 3}
	rpg["reputation"] = {
		"askhistorians": 44, "neutralpolitics": 22, "amitheasshole": 30,
		"explainlikeimfive": 8, "historymemes": 3
	}
	rpg["clues"] = {
		"clue_askhistorians_npc": true, "clue_askhistorians_spot": true, "clue_askhistorians_thread": true,
		"clue_neutralpolitics_npc": true, "clue_neutralpolitics_thread": true,
		"clue_amitheasshole_npc": true,
		"clue_explainlikeimfive_npc": true,
		"clue_explainlikeimfive_spot": true
	}
	rpg["thoughts_unlocked"] = ["iron_evidence", "warm_rhetoric", "hold_conclusion", "five_gates_regular", "night_lamp", "unashamed_question"]
	rpg["thoughts_equipped"] = ["iron_evidence", "warm_rhetoric"]
	game.save["badges"] = ["first_reply", "historian", "diplomat"]
	game.save["crpg"]["met"] = {"npc_historian": true, "npc_mod": true}
	game.save["stages"]["0"] = {
		"attempts": 2, "best": 92, "mastered": true, "task_id": "", "mode": "History Answer",
		"last_text": "Medieval towns were not simply rivers of sewage; they were unevenly regulated by guilds and councils.",
		"last_words": 128, "last_score": 92,
		"last_feedback": ["Name the date up front, then let the evidence land.", "Add a concession in the second paragraph to steady the argument."],
		"updated": "2026-12-26 15:00"
	}
	game.save["studio_draft"] = {"stage": 0, "thread": 0, "text": "", "mode": "History Answer"}


func _dump_panel(tag: String) -> void:
	print("[r15] ", tag, " viewport=", str(root.get_viewport().get_visible_rect().size), " screen=", game.current_screen, " overlay=", game.overlay_host.get_child_count(), " panel_open=", game.thought_panel_open)
	print("[r15] ", tag, " paper rect=", game.thought_panel_paper.get_global_rect() if game.thought_panel_paper != null else Rect2())
	print("[r15] ", tag, " slots=", game.thought_slots_pill_lbl.text if game.thought_slots_pill_lbl != null else "", " unlocked=", game.thought_unlocked_pill_lbl.text if game.thought_unlocked_pill_lbl != null else "", " summary=", game.thought_summary_lbl.text if game.thought_summary_lbl != null else "")
	print("[r15] ", tag, " equipped=", str(game.save.rpg.thoughts_equipped), " radius=", game.crpg_world.hotspot_screen_radius if game.crpg_world != null else -1.0, " toast=", game.toast_label.text if game.toast_label != null else "")
	for i in range(game.thought_slot_widgets.size()):
		var sw: Dictionary = game.thought_slot_widgets[i]
		var sl: Label = sw.get("name_lbl", null)
		print("[r15] ", tag, " slot#", i + 1, " title=", sw.get("title_lbl", null).text if sw.get("title_lbl", null) != null else "", " main=", sl.text if sl != null else "", " rect=", sw.get("panel", null).get_global_rect() if sw.get("panel", null) != null else Rect2())
	for tid in game.thought_cards.keys():
		var c: Dictionary = game.thought_cards[tid]
		var card: Control = c.get("card", null)
		var btn: Button = c.get("btn", null)
		var cond: Label = c.get("condition_lbl", null)
		print("[r15] ", tag, " card ", tid, " rect=", card.get_global_rect() if card != null else Rect2(), " btn=", btn.text if btn != null else "", " disabled=", btn.disabled if btn != null else false, " btn_rect=", btn.get_global_rect() if btn != null else Rect2(), " cond=", cond.text if cond != null else "")


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _settle(seconds: float) -> void:
	await create_timer(seconds).timeout
	await _frames(8)


func _shot(tag: String) -> void:
	await _frames(6)
	await create_timer(0.2).timeout
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = SHOT_DIR + "v4_round-15_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r15] ", path, " size=", str(img.get_size()), " err=", err)