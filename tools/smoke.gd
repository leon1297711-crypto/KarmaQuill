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
	var start_b: Button = _find_button(game, "Enter the Five Gates Plaza")
	_check(start_b != null, "launch has Enter the Five Gates Plaza button")
	if start_b != null:
		start_b.pressed.emit()
		await _step()
		_check(game.current_screen == "launch" and game.overlay_host.get_child_count() > 0, "launch CTA opens tutorial modal")
		var cta: Button = _find_button(game.overlay_host, "Enter the Five Gates Plaza")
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
	_check(_find_button(game, "Writing Studio") != null, "action bar Writing Studio button")
	_check(_find_button(game, "Quality") != null, "action bar Quality button")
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
	_check(game.crpg_portrait_frame.get_status_text() == "Commission open", "portrait frame status pill Commission open (got %s)" % game.crpg_portrait_frame.get_status_text())
	_check(game.crpg_voice_column != null and game.crpg_voice_column.get_voice_count() == 6, "inner voice column shows 6 voices")
	_check(game.crpg_voice_column.get_active_ids() == ["evidence", "logic"], "historian available highlights Evidence+Logic (got %s)" % str(game.crpg_voice_column.get_active_ids()))
	_check(not game.crpg_world.nameplates_enabled, "world nameplates hidden during dialogue")
	var take_b: Button = _find_button(game.crpg_dialog, "Take the commission")
	_check(take_b != null, "available NPC offers Take the commission")
	if take_b != null:
		take_b.pressed.emit()
		await _step()
		_check(game.current_screen == "studio" and game.active_stage_idx == 0, "Take the commission enters stage 0 studio")
		_check(not bool(game.crpg_dialog_open), "dialogue closed on entering studio")

	# ---- writing + submit + result
	game._demo_fill_text()
	await _step()
	var submit_b: Button = _find_button(game, "Submit for a score")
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
		var claim_b: Button = _find_button(game.overlay_host, "Return to the Five Gates Plaza to claim your reward")
		_check(claim_b != null, "result modal offers Return to the Five Gates Plaza to claim your reward")
		if claim_b != null:
			claim_b.pressed.emit()
			await _step()
			_check(game.current_screen == "adventure", "claim CTA returns to adventure")
			_check(bool(game.crpg_dialog_open) and game.crpg_dialog_npc == "npc_historian", "claim CTA opens historian dialogue")
			_check(game._crpg_stage_state(0) == "ready", "stage 0 ready at NPC")
		_check(game.crpg_portrait_frame.get_status_text() == "Reward ready", "portrait frame status pill Reward ready (got %s)" % game.crpg_portrait_frame.get_status_text())
		_check(game.crpg_voice_column.get_displayed_line("evidence") == "The sources are in place; this letter can stand inspection.", "ready state swaps inner-voice lines (got %s)" % game.crpg_voice_column.get_displayed_line("evidence"))

	# ---- claim quest reward
	var k1: int = int(game.save.karma)
	var c1: int = int(game.save.coins)
	var x1: int = int(game.save.xp)
	var claim_q: Button = _find_button(game.crpg_dialog, "Claim stage reward")
	_check(claim_q != null, "ready NPC offers Claim stage reward")
	if claim_q != null:
		claim_q.pressed.emit()
		await _step()
		_check(bool(game.save.crpg.claimed.get("0", false)), "stage 0 claim saved")
		_check(int(game.save.karma) == k1 + 15 and int(game.save.coins) == c1 + 8 and int(game.save.xp) == x1 + 25, "quest reward +15/+8/+25 (got %d/%d/%d)" % [int(game.save.karma) - k1, int(game.save.coins) - c1, int(game.save.xp) - x1])
		_check(game._crpg_stage_state(0) == "claimed", "stage 0 state claimed")
		_check(_find_button(game.crpg_dialog, "Write another version · open the Writing Studio") != null, "claimed NPC offers replay")
		var leave_b: Button = _find_button(game.crpg_dialog, "Leave")
		if leave_b != null:
			leave_b.pressed.emit()
			await _step()
			_check(not bool(game.crpg_dialog_open), "Leave closes dialogue")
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
		_check(_find_button(game.crpg_dialog, "Practice in the Writing Studio first") != null, "locked NPC offers practice detour")
		_check(game.crpg_voice_column.get_active_ids() == ["empathy", "composure"], "locked teacher highlights Empathy+Composure (got %s)" % str(game.crpg_voice_column.get_active_ids()))
		_check(game.crpg_portrait_frame.get_status_text() == "Locked", "portrait frame status pill Locked")
	game._crpg_close_dialogue()
	await _step()

	# ---- settings modal & quality presets
	game.show_settings_modal()
	await _step()
	_check(game.overlay_host.get_child_count() > 0, "settings modal opened")
	var ultra_b: Button = _find_button(game.overlay_host, "Epic")
	_check(ultra_b != null, "settings has Epic preset")
	if ultra_b != null:
		ultra_b.pressed.emit()
		await _step()
		_check(str(game.save.settings.quality) == "ultra", "quality preset saved ultra")
		_check(str(game.scene3d._quality.get("quality", "")) == "ultra", "Scene3D applied ultra")
		var ssao_b: Button = _find_button(game.overlay_host, "SSAO")
		_check(ssao_b != null, "settings has SSAO toggle")
		if ssao_b != null:
			ssao_b.pressed.emit()
			await _step()
			_check(not bool(game.save.settings.ssao), "ssao toggled off in save")
			_check(not bool(game.scene3d._q_ssao), "ssao applied off in Scene3D")
		var done_b: Button = _find_button(game.overlay_host, "Done")
		if done_b != null:
			done_b.pressed.emit()
			await _step()
			_check(game.overlay_host.get_child_count() == 0, "settings Done closes modal")
	# restore defaults
	game.save.settings = game._default_save()["settings"]
	game._apply_settings(true)
	await _step()

	# ---- header nav clicks (previously blocked by full-rect MarginContainers)
	await _nav("Archive", "archive")
	_check(game.archive_tab == "posts", "archive default tab posts")
	await _press_prefix("Word cards", "cards tab")
	_check(game.archive_tab == "cards", "archive cards tab active")
	await _press_prefix("Badges", "badges tab")
	_check(game.archive_tab == "badges", "archive badges tab active")
	await _press_prefix("Notebook", "notebook tab")
	_check(game.archive_tab == "notebook", "archive notebook tab active")
	await _press_prefix("Threads", "posts tab")
	var open_post: Button = _find_button(game, "Open thread & comments")
	_check(open_post != null, "post card open button")
	if open_post != null:
		# R14: reading a post unlocks that gate's thread clue (+8 XP); isolate this legacy UI check
		# from the R11–R13 state machine below, R14's own tests cover the unlock explicitly.
		var save_before_post_modal: Dictionary = game.save.duplicate(true)
		open_post.pressed.emit()
		await _step()
		_check(game.overlay_host.get_child_count() > 0, "post modal opened from card")
		await _close_modal()
		game.save = save_before_post_modal
		game.refresh_header()
	var persona_b: Button = _find_button(game, "Persona")
	_check(persona_b != null, "persona button")
	if persona_b != null:
		persona_b.pressed.emit()
		await _step()
		_check(game.overlay_host.get_child_count() > 0, "persona modal opened")
		await _close_modal()
	await _nav("Real Threads", "real")
	_check(game.real_list_box != null and game.real_list_box.get_child_count() > 0, "real list populated")
	var read_b: Button = _find_button(game, "Read full text")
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
	await _nav("Campaign", "campaign")
	_check(_find_button(game, "Start stage") != null, "campaign has unlocked Start stage")
	await _nav("Home", "home")
	_check(game.screen_host.get_child_count() > 0, "home rendered")
	# home feature card triggers smart adventure
	var go_home: Button = _find_button(game, "Enter the Five Gates Plaza")
	if go_home != null:
		go_home.pressed.emit()
		await _step()
		_check(game.current_screen == "adventure", "home CTA enters adventure")
	await _nav("Adventure", "adventure")
	_check(game.current_screen == "adventure", "header Adventure nav returns to adventure")

	# ---- R10: RPG rules & data layer unit tests (pure, no UI impact)
	_run_r10_tests(game, ds)

	# ---- R11: clue hotspots + 2d6 check modal (real game.save, fixed dice / seeded rng)
	await _run_r11_tests(game, ds)

	# ---- R12: character panel + legacy-save on-disk migration regression
	await _run_r12_tests(game, ds)

	# ---- R13: studio inner-voice commentary (live 2-4 remarks from checks + clues)
	await _run_r13_tests(game, ds)

	# ---- R14: read-post thread clue unlock + archive notebook clue notes
	await _run_r14_tests(game, ds)

	# ---- R15: thought cabinet UI (8 thoughts / 3 slots by level / equip-unequip) + applied thought effects
	await _run_r15_tests(game, ds)

	# ---- R16: casebook (5 gates x 4 questions) + 5 reputation bars + full XP/level reward pipeline
	await _run_r16_tests(game, ds)

	# ---- R17: stationery 4 slots + kiosk shop (coins buy/equip) + effect calculations
	await _run_r17_tests(game, ds)

	# ---- R18: v4 badge wall + per-question mastery XP + badge/claim XP rules + pacing targets
	await _run_r18_tests(game, ds)

	# ---- R19: motion/transitions + painterly filter controls + settings sliders linked to quality tier
	await _run_r19_tests(game, ds)

	# ---- R20: town atmosphere (rain/mist/flicker/wet) + NPC marker v4 + hover tooltip v4 + audio
	await _run_r20_tests(game, ds)

	game.write_save()
	print("[smoke] DONE failures=%d passes=%d karma=%d badges=%s cards=%d" % [failures, passes, int(game.save.get("karma", 0)), str(game.save.get("badges", [])), game.save.get("word_cards", {}).size()])
	quit(1 if failures > 0 else 0)

func _run_r10_tests(game: Node, ds: Node) -> void:
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	print("[smoke] ---- R10 RPG rules & data layer ----")
	# ---- data files loaded / structural counts
	_check(rules.get("attributes", {}).size() == 4, "r10 rpg_rules attributes == 4 (got %d)" % rules.get("attributes", {}).size())
	_check(rules.get("skills", {}).size() == 6, "r10 rpg_rules skills == 6 (got %d)" % rules.get("skills", {}).size())
	var diff_count: int = rules.get("difficulties", {}).size()
	_check(diff_count == 5 and int(rules.get("difficulties", {}).get("medium", 0)) == 8, "r10 difficulties == 5 with medium 8 (got %d)" % diff_count)
	_check(rules.get("slots", {}).get("thought", {}).get("unlock_by_level", {}).has("4"), "r10 rules define thought slot unlock at Lv4")
	_check(rules.get("level_rewards", {}).get("levels", {}).size() == 19, "r10 level_rewards.levels covers Lv2..Lv20 (got %d)" % rules.get("level_rewards", {}).get("levels", {}).size())
	_check(ds.rpg_clues().size() == 15, "r10 rpg_content clues == 15 (got %d)" % ds.rpg_clues().size())
	var grid_ok: bool = true
	for st_id in RpgSystem.STAGE_ORDER:
		var cs: Array = ds.rpg_clues_for_stage(st_id)
		if cs.size() != 3:
			grid_ok = false
			continue
		var kinds: Array = []
		for c in cs:
			kinds.append(str(c.get("kind", "")))
		kinds.sort()
		if kinds != ["npc", "spot", "thread"]:
			grid_ok = false
	_check(grid_ok, "r10 each of 5 stages has exactly npc + spot + thread clues")
	_check(ds.rpg_thoughts().size() == 8, "r10 rpg_content thoughts == 8 (got %d)" % ds.rpg_thoughts().size())
	_check(ds.rpg_shop_items().size() == 12, "r10 rpg_content shop_items == 12 (got %d)" % ds.rpg_shop_items().size())
	var slots_ok: bool = true
	for sl in ["nib", "ink", "paper", "lamp"]:
		if ds.rpg_shop_items_for_slot(sl).size() != 3:
			slots_ok = false
	_check(slots_ok, "r10 shop_items: 3 items per stationery slot (nib/ink/paper/lamp)")
	_check(ds.rpg_reputation().size() == 5, "r10 reputation labels == 5 (got %d)" % ds.rpg_reputation().size())
	_check(str(ds.rpg_commentary_for("dates").get("voice", "")) == "evidence" and str(ds.rpg_commentary_for("no_such_issue").get("voice", "")) == "evidence", "r10 commentary pool resolves issues + default fallback")
	var clue0: Dictionary = ds.rpg_clue("clue_askhistorians_npc")
	_check(clue0.get("check", {}).get("skill", "") == "evidence" and clue0.get("check", {}).get("difficulty", "") == "medium" and clue0.get("check", {}).get("type", "") == "white", "r10 historian npc clue uses evidence/medium/white check")
	var red_clue: Dictionary = ds.rpg_clue("clue_historymemes_npc")
	_check(red_clue.get("check", {}).get("type", "") == "red" and int(rules.get("difficulties", {}).get(red_clue.get("check", {}).get("difficulty", ""), 0)) == 10, "r10 historymemes npc clue is a red hard(10) check")
	# ---- default rpg block
	var rpg0: Dictionary = RpgSystem.default_rpg(rules)
	_check(int(rpg0.get("xp", -1)) == 0 and int(rpg0.get("level", 0)) == 1 and int(rpg0.get("skill_points", -1)) == 0 and int(rpg0.get("attr_points", -1)) == 0, "r10 default_rpg starts xp0/lv1/0sp/0ap")
	_check(rpg0.get("attributes", {}).size() == 4 and rpg0.get("skills", {}).size() == 6, "r10 default_rpg has 4 attributes + 6 skills")
	_check(int(rpg0.get("skills", {}).get("evidence", 0)) == 2 and int(rpg0.get("attributes", {}).get("intellect", 0)) == 1 and rpg0.get("stationery_equipped", {}).size() == 4, "r10 skills base 2, attributes base 1, 4 stationery slots")
	# ---- XP curve / level rewards
	_check(RpgSystem.xp_to_next(1, rules) == 80 and RpgSystem.xp_to_next(2, rules) == 120 and RpgSystem.xp_to_next(5, rules) == 240, "r10 xp_to_next = 80 + (lv-1)*40")
	_check(RpgSystem.total_xp_to_level(2, rules) == 80 and RpgSystem.total_xp_to_level(3, rules) == 200 and RpgSystem.total_xp_to_level(4, rules) == 360, "r10 cumulative xp to Lv2/3/4 = 80/200/360")
	_check(RpgSystem.level_for_xp(79, rules) == 1 and RpgSystem.level_for_xp(80, rules) == 2 and RpgSystem.level_for_xp(199, rules) == 2 and RpgSystem.level_for_xp(200, rules) == 3, "r10 level_for_xp boundary 79/80/199/200")
	var s1: Dictionary = {"karma": 0, "coins": 0, "inspiration": 0}
	RpgSystem.ensure_rpg(s1, rules, content)
	var add1: Dictionary = RpgSystem.add_xp(s1, 80, rules, content)
	_check(bool(add1.get("leveled", false)) and int(add1.get("new_level", 0)) == 2, "r10 add_xp 80 levels up to Lv2")
	_check(int(s1.rpg.level) == 2 and int(s1.rpg.skill_points) == 1 and int(s1.coins) == 5 and int(s1.inspiration) == 1, "r10 Lv2 reward: +1 sp, +5 coins, +1 inspiration")
	_check((add1.get("rewards", []) as Array).size() == 1 and int(add1.rewards[0].coins) == 5, "r10 Lv2 report contains one reward entry")
	_check((s1.rpg.thoughts_unlocked as Array).has("iron_evidence") and (s1.rpg.thoughts_unlocked as Array).has("night_lamp"), "r10 Lv2 auto-unlocks iron_evidence + night_lamp")
	var add2: Dictionary = RpgSystem.add_xp(s1, 120, rules, content)
	_check(int(add2.get("new_level", 0)) == 3 and int(s1.rpg.skill_points) == 2 and int(s1.coins) == 10 and int(s1.inspiration) == 2, "r10 add_xp 120 -> Lv3 cumulative 2sp/10 coins/2 insp")
	_check((s1.rpg.thoughts_unlocked as Array).has("hold_conclusion"), "r10 Lv3 auto-unlocks hold_conclusion")
	var add3: Dictionary = RpgSystem.add_xp(s1, 160, rules, content)
	_check(int(add3.get("new_level", 0)) == 4 and int(s1.rpg.skill_points) == 3 and int(s1.rpg.attr_points) == 1 and int(s1.coins) == 15 and int(s1.inspiration) == 3, "r10 add_xp 160 -> Lv4 grants attr point + cumulative rewards")
	_check(RpgSystem.thought_slots_unlocked(s1, rules) == 3 and RpgSystem.thought_slots_for_level(1, rules) == 1 and RpgSystem.thought_slots_for_level(2, rules) == 2, "r10 thought slots: Lv1=1, Lv2=2, Lv4=3")
	_check((s1.rpg.milestones as Array).has("Lv2 · 2 thought slot(s)") and (s1.rpg.milestones as Array).has("Lv4 · 3 thought slot(s)") and (s1.rpg.milestones as Array).has("Lv3 · All four stationery slots open"), "r10 milestones recorded for Lv2/Lv3/Lv4")
	var add0: Dictionary = RpgSystem.add_xp(s1, 0, rules, content)
	_check(int(add0.get("levels_gained", -1)) == 0 and int(s1.coins) == 15 and int(s1.rpg.skill_points) == 3, "r10 add_xp 0 never double-grants rewards")
	var prog: Dictionary = RpgSystem.xp_progress(s1, rules)
	_check(int(prog.level) == 4 and int(prog.xp) == 360 and int(prog.need) == 200 and int(prog.to_next) == 200 and float(prog.frac) == 0.0, "r10 xp_progress at Lv4 floor 360/next 200")
	# ---- skill / attribute points / caps / reset
	var sp1: Dictionary = RpgSystem.spend_skill_point(s1, "evidence", rules)
	_check(bool(sp1.get("ok", false)) and int(s1.rpg.skills.evidence) == 3 and int(s1.rpg.skill_points) == 2 and int(s1.rpg.skill_points_spent) == 1, "r10 spend skill point: evidence 2->3, 1 spent")
	_check(not bool(RpgSystem.spend_skill_point(s1, "nope", rules).get("ok", true)), "r10 unknown skill rejected")
	var ap1: Dictionary = RpgSystem.spend_attr_point(s1, "intellect", rules)
	_check(bool(ap1.get("ok", false)) and int(s1.rpg.attributes.intellect) == 2 and int(s1.rpg.attr_points) == 0, "r10 spend attr point: intellect 1->2")
	_check(RpgSystem.skill_cap(s1.rpg, "evidence", rules) == 7 and RpgSystem.skill_cap(s1.rpg, "logic", rules) == 7 and RpgSystem.skill_cap(s1.rpg, "oratory", rules) == 6, "r10 intellect 2 raises evidence+logic cap to 7, oratory stays 6")
	s1.rpg.skill_points = 10
	for i in range(4):
		RpgSystem.spend_skill_point(s1, "evidence", rules)
	_check(int(s1.rpg.skills.evidence) == 7, "r10 evidence climbs to attribute-unlocked cap 7 (got %d)" % int(s1.rpg.skills.evidence))
	var cap_res: Dictionary = RpgSystem.spend_skill_point(s1, "evidence", rules)
	_check(not bool(cap_res.get("ok", true)) and str(cap_res.get("reason", "")) == "cap", "r10 skill 7 cannot be raised further (cap)")
	var s_reset: Dictionary = {"coins": 20, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_reset, rules, content)
	RpgSystem.add_xp(s_reset, 80, rules, content)
	RpgSystem.spend_skill_point(s_reset, "logic", rules)
	_check(int(s_reset.rpg.skills.logic) == 3 and int(s_reset.rpg.skill_points) == 0, "r10 reset fixture: logic 3, 0 points left")
	var rst: Dictionary = RpgSystem.reset_skills(s_reset, rules)
	_check(bool(rst.get("ok", false)) and int(s_reset.rpg.skills.logic) == 2 and int(s_reset.rpg.skill_points) == 1 and int(s_reset.coins) == 5, "r10 reset skills refunds 1 point and costs 20 coins (coins 25->5)")
	_check(not bool(RpgSystem.reset_skills(s_reset, rules).get("ok", true)), "r10 reset skills rejected when coins < 20")
	# ---- modifiers & 2d6 checks
	var s_chk: Dictionary = {"coins": 0, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_chk, rules, content)
	var mods0: Dictionary = RpgSystem.collect_modifiers(s_chk, "evidence", rules, content)
	_check(int(mods0.skill_value) == 2 and int(mods0.attribute_mod) == 0 and int(mods0.bonus) == 0 and int(mods0.total) == 2, "r10 base modifier: skill 2 + attr 0 = 2")
	var ch_med: Dictionary = {"id": "test_white", "skill": "evidence", "difficulty": "medium", "type": "white"}
	var pv: Dictionary = RpgSystem.compute_check_result(s_chk, ch_med, rules, content, [3, 4])
	_check(int(pv.total) == 9 and bool(pv.success) and not bool(pv.crit_success) and int(pv.difficulty) == 8, "r10 preview 3+4+2=9 vs medium 8 -> success")
	_check(s_chk.rpg.checks.size() == 0, "r10 compute_check_result does not mutate save")
	var rc1: Dictionary = RpgSystem.resolve_check(s_chk, ch_med, rules, content, [3, 4])
	_check(bool(rc1.get("ok", false)) and bool(rc1.success) and int(rc1.xp_gained) == 10 and int(s_chk.rpg.xp) == 10 and int(s_chk.inspiration) == 0, "r10 white success grants +10 XP")
	_check(s_chk.rpg.checks.has("test_white") and bool(s_chk.rpg.checks.test_white.success) and int(s_chk.rpg.checks.test_white.attempts) == 1, "r10 check recorded in rpg.checks")
	_check(not RpgSystem.can_attempt_check(s_chk, ch_med) and RpgSystem.check_block_reason(s_chk, ch_med) == "resolved", "r10 resolved check blocks retry")
	var rc_block: Dictionary = RpgSystem.resolve_check(s_chk, ch_med, rules, content, [6, 6])
	_check(bool(rc_block.get("blocked", false)) and int(s_chk.rpg.xp) == 10, "r10 blocked resolve consumes no dice/XP")
	var ch_wf: Dictionary = {"id": "test_white_fail", "skill": "evidence", "difficulty": "medium", "type": "white"}
	var rc_fail: Dictionary = RpgSystem.resolve_check(s_chk, ch_wf, rules, content, [2, 2])
	_check(not bool(rc_fail.success) and int(rc_fail.xp_gained) == 0 and bool(s_chk.rpg.checks.test_white_fail.failed) and RpgSystem.can_attempt_check(s_chk, ch_wf), "r10 white failure 4+2=6<8 gives 0 XP and stays retryable")
	var rc_retry: Dictionary = RpgSystem.resolve_check(s_chk, ch_wf, rules, content, [4, 4])
	_check(bool(rc_retry.success) and int(rc_retry.attempts) == 2 and int(s_chk.rpg.checks.test_white_fail.attempts) == 2 and int(rc_retry.xp_gained) == 10, "r10 white retry succeeds on attempt 2 (+10 XP)")
	var ch_crit: Dictionary = {"id": "test_crit_success", "skill": "evidence", "difficulty": "impossible", "type": "white"}
	var insp_before: int = int(s_chk.inspiration)
	var rc_crit: Dictionary = RpgSystem.resolve_check(s_chk, ch_crit, rules, content, [3, 4])
	_check(not bool(rc_crit.success), "r10 3+4+2=9 vs impossible 14 fails")
	var rc_crit2: Dictionary = RpgSystem.resolve_check(s_chk, {"id": "test_crit_success2", "skill": "evidence", "difficulty": "impossible", "type": "white"}, rules, content, [6, 6])
	_check(bool(rc_crit2.crit_success) and bool(rc_crit2.success) and int(rc_crit2.inspiration_gained) == 1 and int(s_chk.inspiration) == insp_before + 1, "r10 double 6 = crit success always passes (+1 inspiration)")
	var ch_cf: Dictionary = {"id": "test_crit_fail", "skill": "evidence", "difficulty": 2, "type": "white"}
	var insp_before2: int = int(s_chk.inspiration)
	var rc_cf: Dictionary = RpgSystem.resolve_check(s_chk, ch_cf, rules, content, [1, 1])
	_check(bool(rc_cf.crit_fail) and not bool(rc_cf.success) and int(rc_cf.inspiration_gained) == 1 and int(s_chk.inspiration) == insp_before2 + 1, "r10 double 1 = crit fail always fails even vs difficulty 2 (+1 inspiration)")
	_check(RpgSystem.can_attempt_check(s_chk, ch_cf), "r10 white crit fail is retryable")
	var ch_red: Dictionary = {"id": "test_red", "stage": "historymemes", "skill": "rhetoric", "difficulty": "hard", "type": "red"}
	var rc_red: Dictionary = RpgSystem.resolve_check(s_chk, ch_red, rules, content, [1, 2])
	_check(not bool(rc_red.success) and not bool(rc_red.blocked) and int(rc_red.xp_gained) == 0, "r10 red failure resolves with 0 XP")
	_check(not RpgSystem.can_attempt_check(s_chk, ch_red) and RpgSystem.check_block_reason(s_chk, ch_red) == "once_only", "r10 red check is once-only after failure")
	var rc_red2: Dictionary = RpgSystem.resolve_check(s_chk, ch_red, rules, content, [6, 6])
	_check(bool(rc_red2.blocked) and int(rc_red2.xp_gained) == 0, "r10 second red attempt blocked")
	var s_red: Dictionary = {"coins": 0, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_red, rules, content)
	var rc_red_ok: Dictionary = RpgSystem.resolve_check(s_red, {"id": "test_red_ok", "stage": "historymemes", "skill": "rhetoric", "difficulty": "hard", "type": "red"}, rules, content, [6, 6])
	_check(bool(rc_red_ok.success) and bool(rc_red_ok.crit_success) and int(rc_red_ok.xp_gained) == 20 and int(s_red.rpg.xp) == 20, "r10 red crit success grants +20 XP")
	_check(RpgSystem.get_reputation(s_red, "historymemes") == 3, "r10 crit success grants +3 community reputation")
	# ---- thoughts / effects
	var s_th: Dictionary = {"coins": 0, "inspiration": 0, "badges": ["historian", "first_reply"], "stages": {}, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_th, rules, content)
	var nu_th: Array = RpgSystem.refresh_thought_unlocks(s_th, rules, content)
	_check(nu_th.has("warm_rhetoric") and nu_th.has("unashamed_question"), "r10 badge unlocks warm_rhetoric + unashamed_question")
	var eq_th1: Dictionary = RpgSystem.equip_thought(s_th, "warm_rhetoric", rules, content)
	_check(bool(eq_th1.get("ok", false)) and int(eq_th1.get("slots_used", 0)) == 1, "r10 equip thought at Lv1 uses the 1 slot")
	var eq_th2: Dictionary = RpgSystem.equip_thought(s_th, "unashamed_question", rules, content)
	_check(not bool(eq_th2.get("ok", true)) and str(eq_th2.get("reason", "")) == "no_slot", "r10 second thought rejected (no_slot at Lv1)")
	var mods_rh: Dictionary = RpgSystem.collect_modifiers(s_th, "rhetoric", rules, content)
	_check(int(mods_rh.total) == 3 and int(mods_rh.bonus) == 1 and (mods_rh.breakdown as Array).size() == 2, "r10 warm_rhetoric gives rhetoric +1")
	_check(RpgSystem.bonus_coin_pct(s_th, rules, content) == 10 and RpgSystem.coin_reward_with_bonus(s_th, 10, rules, content) == 11, "r10 warm_rhetoric coin +10% turns 10 into 11")
	_check(RpgSystem.unequip_thought(s_th, "warm_rhetoric") and not RpgSystem.thought_equipped(s_th, "warm_rhetoric"), "r10 unequip thought")
	_check(bool(RpgSystem.equip_thought(s_th, "unashamed_question", rules, content).get("ok", false)), "r10 equip unashamed_question")
	var rc_wfi: Dictionary = RpgSystem.resolve_check(s_th, {"id": "test_wfi", "skill": "evidence", "difficulty": "medium", "type": "white"}, rules, content, [1, 2])
	_check(not bool(rc_wfi.success) and int(rc_wfi.inspiration_gained) == 2 and int(s_th.inspiration) == 2, "r10 unashamed_question white failure gives +2 inspiration")
	var s_mod: Dictionary = {"coins": 0, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_mod, rules, content)
	RpgSystem.add_xp(s_mod, 80, rules, content)
	_check(bool(RpgSystem.equip_thought(s_mod, "iron_evidence", rules, content).get("ok", false)), "r10 iron_evidence equipped at Lv2")
	var mods_ev: Dictionary = RpgSystem.collect_modifiers(s_mod, "evidence", rules, content)
	_check(int(mods_ev.total) == 3 and int(mods_ev.bonus) == 1 and str(mods_ev.breakdown[1].get("source", "")) == "thought", "r10 iron_evidence adds +1 to evidence modifier breakdown")
	var pv_ev: Dictionary = RpgSystem.compute_check_result(s_mod, {"id": "test_mod_ev", "skill": "evidence", "difficulty": "medium", "type": "white"}, rules, content, [2, 3])
	_check(int(pv_ev.total) == 8 and bool(pv_ev.success), "r10 dice 2+3 + skill 2 + iron_evidence 1 = 8 meets medium 8")
	var s_clr: Dictionary = {"stages": {"0": {"mastered": true}}, "badges": [], "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_clr, rules, content)
	var nu_clr: Array = RpgSystem.refresh_thought_unlocks(s_clr, rules, content)
	_check(nu_clr.has("five_gates_regular") and not nu_clr.has("breath_punctuation"), "r10 first_clear(any) unlocks five_gates_regular, not breath_punctuation")
	# ---- stationery shop / slots / effects
	var s_shop: Dictionary = {"coins": 200, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_shop, rules, content)
	var buy_l: Dictionary = RpgSystem.buy_stationery(s_shop, "lamp_kerosene", rules, content)
	_check(bool(buy_l.get("ok", false)) and int(s_shop.coins) == 165 and (s_shop.rpg.stationery_owned as Array).has("lamp_kerosene"), "r10 buy lamp_kerosene 35 -> coins 165, owned")
	var eq_l1: Dictionary = RpgSystem.equip_stationery(s_shop, "lamp_kerosene", rules, content)
	_check(not bool(eq_l1.get("ok", true)) and str(eq_l1.get("reason", "")) == "slot_locked", "r10 lamp slot locked at Lv1")
	_check(not bool(RpgSystem.buy_stationery(s_shop, "lamp_kerosene", rules, content).get("ok", true)), "r10 duplicate purchase rejected")
	var buy_n: Dictionary = RpgSystem.buy_stationery(s_shop, "nib_wolf", rules, content)
	_check(bool(buy_n.get("ok", false)) and int(s_shop.coins) == 105, "r10 buy nib_wolf 60 -> coins 105")
	var eq_n: Dictionary = RpgSystem.equip_stationery(s_shop, "nib_wolf", rules, content)
	_check(bool(eq_n.get("ok", false)) and str(s_shop.rpg.stationery_equipped.nib) == "nib_wolf", "r10 equip nib_wolf into nib slot")
	var mods_or: Dictionary = RpgSystem.collect_modifiers(s_shop, "oratory", rules, content)
	_check(int(mods_or.total) == 3 and int(mods_or.bonus) == 1, "r10 nib_wolf gives oratory +1")
	var buy_i: Dictionary = RpgSystem.buy_stationery(s_shop, "ink_archive_waterproof", rules, content)
	_check(bool(buy_i.get("ok", false)) and int(s_shop.coins) == 65, "r10 buy ink_archive_waterproof 40 -> coins 65")
	var eq_i1: Dictionary = RpgSystem.equip_stationery(s_shop, "ink_archive_waterproof", rules, content)
	_check(not bool(eq_i1.get("ok", true)) and str(eq_i1.get("reason", "")) == "slot_locked", "r10 ink slot locked at Lv1")
	RpgSystem.add_xp(s_shop, 80, rules, content)
	_check(RpgSystem.stationery_slots_unlocked(2, rules) == ["nib", "ink"] and RpgSystem.stationery_slots_unlocked(1, rules) == ["nib"] and RpgSystem.stationery_slots_unlocked(3, rules).size() == 4, "r10 stationery slots unlock: Lv1 nib / Lv2 +ink / Lv3 all 4")
	var eq_i2: Dictionary = RpgSystem.equip_stationery(s_shop, "ink_archive_waterproof", rules, content)
	_check(bool(eq_i2.get("ok", false)) and int(RpgSystem.bonus_coin_pct(s_shop, rules, content)) == 15 and RpgSystem.coin_reward_with_bonus(s_shop, 10, rules, content) == 11, "r10 equipping ink at Lv2 gives coin +15% (10 -> 11)")
	var un_n: Dictionary = RpgSystem.unequip_stationery(s_shop, "nib", rules)
	_check(bool(un_n.get("ok", false)) and str(s_shop.rpg.stationery_equipped.nib) == "" and int(RpgSystem.collect_modifiers(s_shop, "oratory", rules, content).bonus) == 0, "r10 unequip nib clears oratory bonus")
	var s_poor: Dictionary = {"coins": 5, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_poor, rules, content)
	var buy_p: Dictionary = RpgSystem.buy_stationery(s_poor, "nib_brass", rules, content)
	_check(not bool(buy_p.get("ok", true)) and str(buy_p.get("reason", "")) == "coins" and int(s_poor.coins) == 5, "r10 purchase rejected when coins < price")
	# ---- clues / clue XP
	var s_clue: Dictionary = {"coins": 0, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_clue, rules, content)
	var dc1: Dictionary = RpgSystem.discover_clue(s_clue, "clue_askhistorians_npc", rules, content)
	_check(bool(dc1.get("new", false)) and int(dc1.xp_gained) == 8 and int(s_clue.rpg.xp) == 8 and RpgSystem.has_clue(s_clue, "clue_askhistorians_npc"), "r10 discover clue: new + 8 XP")
	var dc2: Dictionary = RpgSystem.discover_clue(s_clue, "clue_askhistorians_npc", rules, content)
	_check(not bool(dc2.get("new", true)) and int(dc2.xp_gained) == 0 and int(s_clue.rpg.xp) == 8, "r10 duplicate clue gives no XP")
	_check(not bool(RpgSystem.discover_clue(s_clue, "nope", rules, content).get("ok", true)), "r10 unknown clue rejected")
	var sm0: Dictionary = RpgSystem.stage_clue_summary(s_clue, "askhistorians", content)
	_check(int(sm0.found) == 1 and int(sm0.total) == 3 and int(sm0.by_kind.npc) == 1 and not bool(sm0.complete), "r10 stage clue summary 1/3 with npc=1")
	RpgSystem.discover_clue(s_clue, "clue_askhistorians_spot", rules, content)
	RpgSystem.discover_clue(s_clue, "clue_askhistorians_thread", rules, content)
	var sm1: Dictionary = RpgSystem.stage_clue_summary(s_clue, "askhistorians", content)
	_check(int(sm1.found) == 3 and bool(sm1.complete) and int(sm1.by_kind.spot) == 1 and int(sm1.by_kind.thread) == 1, "r10 stage clue summary 3/3 complete")
	var s_grid: Dictionary = {"coins": 200, "inspiration": 0, "rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_grid, rules, content)
	RpgSystem.add_xp(s_grid, 200, rules, content)
	RpgSystem.buy_stationery(s_grid, "paper_archive_grid", rules, content)
	var eq_grid: Dictionary = RpgSystem.equip_stationery(s_grid, "paper_archive_grid", rules, content)
	_check(bool(eq_grid.get("ok", false)), "r10 Lv3 buys + equips paper_archive_grid")
	var dc_g: Dictionary = RpgSystem.discover_clue(s_grid, "clue_askhistorians_npc", rules, content)
	_check(int(dc_g.get("bonus_pct", 0)) == 25 and int(dc_g.get("xp_gained", 0)) == 10, "r10 archive grid gives clue XP +25% (8 -> 10)")
	# ---- reputation / xp_for_submission
	var s_rep: Dictionary = {"rpg": RpgSystem.default_rpg(rules)}
	RpgSystem.ensure_rpg(s_rep, rules)
	_check(RpgSystem.get_reputation(s_rep, "askhistorians") == 0, "r10 reputation starts at 0")
	_check(RpgSystem.add_reputation(s_rep, "askhistorians", 10, rules) == 10, "r10 reputation +10")
	_check(RpgSystem.add_reputation(s_rep, "askhistorians", 95, rules) == 100, "r10 reputation clamps at 100")
	_check(RpgSystem.add_reputation(s_rep, "askhistorians", -500, rules) == 0, "r10 reputation clamps at 0")
	_check(str(RpgSystem.reputation_tier(45, content).get("label", "")) == "Honoured Guest" and str(RpgSystem.reputation_tier(90, content).get("label", "")) == "Luminary of the Five Gates", "r10 reputation tiers 45=Honoured Guest, 90=Luminary of the Five Gates")
	_check(RpgSystem.xp_for_submission(92, true, true, rules) == 68, "r10 submission XP first 92 mastered = 20+18+30 = 68")
	_check(RpgSystem.xp_for_submission(70, true, false, rules) == 34, "r10 submission XP first 70 = 20+14 = 34")
	_check(RpgSystem.xp_for_submission(80, false, false, rules) == 5, "r10 retry submission XP = 5")
	# ---- legacy save migration (fixture copy in memory only)
	var fixture_path: String = "res://backup/v3.1_before_v4/build/KarmaQuill_save.json"
	_check(FileAccess.file_exists(fixture_path), "r10 v3.1 backup fixture exists")
	var fixture_txt: String = FileAccess.get_file_as_string(fixture_path)
	var parsed_fx = JSON.parse_string(fixture_txt)
	_check(typeof(parsed_fx) == TYPE_DICTIONARY, "r10 v3.1 fixture parses as JSON")
	if typeof(parsed_fx) == TYPE_DICTIONARY:
		var old_save: Dictionary = parsed_fx
		var old_keys: Array = old_save.keys()
		var old_xp: int = int(old_save.get("xp", 0))
		var old_coins: int = int(old_save.get("coins", 0))
		old_save["karma"] = 470
		var old_keys2: Array = old_save.keys()
		var mig: Dictionary = RpgSystem.migrate_save(old_save, rules, content, ds.config().get("LEVELS", []))
		_check(bool(mig.get("migrated", false)) and int(mig.get("legacy_level", 0)) == 4, "r10 legacy migrate derives Lv4 from karma 470 + LEVELS")
		_check(int(old_save.get("save_version", 0)) == 4 and typeof(old_save.get("rpg", null)) == TYPE_DICTIONARY and int(old_save.rpg.level) == 4, "r10 save_version=4 + rpg block at Lv4")
		var preserved: bool = true
		for k in old_keys2:
			if k == "karma":
				continue
			if not old_save.has(k):
				preserved = false
		_check(preserved and old_save.has("crpg") and old_save.has("stages") and old_save.has("settings") and old_save.has("word_cards") and old_save.has("studio_draft"), "r10 migration preserves every old field")
		_check(int(old_save.get("xp", -1)) == old_xp and int(old_save.get("karma", -1)) == 470, "r10 legacy xp/karma kept untouched")
		_check(int(old_save.rpg.skill_points) == 3 and int(old_save.rpg.skill_points_spent) == 0, "r10 Lv4 migration grants level-1 = 3 skill points, spent 0")
		_check(int(old_save.coins) == old_coins + 15 and int(old_save.inspiration) == 3 and int(old_save.rpg.attr_points) == 1, "r10 Lv4 cumulative rewards: +15 coins, 3 inspiration, 1 attr point")
		_check(str(old_save.rpg.get("migrated_from", "")) == "v3.1" and int(old_save.rpg.xp) == RpgSystem.total_xp_to_level(4, rules), "r10 migrated_from=v3.1, rpg.xp floored at Lv4 (360)")
		_check((old_save.rpg.milestones as Array).has("Lv2 · 2 thought slot(s)") and (old_save.rpg.milestones as Array).has("Lv3 · All four stationery slots open") and (old_save.rpg.milestones as Array).has("Lv4 · 3 thought slot(s)"), "r10 Lv2/3/4 milestones recorded on migrated save")
		_check(old_save.badges is Array and old_save.crpg.met.has("npc_mod") and old_save.crpg.pages.size() == 2 and old_save.stages.has("0"), "r10 old crpg/stages data intact after migration")
		var coins_after: int = int(old_save.coins)
		var sp_after: int = int(old_save.rpg.skill_points)
		var insp_after: int = int(old_save.inspiration)
		var mig2: Dictionary = RpgSystem.migrate_save(old_save, rules, content, ds.config().get("LEVELS", []))
		_check(not bool(mig2.get("migrated", true)) and (mig2.get("rewards", []) as Array).is_empty(), "r10 second migrate is a no-op")
		_check(int(old_save.coins) == coins_after and int(old_save.rpg.skill_points) == sp_after and int(old_save.inspiration) == insp_after, "r10 second migrate never double-grants rewards")
		var parsed_low = JSON.parse_string(fixture_txt)
		if typeof(parsed_low) == TYPE_DICTIONARY:
			var s_low: Dictionary = parsed_low
			var low_coins: int = int(s_low.get("coins", 0))
			var mig_low: Dictionary = RpgSystem.migrate_save(s_low, rules, content, ds.config().get("LEVELS", []))
			_check(bool(mig_low.migrated) and int(mig_low.legacy_level) == 1 and int(s_low.rpg.level) == 1 and int(s_low.rpg.skill_points) == 0 and int(s_low.coins) == low_coins, "r10 real v3.1 fixture (karma 8) migrates to Lv1 with no bonus")
			_check(int(s_low.get("karma", -1)) == 8 and s_low.has("studio_draft") and s_low.has("word_cards") and s_low.has("crpg") and s_low.has("tutorial_seen"), "r10 real v3.1 fixture keeps old fields")
	# ---- Game default/active save integration
	var fresh: Dictionary = game._default_save()
	_check(int(fresh.get("save_version", 0)) == 4 and typeof(fresh.get("rpg", null)) == TYPE_DICTIONARY and int(fresh.get("inspiration", -1)) == 0, "r10 Game._default_save includes save_version 4 + rpg + inspiration")
	_check(int(fresh.rpg.get("level", 0)) == 1 and fresh.rpg.get("skills", {}).size() == 6 and fresh.rpg.get("attributes", {}).size() == 4, "r10 default save rpg block: Lv1, 6 skills, 4 attributes")
	var fresh_copy: Dictionary = fresh.duplicate(true)
	var fm: Dictionary = RpgSystem.migrate_save(fresh_copy, rules, content, ds.config().get("LEVELS", []))
	_check(not bool(fm.get("migrated", true)) and int(fresh_copy.rpg.level) == 1 and int(fresh_copy.coins) == int(fresh.coins), "r10 migrating a fresh v4 save is a no-op")
	_check(typeof(game.save.get("rpg", null)) == TYPE_DICTIONARY and int(game.save.get("save_version", 0)) == 4, "r10 active game.save carries rpg block + save_version 4")
	# ---- real Game._load_save path (read-only fixture override; no write)
	var keep_save: Dictionary = game.save
	var keep_path: String = game.save_path
	game._load_save("res://backup/v3.1_before_v4/build/KarmaQuill_save.json")
	_check(int(game.save.get("save_version", 0)) == 4 and typeof(game.save.get("rpg", null)) == TYPE_DICTIONARY and int(game.save.rpg.level) == 1, "r10 Game._load_save auto-migrates v3.1 fixture to save_version 4 + rpg Lv1")
	_check(int(game.save.get("karma", -1)) == 8 and int(game.save.get("coins", -1)) == 14 and game.save.has("crpg") and game.save.has("studio_draft") and game.save.has("stats") and game.save.has("word_cards"), "r10 Game._load_save keeps v3.1 fields + grants no bonus at Lv1")
	_check((game.save.get("rpg", {}).get("migrated_from", "")) == "v3.1" and int(game.save.get("inspiration", -1)) == 0, "r10 Game._load_save marks migrated_from v3.1 + inspiration 0")
	game.save = keep_save
	game.save_path = keep_path
	_check(int(rules.get("xp_rules", {}).get("base", 0)) == 80 and rules.get("check_rules", {}).get("formula", "") != "", "r10 rules expose xp base 80 + check formula")
	_check(ds.rpg_content.get("meta", {}).get("version", "") == "4.0-r10" and ds.rpg_rules().get("meta", {}).get("version", "") == "4.0-r10", "r10 rpg data meta version 4.0-r10")
	print("[smoke] ---- R10 done ----")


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
	var b: Button = _find_button(game.overlay_host, "Close")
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
func _run_r11_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R11 clue hotspots & 2d6 check UI ----")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	game.show_screen("adventure")
	await _step()
	game._crpg_refresh_all()
	await _step()
	var w = game.crpg_world
	# ---- hotspots built (5 npc logical + 10 world objects)
	_check(w != null and w.hotspots.size() == 15, "r11 CrpgWorld builds 15 clue hotspots (got %d)" % (w.hotspots.size() if w != null else -1))
	_check(w.get_world_hotspots().size() == 10, "r11 10 clickable world hotspots (5 spot + 5 thread)")
	var kind_counts := {"npc": 0, "spot": 0, "thread": 0}
	var world_obj_ok := true
	for h in w.hotspots:
		var kd: String = str(h.get("kind", ""))
		if kind_counts.has(kd):
			kind_counts[kd] += 1
		if bool(h.get("world_obj", false)) != (kd != "npc"):
			world_obj_ok = false
	_check(int(kind_counts["npc"]) == 5 and int(kind_counts["spot"]) == 5 and int(kind_counts["thread"]) == 5 and world_obj_ok, "r11 hotspot kinds 5/5/5 with npc logical + 10 world objects")
	var hpos_ok: bool = true
	for h in w.get_world_hotspots():
		var hp: Vector2 = Vector2(h["pos"].x, h["pos"].z)
		if hp.distance_to(w._clamp_walk(hp)) > 0.03:
			hpos_ok = false
	_check(hpos_ok, "r11 every world hotspot sits on walkable ground (no blocker push)")
	_check(w.hotspot_state("clue_askhistorians_spot") == "available", "r11 stage0 spot hotspot available")
	_check(w.hotspot_state("clue_explainlikeimfive_spot") == "locked" and w.hotspot_state("clue_historymemes_spot") == "locked", "r11 locked gates show locked hotspots")
	var locked_res: Dictionary = game._crpg_start_clue_check("clue_explainlikeimfive_spot")
	_check(locked_res.is_empty() and not game.crpg_check_active and game.overlay_host.get_child_count() == 0, "r11 locked-gate hotspot refuses check and only toasts")

	# ---- npc dialogue choice -> check modal -> forced success -> clue + XP + handbook
	var hist_title: String = str(ds.rpg_clue("clue_askhistorians_npc").get("title", ""))
	game._crpg_open_dialogue("npc_historian", false)
	await _step()
	var chk_btn: Button = _find_button(game.crpg_dialog, "Check · " + hist_title)
	_check(chk_btn != null, "r11 historian dialogue offers clue check choice (%s)" % hist_title)
	_check(_find_button(game.crpg_dialog, "See this stage's rules and thread first") != null, "r11 dialogue keeps original choices alongside clue check")
	if chk_btn != null:
		chk_btn.pressed.emit()
		await _step()
	_check(game.crpg_check_active and game.crpg_check_clue_id == "clue_askhistorians_npc", "r11 pressing check choice opens modal for npc clue")
	_check(not bool(game.crpg_dialog_open) and not game.crpg_world.nameplates_enabled and bool(game.crpg_world.input_locked), "r11 check modal closes dialogue, hides nameplates, locks world input")
	_check(game.crpg_check_return_npc == "npc_historian", "r11 check remembers NPC to return to after modal")
	_check(game.overlay_host.get_child_count() == 1 and game.crpg_check_die != null and game.crpg_check_die.is_inside_tree(), "r11 check modal builds KQDieRoll dice widget")
	_check(_find_button(game.overlay_host, "Roll") != null and _find_button(game.overlay_host, "Not now") != null, "r11 ready modal offers Roll + Not now")
	_check(_find_label_prefix(game.overlay_host, "Check · " + hist_title) != null, "r11 modal title shows Check · clue title")
	_check(_label_contains(game.overlay_host, "2d6 + 2"), "r11 modal shows formula 2d6 + 2")
	var xp0: int = int(game.save.rpg.xp)
	var res_npc: Dictionary = game._crpg_roll_check(false, [4, 4])
	_check(bool(res_npc.get("ok", false)) and bool(res_npc.get("success", false)) and not bool(res_npc.get("crit_success", true)), "r11 npc 4+4+2=10 vs medium 8 -> success")
	_check(game.crpg_check_phase == "rolled" and game.overlay_host.get_child_count() == 1, "r11 roll settles modal into rolled phase")
	_check(RpgSystem.has_clue(game.save, "clue_askhistorians_npc"), "r11 success records clue in rpg.clues")
	_check(game.save.rpg.checks.has("clue_askhistorians_npc") and int(game.save.rpg.checks["clue_askhistorians_npc"].attempts) == 1 and bool(game.save.rpg.checks["clue_askhistorians_npc"].success), "r11 rpg.checks records clue id with attempts=1 success")
	_check(int(game.save.rpg.xp) >= xp0 + 18, "r11 success awards check 10 XP + clue 8 XP (got +%d)" % (int(game.save.rpg.xp) - xp0))
	_check(w.hotspot_state("clue_askhistorians_npc") == "found", "r11 hotspot state becomes found after clue")
	var done_btn: Button = _find_button(game.overlay_host, "Take the clue")
	_check(done_btn != null and _find_label_prefix(game.overlay_host, "Check passed") != null, "r11 success modal shows Check passed + Take the clue")
	_check(_label_contains(game.overlay_host, "Clue found") and _label_contains(game.overlay_host, hist_title), "r11 success modal reveals clue card")
	_check(game.crpg_pages_lbl.text.begins_with("Clues 1/15 ·"), "r11 handbook header shows clue count 1/15 (got %s)" % game.crpg_pages_lbl.text)
	_check(_find_label_exact(game.crpg_tracker_box, "Clues 1/3") != null, "r11 handbook stage row shows Clues 1/3")
	if done_btn != null:
		done_btn.pressed.emit()
		await _step()
	_check(not game.crpg_check_active and game.overlay_host.get_child_count() == 0, "r11 Take the clue closes modal")
	_check(bool(game.crpg_dialog_open) and game.crpg_dialog_npc == "npc_historian", "r11 closing npc check returns to dialogue")
	_check(_find_label_prefix(game.crpg_dialog, "✓ Clue found") != null, "r11 dialogue now shows Clues found instead of check button")
	_check(not game.crpg_world.nameplates_enabled, "r11 returned dialogue hides nameplates again")
	game._crpg_close_dialogue()
	await _step()

	# ---- spot hotspot: white fail (retryable) -> close -> reopen -> retry success attempts=2
	var spot_id: String = "clue_askhistorians_spot"
	var xp1: int = int(game.save.rpg.xp)
	_check(w.hotspot_state(spot_id) == "available", "r11 spot hotspot still available before check")
	game._crpg_start_clue_check(spot_id, "world")
	await _step()
	_check(game.crpg_check_active and _find_button(game.overlay_host, "Roll") != null, "r11 spot check opens ready modal")
	var res_f: Dictionary = game._crpg_roll_check(false, [1, 2])
	_check(bool(res_f.get("ok", false)) and not bool(res_f.get("success", true)) and not bool(res_f.get("crit_fail", true)), "r11 spot 1+2+2=5 vs easy 6 -> normal failure")
	_check(not RpgSystem.has_clue(game.save, spot_id) and int(game.save.rpg.xp) == xp1, "r11 failed check grants no clue and no XP")
	_check(bool(game.save.rpg.checks[spot_id].failed) and RpgSystem.can_attempt_check(game.save, ds.rpg_clue(spot_id).check, {"record_key": spot_id, "stage": "askhistorians"}), "r11 white failure is recorded and retryable")
	_check(w.hotspot_state(spot_id) == "failed" and _find_label_prefix(game.overlay_host, "Check failed") != null, "r11 failure modal shows Check failed and hotspot state failed")
	_check(_find_button(game.overlay_host, "Try again") != null and _find_button(game.overlay_host, "Come back later") != null, "r11 white failure offers Try again + Come back later")
	_check(_label_contains(game.overlay_host, "A failed white check can be retried"), "r11 failure copy explains white retry")
	var later_b: Button = _find_button(game.overlay_host, "Come back later")
	if later_b != null:
		later_b.pressed.emit()
		await _step()
	_check(not game.crpg_check_active and game.overlay_host.get_child_count() == 0 and w.hotspot_state(spot_id) == "failed", "r11 Come back later closes modal, hotspot stays failed/retryable")
	w.warp_to_hotspot(spot_id)
	await _step()
	w.hotspot_reached.emit(spot_id)
	await _step()
	_check(game.crpg_check_active and game.crpg_check_clue_id == spot_id, "r11 failed hotspot opens check again")
	var res_s: Dictionary = game._crpg_roll_check(false, [3, 4])
	_check(bool(res_s.get("success", false)) and int(res_s.get("attempts", 0)) == 2, "r11 white retry succeeds on attempt 2")
	_check(RpgSystem.has_clue(game.save, spot_id) and int(game.save.rpg.xp) >= xp1 + 18, "r11 retry success unlocks spot clue + 10/8 XP")
	_check(w.hotspot_state(spot_id) == "found", "r11 spot hotspot state updates to found")
	var done2: Button = _find_button(game.overlay_host, "Take the clue")
	if done2 != null:
		done2.pressed.emit()
		await _step()
	_check(not game.crpg_check_active and game.overlay_host.get_child_count() == 0 and not game.crpg_dialog_open, "r11 closing world check returns to world without dialogue")

	# ---- thread hotspot: crit fail copy + compensation, then crit success
	var thread_id: String = "clue_askhistorians_thread"
	var insp_before: int = int(game.save.get("inspiration", 0))
	game._crpg_start_clue_check(thread_id, "world")
	await _step()
	var res_cf: Dictionary = game._crpg_roll_check(false, [1, 1])
	_check(bool(res_cf.get("crit_fail", false)) and not bool(res_cf.get("success", true)) and int(res_cf.get("inspiration_gained", 0)) == 1, "r11 double 1 -> crit fail +1 inspiration")
	_check(_find_label_prefix(game.overlay_host, "Critical failure") != null and _label_contains(game.overlay_host, "double 1 always fails"), "r11 crit fail modal shows Critical failure + double 1 copy")
	_check(int(game.save.get("inspiration", 0)) == insp_before + 1, "r11 crit fail inspiration persisted")
	_check(RpgSystem.can_attempt_check(game.save, ds.rpg_clue(thread_id).check, {"record_key": thread_id, "stage": "askhistorians"}), "r11 white crit fail remains retryable")
	_check(_find_button(game.overlay_host, "Try again") != null, "r11 crit fail modal offers Try again button")
	var later3: Button = _find_button(game.overlay_host, "Come back later")
	if later3 != null:
		later3.pressed.emit()
		await _step()
	game._crpg_start_clue_check(thread_id, "world")
	await _step()
	var rep0: int = RpgSystem.get_reputation(game.save, "askhistorians")
	var res_cs: Dictionary = game._crpg_roll_check(false, [6, 6])
	_check(bool(res_cs.get("crit_success", false)) and bool(res_cs.get("success", false)) and int(res_cs.get("inspiration_gained", 0)) == 1, "r11 double 6 -> crit success +1 inspiration")
	_check(int(RpgSystem.get_reputation(game.save, "askhistorians")) == mini(100, rep0 + 3), "r11 crit success +3 askhistorians reputation (got %d)" % RpgSystem.get_reputation(game.save, "askhistorians"))
	_check(_find_label_prefix(game.overlay_host, "Critical success!") != null and _label_contains(game.overlay_host, "Double 6 critical"), "r11 crit success modal shows Critical success! + double 6 copy")
	_check(RpgSystem.has_clue(game.save, thread_id), "r11 crit success unlocks thread clue")
	_check(game.crpg_pages_lbl.text.begins_with("Clues 3/15 ·") and _find_label_exact(game.crpg_tracker_box, "Clues 3/3") != null, "r11 handbook shows 3/15 total and stage 0 complete 3/3")
	var done3: Button = _find_button(game.overlay_host, "Take the clue")
	if done3 != null:
		done3.pressed.emit()
		await _step()

	# ---- fixed rng seed determinism on neutralpolitics spot
	var np_spot: String = "clue_neutralpolitics_spot"
	game.set_rpg_rng_seed(20261226)
	var rng_ref := RandomNumberGenerator.new()
	rng_ref.seed = 20261226
	var exp_dice: Array = [rng_ref.randi_range(1, 6), rng_ref.randi_range(1, 6)]
	game._crpg_start_clue_check(np_spot, "world")
	await _step()
	var res_seed: Dictionary = game._crpg_roll_check(false, [])
	_check(res_seed.get("dice", []) == exp_dice, "r11 fixed seed 20261226 reproduces RNG dice %s (got %s)" % [str(exp_dice), str(res_seed.get("dice", []))])
	_check(game.crpg_check_phase == "rolled" and bool(res_seed.get("ok", false)), "r11 seeded roll resolves modal")
	_check(bool(res_seed.get("success", false)) == RpgSystem.has_clue(game.save, np_spot), "r11 seeded outcome matches clue bookkeeping (success=%s)" % str(res_seed.get("success", false)))
	var after_seed_btn: Button = _find_button(game.overlay_host, "Take the clue")
	if after_seed_btn == null:
		after_seed_btn = _find_button(game.overlay_host, "Come back later")
	if after_seed_btn != null:
		after_seed_btn.pressed.emit()
		await _step()
	_check(not game.crpg_check_active and game.overlay_host.get_child_count() == 0, "r11 closing seeded modal")

	# ---- red check (historymemes npc) with temporary karma to unlock gate 5
	var red_id: String = "clue_historymemes_npc"
	var keep_karma: int = int(game.save.get("karma", 0))
	game.save["karma"] = 500
	game._crpg_refresh_all()
	await _step()
	_check(w.hotspot_state("clue_historymemes_spot") == "available" and w.hotspot_state("clue_explainlikeimfive_spot") == "available", "r11 karma 500 unlocks gates 4/5 hotspots")
	game._crpg_open_dialogue("npc_memeuser", false)
	await _step()
	var red_title: String = str(ds.rpg_clue(red_id).get("title", ""))
	var red_btn: Button = _find_button(game.crpg_dialog, "Check · " + red_title)
	_check(red_btn != null and red_btn.text.contains("red"), "r11 meme dialogue offers red check choice (%s)" % red_title)
	if red_btn != null:
		red_btn.pressed.emit()
		await _step()
	_check(game.crpg_check_active and game.crpg_check_clue_id == red_id, "r11 red check modal opens")
	var res_red: Dictionary = game._crpg_roll_check(false, [1, 2])
	_check(bool(res_red.get("ok", false)) and not bool(res_red.get("success", true)) and str(res_red.get("type", "")) == "red", "r11 red check 1+2+2=5 vs hard 10 fails")
	_check(not RpgSystem.has_clue(game.save, red_id) and RpgSystem.check_block_reason(game.save, ds.rpg_clue(red_id).check, {"record_key": red_id, "stage": "historymemes"}) == "once_only", "r11 red failure is once-only / locked")
	_check(w.hotspot_state(red_id) == "locked" and _find_button(game.overlay_host, "Try again") == null and _find_button(game.overlay_host, "Got it") != null, "r11 red-failed dialogue hotspot locked + modal only offers Got it")
	_check(_label_contains(game.overlay_host, "A red check is once per case"), "r11 red failure modal explains once per case")
	var know_b: Button = _find_button(game.overlay_host, "Got it")
	if know_b != null:
		know_b.pressed.emit()
		await _step()
	_check(not game.crpg_check_active and bool(game.crpg_dialog_open) and game.crpg_dialog_npc == "npc_memeuser", "r11 closing red modal returns to meme dialogue")
	_check(_find_label_prefix(game.crpg_dialog, "✕ Red check used up") != null, "r11 dialogue shows ✕ Red check used up after red fail")
	game._crpg_close_dialogue()
	await _step()
	var red_try: Dictionary = game._crpg_start_clue_check(red_id, "npc")
	_check(red_try.is_empty() and not game.crpg_check_active, "r11 starting red check again after failure is blocked")
	game.save["karma"] = keep_karma
	game._crpg_refresh_all()
	await _step()
	_check(int(game.save.get("karma", 0)) == keep_karma and w.hotspot_state("clue_explainlikeimfive_spot") == "locked", "r11 temporary karma restored for following tests")
	print("[smoke] ---- R11 done ----")


func _run_r12_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R12 character panel & legacy save migration ----")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var keep_save: Dictionary = game.save.duplicate(true)
	var keep_path: String = game.save_path
	game.show_screen("adventure")
	await _step()
	var w = game.crpg_world

	# ---- entry from header
	var h_char: Button = _find_button(game.header, "Character")
	_check(h_char != null, "r12 header has Character button")
	if h_char != null:
		h_char.pressed.emit()
		await _step()
	_check(game.char_panel_open and game.overlay_host.get_child_count() == 1, "r12 header click opens character panel overlay")
	_check(game.char_panel_root != null and game.char_panel_paper != null and game.char_panel_paper.name == "CharacterPaper", "r12 character panel root + paper built")
	_check(bool(w.input_locked) and not w.nameplates_enabled, "r12 world locked + nameplates hidden behind character panel")

	# ---- structure: 4 attributes, 6 skills, XP bar, 5 reputation rows
	var attr_ids: Array = rules.get("attribute_order", [])
	var skill_ids: Array = rules.get("skill_order", [])
	_check(game.char_attr_rows.size() == 4 and attr_ids.size() == 4, "r12 4 attribute rows built (got %d)" % game.char_attr_rows.size())
	var attrs_ok: bool = true
	for aid_v in attr_ids:
		var aid: String = str(aid_v)
		var adef: Dictionary = rules.get("attributes", {}).get(aid, {})
		if not game.char_attr_rows.has(aid) or _find_label_exact(game.overlay_host, str(adef.get("name", ""))) == null:
			attrs_ok = false
	_check(attrs_ok, "r12 all 4 attributes shown (Intellect/Psyche/Expression/Composure)")
	_check(game.char_skill_rows.size() == 6 and skill_ids.size() == 6, "r12 6 skill rows built (got %d)" % game.char_skill_rows.size())
	var skills_ok: bool = true
	for sid_v in skill_ids:
		var sid: String = str(sid_v)
		var sdef: Dictionary = rules.get("skills", {}).get(sid, {})
		var srow = game.char_skill_rows.get(sid)
		if srow == null or not (srow is KQSkillRow) or srow.title_cn != str(sdef.get("name", "")) or srow.get_value() != int(game.save.rpg.skills.get(sid, 0)):
			skills_ok = false
	_check(skills_ok, "r12 all 6 skills shown with live values (Evidence/Logic/Rhetoric/Empathy/Oratory/Composure)")
	var exp_prog: Dictionary = RpgSystem.xp_progress(game.save, rules)
	_check(game.char_xp_bar != null and game.char_xp_bar.level == int(exp_prog.level) and game.char_xp_bar.xp == int(exp_prog.into_level), "r12 XP bar shows RPG level + into-level XP (Lv%d %d/%d)" % [int(exp_prog.level), int(exp_prog.into_level), int(exp_prog.need)])
	_check(game.char_xp_bar != null and game.char_xp_bar.xp_needed == maxi(1, int(exp_prog.need)), "r12 XP bar xp_needed matches xp_progress")
	_check(game.char_xp_info_lbl != null and (game.char_xp_info_lbl.text.contains("XP") or game.char_xp_info_lbl.text.contains("Max level")), "r12 XP caption present (%s)" % (game.char_xp_info_lbl.text if game.char_xp_info_lbl != null else ""))
	_check(game.char_rep_rows.size() == 5, "r12 5 reputation rows built (got %d)" % game.char_rep_rows.size())
	var rep_ok: bool = true
	for stage_v in RpgSystem.STAGE_ORDER:
		var stage: String = str(stage_v)
		var rinfo: Dictionary = ds.rpg_reputation_info(stage)
		var repv: int = RpgSystem.get_reputation(game.save, stage)
		var tier: String = str(RpgSystem.reputation_tier(repv, content).get("label", ""))
		var rrow = game.char_rep_rows.get(stage)
		if rrow == null or _find_label_exact(rrow, str(rinfo.get("name", ""))) == null or _find_label_exact(rrow, str(repv)) == null or _find_label_exact(rrow, tier) == null:
			rep_ok = false
	_check(rep_ok, "r12 reputation rows show 5 gates with value + tier label")
	_check(game.char_skill_points_lbl != null and game.char_skill_points_lbl.text.begins_with("Skill points "), "r12 skill points caption present")
	_check(game.char_attr_points_lbl != null and game.char_attr_points_lbl.text.begins_with("Attribute points "), "r12 attribute points caption present")

	# ---- skill point allocation (real KQSkillRow + button)
	game.save.rpg["skill_points"] = 1
	game.save.rpg["skills"]["evidence"] = 2
	game.save.rpg["attributes"]["intellect"] = 1
	game.save.rpg["attr_points"] = 0
	game.save.rpg["skill_points_spent"] = 0
	game._render_character_panel()
	await _step()
	var erow = game.char_skill_rows.get("evidence")
	_check(erow != null and erow.is_plus_visible(), "r12 skill row offers + when a skill point is available")
	if erow != null:
		erow.press_plus()
		await _step()
	_check(int(game.save.rpg.skills.evidence) == 3 and int(game.save.rpg.skill_points) == 0, "r12 pressing + spends 1 point: evidence 2 -> 3")
	_check(int(game.save.rpg.skill_points_spent) == 1, "r12 skill_points_spent increments")
	var erow2 = game.char_skill_rows.get("evidence")
	_check(erow2 != null and erow2.get_value() == 3 and not erow2.is_plus_visible(), "r12 rebuilt skill row shows value 3 and hides + at 0 points")
	_check(game.char_skill_points_lbl.text == "Skill points 0", "r12 skill points caption updates to 0")
	_check(game.toast_label.visible and game.toast_label.text.contains("Skill point spent"), "r12 allocation shows toast (%s)" % game.toast_label.text)
	var disk_ok: bool = false
	if game.save_path != "" and FileAccess.file_exists(game.save_path):
		var disk_parsed = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
		if typeof(disk_parsed) == TYPE_DICTIONARY:
			disk_ok = int(disk_parsed.get("rpg", {}).get("skills", {}).get("evidence", 0)) == 3
	_check(disk_ok, "r12 skill allocation persisted to disk immediately")
	game._char_spend_skill("logic")
	await _step()
	_check(int(game.save.rpg.skills.logic) == 2 and game.toast_label.text.contains("No skill points to spend"), "r12 spending with 0 points is rejected with toast")
	game.save.rpg["skill_points"] = 2
	game.save.rpg["skills"]["oratory"] = 6
	game._render_character_panel()
	await _step()
	var orow = game.char_skill_rows.get("oratory")
	_check(orow != null and orow.get_max_value() == 6 and not orow.is_plus_visible(), "r12 skill at cap 6 hides + despite points available")
	game._char_spend_skill("oratory")
	await _step()
	_check(int(game.save.rpg.skills.oratory) == 6 and int(game.save.rpg.skill_points) == 2 and game.toast_label.text.contains("cap"), "r12 skill at cap rejects allocation with cap toast")

	# ---- attribute point allocation + skill cap unlock 6 -> 7
	game.save.rpg["attr_points"] = 1
	game.save.rpg["attributes"]["intellect"] = 1
	game.save.rpg["skills"]["evidence"] = 2
	game.save.rpg["skills"]["logic"] = 2
	game.save.rpg["skill_points"] = 0
	game._render_character_panel()
	await _step()
	var abtn = game.char_attr_plus.get("intellect")
	_check(abtn != null and abtn.visible and not abtn.disabled, "r12 attribute row shows enabled + when an attribute point is available")
	if abtn != null:
		abtn.pressed.emit()
		await _step()
	_check(int(game.save.rpg.attributes.intellect) == 2 and int(game.save.rpg.attr_points) == 0, "r12 pressing + spends 1 attribute point: intellect 1 -> 2")
	_check(RpgSystem.attribute_modifier(2, rules) == 1 and RpgSystem.skill_cap(game.save.rpg, "evidence", rules) == 7, "r12 intellect 2 gives +1 modifier and unlocks governed skill cap 7")
	var erow3 = game.char_skill_rows.get("evidence")
	_check(erow3 != null and erow3.get_max_value() == 7, "r12 rebuilt skill row reflects unlocked cap 7")
	_check(_find_label_exact(game.char_attr_rows["intellect"], "modifier +1") != null, "r12 attribute row shows modifier +1")
	_check(game.char_attr_plus["intellect"].visible == false and _label_contains(game.toast_label, "Attribute raised"), "r12 attribute toast + hidden + after 0 points")
	var disk_attr_ok: bool = false
	if game.save_path != "" and FileAccess.file_exists(game.save_path):
		var disk_parsed2 = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
		if typeof(disk_parsed2) == TYPE_DICTIONARY:
			disk_attr_ok = int(disk_parsed2.get("rpg", {}).get("attributes", {}).get("intellect", 0)) == 2
	_check(disk_attr_ok, "r12 attribute allocation persisted to disk immediately")
	game.save.rpg["attr_points"] = 3
	game.save.rpg["attributes"]["intellect"] = 3
	game._render_character_panel()
	await _step()
	var acap = game.char_attr_plus.get("intellect")
	_check(acap != null and acap.visible and acap.disabled, "r12 attribute at cap 3 shows disabled +")
	game._char_spend_attr("intellect")
	await _step()
	_check(int(game.save.rpg.attributes.intellect) == 3 and int(game.save.rpg.attr_points) == 3 and game.toast_label.text.contains("cap"), "r12 attribute at cap rejects allocation with cap toast")

	# ---- reset skills (20 coins -> refund all spent points)
	game.save["coins"] = 25
	game.save.rpg["attributes"]["intellect"] = 1
	game.save.rpg["skills"]["evidence"] = 3
	game.save.rpg["skills"]["logic"] = 5
	game.save.rpg["skill_points"] = 0
	game.save.rpg["skill_points_spent"] = 3
	game.save.rpg["reset_count"] = 0
	game._render_character_panel()
	await _step()
	var rb: Button = _find_button(game.overlay_host, "Reset skills")
	_check(rb != null and not rb.disabled, "r12 reset-skills button enabled with 25 coins and 3 spent points")
	if rb != null:
		rb.pressed.emit()
		await _step()
	_check(int(game.save.get("coins", 0)) == 5 and int(game.save.rpg.skills.evidence) == 2 and int(game.save.rpg.skills.logic) == 2, "r12 reset restores all skills to base 2 and charges 20 coins")
	_check(int(game.save.rpg.skill_points) == 3 and int(game.save.rpg.skill_points_spent) == 0 and int(game.save.rpg.reset_count) == 1, "r12 reset refunds 3 skill points and increments reset_count")
	_check(game.char_skill_points_lbl.text == "Skill points 3" and game.toast_label.text.contains("Skills reset"), "r12 reset updates panel caption and toast")
	_check(game.char_reset_btn != null and game.char_reset_btn.disabled, "r12 reset button disabled again after spent=0 / coins=5")
	game.save["coins"] = 5
	game.save.rpg["skills"]["evidence"] = 4
	game.save.rpg["skill_points"] = 0
	game.save.rpg["skill_points_spent"] = 2
	game._render_character_panel()
	await _step()
	_check(game.char_reset_btn != null and game.char_reset_btn.disabled, "r12 reset button disabled when coins < 20")
	game._char_reset_skills()
	await _step()
	_check(int(game.save.get("coins", 0)) == 5 and int(game.save.rpg.skills.evidence) == 4 and game.toast_label.text.contains("Not enough coins"), "r12 reset with <20 coins rejected with coin toast")

	# ---- close button, ESC, home entry, show_screen cleanup
	var cbtn: Button = _find_button(game.overlay_host, "Close")
	_check(cbtn != null, "r12 close button present")
	if cbtn != null:
		cbtn.pressed.emit()
		await _step()
	_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0, "r12 close button closes panel and clears overlay")
	_check(not bool(w.input_locked) and w.nameplates_enabled, "r12 closing restores world input + nameplates")
	game.show_character_panel()
	await _step()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_key_input(esc)
	await _step()
	_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0 and not bool(w.input_locked), "r12 ESC closes character panel and unlocks world")
	game.show_screen("home")
	await _step()
	var home_btn: Button = _find_button(game, "Character Sheet")
	_check(home_btn != null, "r12 home has Character Sheet entry button")
	if home_btn != null:
		home_btn.pressed.emit()
		await _step()
	_check(game.char_panel_open and game.overlay_host.get_child_count() == 1 and _find_label_exact(game.overlay_host, "Intellect") != null, "r12 home entry opens character panel with attributes")
	game.show_screen("adventure")
	await _step()
	_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0 and not bool(game.crpg_world.input_locked), "r12 show_screen resets open panel and unlocks world")

	# ---- on-disk migration regression using copies of the v3.1 fixture
	var fixture_path: String = "res://backup/v3.1_before_v4/build/KarmaQuill_save.json"
	_check(FileAccess.file_exists(fixture_path), "r12 v3.1 backup fixture exists")
	var fixture_txt: String = FileAccess.get_file_as_string(fixture_path)
	var fx = JSON.parse_string(fixture_txt)
	var old_keys: Array = (fx as Dictionary).keys() if typeof(fx) == TYPE_DICTIONARY else []
	_check(old_keys.size() >= 20, "r12 fixture has %d legacy top-level keys" % old_keys.size())
	var copy_a: String = "res://.cache/r12_migrate_a.json"
	var copy_b: String = "res://.cache/r12_migrate_b.json"
	var fa: FileAccess = FileAccess.open(copy_a, FileAccess.WRITE)
	fa.store_string(fixture_txt)
	fa.close()
	game._load_save(copy_a)
	_check(game.save_path == copy_a and FileAccess.file_exists(copy_a), "r12 migration copy A written from fixture (fixture untouched)")
	_check(int(game.save.get("save_version", 0)) == 4 and int(game.save.get("karma", -1)) == 8 and int(game.save.get("coins", -1)) == 14 and int(game.save.get("xp", -1)) == 28, "r12 copy A migrates to save_version 4 keeping karma 8 / coins 14 / legacy xp 28")
	_check(int(game.save.rpg.level) == 1 and int(game.save.rpg.skill_points) == 0 and str(game.save.rpg.migrated_from) == "v3.1" and int(game.save.get("inspiration", -1)) == 0, "r12 copy A Lv1 grants no bonus, migrated_from v3.1")
	var keys_a_ok: bool = true
	for k in old_keys:
		if not game.save.has(k):
			keys_a_ok = false
	_check(keys_a_ok and game.save.has("studio_draft") and game.save.has("word_cards") and game.save.has("crpg") and game.save.has("stages") and game.save.has("settings"), "r12 copy A keeps every legacy field after load")
	game.write_save()
	var a_disk = JSON.parse_string(FileAccess.get_file_as_string(copy_a))
	var a_disk_ok: bool = typeof(a_disk) == TYPE_DICTIONARY and int(a_disk.get("save_version", 0)) == 4 and int(a_disk.get("karma", -1)) == 8 and int(a_disk.get("coins", -1)) == 14 and int(a_disk.get("rpg", {}).get("level", 0)) == 1
	var a_disk_keys: bool = true
	if typeof(a_disk) == TYPE_DICTIONARY:
		for k in old_keys:
			if not (a_disk as Dictionary).has(k):
				a_disk_keys = false
	_check(a_disk_ok and a_disk_keys, "r12 copy A written back to disk with save_version 4 + rpg block + all old keys")
	game._load_save(copy_a)
	_check(int(game.save.get("coins", -1)) == 14 and int(game.save.rpg.skill_points) == 0 and int(game.save.rpg.level) == 1, "r12 reloading migrated copy A is idempotent (no double rewards)")

	# Lv4 fixture copy: karma 470 -> level 4, 3 skill points, 1 attr point, +15 coins, +3 inspiration
	var fx_b: Dictionary = JSON.parse_string(fixture_txt)
	fx_b["karma"] = 470
	var fb: FileAccess = FileAccess.open(copy_b, FileAccess.WRITE)
	fb.store_string(JSON.stringify(fx_b, "  "))
	fb.close()
	var fx_b_old_coins: int = int(fx_b.get("coins", 0))
	var fx_b_old_xp: int = int(fx_b.get("xp", 0))
	game._load_save(copy_b)
	_check(int(game.save.rpg.level) == 4 and int(game.save.rpg.skill_points) == 3 and int(game.save.rpg.attr_points) == 1, "r12 copy B (karma 470) derives Lv4: 3 skill points + 1 attribute point")
	_check(int(game.save.rpg.skill_points_spent) == 0 and int(game.save.rpg.attr_points_spent) == 0 and int(game.save.get("coins", 0)) == fx_b_old_coins + 15 and int(game.save.get("inspiration", 0)) == 3, "r12 copy B Lv4 grants +15 coins, +3 inspiration, 0 spent")
	_check(int(game.save.get("karma", -1)) == 470 and int(game.save.get("xp", -1)) == fx_b_old_xp and int(game.save.rpg.xp) == RpgSystem.total_xp_to_level(4, rules), "r12 copy B keeps legacy karma/xp and floors rpg.xp at Lv4 (360)")
	_check(str(game.save.rpg.migrated_from) == "v3.1" and (game.save.rpg.milestones as Array).has("Lv4 · 3 thought slot(s)"), "r12 copy B records migrated_from v3.1 + Lv4 milestone")
	var keys_b_ok: bool = true
	for k in old_keys:
		if not game.save.has(k):
			keys_b_ok = false
	_check(keys_b_ok and game.save.crpg.met.has("npc_mod") and game.save.crpg.pages.size() == 2 and game.save.badges is Array and game.save.stages.has("0"), "r12 copy B preserves old crpg met/pages, badges, stages")
	game.write_save()
	var b_disk = JSON.parse_string(FileAccess.get_file_as_string(copy_b))
	var b_disk_ok: bool = typeof(b_disk) == TYPE_DICTIONARY and int(b_disk.get("save_version", 0)) == 4 and int(b_disk.get("rpg", {}).get("level", 0)) == 4 and int(b_disk.get("rpg", {}).get("skill_points", -1)) == 3 and int(b_disk.get("coins", -1)) == fx_b_old_coins + 15
	var b_disk_keys: bool = true
	if typeof(b_disk) == TYPE_DICTIONARY:
		for k in old_keys:
			if not (b_disk as Dictionary).has(k):
				b_disk_keys = false
	_check(b_disk_ok and b_disk_keys, "r12 copy B written to disk: save_version 4, rpg Lv4, 3 points, coins 29, all old keys")
	game._load_save(copy_b)
	_check(int(game.save.rpg.level) == 4 and int(game.save.rpg.skill_points) == 3 and int(game.save.get("coins", 0)) == fx_b_old_coins + 15 and int(game.save.get("inspiration", 0)) == 3, "r12 reloading copy B is idempotent (no double rewards)")
	var sp_before: int = int(game.save.rpg.skill_points)
	var logic_before: int = int(game.save.rpg.skills.logic)
	var sr1: Dictionary = RpgSystem.spend_skill_point(game.save, "logic", rules)
	var ar1: Dictionary = RpgSystem.spend_attr_point(game.save, "psyche", rules)
	game.write_save()
	game._load_save(copy_b)
	_check(bool(sr1.get("ok", false)) and bool(ar1.get("ok", false)) and int(game.save.rpg.skills.logic) == logic_before + 1 and int(game.save.rpg.skill_points) == sp_before - 1 and int(game.save.rpg.attributes.psyche) == 2 and int(game.save.rpg.attr_points) == 0, "r12 migrated copy B can spend points and persists them across reload")
	_check(FileAccess.get_file_as_string(fixture_path) == fixture_txt, "r12 original v3.1 fixture file text unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copy_a))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copy_b))

	# ---- restore game state for later tests
	game.save = keep_save
	game.save_path = keep_path
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	_check(game.current_screen == "adventure" and not game.char_panel_open and game.overlay_host.get_child_count() == 0, "r12 state restored (adventure, no overlay)")
	print("[smoke] ---- R12 done ----")


func _c_has(entries: Array, issue_key: String, voice: String = "") -> bool:
	for e in entries:
		if typeof(e) == TYPE_DICTIONARY and str(e.get("issue_key", "")) == issue_key and (voice == "" or str(e.get("voice", "")) == voice):
			return true
	return false

func _c_count_source(entries: Array, src: String) -> int:
	var n: int = 0
	for e in entries:
		if typeof(e) == TYPE_DICTIONARY and str(e.get("source", "")) == src:
			n += 1
	return n

func _c_all_in_pool(entries: Array, pool: Dictionary) -> bool:
	if entries.is_empty():
		return false
	for e in entries:
		if typeof(e) != TYPE_DICTIONARY:
			return false
		var txt: String = str(e.get("text", ""))
		var found: bool = false
		for k in pool.keys():
			for line in pool[k].get("lines", []):
				if str(line) == txt:
					found = true
					break
			if found:
				break
		if not found:
			return false
	return true

func _run_r13_tests(game: Node, ds: Node) -> void:
	var keep_save: Dictionary = game.save
	var keep_path: String = game.save_path
	var sc = load("res://scripts/StudioCommentary.gd")
	var gr = load("res://scripts/Grader.gd")
	var content: Dictionary = ds.rpg_content
	var pool: Dictionary = content.get("commentary", {}) if typeof(content.get("commentary", {})) == TYPE_DICTIONARY else {}
	var camp: Array = ds.campaign()
	var st0: Dictionary = camp[0]
	var threads0: Array = game._stage_threads(st0)
	var post0: Dictionary = threads0[0]
	var sub_id: String = str(post0.get("sub", "askhistorians"))
	var kws: Array = post0.get("keywords", [])
	var mode: String = str(st0.get("defaultMode", "History Answer"))

	# ---- 1) commentary pool sanity (existing rpg_content data, unchanged)
	_check(pool.size() >= 15 and pool.has("default") and pool.has("word_count") and pool.has("dates") and pool.has("causal") and pool.has("vocab") and pool.has("structure") and pool.has("tone"), "r13 commentary pool has default + 6 mapped voices keys (%d keys)" % pool.size())
	var pool_ok: bool = true
	for k in pool.keys():
		var ent: Dictionary = pool[k]
		if not sc.VOICE_NAMES.has(str(ent.get("voice", ""))) or typeof(ent.get("lines", [])) != TYPE_ARRAY or ent.get("lines", []).is_empty():
			pool_ok = false
	_check(pool_ok, "r13 every commentary entry has a valid voice + non-empty lines")

	# ---- 2) pure builder: empty draft gives 3 onboarding tips from the pool
	var s: Dictionary = game._default_save()
	var e_empty: Array = sc.build(s, content, "askhistorians", sub_id, mode, "", kws, 0)
	_check(e_empty.size() == 3, "r13 empty draft yields 3 tips (got %d)" % e_empty.size())
	_check(_c_has(e_empty, "word_count", "empathy") and _c_has(e_empty, "thesis", "oratory") and _c_has(e_empty, "source", "evidence"), "r13 empty tips map word_count->Empathy, thesis->Oratory, source->Evidence")
	_check(_c_count_source(e_empty, "tip") == 3 and _c_all_in_pool(e_empty, pool), "r13 empty tips are sourced from rpg_content commentary pool")

	# ---- 3) missing evidence / dates -> 考据 (evidence)
	var e_short: Array = sc.build(s, content, "askhistorians", sub_id, mode, "History is very very good and very nice.", kws, 0)
	_check(e_short.size() >= 2 and e_short.size() <= 4 and _c_has(e_short, "word_count", "empathy"), "r13 short draft gives 2-4 entries incl. Empathy word_count")
	var low_hist: String = "Long ago people threw trash in the streets. It was bad."
	var e_low: Array = sc.build(s, content, "askhistorians", sub_id, mode, low_hist, kws, 0)
	_check(e_low.size() >= 2 and e_low.size() <= 4 and _c_has(e_low, "dates", "evidence"), "r13 missing dates maps to Evidence")
	_check(_c_all_in_pool(e_low, pool), "r13 check-driven comments come from the commentary pool")

	# ---- 4) repeated words -> 修辞 (rhetoric)
	var rep: String = "People people people people people people people people people people people people people people people people."
	var e_rep: Array = sc.build(s, content, "askhistorians", sub_id, mode, rep, kws, 0)
	_check(_c_has(e_rep, "vocab", "rhetoric"), "r13 repeated words / low vocab maps to Rhetoric")

	# ---- 5) missing causal links -> 逻辑 (logic)
	var logic_txt: String = "Medieval towns had dirty streets. People threw waste outside. Officials made rules. Inspectors checked the streets. The streets became cleaner."
	var e_logic: Array = sc.build(s, content, "askhistorians", sub_id, mode, logic_txt, kws, 0)
	_check(_c_has(e_logic, "causal", "logic"), "r13 missing links / causal chain maps to Logic")

	# ---- 6) one-paragraph structure -> 辩才 (oratory)
	var struct_txt: String = "In the 14th century, medieval towns faced filthy streets because residents dumped waste into gutters. According to court rolls and civic records, local authorities fined offenders and appointed inspectors. As a result, sanitation improved in wealthier districts, although poorer families still relied on public latrines. Therefore the popular image exaggerates the problem, since towns produced rules and repairs long before modern sewage systems."
	var e_struct: Array = sc.build(s, content, "askhistorians", sub_id, mode, struct_txt, kws, 0)
	_check(_c_has(e_struct, "structure", "oratory"), "r13 single-paragraph draft maps to Oratory structure")

	# ---- 7) ALL CAPS -> 淡定 (composure)
	var caps_txt: String = "PEOPLE THREW TRASH INTO THE STREETS BECAUSE THE TOWN HAD NO RULES. INSPECTORS FINED THEM AND CLEANED THE GUTTERS."
	var e_caps: Array = sc.build(s, content, "askhistorians", sub_id, mode, caps_txt, kws, 0)
	_check(_c_has(e_caps, "tone", "composure"), "r13 ALL CAPS draft maps to Composure tone")

	# ---- 8) collected clues come first, 2-4 total, no duplicate clue, builder is pure
	var s_clue: Dictionary = game._default_save()
	s_clue.rpg.clues["clue_askhistorians_npc"] = true
	s_clue.rpg.clues["clue_askhistorians_spot"] = true
	var e_clue_empty: Array = sc.build(s_clue, content, "askhistorians", sub_id, mode, "", kws, 0)
	_check(e_clue_empty.size() == 3 and _c_count_source(e_clue_empty, "clue") == 2, "r13 2 clues + empty draft -> 3 entries, 2 clue hints first")
	_check(str(e_clue_empty[0].get("clue_id", "")) == "clue_askhistorians_npc" and str(e_clue_empty[1].get("clue_id", "")) == "clue_askhistorians_spot" and str(e_clue_empty[0].get("clue_title", "")) == "Year-marks in the bell tower" and str(e_clue_empty[0].get("text", "")) != "", "r13 clue entry keeps id/title/voice_line and case order")
	var showcase_txt: String = "People in medieval towns threw trash into the streets. People did not care about the smell. People kept dumping waste outside their houses. Later, some people made rules, but people still threw trash everywhere."
	var e_clue_txt: Array = sc.build(s_clue, content, "askhistorians", sub_id, mode, showcase_txt, kws, 0)
	_check(e_clue_txt.size() == 4 and _c_count_source(e_clue_txt, "clue") == 2 and _c_count_source(e_clue_txt, "check") >= 1, "r13 2 clues + draft -> 4 entries (clues + live check)")
	var clue_first: bool = str(e_clue_txt[0].get("source", "")) == "clue" and str(e_clue_txt[1].get("source", "")) == "clue"
	_check(clue_first, "r13 collected clue hints stay first in the commentary list")
	var s_three: Dictionary = s_clue.duplicate(true)
	s_three.rpg.clues["clue_askhistorians_thread"] = true
	var before_json: String = JSON.stringify(s_three)
	var e_three: Array = sc.build(s_three, content, "askhistorians", sub_id, mode, showcase_txt, kws, 0)
	var ids_three: Dictionary = {}
	for e in e_three:
		if str(e.get("source", "")) == "clue":
			ids_three[str(e.get("clue_id", ""))] = true
	_check(e_three.size() == 4 and ids_three.size() == 3 and _c_count_source(e_three, "check") >= 1, "r13 3 clues each appear once + 1 live check (4 total)")
	_check(JSON.stringify(s_three) == before_json, "r13 commentary builder never mutates the save")

	# ---- 9) UI: studio renders the strip, highlights new clues once, refreshes live, old UI intact
	game.save = game._default_save()
	game.save_path = "res://.cache/r13_commentary_test.json"
	game.save.rpg.clues["clue_askhistorians_npc"] = true
	game.save.rpg.clues["clue_askhistorians_spot"] = true
	game.studio_commentary_clue_seen.clear()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	_check(game.current_screen == "studio" and game.studio_commentary_root != null and game.studio_commentary_box != null, "r13 studio builds inner-voice strip")
	_check(_find_label_exact(game, "Inner voices") != null and _find_label_prefix(game, "INNER VOICES") != null, "r13 strip shows Inner voices / INNER VOICES title")
	_check(game.studio_commentary_count_lbl != null and game.studio_commentary_count_lbl.text.begins_with("Live notes") and game.studio_commentary_count_lbl.text.contains("Clues 2/3"), "r13 count label shows entry count + clue count (%s)" % (game.studio_commentary_count_lbl.text if game.studio_commentary_count_lbl != null else ""))
	_check(game.studio_commentary_entries.size() >= 2 and game.studio_commentary_entries.size() <= 4 and game.studio_commentary_box.get_child_count() == game.studio_commentary_entries.size(), "r13 strip renders 2-4 cards matching entries")
	var fresh_ok: bool = game.studio_commentary_entries.size() == 3 and bool(game.studio_commentary_entries[0].get("fresh", false)) and bool(game.studio_commentary_entries[1].get("fresh", false)) and game.studio_commentary_clue_seen.size() == 2
	_check(fresh_ok, "r13 collected clues are highlighted fresh once on first render")
	_check(_label_contains(game.screen_host, str(e_clue_empty[0].get("text", ""))) and _label_contains(game.screen_host, "Year-marks in the bell tower") and _label_contains(game.screen_host, "An old almanac under the dovecote"), "r13 rendered cards contain clue hint + clue title")
	_check(_find_button(game, "Submit for a score") != null and _find_button(game, "Clear") != null and _find_button(game, "4-step guide") != null and _find_label_prefix(game.screen_host, "GRADING FOCUS · RUBRIC") != null, "r13 old studio UI preserved (Submit/Clear/4-step guide/RUBRIC)")
	# live update while typing: clues persist but are no longer 'fresh', live check cards appear
	game.editor_ref.text = showcase_txt
	game._on_editor_changed()
	await _step()
	var live_entries: Array = game.studio_commentary_entries
	var live_fresh: int = 0
	for e in live_entries:
		if bool(e.get("fresh", false)):
			live_fresh += 1
	_check(live_entries.size() == 4 and _c_count_source(live_entries, "clue") == 2 and _c_count_source(live_entries, "check") >= 1, "r13 typing refreshes commentary live (2 clues + check = 4)")
	_check(live_fresh == 0 and game.studio_commentary_clue_seen.size() == 2 and game.studio_commentary_box.get_child_count() == live_entries.size(), "r13 clue highlight is one-time per case; card count tracks entries")
	_check(_label_contains(game.screen_host, "Live notes") and _label_contains(game.screen_host, str(live_entries[2].get("text", ""))), "r13 refreshed check remark is rendered in the strip")
	# typing a different weak draft changes the live remarks (dates + word_count)
	game.editor_ref.text = low_hist
	game._on_editor_changed()
	await _step()
	_check(game.studio_commentary_entries.size() >= 2 and game.studio_commentary_entries.size() <= 4 and _c_has(game.studio_commentary_entries, "causal", "logic") and _c_has(game.studio_commentary_entries, "word_count", "empathy"), "r13 live update reacts to weak draft (links->Logic + word count->Empathy)")
	# 清空 -> onboarding tips + clues still present
	await _press_prefix("Clear", "r13 Clear")
	await _step()
	_check(game.studio_text == "" and game.studio_commentary_entries.size() == 3 and _c_count_source(game.studio_commentary_entries, "clue") == 2 and _c_count_source(game.studio_commentary_entries, "tip") == 1, "r13 Clear returns to 3 entries (2 clues + 1 onboarding tip)")
	# demo fill still works and the grader still scores it on its own unchanged rubric
	game._demo_fill_text()
	await _step()
	var demo_text: String = game.editor_ref.text if game.editor_ref != null else ""
	var ctx: Dictionary = {"keywords": kws, "title": "", "mode": game.studio_mode}
	var g_demo: Dictionary = gr.grade(sub_id, game.studio_mode, demo_text, ctx)
	var g_demo2: Dictionary = gr.grade(sub_id, game.studio_mode, demo_text, ctx)
	_check(demo_text != "" and game.studio_commentary_entries.size() >= 2 and game.studio_commentary_entries.size() <= 4, "r13 demo fill still populates the editor + 2-4 live remarks")
	_check(JSON.stringify(g_demo.get("checks", [])) == JSON.stringify(g_demo2.get("checks", [])) and g_demo.get("checks", []).size() > 0, "r13 commentary never feeds back into grader checks")
	_check(int(g_demo.get("score", 0)) >= 75 and _find_button(game, "Submit for a score") != null, "r13 demo grade still passes with unchanged grading and Submit remains")

	# ---- 10) restore state
	game.save = keep_save
	game.save_path = keep_path
	game.studio_commentary_clue_seen.clear()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r13_commentary_test.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not FileAccess.file_exists(tmp_abs), "r13 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R13 done ----")


func _run_r14_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R14 read-post clues & notebook clue notes ----")
	var keep_save: Dictionary = game.save
	var keep_path: String = game.save_path
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var camp: Array = ds.campaign()
	var tmp_path: String = "res://.cache/r14_clue_test.json"
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)

	# ---- 1) data: 5 gates x 3 clues, exactly one thread clue per gate
	var ids: Dictionary = {}
	var kinds_ok: bool = true
	var thread_fields_ok: bool = true
	for s in camp:
		var sid: String = str(s.get("id", ""))
		var defs: Array = ds.rpg_clues_for_stage(sid)
		var kc: Dictionary = {"npc": 0, "spot": 0, "thread": 0}
		for c in defs:
			var cid: String = str(c.get("id", ""))
			var kd: String = str(c.get("kind", ""))
			ids[cid] = true
			if kc.has(kd):
				kc[kd] = int(kc[kd]) + 1
			if kd == "thread":
				var chk = c.get("check", {})
				if str(c.get("title", "")) == "" or str(c.get("text", "")) == "" or str(c.get("voice_line", "")) == "" or typeof(chk) != TYPE_DICTIONARY or str(chk.get("skill", "")) == "":
					thread_fields_ok = false
		if defs.size() != 3 or int(kc["npc"]) != 1 or int(kc["spot"]) != 1 or int(kc["thread"]) != 1:
			kinds_ok = false
	_check(ds.rpg_clues().size() == 15 and ids.size() == 15 and kinds_ok, "r14 15 clues = 5 gates x 3 (npc/spot/thread each once, unique ids)")
	_check(thread_fields_ok, "r14 every thread clue has title/text/voice_line/check.skill")
	var helper_ok: bool = true
	for i in range(camp.size()):
		var tc: Dictionary = game._thread_clue_for_stage_idx(i)
		if str(tc.get("id", "")) != "clue_%s_thread" % str(camp[i].get("id", "")):
			helper_ok = false
	_check(helper_ok and game._thread_clue_for_stage_idx(-1).is_empty() and game._thread_clue_for_stage_idx(99).is_empty(), "r14 _thread_clue_for_stage_idx maps all 5 gates (and guards out-of-range)")
	var map_ok: bool = true
	var mapped_posts: int = 0
	for i in range(camp.size()):
		for tid in camp[i].get("threads", []):
			mapped_posts += 1
			if game._stage_index_for_post(str(tid)) != i:
				map_ok = false
	_check(map_ok and mapped_posts == 20, "r14 all 20 posts map to their gate (%d)" % mapped_posts)

	# ---- 2) pure RpgSystem.discover_clue idempotence: first +8 XP, second +0
	var s0: Dictionary = game._default_save()
	var tc0: Dictionary = game._thread_clue_for_stage_idx(0)
	var tc0_id: String = str(tc0.get("id", ""))
	var xp_s0: int = int(s0.rpg.xp)
	var d1: Dictionary = RpgSystem.discover_clue(s0, tc0_id, rules, content)
	_check(bool(d1.get("ok", false)) and bool(d1.get("new", false)) and int(d1.get("xp_gained", 0)) == 8 and int(s0.rpg.xp) == xp_s0 + 8, "r14 discover thread clue first time: new + 8 XP")
	_check(RpgSystem.has_clue(s0, tc0_id) and RpgSystem.clue_count(s0, "askhistorians", content) == 1 and RpgSystem.clue_count(s0, "", content) == 1, "r14 clue stored + counts 1/3 and 1/15")
	var d2: Dictionary = RpgSystem.discover_clue(s0, tc0_id, rules, content)
	_check(bool(d2.get("ok", false)) and not bool(d2.get("new", true)) and int(d2.get("xp_gained", 99)) == 0 and int(s0.rpg.xp) == xp_s0 + 8, "r14 discover thread clue again: idempotent, no extra XP")

	# ---- 3) archive post modal unlocks that gate's thread clue once (+8 XP) + writes disk
	game.save = game._default_save()
	game.save_path = tmp_path
	game.archive_tab = "posts"
	game.refresh_header()
	game.show_screen("archive")
	await _step()
	_check(game.current_screen == "archive" and game.archive_tab == "posts" and game.overlay_host.get_child_count() == 0, "r14 archive opens cleanly on posts tab")
	var p2_id: String = str(camp[1].get("threads", [])[1])
	var xp_a0: int = int(game.save.rpg.xp)
	game.show_post_modal(p2_id)
	await _step()
	var mr: Dictionary = game.post_modal_clue_result
	_check(game.overlay_host.get_child_count() > 0 and bool(mr.get("ok", false)) and bool(mr.get("new", false)) and str(mr.get("clue_id", "")) == "clue_neutralpolitics_thread", "r14 archive post modal unlocks neutralpolitics thread clue (new=true)")
	_check(str(mr.get("stage_id", "")) == "neutralpolitics" and int(mr.get("xp_gained", 0)) == 8 and int(game.save.rpg.xp) == xp_a0 + 8, "r14 archive unlock adds exactly +8 XP")
	_check(RpgSystem.has_clue(game.save, "clue_neutralpolitics_thread") and RpgSystem.clue_count(game.save, "neutralpolitics", content) == 1, "r14 clue stored in rpg.clues (gate 1/3)")
	var disk_a = JSON.parse_string(FileAccess.get_file_as_string(tmp_abs)) if FileAccess.file_exists(tmp_abs) else null
	var disk_a_ok: bool = typeof(disk_a) == TYPE_DICTIONARY and bool(disk_a.get("rpg", {}).get("clues", {}).get("clue_neutralpolitics_thread", false)) and int(disk_a.get("rpg", {}).get("xp", -1)) == xp_a0 + 8
	_check(disk_a_ok, "r14 archive unlock written to disk immediately (clue + rpg.xp)")
	_check(game.post_modal_clue_card != null and game.post_modal_clue_card.name == "PostClueUnlockCard", "r14 post modal shows PostClueUnlockCard paper slip")
	_check(_label_contains(game.overlay_host, "✦ New clue · \"What the thread really argues about\"") and _label_contains(game.overlay_host, "+8 XP · first time found"), "r14 new clue slip shows New clue + title + first time found +8 XP")
	_check(_label_contains(game.overlay_host, "Define the dispute first") and _label_contains(game.overlay_host, "Define the dispute first, then gather readers with concessions and evidence."), "r14 new clue slip shows clue text + voice line")
	_check(game.toast_label.visible and game.toast_label.text.contains("Reading clue found") and game.toast_label.text.contains("What the thread really argues about"), "r14 unlock shows Reading clue found toast (%s)" % game.toast_label.text)
	_check(_find_button(game.overlay_host, "Write from this thread") != null and _find_button(game.overlay_host, "Close") != null, "r14 post modal keeps Write from this thread + Close footer")
	game._modal_close()
	await _step()
	_check(game.overlay_host.get_child_count() == 0 and not game.current_screen.is_empty(), "r14 post modal closes via _modal_close")

	# ---- 4) re-opening same post or another post of the same gate never pays again
	var xp_a1: int = int(game.save.rpg.xp)
	game.show_post_modal(p2_id)
	await _step()
	var mr2: Dictionary = game.post_modal_clue_result
	_check(bool(mr2.get("ok", false)) and not bool(mr2.get("new", true)) and int(mr2.get("xp_gained", 99)) == 0 and int(game.save.rpg.xp) == xp_a1, "r14 reopening same post: no duplicate clue/XP")
	_check(game.post_modal_clue_card != null and _label_contains(game.overlay_host, "✓ Found · \"What the thread really argues about\"") and not _label_contains(game.overlay_host, "+8 XP · first time found"), "r14 already-collected slip shows Found without duplicate XP highlight")
	game._modal_close()
	await _step()
	var p4_id: String = str(camp[1].get("threads", [])[3])
	game.show_post_modal(p4_id)
	await _step()
	var mr3: Dictionary = game.post_modal_clue_result
	_check(bool(mr3.get("ok", false)) and not bool(mr3.get("new", true)) and str(mr3.get("clue_id", "")) == "clue_neutralpolitics_thread" and int(game.save.rpg.xp) == xp_a1, "r14 any post in same gate maps to the same thread clue without extra XP")
	game._modal_close()
	await _step()

	# ---- 5) archive reading also works on a Karma-locked gate, but writing stays locked
	var m1_id: String = str(camp[4].get("threads", [])[0])
	var xp_m0: int = int(game.save.rpg.xp)
	game.show_post_modal(m1_id)
	await _step()
	var mr4: Dictionary = game.post_modal_clue_result
	_check(bool(mr4.get("new", false)) and str(mr4.get("clue_id", "")) == "clue_historymemes_thread" and RpgSystem.has_clue(game.save, "clue_historymemes_thread") and int(game.save.rpg.xp) == xp_m0 + 8, "r14 archive reading unlocks locked gate's thread clue (+8 XP)")
	_check(not game._stage_unlocked(camp[4]) and _find_button_any(game.overlay_host, "Unlocks at 420 Karma") != null and _find_button(game.overlay_host, "Write from this thread") == null, "r14 locked gate stays locked: modal offers Unlocks at 420 Karma, no studio button")
	game._modal_close()
	await _step()

	# ---- 6) real thread library stays pure reading (no clue / no XP / no save change)
	game.show_screen("real")
	await _step()
	var real_xp: int = int(game.save.rpg.xp)
	var real_clues_n: int = RpgSystem.clue_count(game.save, "", content)
	var real_res_before: String = JSON.stringify(game.post_modal_clue_result)
	var real_item: Dictionary = ds.real_items[0] if not ds.real_items.is_empty() else {}
	if not real_item.is_empty():
		game.show_real_modal(real_item)
		await _step()
	_check(game.current_screen == "real" and game.overlay_host.get_child_count() > 0, "r14 real library thread modal opens")
	_check(int(game.save.rpg.xp) == real_xp and RpgSystem.clue_count(game.save, "", content) == real_clues_n and JSON.stringify(game.post_modal_clue_result) == real_res_before, "r14 real library reading never unlocks clues or changes XP")
	_check(_label_contains(game.overlay_host, "Reading only") and _find_button(game.overlay_host, "Open Archive") != null, "r14 real modal keeps Reading only note + Open Archive entry")
	game._modal_close()
	await _step()

	# ---- 7) studio post preview: unread hint -> open post unlocks -> hint flips, old studio intact
	game.save = game._default_save()
	game.save_path = tmp_path
	game.studio_commentary_clue_seen.clear()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	_check(game.current_screen == "studio" and game.studio_post_clue_lbl != null and game.studio_post_clue_lbl.text.contains("Open the thread to find this gate's reading clue"), "r14 studio preview hints unread thread clue before reading")
	var open_b: Button = _find_button(game, "Open thread & comments")
	_check(open_b != null, "r14 studio Open thread & comments button present")
	if open_b != null:
		open_b.pressed.emit()
		await _step()
	var mr5: Dictionary = game.post_modal_clue_result
	_check(game.current_screen == "studio" and bool(mr5.get("new", false)) and str(mr5.get("stage_id", "")) == "askhistorians" and str(mr5.get("clue_id", "")) == "clue_askhistorians_thread", "r14 opening post from studio unlocks askhistorians thread clue")
	_check(int(game.save.rpg.xp) == 8 and _label_contains(game.overlay_host, "✦ New clue · \"The timeline in the thread\"") and _label_contains(game.overlay_host, "Swap \"long ago\" for a real year"), "r14 studio unlock card shows title + voice line, +8 XP")
	_check(game.studio_post_clue_lbl.text.contains("✓ Reading clue found · \"The timeline in the thread\""), "r14 studio preview hint flips to Found while modal open (%s)" % game.studio_post_clue_lbl.text)
	game._modal_close()
	await _step()
	_check(game.overlay_host.get_child_count() == 0 and game.studio_post_clue_lbl.text.contains("✓ Reading clue found"), "r14 closing post modal keeps studio hint updated")
	_check(_find_button(game, "Submit for a score") != null and _find_button(game, "4-step guide") != null and _find_label_prefix(game.screen_host, "GRADING FOCUS · RUBRIC") != null and game.studio_commentary_root != null, "r14 studio old UI + R13 inner-voice strip preserved")
	var xp_s1: int = int(game.save.rpg.xp)
	var open_b2: Button = _find_button(game, "Open thread & comments")
	if open_b2 != null:
		open_b2.pressed.emit()
		await _step()
	var mr6: Dictionary = game.post_modal_clue_result
	_check(not bool(mr6.get("new", true)) and int(game.save.rpg.xp) == xp_s1 and _label_contains(game.overlay_host, "✓ Found · \"The timeline in the thread\""), "r14 reopening post from studio is idempotent (no extra XP)")
	game._modal_close()
	await _step()

	# ---- 8) archive notebook: per-gate clue n/3 + texts, old notebook content preserved
	game.save = game._default_save()
	game.save_path = tmp_path
	game.save["karma"] = 500
	game.save.stats.submissions = 7
	game.save.stats.total_words = 820
	game.save.stats.sum_score = 560
	game.save.mastered_questions = ["h1", "h2"]
	game.save.stages["0"]["attempts"] = 2
	game.save.stages["0"]["best"] = 92
	game.save.stages["0"]["mastered"] = true
	game.save.stages["0"]["last_score"] = 92
	game.save.stages["0"]["last_words"] = 128
	game.save.stages["0"]["last_mode"] = "History Answer"
	game.save.stages["0"]["last_text"] = "Medieval towns were not simply filthy rivers of sewage; they were unevenly regulated."
	game.save.stages["0"]["last_feedback"] = ["Name the date up front, then let the evidence land.", "Add a concession in the second paragraph."]
	game.save.stages["0"]["updated"] = "2026-12-26 15:00"
	game.save.rpg.clues = {
		"clue_askhistorians_npc": true, "clue_askhistorians_spot": true, "clue_askhistorians_thread": true,
		"clue_neutralpolitics_npc": true, "clue_neutralpolitics_thread": true,
		"clue_amitheasshole_npc": true
	}
	# Leaving studio auto-saves the draft (existing behavior); open archive posts once first,
	# then snapshot so the notebook rendering itself is what must stay read-only.
	game.archive_tab = "posts"
	game.refresh_header()
	game.show_screen("archive")
	await _step()
	var nb_snap: String = JSON.stringify(game.save)
	game.archive_tab = "notebook"
	game.refresh_header()
	game.show_screen("archive")
	await _step()
	_check(game.current_screen == "archive" and game.archive_tab == "notebook", "r14 archive notebook tab renders")
	_check(game.archive_notebook_clue_rows.size() == 5 and game.archive_notebook_clue_headers.size() == 5, "r14 notebook builds clue notes for all 5 gates (got %d rows sets)" % game.archive_notebook_clue_rows.size())
	var rows_total: int = 0
	var rows_ok: bool = true
	for sid in camp:
		var stage_id: String = str(sid.get("id", ""))
		var arr: Array = game.archive_notebook_clue_rows.get(stage_id, [])
		rows_total += arr.size()
		if arr.size() != 3:
			rows_ok = false
			continue
		var order_ok: bool = str(arr[0].get("kind", "")) == "npc" and str(arr[1].get("kind", "")) == "spot" and str(arr[2].get("kind", "")) == "thread"
		if not order_ok:
			rows_ok = false
	_check(rows_ok and rows_total == 15, "r14 every gate has 3 clue cells in order Dialogue/Scene/Reading (%d cells)" % rows_total)
	var hdr_ok: bool = true
	var expected: Dictionary = {"askhistorians": "Clues 3/3", "neutralpolitics": "Clues 2/3", "amitheasshole": "Clues 1/3", "explainlikeimfive": "Clues 0/3", "historymemes": "Clues 0/3"}
	for k in expected.keys():
		var hl = game.archive_notebook_clue_headers.get(k)
		if hl == null or hl.text != str(expected[k]):
			hdr_ok = false
	_check(hdr_ok, "r14 per-gate clue headers show 3/3, 2/3, 1/3, 0/3, 0/3")
	_check(_label_contains(game.screen_host, "◆ Clue notes") and _label_contains(game.screen_host, "CLUE NOTES") and _label_contains(game.screen_host, "All found"), "r14 notebook clue section header + All mastered ✓ badge present")
	var stage0_rows: Array = game.archive_notebook_clue_rows.get("askhistorians", [])
	var stage0_texts: bool = stage0_rows.size() == 3
	if stage0_rows.size() == 3:
		for r in stage0_rows:
			if not bool(r.get("found", false)):
				stage0_texts = false
			if _find_label_exact(game.screen_host, str(r.get("title", ""))) == null or not _label_contains(game.screen_host, str(r.get("text", ""))):
				stage0_texts = false
	_check(stage0_texts, "r14 askhistorians 3/3: all 3 found titles + clue texts rendered")
	var stage1_rows: Array = game.archive_notebook_clue_rows.get("neutralpolitics", [])
	var stage1_ok: bool = stage1_rows.size() == 3 and bool(stage1_rows[0].get("found", false)) and not bool(stage1_rows[1].get("found", true)) and bool(stage1_rows[2].get("found", false))
	if stage1_rows.size() == 3:
		var spot_cell = stage1_rows[1].get("cell", null)
		stage1_ok = stage1_ok and spot_cell != null and _label_contains(spot_cell, "Not found yet") and not _label_contains(spot_cell, "Half a poll on the noticeboard") and _label_contains(spot_cell, "Click an investigation hotspot in the Five Gates")
		stage1_ok = stage1_ok and _label_contains(stage1_rows[2].get("cell", null), "The thread isn't about who is loudest")
	_check(stage1_ok, "r14 neutralpolitics 2/3: found texts shown, unfound spot cell hidden as Not found yet + hint (no spoiler)")
	var stage4_rows: Array = game.archive_notebook_clue_rows.get("historymemes", [])
	var stage4_ok: bool = stage4_rows.size() == 3
	if stage4_rows.size() == 3:
		for r in stage4_rows:
			if bool(r.get("found", true)) or not _label_contains(r.get("cell", null), "Not found yet") or not _label_contains(r.get("cell", null), "in the Five Gates") and not _label_contains(r.get("cell", null), "Open this gate's thread"):
				stage4_ok = false
	_check(stage4_ok, "r14 historymemes 0/3: all three cells show Not found yet + kind hint")
	_check(_find_label_exact(game.screen_host, "Clues found") != null or _label_contains(game.screen_host, "Clues found"), "r14 notebook summary row shows Clues found")
	_check(_find_label_exact(game.screen_host, "6 / 15") != null, "r14 notebook summary shows total clues 6 / 15")
	_check(_label_contains(game.screen_host, "Last 92") and _label_contains(game.screen_host, "Submissions") and _label_contains(game.screen_host, "Name the date up front") and _find_button(game.screen_host, "Open stage") != null, "r14 old notebook stats/draft/feedback/Open stage preserved")
	var nb_after: String = JSON.stringify(game.save)
	_check(nb_after == nb_snap, "r14 rendering notebook clue notes does not mutate save")

	# ---- 9) restore
	game.save = keep_save
	game.save_path = keep_path
	game.archive_notebook_clue_rows = {}
	game.archive_notebook_clue_headers = {}
	game.post_modal_clue_result = {}
	game.post_modal_clue_card = null
	game.studio_commentary_clue_seen.clear()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not FileAccess.file_exists(tmp_abs), "r14 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R14 done ----")


func _find_button_any(node: Node, prefix: String) -> Button:
	if node is Button:
		var b: Button = node
		if b.is_visible_in_tree() and b.text.replace("×", "").strip_edges().begins_with(prefix):
			return b
	for c in node.get_children():
		var r: Button = _find_button_any(c, prefix)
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

func _find_label_exact(node: Node, text: String) -> Label:
	if node is Label and node.is_visible_in_tree() and node.text == text:
		return node
	for c in node.get_children():
		var r: Label = _find_label_exact(c, text)
		if r != null:
			return r
	return null

func _label_contains(node: Node, needle: String) -> bool:
	if node is Label and node.is_visible_in_tree() and node.text.contains(needle):
		return true
	for c in node.get_children():
		if _label_contains(c, needle):
			return true
	return false

# ============================================================ R15 thought cabinet tests
func _r15_make_save(game: Node, rules: Dictionary, content: Dictionary, level: int, unlocked: Array, equipped: Array) -> Dictionary:
	var s: Dictionary = game._default_save()
	s["karma"] = 0
	s["coins"] = 0
	s["inspiration"] = 0
	s["badges"] = []
	s["last_day"] = ""
	s["mastered_questions"] = []
	s["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s, rules, content)
	s["rpg"]["level"] = level
	s["rpg"]["xp"] = RpgSystem.total_xp_to_level(level, rules)
	s["rpg"]["rewards_claimed_level"] = level
	s["rpg"]["thoughts_unlocked"] = unlocked.duplicate()
	s["rpg"]["thoughts_equipped"] = equipped.duplicate()
	return s

func _r15_read_disk_save(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(abs_path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _run_r15_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R15 thought cabinet UI + applied thought effects ----")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var keep_save: Dictionary = game.save.duplicate(true)
	var keep_path: String = game.save_path
	var tmp_path: String = "res://.cache/r15_thought_test.json"
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	var all_ids: Array = ["iron_evidence", "warm_rhetoric", "hold_conclusion", "meme_echo", "five_gates_regular", "breath_punctuation", "night_lamp", "unashamed_question"]
	var thoughts: Array = ds.rpg_thoughts()

	# ---- 1) definitions & unlock conditions
	_check(thoughts.size() == 8, "r15 content has 8 thoughts")
	var defs_ok: bool = thoughts.size() == 8 and (content.get("thoughts", []) as Array).size() == 8
	var seen_ids: Array = []
	for td in thoughts:
		if typeof(td) != TYPE_DICTIONARY:
			defs_ok = false
			continue
		seen_ids.append(str(td.get("id", "")))
		for k in ["id", "name", "en", "tagline", "desc", "unlock", "effects", "effect_lines"]:
			if not td.has(k):
				defs_ok = false
		if (td.get("effect_lines", []) as Array).is_empty() or str(td.get("unlock", {}).get("label", "")) == "":
			defs_ok = false
	_check(defs_ok and seen_ids == all_ids, "r15 all 8 thought defs have name/tagline/desc/unlock.label/effects (ids in data order)")
	_check(RpgSystem.thought_slots_for_level(1, rules) == 1 and RpgSystem.thought_slots_for_level(2, rules) == 2 and RpgSystem.thought_slots_for_level(3, rules) == 2 and RpgSystem.thought_slots_for_level(4, rules) == 3, "r15 thought slots by level: Lv1=1, Lv2=2, Lv3=2, Lv4=3")

	var s_l2: Dictionary = _r15_make_save(game, rules, content, 2, [], [])
	var nu_l2: Array = RpgSystem.refresh_thought_unlocks(s_l2, rules, content)
	_check(nu_l2.size() == 2 and nu_l2.has("iron_evidence") and nu_l2.has("night_lamp"), "r15 Lv2 unlock condition unlocks iron_evidence + night_lamp only")
	var s_l3: Dictionary = _r15_make_save(game, rules, content, 3, [], [])
	var nu_l3: Array = RpgSystem.refresh_thought_unlocks(s_l3, rules, content)
	_check(nu_l3.size() == 3 and nu_l3.has("hold_conclusion"), "r15 Lv3 unlock condition adds hold_conclusion")
	var s_all: Dictionary = _r15_make_save(game, rules, content, 4, [], [])
	s_all["badges"] = ["first_reply", "historian", "meme_archivist"]
	s_all["stages"]["0"]["mastered"] = true
	s_all["stages"]["3"]["mastered"] = true
	var nu_all: Array = RpgSystem.refresh_thought_unlocks(s_all, rules, content)
	_check(nu_all.size() == 8 and RpgSystem.thought_equipped(s_all, "warm_rhetoric") == false, "r15 badge + first_clear conditions reach all 8 unlockable thoughts")

	# ---- 2) pure effects & equip/unequip slot enforcement
	var s_eff: Dictionary = _r15_make_save(game, rules, content, 4, all_ids, ["iron_evidence"])
	var mods_ev: Dictionary = RpgSystem.collect_modifiers(s_eff, "evidence", rules, content, {"stage": "askhistorians"})
	_check(int(mods_ev.get("bonus", 0)) == 1 and int(mods_ev.get("total", 0)) == 3 and str((mods_ev.get("breakdown", []) as Array)[1].get("source", "")) == "thought", "r15 blood-thought iron_evidence applies +1 evidence in collect_modifiers")
	s_eff["rpg"]["thoughts_equipped"] = ["hold_conclusion"]
	_check(RpgSystem.collect_modifiers(s_eff, "composure", rules, content).get("total", 0) == 3 and RpgSystem.effect_int(s_eff, "first_fail_inspiration", rules, content) == 1, "r15 hold_conclusion gives composure +1 and first_fail_inspiration=1")
	s_eff["rpg"]["thoughts_equipped"] = ["night_lamp"]
	_check(RpgSystem.hotspot_radius_pct(s_eff, rules, content) == 25, "r15 night_lamp hotspot_radius_pct == 25")
	s_eff["rpg"]["thoughts_equipped"] = ["five_gates_regular"]
	_check(RpgSystem.effect_int(s_eff, "daily_first_case_inspiration", rules, content) == 5, "r15 five_gates_regular daily_first_case_inspiration == 5")
	s_eff["rpg"]["thoughts_equipped"] = ["breath_punctuation"]
	_check(RpgSystem.effect_int(s_eff, "draft_structure_early", rules, content) == 1, "r15 breath_punctuation draft_structure_early == 1")

	# meme_echo stage XP +20% now includes HistoryMemes clues (R15 RpgSystem extension)
	var s_meme: Dictionary = _r15_make_save(game, rules, content, 4, all_ids, ["meme_echo"])
	var xp_before_meme: int = int(s_meme.rpg.xp)
	var dc_meme: Dictionary = RpgSystem.discover_clue(s_meme, "clue_historymemes_npc", rules, content)
	var dc_other: Dictionary = RpgSystem.discover_clue(s_meme, "clue_askhistorians_npc", rules, content)
	_check(int(dc_meme.get("bonus_pct", 0)) == 20 and int(dc_meme.get("xp_gained", 0)) == 9 and int(dc_other.get("bonus_pct", -1)) == 0 and int(dc_other.get("xp_gained", 0)) == 8 and int(s_meme.rpg.xp) == xp_before_meme + 17, "r15 meme_echo: HistoryMemes clue 8 XP +20% -> 9 XP; other gate clue stays 8 XP (delta 17)")
	_check(RpgSystem.bonus_xp_pct(s_meme, "historymemes", rules, content) == 20 and RpgSystem.bonus_xp_pct(s_meme, "askhistorians", rules, content) == 0, "r15 meme_echo stage XP bonus scoped to historymemes")

	# slot enforcement: Lv1 1 slot / Lv4 3 slots / locked rejected / duplicate idempotent
	var s_slot: Dictionary = _r15_make_save(game, rules, content, 1, ["iron_evidence", "night_lamp"], [])
	var eq_a: Dictionary = RpgSystem.equip_thought(s_slot, "iron_evidence", rules, content)
	var eq_b: Dictionary = RpgSystem.equip_thought(s_slot, "night_lamp", rules, content)
	_check(bool(eq_a.get("ok", false)) and not bool(eq_b.get("ok", true)) and str(eq_b.get("reason", "")) == "no_slot", "r15 Lv1 thought slots reject 2nd equip with no_slot")
	_check(RpgSystem.unequip_thought(s_slot, "iron_evidence") and bool(RpgSystem.equip_thought(s_slot, "night_lamp", rules, content).get("ok", false)) and (s_slot.rpg.thoughts_equipped as Array) == ["night_lamp"], "r15 unequip frees slot then equip works (1/1)")
	var s_slot4: Dictionary = _r15_make_save(game, rules, content, 4, all_ids, [])
	var eq3_ok: bool = true
	for tid_e in ["iron_evidence", "warm_rhetoric", "hold_conclusion"]:
		if not bool(RpgSystem.equip_thought(s_slot4, tid_e, rules, content).get("ok", false)):
			eq3_ok = false
	var eq4: Dictionary = RpgSystem.equip_thought(s_slot4, "night_lamp", rules, content)
	_check(eq3_ok and not bool(eq4.get("ok", true)) and str(eq4.get("reason", "")) == "no_slot" and (s_slot4.rpg.thoughts_equipped as Array).size() == 3, "r15 Lv4 allows 3 equipped thoughts and rejects 4th")
	var s_lock: Dictionary = _r15_make_save(game, rules, content, 4, ["iron_evidence"], [])
	var eq_locked: Dictionary = RpgSystem.equip_thought(s_lock, "meme_echo", rules, content)
	_check(not bool(eq_locked.get("ok", true)) and str(eq_locked.get("reason", "")) == "locked", "r15 locked thought cannot be equipped")

	# ---- 3) thought cabinet UI: auto-unlock on open, 8 cards, locked conditions, slots, summary
	var ui_save: Dictionary = _r15_make_save(game, rules, content, 4, [], [])
	ui_save["badges"] = ["first_reply", "historian"]
	ui_save["stages"]["0"]["mastered"] = true
	ui_save["karma"] = 820
	ui_save["coins"] = 46
	ui_save["inspiration"] = 3
	game.save = ui_save
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game.show_thought_cabinet()
	await _step()
	_check(game.thought_panel_open and game.overlay_host.get_child_count() == 1 and game.thought_panel_root != null, "r15 header Thoughts opens thought cabinet overlay")
	_check(game.crpg_world.input_locked and not game.crpg_world.nameplates_enabled, "r15 thought cabinet locks world input + hides nameplates")
	_check(game.thought_cards.size() == 8, "r15 thought cabinet builds 8 thought cards (got %d)" % game.thought_cards.size())
	var names_ok: bool = true
	for td in thoughts:
		if _find_label_exact(game.overlay_host, str(td.get("name", ""))) == null:
			names_ok = false
	_check(names_ok and _find_label_exact(game.overlay_host, "THOUGHT CABINET") != null, "r15 all 8 thought names + THOUGHT CABINET title rendered")
	var unlocked_now: Array = game.save.rpg.thoughts_unlocked
	_check(unlocked_now.size() == 6 and unlocked_now.has("iron_evidence") and unlocked_now.has("warm_rhetoric") and unlocked_now.has("hold_conclusion") and unlocked_now.has("five_gates_regular") and unlocked_now.has("night_lamp") and unlocked_now.has("unashamed_question") and not unlocked_now.has("meme_echo") and not unlocked_now.has("breath_punctuation"), "r15 opening cabinet auto-unlocks 6 eligible thoughts (2 still locked)")
	_check(game.thought_panel_newly_unlocked.size() == 6 and game.toast_label.text.contains("New thought unlocked ×6") and game.toast_label.text.contains("Iron Evidence"), "r15 auto-unlock shows new thought toast")
	var disk1: Dictionary = _r15_read_disk_save(tmp_abs)
	_check((disk1.get("rpg", {}).get("thoughts_unlocked", []) as Array).size() == 6, "r15 auto-unlocked thoughts persisted to disk immediately")
	_check(game.thought_slots_pill_lbl.text == "Slots 0/3" and game.thought_unlocked_pill_lbl.text == "Unlocked 6/8", "r15 header pills show Slots 0/3 + Unlocked 6/8 (got %s / %s)" % [game.thought_slots_pill_lbl.text, game.thought_unlocked_pill_lbl.text])
	_check(game.thought_summary_lbl.text.contains("No thought equipped"), "r15 active effects summary shows empty state before equipping")
	_check(game.thought_slot_widgets.size() == 3 and str(game.thought_slot_widgets[0].title_lbl.text) == "Slot 1 · open" and str(game.thought_slot_widgets[1].title_lbl.text) == "Slot 2 · open" and str(game.thought_slot_widgets[2].title_lbl.text) == "Slot 3 · open", "r15 Lv4 renders 3 opened slot cards")
	_check(str(game.thought_slot_widgets[0].name_lbl.text).contains("Empty slot") and str(game.thought_slot_widgets[2].name_lbl.text).contains("Empty slot"), "r15 all three slot cards show Empty slot before equipping")
	_check(game.thought_cards["meme_echo"].btn.disabled and game.thought_cards["meme_echo"].btn.text == "Locked" and game.thought_cards["meme_echo"].condition_lbl.text == "Unlock condition · Earn the Meme Archivist badge", "r15 locked meme_echo card shows Locked button + exact badge condition")
	_check(game.thought_cards["breath_punctuation"].btn.disabled and game.thought_cards["breath_punctuation"].btn.text == "Locked" and game.thought_cards["breath_punctuation"].condition_lbl.text == "Unlock condition · Master the ELI5 Gate for the first time", "r15 locked breath_punctuation card shows Locked button + exact first_clear condition")
	_check(not game.thought_cards["iron_evidence"].btn.disabled and game.thought_cards["iron_evidence"].btn.text == "Equip" and game.thought_cards["iron_evidence"].condition_lbl == null and game.thought_cards["iron_evidence"].status_lbl.text == "Equip", "r15 unlocked iron_evidence card shows Equip button + Equip pill and no lock condition")
	_check(_label_contains(game.overlay_host, "Pin the material down first, then let the conclusion speak.") and _label_contains(game.overlay_host, "Evidence checks +1") and _label_contains(game.overlay_host, "Coin rewards +10%"), "r15 cards show tagline + effect lines")
	var ui_snap: String = JSON.stringify(game.save)
	game._render_thought_cabinet()
	await _step()
	_check(JSON.stringify(game.save) == ui_snap and game.thought_panel_newly_unlocked.is_empty(), "r15 re-rendering cabinet does not mutate save or re-unlock")

	# ---- 4) equip / slot full / unequip via UI buttons, applied to modifiers + world hotspot radius
	game.thought_cards["iron_evidence"].btn.pressed.emit()
	await _step()
	_check((game.save.rpg.thoughts_equipped as Array) == ["iron_evidence"] and game.thought_slots_pill_lbl.text == "Slots 1/3", "r15 click Equip iron_evidence equips into slot 1/3")
	_check(str(game.thought_slot_widgets[0].name_lbl.text).contains("\"Iron Evidence\"") and game.thought_summary_lbl.text.contains("Evidence checks +1") and game.thought_cards["iron_evidence"].btn.text == "Unequip" and game.thought_cards["iron_evidence"].status_lbl.text == "Equipped", "r15 equipped card flips to Unequip/Equipped; slot 1 + summary show iron_evidence")
	_check(game.toast_label.text.begins_with("Equipped thought \"Iron Evidence\" · slots 1/3"), "r15 equip toast shows thought name + slot (got %s)" % game.toast_label.text)
	_check(int(RpgSystem.collect_modifiers(game.save, "evidence", rules, content, {"stage": "askhistorians"}).get("bonus", 0)) == 1, "r15 equipping via UI applies +1 evidence modifier immediately")
	var disk2: Dictionary = _r15_read_disk_save(tmp_abs)
	_check((disk2.get("rpg", {}).get("thoughts_equipped", []) as Array) == ["iron_evidence"], "r15 equipped thought persisted to disk save")

	game.thought_cards["warm_rhetoric"].btn.pressed.emit()
	await _step()
	_check((game.save.rpg.thoughts_equipped as Array) == ["iron_evidence", "warm_rhetoric"] and game.thought_slots_pill_lbl.text == "Slots 2/3", "r15 click Equip warm_rhetoric fills slot 2/3")
	_check(str(game.thought_slot_widgets[1].name_lbl.text).contains("\"Warm Rhetoric\"") and game.thought_summary_lbl.text.contains("Rhetoric checks +1") and game.thought_summary_lbl.text.contains("Coin rewards +10%"), "r15 slot 2 + summary show warm_rhetoric effects")
	_check(RpgSystem.bonus_coin_pct(game.save, rules, content) == 10 and int(RpgSystem.collect_modifiers(game.save, "rhetoric", rules, content).get("bonus", 0)) == 1, "r15 equip warm_rhetoric applies rhetoric +1 and coin +10%")

	game.thought_cards["night_lamp"].btn.pressed.emit()
	await _step()
	_check((game.save.rpg.thoughts_equipped as Array) == ["iron_evidence", "warm_rhetoric", "night_lamp"] and game.thought_slots_pill_lbl.text == "Slots 3/3", "r15 click Equip night_lamp fills slot 3/3")
	_check(game.thought_summary_lbl.text.contains("Hotspot highlight radius +25%"), "r15 summary lists Hotspot highlight radius +25%")
	_check(abs(game.crpg_world.hotspot_screen_radius - 77.5) < 0.01, "r15 night_lamp widens world hotspot radius 62 -> 77.5 (+25%%)")
	var ring_ok: bool = false
	for hrec in game.crpg_world.hotspots:
		if typeof(hrec) == TYPE_DICTIONARY and hrec.get("ring", null) != null:
			ring_ok = abs(float(hrec["ring"].scale.x) - 1.25) < 0.01
			break
	_check(ring_ok, "r15 night_lamp scales hotspot ring x1.25")
	_check(game.thought_cards["hold_conclusion"].btn.disabled and game.thought_cards["hold_conclusion"].btn.text == "Slots are full" and str(game.thought_cards["hold_conclusion"].hint_lbl.text).contains("Slots full · unequip one first"), "r15 when 3/3 equipped remaining unlocked cards show disabled Slots are full")
	var eq_snap: String = JSON.stringify(game.save.rpg.thoughts_equipped)
	game._thought_equip("hold_conclusion")
	await _step()
	_check(JSON.stringify(game.save.rpg.thoughts_equipped) == eq_snap and game.toast_label.text.contains("Thought slots are full (3/3)"), "r15 equip beyond slots is rejected with thought slots full toast, state unchanged")

	game.thought_cards["iron_evidence"].btn.pressed.emit()
	await _step()
	_check((game.save.rpg.thoughts_equipped as Array) == ["warm_rhetoric", "night_lamp"] and game.thought_slots_pill_lbl.text == "Slots 2/3", "r15 click Unequip iron_evidence frees slot -> 2/3")
	_check(str(game.thought_slot_widgets[0].name_lbl.text).contains("\"Warm Rhetoric\"") and str(game.thought_slot_widgets[2].name_lbl.text).contains("Empty slot") and not game.thought_summary_lbl.text.contains("Evidence checks +1") and game.thought_summary_lbl.text.contains("Coin rewards +10%") and not game.thought_cards["hold_conclusion"].btn.disabled and game.thought_cards["hold_conclusion"].btn.text == "Equip", "r15 unequip removes iron_evidence, frees 1 slot (2/3), updates summary and re-enables Equip on hold_conclusion")
	_check(int(RpgSystem.collect_modifiers(game.save, "evidence", rules, content, {"stage": "askhistorians"}).get("bonus", 0)) == 0 and abs(game.crpg_world.hotspot_screen_radius - 77.5) < 0.01, "r15 unequip removes evidence bonus while night_lamp radius remains")
	_check(game.toast_label.text.begins_with("Unequipped thought \"Iron Evidence\" · slots 2/3"), "r15 unequip toast shows name + slots (got %s)" % game.toast_label.text)
	var disk3: Dictionary = _r15_read_disk_save(tmp_abs)
	_check((disk3.get("rpg", {}).get("thoughts_equipped", []) as Array) == ["warm_rhetoric", "night_lamp"], "r15 unequip persisted to disk save")

	# ---- 5) cabinet <-> character panel switch + close restores world
	var to_char_b: Button = _find_button(game.overlay_host, "Character Sheet")
	_check(to_char_b != null, "r15 thought cabinet has Character Sheet → switch button")
	if to_char_b != null:
		to_char_b.pressed.emit()
		await _step()
	_check(game.char_panel_open and not game.thought_panel_open and game.overlay_host.get_child_count() == 1 and game.char_panel_paper != null, "r15 switching to character panel closes thought cabinet cleanly")
	var char_th_b: Button = _find_button(game.overlay_host, "Thought Cabinet · 2/3")
	_check(char_th_b != null, "r15 character panel footer shows Thought Cabinet · 2/3 button")
	if char_th_b != null:
		char_th_b.pressed.emit()
		await _step()
	_check(game.thought_panel_open and not game.char_panel_open and game.overlay_host.get_child_count() == 1 and (game.save.rpg.thoughts_equipped as Array).size() == 2, "r15 Character Sheet footer button returns to cabinet with equipped state kept")
	game.close_thought_cabinet()
	await _step()
	_check(not game.thought_panel_open and game.overlay_host.get_child_count() == 0 and not game.crpg_world.input_locked and game.crpg_world.nameplates_enabled, "r15 closing cabinet clears overlay + unlocks world + restores nameplates")

	# ---- 6) slots by level UI: Lv1 1 slot + locked slot labels; Lv2 unlocks 2nd slot
	game.save.rpg.level = 1
	game.save.rpg.xp = 0
	game.save.rpg.rewards_claimed_level = 1
	game.save.rpg.thoughts_equipped = []
	game.save.rpg.thoughts_unlocked = ["iron_evidence", "night_lamp", "hold_conclusion"]
	game.show_thought_cabinet()
	await _step()
	_check(game.thought_slots_pill_lbl.text == "Slots 0/1" and len(game.thought_slot_widgets) == 3, "r15 Lv1 cabinet shows Slots 0/1 with 3 slot widgets")
	_check(str(game.thought_slot_widgets[0].title_lbl.text) == "Slot 1 · open" and str(game.thought_slot_widgets[1].title_lbl.text) == "Slot 2 · unlocks at Lv.2" and str(game.thought_slot_widgets[2].title_lbl.text) == "Slot 3 · unlocks at Lv.4" and not bool(game.thought_slot_widgets[1].unlocked) and not bool(game.thought_slot_widgets[2].unlocked), "r15 Lv1 slot strip labels locked slots Slot 2 · unlocks at Lv.2 / Slot 3 · unlocks at Lv.4")
	_check(str(game.thought_slot_widgets[1].name_lbl.text).contains("Not open") and str(game.thought_slot_widgets[2].name_lbl.text).contains("unlocks at Lv.4"), "r15 locked slot cards show Not open + required level")
	game.thought_cards["iron_evidence"].btn.pressed.emit()
	await _step()
	_check(game.thought_slots_pill_lbl.text == "Slots 1/1" and game.thought_cards["night_lamp"].btn.disabled and game.thought_cards["night_lamp"].btn.text == "Slots are full", "r15 Lv1 equipping one thought fills the only slot; other cards disabled Slots are full")
	game.save.rpg.level = 2
	game.save.rpg.xp = 80
	game._render_thought_cabinet()
	await _step()
	_check(game.thought_slots_pill_lbl.text == "Slots 1/2" and str(game.thought_slot_widgets[1].title_lbl.text) == "Slot 2 · open" and str(game.thought_slot_widgets[2].title_lbl.text) == "Slot 3 · unlocks at Lv.4" and not game.thought_cards["night_lamp"].btn.disabled and game.thought_cards["night_lamp"].btn.text == "Equip", "r15 Lv2 opens slot 2 and re-enables Equip on night_lamp")
	game.thought_cards["night_lamp"].btn.pressed.emit()
	await _step()
	_check(game.thought_slots_pill_lbl.text == "Slots 2/2" and str(game.thought_slot_widgets[1].name_lbl.text).contains("\"Night Lamp\""), "r15 Lv2 equipping night_lamp fills slot 2/2")
	game.close_thought_cabinet()
	await _step()

	# ---- 7) submission thought bonuses on a real submit path
	var poor_text: String = "I think the post is very good because it is interesting. Many people say this and I agree with them. It is nice to read."
	var sub_save: Dictionary = _r15_make_save(game, rules, content, 4, ["hold_conclusion", "five_gates_regular"], ["hold_conclusion", "five_gates_regular"])
	sub_save["last_day"] = "2000-01-01"
	game.save = sub_save
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	game.editor_ref.text = poor_text
	game._on_editor_changed()
	await _step()
	game._submit_studio()
	await _step()
	var rec0: Dictionary = game.save.stages["0"]
	_check(int(rec0.get("attempts", 0)) == 1 and int(rec0.get("last_score", 100)) < 85, "r15 poor 25-word submit gets first attempt score < 85 (score=%s)" % str(rec0.get("last_score", "?")))
	# result fields can be checked from save/result dict exposed on game; grab via modal helper result variable
	_check(int(game.save.inspiration) == 6, "r15 hold_conclusion (+1) + five_gates_regular (+5) give +6 inspiration on first submission of the day (got %d)" % int(game.save.inspiration))
	_check(_label_contains(game.overlay_host, "Hold the Verdict · first sub-85 submission on each case refunds 1 inspiration") and _label_contains(game.overlay_host, "Five Gates Regular · first case of the day +5 inspiration"), "r15 result modal shows both thought bonus notes")
	_check(_label_contains(game.overlay_host, "New thought · \"Warm Rhetoric\"") and _find_button(game.overlay_host, "Revise again") != null and _label_contains(game.overlay_host, "Line-by-line suggestions"), "r15 result modal shows newly unlocked thought pill + old feedback/buttons preserved")
	_check(str(game.save.last_day) == game.today_str() and (game.save.rpg.thoughts_unlocked as Array).has("warm_rhetoric"), "r15 first submission updates last_day and unlock refresh adds warm_rhetoric (first_reply badge)")
	game._modal_close()
	await _step()
	game._submit_studio()
	await _step()
	_check(int(game.save.stages["0"].attempts) == 2 and int(game.save.inspiration) == 6, "r15 second submission same day yields no more thought inspiration (stays 6)")
	_check(not _label_contains(game.overlay_host, "Hold the Verdict · first time below 85 per case") and not _label_contains(game.overlay_host, "Five Gates Regular · first case of the day"), "r15 result modal omits thought notes when no bonus applies")
	game._modal_close()
	await _step()
	game.save.last_day = "2000-01-02"
	game._submit_studio()
	await _step()
	_check(int(game.save.stages["0"].attempts) == 3 and int(game.save.inspiration) == 11 and _label_contains(game.overlay_host, "Five Gates Regular · first case of the day +5 inspiration") and not _label_contains(game.overlay_host, "Hold the Verdict · first time below 85 per case"), "r15 next day first submission gets five_gates +5 only (6 -> 11), not hold_conclusion repeat")
	game._modal_close()
	await _step()

	# no thought equipped -> no submission bonuses at all
	var sub_plain: Dictionary = _r15_make_save(game, rules, content, 4, [], [])
	sub_plain["last_day"] = "2000-01-01"
	game.save = sub_plain
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	game.editor_ref.text = poor_text
	game._on_editor_changed()
	game._submit_studio()
	await _step()
	_check(int(game.save.inspiration) == 0 and int(game.save.stages["0"].last_score) < 85 and not _label_contains(game.overlay_host, "✦ Thought ·"), "r15 without equipped thoughts submission grants 0 thought inspiration and no Thought note")
	game._modal_close()
	await _step()

	# ---- 8) studio commentary: breath_punctuation makes structure remark arrive earlier (same checks)
	var short_text: String = "Cities were crowded but guilds kept streets cleaner than we think today."
	var s_plain_c: Dictionary = _r15_make_save(game, rules, content, 4, all_ids, [])
	var s_breath_c: Dictionary = _r15_make_save(game, rules, content, 4, all_ids, ["breath_punctuation"])
	var sc_script = load("res://scripts/StudioCommentary.gd")
	var c_plain: Array = sc_script.build(s_plain_c, content, "askhistorians", "askhistorians", "History Answer", short_text)
	var c_breath: Array = sc_script.build(s_breath_c, content, "askhistorians", "askhistorians", "History Answer", short_text)
	var plain_idx: int = -1
	for i_p in range(c_plain.size()):
		if str(c_plain[i_p].get("issue_key", "")) == "structure":
			plain_idx = i_p
	var breath_idx: int = -1
	var breath_ent: Dictionary = {}
	for i_b in range(c_breath.size()):
		if str(c_breath[i_b].get("issue_key", "")) == "structure":
			breath_idx = i_b
			breath_ent = c_breath[i_b]
	_check(plain_idx >= 2 and breath_idx == 0 and str(breath_ent.get("thought_bonus", "")) == "breath_punctuation", "r15 breath_punctuation surfaces structure remark earlier: 12-word draft moves structure from #%d to #%d with thought_bonus tag" % [plain_idx + 1, breath_idx + 1])
	game.save = s_breath_c
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	game.editor_ref.text = short_text
	game._on_editor_changed()
	await _step()
	_check(game.studio_commentary_root != null and _label_contains(game.studio_commentary_box, "Thought · Structure early"), "r15 studio inner-voice strip tags early structure remark Thought · Structure early")
	game.show_screen("adventure", {"fresh": true})
	await _step()

	# ---- 9) check modal: iron_evidence modifier + unashamed_question white-fail inspiration
	var chk_save: Dictionary = _r15_make_save(game, rules, content, 4, ["iron_evidence", "unashamed_question"], ["iron_evidence", "unashamed_question"])
	game.save = chk_save
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game._crpg_start_clue_check("clue_askhistorians_npc", "npc")
	await _step()
	_check(game.crpg_check_active and _label_contains(game.overlay_host, "2d6 + 3  ≥  difficulty 8") and _label_contains(game.overlay_host, "Extra modifiers · Iron Evidence +1 (Thought)"), "r15 check modal applies iron_evidence: 2d6 + 3 vs 8 with Extra modifiers · Iron Evidence +1 (thought)")
	var chk_res: Dictionary = game._crpg_roll_check(false, [1, 2])
	await _step()
	_check(not bool(chk_res.get("success", true)) and int(chk_res.get("total", 0)) == 6 and int(chk_res.get("inspiration_gained", 0)) == 2 and int(game.save.inspiration) == 2, "r15 unashamed_question white failure 1+2+3=6<8 grants +2 inspiration")
	_check(_label_contains(game.overlay_host, "Consolation: +2 inspiration.") and _label_contains(game.overlay_host, "A failed white check can be retried"), "r15 failed check modal shows Consolation: +2 inspiration + retry copy")
	game._modal_close()
	await _step()

	# ---- 10) quest reward coin +10% (small reward rounds up to at least +1 墨币)
	var coin_save: Dictionary = _r15_make_save(game, rules, content, 4, ["warm_rhetoric"], ["warm_rhetoric"])
	coin_save["stages"]["0"]["mastered"] = true
	coin_save["coins"] = 0
	game.save = coin_save
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game._crpg_claim_quest(0)
	await _step()
	_check(int(game.save.coins) == 9 and _label_contains(game.crpg_reward_box, "+9 coins (incl. Thoughts +1)"), "r15 warm_rhetoric quest reward 8 -> 9 coins (+1) and reward banner shows incl. thought +1")
	_check(int(game.save.karma) == 15 and int(game.save.xp) == 25 and _label_contains(game.crpg_reward_box, "+15 Karma") and _label_contains(game.crpg_reward_box, "+25 inspiration"), "r15 quest reward keeps old +15 Karma / +25 inspiration alongside thought coin bonus")

	# ---- 11) restore
	game._modal_close()
	game._crpg_close_dialogue()
	game.close_thought_cabinet()
	game.close_character_panel()
	game.save = keep_save
	game.save_path = keep_path
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not game.thought_panel_open and not game.char_panel_open and not FileAccess.file_exists(tmp_abs), "r15 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R15 done ----")

func _r16_make_save(game: Node, rules: Dictionary, content: Dictionary, camp: Array) -> Dictionary:
	var s: Dictionary = game._default_save()
	var h1: String = str(camp[0]["threads"][0])
	var h2: String = str(camp[0]["threads"][1])
	var e1: String = str(camp[3]["threads"][0])
	var n1: String = str(camp[1]["threads"][0])
	s["karma"] = 500
	s["coins"] = 10
	s["inspiration"] = 2
	s["xp"] = 0
	s["badges"] = ["first_reply", "historian", "diplomat", "karma100"]
	s["stats"] = {"submissions": 1, "total_words": 160, "warnings": 0, "sum_score": 92}
	s["mastered_questions"] = [h1]
	s["read_posts"] = [h1, h2, e1]
	s["question_progress"] = {
		h1: {"best": 92, "attempts": 1, "last_score": 92},
		h2: {"best": 90, "attempts": 1, "last_score": 90},
		e1: {"best": 70, "attempts": 1, "last_score": 70}
	}
	s["stages"]["0"]["mastered"] = true
	s["stages"]["0"]["best"] = 92
	s["stages"]["0"]["attempts"] = 1
	s["stages"]["0"]["task_id"] = h1
	s["stages"]["1"]["mastered"] = true
	s["stages"]["1"]["best"] = 90
	s["stages"]["1"]["attempts"] = 1
	s["stages"]["1"]["task_id"] = h2
	s["crpg"] = {"met": ["npc_historian"], "claimed": {"1": true}, "pages": {}}
	s["rpg"] = RpgSystem.default_rpg(rules)
	s["rpg"]["level"] = 1
	s["rpg"]["xp"] = 60
	s["rpg"]["rewards_claimed_level"] = 1
	s["rpg"]["skill_points"] = 0
	s["rpg"]["attr_points"] = 0
	s["rpg"]["reputation"] = {"askhistorians": 30, "neutralpolitics": 55}
	s["rpg"]["thoughts_unlocked"] = []
	s["rpg"]["thoughts_equipped"] = []
	var cl: Array = RpgSystem.clues_for_stage("askhistorians", content)
	var cmap: Dictionary = {}
	for i in range(mini(2, cl.size())):
		cmap[str(cl[i].get("id", ""))] = true
	s["rpg"]["clues"] = cmap
	return s

func _run_r16_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R16 casebook + 5 reputation bars + XP/level rewards ----")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var camp: Array = ds.campaign()
	var keep_save: Dictionary = game.save.duplicate(true)
	var keep_path: String = game.save_path
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/smoke_r16_save.json")
	var tmp_path: String = "res://.cache/smoke_r16_save.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.cache"))
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	var h1: String = str(camp[0]["threads"][0])
	var h2: String = str(camp[0]["threads"][1])
	var h3: String = str(camp[0]["threads"][2])
	var h4: String = str(camp[0]["threads"][3])
	var e1: String = str(camp[3]["threads"][0])
	var n1: String = str(camp[1]["threads"][0])
	var forged: Dictionary = _r16_make_save(game, rules, content, camp)

	# ---- 1) pure casebook data: 5 gates x 4 questions, all 5 statuses, clues/best/read fields
	var data: Dictionary = RpgSystem.casebook_data(forged, rules, content, camp)
	var gates: Array = data.get("gates", [])
	var totals: Dictionary = data.get("totals", {})
	_check(gates.size() == 5 and int(totals.get("questions", 0)) == 20, "r16 casebook data spans 5 gates x 4 questions = 20 (got %d gates / %d questions)" % [gates.size(), int(totals.get("questions", 0))])
	var all_four: bool = true
	for g0 in gates:
		if (g0.get("questions", []) as Array).size() != 4:
			all_four = false
	_check(all_four, "r16 every gate lists exactly 4 questions")
	_check(str(gates[0].get("status", "")) == "ready" and str(gates[0].get("status_label", "")) == "Reward ready", "r16 mastered+unclaimed gate 0 = Reward ready")
	_check(str(gates[1].get("status", "")) == "claimed" and str(gates[1].get("status_label", "")) == "Claimed", "r16 claimed gate 1 = Claimed")
	_check(str(gates[2].get("status", "")) == "unread" and str(gates[3].get("status", "")) == "active" and str(gates[4].get("status", "")) == "unread", "r16 gates 2/4 unread, gate 3 active (read post)")
	_check(str(gates[0].get("clues_text", "")) == "Clues 2/3" and bool(gates[0].get("clue_complete", true)) == false and int(gates[0].get("clues_found", 0)) == 2, "r16 gate 0 clue count 2/3 propagated")
	_check(int(gates[0].get("rep", -1)) == 30 and str(gates[0].get("rep_tier", "")) != "" and int(gates[1].get("rep", -1)) == 55, "r16 pure data carries 5-gate reputation values + tier labels")
	var q0: Array = gates[0].get("questions", [])
	_check(str(q0[0].get("status_label", "")) == "Mastered" and bool(q0[0].get("mastered", false)) and bool(q0[0].get("read", false)), "r16 q1 (h1) = Mastered + Read")
	_check(str(q0[1].get("status_label", "")) == "Reward ready" and int(q0[1].get("best", 0)) == 90, "r16 q2 (h2) inherits gate Reward ready + best 90")
	_check(str(q0[2].get("status_label", "")) == "Reward ready" and str(q0[2].get("best_text", "")) == "Best —" and str(q0[2].get("best", 0)) == "0", "r16 q3 in mastered gate inherits Reward ready and shows Best —")
	_check(str(gates[2]["questions"][0].get("status_label", "")) == "Unread" and str(gates[2]["questions"][0].get("best_text", "")) == "Best —" and str(gates[2]["questions"][0].get("read_label", "")) == "Unread", "r16 unread gate question shows Unread + Best —")
	_check(str(q0[0].get("clues_text", "")) == "Clues 2/3" and str(q0[0].get("best_text", "")) == "Best 92" and str(q0[0].get("read_label", "")) == "Read", "r16 q1 fields = Read · Clues 2/3 · Best 92")
	_check(str(gates[1]["questions"][0].get("status_label", "")) == "Claimed" and str(gates[3]["questions"][0].get("status_label", "")) == "In progress" and str(gates[2]["questions"][0].get("status_label", "")) == "Unread", "r16 remaining statuses Claimed / In progress / Unread present")
	var labels_seen: Dictionary = {}
	for gg in gates:
		labels_seen[str(gg.get("status_label", ""))] = true
		for qq in gg.get("questions", []):
			labels_seen[str(qq.get("status_label", ""))] = true
	_check(labels_seen.has("Unread") and labels_seen.has("In progress") and labels_seen.has("Reward ready") and labels_seen.has("Claimed") and labels_seen.has("Mastered"), "r16 all five required statuses appear in casebook data")
	# locked gate: questions stay unread even if the post was read
	var locked_s: Dictionary = forged.duplicate(true)
	locked_s["karma"] = 0
	var data_lock: Dictionary = RpgSystem.casebook_data(locked_s, rules, content, camp)
	_check(not bool(data_lock["gates"][3].get("unlocked", true)) and str(data_lock["gates"][3].get("status_label", "")) == "Locked" and str(data_lock["gates"][3]["questions"][0].get("status_label", "")) == "Unread", "r16 locked gate shows Locked and its read post stays Unread in casebook")
	# progress helpers + legacy normalization
	var prog_s: Dictionary = game._default_save()
	prog_s.erase("read_posts")
	prog_s.erase("question_progress")
	RpgSystem.normalize_casebook_progress(prog_s)
	_check(prog_s.get("read_posts", null) is Array and prog_s.get("question_progress", null) is Dictionary, "r16 normalize adds read_posts + question_progress to legacy saves")
	_check(RpgSystem.mark_post_read(prog_s, "p_new") and not RpgSystem.mark_post_read(prog_s, "p_new") and RpgSystem.post_is_read(prog_s, "p_new"), "r16 mark_post_read is idempotent")
	RpgSystem.record_question_progress(prog_s, "p_new", 70, "2026-12-26")
	var qpr: Dictionary = RpgSystem.record_question_progress(prog_s, "p_new", 60, "2026-12-26")
	_check(int(qpr.get("attempts", 0)) == 2 and int(qpr.get("best", 0)) == 70 and int(qpr.get("last_score", 0)) == 60, "r16 record_question_progress tracks attempts and keeps best")

	# ---- 2) casebook UI: HUD entry + panel layout + 20 widgets + 5 rep bars + statuses + switching
	game.save = forged.duplicate(true)
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	_check(game.crpg_casebook_open_btn != null and game.crpg_casebook_open_btn.text == "Expand ▸" and game.crpg_casebook_open_btn.tooltip_text.contains("Casebook"), "r16 HUD tracker has Casebook Expand ▸ button")
	_check(_label_contains(game.crpg_hud_root, "Casebook") and game.crpg_pages_lbl != null and game.crpg_pages_lbl.text.begins_with("Clues "), "r16 adventure handbook header renamed Casebook, clue counter kept")
	game.crpg_casebook_open_btn.pressed.emit()
	await _step()
	_check(game.casebook_panel_open and game.overlay_host.get_child_count() == 1 and game.casebook_panel_paper != null, "r16 clicking HUD Expand opens casebook paper panel")
	_check(bool(game.crpg_world.input_locked) and not game.crpg_world.nameplates_enabled, "r16 casebook locks world input + hides nameplates")
	var vs: Vector2 = game.get_viewport().get_visible_rect().size
	var pr: Rect2 = game.casebook_panel_paper.get_global_rect()
	_check(pr.size.x <= vs.x and pr.size.y <= vs.y and pr.position.x >= -0.5 and pr.position.y >= 60.0 and pr.end.x <= vs.x + 0.5 and pr.end.y <= vs.y + 0.5, "r16 casebook paper fits inside viewport below header (rect=%s / viewport=%s)" % [str(pr), str(vs)])
	_check(_find_label_exact(game.overlay_host, "CASEBOOK") != null and _find_label_exact(game.overlay_host, "Read 3/20") != null and _find_label_exact(game.overlay_host, "Mastered 1/20") != null and _find_label_exact(game.overlay_host, "Reward ready 1") != null and _find_label_exact(game.overlay_host, "Claimed 1") != null and _find_label_exact(game.overlay_host, "Clues 2/15") != null and _find_label_exact(game.overlay_host, "Level Lv.1") != null, "r16 header pills show totals Read 3/20 Mastered 1/20 Reward ready 1 Claimed 1 Clues 2/15 Lv.1")
	_check(game.casebook_gate_cards.size() == 5 and game.casebook_question_widgets.size() == 20 and game.casebook_rep_rows.size() == 5, "r16 panel builds 5 gate cards, 20 question widgets, 5 reputation bars")
	_check(str(game.casebook_gate_cards["askhistorians"].status_lbl.text) == "Reward ready" and str(game.casebook_gate_cards["neutralpolitics"].status_lbl.text) == "Claimed" and str(game.casebook_gate_cards["amitheasshole"].status_lbl.text) == "Unread" and str(game.casebook_gate_cards["explainlikeimfive"].status_lbl.text) == "In progress", "r16 gate headers show Reward ready/Claimed/Unread/In progress")
	_check(str(game.casebook_question_widgets[h1].status_lbl.text) == "Mastered" and str(game.casebook_question_widgets[h2].status_lbl.text) == "Reward ready" and str(game.casebook_question_widgets[e1].status_lbl.text) == "In progress" and str(game.casebook_question_widgets[n1].status_lbl.text) == "Claimed", "r16 question rows show Mastered/Reward ready/In progress/Claimed")
	var saw_unread: bool = false
	for wid in game.casebook_question_widgets.values():
		if str(wid.status_lbl.text) == "Unread":
			saw_unread = true
	_check(saw_unread and _label_contains(game.overlay_host, "Unread") and _label_contains(game.overlay_host, "In progress") and _label_contains(game.overlay_host, "Reward ready") and _label_contains(game.overlay_host, "Claimed") and _label_contains(game.overlay_host, "Mastered"), "r16 rendered panel visibly contains all five status words")
	_check(str(game.casebook_question_widgets[h1].meta_lbl.text) == "Read · Clues 2/3 · Best 92" and str(game.casebook_question_widgets[h3].meta_lbl.text) == "Unread · Clues 2/3 · Best —", "r16 row meta lines show Read/Unread · Clues n/3 · Best")
	_check(str(game.casebook_gate_cards["askhistorians"].clues_text) == "Clues 2/3" and str(game.casebook_question_widgets[h1].clues_text) == "Clues 2/3", "r16 clues n/3 rendered at gate + question level")
	_check(abs(float(game.casebook_rep_rows["askhistorians"].bar.value) - 30.0) < 0.01 and str(game.casebook_rep_rows["askhistorians"].value_lbl.text) == "30" and str(game.casebook_rep_rows["askhistorians"].tier_lbl.text) != "" and abs(float(game.casebook_rep_rows["neutralpolitics"].bar.value) - 55.0) < 0.01, "r16 5 reputation bars show values 30/55 + tier label")
	_check(game.casebook_rep_rows.has("askhistorians") and game.casebook_rep_rows.has("neutralpolitics") and game.casebook_rep_rows.has("amitheasshole") and game.casebook_rep_rows.has("explainlikeimfive") and game.casebook_rep_rows.has("historymemes"), "r16 all 5 community reputation bars exist")
	_check(_find_button(game.overlay_host, "Close") != null and _find_button(game.overlay_host, "Character Sheet") != null and _find_button(game.overlay_host, "Thought Cabinet") != null and game.casebook_close_btn != null and game.casebook_char_btn != null and game.casebook_thought_btn != null, "r16 casebook footer has Character Sheet → / Thought Cabinet → / Close ×")
	# footer switches
	game.casebook_char_btn.pressed.emit()
	await _step()
	_check(game.char_panel_open and not game.casebook_panel_open and game.overlay_host.get_child_count() == 1 and game.char_rep_rows.size() == 5, "r16 casebook Character Sheet → switch opens character panel with 5 reputation rows")
	game.close_character_panel()
	await _step()
	game.show_casebook_panel()
	await _step()
	game.casebook_thought_btn.pressed.emit()
	await _step()
	_check(game.thought_panel_open and not game.casebook_panel_open and game.overlay_host.get_child_count() == 1, "r16 casebook Thought Cabinet → switch opens thought cabinet")
	game.close_thought_cabinet()
	await _step()
	game.show_casebook_panel()
	await _step()
	game.casebook_close_btn.pressed.emit()
	await _step()
	_check(not game.casebook_panel_open and game.overlay_host.get_child_count() == 0 and not game.crpg_world.input_locked and game.crpg_world.nameplates_enabled, "r16 Close × clears overlay + unlocks world + restores nameplates")
	# click a question -> deep-link to studio; locked gate rejects
	game.show_casebook_panel()
	await _step()
	game._casebook_open_question(0, 1)
	await _step()
	_check(game.current_screen == "studio" and game.active_stage_idx == 0 and game.studio_thread_idx == 1 and not game.casebook_panel_open, "r16 clicking casebook question opens studio at stage 0 thread 1")
	game.show_screen("adventure", {"fresh": true})
	await _step()
	game.save["karma"] = 0
	game._casebook_open_question(3, 0)
	await _step()
	_check(game.current_screen == "adventure" and game.toast_label.text.contains("isn't unlocked yet"), "r16 clicking a locked gate question is rejected with Not unlocked yet toast")

	# ---- 3) _grant_level_rewards(): Lv1->Lv2 grant skill point / coins / inspiration / thought slot, idempotent
	var s_lv: Dictionary = game._default_save()
	s_lv["coins"] = 10
	s_lv["inspiration"] = 2
	s_lv["rpg"]["level"] = 1
	s_lv["rpg"]["xp"] = 75
	s_lv["rpg"]["rewards_claimed_level"] = 1
	s_lv["rpg"]["skill_points"] = 0
	s_lv["rpg"]["thoughts_unlocked"] = []
	game.save = s_lv
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	await _step()
	var rep_lv2: Dictionary = game._award_rpg_xp(10, "", "smoke_lv2")
	var grant_lv2: Dictionary = game._grant_level_rewards(rep_lv2)
	_check(int(game.save.rpg.xp) == 85 and int(game.save.rpg.level) == 2 and int(game.save.rpg.rewards_claimed_level) == 2, "r16 _grant_level_rewards Lv1 75+10 -> Lv2 xp85, rewards claimed Lv2")
	_check(bool(grant_lv2.ok) and int(grant_lv2.new_level) == 2 and int(grant_lv2.skill_points) == 1 and int(grant_lv2.coins) == 5 and int(grant_lv2.inspiration) == 1, "r16 Lv2 grant reports +1 skill point / +5 coins / +1 inspiration")
	_check(int(game.save.rpg.skill_points) == 1 and int(game.save.coins) == 15 and int(game.save.inspiration) == 3 and str(grant_lv2.summary).contains("Skill points +1") and str(grant_lv2.summary).contains("Coins +5") and str(grant_lv2.summary).contains("Inspiration +1") and str(grant_lv2.summary).contains("2 thought slot(s)"), "r16 Lv2 rewards applied to save + summary includes 2 thought slot(s) (%s)" % str(grant_lv2.summary))
	_check(RpgSystem.thought_slots_for_level(2, rules) == 2 and RpgSystem.thought_slots_unlocked(game.save, rules) == 2 and (grant_lv2.thoughts_unlocked as Array).has("iron_evidence") and (grant_lv2.thoughts_unlocked as Array).has("night_lamp"), "r16 Lv2 unlocks second thought slot + iron_evidence/night_lamp via grant")
	var snap_lv: String = JSON.stringify(game.save)
	var grant_again: Dictionary = game._grant_level_rewards()
	_check(not bool(grant_again.ok) and JSON.stringify(game.save) == snap_lv, "r16 calling _grant_level_rewards() again is idempotent (no double grant)")
	# Lv3 -> Lv4 grants attr point + third thought slot
	var s_lv4: Dictionary = game._default_save()
	s_lv4["coins"] = 50
	s_lv4["inspiration"] = 5
	s_lv4["rpg"]["level"] = 3
	s_lv4["rpg"]["xp"] = 350
	s_lv4["rpg"]["rewards_claimed_level"] = 3
	s_lv4["rpg"]["thoughts_unlocked"] = []
	game.save = s_lv4
	game.refresh_header()
	var rep_lv4: Dictionary = game._award_rpg_xp(10, "", "smoke_lv4")
	var grant_lv4: Dictionary = game._grant_level_rewards(rep_lv4)
	_check(int(game.save.rpg.level) == 4 and int(game.save.rpg.attr_points) == 1 and int(game.save.rpg.skill_points) == 1 and int(game.save.coins) == 55 and RpgSystem.thought_slots_unlocked(game.save, rules) == 3, "r16 Lv4 grant applies +1 attr point +1 skill point +5 coins + third thought slot")
	_check(str(grant_lv4.summary).contains("Attribute points +1") and str(grant_lv4.summary).contains("3 thought slot(s)"), "r16 Lv4 summary contains +1 attribute point + 3 thought slot(s) (%s)" % str(grant_lv4.summary))

	# ---- 4) submission pipeline: first submit (XP+mastery+rep+badges+level) then retry (+5, no double mastery)
	var s_sub: Dictionary = game._default_save()
	s_sub["last_day"] = "2000-01-01"
	s_sub["karma"] = 0
	s_sub["coins"] = 0
	s_sub["xp"] = 0
	s_sub["inspiration"] = 0
	s_sub["badges"] = []
	s_sub["mastered_questions"] = []
	s_sub["read_posts"] = []
	s_sub["question_progress"] = {}
	game.save = s_sub
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	game._demo_fill_text()
	await _step()
	game._submit_studio()
	await _step()
	var res1: Dictionary = game.last_submit_result
	var score1: int = int(res1.get("score", 0))
	_check(score1 >= 85 and bool(game.save.stages["0"].mastered), "r16 demo submission masters stage 0 (score %d)" % score1)
	_check((game.save.mastered_questions as Array).has(h1) and (game.save.read_posts as Array).has(h1) and int(game.save.question_progress[h1].best) == score1 and int(game.save.question_progress[h1].attempts) == 1, "r16 submit records per-question best/attempts + mastered + read")
	var base_xp1: int = RpgSystem.xp_for_submission(score1, true, true, rules)
	_check(int(res1.get("rpg_xp_base", -1)) == base_xp1 and int(res1.get("rpg_xp_gained", -1)) == base_xp1 + 50, "r16 first submit RPG XP = base %d + 2 new badges x25 = %d (got %d)" % [base_xp1, base_xp1 + 50, int(res1.get("rpg_xp_gained", -1))])
	var exp_lv1: int = RpgSystem.level_for_xp(base_xp1 + 50, rules)
	_check(int(game.save.rpg.xp) == base_xp1 + 50 and int(game.save.rpg.level) == exp_lv1 and exp_lv1 >= 2 and int(game.save.rpg.rewards_claimed_level) == exp_lv1, "r16 submission XP drives RPG level up to Lv%d and claims rewards" % exp_lv1)
	_check(int(game.save.rpg.skill_points) >= 1 and int(game.save.coins) == int(res1.get("coins", 0)) + 5 and int(game.save.inspiration) == 1, "r16 Lv2 level rewards add +1 skill point / +5 coins / +1 inspiration on submit")
	_check(int(game.save.rpg.reputation.get("askhistorians", 0)) == 5 and int(res1.get("rep_gain", 0)) == 5, "r16 first mastery adds +5 AskHistorians reputation")
	var grant1: Dictionary = res1.get("level_grant", {})
	_check(bool(grant1.get("ok", false)) and _label_contains(game.overlay_host, "Level up: Lv.%d" % exp_lv1) and _label_contains(game.overlay_host, "Lv.%d reward · " % exp_lv1) and _label_contains(game.overlay_host, "+5 reputation · AskHistorians") and _label_contains(game.overlay_host, "+%d XP" % int(res1.get("rpg_xp_gained", 0))), "r16 result modal shows +XP / +5 reputation / Level up Lv.%d / reward line" % exp_lv1)
	_check(int(res1.get("karma", 0)) > 0 and int(res1.get("xp", 0)) > 0 and int(res1.get("coins", 0)) > 0 and _label_contains(game.overlay_host, "+%d Karma" % int(res1.get("karma", 0))) and _label_contains(game.overlay_host, "+%d XP" % int(res1.get("xp", 0))), "r16 legacy +Karma/+XP/+feathers pills preserved alongside RPG row")
	game._modal_close()
	await _step()
	var xp_before_retry: int = int(game.save.rpg.xp)
	var rep_before_retry: int = RpgSystem.get_reputation(game.save, "askhistorians")
	game._demo_fill_text()
	await _step()
	game._submit_studio()
	await _step()
	var res2: Dictionary = game.last_submit_result
	_check(int(res2.get("rpg_xp_base", -1)) == 5 and int(res2.get("rpg_xp_gained", -1)) == 5 and int(game.save.rpg.xp) == xp_before_retry + 5, "r16 retry submit awards +5 RPG XP only (got +%d)" % (int(game.save.rpg.xp) - xp_before_retry))
	_check(int(game.save.question_progress[h1].attempts) == 2 and int(game.save.question_progress[h1].best) == score1 and RpgSystem.get_reputation(game.save, "askhistorians") == rep_before_retry and int(res2.get("rep_gain", 0)) == 0, "r16 retry keeps best, no duplicate mastery reputation")
	_check(not _label_contains(game.overlay_host, "Level up Lv.") and _label_contains(game.overlay_host, "+5 XP"), "r16 retry result modal omits Level up pill and shows +5 XP")
	game._modal_close()
	await _step()

	# ---- 5) meet NPC +5 & pickup page +5 XP sources wired through RPG XP pipeline
	var s_rw: Dictionary = game._default_save()
	s_rw["badges"] = ["first_reply", "historian", "diplomat", "karma100"]
	s_rw["stats"] = {"submissions": 1, "total_words": 100, "warnings": 0, "sum_score": 90}
	game.save = s_rw
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	await _step()
	game._crpg_open_dialogue("npc_historian", true)
	await _step()
	_check(int(game.save.rpg.xp) == 5 and int(game.save.xp) == 5, "r16 first meet grants +5 RPG XP alongside legacy +5 inspiration (rpg=%d)" % int(game.save.rpg.xp))
	game._crpg_close_dialogue()
	await _step()
	game._on_crpg_pickup("page_1")
	await _step()
	_check(int(game.save.rpg.xp) == 10 and int(game.save.xp) == 9, "r16 pickup page_1 grants +5 RPG XP (total 10) alongside legacy +4 inspiration (total 9)")
	var page_xp_snap: int = int(game.save.rpg.xp)
	game._on_crpg_pickup("page_1")
	await _step()
	_check(int(game.save.rpg.xp) == page_xp_snap, "r16 duplicate pickup gives no extra RPG XP")

	# ---- 6) claim quest: +10 声望 +25 RPG XP -> Lv2 grant, banner pills, idempotent
	var s_claim: Dictionary = _r16_make_save(game, rules, content, camp)
	s_claim["crpg"] = {"met": ["npc_historian"], "claimed": {"1": true}, "pages": {}}
	s_claim["stages"]["1"]["mastered"] = true
	game.save = s_claim
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game._crpg_claim_quest(0)
	await _step()
	_check(bool(game.save.crpg.claimed.get("0", false)) and int(RpgSystem.get_reputation(game.save, "askhistorians")) == 40, "r16 claim quest adds +10 AskHistorians reputation (30 -> 40)")
	_check(int(game.save.rpg.xp) == 85 and int(game.save.rpg.level) == 2 and int(game.save.rpg.rewards_claimed_level) == 2, "r16 claim +25 RPG XP (60 -> 85) levels Lv1 -> Lv2 and claims rewards")
	_check(int(game.save.coins) == 23 and int(game.save.inspiration) == 3 and int(game.save.rpg.skill_points) == 1 and int(game.save.xp) == 25 and int(game.save.karma) == 515, "r16 claim keeps legacy +15 Karma/+8 coins/+25 inspiration and adds Lv2 +5 coins/+1 inspiration (coins=23 insp=3)")
	_check(_label_contains(game.crpg_reward_box, "+10 reputation · AskHistorians") and _label_contains(game.crpg_reward_box, "+25 XP") and _label_contains(game.crpg_reward_box, "Level up: Lv.2") and _label_contains(game.crpg_reward_box, "2 thought slot(s)"), "r16 reward banner shows +10 reputation / +25 XP / Level up: Lv.2 / Lv2 reward summary")
	_check(game.toast_label.visible and game.toast_label.text.begins_with("Level up! Lv.2"), "r16 level-up toast visible (got %s)" % game.toast_label.text)
	_check(RpgSystem.thought_slots_unlocked(game.save, rules) == 2 and (game.save.rpg.thoughts_unlocked as Array).has("iron_evidence") and (game.save.rpg.thoughts_unlocked as Array).has("night_lamp"), "r16 Lv2 claim unlocks 2nd thought slot + iron_evidence/night_lamp thoughts")
	var disk16: Dictionary = _r15_read_disk_save(tmp_abs)
	_check(int(disk16.get("rpg", {}).get("level", 0)) == 2 and int(disk16.get("question_progress", {}).get(h1, {}).get("best", 0)) == 92, "r16 casebook progress + Lv2 persisted to disk")
	var snap_claim: String = JSON.stringify(game.save)
	game._crpg_claim_quest(0)
	await _step()
	_check(JSON.stringify(game.save) == snap_claim, "r16 duplicate claim is rejected (no double XP/reputation/rewards)")

	# ---- 7) restore
	game._modal_close()
	game._crpg_close_dialogue()
	game.close_casebook_panel()
	game.close_character_panel()
	game.close_thought_cabinet()
	game.save = keep_save
	game.save_path = keep_path
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not game.casebook_panel_open and not game.char_panel_open and not game.thought_panel_open and not FileAccess.file_exists(tmp_abs), "r16 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R16 done ----")

func _r17_make_save(game: Node, rules: Dictionary, content: Dictionary, level: int, coins: int, owned: Array, equipped: Array) -> Dictionary:
	var s: Dictionary = game._default_save()
	s["karma"] = 400
	s["coins"] = coins
	s["inspiration"] = 0
	s["xp"] = 0
	s["streak"] = 0
	s["last_day"] = ""
	s["badges"] = []
	s["mastered_questions"] = []
	s["read_posts"] = []
	s["question_progress"] = {}
	s["crpg"] = {"met": [], "claimed": {}, "pages": {}}
	s["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s, rules, content)
	s["rpg"]["level"] = level
	s["rpg"]["xp"] = RpgSystem.total_xp_to_level(level, rules)
	s["rpg"]["rewards_claimed_level"] = level
	s["rpg"]["stationery_owned"] = owned.duplicate()
	s["rpg"]["stationery_equipped"] = {"nib": "", "ink": "", "paper": "", "lamp": ""}
	for iid_v in equipped:
		var idef: Dictionary = RpgSystem.shop_item_def(str(iid_v), content)
		if not idef.is_empty():
			s["rpg"]["stationery_equipped"][str(idef.get("slot", ""))] = str(iid_v)
	return s

func _run_r17_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R17 stationery 4 slots + kiosk shop + effect wiring ----")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var camp: Array = ds.campaign()
	var keep_save: Dictionary = game.save.duplicate(true)
	var keep_path: String = game.save_path
	var tmp_path: String = "res://.cache/smoke_r17_save.json"
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.cache"))
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)

	# ---- 1) pure RpgSystem: slot labels/unlocks, catalog, item states, summary
	var labels: Dictionary = RpgSystem.stationery_slot_labels(rules)
	_check(labels.get("nib", "") == "Nib" and labels.get("ink", "") == "Ink" and labels.get("paper", "") == "Paper" and labels.get("lamp", "") == "Lamp", "r17 slot labels = Nib / Ink / Paper / Lamp")
	_check(RpgSystem.stationery_slot_unlock_level("nib", rules) == 1 and RpgSystem.stationery_slot_unlock_level("ink", rules) == 2 and RpgSystem.stationery_slot_unlock_level("paper", rules) == 3 and RpgSystem.stationery_slot_unlock_level("lamp", rules) == 3, "r17 unlock levels: nib Lv1 / ink Lv2 / paper+lamp Lv3")
	_check(RpgSystem.stationery_items_for_slot("nib", content).size() == 3 and RpgSystem.stationery_items_for_slot("ink", content).size() == 3 and RpgSystem.stationery_items_for_slot("paper", content).size() == 3 and RpgSystem.stationery_items_for_slot("lamp", content).size() == 3, "r17 each slot has 3 shop items (4 x 3 = 12)")
	var s_main: Dictionary = _r17_make_save(game, rules, content, 3, 100, ["nib_brass", "nib_wolf", "ink_archive_waterproof", "paper_archive_grid", "paper_old_blotter", "lamp_kerosene"], ["nib_brass", "ink_archive_waterproof", "paper_archive_grid", "lamp_kerosene"])
	var catalog: Array = RpgSystem.shop_catalog(s_main, rules, content)
	_check(catalog.size() == 12, "r17 shop_catalog returns 12 item states (got %d)" % catalog.size())
	var state_counts: Dictionary = {"equipped": 0, "owned": 0, "buyable": 0, "coins_low": 0, "slot_locked": 0}
	for st_v in catalog:
		var stn: String = str((st_v as Dictionary).get("state", ""))
		state_counts[stn] = int(state_counts.get(stn, 0)) + 1
	_check(int(state_counts["equipped"]) == 4 and int(state_counts["owned"]) == 2 and int(state_counts["buyable"]) == 4 and int(state_counts["coins_low"]) == 2 and int(state_counts["slot_locked"]) == 0, "r17 catalog states: 4 equipped + 2 owned + 4 buyable + 2 coins_low (got %s)" % str(state_counts))
	var st_brass: Dictionary = RpgSystem.stationery_item_state(s_main, "nib_brass", rules, content)
	_check(str(st_brass.get("state", "")) == "equipped" and str(st_brass.get("state_label", "")) == "Equipped" and bool(st_brass.get("can_unequip", false)) and not bool(st_brass.get("can_equip", true)) and not bool(st_brass.get("can_buy", true)), "r17 nib_brass state=equipped / Equipped / can_unequip only")
	var st_wolf: Dictionary = RpgSystem.stationery_item_state(s_main, "nib_wolf", rules, content)
	_check(str(st_wolf.get("state", "")) == "owned" and str(st_wolf.get("state_label", "")) == "Owned" and bool(st_wolf.get("can_equip", false)) and not bool(st_wolf.get("can_buy", true)) and not bool(st_wolf.get("can_unequip", true)), "r17 nib_wolf state=owned / Owned / can_equip only")
	var st_quill: Dictionary = RpgSystem.stationery_item_state(s_main, "nib_quill_old", rules, content)
	_check(str(st_quill.get("state", "")) == "buyable" and str(st_quill.get("state_label", "")) == "Buy" and bool(st_quill.get("can_buy", false)) and int(st_quill.get("price", 0)) == 100 and bool(st_quill.get("affordable", false)) and str(st_quill.get("slot_name", "")) == "Nib" and int(st_quill.get("unlock_level", 0)) == 1, "r17 nib_quill_old state=buyable / Buy / 100 coins / Nib / Lv1")
	var st_ember: Dictionary = RpgSystem.stationery_item_state(s_main, "ink_ember", rules, content)
	_check(str(st_ember.get("state", "")) == "coins_low" and str(st_ember.get("state_label", "")) == "Not enough coins" and not bool(st_ember.get("can_buy", true)) and not bool(st_ember.get("affordable", true)) and int(st_ember.get("price", 0)) == 110, "r17 ink_ember state=coins_low / Not enough coins / price 110")
	var st_mid: Dictionary = RpgSystem.stationery_item_state(s_main, "ink_midnight", rules, content)
	_check(str(st_mid.get("state", "")) == "buyable" and str(st_mid.get("slot", "")) == "ink" and str(st_mid.get("slot_name", "")) == "Ink" and int(st_mid.get("unlock_level", 0)) == 2 and int(st_mid.get("price", 0)) == 70, "r17 ink_midnight slot=ink Ink / Lv2 / 70 coins")
	var s_lv1: Dictionary = _r17_make_save(game, rules, content, 1, 100, [], [])
	var st_lamp1: Dictionary = RpgSystem.stationery_item_state(s_lv1, "lamp_kerosene", rules, content)
	_check(str(st_lamp1.get("state", "")) == "slot_locked" and str(st_lamp1.get("state_label", "")) == "Slot locked" and not bool(st_lamp1.get("can_buy", true)) and not bool(st_lamp1.get("can_equip", true)) and int(st_lamp1.get("unlock_level", 0)) == 3, "r17 Lv1 lamp_kerosene state=slot_locked / Slot locked (unlock Lv3)")
	var s_lv2: Dictionary = _r17_make_save(game, rules, content, 2, 100, [], [])
	var unlock1: Array = RpgSystem.stationery_slots_unlocked(1, rules)
	var unlock2: Array = RpgSystem.stationery_slots_unlocked(2, rules)
	var unlock3: Array = RpgSystem.stationery_slots_unlocked(3, rules)
	_check(unlock1.size() == 1 and str(unlock1[0]) == "nib" and unlock2.size() == 2 and unlock2.has("ink") and unlock3.size() == 4, "r17 stationery_slots_unlocked: Lv1 1 slot / Lv2 2 slots / Lv3 4 slots")
	_check(str(RpgSystem.stationery_item_state(s_lv2, "paper_linen", rules, content).get("state", "")) == "slot_locked", "r17 Lv2 paper_linen stays slot_locked")
	var summ: Dictionary = RpgSystem.stationery_summary(s_main, rules, content)
	_check(int(summ.get("level", 0)) == 3 and int(summ.get("equipped_count", -1)) == 4 and int(summ.get("owned_count", -1)) == 6 and int(summ.get("slot_unlocked_count", -1)) == 4 and int(summ.get("total_items", -1)) == 12 and (summ.get("slots", []) as Array).size() == 4, "r17 stationery_summary: Lv3 / 4 equipped / 6 owned / 4 unlocked / 12 total")
	var slots_arr: Array = summ.get("slots", [])
	var slot_names: Array = []
	for sl_v in slots_arr:
		slot_names.append(str((sl_v as Dictionary).get("slot_name", "")))
	_check(slot_names == ["Nib", "Ink", "Paper", "Lamp"], "r17 summary slots ordered Nib / Ink / Paper / Lamp (got %s)" % str(slot_names))
	_check(str((slots_arr[0] as Dictionary).get("item_name", "")) == "Brass Dip Pen" and ((slots_arr[0] as Dictionary).get("effect_lines", []) as Array).has("Rhetoric checks +1") and str((slots_arr[0] as Dictionary).get("slot", "")) == "nib", "r17 slot 1 shows Brass Dip Pen + Rhetoric checks +1")
	_check(str((slots_arr[2] as Dictionary).get("item_name", "")) == "Archive Grid Paper" and ((slots_arr[2] as Dictionary).get("effect_lines", []) as Array).has("Clue XP +25%") and ((slots_arr[2] as Dictionary).get("effect_lines", []) as Array).has("Evidence checks +1"), "r17 slot 3 shows Archive Grid Paper + Evidence checks +1 / Clue XP +25%")
	var bon_main: Dictionary = summ.get("bonuses", {})
	_check(int(bon_main.get("xp_bonus_pct", -1)) == 0 and int(bon_main.get("coin_bonus_pct", -1)) == 15 and int(bon_main.get("clue_xp_bonus_pct", -1)) == 25 and int(bon_main.get("hotspot_radius_pct", -1)) == 25 and int((bon_main.get("skill_mods", {}) as Dictionary).get("rhetoric", 0)) == 1 and int((bon_main.get("skill_mods", {}) as Dictionary).get("evidence", 0)) == 1, "r17 bonuses: coin +15%% / clue xp +25%% / radius +25%% / rhetoric +1 / evidence +1")
	_check((summ.get("active_lines", []) as Array).size() == 5 and str(summ.get("summary_text", "")).contains("Rhetoric checks +1") and str(summ.get("summary_text", "")).contains("Coin rewards +15%") and str(summ.get("summary_text", "")).contains("Evidence checks +1") and str(summ.get("summary_text", "")).contains("Clue XP +25%") and str(summ.get("summary_text", "")).contains("Hotspot highlight radius +25%"), "r17 summary_text joins all 5 active effect lines")
	var s_xp: Dictionary = _r17_make_save(game, rules, content, 3, 0, ["nib_quill_old", "paper_old_blotter", "lamp_reader"], ["nib_quill_old", "paper_old_blotter", "lamp_reader"])
	var bx: Dictionary = RpgSystem.stationery_bonus_summary(s_xp, rules, content)
	_check(int(bx.get("xp_bonus_pct", -1)) == 20 and int(bx.get("coin_bonus_pct", -1)) == 0 and int(bx.get("clue_xp_bonus_pct", -1)) == 0 and int(bx.get("hotspot_radius_pct", -1)) == 0 and int((bx.get("skill_mods", {}) as Dictionary).get("evidence", 0)) == 1 and int((bx.get("skill_mods", {}) as Dictionary).get("logic", 0)) == 1, "r17 xp build: xp +20%% (5+10+5) / evidence +1 / logic +1")
	_check((bx.get("lines", []) as Array).size() == 3 and str(bx.get("lines", [])).contains("XP +20%") and str(bx.get("lines", [])).contains("Evidence checks +1") and str(bx.get("lines", [])).contains("Logic checks +1"), "r17 xp build lines exactly XP +20%% + Evidence +1 + Logic +1")

	# ---- 2) RpgSystem calculations wired: XP%, clue XP%, checks, coin%, hotspot radius
	var xp_before_ax: int = int(s_xp.rpg.xp)
	var ax: Dictionary = RpgSystem.award_xp(s_xp, 20, "askhistorians", rules, content)
	_check(int(ax.get("gained", -1)) == 24 and int(s_xp.rpg.xp) == xp_before_ax + 24 and int(ax.get("bonus_pct", -1)) == 20, "r17 award_xp(20) with paper_old_blotter + quill + lamp -> +24 XP (+20%%)")
	var s_clue: Dictionary = _r17_make_save(game, rules, content, 3, 0, ["paper_archive_grid"], ["paper_archive_grid"])
	var dc: Dictionary = RpgSystem.discover_clue(s_clue, "clue_askhistorians_npc", rules, content)
	_check(bool(dc.get("new", false)) and int(dc.get("bonus_pct", -1)) == 25 and int(dc.get("xp_gained", -1)) == 10, "r17 clue discover with Archive Grid Paper -> +25%% clue XP (8 -> 10, got %d)" % int(dc.get("xp_gained", -1)))
	var s_combo: Dictionary = _r17_make_save(game, rules, content, 3, 0, ["nib_brass", "ink_archive_waterproof"], ["nib_brass", "ink_archive_waterproof"])
	s_combo.rpg.thoughts_unlocked = ["warm_rhetoric"]
	s_combo.rpg.thoughts_equipped = ["warm_rhetoric"]
	var mods_rh: Dictionary = RpgSystem.collect_modifiers(s_combo, "rhetoric", rules, content)
	_check(int(mods_rh.get("bonus", -1)) == 2 and int(mods_rh.get("total", -1)) == 4 and (mods_rh.get("breakdown", []) as Array).size() == 3, "r17 collect_modifiers(rhetoric): warm_rhetoric + nib_brass stack to +2 (total 4)")
	var has_th_src: bool = false
	var has_item_src: bool = false
	for e_v in mods_rh.get("breakdown", []):
		var ed: Dictionary = e_v
		if str(ed.get("source", "")) == "thought" and str(ed.get("label", "")) == "Warm Rhetoric":
			has_th_src = true
		if str(ed.get("source", "")) == "item" and str(ed.get("label", "")) == "Brass Dip Pen":
			has_item_src = true
	_check(has_th_src and has_item_src, "r17 check breakdown carries thought source Warm Rhetoric + item source Brass Dip Pen")
	var s_wolf: Dictionary = _r17_make_save(game, rules, content, 3, 0, ["nib_wolf"], ["nib_wolf"])
	_check(int(RpgSystem.collect_modifiers(s_wolf, "oratory", rules, content).get("bonus", -1)) == 1, "r17 wolf nib adds +1 oratory")
	var cb_main: Dictionary = RpgSystem.coin_reward_breakdown(s_main, 8, rules, content)
	_check(int(cb_main.get("total", -1)) == 9 and int(cb_main.get("bonus", -1)) == 1 and int(cb_main.get("item_bonus", -1)) == 1 and int(cb_main.get("thought_bonus", -1)) == 0 and int(cb_main.get("item_pct", -1)) == 15 and int(cb_main.get("thought_pct", -1)) == 0 and str(cb_main.get("note", "")) == " (incl. Stationery +1)", "r17 coin breakdown item-only: 8 -> 9, note  (incl. Stationery +1)")
	var cb_combo: Dictionary = RpgSystem.coin_reward_breakdown(s_combo, 8, rules, content)
	_check(int(cb_combo.get("total", -1)) == 10 and int(cb_combo.get("bonus", -1)) == 2 and int(cb_combo.get("thought_bonus", -1)) == 1 and int(cb_combo.get("item_bonus", -1)) == 1 and int(cb_combo.get("pct", -1)) == 25 and str(cb_combo.get("note", "")) == " (incl. Thoughts +1, Stationery +1)", "r17 coin breakdown stacked: 10%% + 15%% -> 8 becomes 10, note  (incl. Thoughts +1, Stationery +1)")
	_check(RpgSystem.coin_reward_with_bonus(s_combo, 10, rules, content) == 12, "r17 coin_reward_with_bonus(10) with 25%% = 12")
	var s_warm: Dictionary = _r17_make_save(game, rules, content, 3, 0, [], [])
	s_warm.rpg.thoughts_equipped = ["warm_rhetoric"]
	var cb_warm: Dictionary = RpgSystem.coin_reward_breakdown(s_warm, 8, rules, content)
	_check(int(cb_warm.get("total", -1)) == 9 and int(cb_warm.get("thought_bonus", -1)) == 1 and int(cb_warm.get("item_bonus", -1)) == 0 and str(cb_warm.get("note", "")) == " (incl. Thoughts +1)", "r17 thought-only coin note preserved:  (incl. Thoughts +1)")
	var cb_small: Dictionary = RpgSystem.coin_reward_breakdown(s_main, 2, rules, content)
	_check(int(cb_small.get("total", -1)) == 3 and int(cb_small.get("bonus", -1)) == 1 and int(cb_small.get("item_bonus", -1)) == 1, "r17 small coin reward 2 with +15%% gets min +1 (-> 3)")
	_check(RpgSystem.hotspot_radius_pct(s_main, rules, content) == 25, "r17 hotspot_radius_pct with Kerosene Storm Lantern = 25")
	var s_night: Dictionary = _r17_make_save(game, rules, content, 3, 0, ["lamp_kerosene"], ["lamp_kerosene"])
	s_night.rpg.thoughts_equipped = ["night_lamp"]
	_check(RpgSystem.hotspot_radius_pct(s_night, rules, content) == 50, "r17 night_lamp (+25) stacks with Kerosene Storm Lantern (+25) -> hotspot radius 50%%")

	# ---- 3) normalize_stationery_progress + legacy save repair
	var s_norm: Dictionary = {"save_version": 4, "karma": 0, "coins": 0, "rpg": {"level": 2, "xp": 80, "rewards_claimed_level": 2}}
	RpgSystem.normalize_stationery_progress(s_norm, rules, content)
	var eq_norm: Dictionary = s_norm.rpg.stationery_equipped
	_check(s_norm.rpg.stationery_owned is Array and (s_norm.rpg.stationery_owned as Array).is_empty() and eq_norm.has("nib") and eq_norm.has("ink") and eq_norm.has("paper") and eq_norm.has("lamp") and str(eq_norm.get("nib", "x")) == "" and str(eq_norm.get("lamp", "x")) == "", "r17 normalize fills 4 empty stationery slots for legacy rpg")
	var s_norm2: Dictionary = {"rpg": {"level": 1, "xp": 0, "stationery_owned": ["nib_brass", "nib_brass", ""], "stationery_equipped": {"nib": "nib_wolf", "ink": "nib_brass", "paper": "", "lamp": ""}}}
	RpgSystem.normalize_stationery_progress(s_norm2, rules, content)
	_check((s_norm2.rpg.stationery_owned as Array).size() == 1 and str((s_norm2.rpg.stationery_owned as Array)[0]) == "nib_brass", "r17 normalize dedupes stationery_owned and drops empty ids")
	_check(str(s_norm2.rpg.stationery_equipped["nib"]) == "" and str(s_norm2.rpg.stationery_equipped["ink"]) == "", "r17 normalize clears equipped refs that are unowned or wrong-slot")

	# ---- 4) UI: HUD + header entries, open shop on Lv3 state, verify panel, states, pills
	game.save = s_main.duplicate(true)
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	_check(game.crpg_btn_shop != null and str(game.crpg_btn_shop.text).strip_edges() == "Shop", "r17 adventure HUD bottom bar has Shop button")
	_check(_find_button(game.header, "Shop") != null, "r17 header tool bar has Shop button")
	game.crpg_btn_shop.pressed.emit()
	await _step()
	_check(game.shop_panel_open and game.overlay_host.get_child_count() == 1 and game.shop_panel_paper != null and game.shop_panel_paper.name == "ShopPaper", "r17 HUD Shop opens ShopPaper overlay (1 child)")
	_check(bool(game.crpg_world.input_locked) and not bool(game.crpg_world.nameplates_enabled) and game.current_screen == "adventure", "r17 shop locks world input and hides nameplates")
	var vs: Vector2 = game.get_viewport().get_visible_rect().size
	var pr: Rect2 = game.shop_panel_paper.get_global_rect()
	_check(pr.size.x >= 1100.0 and pr.size.x <= vs.x and pr.size.y <= vs.y and pr.position.x >= -0.5 and pr.position.y >= 60.0 and pr.end.x <= vs.x + 0.5 and pr.end.y <= vs.y + 0.5, "r17 shop paper fits viewport below header (rect=%s / viewport=%s)" % [str(pr), str(vs)])
	_check(game.shop_slot_cards.size() == 4 and game.shop_item_widgets.size() == 12, "r17 shop renders 4 slot cards + 12 item cards (got %d / %d)" % [game.shop_slot_cards.size(), game.shop_item_widgets.size()])
	_check(str(game.shop_pills["coins"].text) == "Coins 100" and str(game.shop_pills["owned"].text) == "Owned 6/12" and str(game.shop_pills["equipped"].text) == "Equipped 4/4" and str(game.shop_pills["slots"].text) == "Slots 4/4" and str(game.shop_pills["level"].text) == "Level Lv.3", "r17 top pills: Coins 100 / Owned 6/12 / Equipped 4/4 / Slots 4/4 / Level Lv.3")
	_check(str(game.shop_desc_lbl.text).contains("Lv.1 nib") and str(game.shop_desc_lbl.text).contains("Lv.2 ink") and str(game.shop_desc_lbl.text).contains("Lv.3 paper + lamp") and str(game.shop_desc_lbl.text).contains("check modifiers"), "r17 description explains level unlocks + calculation wiring")
	_check(str(game.shop_slot_cards["nib"].name_lbl.text).contains("Brass Dip Pen") and str(game.shop_slot_cards["nib"].status_lbl.text) == "Equipped" and str(game.shop_slot_cards["nib"].effect_lbl.text).contains("Rhetoric checks +1") and bool(game.shop_slot_cards["nib"].unlocked), "r17 nib slot card: Brass Dip Pen / Equipped / Rhetoric checks +1")
	_check(str(game.shop_slot_cards["ink"].name_lbl.text).contains("Waterproof Archive Ink") and str(game.shop_slot_cards["ink"].effect_lbl.text).contains("Coin rewards +15%") and str(game.shop_slot_cards["paper"].effect_lbl.text).contains("Clue XP +25%") and str(game.shop_slot_cards["lamp"].effect_lbl.text).contains("Hotspot highlight radius +25%"), "r17 ink/paper/lamp slot cards show their equipped effects")
	_check(str(game.shop_summary_lbl.text).contains("Rhetoric checks +1") and str(game.shop_summary_lbl.text).contains("Coin rewards +15%") and str(game.shop_summary_lbl.text).contains("Clue XP +25%") and str(game.shop_summary_lbl.text).contains("Hotspot highlight radius +25%"), "r17 active effects summary label lists equipped stationery lines")
	_check(str(game.shop_item_widgets["nib_brass"].state) == "equipped" and str(game.shop_item_widgets["nib_brass"].status_lbl.text) == "Equipped" and str(game.shop_item_widgets["nib_brass"].btn.text).strip_edges() == "Unequip", "r17 equipped item card: Equipped pill + Unequip button")
	_check(str(game.shop_item_widgets["nib_wolf"].state) == "owned" and str(game.shop_item_widgets["nib_wolf"].status_lbl.text) == "Owned" and str(game.shop_item_widgets["nib_wolf"].btn.text).strip_edges() == "Equip" and not game.shop_item_widgets["nib_wolf"].btn.disabled, "r17 owned item card: Owned pill + Equip button")
	_check(str(game.shop_item_widgets["nib_quill_old"].state) == "buyable" and str(game.shop_item_widgets["nib_quill_old"].status_lbl.text) == "Buy" and str(game.shop_item_widgets["nib_quill_old"].btn.text).strip_edges() == "Buy" and str(game.shop_item_widgets["nib_quill_old"].price_lbl.text) == "100 coins", "r17 buyable item card: Buy + Buy button + 100 coins")
	_check(str(game.shop_item_widgets["ink_ember"].state) == "coins_low" and str(game.shop_item_widgets["ink_ember"].status_lbl.text) == "Not enough coins" and game.shop_item_widgets["ink_ember"].btn.disabled and str(game.shop_item_widgets["ink_ember"].btn.text).strip_edges() == "Not enough coins", "r17 unaffordable item card: Not enough coins pill + disabled button")
	_check(int(game.crpg_world.hotspot_radius_pct) == 25, "r17 equipping Kerosene Storm Lantern updates world hotspot radius to +25%% (got %d)" % int(game.crpg_world.hotspot_radius_pct))
	_check(game.shop_close_btn != null and game.shop_char_btn != null and game.shop_thought_btn != null and _find_button(game.overlay_host, "Close") != null and _find_button(game.overlay_host, "Character Sheet") != null and _find_button(game.overlay_host, "Thought Cabinet") != null, "r17 footer has Character Sheet / Thoughts / Close buttons")

	# ---- 5) real button signals: buy -> equip -> unequip -> re-equip (with disk persistence)
	game.shop_item_widgets["ink_midnight"].btn.pressed.emit()
	await _step()
	_check(int(game.save.coins) == 30 and (game.save.rpg.stationery_owned as Array).size() == 7 and (game.save.rpg.stationery_owned as Array).has("ink_midnight"), "r17 buy Midnight Blue Ink: coins 100 -> 30, owned 6 -> 7")
	_check(str(game.shop_item_widgets["ink_midnight"].state) == "owned" and str(game.shop_item_widgets["ink_midnight"].status_lbl.text) == "Owned" and str(game.shop_item_widgets["ink_midnight"].btn.text).strip_edges() == "Equip", "r17 after buy: Midnight Blue Ink card becomes Owned + Equip")
	_check(str(game.shop_pills["coins"].text) == "Coins 30" and str(game.shop_pills["owned"].text) == "Owned 7/12", "r17 top pills refresh after buy: Coins 30 / Owned 7/12")
	_check(str(game.shop_item_widgets["nib_quill_old"].state) == "coins_low" and game.shop_item_widgets["nib_quill_old"].btn.disabled, "r17 after buy: 100 coins Old Goose-Quill flips to coins_low")
	_check(game.toast_label.visible and game.toast_label.text.contains("Bought \"Midnight Blue Ink\"") and game.toast_label.text.contains("-70"), "r17 buy toast: Bought \"Midnight Blue Ink\" -70 (got %s)" % game.toast_label.text)
	var d_buy: Dictionary = _r15_read_disk_save(tmp_abs)
	_check(int(d_buy.get("coins", 0)) == 30 and ((d_buy.get("rpg", {}) as Dictionary).get("stationery_owned", []) as Array).has("ink_midnight"), "r17 buy persisted to disk (coins 30 + stationery_owned has ink_midnight)")
	var owned_n0: int = (game.save.rpg.stationery_owned as Array).size()
	game._shop_buy("ink_ember")
	await _step()
	_check(int(game.save.coins) == 30 and (game.save.rpg.stationery_owned as Array).size() == owned_n0 and game.toast_label.text.contains("Not enough coins") and game.toast_label.text.contains("80 short"), "r17 direct buy with 30 coins for 110 item rejected (80 short)")
	game.shop_item_widgets["ink_midnight"].btn.pressed.emit()
	await _step()
	_check(str(game.save.rpg.stationery_equipped["ink"]) == "ink_midnight" and str(game.shop_item_widgets["ink_midnight"].state) == "equipped" and str(game.shop_item_widgets["ink_midnight"].btn.text).strip_edges() == "Unequip", "r17 equip Midnight Blue Ink: ink slot -> ink_midnight, button becomes Unequip")
	_check(str(game.shop_item_widgets["ink_archive_waterproof"].state) == "owned" and str(game.shop_item_widgets["ink_archive_waterproof"].status_lbl.text) == "Owned" and str(game.shop_item_widgets["ink_archive_waterproof"].btn.text).strip_edges() == "Equip", "r17 replaced Waterproof Archive Ink returns to Owned + Equip")
	_check(str(game.shop_summary_lbl.text).contains("Logic checks +1") and not str(game.shop_summary_lbl.text).contains("Coin rewards +15%") and str(game.shop_slot_cards["ink"].name_lbl.text).contains("Midnight Blue Ink"), "r17 summary + slot strip update after equip (Logic checks +1, no Coin rewards +15%%)")
	_check(game.toast_label.text.contains("Equipped \"Midnight Blue Ink\"") and game.toast_label.text.contains("Logic checks +1"), "r17 equip toast names item + effect (got %s)" % game.toast_label.text)
	var d_eq: Dictionary = _r15_read_disk_save(tmp_abs)
	_check(str(((d_eq.get("rpg", {}) as Dictionary).get("stationery_equipped", {}) as Dictionary).get("ink", "")) == "ink_midnight", "r17 equip persisted to disk (equipped.ink == ink_midnight)")
	_check(RpgSystem.bonus_coin_pct(game.save, rules, content) == 0 and int(RpgSystem.collect_modifiers(game.save, "logic", rules, content).get("bonus", 0)) == 1, "r17 equipped Midnight Blue Ink changes live modifiers (logic +1, coin +0)")
	game.shop_item_widgets["ink_midnight"].btn.pressed.emit()
	await _step()
	_check(str(game.save.rpg.stationery_equipped["ink"]) == "" and str(game.shop_item_widgets["ink_midnight"].state) == "owned" and not str(game.shop_summary_lbl.text).contains("Logic checks") and str(game.shop_slot_cards["ink"].name_lbl.text).contains("Empty slot"), "r17 unequip Midnight Blue Ink empties ink slot and clears Logic checks +1")
	_check(game.toast_label.text.contains("Unequipped \"Midnight Blue Ink\"") and game.toast_label.text.contains("Ink slot free"), "r17 unequip toast (got %s)" % game.toast_label.text)
	game.shop_item_widgets["ink_archive_waterproof"].btn.pressed.emit()
	await _step()
	_check(str(game.save.rpg.stationery_equipped["ink"]) == "ink_archive_waterproof" and str(game.shop_item_widgets["ink_archive_waterproof"].state) == "equipped" and str(game.shop_summary_lbl.text).contains("Coin rewards +15%"), "r17 re-equip Waterproof Archive Ink restores Coin rewards +15%%")

	# ---- 6) mutual switching: shop <-> character panel <-> thought cabinet + close
	game.shop_char_btn.pressed.emit()
	await _step()
	_check(game.char_panel_open and not game.shop_panel_open and game.overlay_host.get_child_count() == 1 and game.char_panel_paper != null, "r17 shop footer Character Sheet → switches to character panel cleanly")
	var char_shop_btn: Button = _find_button(game.overlay_host, "Bookstall")
	_check(char_shop_btn != null and str(char_shop_btn.text).contains("4/4"), "r17 character panel footer shows Bookstall · stationery 4/4 (got %s)" % (str(char_shop_btn.text) if char_shop_btn != null else "null"))
	if char_shop_btn != null:
		char_shop_btn.pressed.emit()
		await _step()
	_check(game.shop_panel_open and not game.char_panel_open and game.overlay_host.get_child_count() == 1 and game.shop_item_widgets.size() == 12, "r17 character panel Shop button reopens shop (12 items)")
	game.shop_thought_btn.pressed.emit()
	await _step()
	_check(game.thought_panel_open and not game.shop_panel_open and game.overlay_host.get_child_count() == 1 and game.thought_cards.size() == 8, "r17 shop footer Thought Cabinet → switches to thought cabinet cleanly")
	game.show_stationery_shop()
	await _step()
	_check(game.shop_panel_open and not game.thought_panel_open and game.shop_item_widgets.size() == 12, "r17 show_stationery_shop from thought cabinet returns to shop")
	game.shop_close_btn.pressed.emit()
	await _step()
	_check(not game.shop_panel_open and game.overlay_host.get_child_count() == 0 and not bool(game.crpg_world.input_locked) and bool(game.crpg_world.nameplates_enabled), "r17 Close closes shop, unlocks world and restores nameplates")

	# ---- 7) Lv1 locked slots UI + equip rejection + slot strip update + close
	var s_lv1_ui: Dictionary = _r17_make_save(game, rules, content, 1, 80, ["nib_brass", "nib_wolf", "lamp_kerosene"], [])
	game.save = s_lv1_ui
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game.show_stationery_shop()
	await _step()
	_check(int(game.shop_panel_data.summary.slot_unlocked_count) == 1 and str(game.shop_pills["slots"].text) == "Slots 1/4" and str(game.shop_pills["level"].text) == "Level Lv.1" and str(game.shop_pills["owned"].text) == "Owned 3/12" and str(game.shop_pills["equipped"].text) == "Equipped 0/4", "r17 Lv1 shop pills: Slots 1/4 / Level Lv.1 / Owned 3/12 / Equipped 0/4")
	_check(bool(game.shop_slot_cards["nib"].unlocked) and not bool(game.shop_slot_cards["ink"].unlocked) and not bool(game.shop_slot_cards["paper"].unlocked) and not bool(game.shop_slot_cards["lamp"].unlocked), "r17 Lv1 slot strip unlocks nib only")
	_check(str(game.shop_slot_cards["ink"].status_lbl.text) == "Unlocks at Lv.2" and str(game.shop_slot_cards["lamp"].status_lbl.text) == "Unlocks at Lv.3" and str(game.shop_slot_cards["nib"].name_lbl.text).contains("Empty slot"), "r17 locked slot cards show Lv.2 / Lv.3 unlock labels; nib empty")
	_check(str(game.shop_item_widgets["ink_archive_waterproof"].state) == "slot_locked" and str(game.shop_item_widgets["ink_archive_waterproof"].status_lbl.text) == "Slot locked" and game.shop_item_widgets["ink_archive_waterproof"].btn.disabled and str(game.shop_item_widgets["ink_archive_waterproof"].btn.text).strip_edges() == "Unlocks at Lv.2", "r17 Lv1 ink item shows Slot locked + disabled Unlocks at Lv.2 button")
	_check(str(game.shop_item_widgets["lamp_kerosene"].state) == "slot_locked" and str(game.shop_item_widgets["lamp_kerosene"].btn.text).strip_edges() == "Unlocks at Lv.3" and str(game.shop_item_widgets["nib_brass"].state) == "owned" and str(game.shop_item_widgets["nib_brass"].btn.text).strip_edges() == "Equip", "r17 Lv1 owned lamp still slot_locked (Lv.3), owned nib shows Equip")
	_check(str(game.shop_item_widgets["nib_quill_old"].state) == "coins_low" and str(game.shop_summary_lbl.text).contains("No stationery equipped") and int(game.crpg_world.hotspot_radius_pct) == 0, "r17 Lv1 empty summary + no hotspot radius; 100 coin nib is coins_low at 80 coins")
	game._shop_equip("lamp_kerosene")
	await _step()
	_check(str(game.save.rpg.stationery_equipped["lamp"]) == "" and game.toast_label.text.contains("Slot locked") and game.toast_label.text.contains("Lv.3"), "r17 equip locked lamp rejected with Lv.3 toast (got %s)" % game.toast_label.text)
	game._shop_equip("nib_wolf")
	await _step()
	_check(str(game.save.rpg.stationery_equipped["nib"]) == "nib_wolf" and str(game.shop_slot_cards["nib"].name_lbl.text).contains("Wolf-Hair Fine Brush") and str(game.shop_summary_lbl.text).contains("Oratory checks +1") and game.toast_label.text.contains("Equipped \"Wolf-Hair Fine Brush\""), "r17 equip Wolf-Hair Fine Brush at Lv1 updates slot strip + summary Oratory checks +1")
	game._shop_unequip("nib")
	await _step()
	_check(str(game.save.rpg.stationery_equipped["nib"]) == "" and str(game.shop_slot_cards["nib"].name_lbl.text).contains("Empty slot") and game.toast_label.text.contains("Unequipped \"Wolf-Hair Fine Brush\""), "r17 slot card returns to Empty slot after unequip")
	game.shop_close_btn.pressed.emit()
	await _step()
	_check(not game.shop_panel_open and game.overlay_host.get_child_count() == 0 and not bool(game.crpg_world.input_locked), "r17 Close from Lv1 shop cleans overlay + unlocks world")

	# ---- 8) legacy on-disk save missing stationery fields -> _load_save repairs 4 slots
	var legacy: Dictionary = {"save_version": 4, "karma": 100, "coins": 5, "rpg": {"level": 2, "xp": 80, "rewards_claimed_level": 2}}
	var lf: FileAccess = FileAccess.open(tmp_abs, FileAccess.WRITE)
	if lf != null:
		lf.store_string(JSON.stringify(legacy))
		lf.close()
	game._load_save(tmp_path)
	_check((game.save.rpg.stationery_owned as Array).is_empty() and game.save.rpg.stationery_equipped.has("nib") and game.save.rpg.stationery_equipped.has("ink") and game.save.rpg.stationery_equipped.has("paper") and game.save.rpg.stationery_equipped.has("lamp") and str(game.save.rpg.stationery_equipped["nib"]) == "", "r17 _load_save repairs legacy save: stationery_owned [] + 4 empty equipped slots")

	# ---- 9) check modal shows thought + stationery modifiers and formula total
	var s_chk: Dictionary = _r17_make_save(game, rules, content, 3, 0, ["nib_quill_old", "paper_archive_grid"], ["nib_quill_old", "paper_archive_grid"])
	s_chk.rpg.thoughts_unlocked = ["iron_evidence"]
	s_chk.rpg.thoughts_equipped = ["iron_evidence"]
	game.save = s_chk
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	var chk_res: Dictionary = game._crpg_start_clue_check("clue_askhistorians_npc", "npc")
	await _step()
	_check(not chk_res.is_empty() and bool(game.crpg_check_active) and game.overlay_host.get_child_count() > 0, "r17 clue check modal opens with stationery equipped")
	_check(_label_contains(game.overlay_host, "Extra modifiers · Iron Evidence +1 (Thought), Old Goose-Quill +1 (Stationery), Archive Grid Paper +1 (Stationery)"), "r17 check modal lists Iron Evidence (thought) + Old Goose-Quill (stationery) + Archive Grid Paper (stationery)")
	_check(_label_contains(game.overlay_host, "2d6 + 5"), "r17 check formula total = 2d6 + 5 (skill 2 + thought 1 + stationery 2)")
	game._crpg_close_check_modal()
	await _step()

	# ---- 10) claim quest coin bonus: ink only (+15%) and warm_rhetoric + ink (+25%) labels + totals
	var s_claim: Dictionary = _r16_make_save(game, rules, content, camp)
	s_claim["coins"] = 0
	s_claim["rpg"]["level"] = 3
	s_claim["rpg"]["xp"] = RpgSystem.total_xp_to_level(3, rules)
	s_claim["rpg"]["rewards_claimed_level"] = 3
	s_claim["rpg"]["stationery_owned"] = ["ink_archive_waterproof"]
	s_claim["rpg"]["stationery_equipped"] = {"nib": "", "ink": "ink_archive_waterproof", "paper": "", "lamp": ""}
	game.save = s_claim
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game._crpg_claim_quest(0)
	await _step()
	_check(bool(game.save.crpg.claimed.get("0", false)) and int(game.save.coins) == 9, "r17 claim quest with Waterproof Archive Ink: coin +15%% turns 8 into 9 coins (got %d)" % int(game.save.coins))
	_check(_label_contains(game.crpg_reward_box, "+9 coins (incl. Stationery +1)") and _label_contains(game.crpg_reward_box, "+10 reputation · AskHistorians"), "r17 reward banner shows +9 coins (incl. Stationery +1) + +10 reputation · AskHistorians")
	var s_claim2: Dictionary = _r16_make_save(game, rules, content, camp)
	s_claim2["coins"] = 0
	s_claim2["rpg"]["level"] = 3
	s_claim2["rpg"]["xp"] = RpgSystem.total_xp_to_level(3, rules)
	s_claim2["rpg"]["rewards_claimed_level"] = 3
	s_claim2["rpg"]["stationery_owned"] = ["ink_archive_waterproof"]
	s_claim2["rpg"]["stationery_equipped"] = {"nib": "", "ink": "ink_archive_waterproof", "paper": "", "lamp": ""}
	s_claim2["rpg"]["thoughts_unlocked"] = ["warm_rhetoric"]
	s_claim2["rpg"]["thoughts_equipped"] = ["warm_rhetoric"]
	game.save = s_claim2
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	game._crpg_claim_quest(0)
	await _step()
	_check(int(game.save.coins) == 10 and _label_contains(game.crpg_reward_box, "+10 coins (incl. Thoughts +1, Stationery +1)"), "r17 claim quest with warm_rhetoric + Waterproof Archive Ink: 8 -> 10 coins, label (incl. Thoughts +1, Stationery +1)")

	# ---- 11) restore
	game._modal_close()
	game._crpg_close_dialogue()
	game.close_stationery_shop()
	game.close_character_panel()
	game.close_thought_cabinet()
	game.close_casebook_panel()
	game._crpg_close_check_modal()
	game.save = keep_save
	game.save_path = keep_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not game.shop_panel_open and not game.char_panel_open and not game.thought_panel_open and not FileAccess.file_exists(tmp_abs), "r17 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R17 done ----")

# ============================================================ R18 badge wall + progression tuning tests
func _r18_make_save(game: Node, ds: Node, rules: Dictionary) -> Dictionary:
	var s: Dictionary = game._default_save()
	var camp: Array = ds.campaign()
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
		cards["w_%02d" % i] = {"phrase": "phrase %d" % i, "zh": "", "why": "", "ex": "", "source": "smoke", "added": "2026-12-25"}
	s["word_cards"] = cards
	var bests: Array = [92, 90, 88, 86, 84]
	var mastered_q: Array = []
	var read_q: Array = []
	var qp: Dictionary = {}
	var stages: Dictionary = {}
	for gi in range(5):
		var th: Array = camp[gi]["threads"]
		var pid: String = str(th[0])
		read_q.append(pid)
		if gi < 4:
			mastered_q.append(pid)
		qp[pid] = {"best": int(bests[gi]), "attempts": 2 if gi < 4 else 1, "last_score": int(bests[gi]), "updated": "2026-12-25"}
		stages[str(gi)] = {
			"attempts": 2 if gi < 4 else 1, "best": int(bests[gi]), "mastered": gi < 4,
			"task_id": pid, "mode": "smoke", "last_text": "", "last_words": 110,
			"last_score": int(bests[gi]), "last_feedback": [], "updated": "2026-12-25"
		}
	s["mastered_questions"] = mastered_q
	s["read_posts"] = read_q
	s["question_progress"] = qp
	s["stages"] = stages
	s["crpg"] = {"met": [], "claimed": {}, "pages": {}}
	s["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s, rules, ds.rpg_content)
	s["rpg"]["level"] = 4
	s["rpg"]["xp"] = RpgSystem.total_xp_to_level(4, rules) + 30
	s["rpg"]["rewards_claimed_level"] = 4
	return s

func _r18_entry(wall: Dictionary, id: String) -> Dictionary:
	for it in wall.get("items", []):
		if typeof(it) == TYPE_DICTIONARY and str(it.get("id", "")) == id:
			return it
	return {}

func _run_r18_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R18 badge wall v4 + badge/mastery XP + progression pacing ----")
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var keep_save: Dictionary = game.save.duplicate(true)
	var keep_path: String = game.save_path
	var tmp_path: String = "res://.cache/smoke_r18_save.json"
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.cache"))
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)

	# ---- 1) rules & pure helpers
	_check(str(rules.get("meta", {}).get("version", "")) == "4.0-r10" and str(rules.get("meta", {}).get("revision", "")) == "4.0-r18", "r18 rules meta keeps version 4.0-r10 + revision 4.0-r18")
	_check(RpgSystem.badge_xp_value(rules) == 25 and int(rules.xp_rules.sources.new_badge.xp) == 25, "r18 badge_xp_value = 25 from rules (first badge +25 XP)")
	var cc_src: Dictionary = rules.xp_rules.sources.get("case_closed", {})
	_check(int(cc_src.get("xp", 0)) == 25 and RpgSystem.case_closed_xp_value(rules) == 25, "r18 case_closed +25 declared in rules xp_rules.sources")
	_check(RpgSystem.case_closed_xp_value({"xp_rules": {"sources": {"case_closed": {"xp": 40}}}}, 25) == 40 and RpgSystem.case_closed_xp_value({}, 25) == 25, "r18 case_closed_xp_value reads rules override + fallback 25")
	_check(RpgSystem.legacy_karma_level_idx(420, rules) == 2 and RpgSystem.legacy_karma_level_idx(1300, rules) == 5 and RpgSystem.legacy_karma_level_idx(0, rules) == 0, "r18 legacy Karma level idx: 420→2 / 1300→5 / 0→0")
	var all_hints_ok: bool = true
	for b in ds.badges():
		if RpgSystem.badge_hint(str(b.get("id", ""))) == "" or game._badge_hint(str(b.get("id", ""))) == "":
			all_hints_ok = false
	_check(all_hints_ok and RpgSystem.badge_hint("level5") == "Reach Lv.5", "r18 all 12 badge hints present + Game._badge_hint delegates to RpgSystem")
	var pacing: Dictionary = rules.xp_rules.get("pacing", {})
	var cps: Array = pacing.get("checkpoints", [])
	_check(int(pacing.get("questions", 0)) == 20 and cps.size() == 4 and int(pacing.get("target_final_level", [0, 0])[0]) == 7 and int(pacing.get("target_final_level", [0, 0])[1]) == 10 and pacing.has("scenario_final_levels"), "r18 xp_rules.pacing declares 20 questions + 4 checkpoints + Lv.7–10 final target + scenario targets")

	# ---- 2) pure badge_wall_data: mixed save (8 earned / 4 locked, next = Meme Archivist)
	var s_wall: Dictionary = _r18_make_save(game, ds, rules)
	var wall: Dictionary = RpgSystem.badge_wall_data(s_wall, ds.badges(), rules)
	_check(wall.get("items", []).size() == 12 and int(wall.get("total", 0)) == 12, "r18 badge_wall_data returns 12 cards")
	_check(int(wall.get("earned_count", 0)) == 8 and int(wall.get("remaining", 0)) == 4 and int(wall.get("xp_per_badge", 0)) == 25 and int(wall.get("potential_xp", 0)) == 100, "r18 8 earned / 4 remaining / +25 each / potential +100 XP")
	_check(abs(float(wall.get("pct", 0.0)) - 0.6667) < 0.01 and str(wall.get("next_id", "")) == "meme_archivist" and str(wall.get("next_name", "")) == "Meme Archivist", "r18 pct 8/12 + next badge = Meme Archivist (84/85 closest)")
	_check(str(wall.get("summary_text", "")).contains("8/12 lit") and str(wall.get("summary_text", "")).contains("next \"Meme Archivist\"") and str(wall.get("summary_text", "")).contains("+100 XP"), "r18 summary_text: 8/12 lit · next \"Meme Archivist\" · 4 to go, +100 XP still to earn")
	var e_first: Dictionary = _r18_entry(wall, "first_reply")
	var e_hist: Dictionary = _r18_entry(wall, "historian")
	var e_dip: Dictionary = _r18_entry(wall, "diplomat")
	var e_meme: Dictionary = _r18_entry(wall, "meme_archivist")
	var e_expl: Dictionary = _r18_entry(wall, "explorer")
	var e_streak: Dictionary = _r18_entry(wall, "streak3")
	var e_lv5: Dictionary = _r18_entry(wall, "level5")
	var e_word: Dictionary = _r18_entry(wall, "wordsmith")
	_check(bool(e_first.got) and str(e_first.progress_text) == "12 submitted" and float(e_first.progress) == 1.0, "r18 earned first_reply: 12 submitted / progress 1.0")
	_check(bool(e_hist.got) and str(e_hist.progress_text) == "Best 92 ≥ 85" and str(e_hist.hint) == "Stage 1: 85+", "r18 earned historian: Best 92 ≥ 85 + hint Stage 1: 85+")
	_check(bool(e_dip.got) and bool(e_word.got) and float(e_word.progress) == 1.0, "r18 earned diplomat + wordsmith (15 cards) at progress 1.0")
	_check(not bool(e_meme.got) and bool(e_meme.is_next) and abs(float(e_meme.progress) - 84.0 / 85.0) < 0.001 and str(e_meme.progress_text) == "Best 84 / 85", "r18 locked meme_archivist is next: Best 84 / 85 / progress 84/85")
	_check(not bool(e_expl.got) and not bool(e_expl.is_next) and int(e_expl.current) == 4 and int(e_expl.target) == 5 and str(e_expl.progress_text) == "Gates mastered 4 / 5", "r18 locked explorer: Gates mastered 4 / 5")
	_check(not bool(e_streak.got) and int(e_streak.current) == 2 and int(e_streak.target) == 3 and abs(float(e_streak.progress) - 2.0 / 3.0) < 0.001 and str(e_streak.progress_text) == "Writing streak 2 / 3 days", "r18 locked streak3: Writing streak 2 / 3 days")
	_check(not bool(e_lv5.got) and int(e_lv5.current) == 420 and int(e_lv5.target) == 1300 and str(e_lv5.progress_text) == "Lv.2 / Lv.5 · Karma 420 / 1300" and str(e_lv5.hint) == "Reach Lv.5", "r18 locked level5: Lv.2 / Lv.5 · Karma 420 / 1300 + hint Reach Lv.5")
	_check(str(_r18_entry(wall, "karma100").progress_text) == "Karma 420 / 100" and str(_r18_entry(wall, "polymath").progress_text) == "80+ communities 5 / 3", "r18 karma100 + polymath progress texts use live metrics")

	# empty save -> all 12 locked, next = first card (first_reply)
	var s_empty: Dictionary = game._default_save()
	var wall0: Dictionary = RpgSystem.badge_wall_data(s_empty, ds.badges(), rules)
	_check(int(wall0.get("earned_count", -1)) == 0 and int(wall0.get("remaining", 0)) == 12 and int(wall0.get("potential_xp", 0)) == 300 and str(wall0.get("next_id", "")) == "first_reply", "r18 empty save: 0/12, potential +300 XP, next = First Reply")
	# all 12 earned -> complete summary
	s_wall["badges"] = []
	for b in ds.badges():
		s_wall["badges"].append(str(b.get("id", "")))
	var wall_all: Dictionary = RpgSystem.badge_wall_data(s_wall, ds.badges(), rules)
	_check(int(wall_all.get("earned_count", 0)) == 12 and int(wall_all.get("remaining", 0)) == 0 and int(wall_all.get("potential_xp", -1)) == 0 and str(wall_all.get("next_id", "x")) == "" and str(wall_all.get("summary_text", "")).contains("12/12 badges lit · all badge XP credited"), "r18 all-earned wall: 12/12, remaining 0, next empty, all lit summary")
	# diplomat warning edge: stage mastered but 1 tone warning -> not earned, progress text warns
	var s_warn: Dictionary = _r18_make_save(game, ds, rules)
	s_warn["badges"] = ["first_reply", "historian", "judge", "explainer", "karma100", "wordsmith", "polymath"]
	s_warn["stats"]["warnings"] = 1
	var wall_warn: Dictionary = RpgSystem.badge_wall_data(s_warn, ds.badges(), rules)
	var e_dip_w: Dictionary = _r18_entry(wall_warn, "diplomat")
	_check(not bool(e_dip_w.got) and str(e_dip_w.progress_text).contains("tone warning") and str(e_dip_w.progress_text).contains("1") and float(e_dip_w.progress) <= 0.86, "r18 diplomat with 1 tone warning stays locked + progress text explains warning")

	# ---- 3) badge wall v4 UI in archive (paper panel / 4 pills / progress / next line / 12 cards / states)
	game.save = _r18_make_save(game, ds, rules)
	game.save_path = tmp_path
	game.refresh_header()
	game.archive_tab = "badges"
	game.show_screen("archive")
	await _step()
	_check(game.current_screen == "archive" and game.archive_tab == "badges" and game.badge_wall_panel != null and game.badge_wall_cards.size() == 12, "r18 archive badges tab renders paper wall with 12 cards")
	var prect: Rect2 = game.badge_wall_panel.get_global_rect()
	_check(prect.position.x >= 0.0 and prect.end.x <= 1440.0 and prect.position.y >= 60.0 and prect.size.x >= 700.0, "r18 badge wall paper sits inside left archive column (rect %s)" % str(prect))
	_check(str(game.badge_wall_pills["earned"].text) == "8/12 lit" and str(game.badge_wall_pills["xp"].text) == "+25 XP for each first unlock" and str(game.badge_wall_pills["remaining"].text) == "4 unlit" and str(game.badge_wall_pills["potential"].text) == "+100 XP still to earn", "r18 wall pills: 8/12 lit / +25 XP for each first unlock / 4 unlit / +100 XP still to earn")
	_check(game.badge_wall_progress != null and abs(game.badge_wall_progress.value - 8.0) < 0.01 and abs(game.badge_wall_progress.max_value - 12.0) < 0.01, "r18 wall progress bar 8 / 12")
	_check(game.badge_wall_next_lbl != null and game.badge_wall_next_lbl.text == "Next up · \"Meme Archivist\" · Best 84 / 85", "r18 next badge line: Next up · \"Meme Archivist\" · Best 84 / 85 (got %s)" % (game.badge_wall_next_lbl.text if game.badge_wall_next_lbl != null else "null"))
	_check(str(game.badge_wall_cards["historian"].state_lbl.text) == "Earned" and bool(game.badge_wall_cards["historian"].got) and abs(game.badge_wall_cards["historian"].progress.value - 85.0) < 0.01, "r18 card historian: Earned + full progress bar 85/85")
	_check(str(game.badge_wall_cards["meme_archivist"].state_lbl.text) == "Next up" and bool(game.badge_wall_cards["meme_archivist"].is_next) and str(game.badge_wall_cards["meme_archivist"].progress_lbl.text) == "Best 84 / 85", "r18 card meme_archivist: Next up + Best 84 / 85")
	_check(str(game.badge_wall_cards["streak3"].state_lbl.text) == "Locked" and str(game.badge_wall_cards["streak3"].progress_lbl.text) == "Writing streak 2 / 3 days" and str(game.badge_wall_cards["level5"].progress_lbl.text) == "Lv.2 / Lv.5 · Karma 420 / 1300", "r18 locked cards show Locked + live progress (streak3 / level5)")
	_check(str(game.badge_wall_cards["meme_archivist"].hint_lbl.text) == "Condition · Stage 5: 85+" and str(game.badge_wall_cards["wordsmith"].desc_lbl.text).contains("word cards"), "r18 card hint + original description preserved")
	var wgrid: GridContainer = game.badge_wall_panel.find_child("BadgeWallGrid", true, false) as GridContainer
	_check(wgrid != null and wgrid.columns == 4 and wgrid.get_child_count() == 12, "r18 badge grid = 4 columns x 3 rows (12 cards)")
	game.show_screen("archive")
	await _step()
	var wall_after: Dictionary = RpgSystem.badge_wall_data(game.save, ds.badges(), rules)
	_check(int(wall_after.get("earned_count", 0)) == 8 and int(wall_after.get("remaining", 0)) == 4, "r18 reopening badges tab keeps wall data (8/12)")

	# ---- 4) submission pipeline: second question in an already-mastered stage gets +30 per-question mastery once
	var s_m: Dictionary = game._default_save()
	s_m["last_day"] = "2000-01-01"
	s_m["karma"] = 0
	s_m["coins"] = 0
	s_m["xp"] = 0
	s_m["inspiration"] = 0
	s_m["badges"] = []
	for b in ds.badges():
		s_m["badges"].append(str(b.get("id", "")))
	s_m["mastered_questions"] = []
	s_m["read_posts"] = []
	s_m["question_progress"] = {}
	var h1: String = str(ds.campaign()[0]["threads"][0])
	var st0_m: Dictionary = s_m["stages"]["0"]
	st0_m["attempts"] = 1
	st0_m["best"] = 92
	st0_m["mastered"] = true
	st0_m["task_id"] = "smoke_prev"
	st0_m["mode"] = "History Answer"
	st0_m["last_text"] = ""
	st0_m["last_words"] = 110
	st0_m["last_score"] = 92
	st0_m["last_feedback"] = []
	st0_m["updated"] = "2026-12-20"
	s_m["stages"]["0"] = st0_m
	s_m["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s_m, rules, content)
	s_m["rpg"]["level"] = 3
	s_m["rpg"]["xp"] = RpgSystem.total_xp_to_level(3, rules)
	s_m["rpg"]["rewards_claimed_level"] = 3
	game.save = s_m
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	game._demo_fill_text()
	await _step()
	game._submit_studio()
	await _step()
	var res_m: Dictionary = game.last_submit_result
	var score_m: int = int(res_m.get("score", 0))
	var base_m: int = RpgSystem.xp_for_submission(score_m, true, true, rules)
	_check(score_m >= 85 and bool(game.save.stages["0"].mastered), "r18 second question demo score ≥ 85 in already-mastered stage (score %d)" % score_m)
	_check(base_m == 20 + score_m / 5 + 30 and int(res_m.get("rpg_xp_base", -1)) == base_m and int(res_m.get("rpg_xp_gained", -1)) == base_m, "r18 per-question mastery +30 applies again on a new question in a mastered stage (base %d, got %d)" % [base_m, int(res_m.get("rpg_xp_base", -1))])
	_check(int(res_m.get("rep_gain", -1)) == 0 and RpgSystem.get_reputation(game.save, "askhistorians") == 0, "r18 +5 stage-first-mastery reputation is not re-granted when stage was already mastered")
	_check((game.save.mastered_questions as Array).has(h1) and int(game.save.question_progress[h1].best) == score_m and int(game.save.question_progress[h1].attempts) == 1, "r18 question_progress records new question best + attempts (read record untouched)")
	_check(_label_contains(game.overlay_host, "+%d XP" % base_m) and not _label_contains(game.overlay_host, "★ New badge") and not _label_contains(game.overlay_host, "Level up Lv."), "r18 mastered-stage result modal shows +XP, no new-badge or level-up pills")
	var disk_m: Dictionary = _r15_read_disk_save(tmp_abs)
	_check(int(disk_m.get("question_progress", {}).get(h1, {}).get("best", 0)) == score_m and (disk_m.get("mastered_questions", []) as Array).has(h1), "r18 mastery XP + question progress persisted to disk")
	game._modal_close()
	await _step()
	var xp_before_m: int = int(game.save.rpg.xp)
	game._demo_fill_text()
	await _step()
	game._submit_studio()
	await _step()
	var res_m2: Dictionary = game.last_submit_result
	_check(int(res_m2.get("rpg_xp_base", -1)) == 5 and int(res_m2.get("rpg_xp_gained", -1)) == 5 and int(game.save.rpg.xp) == xp_before_m + 5, "r18 retry same question awards +5 only (no double +30 mastery)")
	_check(int(game.save.question_progress[h1].attempts) == 2 and int(game.save.question_progress[h1].best) == score_m, "r18 retry keeps question best + increments attempts")
	game._modal_close()
	await _step()

	# ---- 5) new badge +25 XP linkage in result modal (first submit: First Reply + Historian)
	var s_nb: Dictionary = game._default_save()
	s_nb["last_day"] = "2000-01-01"
	s_nb["karma"] = 0
	s_nb["coins"] = 0
	s_nb["xp"] = 0
	s_nb["inspiration"] = 0
	s_nb["badges"] = []
	s_nb["mastered_questions"] = []
	s_nb["read_posts"] = []
	s_nb["question_progress"] = {}
	game.save = s_nb
	game.save_path = tmp_path
	game.refresh_header()
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _step()
	game._demo_fill_text()
	await _step()
	game._submit_studio()
	await _step()
	var res_nb: Dictionary = game.last_submit_result
	var score_nb: int = int(res_nb.get("score", 0))
	var base_nb: int = RpgSystem.xp_for_submission(score_nb, true, true, rules)
	_check(int(res_nb.get("rpg_xp_base", -1)) == base_nb and int(res_nb.get("rpg_xp_gained", -1)) == base_nb + 50, "r18 first submit = base %d + 2 badges x25 = %d" % [base_nb, base_nb + 50])
	_check(_label_contains(game.overlay_host, "★ New badge · First Reply · +25 XP") and _label_contains(game.overlay_host, "★ New badge · Amateur Historian · +25 XP"), "r18 result modal shows each new badge with +25 XP")
	_check((game.save.badges as Array).has("first_reply") and (game.save.badges as Array).has("historian") and int(game.save.rpg.xp) == base_nb + 50, "r18 new badges persisted + +25 XP each counted in rpg.xp")
	game._modal_close()
	await _step()

	# ---- 6) restore
	game.close_character_panel()
	game.close_thought_cabinet()
	game.close_casebook_panel()
	game.close_stationery_shop()
	game.save = keep_save
	game.save_path = keep_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not FileAccess.file_exists(tmp_abs), "r18 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R18 done ----")

func _run_r19_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R19 motion + transitions + painterly filter controls ----")
	var keep_save: Dictionary = game.save.duplicate(true)
	var keep_path: String = game.save_path
	var tmp_path: String = "res://.cache/smoke_r19_save.json"
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.cache"))
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)

	# ---- 1) defaults + old-save merge + clamps
	var defaults: Dictionary = game._default_save()["settings"]
	_check(bool(defaults.get("painterly", false)) and abs(float(defaults.get("painterly_strength", 0.0)) - 0.9) < 0.001 and abs(float(defaults.get("painterly_grain", 0.0)) - 0.06) < 0.001 and abs(float(defaults.get("painterly_vignette", 0.0)) - 0.42) < 0.001, "r19 default settings include painterly true / 0.90 / 0.060 / 0.42")
	var s_old: Dictionary = game._default_save()
	s_old["settings"] = {"quality": "high", "fullscreen": false, "vsync": true, "glow": true, "ssao": true, "shadows": true, "particles": true}
	game.save = s_old
	var s_norm: Dictionary = game._settings()
	_check(bool(s_norm.get("painterly", false)) and abs(float(s_norm.get("painterly_strength", 0.0)) - 0.9) < 0.001 and abs(float(s_norm.get("painterly_grain", 0.0)) - 0.06) < 0.001 and abs(float(s_norm.get("painterly_vignette", 0.0)) - 0.42) < 0.001, "r19 old save without painterly keys gets defaults merged (true / 0.90 / 0.060 / 0.42)")
	s_old["settings"]["painterly_strength"] = 5.0
	s_old["settings"]["painterly_grain"] = 9.0
	s_old["settings"]["painterly_vignette"] = -1.0
	var s_cl: Dictionary = game._settings()
	_check(abs(float(s_cl.painterly_strength) - 1.0) < 0.001 and abs(float(s_cl.painterly_grain) - 0.2) < 0.001 and abs(float(s_cl.painterly_vignette)) < 0.001, "r19 _settings clamps painterly values to 0..1 / 0..0.2 / 0..0.85")

	# ---- 2) Painterly.apply_quality (pure): low forced off, non-low follows settings/tier
	var pt: KQPainterly = KQPainterly.new()
	pt.apply_quality("low", defaults)
	_check(not bool(pt.params.get("enabled", true)) and float(pt.params.get("brush_strength", -1.0)) <= 0.001, "r19 Painterly low tier forces filter off even when preference painterly=true")
	pt.apply_quality("high", defaults)
	_check(bool(pt.params.get("enabled", false)) and abs(float(pt.params.get("brush_strength", 0.0)) - 0.9) < 0.001 and abs(float(pt.params.get("grain", 0.0)) - 0.06) < 0.001 and abs(float(pt.params.get("vignette", 0.0)) - 0.42) < 0.001, "r19 Painterly high reads saved sliders 0.90 / 0.060 / 0.42 (enabled)")
	var custom: Dictionary = defaults.duplicate()
	custom["painterly"] = false
	custom["painterly_strength"] = 0.55
	custom["painterly_grain"] = 0.12
	custom["painterly_vignette"] = 0.6
	pt.apply_quality("medium", custom)
	_check(not bool(pt.params.get("enabled", true)) and abs(float(pt.params.get("brush_strength", 0.0)) - 0.55) < 0.001 and abs(float(pt.params.get("grain", 0.0)) - 0.12) < 0.001 and abs(float(pt.params.get("vignette", 0.0)) - 0.6) < 0.001, "r19 Painterly medium keeps custom 0.55/0.12/0.6 but honours painterly=false")
	pt.apply_quality("ultra", {"painterly_strength": 9.0, "painterly_grain": 9.0, "painterly_vignette": -9.0})
	_check(bool(pt.params.get("enabled", false)) and abs(float(pt.params.get("brush_strength", 0.0)) - 1.0) < 0.001 and abs(float(pt.params.get("grain", 0.0)) - 0.2) < 0.001 and abs(float(pt.params.get("vignette", 0.0))) < 0.001, "r19 Painterly clamps out-of-range slider values (strength 1.0 / grain 0.2 / vignette 0.0)")
	pt.free()

	# ---- 3) motion constants + screen transition
	game.save = game._default_save()
	game.save_path = tmp_path
	game.motion_enabled = true
	game.show_screen("adventure", {"fresh": true})
	_check(game.MOTION_SCREEN_MS >= 120 and game.MOTION_SCREEN_MS <= 220 and game.MOTION_MODAL_MS >= 120 and game.MOTION_MODAL_MS <= 220 and game.MOTION_PANEL_MS >= 120 and game.MOTION_PANEL_MS <= 220 and game.MOTION_PAPER_MS >= 120 and game.MOTION_PAPER_MS <= 220, "r19 all motion durations within 120–220ms (screen %d / modal %d / panel %d / paper %d)" % [game.MOTION_SCREEN_MS, game.MOTION_MODAL_MS, game.MOTION_PANEL_MS, game.MOTION_PAPER_MS])
	_check(int(game.motion_counts.get("screen", 0)) >= 1 and game.screen_host.modulate.a < 0.9, "r19 show_screen triggers screen fade (count %d, alpha starts %.2f)" % [int(game.motion_counts.get("screen", 0)), float(game.screen_host.modulate.a)])
	await create_timer(0.35).timeout
	_check(abs(float(game.screen_host.modulate.a) - 1.0) < 0.01, "r19 screen fade settles at alpha 1 after 160ms")

	# ---- 4) settings modal: controls + modal motion
	var modal_before: int = int(game.motion_counts.get("modal", 0))
	game.show_settings_modal()
	_check(game.settings_panel_ref != null and int(game.motion_counts.get("modal", 0)) == modal_before + 1 and float(game.settings_panel_ref.modulate.a) < 0.5 and game.settings_panel_ref.position.y > 0.5, "r19 show_settings_modal starts modal fade + 6px rise (alpha %.2f, y %.1f)" % [float(game.settings_panel_ref.modulate.a), float(game.settings_panel_ref.position.y)])
	_check(game.settings_painterly_toggle != null and game.settings_painterly_toggle.text.begins_with("Painterly filter") and game.settings_painterly_toggle.text.contains("   ● On"), "r19 settings modal exposes Painterly filter toggle (● On)")
	_check(game.settings_painterly_sliders.has("strength") and game.settings_painterly_sliders.has("grain") and game.settings_painterly_sliders.has("vignette"), "r19 settings modal exposes 3 painterly sliders (strength / grain / vignette)")
	_check(abs(float(game.settings_painterly_sliders["strength"].value) - 0.9) < 0.001 and abs(float(game.settings_painterly_sliders["grain"].value) - 0.06) < 0.001 and abs(float(game.settings_painterly_sliders["vignette"].value) - 0.42) < 0.001, "r19 slider widgets start at 0.90 / 0.060 / 0.42")
	_check(game.settings_preset_desc_lbl != null and game.settings_preset_desc_lbl.text.contains("painterly filter standard") and game.settings_cur_lbl != null and game.settings_cur_lbl.text.contains("Painterly filter On"), "r19 preset description + current summary mention painterly state")
	await create_timer(0.32).timeout
	_check(abs(float(game.settings_panel_ref.modulate.a) - 1.0) < 0.01 and game.settings_panel_ref.position == Vector2.ZERO, "r19 modal fade + rise ends at alpha 1 and exact (0,0) position")

	# ---- 5) quality tier linkage
	var ultra_b: Button = _find_button(game.overlay_host, "Epic")
	_check(ultra_b != null, "r19 settings has Epic preset button")
	if ultra_b != null:
		ultra_b.pressed.emit()
		await _step()
	var sp_u: Dictionary = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "ultra" and bool(game.save.settings.painterly) and abs(float(game.save.settings.painterly_strength) - 1.0) < 0.001 and abs(float(game.save.settings.painterly_grain) - 0.07) < 0.001 and abs(float(game.save.settings.painterly_vignette) - 0.48) < 0.001, "r19 Epic preset links painterly to 1.00 / 0.070 / 0.48 (preference stays on)")
	_check(bool(sp_u.get("enabled", false)) and abs(float(sp_u.get("brush_strength", 0.0)) - 1.0) < 0.001 and abs(float(sp_u.get("grain", 0.0)) - 0.07) < 0.001 and abs(float(sp_u.get("vignette", 0.0)) - 0.48) < 0.001 and str(sp_u.get("quality", "")) == "ultra", "r19 Scene3D painterly params live-applied ultra 1.00 / 0.070 / 0.48")
	var low_b: Button = _find_button(game.overlay_host, "Low")
	_check(low_b != null, "r19 settings has Low preset button")
	if low_b != null:
		low_b.pressed.emit()
		await _step()
	var sp_l: Dictionary = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "low" and bool(game.save.settings.painterly) and abs(float(game.save.settings.painterly_strength) - 1.0) < 0.001 and abs(float(game.save.settings.painterly_grain) - 0.07) < 0.001 and abs(float(game.save.settings.painterly_vignette) - 0.48) < 0.001, "r19 Low preset preserves painterly preference (true) + slider values 1.00 / 0.070 / 0.48")
	_check(not bool(sp_l.get("enabled", true)) and str(sp_l.get("quality", "")) == "low", "r19 Low tier forces painterly off in Scene3D")
	_check(game.settings_painterly_state_lbl != null and game.settings_painterly_state_lbl.text.contains("Low preset forces the painterly filter off") and game.settings_painterly_state_lbl.text.contains("preferences kept"), "r19 Low tier state note: Low preset forces the painterly filter off · preferences kept")
	_check(abs(float(game.settings_painterly_sliders["strength"].value) - 1.0) < 0.001 and game.settings_painterly_state_lbl.text.contains("1.00"), "r19 Low tier UI keeps showing preserved slider values (1.00)")
	var med_b: Button = _find_button(game.overlay_host, "Medium")
	_check(med_b != null, "r19 settings has Medium preset button")
	if med_b != null:
		med_b.pressed.emit()
		await _step()
	var sp_m: Dictionary = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "medium" and bool(sp_m.get("enabled", false)) and abs(float(sp_m.get("brush_strength", 0.0)) - 0.75) < 0.001 and abs(float(sp_m.get("grain", 0.0)) - 0.045) < 0.001 and abs(float(sp_m.get("vignette", 0.0)) - 0.36) < 0.001, "r19 Medium preset links painterly 0.75 / 0.045 / 0.36 and re-enables filter")
	_check(abs(float(game.settings_painterly_sliders["strength"].value) - 0.75) < 0.001 and abs(float(game.settings_painterly_sliders["grain"].value) - 0.045) < 0.001 and abs(float(game.settings_painterly_sliders["vignette"].value) - 0.36) < 0.001, "r19 Medium preset refreshes slider widgets to 0.75 / 0.045 / 0.36")

	# ---- 6) sliders live apply + persist + labels
	var sld_s: HSlider = game.settings_painterly_sliders["strength"]
	sld_s.value = 0.55
	await _step()
	var sp_s: Dictionary = game.scene3d.get_painterly_params()
	_check(abs(float(game.save.settings.painterly_strength) - 0.55) < 0.001 and abs(float(sp_s.get("brush_strength", 0.0)) - 0.55) < 0.001, "r19 Brush strength slider 0.55 persists + live-applies to Scene3D")
	var sld_g: HSlider = game.settings_painterly_sliders["grain"]
	sld_g.value = 0.12
	var sld_v: HSlider = game.settings_painterly_sliders["vignette"]
	sld_v.value = 0.65
	await _step()
	var sp_c: Dictionary = game.scene3d.get_painterly_params()
	_check(abs(float(game.save.settings.painterly_grain) - 0.12) < 0.001 and abs(float(game.save.settings.painterly_vignette) - 0.65) < 0.001 and abs(float(sp_c.get("grain", 0.0)) - 0.12) < 0.001 and abs(float(sp_c.get("vignette", 0.0)) - 0.65) < 0.001, "r19 Canvas grain 0.12 + Vignette 0.65 persist + live-apply to Scene3D")
	_check(game.settings_painterly_value_lbls["strength"].text == "0.55" and game.settings_painterly_value_lbls["grain"].text == "0.120" and game.settings_painterly_value_lbls["vignette"].text == "0.65", "r19 live value labels update to 0.55 / 0.120 / 0.65")
	_check(game.settings_painterly_state_lbl.text.contains("0.55") and game.settings_painterly_state_lbl.text.contains("0.120") and game.settings_painterly_state_lbl.text.contains("0.65"), "r19 live state note shows 0.55 / 0.120 / 0.65")
	_check(game.settings_cur_lbl.text.contains("Painterly filter On") and game.settings_cur_lbl.text.contains("Medium"), "r19 live summary shows Medium tier + Painterly filter On")
	var disk_r19: Dictionary = _r15_read_disk_save(tmp_abs)
	_check(abs(float(disk_r19.get("settings", {}).get("painterly_strength", 0.0)) - 0.55) < 0.001 and abs(float(disk_r19.get("settings", {}).get("painterly_grain", 0.0)) - 0.12) < 0.001 and abs(float(disk_r19.get("settings", {}).get("painterly_vignette", 0.0)) - 0.65) < 0.001 and str(disk_r19.get("settings", {}).get("quality", "")) == "medium", "r19 painterly slider values + medium tier persisted to disk json")

	# ---- 7) master toggle off/on at medium (keeps sliders)
	var pg_before: int = int(game.motion_counts.get("modal", 0))
	game.settings_painterly_toggle.pressed.emit()
	await _step()
	var sp_off: Dictionary = game.scene3d.get_painterly_params()
	_check(not bool(game.save.settings.painterly) and not bool(sp_off.get("enabled", true)) and abs(float(sp_off.get("brush_strength", 0.0)) - 0.55) < 0.001 and abs(float(sp_off.get("grain", 0.0)) - 0.12) < 0.001, "r19 Painterly filter toggle off at medium: painterly=false, filter disabled, custom sliders kept 0.55/0.12")
	_check(game.settings_painterly_toggle.text.contains("   ○ Off") and int(game.motion_counts.get("modal", 0)) == pg_before + 1, "r19 toggle rebuilds modal with ○ Off and replays modal motion")
	_check(game.settings_painterly_state_lbl.text.contains("Painterly filter off · preferences kept") and game.settings_painterly_state_lbl.text.contains("preferences kept") and game.settings_cur_lbl.text.contains("Painterly filter Off"), "r19 toggle off state note + summary: Off / Painterly filter Off")
	game.settings_painterly_toggle.pressed.emit()
	await _step()
	var sp_on: Dictionary = game.scene3d.get_painterly_params()
	_check(bool(game.save.settings.painterly) and bool(sp_on.get("enabled", false)) and abs(float(sp_on.get("brush_strength", 0.0)) - 0.55) < 0.001 and game.settings_painterly_toggle.text.contains("   ● On"), "r19 Painterly filter toggle back on restores enabled with custom 0.55 + ● On")

	# ---- 8) reset defaults + close
	var reset_b: Button = _find_button(game.overlay_host, "Restore defaults")
	_check(reset_b != null, "r19 settings has Restore defaults button")
	if reset_b != null:
		reset_b.pressed.emit()
		await _step()
	var sp_d: Dictionary = game.scene3d.get_painterly_params()
	_check(str(game.save.settings.quality) == "high" and bool(game.save.settings.painterly) and abs(float(sp_d.get("brush_strength", 0.0)) - 0.9) < 0.001 and abs(float(sp_d.get("grain", 0.0)) - 0.06) < 0.001 and abs(float(sp_d.get("vignette", 0.0)) - 0.42) < 0.001 and bool(sp_d.get("enabled", false)), "r19 Restore defaults restores High + painterly 0.90 / 0.060 / 0.42 enabled")
	var done_b: Button = _find_button(game.overlay_host, "Done")
	if done_b != null:
		done_b.pressed.emit()
		await _step()
	_check(game.overlay_host.get_child_count() == 0 and not game.settings_open, "r19 Done closes settings modal and resets settings_open")

	# ---- 9) motion off switch + paper reveal on overlay panels
	game.motion_enabled = false
	var mc_before: int = int(game.motion_counts.get("screen", 0)) + int(game.motion_counts.get("modal", 0)) + int(game.motion_counts.get("paper", 0))
	game.show_screen("home")
	await _step()
	_check(int(game.motion_counts.get("screen", 0)) + int(game.motion_counts.get("modal", 0)) + int(game.motion_counts.get("paper", 0)) == mc_before and abs(float(game.screen_host.modulate.a) - 1.0) < 0.001, "r19 motion_enabled=false skips transitions/panels and forces screen alpha 1")
	game.motion_enabled = true
	game.show_screen("adventure", {"fresh": true})
	await _step()
	var paper_before: int = int(game.motion_counts.get("paper", 0))
	game.show_character_panel()
	_check(int(game.motion_counts.get("paper", 0)) == paper_before + 1 and game.char_panel_paper != null and game.char_panel_paper.modulate.a < 0.5, "r19 show_character_panel triggers paper reveal motion (count %d→%d, alpha starts %.2f)" % [paper_before, int(game.motion_counts.get("paper", 0)), float(game.char_panel_paper.modulate.a) if game.char_panel_paper != null else -1.0])
	await _step()
	var paper_open_count: int = int(game.motion_counts.get("paper", 0))
	game.show_character_panel()
	await _step()
	_check(int(game.motion_counts.get("paper", 0)) == paper_open_count, "r19 re-rendering an already-open character panel does not replay the paper reveal")
	await create_timer(0.38).timeout
	await _step()
	_check(abs(float(game.char_panel_paper.modulate.a) - 1.0) < 0.01 and game.overlay_host.find_child("MotionPageCover", true, false) == null, "r19 paper reveal settles: panel alpha 1 and temporary MotionPageCover freed")
	game.close_character_panel()
	await _step()
	game.show_casebook_panel()
	await _step()
	_check(int(game.motion_counts.get("paper", 0)) == paper_open_count + 1 and game.casebook_panel_paper != null, "r19 show_casebook_panel also plays paper reveal")
	game.close_casebook_panel()
	await _step()

	# ---- 10) restore
	game.save = keep_save
	game.save_path = keep_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not FileAccess.file_exists(tmp_abs), "r19 state restored (adventure, no overlay, temp save removed)")
	print("[smoke] ---- R19 done ----")

func _run_r20_tests(game: Node, ds: Node) -> void:
	print("[smoke] ---- R20 town atmosphere + NPC markers v4 + tooltip v4 + audio ----")
	var keep_save: Dictionary = game.save
	var keep_path: String = game.save_path
	var tmp_path: String = "res://.cache/smoke_r20_save.json"
	var tmp_abs: String = ProjectSettings.globalize_path(tmp_path)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.cache"))
	game.save = game._default_save()
	game.save_path = tmp_path
	game.write_save()
	game._apply_settings(true)
	game.show_screen("adventure", {"fresh": true})
	game._crpg_sync_world_state()
	await _step()
	var s3d = game.scene3d
	var info: Dictionary = s3d.town_atmosphere_info()

	# ---- 1) Scene3D town atmosphere construction
	_check(bool(info.get("rain", false)) and s3d.particles_town_rain != null and int(info.get("rain_amount", 0)) >= 300 and float(info.get("rain_lifetime", 0.0)) >= 1.0, "r20 town rain GPUParticles3D built (amount=%d lifetime=%.2f)" % [int(info.get("rain_amount", 0)), float(info.get("rain_lifetime", 0.0))])
	_check(absf(float(info.get("rain_lean_deg", 0.0)) - 12.0) < 1.2, "r20 rain streaks lean ~12° toward +X (got %.2f°)" % float(info.get("rain_lean_deg", 0.0)))
	var rain_pm: ParticleProcessMaterial = s3d.particles_town_rain.process_material
	_check(rain_pm != null and rain_pm.emission_shape == ParticleProcessMaterial.EMISSION_SHAPE_BOX and s3d.particles_town_rain.draw_pass_1 is BoxMesh and s3d.particles_town_rain.preprocess >= 1.0, "r20 rain uses BOX emitter + thin BoxMesh streak + preprocess")
	_check(int(info.get("mist", 0)) >= 5 and int(info.get("mist_visible", 0)) == int(info.get("mist", 0)), "r20 drifting mist patches built and visible in adventure (%d/%d)" % [int(info.get("mist_visible", 0)), int(info.get("mist", 0))])
	_check(int(info.get("puddles", 0)) >= 8 and int(info.get("lamp_streaks", 0)) == 6, "r20 wet ground: %d puddles + 6 warm lamp reflections" % int(info.get("puddles", 0)))
	_check(int(info.get("wet_mats", 0)) >= 4, "r20 wet cobble / plaza / water materials retuned (%d mats)" % int(info.get("wet_mats", 0)))
	var cobble_ok: bool = true
	var water_ok: bool = false
	var cobble_n: int = 0
	for m_v in s3d._town_wet_mats:
		var bm: BaseMaterial3D = m_v
		if bm.resource_name == "tw_water":
			water_ok = bm.roughness <= 0.12 and bm.metallic >= 0.2 and bm.metallic_specular >= 0.8
		else:
			cobble_n += 1
			if bm.roughness > 0.35 or bm.metallic < 0.05:
				cobble_ok = false
	_check(cobble_ok and water_ok and cobble_n >= 3, "r20 cobble roughness ≤0.35 + metallic + water mirror-gloss (cobbles=%d water_ok=%s)" % [cobble_n, str(water_ok)])
	var streak_mat_ok: bool = false
	if s3d._town_lamp_streaks.size() > 0:
		var sm: MeshInstance3D = s3d._town_lamp_streaks[0]
		var smat: StandardMaterial3D = (sm.mesh as QuadMesh).material as StandardMaterial3D
		streak_mat_ok = smat != null and smat.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and smat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and smat.albedo_texture != null
	_check(streak_mat_ok, "r20 lamp reflection streaks use ADD unshaded gradient quads")

	# ---- 2) high-quality state: rain emitting, fog breathing
	_check(bool(info.get("rain_emitting", false)) and s3d._q_particles and s3d.particles_town_rain.visible, "r20 high quality: rain particles emitting + visible")
	var fog_now: float = float(info.get("fog_density", 0.0))
	var fog_base: float = float(info.get("fog_base", 0.0))
	_check(fog_base >= 0.006 and fog_now >= fog_base * 0.90 and fog_now <= fog_base * 1.10 and float(info.get("fog_energy", 0.0)) >= 0.58 and fog_now > 0.0050, "r20 town fog richer & breathing (density %.5f base %.5f energy %.3f)" % [fog_now, fog_base, float(info.get("fog_energy", 0.0))])

	# ---- 3) gas-lamp flicker deterministic range
	var fmin: float = 99.0
	var fmax: float = -99.0
	var fbad: int = 0
	for k in range(0, 90):
		for ii in range(6):
			var fv: float = s3d.town_lamp_flicker(float(k) * 0.37 + 0.11, ii)
			fmin = minf(fmin, fv)
			fmax = maxf(fmax, fv)
			if fv < 0.65 or fv > 1.25:
				fbad += 1
	_check(fbad == 0 and fmin < 0.86 and fmax > 1.08, "r20 gas-lamp flicker stays in 0.65–1.25 with slow dips/flares (min %.3f max %.3f bad=%d)" % [fmin, fmax, fbad])
	_check(s3d.town_lamp_flicker(2.345, 2) == s3d.town_lamp_flicker(2.345, 2), "r20 lamp flicker is deterministic")
	await create_timer(0.12).timeout
	var lamp0: OmniLight3D = s3d._town_lights[0]
	var exp_e: float = float(lamp0.get_meta("base_energy", 1.0)) * s3d.town_lamp_flicker(s3d._atmo_t, 0)
	_check(absf(lamp0.light_energy - exp_e) < 0.02 and s3d._atmo_t > 0.05, "r20 lamp energy driven by R20 flicker (energy %.3f expected %.3f at t=%.2f)" % [lamp0.light_energy, exp_e, s3d._atmo_t])

	# ---- 4) low quality turns particles (rain + mist) off; medium restores
	game.save.settings.quality = "low"
	game._apply_settings(true)
	await _step()
	await _step()
	var info_low: Dictionary = s3d.town_atmosphere_info()
	_check(not bool(info_low.get("rain_emitting", true)) and not s3d.particles_town_rain.emitting and not s3d.particles_town_rain.visible and int(info_low.get("mist_visible", 1)) == 0 and not s3d._q_particles, "r20 low quality turns rain + mist particles off (mist_visible=%d)" % int(info_low.get("mist_visible", -1)))
	_check(float(info_low.get("fog_base", 0.0)) >= 0.006 and s3d._town_puddles.size() >= 8, "r20 low quality keeps fog / puddles / reflections (no particles only)")
	game.save.settings.quality = "medium"
	game._apply_settings(true)
	await _step()
	await _step()
	var info_med: Dictionary = s3d.town_atmosphere_info()
	_check(bool(info_med.get("rain_emitting", false)) and int(info_med.get("mist_visible", 0)) == int(info_med.get("mist", -1)) and s3d._q_particles, "r20 medium quality restores rain + mist")
	game.save.settings.quality = "high"
	game._apply_settings(true)
	await _step()
	await _step()

	# ---- 5) CrpgWorld: NPC state captions + halo rings (markers v4)
	var w = game.crpg_world
	_check(w != null and w.npc_nodes.size() == 5, "r20 crpg world has 5 NPC marker records")
	var pure_ok: bool = w._npc_state_caption("locked") == "Locked" and w._npc_state_caption("available") == "Talk" and w._npc_state_caption("active") == "In progress" and w._npc_state_caption("ready") == "Reward ready" and w._npc_state_caption("claimed") == "Completed"
	_check(pure_ok, "r20 NPC state captions map locked/available/active/ready/claimed")
	var ids: Array = w.npc_nodes.keys()
	var test_states: Array = ["available", "ready", "active", "claimed", "locked"]
	var smap: Dictionary = {}
	for i in range(ids.size()):
		smap[str(ids[i])] = str(test_states[i % test_states.size()])
	w.set_npc_states(smap)
	var cap_ok: bool = true
	var halo_ok: bool = true
	var halo_col_ok: bool = true
	for i in range(ids.size()):
		var rec: Dictionary = w.npc_nodes[ids[i]]
		var st: String = str(smap[str(ids[i])])
		var cap: Label = rec.get("ui_state_lbl")
		var halo: MeshInstance3D = rec.get("marker_halo")
		var hmat: StandardMaterial3D = rec.get("marker_halo_mat")
		var plate: PanelContainer = rec.get("ui_plate")
		if cap == null or cap.text != w._npc_state_caption(st):
			cap_ok = false
		if cap != null and cap.get_parent() != plate.find_child("PlateCol", true, false):
			cap_ok = false
		if halo == null or hmat == null or halo.visible != (st != "locked"):
			halo_ok = false
		if st == "ready" and halo != null:
			if hmat.emission_energy_multiplier < 2.0 or hmat.emission.r < 0.6 or hmat.emission.g < 0.5:
				halo_col_ok = false
		if st == "claimed" and halo != null and hmat.emission_energy_multiplier > 1.2:
			halo_col_ok = false
	_check(cap_ok, "r20 every NPC plate shows a 2-line name + state caption (v4)")
	_check(halo_ok, "r20 every NPC has a halo ring, hidden for locked / visible otherwise")
	_check(halo_col_ok, "r20 halo colour/energy follows state (ready gold 2.4 / claimed green ≤0.9)")
	var hi: int = 1
	var h0: float = float((w.npc_nodes[ids[hi]].marker_halo as MeshInstance3D).rotation.y)
	w._process_npcs(0.1)
	var h1: float = float((w.npc_nodes[ids[hi]].marker_halo as MeshInstance3D).rotation.y)
	_check(h1 > h0, "r20 halo ring spins in _process_npcs (%.2f→%.2f)" % [h0, h1])
	# restore real states from the (fresh) save
	w.set_npc_states({})
	game._crpg_sync_world_state()

	# ---- 6) hover tooltip v4 (old-paper card: title / state / detail / action)
	var npcs: Array = ds.crpg_npcs()
	var npc0: Dictionary = npcs[0]
	game._on_crpg_hover_changed(str(npc0.get("id", "")), Vector2(700, 420), "npc")
	_check(game.crpg_tooltip != null and game.crpg_tooltip.visible and game.crpg_tooltip is KQPaperPanel and (game.crpg_tooltip as KQPaperPanel).variant == "paper", "r20 tooltip v4 is an old-paper KQPaperPanel")
	_check(game.crpg_tooltip_title != null and game.crpg_tooltip_title.text.contains(str(npc0.get("full_name", ""))) and game.crpg_tooltip_state != null and game.crpg_tooltip_state.text == "Talk" and game.crpg_tooltip_sub != null and game.crpg_tooltip_sub.text.contains("not met yet") and game.crpg_tooltip_lbl.text.begins_with("Left-click to talk"), "r20 NPC tooltip: title=%s / state=%s / sub=%s / action begins Left-click to talk" % [game.crpg_tooltip_title.text, game.crpg_tooltip_state.text, game.crpg_tooltip_sub.text])
	var tr: Rect2 = game.crpg_tooltip.get_global_rect()
	_check(tr.size.x >= 316.0 and tr.size.x <= 760.0 and tr.size.y >= 64.0 and tr.size.y <= 130.0 and tr.position.x >= 7.0 and tr.position.y >= 69.0 and tr.end.x <= 1433.0 and tr.end.y <= 853.0, "r20 NPC tooltip card sized %.0fx%.0f and clamped inside 1440x860 (rect=%s)" % [tr.size.x, tr.size.y, str(tr)])
	var locked_id: String = ""
	var locked_stage: int = -1
	for n in npcs:
		var si: int = game._crpg_stage_idx_for_npc(str(n.get("id", "")))
		if si >= 0 and game._crpg_stage_state(si) == "locked":
			locked_id = str(n.get("id", ""))
			locked_stage = si
			break
	_check(locked_id != "", "r20 fresh save exposes a locked gate NPC (stage %d)" % locked_stage)
	if locked_id != "":
		var unlock_txt: String = str(int(ds.campaign()[locked_stage].get("unlockAt", 0)))
		game._on_crpg_hover_changed(locked_id, Vector2(700, 420), "npc")
		_check(game.crpg_tooltip_state.text == "Locked" and game.crpg_tooltip_sub.text.contains("unlocks at " + unlock_txt + " Karma") and game.crpg_tooltip_sub.text.contains("now 0"), "r20 locked NPC tooltip: state Locked + unlocks at %s Karma hint (sub=%s)" % [unlock_txt, game.crpg_tooltip_sub.text])
	# hotspot tooltips: first available spot + thread clue
	var spot_clue: Dictionary = {}
	var thread_clue: Dictionary = {}
	for c in ds.rpg_clues():
		if game._crpg_hotspot_state_for(c) != "available":
			continue
		if str(c.get("kind", "")) == "thread" and thread_clue.is_empty():
			thread_clue = c
		elif str(c.get("kind", "")) != "thread" and spot_clue.is_empty():
			spot_clue = c
	_check(not spot_clue.is_empty() and not thread_clue.is_empty(), "r20 fresh save has an available spot clue and a thread clue")
	if not spot_clue.is_empty():
		game._on_crpg_hover_changed(str(spot_clue.get("id", "")), Vector2(560, 430), "hotspot")
		_check(game.crpg_tooltip_title.text == str(spot_clue.get("title", "")) and game.crpg_tooltip_state.text == "Click to investigate" and game.crpg_tooltip_sub.text.contains("Scene clue") and game.crpg_tooltip_sub.text.contains("White check") and game.crpg_tooltip_lbl.text.begins_with("Left-click to investigate"), "r20 spot tooltip: title %s / Click to investigate / Scene clue / White check / Left-click to investigate" % str(spot_clue.get("title", "")))
		var tr2: Rect2 = game.crpg_tooltip.get_global_rect()
		_check(tr2.end.x <= 1433.0 and tr2.end.y <= 853.0 and tr2.position.x >= 7.0 and tr2.position.y >= 69.0, "r20 spot tooltip clamped in viewport (rect=%s)" % str(tr2))
	if not thread_clue.is_empty():
		game._on_crpg_hover_changed(str(thread_clue.get("id", "")), Vector2(560, 430), "hotspot")
		_check(game.crpg_tooltip_title.text == str(thread_clue.get("title", "")) and game.crpg_tooltip_state.text == "Click to read thread" and game.crpg_tooltip_sub.text.contains("Thread stand") and game.crpg_tooltip_lbl.text.begins_with("Left-click to read thread"), "r20 thread tooltip: title %s / Click to read thread / Thread stand / Left-click to read thread" % str(thread_clue.get("title", "")))
	# pickup tooltip
	var pk0: Dictionary = ds.crpg_world().get("pickups", [])[0]
	game._on_crpg_hover_changed(str(pk0.get("id", "")), Vector2(560, 430), "pickup")
	var pk_note: String = str(pk0.get("note", ""))
	if pk_note.length() > 40:
		pk_note = pk_note.substr(0, 40) + "…"
	var pk_sub_ok: bool = game.crpg_tooltip_sub.text != "" and (game.crpg_tooltip_sub.text == pk_note if pk_note != "" else true)
	_check(game.crpg_tooltip_title.text == str(pk0.get("name", "")) and game.crpg_tooltip_state.text == "Loose page" and game.crpg_tooltip_lbl.text.begins_with("Left-click to pick up") and pk_sub_ok, "r20 pickup tooltip: title %s / Loose page / note / Left-click to pick up" % str(pk0.get("name", "")))
	game._on_crpg_hover_cleared()
	_check(not game.crpg_tooltip.visible and game.crpg_hover_id == "", "r20 hover cleared hides tooltip v4")

	# ---- 7) audio: sfx hooks + town rain ambience
	_check(game.sfx_players.has("click") and game.sfx_players.has("notify") and game.sfx_players.has("success") and game.sfx_players.has("error"), "r20 4 UI sfx players loaded (click/notify/success/error)")
	var wav_ok: bool = game.ambient_stream is AudioStreamWAV and game.ambient_player != null
	if wav_ok:
		var aw: AudioStreamWAV = game.ambient_stream
		wav_ok = aw.loop_mode == AudioStreamWAV.LOOP_FORWARD and aw.loop_begin == 0
	_check(wav_ok and game.ambient_player != null and game.ambient_stream != null and game.ambient_town, "r20 rain loop WAV (LOOP_FORWARD) + ambience on in adventure (ambient_town=true)")
	_check(game.ambient_stream != null and game.ambient_stream.get_length() >= 7.9 and game.ambient_stream.get_length() <= 8.1, "r20 rain ambience loop is 8.0s (%0.2fs)" % (game.ambient_stream.get_length() if game.ambient_stream != null else -1.0))
	var clk0: int = int(game.sfx_counts.get("click", 0))
	game._play_sfx("click")
	_check(int(game.sfx_counts.get("click", 0)) == clk0 + 1, "r20 _play_sfx('click') increments count")
	var n0: int = int(game.sfx_counts.get("notify", 0))
	game._crpg_open_dialogue(str(npc0.get("id", "")))
	_check(int(game.sfx_counts.get("notify", 0)) == n0 + 1 and game.crpg_dialog_open, "r20 opening NPC dialogue plays notify")
	var c1: int = int(game.sfx_counts.get("click", 0))
	game._crpg_close_dialogue()
	_check(int(game.sfx_counts.get("click", 0)) == c1 + 1 and not game.crpg_dialog_open, "r20 closing dialogue plays click")
	var cb0: int = int(game.sfx_counts.get("click", 0))
	var bar_b: Button = game._crpg_bar_btn("Test bar", false, func(): pass)
	bar_b.pressed.emit()
	_check(int(game.sfx_counts.get("click", 0)) == cb0 + 1, "r20 Hud bar buttons play click sfx")
	bar_b.free()
	var vb20 := VBoxContainer.new()
	game._crpg_add_choice(vb20, "Test option", false, func(): pass)
	var ch_b: Button = vb20.get_child(0) as Button
	var cc0: int = int(game.sfx_counts.get("click", 0))
	if ch_b != null:
		ch_b.pressed.emit()
	_check(ch_b != null and int(game.sfx_counts.get("click", 0)) == cc0 + 1, "r20 dialogue choice buttons play click sfx")
	vb20.free()
	var n1: int = int(game.sfx_counts.get("notify", 0))
	game._on_crpg_pickup(str(pk0.get("id", "")))
	_check(int(game.sfx_counts.get("notify", 0)) == n1 + 1 and bool(game._crpg_dict()["pages"].get(str(pk0.get("id", "")), false)), "r20 pickup plays notify + records page")
	# ambient follows screen: home off / study studio off / campaign on
	game.show_screen("home")
	await _step()
	_check(not game.ambient_town and not s3d.particles_town_rain.emitting, "r20 home stops rain ambience + rain particles")
	game.show_screen("campaign")
	await _step()
	_check(game.ambient_town and s3d.particles_town_rain.emitting and s3d.particles_town_rain.visible, "r20 campaign keeps rain ambience + town rain particles")
	game.show_screen("studio")
	await _step()
	_check(not game.ambient_town and not s3d.particles_town_rain.emitting, "r20 studio stops rain ambience + particles")
	# audio off guard
	game.audio_sfx_enabled = false
	var off_c0: int = int(game.sfx_counts.get("click", 0))
	game._play_sfx("click")
	_check(int(game.sfx_counts.get("click", 0)) == off_c0, "r20 audio_sfx_enabled=false gates sfx")
	game.audio_sfx_enabled = true

	# ---- 8) restore
	game.save = keep_save
	game.save_path = keep_path
	game.refresh_header()
	game.show_screen("adventure", {"fresh": true})
	game.refresh_header()
	game._crpg_refresh_all()
	await _step()
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	_check(game.current_screen == "adventure" and game.overlay_host.get_child_count() == 0 and not FileAccess.file_exists(tmp_abs) and game.ambient_town, "r20 state restored (adventure, ambience on, overlay clear, temp save removed)")
	print("[smoke] ---- R20 done ----")
