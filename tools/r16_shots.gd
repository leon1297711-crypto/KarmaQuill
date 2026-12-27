extends SceneTree
## R16 screenshot probe: 案件簿（5 门 × 4 题 / 五种状态 / 五门声望条）与结案升级奖励（声望 +10 · 经验 +25 · Lv.2 奖励）.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r16_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.save_path = "res://.cache/r16_shot_save.json"
	_setup_showcase_save()
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	await _settle(1.8)
	game.refresh_header()
	game._crpg_refresh_all()
	await _settle(0.5)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.2)

	# --- 1) casebook: 5 gates x 4 questions, five statuses, five reputation bars
	game.show_casebook_panel()
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.25)
	_dump_casebook()
	await _shot("casebook")

	# --- 2) claim stage 0 -> +10 声望 +25 XP -> Lv2 grants banner + level-up toast
	game.close_casebook_panel()
	await _settle(0.2)
	_prepare_claim_levelup()
	game.refresh_header()
	game._crpg_refresh_all()
	await _settle(0.3)
	game._crpg_open_dialogue("npc_historian", false)
	await _settle(0.6)
	game._crpg_claim_quest(0)
	await _settle(0.35)
	_dump_claim()
	game._crpg_close_dialogue()
	await _settle(0.15)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.12)
	await _shot("claim_levelup")

	game._crpg_close_dialogue()
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r16_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r16] DONE")
	quit(0)


func _setup_showcase_save() -> void:
	var ds = game.get_node("/root/DataStore")
	var content: Dictionary = ds.rpg_content
	var camp: Array = ds.campaign()
	var h: Array = camp[0]["threads"]
	var p: Array = camp[1]["threads"]
	var a: Array = camp[2]["threads"]
	var h1: String = str(h[0])
	var h2: String = str(h[1])
	var h3: String = str(h[2])
	var h4: String = str(h[3])
	var p1: String = str(p[0])
	var p2: String = str(p[1])
	var a1: String = str(a[0])
	game.save["karma"] = 300
	game.save["coins"] = 46
	game.save["inspiration"] = 3
	game.save["xp"] = 65
	game.save["save_version"] = 4
	game.save["streak"] = 4
	game.save["best_streak"] = 6
	game.save["badges"] = ["first_reply", "historian", "diplomat", "karma100"]
	game.save["stats"] = {"submissions": 7, "total_words": 760, "warnings": 1, "sum_score": 588}
	game.save["mastered_questions"] = [h1, h2, p1]
	game.save["read_posts"] = [h1, h2, h3, h4, p1, p2, a1]
	game.save["question_progress"] = {
		h1: {"best": 94, "attempts": 2, "last_score": 94, "updated": "2026-12-26"},
		h2: {"best": 90, "attempts": 1, "last_score": 90, "updated": "2026-12-26"},
		h3: {"best": 78, "attempts": 1, "last_score": 78, "updated": "2026-12-26"},
		p1: {"best": 90, "attempts": 2, "last_score": 86, "updated": "2026-12-26"},
		p2: {"best": 74, "attempts": 1, "last_score": 74, "updated": "2026-12-26"},
		a1: {"best": 72, "attempts": 1, "last_score": 72, "updated": "2026-12-26"}
	}
	game.save["stages"]["0"] = {
		"attempts": 2, "best": 94, "mastered": true, "task_id": h1, "mode": "History Answer",
		"last_text": "", "last_words": 132, "last_score": 94, "last_feedback": [], "updated": "2026-12-26 15:00"
	}
	game.save["stages"]["1"] = {
		"attempts": 2, "best": 90, "mastered": true, "task_id": p1, "mode": "Policy Brief",
		"last_text": "", "last_words": 120, "last_score": 86, "last_feedback": [], "updated": "2026-12-26 15:10"
	}
	game.save["stages"]["2"] = {
		"attempts": 1, "best": 72, "mastered": false, "task_id": a1, "mode": "Moral Verdict",
		"last_text": "", "last_words": 96, "last_score": 72, "last_feedback": [], "updated": "2026-12-26 15:20"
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
	rpg["thoughts_equipped"] = ["warm_rhetoric"]
	game.save["rpg"] = rpg


func _prepare_claim_levelup() -> void:
	var rpg: Dictionary = game.save["rpg"]
	rpg["xp"] = 60
	rpg["level"] = 1
	rpg["rewards_claimed_level"] = 1
	rpg["skill_points"] = 0
	rpg["attr_points"] = 0
	rpg["skill_points_spent"] = 0
	rpg["attr_points_spent"] = 0
	rpg["milestones"] = []
	rpg["reputation"]["askhistorians"] = 62
	rpg["thoughts_unlocked"] = []
	rpg["thoughts_equipped"] = []
	game.save["coins"] = 18
	game.save["inspiration"] = 1
	game.save["xp"] = 0
	game.save["crpg"]["met"] = ["npc_historian"]
	game.save["crpg"]["claimed"] = {"1": true}


func _dump_casebook() -> void:
	print("[r16] casebook viewport=", str(root.get_viewport().get_visible_rect().size), " screen=", game.current_screen, " overlay=", game.overlay_host.get_child_count(), " paper=", game.casebook_panel_paper.get_global_rect() if game.casebook_panel_paper != null else Rect2())
	print("[r16] gates=", game.casebook_gate_cards.size(), " questions=", game.casebook_question_widgets.size(), " rep_rows=", game.casebook_rep_rows.size())
	for sid in game.casebook_gate_cards.keys():
		var g: Dictionary = game.casebook_gate_cards[sid]
		print("[r16] gate ", sid, " status=", g.status_lbl.text, " clues=", g.clues_text, " rep=", g.rep, " tier=", g.rep_tier, " card=", g.card.get_global_rect())
	for pid in game.casebook_question_widgets.keys():
		var q: Dictionary = game.casebook_question_widgets[pid]
		print("[r16] q ", pid, " status=", q.status_lbl.text, " meta=", q.meta_lbl.text, " row=", q.row.get_global_rect())
	for sid in game.casebook_rep_rows.keys():
		var r: Dictionary = game.casebook_rep_rows[sid]
		print("[r16] rep ", sid, " value=", r.value_lbl.text, " tier=", r.tier_lbl.text, " bar=", r.bar.value)


func _dump_claim() -> void:
	print("[r16] claim rpg.xp=", game.save.rpg.xp, " level=", game.save.rpg.level, " claimed=", game.save.rpg.rewards_claimed_level, " sp=", game.save.rpg.skill_points, " coins=", game.save.coins, " insp=", game.save.inspiration, " rep=", RpgSystem.get_reputation(game.save, "askhistorians"))
	print("[r16] claim banner visible=", game.crpg_reward_banner.visible, " rect=", game.crpg_reward_banner.get_global_rect(), " toast=", game.toast_label.text, " toast_rect=", game.toast_label.get_global_rect() if game.toast_label.visible else Rect2())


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
	var path: String = SHOT_DIR + "v4_round-16_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r16] ", path, " size=", str(img.get_size()), " err=", err)