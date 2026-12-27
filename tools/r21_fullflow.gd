extends SceneTree
## R21 full-flow regression (v4.0): one fresh save, one real-window session, every screen + every system.
## Drives the core loop 看帖 → 写英文回复 → 评分 with genuine mouse events, then sweeps the other pages:
## launch → tutorial → adventure (hover / talk / pickup / 2d6 check) → studio → result → claim
## → archive 4 tabs → real threads (pure reading) → campaign → 角色 / 思维阁 / 书报亭 / 画质 / 教程 / 人设
## → casebook → save round-trip. Uses an isolated temp save and restores the original save_path.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r21_fullflow.gd

var game: Node
var main: Node
var s3d: Node
var ds: Node
var fails: int = 0
var passes: int = 0
var prev_path: String = ""
var tmp_path: String = "res://.cache/r21_fullflow_save.json"
var tmp_abs: String = ""

func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	ds = game.get_node("/root/DataStore")
	s3d = game.scene3d
	prev_path = game.save_path
	tmp_abs = ProjectSettings.globalize_path(tmp_path)
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	game._load_save(tmp_path)
	game.write_save()
	game.show_screen("launch")
	await _frames(10)
	print("[r21] ---- R21 full-flow regression: fresh save ----")

	# ============ 1. data inventory + fresh save baseline
	_check(ds.campaign().size() == 5 and ds.badges().size() == 12 and ds.real_items.size() == 20274, "data inventory: 5 stages / 12 badges / 20,274 real threads")
	var q_total: int = 0
	for st in ds.campaign():
		q_total += int((st.get("threads", []) as Array).size())
	_check(q_total == 20, "data inventory: 5 stages hold 20 questions (got %d)" % q_total)
	var rules21: Dictionary = ds.rpg_rules()
	var content21: Dictionary = ds.rpg_content
	_check((rules21.get("attributes", {}) as Dictionary).size() == 4 and (rules21.get("skills", {}) as Dictionary).size() == 6, "RPG rules: 4 attributes / 6 skills")
	_check(ds.rpg_clues().size() == 15 and ds.rpg_thoughts().size() == 8 and ds.rpg_shop_items().size() == 12, "RPG content: 15 clues / 8 thoughts / 12 stationery items")
	_check(int(game.save.karma) == 0 and int(game.save.coins) == 0 and int(game.save.stats.get("submissions", 0)) == 0 and not bool(game.save.get("tutorial_seen", true)), "fresh save baseline: karma 0 / coins 0 / 0 submissions / tutorial unseen")
	_check(game.save_path == tmp_path and FileAccess.file_exists(tmp_abs), "isolated temp save path active (%s)" % game.save_path)

	# ============ 2. launch page → tutorial (4 steps) → adventure (real clicks)
	_check(game.current_screen == "launch" and not game.header.visible, "launch screen active with header hidden")
	_check(_find_button(game, "Enter the Five Gates Plaza") != null and _find_button(game, "Field Guide") != null and _find_button(game, "Browse Real Threads first") != null, "launch page exposes 3 core CTAs (Enter the Five Gates Plaza / Field Guide / Browse Real Threads first)")
	_check(_find_label_prefix(game, "real MADOC posts") != null and _find_label(game, "5") != null and _find_label(game, "20,274") != null, "launch stats strip shows 5 scholar cats / 20,274 posts")
	var tut21: Dictionary = ds.crpg_tutorial()
	var tut_steps: Array = tut21.get("steps", [])
	_check(tut_steps.size() == 4, "tutorial data keeps 4 steps (got %d)" % tut_steps.size())
	await _click_control(_find_button(game, "Enter the Five Gates Plaza"))
	await _frames(5)
	_check(game.current_screen == "launch" and game.overlay_host.get_child_count() >= 1, "launch CTA opens tutorial overlay")
	_check(_find_label(game.overlay_host, str(tut21.get("title", "First time here? Follow 4 steps"))) != null, "tutorial modal title shown")
	_check(_find_button(game.overlay_host, "Browse Real Threads first") != null and _find_button(game.overlay_host, "Got it, I'll explore") != null, "tutorial modal offers 4-step exits (Browse Real Threads first / Got it, I'll explore)")
	var tb21: Button = _find_button(game.overlay_host, "Enter the Five Gates Plaza")
	_check(tb21 != null, "tutorial primary CTA present")
	if tb21 != null:
		await _click_control(tb21)
		await _frames(10)
	_check(game.current_screen == "adventure" and bool(game.save.get("tutorial_seen", false)), "tutorial CTA enters adventure and marks tutorial_seen")

	# ============ 3. adventure page (五门镇): world, HUD, atmosphere, ambience
	var w = game.crpg_world
	var cam: Camera3D = s3d.get_camera()
	_check(w != null and bool(w.active) and cam != null, "3D Five Gates town world + camera active")
	_check(game.header.visible, "header visible on adventure page")
	_check(w.npc_nodes.size() == 5 and w.hotspot_by_id.size() == 15 and w.pickups.size() == 5, "adventure: 5 NPCs / 15 clue hotspots / 5 lost pages")
	_check(game.crpg_casebook_open_btn != null and game.crpg_btn_shop != null, "HUD exposes Casebook Expand + Shop entries")
	var info21: Dictionary = s3d.town_atmosphere_info()
	_check(bool(info21.get("rain_emitting", false)) and int(info21.get("mist", 0)) >= 6 and int(info21.get("puddles", 0)) == 10 and int(info21.get("lamp_streaks", 0)) == 6, "town atmosphere live: rain emitting / >=6 mist / 10 puddles / 6 lamp streaks")
	_check(bool(game.ambient_town) and game.ambient_player != null and game.ambient_player.playing, "town rain ambience playing in adventure")
	_check(game.sfx_players.size() == 4, "4 sfx players ready (click/notify/success/error)")

	# ============ 4. real hover + real click on 学院猫·艾达 → dialogue (left portrait + right 6 voices)
	var ada_id: String = "npc_historian"
	var ada_xz: Vector2 = w.get_npc_xz(ada_id)
	var ada_scr: Vector2 = cam.unproject_position(Vector3(ada_xz.x, w.ground_height_at(ada_xz) + 1.05, ada_xz.y))
	await _move_mouse(ada_scr)
	await _frames(4)
	_check(game.crpg_tooltip.visible and game.crpg_tooltip_title.text.begins_with("Scholar Cat"), "hover Ada shows old-paper tooltip v4 (title=%s)" % game.crpg_tooltip_title.text)
	_check(game.crpg_tooltip_lbl.text.begins_with("Left-click to talk"), "tooltip action line Left-click to talk (got %s)" % game.crpg_tooltip_lbl.text)
	var k0: int = int(game.save.karma)
	await _click_canvas(ada_scr)
	await _frames(8)
	var waited: float = 0.0
	while not bool(game.crpg_dialog_open) and waited < 6.0:
		await create_timer(0.15).timeout
		waited += 0.15
		await _frames(2)
	_check(bool(game.crpg_dialog_open) and game.crpg_dialog_npc == ada_id, "real click on Ada walks over and auto-opens dialogue (waited %.1fs)" % waited)
	_check(game.save.crpg.met.has(ada_id) and int(game.save.karma) == k0 + 1, "first meet recorded + karma +1")
	_check(game.crpg_dialog.visible and game.crpg_portrait_frame != null and game.crpg_dialog.is_ancestor_of(game.crpg_portrait_frame), "dialogue embeds left portrait frame")
	_check(game.crpg_portrait_rig != null and game.crpg_portrait_rig.is_visible_in_tree(), "live painted portrait rig visible")
	_check(game.crpg_voice_column != null and game.crpg_voice_column.get_voice_count() == 6, "right inner-voice column shows 6 voices")
	_check(not w.nameplates_enabled, "world nameplates hidden while dialogue open")

	# ============ 5. 接取委托 → studio → write English reply → submit → score result
	var take_b: Button = _find_button(game.crpg_dialog, "Take the commission")
	_check(take_b != null, "dialogue offers Take the commission")
	await _click_control(take_b)
	await _frames(8)
	_check(game.current_screen == "studio" and game.active_stage_idx == 0, "Take the commission opens stage 0 studio")
	_check(game.editor_ref != null and game.word_lbl != null and _find_button(game, "Submit for a score") != null, "studio core controls present (editor / word counter / Submit)")
	_check(game.studio_commentary_box != null and game.studio_commentary_entries.size() >= 3, "studio empty-draft inner voices >= 3 cards (%d)" % game.studio_commentary_entries.size())
	game.editor_ref.text = "Medieval towns were dirty but organised."
	game._on_editor_changed()
	await _frames(4)
	_check(game.word_lbl.text.begins_with("6 / 100"), "typing updates live word counter (got %s)" % game.word_lbl.text)
	game._demo_fill_text()
	await _frames(5)
	var wc_demo: int = int(str(game.word_lbl.text).split(" ")[0].to_int())
	_check(wc_demo >= 100 and game.word_bar != null and game.word_bar.value >= 100.0, "demo reply >= 100 words updates counter + bar (got %s)" % game.word_lbl.text)
	_check(game.studio_commentary_entries.size() >= 2 and game.studio_commentary_entries.size() <= 4, "inner voices re-render 2-4 cards after typing (%d)" % game.studio_commentary_entries.size())
	_check(game.studio_commentary_count_lbl != null and game.studio_commentary_count_lbl.text != "", "inner-voice count label populated")
	var submit_b: Button = _find_button(game, "Submit for a score")
	await _click_control(submit_b)
	await _frames(4)
	await create_timer(0.35).timeout
	await _frames(4)
	_check(game.overlay_host.get_child_count() >= 1, "submit opens result modal")
	var score0: int = int(game.save.stages["0"].get("last_score", 0))
	var post_id0: String = str(game.save.stages["0"].get("task_id", ""))
	_check(int(game.save.stats.get("submissions", 0)) == 1 and int(game.save.stages["0"].get("attempts", 0)) == 1, "submission bookkeeping: 1 submission / stage 0 attempt 1")
	_check(score0 >= 85 and score0 <= 100, "local grader returns mastery score 0-100 (got %d)" % score0)
	_check(bool(game.save.stages["0"].get("mastered", false)) and bool(game.save.get("first_mission_done", false)), "stage 0 mastered + first_mission_done")
	_check(post_id0 != "" and (game.save.get("mastered_questions", []) as Array).has(post_id0), "per-question mastery recorded (%s)" % post_id0)
	var qp21: Dictionary = game.save.get("question_progress", {})
	_check(qp21.has(post_id0) and int(qp21[post_id0].get("best", 0)) == score0, "question_progress best matches score")
	_check((game.save.get("badges", []) as Array).size() >= 1 and (game.save.get("word_cards", {}) as Dictionary).size() >= 1, "first submit grants badge + word cards (badges=%d cards=%d)" % [(game.save.get("badges", []) as Array).size(), (game.save.get("word_cards", {}) as Dictionary).size()])
	_check(int(game.save.xp) > 0 and int(game.save.rpg.get("xp", 0)) > 0, "legacy XP + RPG XP awarded (xp=%d rpg_xp=%d)" % [int(game.save.xp), int(game.save.rpg.get("xp", 0))])
	_check(_find_button(game.overlay_host, "Return to the Five Gates Plaza to claim your reward") != null, "result modal offers Return to the Five Gates Plaza to claim your reward")
	_check(_find_label_contains(game.overlay_host, str(score0)) != null, "result modal shows the score (%d)" % score0)
	_check(_find_label_contains(game.overlay_host, "New badge") != null, "result modal celebrates New badge")
	var result_cta: Button = _find_button(game.overlay_host, "Return to the Five Gates Plaza to claim your reward")
	await _click_control(result_cta)
	await _frames(8)
	_check(game.current_screen == "adventure" and bool(game.crpg_dialog_open) and game.crpg_dialog_npc == ada_id, "result CTA returns to the Five Gates town and opens Ada dialogue")
	_check(game._crpg_stage_state(0) == "ready", "stage 0 state ready at Ada")

	# ============ 6. claim quest reward (legacy + RPG growth) → leave
	var k1: int = int(game.save.karma)
	var c1: int = int(game.save.coins)
	var x1: int = int(game.save.xp)
	var rep1: int = RpgSystem.get_reputation(game.save, "askhistorians")
	var claim_b: Button = _find_button(game.crpg_dialog, "Claim stage reward")
	_check(claim_b != null, "dialogue offers Claim stage reward")
	await _click_control(claim_b)
	await _frames(8)
	_check(bool(game.save.crpg.claimed.get("0", false)), "quest 0 claimed persisted")
	_check(int(game.save.karma) == k1 + 15 and int(game.save.coins) == c1 + 8 and int(game.save.xp) == x1 + 25, "claim legacy reward +15 karma / +8 coins / +25 xp (got +%d/+%d/+%d)" % [int(game.save.karma) - k1, int(game.save.coins) - c1, int(game.save.xp) - x1])
	_check(RpgSystem.get_reputation(game.save, "askhistorians") == rep1 + 10, "claim grants +10 AskHistorians reputation (%d -> %d)" % [rep1, RpgSystem.get_reputation(game.save, "askhistorians")])
	_check(game.crpg_reward_banner != null and game.crpg_reward_banner.visible, "reward banner visible after claim")
	_check(game.crpg_reward_box != null and _find_label(game.crpg_reward_box, "+15 Karma") != null and _find_label(game.crpg_reward_box, "+10 reputation · AskHistorians") != null and _find_label(game.crpg_reward_box, "+25 XP") != null, "reward banner lists +15 Karma / +10 reputation / +25 XP")
	_check(game._crpg_stage_state(0) == "claimed", "stage 0 state claimed")
	var leave_b: Button = _find_button(game.crpg_dialog, "Leave")
	_check(leave_b != null, "claimed dialogue offers Leave")
	if leave_b != null:
		await _click_control(leave_b)
		await _frames(5)
	_check(not bool(game.crpg_dialog_open) and w.nameplates_enabled, "Leave closes dialogue and restores world nameplates")

	# ============ 7. lost page pickup via real click
	w.warp_to(Vector2(-1.55, -0.55))
	await _frames(5)
	w.stop()
	await _frames(2)
	var pk_xz: Vector2 = w.get_pickup_xz("page_1")
	var pk_scr: Vector2 = cam.unproject_position(Vector3(pk_xz.x, w.ground_height_at(pk_xz) + 0.55, pk_xz.y))
	await _move_mouse(pk_scr)
	await _frames(4)
	_check(game.crpg_tooltip.visible and game.crpg_tooltip_lbl.text.begins_with("Left-click to pick up"), "hover lost page shows Left-click to pick up tooltip (got %s)" % game.crpg_tooltip_lbl.text)
	var k2: int = int(game.save.karma)
	var c2: int = int(game.save.coins)
	await _click_canvas(pk_scr)
	await _frames(6)
	_check(bool(game.save.crpg.pages.get("page_1", false)), "page_1 collected by real click")
	_check(int(game.save.karma) == k2 + 2 and int(game.save.coins) == c2 + 3, "page pickup reward +2 karma / +3 coins")
	_check(game.crpg_pages_lbl != null and game.crpg_pages_lbl.text.begins_with("Clues "), "HUD handbook tracks clues + pages (%s)" % (game.crpg_pages_lbl.text if game.crpg_pages_lbl != null else ""))

	# ============ 8. clue hotspot → 2d6 skill check modal → roll → clue bookkeeping
	var thread_id: String = "clue_askhistorians_thread"
	w.warp_to_hotspot(thread_id, 0.86)
	await _frames(6)
	w.stop()
	await _frames(3)
	var hs_xz: Vector2 = w.get_hotspot_xz(thread_id)
	var hs_scr: Vector2 = cam.unproject_position(Vector3(hs_xz.x, w.ground_height_at(hs_xz) + 0.78, hs_xz.y))
	await _move_mouse(hs_scr)
	await _frames(5)
	_check(game.crpg_tooltip.visible and game.crpg_tooltip_lbl.text.begins_with("Left-click to read thread"), "hover thread hotspot shows Left-click to read thread tooltip (got %s)" % game.crpg_tooltip_lbl.text)
	await _click_canvas(hs_scr)
	await _frames(8)
	_check(game.crpg_check_active and game.crpg_check_clue_id == thread_id, "real click opens 2d6 check modal for %s" % thread_id)
	_check(game.overlay_host.get_child_count() == 1 and game.crpg_check_die != null, "check modal visible with dice widget")
	_check(not w.nameplates_enabled and bool(w.input_locked), "world locked + nameplates hidden behind check modal")
	var roll_b: Button = _find_button(game.overlay_host, "Roll")
	_check(roll_b != null, "check modal has Roll · 2d6 button")
	game.set_rpg_rng_seed(20261226)
	if roll_b != null:
		await _click_control(roll_b)
		await _frames(4)
		await create_timer(0.85).timeout
		await _frames(5)
	_check(game.crpg_check_phase == "rolled" and not game.crpg_check_result.is_empty(), "dice settles into rolled result")
	_check(game.save.rpg.checks.has(thread_id), "check writes rpg.checks[%s]" % thread_id)
	var roll_ok: bool = bool(game.crpg_check_result.get("success", false))
	_check(roll_ok == RpgSystem.has_clue(game.save, thread_id), "check outcome matches clue bookkeeping (success=%s)" % str(roll_ok))
	var after_b: Button = _find_button(game.overlay_host, "Take the clue")
	if after_b == null:
		after_b = _find_button(game.overlay_host, "Come back later")
	_check(after_b != null, "rolled modal offers close button")
	if after_b != null:
		await _click_control(after_b)
		await _frames(6)
	_check(not game.crpg_check_active and game.overlay_host.get_child_count() == 0 and w.nameplates_enabled, "check modal closes and restores world")

	# ============ 9. archive page: 4 tabs (原帖 / 笔记本 / 单词卡片 / 徽章)
	await _click_control(_find_header_button("Archive"))
	await _frames(8)
	_check(game.current_screen == "archive" and game.archive_tab == "posts", "header Archive opens archive (posts tab)")
	_check(_find_label_prefix(game.screen_host, "Archive") != null and _find_button(game.screen_host, "Threads · 20") != null, "archive header + Threads · 20 tab render")
	var tab_nb: Button = _find_button(game.screen_host, "Notebook ·")
	_check(tab_nb != null, "archive tab Notebook present")
	if tab_nb != null:
		await _click_control(tab_nb)
		await _frames(8)
		_check(game.current_screen == "archive" and game.archive_tab == "notebook", "real click switches to Notebook tab")
		_check(_find_label_prefix(game.screen_host, "◆ Clue notes") != null, "notebook renders ◆ Clue notes block")
	var tab_cards: Button = _find_button(game.screen_host, "Word cards ·")
	_check(tab_cards != null, "archive tab Word cards present")
	if tab_cards != null:
		await _click_control(tab_cards)
		await _frames(8)
		_check(game.current_screen == "archive" and game.archive_tab == "cards", "real click switches to Word cards tab")
		var wc_keys: Array = (game.save.get("word_cards", {}) as Dictionary).keys()
		var wc_phrase: String = str((game.save.word_cards[wc_keys[0]] as Dictionary).get("phrase", "")) if wc_keys.size() > 0 else ""
		_check(wc_phrase != "" and _find_label_contains(game.screen_host, wc_phrase) != null, "word card from submission is listed (%s)" % wc_phrase)
	var tab_badges: Button = _find_button(game.screen_host, "Badges ·")
	_check(tab_badges != null, "archive tab Badges present")
	if tab_badges != null:
		await _click_control(tab_badges)
		await _frames(8)
		_check(game.current_screen == "archive" and game.archive_tab == "badges", "real click switches to Badges tab")
		_check(_find_label_prefix(game.screen_host, "BADGE WALL") != null and game.badge_wall_cards.size() == 12, "badge wall v4 renders 12 cards")
		_check(_find_label_contains(game.screen_host, "lit") != null, "badge wall shows lit progress")
		var tab_posts: Button = _find_button(game.screen_host, "Threads · 20")
		if tab_posts != null:
			await _click_control(tab_posts)
			await _frames(8)
		_check(game.archive_tab == "posts", "real click returns to Threads tab")

	# ============ 10. real threads library: pure reading, never scores or mutates save
	var before_real: String = JSON.stringify(game.save)
	await _click_control(_find_header_button("Real Threads"))
	await _frames(8)
	_check(game.current_screen == "real" and _find_label(game.screen_host, "Real Threads") != null, "header Real Threads opens real threads library")
	_check(_find_label_contains(game.screen_host, "MADOC posts · Reddit") != null, "real library shows 20,274 MADOC counter pill")
	game.show_real_modal(ds.real_items[0])
	await _frames(4)
	var real_close: Button = _find_button(game.overlay_host, "Close")
	_check(game.overlay_host.get_child_count() >= 1 and real_close != null, "real thread reader modal opens with Close")
	_check(_find_label_contains(game.overlay_host, "Reading only, never scored") != null, "real thread modal states Reading only, never scored")
	_check(_find_button(game.overlay_host, "Submit") == null and _find_button(game.overlay_host, "Submit for a score") == null, "real thread modal has no scoring/submit control")
	if real_close != null:
		await _click_control(real_close)
		await _frames(4)
	_check(game.overlay_host.get_child_count() == 0, "closing real thread returns to pure list")
	_check(JSON.stringify(game.save) == before_real, "reading real threads leaves the save byte-identical")

	# ============ 11. campaign page
	await _click_control(_find_header_button("Campaign"))
	await _frames(8)
	_check(game.current_screen == "campaign" and game.screen_host.get_child_count() > 0, "header Campaign opens campaign page")
	_check(_find_label_contains(game.screen_host, "5 stages") != null and _find_label_contains(game.screen_host, "Completion") != null, "campaign page shows 5-stage strip + Completion")
	_check(_find_label_contains(game.screen_host, "1 / 5") != null, "campaign progress reflects 1/5 mastered after stage 0")

	# ============ 12. header modals: 角色 / 思维阁 / 书报亭 / 画质 / 教程 / 人设
	await _click_control(_find_header_button("Character"))
	await _frames(8)
	_check(game.char_panel_open and game.overlay_host.get_child_count() == 1, "header Character opens character panel")
	_check(game.char_skill_rows.size() == 6 and game.char_attr_rows.size() == 4 and game.char_rep_rows.size() == 5, "character panel renders 6 skills / 4 attributes / 5 reputation rows")
	var c_close: Button = game.char_close_btn
	_check(c_close != null, "character panel exposes Close × button")
	if c_close != null:
		await _click_control(c_close)
		await _frames(6)
	_check(not game.char_panel_open and game.overlay_host.get_child_count() == 0, "Character panel closes back to campaign")
	await _click_control(_find_header_button("Thoughts"))
	await _frames(8)
	_check(game.thought_panel_open and game.thought_cards.size() == 8, "header Thoughts opens thought cabinet with 8 thoughts")
	var t_close: Button = game.thought_close_btn
	_check(t_close != null, "thought cabinet exposes Close × button")
	if t_close != null:
		await _click_control(t_close)
		await _frames(6)
	_check(not game.thought_panel_open and game.overlay_host.get_child_count() == 0, "Thoughts closes back to campaign")
	await _click_control(_find_header_button("Shop"))
	await _frames(8)
	_check(game.shop_panel_open and game.shop_item_widgets.size() == 12, "header Shop opens stationery shop with 12 items")
	var sh_close: Button = game.shop_close_btn
	_check(sh_close != null, "stationery shop exposes Close × button")
	if sh_close != null:
		await _click_control(sh_close)
		await _frames(6)
	_check(not game.shop_panel_open and game.overlay_host.get_child_count() == 0, "Shop closes back to campaign")
	await _click_control(_find_header_button("Quality"))
	await _frames(8)
	_check(bool(game.settings_open) and game.overlay_host.get_child_count() >= 1, "header Quality opens painterly settings modal")
	_check(_find_button(game.overlay_host, "Epic") != null and _find_button(game.overlay_host, "Low") != null and _find_button(game.overlay_host, "High") != null, "settings modal keeps 4 quality presets")
	var s_done: Button = _find_button(game.overlay_host, "Done")
	_check(s_done != null, "settings modal has Done")
	if s_done != null:
		await _click_control(s_done)
		await _frames(6)
	_check(not bool(game.settings_open) and game.overlay_host.get_child_count() == 0, "Done closes settings modal")
	await _click_control(_find_header_button("?"))
	await _frames(8)
	_check(game.overlay_host.get_child_count() >= 1 and _find_label(game.overlay_host, str(tut21.get("title", "First time here? Follow 4 steps"))) != null, "header ? reopens 4-step tutorial")
	var tut_close: Button = _find_button(game.overlay_host, "Got it")
	_check(tut_close != null, "tutorial has Got it, I'll explore")
	if tut_close != null:
		await _click_control(tut_close)
		await _frames(6)
	_check(game.overlay_host.get_child_count() == 0 and game.current_screen == "campaign", "tutorial closes back to campaign")
	var av_b: Button = game.hdr_avatar_btn
	_check(av_b != null, "header avatar button exists")
	if av_b != null:
		await _click_control(av_b)
		await _frames(8)
	_check(game.overlay_host.get_child_count() >= 1 and _find_label(game.overlay_host, "Virtual persona") != null and _find_button(game.overlay_host, "Save name") != null, "avatar click opens Virtual scholar persona modal")
	var p_done: Button = _find_button(game.overlay_host, "Done")
	if p_done != null:
		await _click_control(p_done)
		await _frames(8)
	_check(game.overlay_host.get_child_count() == 0 and game.current_screen == "campaign", "persona modal Done closes cleanly")

	# ============ 13. back to adventure: casebook panel + ambience resumed
	await _click_control(_find_header_button("Adventure"))
	await _frames(10)
	_check(game.current_screen == "adventure" and bool(game.crpg_world.active), "header Adventure returns to live Five Gates town")
	_check(bool(game.ambient_town) and game.ambient_player.playing, "town rain ambience resumes after returning to adventure")
	var cb_btn: Button = game.crpg_casebook_open_btn
	_check(cb_btn != null, "HUD Casebook Expand button available")
	if cb_btn != null:
		await _click_control(cb_btn)
		await _frames(8)
		_check(game.casebook_panel_open and game.casebook_gate_cards.size() == 5 and game.casebook_question_widgets.size() == 20, "Casebook opens 5 gate cards x 4 questions (20 widgets)")
		_check(game.casebook_rep_rows.size() == 5, "Casebook shows 5 reputation bars")
		var cb_close: Button = game.casebook_close_btn
		_check(cb_close != null, "Casebook exposes Close × button")
		if cb_close != null:
			await _click_control(cb_close)
			await _frames(6)
		_check(not game.casebook_panel_open and game.overlay_host.get_child_count() == 0, "Casebook closes back to adventure")

	# ============ 14. save round-trip: disk JSON + reload keeps the whole journey
	var badges_before: int = (game.save.get("badges", []) as Array).size()
	game.write_save()
	await _frames(3)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(tmp_abs))
	_check(typeof(parsed) == TYPE_DICTIONARY, "temp save file holds valid JSON")
	if typeof(parsed) == TYPE_DICTIONARY:
		var ps: Dictionary = parsed
		_check(bool(ps.stages["0"].get("mastered", false)) and int(ps.stats.get("submissions", 0)) == 1, "disk save: stage 0 mastered + 1 submission")
		_check(bool(ps.crpg.claimed.get("0", false)) and bool(ps.crpg.pages.get("page_1", false)), "disk save: claim + lost page pickup persisted")
		_check(ps.rpg.checks.has(thread_id), "disk save: hotspot check persisted")
		_check((ps.get("badges", []) as Array).size() == badges_before and badges_before >= 1, "disk save: badges persisted (%d)" % badges_before)
	game._load_save(tmp_path)
	_check(bool(game.save.stages["0"].get("mastered", false)) and bool(game.save.crpg.claimed.get("0", false)) and bool(game.save.crpg.pages.get("page_1", false)), "reloading temp save keeps mastery / claim / pickup")
	_check(game.save.rpg.checks.has(thread_id) and (game.save.get("badges", []) as Array).size() == badges_before, "reloading temp save keeps checks + badges")
	_check(RpgSystem.get_reputation(game.save, "askhistorians") >= 10 and int(game.save.stats.get("submissions", 0)) == 1, "reloading temp save keeps reputation + submission stats")

	# ============ cleanup: remove temp save, restore original save_path
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	game.save_path = prev_path
	_check(not FileAccess.file_exists(tmp_abs) and game.save_path == prev_path, "temp regression save removed + original save_path restored")
	_check(game.overlay_host.get_child_count() == 0, "no overlay left open at end of full-flow regression")
	print("[r21] DONE failures=%d passes=%d" % [fails, passes])
	quit(1 if fails > 0 else 0)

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

func _find_label_contains(node: Node, sub: String) -> Label:
	if node is Label and node.is_visible_in_tree() and node.text.contains(sub):
		return node
	for c in node.get_children():
		var r: Label = _find_label_contains(c, sub)
		if r != null:
			return r
	return null

func _frames(n: int) -> void:
	for i in range(n):
		await process_frame

func _check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("[r21] PASS " + label)
	else:
		_fail(label)

func _fail(label: String) -> void:
	fails += 1
	print("[r21] FAIL " + label)