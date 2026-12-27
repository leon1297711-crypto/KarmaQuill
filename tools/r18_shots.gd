extends SceneTree
## R18 screenshot probe: 徽章墙 v4 旧纸面板（12 卡 8/12 · 下一枚 Meme Archivist · 实时进度）+ 首次徽章 +25 经验 / 逐题掌握 +30。
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r18_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.save_path = "res://.cache/r18_shot_save.json"
	_setup_wall_save()
	game.refresh_header()
	game.archive_tab = "badges"
	game.show_screen("archive")
	await _settle(1.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.35)
	_dump_wall()
	await _shot("badges")

	# --- 2) real submit on a new question in an already-mastered stage -> new badge +25 XP + per-question mastery +30
	_setup_submit_save()
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _settle(0.8)
	game._demo_fill_text()
	await _settle(0.4)
	game._submit_studio()
	await _settle(0.7)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.3)
	_dump_submit()
	await _shot("badge_unlocked")

	game._modal_close()
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r18_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r18] DONE")
	quit(0)


func _setup_wall_save() -> void:
	var ds = game.get_node("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules()
	var camp: Array = ds.campaign()
	var s: Dictionary = game._default_save()
	s["karma"] = 420
	s["coins"] = 120
	s["inspiration"] = 3
	s["xp"] = 90
	s["streak"] = 2
	s["best_streak"] = 2
	s["last_day"] = "2026-12-25"
	s["badges"] = ["first_reply", "historian", "diplomat", "judge", "explainer", "karma100", "wordsmith", "polymath"]
	s["stats"] = {"submissions": 12, "total_words": 1320, "warnings": 0, "sum_score": 1040}
	var cards: Dictionary = {}
	for i in range(15):
		cards["w_%02d" % i] = {"phrase": "phrase %d" % i, "zh": "", "why": "", "ex": "", "source": "showcase", "added": "2026-12-25"}
	s["word_cards"] = cards
	var bests: Array = [92, 90, 88, 86, 84]
	var mq: Array = []
	var rp: Array = []
	var qp: Dictionary = {}
	var stages: Dictionary = s["stages"].duplicate(true)
	for gi in range(5):
		var pid: String = str(camp[gi]["threads"][0])
		rp.append(pid)
		if gi < 4:
			mq.append(pid)
		qp[pid] = {"best": int(bests[gi]), "attempts": 2 if gi < 4 else 1, "last_score": int(bests[gi]), "updated": "2026-12-25"}
		var rec: Dictionary = stages[str(gi)]
		rec["attempts"] = 2 if gi < 4 else 1
		rec["best"] = int(bests[gi])
		rec["mastered"] = gi < 4
		rec["task_id"] = pid
		rec["mode"] = "showcase"
		rec["last_score"] = int(bests[gi])
		rec["updated"] = "2026-12-25"
		stages[str(gi)] = rec
	s["mastered_questions"] = mq
	s["read_posts"] = rp
	s["question_progress"] = qp
	s["stages"] = stages
	s["crpg"] = {"met": [], "claimed": {}, "pages": {}}
	s["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s, rules, ds.rpg_content)
	s["rpg"]["level"] = 4
	s["rpg"]["xp"] = RpgSystem.total_xp_to_level(4, rules) + 30
	s["rpg"]["rewards_claimed_level"] = 4
	game.save = s


func _setup_submit_save() -> void:
	var ds = game.get_node("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules()
	var s: Dictionary = game._default_save()
	s["karma"] = 0
	s["coins"] = 0
	s["xp"] = 0
	s["inspiration"] = 0
	s["last_day"] = "2000-01-01"
	s["badges"] = []
	for b in ds.badges():
		if str(b.get("id", "")) != "historian":
			s["badges"].append(str(b.get("id", "")))
	s["stats"] = {"submissions": 1, "total_words": 120, "warnings": 0, "sum_score": 92}
	s["mastered_questions"] = []
	s["read_posts"] = []
	s["question_progress"] = {}
	var st0: Dictionary = s["stages"]["0"]
	st0["attempts"] = 1
	st0["best"] = 92
	st0["mastered"] = true
	st0["task_id"] = "showcase_prev"
	st0["mode"] = "History Answer"
	st0["last_score"] = 92
	s["stages"]["0"] = st0
	s["crpg"] = {"met": [], "claimed": {}, "pages": {}}
	s["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s, rules, ds.rpg_content)
	s["rpg"]["level"] = 2
	s["rpg"]["xp"] = 100
	s["rpg"]["rewards_claimed_level"] = 2
	game.save = s


func _dump_wall() -> void:
	print("[r18] viewport=", str(root.get_viewport().get_visible_rect().size), " rect=", game.badge_wall_panel.get_global_rect(), " cards=", game.badge_wall_cards.size())
	for k in game.badge_wall_pills.keys():
		print("[r18] pill ", k, "=", game.badge_wall_pills[k].text)
	print("[r18] next=", game.badge_wall_next_lbl.text, " progress=", game.badge_wall_progress.value, "/", game.badge_wall_progress.max_value)
	for id in ["first_reply", "historian", "meme_archivist", "streak3", "explorer", "level5"]:
		var w: Dictionary = game.badge_wall_cards[id]
		print("[r18] card ", id, " state=", w.state_lbl.text, " prog=", w.progress_lbl.text, " rect=", w.card.get_global_rect())


func _dump_submit() -> void:
	var res: Dictionary = game.last_submit_result
	print("[r18] submit score=", res.get("score", 0), " rpg_base=", res.get("rpg_xp_base", 0), " rpg_gained=", res.get("rpg_xp_gained", 0), " rpg.xp=", game.save.rpg.xp, " badges=", str(game.save.badges))
	for l in ["★ New badge · Amateur Historian · +25 XP", "+%d XP" % int(res.get("rpg_xp_gained", 0))]:
		var found: Label = _find_label(game.overlay_host, l)
		print("[r18] label ", l, " found=", found != null, " rect=", (found.get_global_rect() if found != null else Rect2()))


func _find_label(node: Node, text: String) -> Label:
	if node is Label and node.is_visible_in_tree() and node.text == text:
		return node
	for c in node.get_children():
		var r: Label = _find_label(c, text)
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
	await create_timer(0.2).timeout
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = SHOT_DIR + "v4_round-18_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r18] ", path, " size=", str(img.get_size()), " err=", err)