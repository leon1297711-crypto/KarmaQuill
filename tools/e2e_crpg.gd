extends SceneTree
## Real-window end-to-end test (v3.1 CRPG) using genuine mouse events through the viewport,
## so HUD occlusion / hit-testing / click-to-move / NPC interaction are actually exercised.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/e2e_crpg.gd

var game: Node
var main: Node
var fails: int = 0
var passes: int = 0

func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.refresh_header()
	game.show_screen("launch")
	await _frames(8)

	# ============ 1. launch CTA -> tutorial -> adventure (real clicks)
	var lb: Button = _find_button(game, "进入五门广场")
	_check(lb != null, "launch CTA exists")
	await _click_control(lb)
	await _frames(4)
	_check(game.current_screen == "launch" and game.overlay_host.get_child_count() > 0, "launch CTA opens tutorial")
	var tb: Button = _find_button(game.overlay_host, "进入五门广场")
	await _click_control(tb)
	await _frames(6)
	_check(game.current_screen == "adventure", "tutorial CTA enters adventure (got %s)" % game.current_screen)
	await _frames(10)

	var w = game.crpg_world
	var cam: Camera3D = game.scene3d.get_camera()
	_check(w != null and bool(w.active) and cam != null, "3D world + camera active")

	# ============ 2. hover + click NPC hit-test baseline (before moving)
	var ada_id: String = "npc_historian"
	var ada_xz: Vector2 = w.get_npc_xz(ada_id)
	var ada_scr: Vector2 = cam.unproject_position(Vector3(ada_xz.x, w.ground_height_at(ada_xz) + 1.05, ada_xz.y))
	print("[e2e] ada screen pos=", ada_scr, " viewport=", root.get_visible_rect().size)
	await _move_mouse(ada_scr)
	await _frames(4)
	_check(game.crpg_tooltip.visible and game.crpg_tooltip_lbl.text.begins_with("左键交谈"), "hover tooltip over NPC (text=%s)" % game.crpg_tooltip_lbl.text)

	# ============ 3. left-click ground -> click-to-move (spot clear of pickups/NPCs)
	var gtarget := Vector2(1.8, 4.5)
	var gscr: Vector2 = cam.unproject_position(Vector3(gtarget.x, w.ground_height_at(gtarget), gtarget.y))
	print("[e2e] ground click screen pos=", gscr)
	var before: Vector2 = w.get_player_xz()
	await _click_canvas(gscr)
	await _frames(3)
	_check(bool(w.has_target), "ground left-click sets walk target")
	await create_timer(0.3).timeout
	await _frames(2)
	var mid: Vector2 = w.get_player_xz()
	_check(mid.distance_to(before) > 0.5, "player is visibly moving after 0.3s (moved %.2f units)" % mid.distance_to(before))
	await create_timer(0.5).timeout
	await _frames(3)
	var fin: Vector2 = w.get_player_xz()
	_check(fin.distance_to(gtarget) < 0.25, "player arrived near clicked ground point %s (at %s)" % [str(gtarget), str(fin)])
	_check(not bool(w.has_target), "walk target cleared at arrival")

	# ============ 4. left-click NPC -> auto-walk -> dialogue opens
	await _move_mouse(ada_scr)
	await _frames(3)
	_check(game.crpg_tooltip.visible, "hover reticle over NPC from new position")
	await _click_canvas(ada_scr)
	await _frames(8)
	_check(bool(w.has_target) or bool(game.crpg_dialog_open), "clicking distant NPC starts walking or opens dialogue")
	await create_timer(3.3).timeout
	await _frames(6)
	_check(bool(game.crpg_dialog_open) and game.crpg_dialog.visible, "walking to NPC auto-opens dialogue")
	_check(game.crpg_dialog_npc == ada_id, "dialogue is with historian (got %s)" % str(game.crpg_dialog_npc))
	_check(game.save.crpg.met.has(ada_id), "first meet recorded for historian")
	_check(int(game.save.karma) == 1, "first meet reward karma == 1 (got %d)" % int(game.save.karma))
	var dlg_rect: Rect2 = game.crpg_dialog.get_global_rect()
	print("[e2e] dialogue rect=", dlg_rect)
	_check(game.crpg_portrait_frame != null and game.crpg_dialog.is_ancestor_of(game.crpg_portrait_frame), "v4 portrait frame embedded in dialogue")
	_check(game.crpg_portrait_rig != null and game.crpg_portrait_rig.is_visible_in_tree(), "live painted portrait rig visible in dialogue")
	_check(game.crpg_voice_column != null and game.crpg_voice_column.get_voice_count() == 6, "v4 inner voice column shows 6 voices")
	_check(game.crpg_voice_column.get_active_ids() == ["evidence", "logic"], "available historian highlights 考据+逻辑 (got %s)" % str(game.crpg_voice_column.get_active_ids()))
	_check(not game.crpg_world.nameplates_enabled, "world nameplates hidden while dialogue open")

	# clicking inside dialogue body must NOT walk the player / close dialogue
	var p_pre: Vector2 = w.get_player_xz()
	var body_click := Vector2(dlg_rect.position.x + dlg_rect.size.x - 60.0, dlg_rect.position.y + 52.0)
	await _click_canvas(body_click)
	await _frames(3)
	_check(bool(game.crpg_dialog_open) and not bool(w.has_target), "clicking dialogue panel body does not leak to the 3D world")

	# ============ 5. real click "接取委托" -> studio
	var take_b: Button = _find_button(game.crpg_dialog, "接取委托")
	_check(take_b != null, "dialogue shows 接取委托 button")
	await _click_control(take_b)
	await _frames(6)
	_check(game.current_screen == "studio" and game.active_stage_idx == 0, "接取委托 opens stage 0 studio (got %s)" % game.current_screen)
	game._demo_fill_text()
	await _frames(3)

	# ============ 6. submit -> result -> "回五门广场找导师领赏"
	var submit_b: Button = _find_button(game, "Submit 提交评分")
	_check(submit_b != null, "Submit button present")
	await _click_control(submit_b)
	await _frames(4)
	await create_timer(0.3).timeout
	await _frames(3)
	_check(game.overlay_host.get_child_count() > 0, "result modal opened")
	_check(bool(game.save.stages["0"].get("mastered", false)), "stage 0 mastered after submit")
	_check(game._crpg_stage_state(0) == "ready", "stage 0 state ready after mastery")
	var claim_cta: Button = _find_button(game.overlay_host, "回五门广场找导师领赏")
	_check(claim_cta != null, "result modal offers 回五门广场找导师领赏")
	await _click_control(claim_cta)
	await _frames(8)
	_check(game.current_screen == "adventure", "claim CTA returns to adventure")
	_check(bool(game.crpg_dialog_open) and game.crpg_dialog_npc == ada_id, "claim CTA warps to historian and opens dialogue")
	_check(game._crpg_stage_state(0) == "ready", "stage 0 ready at NPC")

	# ============ 7. claim quest reward via real click
	var k1: int = int(game.save.karma)
	var c1: int = int(game.save.coins)
	var x1: int = int(game.save.xp)
	var claim_b: Button = _find_button(game.crpg_dialog, "领取通关奖励")
	_check(claim_b != null, "dialogue offers 领取通关奖励")
	await _click_control(claim_b)
	await _frames(6)
	_check(bool(game.save.crpg.claimed.get("0", false)), "quest claimed saved")
	_check(int(game.save.karma) == k1 + 15 and int(game.save.coins) == c1 + 8 and int(game.save.xp) == x1 + 25, "claim reward +15/+8/+25 (got +%d/+%d/+%d)" % [int(game.save.karma) - k1, int(game.save.coins) - c1, int(game.save.xp) - x1])
	_check(_find_button(game.crpg_dialog, "再写一版 · 打开写作台") != null, "dialogue refreshed to claimed state")
	_check(game.crpg_voice_column.get_active_ids() == ["evidence", "composure"], "claimed historian highlights 考据+淡定 (got %s)" % str(game.crpg_voice_column.get_active_ids()))
	_check(game.crpg_voice_column.get_displayed_line("evidence") == "史实不会替你说话，但会替你作证。", "claimed inner-voice line refreshed (got %s)" % game.crpg_voice_column.get_displayed_line("evidence"))
	_check(game.crpg_portrait_frame.get_status_text() == "已完成", "portrait frame status pill 已完成 (got %s)" % game.crpg_portrait_frame.get_status_text())
	var leave_b: Button = _find_button(game.crpg_dialog, "离开")
	await _click_control(leave_b)
	await _frames(4)
	_check(not bool(game.crpg_dialog_open), "离开 closes dialogue")
	_check(game.crpg_world.nameplates_enabled, "world nameplates restored after 离开")

	# ============ 8. minimap click moves the player
	w.stop()
	var mm = game.crpg_minimap
	var mm_rect: Rect2 = mm.get_global_rect()
	var mm_pt: Vector2 = mm_rect.position + mm.world_to_map(Vector2(1.5, 4.35))
	await _click_canvas(mm_pt)
	await _frames(4)
	_check(bool(w.has_target), "minimap left-click sets walk target")
	var mt: Vector3 = w.target
	_check(Vector2(mt.x, mt.z).distance_to(Vector2(1.5, 4.35)) < 0.6, "minimap click target near (1.5,4.35) (got %s)" % str(Vector2(mt.x, mt.z)))
	w.stop()
	await _frames(2)

	# ============ 9. pickup via real click
	w.warp_to(Vector2(-1.55, -0.55))
	await _frames(4)
	w.stop()
	var pk_xz: Vector2 = w.get_pickup_xz("page_1")
	var pk_scr: Vector2 = cam.unproject_position(Vector3(pk_xz.x, w.ground_height_at(pk_xz) + 0.55, pk_xz.y))
	await _move_mouse(pk_scr)
	await _frames(4)
	_check(game.crpg_tooltip.visible and game.crpg_tooltip_lbl.text.begins_with("左键拾取"), "hover tooltip over page (text=%s)" % game.crpg_tooltip_lbl.text)
	var k2: int = int(game.save.karma)
	var c2: int = int(game.save.coins)
	var x2: int = int(game.save.xp)
	await _click_canvas(pk_scr)
	await _frames(5)
	_check(bool(game.save.crpg.pages.get("page_1", false)), "page_1 collected by real click")
	_check(int(game.save.karma) == k2 + 2 and int(game.save.coins) == c2 + 3 and int(game.save.xp) == x2 + 4, "page reward +2/+3/+4 (got +%d/+%d/+%d)" % [int(game.save.karma) - k2, int(game.save.coins) - c2, int(game.save.xp) - x2])
	var pk_taken: bool = false
	for pk in w.pickups:
		if str(pk["id"]) == "page_1" and bool(pk["taken"]):
			pk_taken = true
	_check(pk_taken and not bool(w.has_target), "page hidden in 3D and no stray target")

	# ============ 10. settings modal via real header click
	var qbtn: Button = _find_header_button("画质")
	_check(qbtn != null, "header 画质 button exists")
	await _click_control(qbtn)
	await _frames(5)
	_check(game.overlay_host.get_child_count() > 0, "settings modal opened by header click")
	var ub: Button = _find_button(game.overlay_host, "极致")
	_check(ub != null, "settings has 极致 preset")
	await _click_control(ub)
	await _frames(5)
	_check(str(game.save.settings.quality) == "ultra", "ultra preset saved")
	_check(str(game.scene3d._quality.get("quality", "")) == "ultra", "Scene3D applied ultra")
	var sb: Button = _find_button(game.overlay_host, "环境遮蔽")
	await _click_control(sb)
	await _frames(5)
	_check(not bool(game.save.settings.ssao) and not bool(game.scene3d._q_ssao), "SSAO toggle applied off")
	var db: Button = _find_button(game.overlay_host, "完成")
	await _click_control(db)
	await _frames(4)
	_check(game.overlay_host.get_child_count() == 0, "完成 closes settings modal")
	game.save.settings = game._default_save()["settings"]
	game._apply_settings(true)
	await _frames(3)

	# ============ 11. header nav clicks after archive/real/home returns
	var h_arch: Button = _find_header_button("档案室")
	await _click_control(h_arch)
	await _frames(6)
	_check(game.current_screen == "archive", "header 档案室 click works (got %s)" % game.current_screen)
	var h_adv: Button = _find_header_button("冒险")
	await _click_control(h_adv)
	await _frames(6)
	_check(game.current_screen == "adventure", "header 冒险 click returns to adventure")
	var h_home: Button = _find_header_button("启动台")
	await _click_control(h_home)
	await _frames(6)
	_check(game.current_screen == "home", "header 启动台 click works (got %s)" % game.current_screen)

	# home feature card: click near top-right (not on the link) to verify whole-card click
	var card_label: Label = _find_label(game.screen_host, "冒险 · 油画五门镇")
	_check(card_label != null, "home feature card label exists")
	if card_label != null:
		var card: Control = _find_ancestor_panel(card_label)
		if card != null:
			var cr: Rect2 = card.get_global_rect()
			var pt := Vector2(cr.position.x + cr.size.x - 26.0, cr.position.y + 46.0)
			await _click_canvas(pt)
			await _frames(6)
			_check(game.current_screen == "adventure", "clicking home feature card (top-right) enters adventure (got %s)" % game.current_screen)
	# home banner: click label centre "快速开始 · 五门广场"
	await _click_control(_find_header_button("启动台"))
	await _frames(6)
	var banner_label: Label = _find_label_prefix(game.screen_host, "快速开始")
	if banner_label != null:
		var bcard: Control = _find_ancestor_panel(banner_label)
		for i in range(3):
			if bcard != null and bcard.get_parent() is PanelContainer:
				bcard = bcard.get_parent()
		var lr: Rect2 = banner_label.get_global_rect()
		print("[e2e] banner label rect=", lr, " panel=", (bcard.get_global_rect() if bcard != null else Rect2()))
		await _click_canvas(lr.get_center())
		await _frames(6)
		_check(game.current_screen == "adventure", "clicking home banner text enters adventure (got %s)" % game.current_screen)
	else:
		_fail("home banner label 快速开始 not found")

	# ============ 12. R11 clue hotspot: real hover + click -> 2d6 check modal -> roll animation
	var thread_id: String = "clue_askhistorians_thread"
	w = game.crpg_world
	w.warp_to_hotspot(thread_id, 0.86)
	await _frames(6)
	w.stop()
	await _frames(3)
	var hs_xz: Vector2 = w.get_hotspot_xz(thread_id)
	var hs_scr: Vector2 = cam.unproject_position(Vector3(hs_xz.x, w.ground_height_at(hs_xz) + 0.78, hs_xz.y))
	print("[e2e] hotspot screen pos=", hs_scr)
	await _move_mouse(hs_scr)
	await _frames(5)
	_check(game.crpg_tooltip.visible and game.crpg_tooltip_lbl.text.begins_with("左键读帖"), "hover tooltip over thread hotspot (text=%s)" % game.crpg_tooltip_lbl.text)
	await _click_canvas(hs_scr)
	await _frames(8)
	_check(game.crpg_check_active and game.crpg_check_clue_id == thread_id, "real click on thread hotspot opens 2d6 check modal (active=%s clue=%s)" % [str(game.crpg_check_active), str(game.crpg_check_clue_id)])
	_check(game.overlay_host.get_child_count() == 1 and game.crpg_check_die != null, "check modal visible with dice widget")
	_check(not game.crpg_world.nameplates_enabled and bool(game.crpg_world.input_locked), "world input locked + nameplates hidden behind check modal")
	var roll_btn: Button = _find_button(game.overlay_host, "掷骰")
	_check(roll_btn != null, "check modal has 掷骰 · 2d6 button")
	game.set_rpg_rng_seed(20261226)
	if roll_btn != null:
		await _click_control(roll_btn)
		await _frames(4)
		_check(game.crpg_check_phase == "rolling" or game.crpg_check_phase == "rolled", "real click starts dice roll (phase=%s)" % game.crpg_check_phase)
		await create_timer(0.85).timeout
		await _frames(5)
	_check(game.crpg_check_phase == "rolled" and not game.crpg_check_result.is_empty(), "dice animation settles into rolled result")
	_check(game.save.rpg.checks.has(thread_id), "real-click check writes rpg.checks[%s]" % thread_id)
	var roll_ok: bool = bool(game.crpg_check_result.get("success", false))
	_check(roll_ok == RpgSystem.has_clue(game.save, thread_id), "check result success=%s matches clue bookkeeping" % str(roll_ok))
	var after_btn: Button = _find_button(game.overlay_host, "收下线索")
	if after_btn == null:
		after_btn = _find_button(game.overlay_host, "稍后再来")
	_check(after_btn != null, "rolled modal offers close button")
	if after_btn != null:
		await _click_control(after_btn)
		await _frames(6)
	_check(not game.crpg_check_active and game.overlay_host.get_child_count() == 0, "real click closes check modal")
	_check(not bool(game.crpg_world.input_locked) and game.crpg_world.nameplates_enabled, "world input + nameplates restored after modal close")
	_check(game.crpg_pages_lbl != null and game.crpg_pages_lbl.text.begins_with("线索 "), "adventure handbook header shows clue counter (%s)" % (game.crpg_pages_lbl.text if game.crpg_pages_lbl != null else ""))

	# ============ 13. R12 character panel: real header click -> skill/attr + -> reset -> close -> HUD plate click
	game.save.rpg["skill_points"] = 1
	game.save.rpg["skills"]["evidence"] = 2
	game.save.rpg["attributes"]["intellect"] = 1
	game.save.rpg["attr_points"] = 1
	game.save.rpg["skill_points_spent"] = 0
	game.save.rpg["attr_points_spent"] = 0
	game.save["coins"] = 25
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(4)
	var h_char: Button = _find_header_button("角色")
	_check(h_char != null, "header 角色 button exists")
	await _click_control(h_char)
	await _frames(6)
	_check(game.char_panel_open and game.overlay_host.get_child_count() == 1, "real header click opens character panel")
	_check(not game.crpg_world.nameplates_enabled and bool(game.crpg_world.input_locked), "character panel locks world input + hides nameplates")
	var paper_rect: Rect2 = game.char_panel_paper.get_global_rect()
	print("[e2e] character paper rect=", paper_rect, " viewport=", root.get_visible_rect().size)
	_check(paper_rect.size.x <= 1440.0 and paper_rect.size.y <= 860.0 and paper_rect.position.x >= 0.0 and paper_rect.position.y >= 64.0 and paper_rect.end.x <= 1440.0 and paper_rect.end.y <= 860.0, "character paper fits inside 1440x860 below header")
	var srow: KQSkillRow = game.char_skill_rows.get("evidence")
	var splus: Button = _find_button(srow, "+")
	_check(splus != null, "character panel skill row shows clickable +")
	if splus != null:
		await _click_control(splus)
		await _frames(6)
	_check(int(game.save.rpg.skills.evidence) == 3 and int(game.save.rpg.skill_points) == 0, "real click on skill + raises evidence 2 -> 3 and spends the point")
	_check(game.toast_label.visible and game.toast_label.text.contains("技能点已分配"), "skill allocation toast visible after real click")
	var arow = game.char_attr_rows.get("intellect")
	var aplus: Button = _find_button(arow, "+")
	_check(aplus != null, "character panel attribute row shows clickable +")
	if aplus != null:
		await _click_control(aplus)
		await _frames(6)
	_check(int(game.save.rpg.attributes.intellect) == 2 and int(game.save.rpg.attr_points) == 0, "real click on attribute + raises intellect 1 -> 2 and spends the point")
	_check(game.char_skill_rows["evidence"].get_max_value() == 7, "attribute spend updates governed skill row to cap 7 in live panel")
	var rbtn: Button = _find_button(game.overlay_host, "重置技能")
	_check(rbtn != null, "reset-skills button clickable with 25 coins and 1 spent point")
	if rbtn != null:
		await _click_control(rbtn)
		await _frames(6)
	_check(int(game.save.get("coins", 0)) == 5 and int(game.save.rpg.skills.evidence) == 2 and int(game.save.rpg.skill_points) == 1, "real reset-skills click charges 20 coins, restores evidence 2, refunds 1 point")
	_check(game.toast_label.text.contains("已重置技能"), "reset-skills toast visible after real click")
	var cbtn: Button = _find_button(game.overlay_host, "关闭")
	_check(cbtn != null, "character panel close button exists")
	if cbtn != null:
		await _click_control(cbtn)
		await _frames(6)
	_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0, "real close click closes character panel")
	_check(not bool(game.crpg_world.input_locked) and game.crpg_world.nameplates_enabled, "world input + nameplates restored after character panel close")
	var plate_ctrl: Control = _find_ancestor_panel(game.crpg_plate_name_lbl)
	_check(plate_ctrl != null, "adventure HUD character plate found")
	if plate_ctrl != null:
		var pr: Rect2 = plate_ctrl.get_global_rect()
		print("[e2e] HUD plate rect=", pr)
		await _click_control(plate_ctrl)
		await _frames(6)
		_check(game.char_panel_open and game.overlay_host.get_child_count() == 1, "real click on adventure HUD plate opens character panel")
		if game.char_panel_open:
			var cbtn2: Button = _find_button(game.overlay_host, "关闭")
			if cbtn2 != null:
				await _click_control(cbtn2)
				await _frames(6)
			_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0, "closing plate-opened panel restores clean HUD")
	_check(not bool(game.crpg_world.input_locked) and game.crpg_world.nameplates_enabled, "world restored after plate-opened character panel")

	# ============ 14. R13 studio inner voices: full-width strip fits 1440x860, live refresh, real 清空 click
	for cid in ["clue_askhistorians_npc", "clue_askhistorians_spot", "clue_askhistorians_thread"]:
		game.save.rpg.clues.erase(cid)
	game.save.rpg.clues["clue_askhistorians_npc"] = true
	game.save.rpg.clues["clue_askhistorians_thread"] = true
	game.studio_commentary_clue_seen.clear()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _frames(8)
	_check(game.current_screen == "studio" and game.studio_commentary_root != null and game.studio_commentary_box != null, "R13 studio renders inner-voice strip")
	var strip_rect: Rect2 = game.studio_commentary_root.get_global_rect()
	print("[e2e] R13 voice strip rect=", strip_rect, " viewport=", root.get_visible_rect().size)
	_check(strip_rect.position.y >= 64.0 and strip_rect.end.x <= 1440.0 and strip_rect.end.y <= 860.0 and strip_rect.size.x >= 1200.0 and strip_rect.size.y >= 54.0 and strip_rect.size.y <= 140.0, "R13 voice strip fits 1440x860 below header (full width, compact height)")
	_check(_find_label(game.screen_host, "内心声音") != null and _find_label_prefix(game.screen_host, "INNER VOICES") != null, "R13 strip shows 内心声音 title")
	_check(game.studio_commentary_entries.size() == 3 and game.studio_commentary_box.get_child_count() == 3, "R13 empty draft + 2 clues renders 3 cards")
	_check(bool(game.studio_commentary_entries[0].get("fresh", false)) and bool(game.studio_commentary_entries[1].get("fresh", false)) and game.studio_commentary_clue_seen.size() == 2, "R13 two clue cards highlighted fresh once")
	_check(_find_label_prefix(game.screen_host, "✦ 新线索 · 「钟楼里的年份刻痕」") != null, "R13 fresh clue card shows 新线索 + title")
	var cards_fit: bool = true
	for c in game.studio_commentary_box.get_children():
		if c is Control:
			var cr: Rect2 = c.get_global_rect()
			if cr.position.x < strip_rect.position.x - 1.0 or cr.end.x > strip_rect.end.x + 1.0 or cr.position.y < strip_rect.position.y - 1.0 or cr.end.y > strip_rect.end.y + 1.0:
				cards_fit = false
	_check(cards_fit, "R13 all voice cards sit inside the strip (no overflow)")
	_check(_find_button(game, "Submit 提交评分") != null and _find_button(game, "4 步教程") != null and _find_label_prefix(game.screen_host, "评分重点 · RUBRIC") != null, "R13 old studio controls preserved (Submit / 4步教程 / RUBRIC)")
	var showcase_txt: String = "People in medieval towns threw trash into the streets. People did not care about the smell. People kept dumping waste outside their houses. Later, some people made rules, but people still threw trash everywhere."
	game.editor_ref.text = showcase_txt
	game._on_editor_changed()
	await _frames(5)
	_check(game.studio_commentary_entries.size() == 4 and game.studio_commentary_box.get_child_count() == 4, "R13 typing live-updates strip to 4 cards")
	var any_fresh: bool = false
	for e in game.studio_commentary_entries:
		if bool(e.get("fresh", false)):
			any_fresh = true
	_check(not any_fresh and game.studio_commentary_clue_seen.size() == 2, "R13 clue highlight does not repeat on live refresh")
	_check(_find_label(game.screen_host, "实时点评") != null and _find_label(game.screen_host, "共情") != null and _find_label(game.screen_host, "辩才") != null, "R13 live check cards show 实时点评 + 共情/辩才 voices")
	var clear_b: Button = _find_button(game, "清空")
	_check(clear_b != null, "R13 清空 button present in studio")
	if clear_b != null:
		var clear_rect: Rect2 = clear_b.get_global_rect()
		print("[e2e] R13 clear btn rect=", clear_rect)
		_check(clear_rect.end.y <= 860.0 and clear_rect.position.y >= 64.0 and clear_rect.size.x > 20.0, "R13 清空 button visible inside 1440x860")
		await _click_control(clear_b)
		await _frames(6)
	_check(game.studio_text == "" and game.studio_commentary_entries.size() == 3 and _find_label_prefix(game.screen_host, "新线索") == null, "R13 real 清空 click resets editor + commentary to 3 cards (no repeat highlight)")
	_check(_find_label_prefix(game, "先写明年代与出处") != null or _find_label(game.screen_host, "考据") != null, "R13 clue hints persist after clearing the draft")
	var h_adv2: Button = _find_header_button("冒险")
	await _click_control(h_adv2)
	await _frames(6)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0, "R13 header 冒险 returns to adventure after studio check")

	# ============ 15. R14 read-post thread clue unlock + archive notebook clue notes (real clicks)
	var ds14 = game.get_node("/root/DataStore")
	for cid in ["clue_neutralpolitics_npc", "clue_neutralpolitics_spot", "clue_neutralpolitics_thread", "clue_askhistorians_spot"]:
		game.save.rpg.clues.erase(cid)
	game.refresh_header()
	var h_arch14: Button = _find_header_button("档案室")
	_check(h_arch14 != null, "R14 header 档案室 button exists")
	if h_arch14 != null:
		await _click_control(h_arch14)
		await _frames(8)
	_check(game.current_screen == "archive", "R14 real header click opens archive (got %s)" % game.current_screen)
	var tab_posts: Button = _find_button(game.screen_host, "原帖 · 20")
	if tab_posts != null:
		await _click_control(tab_posts)
		await _frames(6)
	_check(game.archive_tab == "posts", "R14 archive posts tab active")
	var np_filter: Button = _find_button(game.screen_host, "NeutralPolitics ·")
	_check(np_filter != null, "R14 NeutralPolitics filter chip present")
	if np_filter != null:
		await _click_control(np_filter)
		await _frames(8)
	_check(game.archive_sub_filter == "neutralpolitics" and game.archive_tab == "posts", "R14 real filter click shows NeutralPolitics posts")
	var open_b14: Button = _find_button(game.screen_host, "打开原帖与评论")
	_check(open_b14 != null, "R14 NeutralPolitics card has 打开原帖与评论 button")
	var xp14_0: int = int(game.save.rpg.xp)
	if open_b14 != null:
		var obr: Rect2 = open_b14.get_global_rect()
		print("[e2e] R14 open-post btn rect=", obr)
		_check(obr.position.y >= 64.0 and obr.end.y <= 860.0 and obr.end.x <= 1440.0, "R14 打开原帖与评论 button on-screen inside 1440x860")
		await _click_control(open_b14)
		await _frames(8)
	var mr14: Dictionary = game.post_modal_clue_result
	_check(game.overlay_host.get_child_count() > 0 and bool(mr14.get("new", false)) and str(mr14.get("clue_id", "")) == "clue_neutralpolitics_thread", "R14 real click on post opens modal + unlocks NeutralPolitics thread clue (new=true)")
	_check(int(game.save.rpg.xp) == xp14_0 + 8 and RpgSystem.has_clue(game.save, "clue_neutralpolitics_thread") and RpgSystem.clue_count(game.save, "neutralpolitics", ds14.rpg_content) == 1, "R14 real unlock adds +8 XP + stores clue (gate 1/3)")
	_check(game.post_modal_clue_card != null and is_instance_valid(game.post_modal_clue_card), "R14 post modal renders paper clue slip")
	if game.post_modal_clue_card != null:
		var clue_card_rect: Rect2 = game.post_modal_clue_card.get_global_rect()
		print("[e2e] R14 post clue card rect=", clue_card_rect)
		_check(clue_card_rect.position.x >= 0.0 and clue_card_rect.position.y >= 64.0 and clue_card_rect.end.x <= 1440.0 and clue_card_rect.end.y <= 860.0 and clue_card_rect.size.y >= 70.0, "R14 post clue slip fits inside 1440x860 viewport")
	_check(_find_label_prefix(game.overlay_host, "✦ 新线索 · 「原帖里的争议焦点」") != null, "R14 clue slip shows 新线索 + clue title")
	_check(_find_label_prefix(game.overlay_host, "原帖争的不是谁嗓门大") != null, "R14 clue slip shows clue text")
	_check(_find_label_prefix(game.overlay_host, "「开头先定义争议，再用让步与证据收拢读者。」") != null, "R14 clue slip shows 辩才 voice line")
	_check(_find_label_prefix(game.overlay_host, "+8 XP · 首次收录") != null, "R14 clue slip shows +8 XP 首次收录")
	_check(game.toast_label.visible and game.toast_label.text.contains("读帖得线索") and game.toast_label.text.contains("原帖里的争议焦点"), "R14 toast 读帖得线索 visible (%s)" % game.toast_label.text)
	var close_14: Button = _find_button(game.overlay_host, "关闭")
	_check(close_14 != null and _find_button(game.overlay_host, "以此帖开始写作") != null, "R14 post modal footer keeps 以此帖开始写作 + 关闭")
	if close_14 != null:
		await _click_control(close_14)
		await _frames(6)
	_check(game.overlay_host.get_child_count() == 0 and game.current_screen == "archive", "R14 real 关闭 closes post modal back to archive")

	# re-open same post -> no duplicate XP / compact 已收录 slip
	var xp14_1: int = int(game.save.rpg.xp)
	var open_b14b: Button = _find_button(game.screen_host, "打开原帖与评论")
	if open_b14b != null:
		await _click_control(open_b14b)
		await _frames(8)
	var mr14b: Dictionary = game.post_modal_clue_result
	_check(not bool(mr14b.get("new", true)) and int(game.save.rpg.xp) == xp14_1 and _find_label_prefix(game.overlay_host, "✓ 已收录 · 「原帖里的争议焦点」") != null, "R14 re-open post shows ✓ 已收录 + no extra XP")
	var close_14b: Button = _find_button(game.overlay_host, "关闭")
	if close_14b != null:
		await _click_control(close_14b)
		await _frames(6)

	# real MADOC library stays pure reading
	var h_real14: Button = _find_header_button("原帖库")
	_check(h_real14 != null, "R14 header 原帖库 button exists")
	if h_real14 != null:
		await _click_control(h_real14)
		await _frames(8)
	_check(game.current_screen == "real", "R14 real header click opens real library (got %s)" % game.current_screen)
	var real_xp14: int = int(game.save.rpg.xp)
	var real_clues14: int = RpgSystem.clue_count(game.save, "", ds14.rpg_content)
	var real_res14: String = JSON.stringify(game.post_modal_clue_result)
	var real_read_b: Button = _find_button(game.screen_host, "阅读全文")
	_check(real_read_b != null, "R14 real library has 阅读全文 button")
	if real_read_b != null:
		await _click_control(real_read_b)
		await _frames(8)
	_check(game.current_screen == "real" and game.overlay_host.get_child_count() > 0, "R14 real library thread modal opens")
	_check(int(game.save.rpg.xp) == real_xp14 and RpgSystem.clue_count(game.save, "", ds14.rpg_content) == real_clues14 and JSON.stringify(game.post_modal_clue_result) == real_res14, "R14 real library modal never unlocks clues or changes XP")
	_check(_find_label_prefix(game.overlay_host, "真实原帖仅提供标题/正文与话题标签") != null and _find_button(game.overlay_host, "打开档案室") != null, "R14 real modal keeps 纯阅读不计分 note + 打开档案室 entry")
	var close_real14: Button = _find_button(game.overlay_host, "关闭")
	if close_real14 != null:
		await _click_control(close_real14)
		await _frames(6)

	# archive notebook clue notes: 2/3, 1/3, 0/3... + texts + old notebook UI
	var h_arch14b: Button = _find_header_button("档案室")
	if h_arch14b != null:
		await _click_control(h_arch14b)
		await _frames(8)
	var tab_nb: Button = _find_button(game.screen_host, "笔记本 ·")
	_check(tab_nb != null, "R14 archive notebook tab button present")
	if tab_nb != null:
		await _click_control(tab_nb)
		await _frames(8)
	_check(game.current_screen == "archive" and game.archive_tab == "notebook", "R14 real click opens archive notebook tab")
	_check(game.archive_notebook_clue_rows.size() == 5 and game.archive_notebook_clue_headers.size() == 5, "R14 notebook builds clue notes for 5 gates")
	var nb_hdr_ok: bool = true
	for k in ["askhistorians", "neutralpolitics", "amitheasshole", "explainlikeimfive", "historymemes"]:
		var hl = game.archive_notebook_clue_headers.get(k)
		var want: String = "线索 0/3"
		if k == "askhistorians":
			want = "线索 2/3"
		elif k == "neutralpolitics":
			want = "线索 1/3"
		if hl == null or hl.text != want:
			nb_hdr_ok = false
	_check(nb_hdr_ok, "R14 notebook per-gate headers 2/3 (askhistorians, 1 thread unlocked) / 1/3 (neutralpolitics) / 0/3 (rest)")
	var nb_h1: bool = _find_label_prefix(game.screen_host, "◆ 线索笔记") != null
	var nb_t1: bool = _find_label(game.screen_host, "钟楼里的年份刻痕") != null
	var nb_x1: bool = _find_label_prefix(game.screen_host, "学院猫艾达用爪尖敲了敲钟楼石壁") != null
	_check(nb_h1 and nb_t1 and nb_x1, "R14 notebook shows found clue titles + texts")
	_check(_find_label_prefix(game.screen_host, "原帖里的时间线") != null and _find_label_prefix(game.screen_host, "原帖里的争议焦点") != null, "R14 notebook shows read-post clues unlocked from threads")
	_check(_find_label_prefix(game.screen_host, "尚未发现") != null, "R14 notebook unfound clues render 尚未发现 placeholders")
	var first_cell: Control = null
	var rows0: Array = game.archive_notebook_clue_rows.get("askhistorians", [])
	if rows0.size() == 3:
		first_cell = rows0[0].get("cell", null)
	var nc_rect_ok: bool = false
	if first_cell != null:
		var nc_rect: Rect2 = first_cell.get_global_rect()
		print("[e2e] R14 notebook first clue cell rect=", nc_rect)
		nc_rect_ok = nc_rect.position.x >= 0.0 and nc_rect.end.x <= 1440.0 and nc_rect.position.y >= 64.0 and nc_rect.position.y < 860.0 and nc_rect.size.x > 120.0 and nc_rect.size.y >= 44.0
	_check(nc_rect_ok, "R14 notebook clue cell is readable inside 1440x860 (first cell on-screen)")
	_check(_find_label(game.screen_host, "总提交") != null and _find_button(game.screen_host, "打开本关") != null and _find_label_prefix(game.screen_host, "笔记本：每一关的") != null, "R14 old notebook stats + 打开本关 + description preserved")
	var h_adv14: Button = _find_header_button("冒险")
	if h_adv14 != null:
		await _click_control(h_adv14)
		await _frames(6)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0, "R14 header 冒险 returns cleanly to adventure")

	# ============ 16. R15 thought cabinet (real clicks)
	print("[e2e] ---- R15 thought cabinet ----")
	var ds15 = game.get_node("/root/DataStore")
	var rules15: Dictionary = ds15.rpg_rules()
	var content15: Dictionary = ds15.rpg_content
	var prev_path15: String = game.save_path
	game.save_path = "res://.cache/e2e_r15_save.json"
	var tmp15_abs: String = ProjectSettings.globalize_path("res://.cache/e2e_r15_save.json")
	game.save.rpg["xp"] = 360
	game.save.rpg["level"] = 4
	game.save.rpg["rewards_claimed_level"] = 4
	game.save.rpg["thoughts_equipped"] = []
	game.save.rpg["thoughts_unlocked"] = []
	var nu15: Array = RpgSystem.refresh_thought_unlocks(game.save, rules15, content15)
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(8)
	print("[e2e] R15 unlocked=", str(nu15), " badges=", str(game.save.get("badges", [])))
	var h_th15: Button = _find_header_button("思维阁")
	_check(h_th15 != null, "R15 header 思维阁 button present")
	if h_th15 != null:
		await _click_control(h_th15)
		await _frames(8)
	_check(game.thought_panel_open and game.current_screen == "adventure" and game.overlay_host.get_child_count() == 1 and game.thought_panel_paper != null, "R15 real click header 思维阁 opens cabinet over adventure")
	_check(game.crpg_world.input_locked and not game.crpg_world.nameplates_enabled, "R15 cabinet locks world input and hides nameplates")
	_check(game.thought_cards.size() == 8, "R15 cabinet renders 8 thought cards (got %d)" % game.thought_cards.size())
	_check(_find_label(game.overlay_host, "铁证如山") != null and _find_label(game.overlay_host, "梗是历史的回声") != null and _find_label(game.overlay_host, "夜航灯") != null and _find_label(game.overlay_host, "不耻下问") != null, "R15 thought names render on the 8 cards")
	_check(_find_label(game.overlay_host, "锁定条件 · 获得徽章 Meme Archivist") != null and _find_label(game.overlay_host, "锁定条件 · 首次掌握启蒙门") != null, "R15 two locked cards show exact unlock conditions")
	_check(game.thought_slot_widgets.size() == 3 and game.thought_slots_pill_lbl.text == "槽位 0/3" and game.thought_unlocked_pill_lbl.text == "已解锁 6/8", "R15 slot strip + pills show 槽位 0/3 + 已解锁 6/8")
	_check(game.thought_cards["meme_echo"].btn.disabled and game.thought_cards["meme_echo"].btn.text == "未解锁" and not game.thought_cards["iron_evidence"].btn.disabled and game.thought_cards["iron_evidence"].btn.text == "装备", "R15 locked button shows 未解锁; unlocked button shows enabled 装备")
	var paper_rect15: Rect2 = game.thought_panel_paper.get_global_rect()
	var card_first15: Rect2 = game.thought_cards["iron_evidence"]["card"].get_global_rect()
	var card_last15: Rect2 = game.thought_cards["unashamed_question"]["card"].get_global_rect()
	print("[e2e] R15 paper=", paper_rect15, " card_first=", card_first15, " card_last=", card_last15)
	_check(paper_rect15.position.x >= 0.0 and paper_rect15.end.x <= 1440.0 and paper_rect15.position.y >= 64.0 and paper_rect15.end.y <= 860.0, "R15 cabinet paper fits inside 1440x860")
	_check(card_first15.size.x >= 240.0 and card_first15.size.y >= 190.0 and card_last15.end.x <= paper_rect15.end.x and card_last15.end.y <= paper_rect15.end.y, "R15 8 cards (4x2) readable and fully inside paper")
	# real click: equip iron_evidence -> 1/3
	await _click_control(game.thought_cards["iron_evidence"].btn)
	await _frames(8)
	_check(RpgSystem.thought_equipped(game.save, "iron_evidence") and game.thought_slots_pill_lbl.text == "槽位 1/3" and str(game.thought_slot_widgets[0].name_lbl.text).contains("「铁证如山」") and str(game.thought_cards["iron_evidence"].btn.text) == "卸下", "R15 real click 装备 iron_evidence fills slot 1/3 and flips button to 卸下")
	_check(game.toast_label.text.begins_with("已装备思绪「铁证如山」 · 槽位 1/3") and game.thought_summary_lbl.text.contains("考据检定 +1"), "R15 equip toast + active effect summary show iron_evidence")
	# real click: equip warm_rhetoric -> 2/3
	await _click_control(game.thought_cards["warm_rhetoric"].btn)
	await _frames(8)
	_check(RpgSystem.thought_equipped(game.save, "warm_rhetoric") and game.thought_slots_pill_lbl.text == "槽位 2/3" and game.thought_summary_lbl.text.contains("墨币奖励 +10%") and RpgSystem.bonus_coin_pct(game.save, rules15, content15) == 10, "R15 real click 装备 warm_rhetoric fills slot 2/3 (+10% coin effect active)")
	# real click: equip night_lamp -> 3/3 full + hotspot radius 77.5
	await _click_control(game.thought_cards["night_lamp"].btn)
	await _frames(8)
	_check(RpgSystem.thought_equipped(game.save, "night_lamp") and game.thought_slots_pill_lbl.text == "槽位 3/3" and game.thought_summary_lbl.text.contains("热点高亮半径 +25%"), "R15 real click 装备 night_lamp fills slot 3/3 + summary")
	_check(abs(game.crpg_world.hotspot_screen_radius - 77.5) < 0.01, "R15 night_lamp widens world hotspot radius to 77.5 (+25%%) in real window")
	_check(game.thought_cards["hold_conclusion"].btn.disabled and str(game.thought_cards["hold_conclusion"].btn.text) == "槽位已满" and game.thought_cards["five_gates_regular"].btn.disabled and str(game.thought_cards["five_gates_regular"].btn.text) == "槽位已满", "R15 with 3/3 equipped remaining unlocked cards show disabled 槽位已满")
	# real click: unequip iron_evidence -> 2/3 + hole appears + hold_conclusion re-enabled
	await _click_control(game.thought_cards["iron_evidence"].btn)
	await _frames(8)
	_check((game.save.rpg.thoughts_equipped as Array) == ["warm_rhetoric", "night_lamp"] and game.thought_slots_pill_lbl.text == "槽位 2/3" and str(game.thought_slot_widgets[2].name_lbl.text).contains("空槽"), "R15 real click 卸下 iron_evidence frees slot -> 2/3 with empty slot 3")
	_check(not game.thought_cards["hold_conclusion"].btn.disabled and str(game.thought_cards["hold_conclusion"].btn.text) == "装备" and not game.thought_summary_lbl.text.contains("考据检定 +1") and game.toast_label.text.begins_with("已卸下思绪「铁证如山」 · 槽位 2/3"), "R15 unequip updates summary, re-enables 装备, shows 卸下 toast")
	var d15: Dictionary = {}
	if FileAccess.file_exists(tmp15_abs):
		var parsed15 = JSON.parse_string(FileAccess.get_file_as_string(tmp15_abs))
		d15 = parsed15 if typeof(parsed15) == TYPE_DICTIONARY else {}
	_check((d15.get("rpg", {}).get("thoughts_equipped", []) as Array) == ["warm_rhetoric", "night_lamp"], "R15 equip/unequip state persisted to disk save")
	# real click close -> world restored
	var close_th15: Button = _find_button(game.overlay_host, "关闭")
	_check(close_th15 != null, "R15 cabinet has 关闭 button")
	if close_th15 != null:
		await _click_control(close_th15)
		await _frames(8)
	_check(not game.thought_panel_open and game.overlay_host.get_child_count() == 0 and not game.crpg_world.input_locked and game.crpg_world.nameplates_enabled, "R15 closing cabinet unlocks world + restores nameplates")
	# character panel footer entry: 思维阁 · 2/3 -> back to cabinet with equipped state kept
	var h_char15: Button = _find_header_button("角色")
	if h_char15 != null:
		await _click_control(h_char15)
		await _frames(8)
	var ct_b15: Button = _find_button(game.overlay_host, "思维阁 · 2/3")
	_check(game.char_panel_open and ct_b15 != null, "R15 character panel footer shows 思维阁 · 2/3 (equipped state kept)")
	if ct_b15 != null:
		await _click_control(ct_b15)
		await _frames(8)
	_check(game.thought_panel_open and not game.char_panel_open and game.overlay_host.get_child_count() == 1 and (game.save.rpg.thoughts_equipped as Array).size() == 2, "R15 real click 思维阁 · 2/3 in character panel returns to cabinet with 2 equipped")
	var close_th15b: Button = _find_button(game.overlay_host, "关闭")
	if close_th15b != null:
		await _click_control(close_th15b)
		await _frames(8)
	if FileAccess.file_exists(tmp15_abs):
		DirAccess.remove_absolute(tmp15_abs)
	game.save_path = prev_path15
	_check(game.current_screen == "adventure" and not game.thought_panel_open and not game.char_panel_open and game.overlay_host.get_child_count() == 0 and not FileAccess.file_exists(tmp15_abs), "R15 cabinet closed cleanly, temp save removed")

	# ============ 17. R16 casebook + reputation + level rewards (real clicks)
	print("[e2e] ---- R16 casebook / reputation / level rewards ----")
	var ds16 = game.get_node("/root/DataStore")
	var rules16: Dictionary = ds16.rpg_rules()
	var content16: Dictionary = ds16.rpg_content
	var camp16: Array = ds16.campaign()
	var prev_path16: String = game.save_path
	game.save_path = "res://.cache/e2e_r16_save.json"
	var tmp16_abs: String = ProjectSettings.globalize_path("res://.cache/e2e_r16_save.json")
	if FileAccess.file_exists(tmp16_abs):
		DirAccess.remove_absolute(tmp16_abs)
	var h1_16: String = str(camp16[0]["threads"][0])
	var h2_16: String = str(camp16[0]["threads"][1])
	var e1_16: String = str(camp16[3]["threads"][0])
	var s16: Dictionary = game._default_save()
	s16["karma"] = 500
	s16["coins"] = 20
	s16["inspiration"] = 2
	s16["xp"] = 0
	s16["badges"] = ["first_reply", "historian", "diplomat", "karma100"]
	s16["stats"] = {"submissions": 1, "total_words": 160, "warnings": 0, "sum_score": 92}
	s16["mastered_questions"] = [h1_16]
	s16["read_posts"] = [h1_16, h2_16, e1_16]
	s16["question_progress"] = {
		h1_16: {"best": 92, "attempts": 1, "last_score": 92, "updated": "2026-12-26"},
		h2_16: {"best": 90, "attempts": 1, "last_score": 90, "updated": "2026-12-26"},
		e1_16: {"best": 70, "attempts": 1, "last_score": 70, "updated": "2026-12-26"}
	}
	s16["stages"]["0"]["mastered"] = true
	s16["stages"]["0"]["best"] = 92
	s16["stages"]["0"]["attempts"] = 1
	s16["stages"]["0"]["task_id"] = h1_16
	s16["stages"]["1"]["mastered"] = true
	s16["stages"]["1"]["best"] = 90
	s16["stages"]["1"]["attempts"] = 1
	s16["stages"]["1"]["task_id"] = h2_16
	s16["crpg"] = {"met": ["npc_historian"], "claimed": {"1": true}, "pages": {}}
	s16["rpg"] = RpgSystem.default_rpg(rules16)
	s16["rpg"]["level"] = 1
	s16["rpg"]["xp"] = 60
	s16["rpg"]["rewards_claimed_level"] = 1
	s16["rpg"]["skill_points"] = 0
	s16["rpg"]["attr_points"] = 0
	s16["rpg"]["reputation"] = {"askhistorians": 30, "neutralpolitics": 55}
	s16["rpg"]["thoughts_unlocked"] = []
	s16["rpg"]["thoughts_equipped"] = []
	var cl16: Array = RpgSystem.clues_for_stage("askhistorians", content16)
	var cmap16: Dictionary = {}
	for i in range(mini(2, cl16.size())):
		cmap16[str(cl16[i].get("id", ""))] = true
	s16["rpg"]["clues"] = cmap16
	game.save = s16
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(8)
	if game.crpg_casebook_open_btn == null:
		game.show_screen("adventure", {"fresh": true})
		game.refresh_header()
		game._crpg_refresh_all()
		await _frames(8)
	# 17a. HUD tracker entry 案件簿 / 展开 ▸
	_check(game.crpg_casebook_open_btn != null and game.crpg_casebook_open_btn.text == "展开 ▸" and _find_label_prefix(game.crpg_hud_root, "案件簿") != null, "R16 HUD tracker shows 案件簿 + 展开 ▸ button")
	var open16: Button = game.crpg_casebook_open_btn
	await _click_control(open16)
	await _frames(10)
	_check(game.casebook_panel_open and game.current_screen == "adventure" and game.overlay_host.get_child_count() == 1 and game.casebook_panel_paper != null, "R16 real click 展开 ▸ opens casebook paper over adventure")
	_check(game.crpg_world.input_locked and not game.crpg_world.nameplates_enabled, "R16 casebook locks world input + hides nameplates")
	var pr16: Rect2 = game.casebook_panel_paper.get_global_rect()
	print("[e2e] R16 casebook paper=", pr16, " gate0=", game.casebook_gate_cards["askhistorians"]["card"].get_global_rect() if game.casebook_gate_cards.has("askhistorians") else Rect2())
	_check(pr16.position.x >= 0.0 and pr16.end.x <= 1440.0 and pr16.position.y >= 64.0 and pr16.end.y <= 860.0 and pr16.size.x >= 1100.0, "R16 casebook paper fits 1440x860 below the header")
	_check(game.casebook_gate_cards.size() == 5 and game.casebook_question_widgets.size() == 20 and game.casebook_rep_rows.size() == 5, "R16 real panel builds 5 gate cards x 4 questions + 5 reputation bars")
	var top16_ok: bool = true
	for txt16 in ["案件簿 · CASEBOOK", "已读 3/20", "已掌握 1/20", "可领奖 1", "已领 1", "线索 2/15", "等级 Lv.1"]:
		if _find_label(game.overlay_host, txt16) == null:
			top16_ok = false
			print("[e2e] R16 missing top pill: ", txt16)
	_check(top16_ok, "R16 top pills show 已读 3/20 · 已掌握 1/20 · 可领奖 1 · 已领 1 · 线索 2/15 · 等级 Lv.1")
	_check(str(game.casebook_gate_cards["askhistorians"].status_lbl.text) == "可领奖" and str(game.casebook_gate_cards["neutralpolitics"].status_lbl.text) == "已领" and str(game.casebook_gate_cards["amitheasshole"].status_lbl.text) == "未读" and str(game.casebook_gate_cards["explainlikeimfive"].status_lbl.text) == "进行中" and str(game.casebook_gate_cards["historymemes"].status_lbl.text) == "未读", "R16 gate headers show 可领奖 / 已领 / 未读 / 进行中 / 未读")
	var statuses16_ok: bool = true
	for st16 in ["已掌握", "可领奖", "已领", "进行中", "未读"]:
		if _find_label(game.overlay_host, st16) == null:
			statuses16_ok = false
			print("[e2e] R16 missing status label: ", st16)
	_check(statuses16_ok, "R16 real overlay visibly renders all five statuses 已掌握/可领奖/已领/进行中/未读")
	_check(str(game.casebook_question_widgets[h1_16].status_lbl.text) == "已掌握" and str(game.casebook_question_widgets[h1_16].meta_lbl.text) == "已读 · 线索 2/3 · 最佳 92" and str(game.casebook_question_widgets[h2_16].status_lbl.text) == "可领奖", "R16 question rows show per-question status + 已读 · 线索 n/3 · 最佳分")
	_check(abs(float(game.casebook_rep_rows["askhistorians"].bar.value) - 30.0) < 0.01 and str(game.casebook_rep_rows["askhistorians"].value_lbl.text) == "30" and str(game.casebook_rep_rows["askhistorians"].tier_lbl.text) != "" and abs(float(game.casebook_rep_rows["neutralpolitics"].bar.value) - 55.0) < 0.01, "R16 5 reputation bars render values (AskHistorians 30 / NeutralPolitics 55) + tiers")
	var gate0_rect16: Rect2 = game.casebook_gate_cards["askhistorians"]["card"].get_global_rect()
	var gate4_rect16: Rect2 = game.casebook_gate_cards["historymemes"]["card"].get_global_rect()
	_check(gate0_rect16.position.x >= pr16.position.x and gate0_rect16.size.x >= 205.0 and gate4_rect16.end.x <= pr16.end.x and gate4_rect16.size.y >= 240.0 and gate4_rect16.position.y + gate4_rect16.size.y <= pr16.end.y, "R16 five gate columns are readable side-by-side inside the casebook paper")
	# close via real click
	await _click_control(game.casebook_close_btn)
	await _frames(8)
	_check(not game.casebook_panel_open and game.overlay_host.get_child_count() == 0 and not game.crpg_world.input_locked and game.crpg_world.nameplates_enabled, "R16 real click 关闭 × restores HUD/world")
	# 17b. footer switch: 角色面板 → / 思维阁 →
	await _click_control(game.crpg_casebook_open_btn)
	await _frames(8)
	await _click_control(game.casebook_char_btn)
	await _frames(8)
	_check(game.char_panel_open and not game.casebook_panel_open and game.overlay_host.get_child_count() == 1 and game.char_rep_rows.size() == 5, "R16 real click 角色面板 → opens character panel with 5 reputation rows")
	await _click_control(game.char_close_btn)
	await _frames(8)
	await _click_control(game.crpg_casebook_open_btn)
	await _frames(8)
	await _click_control(game.casebook_thought_btn)
	await _frames(8)
	_check(game.thought_panel_open and not game.casebook_panel_open and game.overlay_host.get_child_count() == 1 and game.thought_cards.size() == 8, "R16 real click 思维阁 → opens thought cabinet (8 thoughts)")
	await _click_control(game.thought_close_btn)
	await _frames(8)
	_check(game.overlay_host.get_child_count() == 0 and not game.thought_panel_open and not game.char_panel_open, "R16 cabinet/char panels closed cleanly")
	# 17c. click question row -> studio stage 0 thread 1
	await _click_control(game.crpg_casebook_open_btn)
	await _frames(8)
	var qrow16: Control = game.casebook_question_widgets[h2_16]["row"]
	await _click_control(qrow16)
	await _frames(10)
	_check(game.current_screen == "studio" and game.active_stage_idx == 0 and game.studio_thread_idx == 1 and not game.casebook_panel_open, "R16 real click question Q2 opens writing studio at stage 0 thread 1")
	var h_adv16: Button = _find_header_button("冒险")
	_check(h_adv16 != null, "R16 header 冒险 button present to return from studio")
	if h_adv16 != null:
		await _click_control(h_adv16)
		await _frames(8)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0, "R16 header 冒险 returns to adventure")
	if game.crpg_casebook_open_btn == null:
		game.show_screen("adventure", {"fresh": true})
		game.refresh_header()
		game._crpg_refresh_all()
		await _frames(8)
	# 17d. claim quest -> +10 声望 +25 XP -> Lv2 grants (skill point / +5 墨币 / +1 灵感 / 2nd thought slot)
	game._crpg_open_dialogue("npc_historian", false)
	await _frames(8)
	_check(game.crpg_dialog_open and game.crpg_dialog_npc == "npc_historian", "R16 historian dialogue open at ready state for claim")
	var claim16: Button = _find_button(game.crpg_dialog, "领取通关奖励")
	_check(claim16 != null, "R16 dialogue offers 领取通关奖励")
	if claim16 != null:
		await _click_control(claim16)
		await _frames(10)
	_check(bool(game.save.crpg.claimed.get("0", false)) and RpgSystem.get_reputation(game.save, "askhistorians") == 40, "R16 real click claim: quest claimed + AskHistorians reputation 30 -> 40")
	_check(int(game.save.rpg.xp) == 85 and int(game.save.rpg.level) == 2 and int(game.save.rpg.rewards_claimed_level) == 2, "R16 claim +25 RPG XP (60 -> 85) reaches Lv.2 and claims Lv2 rewards")
	_check(int(game.save.coins) == 33 and int(game.save.inspiration) == 3 and int(game.save.rpg.skill_points) == 1 and int(game.save.xp) == 25 and int(game.save.karma) == 515, "R16 claim keeps legacy +15/+8/+25 and adds Lv2 +5 墨币/+1 灵感/+1 技能点 (coins 33, insp 3)")
	_check(int(game.save.rpg.attr_points) == 0 and RpgSystem.thought_slots_unlocked(game.save, rules16) == 2 and (game.save.rpg.thoughts_unlocked as Array).has("iron_evidence") and (game.save.rpg.thoughts_unlocked as Array).has("night_lamp"), "R16 Lv2 unlocks 2nd thought slot + iron_evidence/night_lamp thoughts")
	_check(game.crpg_reward_banner.visible and _find_label(game.crpg_reward_box, "+15 Karma") != null and _find_label(game.crpg_reward_box, "+10 声望 · AskHistorians") != null and _find_label(game.crpg_reward_box, "+25 经验") != null and _find_label(game.crpg_reward_box, "升级 Lv.2") != null, "R16 reward banner shows legacy pills + +10 声望 · AskHistorians + +25 经验 + 升级 Lv.2")
	_check(_find_label_prefix(game.crpg_reward_box, "Lv.2 奖励 · ") != null and _find_label_prefix(game.crpg_reward_box, "✦ 新思绪 · ") != null, "R16 reward banner shows Lv.2 奖励 summary + 新思绪 pills")
	_check(game.toast_label.visible and game.toast_label.text.begins_with("升级！Lv.2") and game.toast_label.text.contains("技能点 +1") and game.toast_label.text.contains("2 个思维槽"), "R16 level-up toast announces 升级！Lv.2 + summary (got %s)" % game.toast_label.text)
	var disk16: Dictionary = {}
	if FileAccess.file_exists(tmp16_abs):
		var parsed16 = JSON.parse_string(FileAccess.get_file_as_string(tmp16_abs))
		disk16 = parsed16 if typeof(parsed16) == TYPE_DICTIONARY else {}
	_check(int(disk16.get("rpg", {}).get("level", 0)) == 2 and int(disk16.get("rpg", {}).get("rewards_claimed_level", 0)) == 2 and int(disk16.get("rpg", {}).get("skill_points", 0)) == 1 and int(disk16.get("rpg", {}).get("reputation", {}).get("askhistorians", 0)) == 40 and int(disk16.get("coins", 0)) == 33 and int(disk16.get("inspiration", 0)) == 3, "R16 Lv2 + reputation + coins persisted to disk save")
	_check(_find_button(game.crpg_dialog, "再写一版 · 打开写作台") != null, "R16 dialogue refreshed to claimed state after level-up")
	var leave16: Button = _find_button(game.crpg_dialog, "离开")
	if leave16 != null:
		await _click_control(leave16)
		await _frames(6)
	_check(not bool(game.crpg_dialog_open), "R16 离开 closes dialogue after claim")
	# 17e. reopen casebook: statuses/rep/level refreshed live
	await _click_control(game.crpg_casebook_open_btn)
	await _frames(8)
	_check(game.casebook_panel_open and str(game.casebook_gate_cards["askhistorians"].status_lbl.text) == "已领" and str(game.casebook_question_widgets[h1_16].status_lbl.text) == "已掌握" and str(game.casebook_question_widgets[h2_16].status_lbl.text) == "已领", "R16 reopened casebook shows AskHistorians gate + questions now 已领/已掌握")
	_check(abs(float(game.casebook_rep_rows["askhistorians"].bar.value) - 40.0) < 0.01 and _find_label(game.overlay_host, "已领 2") != null and _find_label(game.overlay_host, "可领奖 0") != null and _find_label(game.overlay_host, "等级 Lv.2") != null, "R16 casebook refreshed after claim: rep 40, 已领 2, 可领奖 0, 等级 Lv.2")
	await _click_control(game.casebook_close_btn)
	await _frames(8)
	if FileAccess.file_exists(tmp16_abs):
		DirAccess.remove_absolute(tmp16_abs)
	game.save_path = prev_path16
	_check(not game.casebook_panel_open and game.overlay_host.get_child_count() == 0 and not game.crpg_world.input_locked and game.crpg_world.nameplates_enabled and not FileAccess.file_exists(tmp16_abs), "R16 casebook closed, world restored, temp save removed")

	# ============ 18. R17 stationery shop (real clicks: open, equip, buy, equip, unequip, switch, close)
	print("[e2e] ---- R17 stationery shop / 4 slots / buy + equip ----")
	var ds17 = game.get_node("/root/DataStore")
	var rules17: Dictionary = ds17.rpg_rules()
	var prev_path17: String = game.save_path
	game.save_path = "res://.cache/e2e_r17_save.json"
	var tmp17_abs: String = ProjectSettings.globalize_path("res://.cache/e2e_r17_save.json")
	if FileAccess.file_exists(tmp17_abs):
		DirAccess.remove_absolute(tmp17_abs)
	var s17: Dictionary = game._default_save()
	s17["karma"] = 500
	s17["coins"] = 100
	s17["inspiration"] = 2
	s17["xp"] = 0
	s17["last_day"] = ""
	s17["badges"] = ["first_reply", "historian", "diplomat", "karma100"]
	s17["mastered_questions"] = []
	s17["read_posts"] = []
	s17["question_progress"] = {}
	s17["crpg"] = {"met": ["npc_historian"], "claimed": {"1": true}, "pages": {}}
	s17["rpg"] = RpgSystem.default_rpg(rules17)
	s17["rpg"]["level"] = 3
	s17["rpg"]["xp"] = RpgSystem.total_xp_to_level(3, rules17)
	s17["rpg"]["rewards_claimed_level"] = 3
	s17["rpg"]["skill_points"] = 0
	s17["rpg"]["attr_points"] = 0
	s17["rpg"]["thoughts_unlocked"] = []
	s17["rpg"]["thoughts_equipped"] = []
	s17["rpg"]["stationery_owned"] = ["nib_brass", "nib_wolf", "ink_archive_waterproof", "paper_archive_grid", "paper_old_blotter", "lamp_kerosene"]
	s17["rpg"]["stationery_equipped"] = {"nib": "nib_brass", "ink": "ink_archive_waterproof", "paper": "paper_archive_grid", "lamp": "lamp_kerosene"}
	game.save = s17
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(10)
	_check(game.crpg_btn_shop != null and is_instance_valid(game.crpg_btn_shop), "R17 adventure HUD action bar has 书报亭 button")
	# 18a. real click HUD 书报亭 -> shop panel
	await _click_control(game.crpg_btn_shop)
	await _frames(8)
	_check(game.shop_panel_open and game.overlay_host.get_child_count() == 1 and game.shop_panel_paper != null and str(game.shop_panel_paper.name) == "ShopPaper", "R17 clicking HUD 书报亭 opens shop paper panel")
	_check(bool(game.crpg_world.input_locked) and not bool(game.crpg_world.nameplates_enabled), "R17 shop locks world input + hides nameplates")
	var vs17: Vector2 = game.get_viewport().get_visible_rect().size
	var pr17: Rect2 = game.shop_panel_paper.get_global_rect()
	_check(pr17.size.x >= 1100.0 and pr17.position.x >= -0.5 and pr17.position.y >= 60.0 and pr17.end.x <= vs17.x + 0.5 and pr17.end.y <= vs17.y + 0.5, "R17 shop paper fits 1440x860 below header (rect=%s)" % str(pr17))
	_check(game.shop_slot_cards.size() == 4 and game.shop_item_widgets.size() == 12, "R17 shop shows 4 slot cards + 12 item cards")
	_check(str(game.shop_pills["coins"].text) == "墨币 100" and str(game.shop_pills["owned"].text) == "已购 6/12" and str(game.shop_pills["equipped"].text) == "已装备 4/4" and str(game.shop_pills["slots"].text) == "槽位 4/4" and str(game.shop_pills["level"].text) == "等级 Lv.3", "R17 shop pills show 墨币 100 / 已购 6/12 / 已装备 4/4 / 槽位 4/4 / 等级 Lv.3")
	_check(str(game.shop_item_widgets["nib_brass"].state) == "equipped" and str(game.shop_item_widgets["nib_wolf"].state) == "owned" and str(game.shop_item_widgets["nib_quill_old"].state) == "buyable" and str(game.shop_item_widgets["ink_ember"].state) == "coins_low", "R17 shop shows 已装备 / 已拥有 / 可购买 / 墨币不足 state cards")
	# 18b. real click 装备 on owned nib_wolf -> replaces nib_brass
	await _click_control(game.shop_item_widgets["nib_wolf"].btn)
	await _frames(8)
	_check(str(game.save.rpg.stationery_equipped["nib"]) == "nib_wolf" and str(game.shop_item_widgets["nib_wolf"].state) == "equipped" and str(game.shop_item_widgets["nib_brass"].state) == "owned", "R17 click 装备 on 狼毫小楷 equips it; 黄铜蘸水笔 returns to 已拥有")
	_check(str(game.shop_slot_cards["nib"].name_lbl.text).contains("狼毫小楷") and str(game.shop_summary_lbl.text).contains("辩才检定 +1") and not str(game.shop_summary_lbl.text).contains("修辞检定 +1"), "R17 nib slot strip + active summary switch to 狼毫小楷 / 辩才检定 +1")
	_check(game.toast_label.visible and game.toast_label.text.contains("已装备文具「狼毫小楷」") and game.toast_label.text.contains("辩才检定 +1"), "R17 equip toast shows 已装备文具「狼毫小楷」 + 辩才检定 +1")
	# 18c. real click 购买 on 午夜蓝墨 (70) -> coins 30; then 装备 it
	await _click_control(game.shop_item_widgets["ink_midnight"].btn)
	await _frames(8)
	_check(int(game.save.coins) == 30 and (game.save.rpg.stationery_owned as Array).has("ink_midnight") and str(game.shop_item_widgets["ink_midnight"].state) == "owned", "R17 click 购买 on 午夜蓝墨: coins 100 -> 30, card becomes 已拥有")
	_check(str(game.shop_pills["coins"].text) == "墨币 30" and str(game.shop_pills["owned"].text) == "已购 7/12" and str(game.shop_item_widgets["nib_quill_old"].state) == "coins_low", "R17 pills refresh (墨币 30 / 已购 7/12) and 100-coin 旧鹅毛笔 flips to 墨币不足")
	_check(game.toast_label.text.contains("已购买文具「午夜蓝墨」") and game.toast_label.text.contains("-70"), "R17 buy toast 已购买文具「午夜蓝墨」 -70")
	await _click_control(game.shop_item_widgets["ink_midnight"].btn)
	await _frames(8)
	_check(str(game.save.rpg.stationery_equipped["ink"]) == "ink_midnight" and str(game.shop_item_widgets["ink_midnight"].state) == "equipped" and str(game.shop_item_widgets["ink_archive_waterproof"].state) == "owned", "R17 click 装备 on 午夜蓝墨 equips it; 防水档案墨 returns to 已拥有")
	_check(str(game.shop_summary_lbl.text).contains("逻辑检定 +1") and not str(game.shop_summary_lbl.text).contains("墨币奖励 +15%"), "R17 active summary after 午夜蓝墨: 逻辑检定 +1 replaces 墨币奖励 +15%")
	var disk17: Dictionary = {}
	if FileAccess.file_exists(tmp17_abs):
		var parsed17 = JSON.parse_string(FileAccess.get_file_as_string(tmp17_abs))
		if typeof(parsed17) == TYPE_DICTIONARY:
			disk17 = parsed17
	_check(int(disk17.get("coins", -1)) == 30 and str((((disk17.get("rpg", {}) as Dictionary).get("stationery_equipped", {}) as Dictionary)).get("ink", "")) == "ink_midnight", "R17 buy + equip persisted to disk (coins 30, equipped.ink ink_midnight)")
	# 18d. real click 卸下 on ink_midnight
	await _click_control(game.shop_item_widgets["ink_midnight"].btn)
	await _frames(8)
	_check(str(game.save.rpg.stationery_equipped["ink"]) == "" and str(game.shop_item_widgets["ink_midnight"].state) == "owned" and str(game.shop_slot_cards["ink"].name_lbl.text).contains("空槽"), "R17 click 卸下 empties ink slot and card returns to 已拥有")
	_check(game.toast_label.text.contains("已卸下文具「午夜蓝墨」") and game.toast_label.text.contains("墨槽空出"), "R17 unequip toast 已卸下文具「午夜蓝墨」 墨槽空出")
	# 18e. real click footer 角色面板 → then footer 书报亭 · 文具 4/4 back to shop
	await _click_control(game.shop_char_btn)
	await _frames(8)
	_check(game.char_panel_open and not game.shop_panel_open and game.overlay_host.get_child_count() == 1 and game.char_panel_paper != null, "R17 click 角色面板 → switches to character panel")
	var char_shop17: Button = _find_button(game.overlay_host, "书报亭")
	_check(char_shop17 != null and str(char_shop17.text).contains("3/4"), "R17 character panel footer shows 书报亭 · 文具 3/4 after unequip (got %s)" % (str(char_shop17.text) if char_shop17 != null else "null"))
	await _click_control(char_shop17)
	await _frames(8)
	_check(game.shop_panel_open and not game.char_panel_open and game.overlay_host.get_child_count() == 1 and game.shop_item_widgets.size() == 12, "R17 click character panel 书报亭 · 文具 returns to shop")
	# 18f. real click 关闭 -> clean close
	await _click_control(game.shop_close_btn)
	await _frames(8)
	if FileAccess.file_exists(tmp17_abs):
		DirAccess.remove_absolute(tmp17_abs)
	game.save_path = prev_path17
	_check(not game.shop_panel_open and game.overlay_host.get_child_count() == 0 and not game.crpg_world.input_locked and game.crpg_world.nameplates_enabled and not FileAccess.file_exists(tmp17_abs), "R17 shop closed cleanly, world restored, temp save removed")

	# ============ 19. R18 badge wall v4 + +25 badge XP + per-question mastery in a real window
	print("[e2e] ---- R18 badge wall v4 + badge/mastery XP ----")
	var prev_path18: String = game.save_path
	var tmp18_path: String = "res://.cache/e2e_r18_save.json"
	var tmp18_abs: String = ProjectSettings.globalize_path(tmp18_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.cache"))
	if FileAccess.file_exists(tmp18_abs):
		DirAccess.remove_absolute(tmp18_abs)
	var rules18: Dictionary = game._rpg_rules_dict()
	var DS18 = game.get_node("/root/DataStore")
	var s18: Dictionary = _make_save_r18_e2e(rules18, 8)
	game.save = s18
	game.save_path = tmp18_path
	game.refresh_header()
	game.archive_tab = "posts"
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(10)
	# 19a. real click header 档案室 -> real click 徽章 tab -> paper wall
	var arch18: Button = _find_header_button("档案室")
	_check(arch18 != null, "R18 header 档案室 button exists")
	await _click_control(arch18)
	await _frames(10)
	_check(game.current_screen == "archive" and game.archive_tab == "posts", "R18 header 档案室 opens archive (posts tab)")
	var tab18: Button = _find_button(game, "徽章 · 8/12")
	_check(tab18 != null, "R18 archive tab shows 徽章 · 8/12 button")
	await _click_control(tab18)
	await _frames(10)
	_check(game.current_screen == "archive" and game.archive_tab == "badges" and game.badge_wall_panel != null and game.badge_wall_cards.size() == 12, "R18 clicking 徽章 tab renders v4 paper wall with 12 badge cards")
	var pr18: Rect2 = game.badge_wall_panel.get_global_rect()
	var vs18: Vector2 = game.get_viewport().get_visible_rect().size
	_check(pr18.position.x >= 0.0 and pr18.position.y >= 60.0 and pr18.size.x >= 700.0 and pr18.end.x <= vs18.x + 0.5 and pr18.end.y <= vs18.y + 0.5, "R18 badge wall paper fits 1440x860 below header (rect=%s)" % str(pr18))
	_check(str(game.badge_wall_pills["earned"].text) == "已点亮 8/12" and str(game.badge_wall_pills["xp"].text) == "首获 +25 经验/枚" and str(game.badge_wall_pills["remaining"].text) == "未点亮 4 枚" and str(game.badge_wall_pills["potential"].text) == "可再得 +100 经验", "R18 wall pills: 已点亮 8/12 / 首获 +25 经验/枚 / 未点亮 4 枚 / 可再得 +100 经验")
	_check(game.badge_wall_progress != null and abs(game.badge_wall_progress.value - 8.0) < 0.01 and abs(game.badge_wall_progress.max_value - 12.0) < 0.01, "R18 wall progress bar shows 8 / 12")
	_check(game.badge_wall_next_lbl != null and game.badge_wall_next_lbl.text == "下一枚 · 「Meme Archivist」 · 最佳 84 / 85 分", "R18 wall next-badge line shows Meme Archivist 84/85 (got %s)" % (game.badge_wall_next_lbl.text if game.badge_wall_next_lbl != null else "null"))
	var wg18: GridContainer = game.badge_wall_panel.find_child("BadgeWallGrid", true, false) as GridContainer
	_check(wg18 != null and wg18.columns == 4 and wg18.get_child_count() == 12, "R18 badge grid 4 columns x 3 rows = 12")
	_check(str(game.badge_wall_cards["historian"].state_lbl.text) == "已获得" and str(game.badge_wall_cards["meme_archivist"].state_lbl.text) == "下一枚" and str(game.badge_wall_cards["streak3"].state_lbl.text) == "未解锁" and str(game.badge_wall_cards["level5"].progress_lbl.text) == "Lv.2 / Lv.5 · Karma 420 / 1300", "R18 cards show 已获得 / 下一枚 / 未解锁 + live Karma 420/1300 progress")
	_check(str(game.badge_wall_cards["meme_archivist"].progress_lbl.text) == "最佳 84 / 85 分" and str(game.badge_wall_cards["meme_archivist"].hint_lbl.text) == "条件 · 第 5 关 85+", "R18 next badge card shows 最佳 84 / 85 分 + 条件 第 5 关 85+")
	# 19b. real click 笔记本 tab then back to 徽章 tab
	var nb_tab18: Button = _find_button(game, "笔记本 · 12")
	_check(nb_tab18 != null, "R18 archive tab 笔记本 · 12 present")
	await _click_control(nb_tab18)
	await _frames(8)
	_check(game.archive_tab == "notebook" and game.badge_wall_panel == null, "R18 click 笔记本 switches tab and clears badge wall refs")
	var badge_tab18: Button = _find_button(game, "徽章 · 8/12")
	await _click_control(badge_tab18)
	await _frames(10)
	_check(game.archive_tab == "badges" and game.badge_wall_panel != null and game.badge_wall_cards.size() == 12, "R18 click 徽章 again re-renders the 12-card wall")
	# 19c. real click header 冒险 -> studio submit: new badge Amateur Historian (+25 XP) + per-question mastery (+30 XP)
	var adv18: Button = _find_header_button("冒险")
	_check(adv18 != null, "R18 header 冒险 button exists")
	await _click_control(adv18)
	await _frames(10)
	_check(game.current_screen == "adventure" and game.crpg_world != null and bool(game.crpg_world.active), "R18 header 冒险 returns to CRPG world")
	var s18_sub: Dictionary = _make_save_r18_e2e(rules18, 0)
	var all_ids18: Array = []
	for b in DS18.badges():
		if str(b.get("id", "")) != "historian":
			all_ids18.append(str(b.get("id", "")))
	s18_sub["badges"] = all_ids18
	s18_sub["mastered_questions"] = []
	s18_sub["read_posts"] = []
	s18_sub["question_progress"] = {}
	s18_sub["stages"] = game._default_save()["stages"].duplicate(true)
	var st0_18: Dictionary = s18_sub["stages"]["0"]
	st0_18["attempts"] = 1
	st0_18["best"] = 92
	st0_18["mastered"] = true
	st0_18["task_id"] = "smoke_prev"
	st0_18["mode"] = "History Answer"
	st0_18["last_score"] = 92
	s18_sub["stages"]["0"] = st0_18
	s18_sub["rpg"]["level"] = 2
	s18_sub["rpg"]["xp"] = 100
	s18_sub["rpg"]["rewards_claimed_level"] = 2
	game.save = s18_sub
	game.save_path = tmp18_path
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _frames(8)
	game._demo_fill_text()
	await _frames(4)
	var submit18: Button = _find_button(game, "Submit 提交评分")
	_check(submit18 != null, "R18 studio Submit button present")
	await _click_control(submit18)
	await _frames(10)
	await create_timer(0.25).timeout
	await _frames(4)
	var res18: Dictionary = game.last_submit_result
	var score18: int = int(res18.get("score", 0))
	var base18: int = RpgSystem.xp_for_submission(score18, true, true, rules18)
	_check(score18 >= 85 and int(res18.get("rpg_xp_base", -1)) == base18 and base18 == 20 + score18 / 5 + 30, "R18 real submit on new question in mastered stage: score %d, base %d (first 20+score/5 + first-question mastery 30)" % [score18, int(res18.get("rpg_xp_base", -1))])
	_check(int(res18.get("rpg_xp_gained", -1)) == base18 + 25 and int(game.save.rpg.xp) == 100 + base18 + 25, "R18 real submit: +25 badge XP included -> +%d XP, rpg.xp 100 -> %d" % [base18 + 25, int(game.save.rpg.xp)])
	_check((game.save.badges as Array).has("historian") and _find_label_prefix(game.overlay_host, "★ 新徽章 · Amateur Historian · +25 经验") != null and _find_label_prefix(game.overlay_host, "+%d 经验" % (base18 + 25)) != null, "R18 result modal shows ★ 新徽章 · Amateur Historian · +25 经验 and +%d 经验" % (base18 + 25))
	_check(int(game.save.question_progress[str(game.save.stages["0"].task_id)].best) == score18 and (game.save.mastered_questions as Array).has(str(game.save.stages["0"].task_id)), "R18 question_progress + mastered_questions record the submitted question")
	var disk18: Dictionary = {}
	if FileAccess.file_exists(tmp18_abs):
		var parsed18 = JSON.parse_string(FileAccess.get_file_as_string(tmp18_abs))
		if typeof(parsed18) == TYPE_DICTIONARY:
			disk18 = parsed18
	var disk_q18: String = str((((disk18.get("stages", {}) as Dictionary).get("0", {}) as Dictionary)).get("task_id", ""))
	_check(int(disk18.get("rpg", {}).get("xp", 0)) == 100 + base18 + 25 and (disk18.get("badges", []) as Array).has("historian") and int((disk18.get("question_progress", {}) as Dictionary).get(disk_q18, {}).get("best", 0)) == score18, "R18 +25 badge XP + per-question mastery persisted to disk")
	var stay18: Button = _find_button(game.overlay_host, "留在本关")
	_check(stay18 != null, "R18 result modal has 留在本关 button")
	await _click_control(stay18)
	await _frames(8)
	if FileAccess.file_exists(tmp18_abs):
		DirAccess.remove_absolute(tmp18_abs)
	game.save_path = prev_path18
	_check(not FileAccess.file_exists(tmp18_abs) and game.overlay_host.get_child_count() == 0, "R18 result modal closed and temp save removed")

	# ============ 20. R19 painterly filter controls in settings modal + motion counters (real window clicks)
	print("[e2e] ---- R19 settings 油画滤镜 sliders + quality linkage + motion ----")
	var prev_path19: String = game.save_path
	game.save_path = "res://.cache/e2e_r19_save.json"
	var tmp19_abs: String = ProjectSettings.globalize_path("res://.cache/e2e_r19_save.json")
	if FileAccess.file_exists(tmp19_abs):
		DirAccess.remove_absolute(tmp19_abs)
	game.save = game._default_save()
	game.motion_enabled = true
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await create_timer(0.3).timeout
	await _frames(6)
	var mc_screen19: int = int(game.motion_counts.get("screen", 0))
	var mc_modal19: int = int(game.motion_counts.get("modal", 0))
	var mc_paper19: int = int(game.motion_counts.get("paper", 0))
	# 20a. real click header 画质 → settings modal with painterly controls
	var qbtn19: Button = _find_header_button("画质")
	_check(qbtn19 != null, "R19 header has 画质 button")
	if qbtn19 != null:
		await _click_control(qbtn19)
	await create_timer(0.24).timeout
	await _frames(4)
	_check(game.settings_open and game.settings_panel_ref != null and game.settings_panel_ref.modulate.a > 0.98 and game.settings_panel_ref.position == Vector2.ZERO, "R19 real click 画质 opens settings modal; fade+rise settles at alpha 1 / position (0,0)")
	_check(int(game.motion_counts.get("modal", 0)) == mc_modal19 + 1, "R19 modal motion counter +1 on opening settings")
	var pr19: Rect2 = game.settings_panel_ref.get_global_rect()
	_check(pr19.size.x == 780.0 and pr19.size.y == 680.0 and pr19.position.x >= 0.0 and pr19.position.y >= 0.0 and pr19.end.x <= 1440.5 and pr19.end.y <= 860.5, "R19 settings modal fits 1440x860 (rect=%s)" % str(pr19))
	_check(game.settings_painterly_toggle != null and game.settings_painterly_toggle.text.begins_with("油画滤镜") and game.settings_painterly_toggle.text.contains("● 开"), "R19 modal shows 油画滤镜 toggle ● 开")
	_check(game.settings_painterly_sliders.size() == 3 and game.settings_painterly_sliders["strength"] is HSlider and game.settings_painterly_sliders["grain"] is HSlider and game.settings_painterly_sliders["vignette"] is HSlider, "R19 modal shows 3 real HSlider widgets (笔触强度 / 画布颗粒 / 暗角)")
	_check(abs(float(game.settings_painterly_sliders["strength"].value) - 0.9) < 0.001 and abs(float(game.settings_painterly_sliders["grain"].value) - 0.06) < 0.001 and abs(float(game.settings_painterly_sliders["vignette"].value) - 0.42) < 0.001, "R19 sliders start at default 高 values 0.90 / 0.060 / 0.42")
	# 20b. real click 极致 preset → tier linkage live in Scene3D
	var ub19: Button = _find_button(game.overlay_host, "极致")
	_check(ub19 != null, "R19 settings shows 极致 preset button")
	if ub19 != null:
		await _click_control(ub19)
	await create_timer(0.24).timeout
	await _frames(4)
	var sp19: Dictionary = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "ultra" and bool(game.save.settings.painterly) and abs(float(game.save.settings.painterly_strength) - 1.0) < 0.001 and abs(float(game.save.settings.painterly_grain) - 0.07) < 0.001 and abs(float(game.save.settings.painterly_vignette) - 0.48) < 0.001, "R19 click 极致 links painterly to 1.00 / 0.070 / 0.48, preference stays on")
	_check(bool(sp19.get("enabled", false)) and abs(float(sp19.get("brush_strength", 0.0)) - 1.0) < 0.001 and abs(float(sp19.get("grain", 0.0)) - 0.07) < 0.001 and abs(float(sp19.get("vignette", 0.0)) - 0.48) < 0.001 and str(sp19.get("quality", "")) == "ultra", "R19 ultra applied live to Scene3D painterly shader params")
	# 20c. real click 低 preset → filter forced off, preference + sliders preserved, low note visible
	var lb19: Button = _find_button(game.overlay_host, "低")
	_check(lb19 != null, "R19 settings shows 低 preset button")
	if lb19 != null:
		await _click_control(lb19)
	await create_timer(0.24).timeout
	await _frames(4)
	sp19 = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "low" and bool(game.save.settings.painterly) and abs(float(game.save.settings.painterly_strength) - 1.0) < 0.001 and abs(float(game.save.settings.painterly_vignette) - 0.48) < 0.001 and not bool(sp19.get("enabled", true)) and str(sp19.get("quality", "")) == "low", "R19 click 低 forces filter off in Scene3D while keeping painterly=true + sliders 1.00 / 0.48")
	_check(_find_label_prefix(game.overlay_host, "低档强制关闭油画滤镜 · 偏好已保留") != null and _find_label_prefix(game.overlay_host, "▸ 低：70% 渲染分辨率") != null, "R19 低 tier shows 低档强制关闭 note + 低 preset description")
	_check(abs(float(game.settings_painterly_sliders["strength"].value) - 1.0) < 0.001 and abs(float(game.settings_painterly_sliders["vignette"].value) - 0.48) < 0.001, "R19 低 tier slider widgets keep showing preserved values 1.00 / 0.48")
	# 20d. real click 油画滤镜 toggle twice at low → preference flips, effective stays off
	await _click_control(game.settings_painterly_toggle)
	await create_timer(0.24).timeout
	await _frames(4)
	_check(not bool(game.save.settings.painterly) and game.settings_painterly_toggle != null and game.settings_painterly_toggle.text.contains("○ 关") and not bool(game.scene3d.get_painterly_params().get("enabled", true)), "R19 toggle off at low: save painterly=false, button ○ 关, Scene3D still disabled")
	_check(_find_label_prefix(game.overlay_host, "低档强制关闭油画滤镜 · 偏好已保留") != null, "R19 low note still shown when preference is off")
	await _click_control(game.settings_painterly_toggle)
	await create_timer(0.24).timeout
	await _frames(4)
	_check(bool(game.save.settings.painterly) and game.settings_painterly_toggle.text.contains("● 开") and not bool(game.scene3d.get_painterly_params().get("enabled", true)), "R19 toggle on again at low: preference back to true (● 开), effective still off")
	# 20e. real click 中 preset → tier values applied + sliders refreshed + enabled
	var mb19: Button = _find_button(game.overlay_host, "中")
	_check(mb19 != null, "R19 settings shows 中 preset button")
	if mb19 != null:
		await _click_control(mb19)
	await create_timer(0.24).timeout
	await _frames(4)
	sp19 = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "medium" and bool(sp19.get("enabled", false)) and abs(float(sp19.get("brush_strength", 0.0)) - 0.75) < 0.001 and abs(float(sp19.get("grain", 0.0)) - 0.045) < 0.001 and abs(float(sp19.get("vignette", 0.0)) - 0.36) < 0.001, "R19 click 中 links painterly 0.75 / 0.045 / 0.36 and re-enables Scene3D filter")
	_check(abs(float(game.settings_painterly_sliders["strength"].value) - 0.75) < 0.001 and abs(float(game.settings_painterly_sliders["grain"].value) - 0.045) < 0.001 and abs(float(game.settings_painterly_sliders["vignette"].value) - 0.36) < 0.001, "R19 中 preset refreshes all 3 slider widgets to 0.75 / 0.045 / 0.36")
	# 20f. real click on 笔触强度 slider track (~60%) → value changes, persists, live-applies
	var sl19: HSlider = game.settings_painterly_sliders["strength"]
	var slr19: Rect2 = sl19.get_global_rect()
	await _click_canvas(Vector2(slr19.position.x + slr19.size.x * 0.62, slr19.get_center().y))
	await _frames(6)
	var sv19: float = float(sl19.value)
	sp19 = game.scene3d.get_painterly_params()
	_check(sv19 > 0.5 and sv19 < 0.7 and abs(sv19 - 0.75) > 0.05, "R19 real click on 笔触强度 track moves slider from 0.75 to %.2f" % sv19)
	_check(abs(float(game.save.settings.painterly_strength) - sv19) < 0.001 and abs(float(sp19.get("brush_strength", 0.0)) - sv19) < 0.001, "R19 slider change persists (%.2f) + live-applies to Scene3D brush_strength" % sv19)
	_check(game.settings_painterly_value_lbls["strength"].text == "%.2f" % sv19 and game.settings_painterly_state_lbl.text.contains("%.2f" % sv19) and game.settings_cur_lbl.text.contains("油画滤镜 开"), "R19 value label + state note + summary refresh live (%.2f / 油画滤镜 开)" % sv19)
	var slg19: HSlider = game.settings_painterly_sliders["grain"]
	var slgr19: Rect2 = slg19.get_global_rect()
	await _click_canvas(Vector2(slgr19.position.x + slgr19.size.x * 0.55, slgr19.get_center().y))
	await _frames(6)
	var gv19: float = float(slg19.value)
	sp19 = game.scene3d.get_painterly_params()
	_check(gv19 > 0.09 and gv19 < 0.14 and abs(float(game.save.settings.painterly_grain) - gv19) < 0.001 and abs(float(sp19.get("grain", 0.0)) - gv19) < 0.001, "R19 real click on 画布颗粒 track moves grain to %.3f and live-applies" % gv19)
	var disk19: Dictionary = {}
	if FileAccess.file_exists(tmp19_abs):
		var parsed19 = JSON.parse_string(FileAccess.get_file_as_string(tmp19_abs))
		if typeof(parsed19) == TYPE_DICTIONARY:
			disk19 = parsed19
	_check(abs(float(disk19.get("settings", {}).get("painterly_strength", 0.0)) - sv19) < 0.001 and abs(float(disk19.get("settings", {}).get("painterly_grain", 0.0)) - gv19) < 0.001 and str(disk19.get("settings", {}).get("quality", "")) == "medium", "R19 slider values + 中 tier persisted to disk save")
	# 20g. real click 恢复默认 → defaults back; 完成 closes
	var rb19: Button = _find_button(game.overlay_host, "恢复默认")
	_check(rb19 != null, "R19 settings shows 恢复默认 button")
	if rb19 != null:
		await _click_control(rb19)
	await create_timer(0.24).timeout
	await _frames(4)
	sp19 = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "high" and bool(game.save.settings.painterly) and abs(float(game.save.settings.painterly_strength) - 0.9) < 0.001 and abs(float(sp19.get("brush_strength", 0.0)) - 0.9) < 0.001 and abs(float(sp19.get("vignette", 0.0)) - 0.42) < 0.001 and bool(sp19.get("enabled", false)), "R19 click 恢复默认 restores 高 + 0.90 / 0.060 / 0.42 enabled")
	var db19: Button = _find_button(game.overlay_host, "完成")
	_check(db19 != null, "R19 settings shows 完成 button")
	if db19 != null:
		await _click_control(db19)
	await _frames(8)
	_check(game.overlay_host.get_child_count() == 0 and not game.settings_open, "R19 click 完成 closes settings modal + clears settings_open")
	_check(int(game.motion_counts.get("modal", 0)) >= mc_modal19 + 6, "R19 modal motion counted on open + preset/toggle/reset rebuilds (%d → %d)" % [mc_modal19, int(game.motion_counts.get("modal", 0))])
	# 20h. real click header 角色 → paper reveal motion; close
	var charb19: Button = _find_header_button("角色")
	_check(charb19 != null, "R19 header has 角色 button")
	if charb19 != null:
		await _click_control(charb19)
	await _frames(8)
	_check(game.char_panel_open and int(game.motion_counts.get("paper", 0)) == mc_paper19 + 1, "R19 real click 角色 opens character paper panel + paper reveal counter +1")
	await create_timer(0.38).timeout
	await _frames(6)
	_check(game.char_panel_paper != null and abs(float(game.char_panel_paper.modulate.a) - 1.0) < 0.01 and game.overlay_host.find_child("MotionPageCover", true, false) == null, "R19 character panel reveals fully (alpha 1) and temporary page cover is freed")
	var cclose19: Button = _find_button(game.overlay_host, "关闭")
	if cclose19 != null:
		await _click_control(cclose19)
	await _frames(8)
	_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0, "R19 click 关闭 closes character panel")
	# 20i. real click header 档案室 → screen fade transition counted
	var arcb19: Button = _find_header_button("档案室")
	if arcb19 != null:
		await _click_control(arcb19)
	await _frames(4)
	_check(game.current_screen == "archive" and int(game.motion_counts.get("screen", 0)) == mc_screen19 + 1 and float(game.screen_host.modulate.a) <= 1.0, "R19 real click 档案室 switches screen and triggers a 160ms fade (counter %d → %d)" % [mc_screen19, int(game.motion_counts.get("screen", 0))])
	await create_timer(0.32).timeout
	await _frames(4)
	_check(abs(float(game.screen_host.modulate.a) - 1.0) < 0.01, "R19 screen fade settles to alpha 1")
	if FileAccess.file_exists(tmp19_abs):
		DirAccess.remove_absolute(tmp19_abs)
	game.save_path = prev_path19
	game.save = _make_save_r18_e2e(rules18, 8)
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(6)
	_check(not FileAccess.file_exists(tmp19_abs) and game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0, "R19 state restored (adventure, no overlay, temp save removed)")

	# ============ 21. R20 town atmosphere (rain/mist/flicker/wet ground) + nameplate/tooltip v4 + audio (real window)
	print("[e2e] ---- R20 atmosphere + tooltip v4 + audio ----")
	var prev_path20: String = game.save_path
	var tmp20_abs: String = ProjectSettings.globalize_path("res://.cache/e2e_r20_save.json")
	game.save_path = "res://.cache/e2e_r20_save.json"
	game.save = game._default_save()
	game.write_save()
	game.save.settings.quality = "high"
	game.save.settings.particles = true
	game._apply_settings(true)
	game.show_screen("adventure", {"fresh": true})
	game._crpg_sync_world_state()
	await _frames(8)
	await create_timer(0.5).timeout
	await _frames(4)
	var s3d20 = game.scene3d
	var w20 = game.crpg_world
	var ds20 = game.get_node("/root/DataStore")
	var info20: Dictionary = s3d20.town_atmosphere_info()
	_check(bool(info20.get("rain", false)) and s3d20.particles_town_rain != null and s3d20.particles_town_rain.emitting and s3d20.particles_town_rain.visible and int(info20.get("rain_amount", 0)) == 480, "R20 rain GPUParticles3D emitting + visible at high quality (amount=%d lifetime=%.2f)" % [int(info20.get("rain_amount", 0)), float(info20.get("rain_lifetime", 0.0))])
	_check(absf(float(info20.get("rain_lean_deg", 0.0)) - 12.0) < 1.2 and int(info20.get("mist_visible", 0)) == 6 and int(info20.get("puddles", 0)) == 10 and int(info20.get("lamp_streaks", 0)) == 6 and int(info20.get("wet_mats", 0)) == 5, "R20 atmosphere: rain lean %.1f° / mist 6 / puddles 10 / lamp streaks 6 / wet mats 5" % float(info20.get("rain_lean_deg", 0.0)))
	_check(float(info20.get("fog_base", 0.0)) >= 0.006 and float(info20.get("fog_density", 0.0)) > 0.0055 and float(info20.get("fog_energy", 0.0)) >= 0.58, "R20 town fog raised & breathing (base %.4f now %.5f energy %.3f)" % [float(info20.get("fog_base", 0.0)), float(info20.get("fog_density", 0.0)), float(info20.get("fog_energy", 0.0))])
	# nameplates: 2-line name + state caption (fresh save → 3 可交谈 + 2 未解锁)
	var cap_total20: int = 0
	var cap_match20: int = 0
	var halo_vis20: int = 0
	var halo_hid20: int = 0
	for i in range(5):
		var npci: Dictionary = game._crpg_npc_for_stage(i)
		var nid: String = str(npci.get("id", ""))
		if nid == "" or not w20.npc_nodes.has(nid):
			continue
		cap_total20 += 1
		var recn: Dictionary = w20.npc_nodes[nid]
		var st20: String = game._crpg_stage_state(i)
		var cap_lbl: Label = recn.get("ui_state_lbl")
		var plate20: PanelContainer = recn.get("ui_plate")
		if cap_lbl != null and cap_lbl.text == w20._npc_state_caption(st20) and plate20 != null and plate20.visible and plate20.size.y >= 32.0 and plate20.size.y <= 46.0:
			cap_match20 += 1
		var halo20: MeshInstance3D = recn.get("marker_halo")
		if halo20 != null:
			if halo20.visible:
				halo_vis20 += 1
			else:
				halo_hid20 += 1
	_check(cap_total20 == 5 and cap_match20 == 5, "R20 all 5 nameplates carry the 2-line state caption (matched %d/%d)" % [cap_match20, cap_total20])
	_check(halo_vis20 == 3 and halo_hid20 == 2, "R20 halo rings visible on 3 available NPCs / hidden on 2 locked (%d vis, %d hid)" % [halo_vis20, halo_hid20])
	# real mouse hover: available NPC (stage 0, 艾达)
	var h_npc: Dictionary = game._crpg_npc_for_stage(0)
	var h_id: String = str(h_npc.get("id", ""))
	var h_rec: Dictionary = w20.npc_nodes.get(h_id, {})
	var h_sp := Vector2(700, 420)
	if not h_rec.is_empty():
		var cam20: Camera3D = s3d20.get_camera()
		h_sp = cam20.unproject_position((h_rec.root as Node3D).position + Vector3(0.0, 1.35, 0.0))
	await _move_mouse(h_sp)
	await _frames(6)
	_check(game.crpg_hover_kind == "npc" and game.crpg_hover_id == h_id and game.crpg_tooltip != null and game.crpg_tooltip.visible, "R20 real mouse hover over 艾达 shows tooltip (kind=%s id=%s)" % [game.crpg_hover_kind, game.crpg_hover_id])
	_check(game.crpg_tooltip is KQPaperPanel and game.crpg_tooltip_title.text.contains("艾达") and game.crpg_tooltip_state.text == "可交谈" and game.crpg_tooltip_sub.text.contains("尚未结识") and game.crpg_tooltip_lbl.text.begins_with("左键交谈"), "R20 tooltip v4 old-paper card: %s / %s / %s" % [game.crpg_tooltip_title.text, game.crpg_tooltip_state.text, game.crpg_tooltip_sub.text])
	var tr20: Rect2 = game.crpg_tooltip.get_global_rect()
	_check(tr20.size.x >= 316.0 and tr20.size.x <= 760.0 and tr20.size.y >= 64.0 and tr20.size.y <= 130.0 and tr20.position.x >= 7.0 and tr20.position.y >= 68.0 and tr20.end.x <= 1433.0 and tr20.end.y <= 853.0, "R20 tooltip v4 card %.0fx%.0f clamped in 1440x860 (rect=%s)" % [tr20.size.x, tr20.size.y, str(tr20)])
	# real mouse hover: locked NPC (stage 3 → Karma ≥ 120)
	var l_npc: Dictionary = game._crpg_npc_for_stage(3)
	var l_id: String = str(l_npc.get("id", ""))
	var l_rec: Dictionary = w20.npc_nodes.get(l_id, {})
	var l_sp := Vector2(500, 430)
	if not l_rec.is_empty():
		l_sp = s3d20.get_camera().unproject_position((l_rec.root as Node3D).position + Vector3(0.0, 1.35, 0.0))
	await _move_mouse(l_sp)
	await _frames(6)
	_check(game.crpg_hover_id == l_id and game.crpg_tooltip.visible and game.crpg_tooltip_state.text == "未解锁" and game.crpg_tooltip_sub.text.contains("Karma ≥ 120"), "R20 real hover locked NPC: state 未解锁 + Karma ≥ 120 (kind=%s sub=%s)" % [game.crpg_hover_kind, game.crpg_tooltip_sub.text])
	# move away → hover cleared / tooltip hidden
	await _move_mouse(Vector2(1365, 755))
	await _frames(6)
	_check(not game.crpg_tooltip.visible and game.crpg_hover_id == "", "R20 moving cursor off NPC hides tooltip v4")
	# audio: rain ambience actually playing in real window
	_check(game.ambient_town and game.ambient_player != null and game.ambient_player.playing and game.ambient_stream is AudioStreamWAV and absf(game.ambient_stream.get_length() - 8.0) < 0.1, "R20 town rain ambience actually playing in adventure (8.0s loop, ambient_town=%s)" % str(game.ambient_town))
	_check(game.sfx_players.size() == 4 and game.sfx_players.has("click") and game.sfx_players.has("notify"), "R20 4 sfx players ready (click/notify/success/error)")
	# real click HUD bottom-bar 写作台 → click sfx counted, studio stops ambience + particles
	var click_cnt20: int = int(game.sfx_counts.get("click", 0))
	var studio_btn20: Button = _find_button(game.crpg_hud_root, "写作台")
	_check(studio_btn20 != null, "R20 HUD bottom bar 写作台 button present")
	if studio_btn20 != null:
		await _click_control(studio_btn20)
		await _frames(10)
		_check(int(game.sfx_counts.get("click", 0)) >= click_cnt20 + 1, "R20 real click on HUD bar plays click sfx (count %d→%d)" % [click_cnt20, int(game.sfx_counts.get("click", 0))])
		_check(game.current_screen == "studio" and not game.ambient_town and not game.ambient_player.playing and not s3d20.particles_town_rain.emitting, "R20 studio stops town rain ambience + rain emission (screen=%s)" % game.current_screen)
		game.show_screen("adventure", {"fresh": true})
		game._crpg_sync_world_state()
		await _frames(10)
		await create_timer(0.3).timeout
		await _frames(4)
		_check(game.ambient_town and game.ambient_player.playing and game.scene3d.particles_town_rain.emitting, "R20 returning to adventure restarts rain ambience + particles")
	# real click header 画质 → 低 → low stops rain/mist; then 高 restores; close 完成
	var qb20: Button = _find_header_button("画质")
	_check(qb20 != null, "R20 header 画质 button present")
	if qb20 != null:
		await _click_control(qb20)
		await _frames(8)
		await create_timer(0.25).timeout
		await _frames(4)
		var low_btn20: Button = _find_button(game.overlay_host, "低")
		_check(low_btn20 != null, "R20 settings modal has 低 preset button")
		if low_btn20 != null:
			await _click_control(low_btn20)
			await _frames(8)
			await create_timer(0.1).timeout
			await _frames(4)
			_check(not game.scene3d.particles_town_rain.emitting and not game.scene3d.particles_town_rain.visible and int(game.scene3d.town_atmosphere_info().get("mist_visible", 1)) == 0, "R20 real click 低 preset turns rain + mist particles off")
			_check(float(game.scene3d.town_atmosphere_info().get("fog_base", 0.0)) >= 0.006 and game.scene3d._town_puddles.size() == 10, "R20 low preset keeps fog / puddles / reflections")
		var high_btn20: Button = _find_button(game.overlay_host, "高")
		if high_btn20 != null:
			await _click_control(high_btn20)
			await _frames(8)
			await create_timer(0.1).timeout
			await _frames(4)
		var done20: Button = _find_button(game.overlay_host, "完成")
		if done20 != null:
			await _click_control(done20)
			await _frames(6)
		_check(not game.settings_open and game.overlay_host.get_child_count() == 0, "R20 settings modal closed via 完成")
		# After closing, re-apply high particles (fresh save had quality=high; ensure rain emitting again)
		await _frames(8)
		await create_timer(0.2).timeout
		await _frames(4)
		_check(game.scene3d.particles_town_rain.emitting and int(game.scene3d.town_atmosphere_info().get("mist_visible", 0)) == 6, "R20 after 高 + close: rain + mist emitting again")
	# restore
	game.save = _make_save_r18_e2e(rules18, 8)
	game.save_path = prev_path20
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _frames(8)
	if FileAccess.file_exists(tmp20_abs):
		DirAccess.remove_absolute(tmp20_abs)
	_check(not FileAccess.file_exists(tmp20_abs) and game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0, "R20 state restored (adventure, no overlay, temp save removed)")

	print("[e2e] DONE failures=%d passes=%d" % [fails, passes])
	quit(1 if fails > 0 else 0)

func _make_save_r18_e2e(rules: Dictionary, earned_n: int) -> Dictionary:
	var ds = game.get_node("/root/DataStore")
	var s: Dictionary = game._default_save()
	var camp: Array = ds.campaign()
	s["karma"] = 420
	s["coins"] = 120
	s["xp"] = 90
	s["streak"] = 2
	s["best_streak"] = 2
	s["last_day"] = "2026-12-25"
	s["stats"] = {"submissions": 12, "total_words": 1320, "warnings": 0, "sum_score": 1040}
	if earned_n > 0:
		s["badges"] = ["first_reply", "historian", "diplomat", "judge", "explainer", "karma100", "wordsmith", "polymath"]
		var cards: Dictionary = {}
		for i in range(15):
			cards["w_%02d" % i] = {"phrase": "phrase %d" % i, "zh": "", "why": "", "ex": "", "source": "e2e", "added": "2026-12-25"}
		s["word_cards"] = cards
		var bests: Array = [92, 90, 88, 86, 84]
		var mq: Array = []
		var rp: Array = []
		var qp: Dictionary = {}
		var stages: Dictionary = game._default_save()["stages"].duplicate(true)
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
			rec["mode"] = "e2e"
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
	s["rpg"]["level"] = 4 if earned_n > 0 else 2
	s["rpg"]["xp"] = (RpgSystem.total_xp_to_level(4, rules) + 30) if earned_n > 0 else 100
	s["rpg"]["rewards_claimed_level"] = 4 if earned_n > 0 else 2
	return s

# ------------------------------------------------------------ input helpers
func _canvas_to_window(c: Vector2) -> Vector2:
	return root.get_final_transform() * c

func _push_motion(canvas_pos: Vector2) -> void:
	var wp: Vector2 = _canvas_to_window(canvas_pos)
	var mm := InputEventMouseMotion.new()
	mm.position = wp
	mm.global_position = wp
	mm.relative = Vector2(3, 3)
	root.push_input(mm)

func _move_mouse(canvas_pos: Vector2) -> void:
	# Keep the real OS cursor on the synthetic event position: Viewport.gui_get_hovered_control()
	# (used by CrpgWorld hover blocking) follows the OS cursor, so a cursor parked over the header
	# by an earlier tool run must not mask world hover.
	Input.warp_mouse(_canvas_to_window(canvas_pos))
	await _frames(1)
	_push_motion(canvas_pos)
	await _frames(1)

func _click_canvas(canvas_pos: Vector2) -> void:
	var wp: Vector2 = _canvas_to_window(canvas_pos)
	Input.warp_mouse(wp)
	await _frames(1)
	_push_motion(canvas_pos)
	await _frames(1)
	var mb := InputEventMouseButton.new()
	mb.position = wp
	mb.global_position = wp
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(mb)
	await _frames(1)
	var mu := InputEventMouseButton.new()
	mu.position = wp
	mu.global_position = wp
	mu.button_index = MOUSE_BUTTON_LEFT
	mu.pressed = false
	root.push_input(mu)
	await _frames(1)

func _click_control(ctrl: Control) -> void:
	if ctrl == null:
		_fail("click target is null")
		return
	var r: Rect2 = ctrl.get_global_rect()
	await _click_canvas(r.get_center())

# ------------------------------------------------------------ find helpers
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

func _find_header_button(prefix: String) -> Button:
	return _find_button(game.header, prefix)

func _find_label(node: Node, text: String) -> Label:
	if node is Label and node.is_visible_in_tree() and node.text == text:
		return node
	for c in node.get_children():
		var r: Label = _find_label(c, text)
		if r != null:
			return r
	return null

func _find_label_prefix(node: Node, prefix: String) -> Label:
	if node is Label and node.is_visible_in_tree() and node.text.begins_with(prefix):
		return node
	for c in node.get_children():
		var r: Label = _find_label_prefix(c, prefix)
		if r != null:
			return r
	return null

func _find_ancestor_panel(node: Node) -> Control:
	var cur: Node = node
	for i in range(8):
		cur = cur.get_parent()
		if cur == null:
			return null
		if cur is PanelContainer:
			return cur
	return null

func _frames(n: int) -> void:
	for i in range(n):
		await process_frame

func _check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("[e2e] PASS " + label)
	else:
		_fail(label)

func _fail(label: String) -> void:
	fails += 1
	print("[e2e] FAIL " + label)