extends SceneTree
## R14 screenshot probe: 档案室线索笔记（每关 n/3 + 已收录线索文本）与读帖解锁线索卡片.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r14_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.save_path = "res://.cache/r14_shot_save.json"
	_setup_showcase_save()
	game.refresh_header()
	await _settle(0.4)

	# --- 1) archive notebook: 3/3 + 2/3 + 1/3 clue notes with titles/texts, old notebook content kept
	game.archive_tab = "notebook"
	game.archive_sub_filter = "all"
	game.show_screen("archive")
	await _settle(1.2)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.3)
	_dump_notebook()
	await _shot("notebook")

	# --- 2) reading a game post from archive unlocks that gate's thread clue (first time +8 XP)
	game.save.rpg.clues.erase("clue_explainlikeimfive_thread")
	game.archive_tab = "posts"
	game.archive_sub_filter = "explainlikeimfive"
	game.refresh_header()
	game.show_screen("archive")
	await _settle(0.8)
	game.show_post_modal("e1")
	await _settle(0.55)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.15)
	_dump_unlock()
	await _shot("unlock")

	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r14_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r14] DONE")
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
	rpg["xp"] = 420
	rpg["level"] = 4
	rpg["skill_points"] = 2
	rpg["attr_points"] = 1
	rpg["skill_points_spent"] = 2
	rpg["attr_points_spent"] = 0
	rpg["rewards_claimed_level"] = 4
	rpg["migrated_from"] = "v3.1"
	rpg["milestones"] = ["Lv2 · Second Thought Cabinet slot", "Lv3 · All four stationery slots open", "Lv4 · +1 attribute point; third Thought Cabinet slot"]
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
	game.save["crpg"]["met"] = {"npc_historian": true, "npc_mod": true}
	game.save["stages"]["0"] = {
		"attempts": 2, "best": 92, "mastered": true, "task_id": "", "mode": "History Answer",
		"last_text": "Medieval towns were not simply rivers of sewage; they were unevenly regulated by guilds and councils.",
		"last_words": 128, "last_score": 92,
		"last_feedback": ["Name the date up front, then let the evidence land.", "Add a concession in the second paragraph to steady the argument."],
		"updated": "2026-12-26 15:00"
	}
	game.save["stages"]["1"] = {
		"attempts": 1, "best": 84, "mastered": true, "task_id": "", "mode": "Debate Reply",
		"last_text": "The dispute is less about volume than about who bears the cost of the policy.",
		"last_words": 104, "last_score": 84,
		"last_feedback": ["Define the dispute first, then unfold who bears the cost."],
		"updated": "2026-12-25 21:10"
	}
	game.save["studio_draft"] = {"stage": 0, "thread": 0, "text": "", "mode": "History Answer"}


func _dump_notebook() -> void:
	print("[r14] notebook viewport=", str(root.get_viewport().get_visible_rect().size), " screen=", game.current_screen, " tab=", game.archive_tab)
	var ds = game.get_node("/root/DataStore")
	var all_defs: Array = ds.rpg_clues()
	var found_n: int = 0
	for c in all_defs:
		if bool(game.save.rpg.clues.get(str(c.get("id", "")), false)):
			found_n += 1
	for sid in game.archive_notebook_clue_headers.keys():
		var hl = game.archive_notebook_clue_headers.get(sid)
		print("[r14] notebook header ", sid, " = ", hl.text if hl != null else "<null>")
	var rows0: Array = game.archive_notebook_clue_rows.get("askhistorians", [])
	for i in range(rows0.size()):
		var r: Dictionary = rows0[i]
		var cell: Control = r.get("cell", null)
		print("[r14] row0 #", i, " kind=", r.get("kind", ""), " found=", r.get("found", false), " title=", r.get("title", ""), " rect=", cell.get_global_rect() if cell != null else Rect2())
	print("[r14] total clues=", found_n, "/", all_defs.size(), " overlay=", game.overlay_host.get_child_count())


func _dump_unlock() -> void:
	var res: Dictionary = game.post_modal_clue_result
	var card: Control = game.post_modal_clue_card
	print("[r14] unlock viewport=", str(root.get_viewport().get_visible_rect().size), " screen=", game.current_screen, " overlay=", game.overlay_host.get_child_count())
	print("[r14] unlock ok=", res.get("ok", false), " new=", res.get("new", false), " clue=", res.get("clue_id", ""), " stage=", res.get("stage_id", ""), " xp_gained=", res.get("xp_gained", 0), " rpg.xp=", int(game.save.rpg.xp))
	print("[r14] unlock card rect=", card.get_global_rect() if card != null and is_instance_valid(card) else Rect2(), " toast=", game.toast_label.text if game.toast_label != null else "")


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
	var path: String = SHOT_DIR + "v4_round-14_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r14] ", path, " size=", str(img.get_size()), " err=", err)