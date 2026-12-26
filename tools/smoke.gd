extends SceneTree
## Dev smoke test (v3.1 CRPG): logic-level flow with real button signals.
## Usage: godot --headless --path D:/KarmaQuill-godot --script res://tools/smoke.gd

var game: Node
var failures: int = 0
var passes: int = 0

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/Main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	for i in range(8):
		await process_frame
	game = main.get_node("UI/Game")
	# Deterministic run: clean save
	game.save = game._default_save()
	if game.has_method("refresh_header"):
		game.refresh_header()
	game.show_screen("launch")
	await _step()
	_check(game.current_screen == "launch", "launch screen on start")

	# ---- launch -> tutorial -> adventure
	var start_b: Button = _find_button(game, "进入五门广场")
	_check(start_b != null, "launch has 进入五门广场 button")
	if start_b != null:
		start_b.pressed.emit()
		await _step()
		_check(game.current_screen == "launch" and game.overlay_host.get_child_count() > 0, "launch CTA opens tutorial modal")
		var cta: Button = _find_button(game.overlay_host, "进入五门广场")
		_check(cta != null, "tutorial has CRPG primary CTA")
		if cta != null:
			cta.pressed.emit()
			await _step()
			_check(game.current_screen == "adventure", "tutorial CTA enters adventure (got %s)" % game.current_screen)
			_check(bool(game.save.get("tutorial_seen", false)), "tutorial_seen saved")
			_check(game.overlay_host.get_child_count() == 0, "tutorial overlay closed")

	# ---- CRPG HUD structure
	_check(game.crpg_world != null and bool(game.crpg_world.active), "CrpgWorld active in adventure")
	_check(game.crpg_dialog != null and not game.crpg_dialog.visible, "dialogue panel exists & hidden")
	_check(game.crpg_minimap != null, "minimap exists")
	_check(game.crpg_tracker_box != null and game.crpg_tracker_box.get_child_count() == 5, "quest tracker has 5 rows")
	_check(_find_button(game, "写作台") != null, "action bar 写作台 button")
	_check(_find_button(game, "画质") != null, "action bar 画质 button")
	_check(game._crpg_stage_state(0) == "available", "stage 0 starts available (got %s)" % game._crpg_stage_state(0))
	_check(game._crpg_stage_state(3) == "locked", "stage 3 starts locked")

	# ---- click-to-move (logic)
	var w = game.crpg_world
	w.walk_to(Vector2(2.0, 2.0))
	_check(w.has_target, "walk_to sets target")
	await create_timer(1.15).timeout
	var ppos: Vector2 = w.get_player_xz()
	_check(ppos.distance_to(Vector2(2.0, 2.0)) < 0.2, "player walked to target (at %s)" % str(ppos))
	_check(not w.has_target, "target cleared on arrival")

	# ---- NPC dialogue + first-meet reward
	var k0: int = int(game.save.karma)
	var c0: int = int(game.save.coins)
	var x0: int = int(game.save.xp)
	game._on_crpg_npc_interact("npc_historian")
	await _step()
	_check(bool(game.crpg_dialog_open), "clicking NPC opens dialogue")
	_check(game.crpg_dialog.visible, "dialogue panel visible")
	_check(game.save.crpg.met.has("npc_historian"), "first meet recorded")
	_check(int(game.save.karma) == k0 + 1 and int(game.save.coins) == c0 + 2 and int(game.save.xp) == x0 + 5, "first-meet reward +1/+2/+5 (got %d/%d/%d)" % [int(game.save.karma) - k0, int(game.save.coins) - c0, int(game.save.xp) - x0])
	_check(game.crpg_reward_banner.visible, "reward banner shown")
	# ---- R09: v4 dialogue HUD (PortraitFrame + live portrait + six inner voices)
	var ds = game.get_node("/root/DataStore")
	var vd: Dictionary = ds.rpg_voices()
	_check(vd.size() == 6, "rpg_content voices == 6 (got %d)" % vd.size())
	var min_lines: int = 99
	for vid in vd.keys():
		min_lines = mini(min_lines, (vd[vid].get("lines", []) as Array).size())
	_check(min_lines >= 6, "each inner voice has >= 6 lines (min %d)" % min_lines)
	_check(game.crpg_portrait_frame != null and is_instance_valid(game.crpg_portrait_frame), "v4 dialogue portrait frame present")
	_check(game.crpg_portrait_rig != null and is_instance_valid(game.crpg_portrait_rig) and bool(game.crpg_portrait_rig.get_debug_info().get("load_ok", false)), "live portrait rig loaded inside portrait frame")
	_check(game.crpg_portrait_frame.get_status_text() == "可接委托", "portrait frame status pill 可接委托 (got %s)" % game.crpg_portrait_frame.get_status_text())
	_check(game.crpg_voice_column != null and game.crpg_voice_column.get_voice_count() == 6, "inner voice column shows 6 voices")
	_check(game.crpg_voice_column.get_active_ids() == ["evidence", "logic"], "historian available highlights 考据+逻辑 (got %s)" % str(game.crpg_voice_column.get_active_ids()))
	_check(not game.crpg_world.nameplates_enabled, "world nameplates hidden during dialogue")
	var take_b: Button = _find_button(game.crpg_dialog, "接取委托")
	_check(take_b != null, "available NPC offers 接取委托")
	if take_b != null:
		take_b.pressed.emit()
		await _step()
		_check(game.current_screen == "studio" and game.active_stage_idx == 0, "接取委托 enters stage 0 studio")
		_check(not bool(game.crpg_dialog_open), "dialogue closed on entering studio")

	# ---- writing + submit + result
	game._demo_fill_text()
	await _step()
	var submit_b: Button = _find_button(game, "Submit 提交评分")
	_check(submit_b != null, "Submit button present")
	if submit_b != null:
		submit_b.pressed.emit()
		await _step()
		await create_timer(0.25).timeout
		_check(game.overlay_host.get_child_count() > 0, "result modal opened")
		var rec: Dictionary = game.save.stages.get("0", {})
		_check(int(rec.get("attempts", 0)) == 1, "stage 0 attempts == 1")
		_check(int(rec.get("best", 0)) >= 80, "stage 0 best >= 80 (got %d)" % int(rec.get("best", 0)))
		_check(bool(rec.get("mastered", false)), "stage 0 mastered")
		_check(game.save.get("word_cards", {}).size() >= 1, "word cards collected")
		_check(game.save.get("badges", []).has("first_reply"), "first_reply badge earned")
		_check(game._crpg_stage_state(0) == "ready", "stage 0 becomes ready after mastery (got %s)" % game._crpg_stage_state(0))
		var claim_b: Button = _find_button(game.overlay_host, "回五门广场找导师领赏")
		_check(claim_b != null, "result modal offers 回五门广场找导师领赏")
		if claim_b != null:
			claim_b.pressed.emit()
			await _step()
			_check(game.current_screen == "adventure", "claim CTA returns to adventure")
			_check(bool(game.crpg_dialog_open) and game.crpg_dialog_npc == "npc_historian", "claim CTA opens historian dialogue")
			_check(game._crpg_stage_state(0) == "ready", "stage 0 ready at NPC")
		_check(game.crpg_portrait_frame.get_status_text() == "可领奖励", "portrait frame status pill 可领奖励 (got %s)" % game.crpg_portrait_frame.get_status_text())
		_check(game.crpg_voice_column.get_displayed_line("evidence") == "出处齐了，这封回信经得起翻检。", "ready state swaps inner-voice lines (got %s)" % game.crpg_voice_column.get_displayed_line("evidence"))

	# ---- claim quest reward
	var k1: int = int(game.save.karma)
	var c1: int = int(game.save.coins)
	var x1: int = int(game.save.xp)
	var claim_q: Button = _find_button(game.crpg_dialog, "领取通关奖励")
	_check(claim_q != null, "ready NPC offers 领取通关奖励")
	if claim_q != null:
		claim_q.pressed.emit()
		await _step()
		_check(bool(game.save.crpg.claimed.get("0", false)), "stage 0 claim saved")
		_check(int(game.save.karma) == k1 + 15 and int(game.save.coins) == c1 + 8 and int(game.save.xp) == x1 + 25, "quest reward +15/+8/+25 (got %d/%d/%d)" % [int(game.save.karma) - k1, int(game.save.coins) - c1, int(game.save.xp) - x1])
		_check(game._crpg_stage_state(0) == "claimed", "stage 0 state claimed")
		_check(_find_button(game.crpg_dialog, "再写一版 · 打开写作台") != null, "claimed NPC offers replay")
		var leave_b: Button = _find_button(game.crpg_dialog, "离开")
		if leave_b != null:
			leave_b.pressed.emit()
			await _step()
			_check(not bool(game.crpg_dialog_open), "离开 closes dialogue")
			_check(game.crpg_world.nameplates_enabled, "world nameplates restored after dialogue closes")

	# ---- pickup & idempotency
	var k2: int = int(game.save.karma)
	var c2: int = int(game.save.coins)
	var x2: int = int(game.save.xp)
	game._on_crpg_pickup("page_1")
	await _step()
	_check(bool(game.save.crpg.pages.get("page_1", false)), "page_1 collected in save")
	_check(int(game.save.karma) == k2 + 2 and int(game.save.coins) == c2 + 3 and int(game.save.xp) == x2 + 4, "page reward +2/+3/+4")
	game._on_crpg_pickup("page_1")
	await _step()
	_check(int(game.save.karma) == k2 + 2 and int(game.save.coins) == c2 + 3 and int(game.save.xp) == x2 +4, "duplicate pickup gives no reward")
	var pk_taken: bool = false
	for pk in w.pickups:
		if str(pk["id"]) == "page_1" and bool(pk["taken"]):
			pk_taken = true
	_check(pk_taken, "page_1 marked taken in 3D world")

	# ---- locked NPC dialogue (stage 3 locked at start karma unless unlocked now)
	game._on_crpg_npc_interact("npc_teacher")
	await _step()
	if game._crpg_stage_state(3) == "locked":
		_check(_find_button(game.crpg_dialog, "先去写作台练手") != null, "locked NPC offers practice detour")
		_check(game.crpg_voice_column.get_active_ids() == ["empathy", "composure"], "locked teacher highlights 共情+淡定 (got %s)" % str(game.crpg_voice_column.get_active_ids()))
		_check(game.crpg_portrait_frame.get_status_text() == "未解锁", "portrait frame status pill 未解锁")
	game._crpg_close_dialogue()
	await _step()

	# ---- settings modal & quality presets
	game.show_settings_modal()
	await _step()
	_check(game.overlay_host.get_child_count() > 0, "settings modal opened")
	var ultra_b: Button = _find_button(game.overlay_host, "极致")
	_check(ultra_b != null, "settings has 极致 preset")
	if ultra_b != null:
		ultra_b.pressed.emit()
		await _step()
		_check(str(game.save.settings.quality) == "ultra", "quality preset saved ultra")
		_check(str(game.scene3d._quality.get("quality", "")) == "ultra", "Scene3D applied ultra")
		var ssao_b: Button = _find_button(game.overlay_host, "环境遮蔽")
		_check(ssao_b != null, "settings has SSAO toggle")
		if ssao_b != null:
			ssao_b.pressed.emit()
			await _step()
			_check(not bool(game.save.settings.ssao), "ssao toggled off in save")
			_check(not bool(game.scene3d._q_ssao), "ssao applied off in Scene3D")
		var done_b: Button = _find_button(game.overlay_host, "完成")
		if done_b != null:
			done_b.pressed.emit()
			await _step()
			_check(game.overlay_host.get_child_count() == 0, "settings 完成 closes modal")
	# restore defaults
	game.save.settings = game._default_save()["settings"]
	game._apply_settings(true)
	await _step()

	# ---- header nav clicks (previously blocked by full-rect MarginContainers)
	await _nav("档案室", "archive")
	_check(game.archive_tab == "posts", "archive default tab posts")
	await _press_prefix("单词卡片", "cards tab")
	_check(game.archive_tab == "cards", "archive cards tab active")
	await _press_prefix("徽章", "badges tab")
	_check(game.archive_tab == "badges", "archive badges tab active")
	await _press_prefix("笔记本", "notebook tab")
	_check(game.archive_tab == "notebook", "archive notebook tab active")
	await _press_prefix("原帖", "posts tab")
	var open_post: Button = _find_button(game, "打开原帖与评论")
	_check(open_post != null, "post card open button")
	if open_post != null:
		open_post.pressed.emit()
		await _step()
		_check(game.overlay_host.get_child_count() > 0, "post modal opened from card")
		await _close_modal()
	var persona_b: Button = _find_button(game, "虚拟人设")
	_check(persona_b != null, "persona button")
	if persona_b != null:
		persona_b.pressed.emit()
		await _step()
		_check(game.overlay_host.get_child_count() > 0, "persona modal opened")
		await _close_modal()
	await _nav("原帖库", "real")
	_check(game.real_list_box != null and game.real_list_box.get_child_count() > 0, "real list populated")
	var read_b: Button = _find_button(game, "阅读全文")
	_check(read_b != null, "real card read button")
	if read_b != null:
		read_b.pressed.emit()
		await _step()
		_check(game.overlay_host.get_child_count() > 0, "real modal opened")
		await _close_modal()
	# tutorial from tool button "?"
	var help_b: Button = _find_button(game, "?")
	_check(help_b != null, "header ? help button")
	if help_b != null:
		help_b.pressed.emit()
		await _step()
		_check(game.overlay_host.get_child_count() > 0, "? opens CRPG tutorial")
		await _close_modal()
	await _nav("闯关", "campaign")
	_check(_find_button(game, "开始本关") != null, "campaign has unlocked 开始本关")
	await _nav("启动台", "home")
	_check(game.screen_host.get_child_count() > 0, "home rendered")
	# home feature card triggers smart adventure
	var go_home: Button = _find_button(game, "进入五门广场")
	if go_home != null:
		go_home.pressed.emit()
		await _step()
		_check(game.current_screen == "adventure", "home CTA enters adventure")
	await _nav("冒险", "adventure")
	_check(game.current_screen == "adventure", "header 冒险 nav returns to adventure")

	game.write_save()
	print("[smoke] DONE failures=%d passes=%d karma=%d badges=%s cards=%d" % [failures, passes, int(game.save.get("karma", 0)), str(game.save.get("badges", [])), game.save.get("word_cards", {}).size()])
	quit(1 if failures > 0 else 0)

func _step() -> void:
	for i in range(3):
		await process_frame
	await create_timer(0.08).timeout

func _nav(label: String, screen: String) -> void:
	var b: Button = _find_button(game, label)
	if b == null:
		_fail("nav button missing: " + label)
		return
	b.pressed.emit()
	await _step()
	if screen != "":
		_check(game.current_screen == screen, "nav %s -> %s (got %s)" % [label, screen, game.current_screen])
	else:
		_check(game.overlay_host.get_child_count() > 0, "nav %s opened overlay" % label)

func _press_prefix(prefix: String, what: String) -> void:
	# Archive tab buttons live in screen_host (avoid matching the header nav "原帖库").
	var b: Button = _find_button(game.screen_host, prefix)
	if b == null:
		_fail("button missing for " + what)
		return
	b.pressed.emit()
	await _step()

func _close_modal() -> void:
	var b: Button = _find_button(game.overlay_host, "关闭")
	if b != null:
		b.pressed.emit()
	else:
		game._modal_close()
	await _step()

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

func _check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("[smoke] PASS " + label)
	else:
		_fail(label)

func _fail(label: String) -> void:
	failures += 1
	print("[smoke] FAIL " + label)