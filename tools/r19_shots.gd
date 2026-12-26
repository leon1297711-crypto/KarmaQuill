extends SceneTree
## R19 probe: 画质弹窗「油画滤镜 / 笔触强度 / 颗粒 / 暗角」+ 136 动效 + 1180×700 / 1440×860 可读性审计 + 截图。
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r19_shots.gd
##        godot --path D:/KarmaQuill-godot --resolution 1180x700 --script res://tools/r19_shots.gd -- --small

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node
var small_mode: bool = false
var audit_total: int = 0
var audit_issues: int = 0
var vp: Vector2 = Vector2(1440, 860)


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	small_mode = OS.get_cmdline_user_args().has("--small")
	vp = root.get_viewport().get_visible_rect().size
	print("[r19] viewport=", str(vp), " small=", small_mode, " motion_counts=", str(game.motion_counts))
	game.save_path = "res://.cache/r19_shot_save.json"
	_setup_save()
	game.refresh_header()

	# ---- 1) settings modal (new painterly filter controls)
	game.show_settings_modal()
	await _settle(0.6)
	_dump_settings()
	_audit_labels("settings_modal", game.overlay_host, Rect2(Vector2.ZERO, vp))
	await _shot("settings" if not small_mode else "settings_1180")
	# low-tier state (preference kept, filter forced off) — screenshot for readability of the low note
	game._on_quality_preset("low")
	await _settle(0.5)
	print("[r19] low_state text=", game.settings_painterly_state_lbl.text, " | colors=", game.settings_painterly_state_lbl.get_theme_color("font_color"))
	if small_mode:
		await _shot("settings_low_1180")
	game.save.settings = game._default_save()["settings"]
	game._apply_settings(true)
	game._modal_close()
	await _frames(4)

	# ---- 2) archive badge wall readability (1180×700 concern noted in R18)
	game.archive_tab = "badges"
	game.show_screen("archive")
	await _settle(0.9)
	_dump_badges()
	_audit_header("archive")
	_audit_labels("badge_wall", game.badge_wall_panel, game.badge_wall_panel.get_global_rect())
	if small_mode:
		await _shot("badges_1180")

	# ---- 3) header + screen audits at this size
	game.show_screen("home")
	await _settle(0.5)
	_audit_header("home")
	_audit_labels("home_screen", game.screen_host, Rect2(Vector2.ZERO, vp))
	if small_mode:
		await _shot("home_1180")

	game.show_screen("adventure")
	await _settle(0.9)
	_audit_header("adventure")
	if game.crpg_hud_root != null:
		_audit_labels("adventure_hud", game.crpg_hud_root, Rect2(Vector2.ZERO, vp))

	# ---- 4) overlay paper panels (rect + label overflow audit)
	var panels: Array = [
		["char", callable_show("char"), callable_close("char"), callable_paper("char")],
		["thought", callable_show("thought"), callable_close("thought"), callable_paper("thought")],
		["casebook", callable_show("casebook"), callable_close("casebook"), callable_paper("casebook")],
		["shop", callable_show("shop"), callable_close("shop"), callable_paper("shop")],
	]
	for p in panels:
		var tag: String = str(p[0])
		(p[1] as Callable).call()
		await _settle(0.45)
		var paper: Control = (p[3] as Callable).call()
		print("[r19] panel ", tag, " rect=", paper.get_global_rect() if paper != null else Rect2())
		if paper != null:
			_audit_labels("panel_" + tag, paper, paper.get_global_rect())
		if small_mode and tag == "char":
			await _shot("character_1180")
		(p[2] as Callable).call()
		await _frames(4)

	# ---- 5) motion sanity: modal counter moved, paper counter moved
	print("[r19] motion_counts=", str(game.motion_counts), " z_AUDIT total=", audit_total, " issues=", audit_issues)

	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r19_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r19] DONE small=", small_mode, " audit_issues=", audit_issues)
	quit(0)


func callable_show(which: String) -> Callable:
	match which:
		"char":
			return func(): game.show_character_panel()
		"thought":
			return func(): game.show_thought_cabinet()
		"casebook":
			return func(): game.show_casebook_panel()
		_:
			return func(): game.show_stationery_shop()


func callable_close(which: String) -> Callable:
	match which:
		"char":
			return func(): game.close_character_panel()
		"thought":
			return func(): game.close_thought_cabinet()
		"casebook":
			return func(): game.close_casebook_panel()
		_:
			return func(): game.close_stationery_shop()


func callable_paper(which: String) -> Callable:
	match which:
		"char":
			return func(): return game.char_panel_paper
		"thought":
			return func(): return game.thought_panel_paper
		"casebook":
			return func(): return game.casebook_panel_paper
		_:
			return func(): return game.shop_panel_paper


func _setup_save() -> void:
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


func _dump_settings() -> void:
	var p: Control = game.settings_panel_ref
	print("[r19] settings panel rect=", p.get_global_rect() if p != null else Rect2())
	var sc: ScrollContainer = _find_scroll(game.overlay_host)
	if sc != null:
		var body: Control = sc.get_child(0) as Control
		print("[r19] settings scroll size=", sc.size, " content=", body.size if body != null else Vector2.ZERO, " fits=", (body != null and body.size.y <= sc.size.y + 1.5), " vscroll_visible=", sc.get_v_scroll_bar().visible)
	if game.settings_painterly_toggle != null:
		print("[r19] painterly_toggle text=", game.settings_painterly_toggle.text, " rect=", game.settings_painterly_toggle.get_global_rect())
	for k in ["strength", "grain", "vignette"]:
		var sl = game.settings_painterly_sliders.get(k)
		var vl = game.settings_painterly_value_lbls.get(k)
		print("[r19] slider ", k, " value=", sl.value if sl != null else -1.0, " rect=", sl.get_global_rect() if sl != null else Rect2(), " label=", vl.text if vl != null else "")
	if game.settings_painterly_state_lbl != null:
		print("[r19] state=", game.settings_painterly_state_lbl.text, " rect=", game.settings_painterly_state_lbl.get_global_rect())
	if game.settings_preset_desc_lbl != null:
		print("[r19] preset_desc=", game.settings_preset_desc_lbl.text, " rect=", game.settings_preset_desc_lbl.get_global_rect())
	if game.settings_cur_lbl != null:
		print("[r19] summary=", game.settings_cur_lbl.text, " rect=", game.settings_cur_lbl.get_global_rect())
	var grid: GridContainer = _find_by_name(game.overlay_host, "SettingsToggleGrid") as GridContainer
	if grid != null:
		var max_r: float = 0.0
		var overflow_n: int = 0
		for c in grid.get_children():
			if c is Control:
				var r: Rect2 = (c as Control).get_global_rect()
				max_r = maxf(max_r, r.end.x)
				if (c as Control).get_minimum_size().x > r.size.x + 1.5:
					overflow_n += 1
					print("[r19] toggle TIGHT ", (c as Button).text, " min=", (c as Control).get_minimum_size(), " size=", r.size)
		print("[r19] toggle grid rect=", grid.get_global_rect(), " cols=", grid.columns, " max_right=", max_r, " tight=", overflow_n)
	var sw: Dictionary = {}
	if game.scene3d != null and game.scene3d.has_method("get_painterly_params"):
		sw = game.scene3d.get_painterly_params()
	print("[r19] scene painterly enabled=", sw.get("enabled", null), " brush_strength=", sw.get("brush_strength", null), " grain=", sw.get("grain", null), " vignette=", sw.get("vignette", null), " quality=", sw.get("quality", null))


func _dump_badges() -> void:
	if game.badge_wall_panel == null:
		print("[r19] badges panel NULL")
		return
	print("[r19] badges panel rect=", game.badge_wall_panel.get_global_rect(), " cards=", game.badge_wall_cards.size())
	var cw: Dictionary = game.badge_wall_cards.get("meme_archivist", {})
	if not cw.is_empty():
		print("[r19] badge card rect=", (cw.card as Control).get_global_rect(), " name=", (cw.name_lbl as Label).text)
	var min_r: float = 99999.0
	var max_r: float = 0.0
	for k in game.badge_wall_cards.keys():
		var card: Control = game.badge_wall_cards[k].card
		var r: Rect2 = card.get_global_rect()
		min_r = minf(min_r, r.position.x)
		max_r = maxf(max_r, r.end.x)
	print("[r19] badge cards x range=", min_r, "..", max_r, " panel x=", game.badge_wall_panel.get_global_rect().position.x, "..", game.badge_wall_panel.get_global_rect().end.x)


func _audit_header(tag: String) -> void:
	audit_total += 1
	var hb: HBoxContainer = _find_first_hbox(game.header)
	if hb == null:
		print("[r19] AUDIT header ", tag, " FAIL no hbox")
		audit_issues += 1
		return
	var issues: Array = []
	var prev_end: float = -1.0
	var prev_txt: String = ""
	var n: int = 0
	for c in hb.get_children():
		if not (c is Control) or not c.is_visible_in_tree():
			continue
		var ctrl: Control = c as Control
		var r: Rect2 = ctrl.get_global_rect()
		if r.size.x < 1.0:
			continue
		n += 1
		var label: String = ctrl.name
		if ctrl is Button:
			label = (ctrl as Button).text.left(8)
		if r.position.x < -1.0 or r.end.x > vp.x + 1.0:
			issues.append("%s [%.0f..%.0f]" % [label, r.position.x, r.end.x])
		if prev_end > 0.0 and r.position.x < prev_end - 1.0:
			issues.append("overlap %s<->%s (%.1f)" % [prev_txt, label, prev_end - r.position.x])
		if r.end.x > prev_end:
			prev_end = r.end.x
			prev_txt = label
	var last_end: float = prev_end
	print("[r19] AUDIT header ", tag, " children=", n, " last_right=", last_end, " vp_w=", vp.x, " issues=", issues.size(), (" " + str(issues)) if issues.size() > 0 else "")
	if issues.size() > 0:
		audit_issues += 1


func _audit_labels(tag: String, bounds_node: Node, bounds: Rect2) -> void:
	audit_total += 1
	var issues: Array = []
	_collect_audit(bounds_node, bounds_node, bounds, issues, true)
	print("[r19] AUDIT ", tag, " bounds=", bounds, " issues=", issues.size(), (" " + str(issues)) if issues.size() > 0 else "")
	if issues.size() > 0:
		audit_issues += 1


func _in_scroll(node: Node, stop: Node) -> bool:
	var p: Node = node.get_parent()
	while p != null and p != stop:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _collect_audit(node: Node, stop: Node, bounds: Rect2, issues: Array, is_root: bool) -> void:
	if node is Label:
		var l: Label = node as Label
		if l.is_visible_in_tree():
			var txt: String = l.text.strip_edges()
			if txt != "":
				var r: Rect2 = l.get_global_rect()
				var in_sc: bool = _in_scroll(l, stop)
				if not in_sc and (r.size.x > 0.5 and r.size.y > 0.5):
					if not bounds.grow(2.0).encloses(r):
						if issues.size() < 14:
							issues.append("OUT:%s@(%.0f,%.0f,%.0f,%.0f)" % [txt.substr(0, 14), r.position.x, r.position.y, r.size.x, r.size.y])
					elif l.autowrap_mode == TextServer.AUTOWRAP_OFF:
						var ms: Vector2 = l.get_minimum_size()
						if ms.x > r.size.x + 1.5:
							if issues.size() < 14:
								issues.append("CLIP_X:%s min=%.0f size=%.0f" % [txt.substr(0, 14), ms.x, r.size.x])
				if l.autowrap_mode == TextServer.AUTOWRAP_OFF and r.size.y > 0.5:
					var ms2: Vector2 = l.get_minimum_size()
					if ms2.y > r.size.y + 2.0 and not in_sc:
						if issues.size() < 14:
							issues.append("CLIP_Y:%s minh=%.0f h=%.0f" % [txt.substr(0, 14), ms2.y, r.size.y])
	for c in node.get_children():
		_collect_audit(c, stop, bounds, issues, false)


func _find_first_hbox(node: Node) -> HBoxContainer:
	if node is HBoxContainer:
		return node as HBoxContainer
	for c in node.get_children():
		var r: HBoxContainer = _find_first_hbox(c)
		if r != null:
			return r
	return null


func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for c in node.get_children():
		var r: ScrollContainer = _find_scroll(c)
		if r != null:
			return r
	return null


func _find_by_name(node: Node, nm: String) -> Node:
	if node.name == nm:
		return node
	for c in node.get_children():
		var r: Node = _find_by_name(c, nm)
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
	var path: String = SHOT_DIR + "v4_round-19_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r19] shot ", path, " size=", str(img.get_size()), " err=", err)