extends SceneTree
## R17 screenshot probe: 书报亭文具商店（4 槽笔/墨/纸/灯 · 12 件商品 · 墨币购买 / 装备 / 卸下 · 效果汇总）.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r17_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.save_path = "res://.cache/r17_shot_save.json"
	_setup_showcase_save()
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	await _settle(1.8)
	game.refresh_header()
	game._crpg_refresh_all()
	await _settle(0.5)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.2)

	# --- 1) shop: 4 slots equipped, 12 items with 已装备 / 已拥有 / 可购买 / 墨币不足 states
	game.show_stationery_shop()
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.25)
	_dump_shop()
	await _shot("shop")

	# --- 2) buy 午夜蓝墨 (70) then equip -> coins 30, owned 7/12, summary switches to 逻辑检定 +1, toast
	game._shop_buy("ink_midnight")
	await _settle(0.3)
	game._shop_equip("ink_midnight")
	await _settle(0.35)
	_dump_equipped()
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.2)
	await _shot("shop_equipped")

	game.close_stationery_shop()
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r17_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r17] DONE")
	quit(0)


func _setup_showcase_save() -> void:
	var ds = game.get_node("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var camp: Array = ds.campaign()
	var h: Array = camp[0]["threads"]
	var p: Array = camp[1]["threads"]
	var h1: String = str(h[0])
	var h2: String = str(h[1])
	var p1: String = str(p[0])
	game.save["karma"] = 420
	game.save["coins"] = 100
	game.save["inspiration"] = 3
	game.save["xp"] = 65
	game.save["save_version"] = 4
	game.save["streak"] = 4
	game.save["best_streak"] = 6
	game.save["badges"] = ["first_reply", "historian", "diplomat", "karma100"]
	game.save["stats"] = {"submissions": 7, "total_words": 760, "warnings": 1, "sum_score": 588}
	game.save["mastered_questions"] = [h1, h2, p1]
	game.save["read_posts"] = [h1, h2, p1]
	game.save["question_progress"] = {
		h1: {"best": 94, "attempts": 2, "last_score": 94, "updated": "2026-12-26"},
		h2: {"best": 90, "attempts": 1, "last_score": 90, "updated": "2026-12-26"},
		p1: {"best": 90, "attempts": 2, "last_score": 86, "updated": "2026-12-26"}
	}
	game.save["stages"]["0"] = {
		"attempts": 2, "best": 94, "mastered": true, "task_id": h1, "mode": "History Answer",
		"last_text": "", "last_words": 132, "last_score": 94, "last_feedback": [], "updated": "2026-12-26 15:00"
	}
	game.save["stages"]["1"] = {
		"attempts": 2, "best": 90, "mastered": true, "task_id": p1, "mode": "Policy Brief",
		"last_text": "", "last_words": 120, "last_score": 86, "last_feedback": [], "updated": "2026-12-26 15:10"
	}
	game.save["crpg"] = {"met": ["npc_historian", "npc_mod", "npc_clerk"], "claimed": {"1": true}, "pages": {}}
	game.save["studio_draft"] = {"stage": 0, "thread": 0, "text": "", "mode": "History Answer"}
	var rpg: Dictionary = game.save["rpg"]
	rpg["xp"] = 245
	rpg["level"] = 3
	rpg["rewards_claimed_level"] = 3
	rpg["skill_points"] = 1
	rpg["attr_points"] = 0
	rpg["skill_points_spent"] = 1
	rpg["attr_points_spent"] = 0
	rpg["migrated_from"] = "v3.1"
	rpg["milestones"] = ["Lv2 · 2 thought slot(s)", "Lv3 · All four stationery slots open"]
	rpg["attributes"] = {"intellect": 2, "psyche": 1, "expression": 0, "composure": 1}
	rpg["skills"] = {"evidence": 4, "logic": 3, "rhetoric": 3, "empathy": 2, "oratory": 1, "composure": 2}
	rpg["reputation"] = {
		"askhistorians": 78, "neutralpolitics": 55, "amitheasshole": 34,
		"explainlikeimfive": 16, "historymemes": 4
	}
	var clues: Dictionary = {}
	var want_counts: Array = [3, 2, 2, 0, 0]
	for gi in range(camp.size()):
		var sid: String = str(camp[gi].get("id", ""))
		var defs: Array = RpgSystem.clues_for_stage(sid, content)
		for ci in range(mini(int(want_counts[gi]), defs.size())):
			clues[str(defs[ci].get("id", ""))] = true
	rpg["clues"] = clues
	rpg["thoughts_unlocked"] = ["iron_evidence", "warm_rhetoric", "hold_conclusion", "five_gates_regular", "night_lamp", "unashamed_question"]
	rpg["thoughts_equipped"] = ["night_lamp"]
	rpg["stationery_owned"] = ["nib_brass", "nib_wolf", "ink_archive_waterproof", "paper_archive_grid", "paper_old_blotter", "lamp_kerosene"]
	rpg["stationery_equipped"] = {"nib": "nib_brass", "ink": "ink_archive_waterproof", "paper": "paper_archive_grid", "lamp": "lamp_kerosene"}
	RpgSystem.ensure_rpg(game.save, rules, content)
	game.save["rpg"] = rpg


func _dump_shop() -> void:
	print("[r17] shop viewport=", str(root.get_viewport().get_visible_rect().size), " overlay=", game.overlay_host.get_child_count(), " paper=", game.shop_panel_paper.get_global_rect() if game.shop_panel_paper != null else Rect2())
	print("[r17] pills coins=", game.shop_pills["coins"].text, " owned=", game.shop_pills["owned"].text, " equipped=", game.shop_pills["equipped"].text, " slots=", game.shop_pills["slots"].text, " level=", game.shop_pills["level"].text)
	print("[r17] summary=", game.shop_summary_lbl.text, " rect=", game.shop_summary_lbl.get_global_rect())
	for sl in game.shop_slot_cards.keys():
		var sc: Dictionary = game.shop_slot_cards[sl]
		print("[r17] slot ", sl, " status=", sc.status_lbl.text, " name=", sc.name_lbl.text, " eff=", sc.effect_lbl.text, " rect=", sc.panel.get_global_rect())
	for iid in game.shop_item_widgets.keys():
		var w: Dictionary = game.shop_item_widgets[iid]
		print("[r17] item ", iid, " state=", w.state, " pill=", w.status_lbl.text, " btn=", w.btn.text, " disabled=", w.btn.disabled, " price=", w.price_lbl.text, " card=", w.card.get_global_rect())


func _dump_equipped() -> void:
	print("[r17] after buy+equip coins=", game.save.coins, " owned=", (game.save.rpg.stationery_owned as Array).size(), " equipped=", str(game.save.rpg.stationery_equipped))
	print("[r17] summary=", game.shop_summary_lbl.text, " toast=", game.toast_label.text, " toast_visible=", game.toast_label.visible, " toast_rect=", game.toast_label.get_global_rect() if game.toast_label.visible else Rect2())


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
	var path: String = SHOT_DIR + "v4_round-17_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r17] ", path, " size=", str(img.get_size()), " err=", err)