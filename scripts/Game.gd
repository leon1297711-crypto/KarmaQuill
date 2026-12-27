extends Control
class_name KQGame
## Karma & Quill — Godot 4 rewrite of the Electron + Three.js game.
## All UI screens, save state, grading loop and 3D background orchestration live here.

var save: Dictionary = {}
var save_path: String = ""
var save_ok: bool = true

var scene3d: Node3D = null
var crpg_world = null
var header: PanelContainer = null
var screen_host: Control = null
var overlay_host: Control = null
var toast_panel: PanelContainer = null
var toast_label: Label = null
var toast_time: float = 0.0
var nav_buttons: Dictionary = {}
var hdr_streak_lbl: Label = null
var hdr_karma_lbl: Label = null
var hdr_level_lbl: Label = null
var hdr_avatar_btn: Button = null
# R22 english-fit: responsive header density (regular at >= 1340 px, compact below)
var _hdr_hb: HBoxContainer = null
var _hdr_brand: Button = null
var _hdr_brand_icon: Texture2D = null
var _hdr_tool_btns: Array = []
var _hdr_pills: Array = []
var _header_compact: bool = false
var _header_density_ready: bool = false

var current_screen: String = "launch"
var active_stage_idx: int = 0
var studio_thread_idx: int = 0
var studio_mode: String = ""
var studio_text: String = ""
var editor_ref: TextEdit = null
var word_lbl: Label = null
var word_bar: ProgressBar = null
var anad_lbl: Label = null
var prompt_lbl: Label = null
var studio_save_timer: float = 0.0
var studio_dirty: bool = false
var studio_meta_lbl: Label = null
var studio_extra_edit: TextEdit = null
# ---- R13 studio inner-voice commentary
var studio_commentary_root: Control = null
var studio_commentary_box: HBoxContainer = null
var studio_commentary_count_lbl: Label = null
var studio_commentary_entries: Array = []
var studio_commentary_clue_seen: Dictionary = {}
# ---- R14 read-post thread clues + archive notebook clue notes
var post_modal_clue_result: Dictionary = {}
var post_modal_clue_card: Control = null
var studio_post_clue_lbl: Label = null
var archive_notebook_clue_rows: Dictionary = {}
var archive_notebook_clue_headers: Dictionary = {}

var archive_tab: String = "posts"
var archive_sub_filter: String = "all"
var archive_card_filter: String = "all"

var real_source_idx: int = 0
var real_topic_idx: int = 0
var real_query: String = ""
var real_filtered: Array = []
var real_shown: int = 30
var real_list_box: VBoxContainer = null
var real_count_lbl: Label = null
var real_more_btn: Button = null
var real_side_lbl: Label = null
var real_search_edit: LineEdit = null
var _real_ready: bool = false

# ---- CRPG adventure (Five Gates Plaza) runtime state
var crpg_hud_root: Control = null
var crpg_dialog: PanelContainer = null
var crpg_dialog_open: bool = false
var crpg_dialog_npc: String = ""
var crpg_dialog_box: VBoxContainer = null
var crpg_portrait_rig = null
var crpg_portrait_frame: KQPortraitFrame = null
var crpg_voice_column: KQVoiceColumn = null
var crpg_plate_lv: Label = null
var crpg_plate_karma: Label = null
var crpg_plate_coins: Label = null
var crpg_plate_xp: Label = null
var crpg_plate_bar: ProgressBar = null
var crpg_plate_name_lbl: Label = null
var crpg_plate_avatar_tex: TextureRect = null
var crpg_tracker_box: VBoxContainer = null
var crpg_pages_lbl: Label = null
var crpg_casebook_open_btn: Button = null
# ---- R11 clue checks (2d6) + hotspots
var crpg_check_active: bool = false
var crpg_check_clue_id: String = ""
var crpg_check_phase: String = "ready"   # ready / rolling / rolled
var crpg_check_result: Dictionary = {}
var crpg_check_discover: Dictionary = {}
var crpg_check_return_npc: String = ""
var crpg_check_die: KQDieRoll = null
var crpg_check_status_lbl: Label = null
var crpg_check_roll_btn: Button = null
var crpg_check_close_btn: Button = null
var crpg_check_root: Control = null
var crpg_rng: RandomNumberGenerator = null
var crpg_minimap = null
var crpg_tooltip: PanelContainer = null
var crpg_tooltip_lbl: Label = null
var crpg_tooltip_icon: Label = null
var crpg_reward_banner: PanelContainer = null
var crpg_reward_box: VBoxContainer = null
var crpg_hover_id: String = ""
var crpg_hover_kind: String = ""
var crpg_dialog_anim: float = 0.0
var crpg_btn_studio: Button = null
var crpg_btn_archive: Button = null
var crpg_btn_real: Button = null
var crpg_reward_time: float = 0.0
var crpg_dialog_extra: String = ""
var crpg_flavor_idx: int = 0
var settings_open: bool = false

# ---- R19 motion / screen transitions / painterly filter controls
const MOTION_SCREEN_MS := 160
const MOTION_PANEL_MS := 180
const MOTION_PAPER_MS := 200
const MOTION_MODAL_MS := 180
const MOTION_RISE_PX := 6.0
var motion_enabled: bool = true
var motion_counts: Dictionary = {"screen": 0, "modal": 0, "paper": 0}
var _motion_paper_pending: bool = false
var _screen_motion_tw: Tween = null
var _slider_grabber_cache: Dictionary = {}
var settings_panel_ref: Control = null
var settings_preset_desc_lbl: Label = null
var settings_painterly_toggle: Button = null
var settings_painterly_sliders: Dictionary = {}
var settings_painterly_value_lbls: Dictionary = {}
var settings_painterly_state_lbl: Label = null
var settings_cur_lbl: Label = null

# ---- R20 town atmosphere: tooltip v4 (old-paper card) + audio (UI sfx + rain ambience)
var crpg_tooltip_title: Label = null
var crpg_tooltip_sub: Label = null
var crpg_tooltip_state: Label = null
var crpg_tooltip_accent: ColorRect = null
var sfx_players: Dictionary = {}
var sfx_streams: Dictionary = {}
var sfx_counts: Dictionary = {"click": 0, "notify": 0, "success": 0, "error": 0}
var ambient_player: AudioStreamPlayer = null
var ambient_stream: AudioStream = null
var ambient_town: bool = false
var audio_sfx_enabled: bool = true
const SFX_VOLUME_DB := {"click": -15.0, "notify": -10.0, "success": -7.0, "error": -8.0}
const AMBIENT_RAIN_PATH := "res://assets/audio/town_rain_loop.wav"

# ---- R12 character panel (4 attributes / 6 skills / XP bar / reputation)
var char_panel_open: bool = false
var char_panel_root: Control = null
var char_panel_paper: KQPaperPanel = null
var char_xp_bar: KQXPBar = null
var char_xp_info_lbl: Label = null
var char_skill_points_lbl: Label = null
var char_attr_points_lbl: Label = null
var char_skill_rows: Dictionary = {}
var char_attr_rows: Dictionary = {}
var char_attr_plus: Dictionary = {}
var char_rep_rows: Dictionary = {}
var char_hint_lbl: Label = null
var char_reset_btn: Button = null
var char_close_btn: Button = null

# ---- R15 thought cabinet (8 thoughts / 3 slots by level / equip-unequip)
var thought_panel_open: bool = false
var thought_panel_root: Control = null
var thought_panel_paper: KQPaperPanel = null
var thought_cards: Dictionary = {}
var thought_slot_widgets: Array = []
var thought_summary_lbl: Label = null
var thought_slots_pill_lbl: Label = null
var thought_unlocked_pill_lbl: Label = null
var thought_close_btn: Button = null
var thought_panel_newly_unlocked: Array = []

# ---- R16 casebook (5 gates x 4 questions / 5 reputation bars / level rewards)
var casebook_panel_open: bool = false
var casebook_panel_root: Control = null
var casebook_panel_paper: KQPaperPanel = null
var casebook_gate_cards: Dictionary = {}
var casebook_question_widgets: Dictionary = {}
var casebook_rep_rows: Dictionary = {}
var casebook_close_btn: Button = null
var casebook_char_btn: Button = null
var casebook_thought_btn: Button = null
var casebook_panel_data: Dictionary = {}

# ---- R18 badge wall v4 (12 badge paper cards / live progress / next badge / +25 XP linkage)
var badge_wall_panel: KQPaperPanel = null
var badge_wall_cards: Dictionary = {}
var badge_wall_pills: Dictionary = {}
var badge_wall_data: Dictionary = {}
var badge_wall_next_lbl: Label = null
var badge_wall_progress: ProgressBar = null
var last_submit_result: Dictionary = {}

# ---- R17 stationery shop (4 slots nib/ink/paper/lamp, 12 items, coins buy + equip)
var shop_panel_open: bool = false
var shop_panel_root: Control = null
var shop_panel_paper: KQPaperPanel = null
var shop_slots_strip: KQPaperPanel = null
var shop_slot_cards: Dictionary = {}
var shop_item_widgets: Dictionary = {}
var shop_pills: Dictionary = {}
var shop_summary_lbl: Label = null
var shop_desc_lbl: Label = null
var shop_close_btn: Button = null
var shop_char_btn: Button = null
var shop_thought_btn: Button = null
var shop_panel_data: Dictionary = {}
var crpg_btn_shop: Button = null

const CRPG_PORTAL_POS := [[-2.65, -5.15], [3.85, -4.72], [6.02, -0.30], [-4.15, 4.05], [4.15, 4.18]]
const CRPG_QUALITY_ORDER := ["low", "medium", "high", "ultra"]
const CRPG_QUALITY_NAMES := {"low": "Low", "medium": "Medium", "high": "High (default)", "ultra": "Epic"}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if crpg_rng == null:
		crpg_rng = RandomNumberGenerator.new()
		crpg_rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sw: int = 1120
	var sh: int = 700
	if get_window() != null:
		get_window().min_size = Vector2i(sw, sh)
	if has_node("../../Scene3D"):
		scene3d = get_node("../../Scene3D")
	elif has_node("../Scene3D"):
		scene3d = get_node("../Scene3D")
	elif get_tree() != null and get_tree().current_scene != null:
		scene3d = get_tree().current_scene.get_node_or_null("Scene3D")
	if has_node("../../CrpgWorld"):
		crpg_world = get_node("../../CrpgWorld")
	elif has_node("../CrpgWorld"):
		crpg_world = get_node("../CrpgWorld")
	elif get_tree() != null and get_tree().current_scene != null:
		crpg_world = get_tree().current_scene.get_node_or_null("CrpgWorld")
	_load_save()
	_build_ui()
	_connect_crpg_world()
	_apply_settings(false)
	_setup_audio()
	show_screen("launch")
	_apply_cli_flags()
	set_process(true)

func _build_ui() -> void:
	# cinematic vignette over the 3D scene (behind every widget) — v4 ink-green vignette
	var vig := TextureRect.new()
	if ResourceLoader.exists("res://assets/ui_v4/vignette.png"):
		vig.texture = KQUiV4.load_tex("vignette.png")
	elif ResourceLoader.exists("res://assets/ui/vignette.png"):
		vig.texture = load("res://assets/ui/vignette.png")
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)

	header = PanelContainer.new()
	var hsb := KQUi.style_flat(Color(0.059, 0.086, 0.075, 0.975), 0, 20.0, 8.0, Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.50), 0)
	hsb.border_width_bottom = 2
	hsb.shadow_color = Color(0.02, 0.03, 0.025, 0.45)
	hsb.shadow_size = 10
	hsb.shadow_offset = Vector2(0, 4)
	header.add_theme_stylebox_override("panel", hsb)
	header.anchor_right = 1.0
	header.offset_left = 0.0
	header.offset_right = 0.0
	header.offset_top = 0.0
	header.offset_bottom = 64.0
	add_child(header)
	_build_header_contents()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_header_compact):
		get_viewport().size_changed.connect(_update_header_compact)
	_update_header_compact.call_deferred()
	var hline := TextureRect.new()
	hline.texture = KQUiV4.load_tex("divider_ochre.png")
	hline.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hline.stretch_mode = TextureRect.STRETCH_SCALE
	hline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hline.anchor_right = 1.0
	hline.offset_left = 0.0
	hline.offset_right = 0.0
	hline.offset_top = 61.0
	hline.offset_bottom = 65.0
	hline.modulate = Color(1, 1, 1, 0.55)
	add_child(hline)

	screen_host = Control.new()
	screen_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen_host)

	overlay_host = Control.new()
	overlay_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay_host)

	toast_panel = PanelContainer.new()
	toast_panel.add_theme_stylebox_override("panel", _v4_tex_style("paper_dark.png", 36.0, 24.0, 10.0, 24.0, 10.0))
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_left = -260.0
	toast_panel.offset_right = 260.0
	toast_panel.offset_top = -66.0
	toast_panel.offset_bottom = -22.0
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label = KQUi.label("", 13, KQUiV4.C_PAPER_LIGHT, true, false)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)
	toast_panel.visible = false
	add_child(toast_panel)

# ============================================================ save state
func _rpg_rules_dict() -> Dictionary:
	var ds := get_node_or_null("/root/DataStore")
	if ds != null and ds.has_method("rpg_rules"):
		return ds.rpg_rules()
	return {}

# ---- R16 level rewards / XP pipeline
## Aggregate every crossed-level report, apply any unclaimed level reward (safety net),
## refresh thought unlocks and return one UI-ready grant summary. Idempotent.
func _grant_level_rewards(reports = null) -> Dictionary:
	var ds := get_node_or_null("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules() if ds != null and ds.has_method("rpg_rules") else {}
	var content: Dictionary = ds.rpg_content if ds != null else {}
	RpgSystem.ensure_rpg(save, rules, content)
	var rpg: Dictionary = save.get("rpg", {})
	var reps: Array = []
	if typeof(reports) == TYPE_DICTIONARY:
		reps.append(reports)
	elif typeof(reports) == TYPE_ARRAY:
		reps = reports
	var rewards: Array = []
	var unlocked: Array = []
	var levels_gained: int = 0
	for rep_v in reps:
		if typeof(rep_v) != TYPE_DICTIONARY:
			continue
		levels_gained += int(rep_v.get("levels_gained", 0))
		for rw_v in rep_v.get("rewards", []):
			if typeof(rw_v) == TYPE_DICTIONARY:
				rewards.append(rw_v)
		for tu_v in rep_v.get("thoughts_unlocked", []):
			var ts: String = str(tu_v)
			if ts != "" and not unlocked.has(ts):
				unlocked.append(ts)
	# Safety net: if level rose outside add_xp, claim rewards exactly once.
	if rewards.is_empty() and int(rpg.get("level", 1)) > int(rpg.get("rewards_claimed_level", 1)):
		rewards = RpgSystem.claim_level_rewards(save, int(rpg.get("level", 1)), rules)
	var fresh: Array = RpgSystem.refresh_thought_unlocks(save, rules, content) if not content.is_empty() else []
	for f_v in fresh:
		var fs: String = str(f_v)
		if fs != "" and not unlocked.has(fs):
			unlocked.append(fs)
	var sp: int = 0
	var coins: int = 0
	var insp: int = 0
	var ap: int = 0
	var levels: Array = []
	var milestones: Array = []
	for rw in rewards:
		sp += int(rw.get("skill_points", 0))
		coins += int(rw.get("coins", 0))
		insp += int(rw.get("inspiration", 0))
		ap += int(rw.get("attr_points", 0))
		var lv_n: int = int(rw.get("level", 0))
		if lv_n > 0 and not levels.has(lv_n):
			levels.append(lv_n)
		for m_v in rw.get("milestones", []):
			var ms: String = str(m_v)
			if ms != "" and not milestones.has(ms):
				milestones.append(ms)
	var parts: Array = []
	if sp > 0:
		parts.append("Skill points +%d" % sp)
	if ap > 0:
		parts.append("Attribute points +%d" % ap)
	if coins > 0:
		parts.append("Coins +%d" % coins)
	if insp > 0:
		parts.append("Inspiration +%d" % insp)
	for ms_v in milestones:
		parts.append(str(ms_v))
	if levels_gained <= 0 and not levels.is_empty():
		levels_gained = levels.size()
	var ok: bool = not rewards.is_empty() or sp > 0 or ap > 0 or coins > 0 or insp > 0 or levels_gained > 0
	return {
		"ok": ok, "rewards": rewards, "levels": levels,
		"new_level": int(rpg.get("level", 1)), "levels_gained": levels_gained,
		"skill_points": sp, "coins": coins, "inspiration": insp, "attr_points": ap,
		"milestones": milestones, "summary": " · ".join(parts),
		"thoughts_unlocked": unlocked
	}

## Award RPG XP (applies thought/stationery XP bonuses) and return the add_xp report.
func _award_rpg_xp(base_xp: int, stage_id: String = "", source: String = "") -> Dictionary:
	var ds := get_node_or_null("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules() if ds != null and ds.has_method("rpg_rules") else {}
	var content: Dictionary = ds.rpg_content if ds != null else {}
	var rep: Dictionary = RpgSystem.award_xp(save, int(base_xp), stage_id, rules, content)
	var out: Dictionary = rep.duplicate(true)
	out["source"] = source
	out["xp_gained"] = int(out.get("gained", 0))
	return out

## Award +25 XP for each newly earned badge (once, because badges are only new once).
func _grant_badge_xp(new_badges: Array) -> Array:
	var rules: Dictionary = _rpg_rules_dict()
	var ds := get_node_or_null("/root/DataStore")
	var content: Dictionary = ds.rpg_content if ds != null else {}
	var base: int = RpgSystem.badge_xp_value(rules)
	var reports: Array = []
	for nb in new_badges:
		if typeof(nb) != TYPE_DICTIONARY:
			continue
		var rep: Dictionary = RpgSystem.add_xp(save, base, rules, content)
		rep["source"] = "badge"
		rep["badge_id"] = str(nb.get("id", ""))
		rep["xp_gained"] = int(rep.get("gained", 0))
		reports.append(rep)
	return reports

## Convenience: summarize a single add_xp-style report without mutating save (for check/unlock modals).
func _grant_summary_from_report(report: Dictionary) -> String:
	if typeof(report) != TYPE_DICTIONARY or int(report.get("levels_gained", 0)) <= 0:
		return ""
	var sp: int = 0
	var coins: int = 0
	var insp: int = 0
	var ap: int = 0
	var milestones: Array = []
	for rw_v in report.get("rewards", []):
		if typeof(rw_v) != TYPE_DICTIONARY:
			continue
		sp += int(rw_v.get("skill_points", 0))
		coins += int(rw_v.get("coins", 0))
		insp += int(rw_v.get("inspiration", 0))
		ap += int(rw_v.get("attr_points", 0))
		for m_v in rw_v.get("milestones", []):
			var ms: String = str(m_v)
			if ms != "" and not milestones.has(ms):
				milestones.append(ms)
	var parts: Array = []
	if sp > 0:
		parts.append("Skill points +%d" % sp)
	if ap > 0:
		parts.append("Attribute points +%d" % ap)
	if coins > 0:
		parts.append("Coins +%d" % coins)
	if insp > 0:
		parts.append("Inspiration +%d" % insp)
	for ms_v in milestones:
		parts.append(str(ms_v))
	return " · ".join(parts)

func _default_save() -> Dictionary:
	var stages: Dictionary = {}
	for i in range(5):
		stages[str(i)] = {"best": 0, "attempts": 0, "mastered": false, "task_id": "", "mode": "", "last_text": "", "last_words": 0, "last_score": 0, "last_feedback": [], "updated": ""}
	return {
		"version": 2,
		"save_version": 4,
		"user": "u/quill_novice",
		"avatar": "user_op",
		"karma": 0,
		"coins": 0,
		"xp": 0,
		"inspiration": 0,
		"streak": 0,
		"best_streak": 0,
		"last_day": "",
		"stages": stages,
		"word_cards": {},
		"cards_mastered": [],
		"saved_posts": [],
		"badges": [],
		"mastered_questions": [],
		"stats": {"submissions": 0, "total_words": 0, "warnings": 0, "sum_score": 0},
		"tutorial_seen": false,
		"first_mission_done": false,
		"studio_draft": {"stage": 0, "thread": 0, "text": "", "mode": ""},
		"crpg": {"met": [], "claimed": {}, "pages": {}},
		"read_posts": [],
		"question_progress": {},
		"rpg": RpgSystem.default_rpg(_rpg_rules_dict()),
		"settings": {"quality": "high", "fullscreen": false, "vsync": true, "glow": true, "ssao": true, "shadows": true, "particles": true, "painterly": true, "painterly_strength": 0.9, "painterly_grain": 0.06, "painterly_vignette": 0.42}
	}

func _resolve_save_path() -> String:
	if OS.has_feature("editor"):
		var dir := "res://.cache"
		DirAccess.make_dir_recursive_absolute(dir)
		return dir.path_join("karma_save.json")
	var base: String = OS.get_executable_path().get_base_dir()
	if base != "":
		return base.path_join("KarmaQuill_save.json")
	return "user://karma_quill_godot_save.json"

func _merge_dict(target: Dictionary, defaults: Dictionary) -> void:
	for k in defaults.keys():
		if not target.has(k):
			target[k] = defaults[k]
		elif typeof(target[k]) == TYPE_DICTIONARY and typeof(defaults[k]) == TYPE_DICTIONARY:
			_merge_dict(target[k], defaults[k])

func _load_save(path_override: String = "") -> void:
	save_path = path_override if path_override != "" else _resolve_save_path()
	var loaded: bool = false
	if FileAccess.file_exists(save_path):
		var txt: String = FileAccess.get_file_as_string(save_path)
		var parsed = JSON.parse_string(txt)
		if typeof(parsed) == TYPE_DICTIONARY:
			save = parsed
			loaded = true
	if not loaded:
		save = _default_save()
	# R10: migrate legacy saves BEFORE _merge_dict injects default rpg / save_version, so
	# RpgSystem can detect v3.1 (no rpg / save_version < 4) and grant rewards exactly once.
	var ds := get_node_or_null("/root/DataStore")
	var rpg_rules: Dictionary = ds.rpg_rules() if ds != null and ds.has_method("rpg_rules") else {}
	var rpg_content: Dictionary = ds.rpg_content if ds != null else {}
	var legacy_levels: Array = DataStore.config().get("LEVELS", []) if ds != null else []
	save["inspiration"] = int(save.get("inspiration", 0))
	RpgSystem.migrate_save(save, rpg_rules, rpg_content, legacy_levels)
	_merge_dict(save, _default_save())
	# repair numeric fields that came back as floats
	save["karma"] = int(save.get("karma", 0))
	save["coins"] = int(save.get("coins", 0))
	save["xp"] = int(save.get("xp", 0))
	save["streak"] = int(save.get("streak", 0))
	save["best_streak"] = int(save.get("best_streak", 0))
	var stages: Dictionary = save.get("stages", {})
	for i in range(5):
		var key: String = str(i)
		if not stages.has(key):
			stages[key] = _default_save()["stages"][key]
		else:
			stages[key]["best"] = int(stages[key].get("best", 0))
			stages[key]["attempts"] = int(stages[key].get("attempts", 0))
			stages[key]["last_words"] = int(stages[key].get("last_words", 0))
			stages[key]["last_score"] = int(stages[key].get("last_score", 0))
			stages[key]["mastered"] = bool(stages[key].get("mastered", false))
	save["stages"] = stages
	var st: Dictionary = save.get("stats", {})
	st["submissions"] = int(st.get("submissions", 0))
	st["total_words"] = int(st.get("total_words", 0))
	st["warnings"] = int(st.get("warnings", 0))
	st["sum_score"] = int(st.get("sum_score", 0))
	save["stats"] = st
	save["inspiration"] = int(save.get("inspiration", 0))
	# R16: casebook progress normalization (old saves merge defaults then repair types)
	RpgSystem.normalize_casebook_progress(save)
	var qp_norm: Dictionary = save.get("question_progress", {})
	for pid_k in qp_norm.keys():
		var qr = qp_norm[pid_k]
		if typeof(qr) == TYPE_DICTIONARY:
			qr["best"] = int(qr.get("best", 0))
			qr["attempts"] = int(qr.get("attempts", 0))
			qr["last_score"] = int(qr.get("last_score", 0))
			qp_norm[pid_k] = qr
	save["question_progress"] = qp_norm
	# R17: stationery progress normalization (legacy fields, dedupe, invalid equipped refs)
	RpgSystem.normalize_stationery_progress(save, rpg_rules, rpg_content)

func write_save() -> void:
	if save_path == "":
		return
	var f: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		save_ok = false
		return
	f.store_string(JSON.stringify(save, "  "))
	f.close()

func today_str() -> String:
	return Time.get_date_string_from_system()

func _level_for_karma(k: int) -> Dictionary:
	var cfg: Dictionary = DataStore.config()
	var levels: Array = cfg.get("LEVELS", [0, 80, 220, 450, 800, 1300, 2000, 2900, 4000, 5400, 7000])
	var titles: Array = cfg.get("LEVEL_TITLES", ["Lurker"])
	var idx: int = 0
	for i in range(levels.size()):
		if k >= int(levels[i]):
			idx = i
	var cur: int = int(levels[idx]) if idx < levels.size() else 0
	var nxt: int = int(levels[idx + 1]) if idx + 1 < levels.size() else -1
	var title: String = str(titles[idx]) if idx < titles.size() else "Lurker"
	return {"idx": idx, "title": title, "cur": cur, "next": nxt}

func _level_frac() -> float:
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))
	if int(lv.next) < 0:
		return 1.0
	return clampf(float(int(save.karma) - int(lv.cur)) / float(maxi(1, int(lv.next) - int(lv.cur))), 0.0, 1.0)

func _mastered_count() -> int:
	var n: int = 0
	for i in range(5):
		if bool(save.stages[str(i)].get("mastered", false)):
			n += 1
	return n

func _avg_best() -> int:
	var sum: int = 0
	var cnt: int = 0
	for i in range(5):
		if int(save.stages[str(i)].get("best", 0)) > 0:
			sum += int(save.stages[str(i)].best)
			cnt += 1
	if cnt == 0:
		return 0
	return int(round(float(sum) / float(cnt)))

# ============================================================ header / nav
func _build_header_contents() -> void:
	var hb := KQUi.hbox(10)
	_hdr_hb = hb
	header.add_child(hb)
	var brand := Button.new()
	brand.flat = true
	brand.focus_mode = Control.FOCUS_NONE
	brand.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	brand.text = " Karma & Quill"
	brand.icon = load("res://icon.svg") if ResourceLoader.exists("res://icon.svg") else null
	_hdr_brand = brand
	_hdr_brand_icon = brand.icon
	brand.expand_icon = true
	brand.add_theme_constant_override("icon_max_width", 32)
	brand.add_theme_font_override("font", KQUi.font_serif_bold())
	brand.add_theme_font_size_override("font_size", 21)
	brand.add_theme_color_override("font_color", KQUiV4.C_PAPER_LIGHT)
	brand.add_theme_color_override("font_hover_color", Color("#fff8ea"))
	brand.add_theme_color_override("font_pressed_color", KQUiV4.C_OCHRE_LIGHT)
	brand.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	brand.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	brand.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	brand.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	brand.pressed.connect(func(): show_screen("launch"))
	hb.add_child(brand)

	var sep := ColorRect.new()
	sep.color = Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.38)
	sep.custom_minimum_size = Vector2(1, 26)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(sep)

	var nav_specs: Array = [["adventure", "Adventure"], ["home", "Home"], ["campaign", "Campaign"], ["archive", "Archive"], ["real", "Real Threads"]]
	for spec in nav_specs:
		var key: String = str(spec[0])
		var nb: KQInkButton = KQUiV4.ink_button(str(spec[1]), "secondary", true)
		nb.add_theme_font_size_override("font_size", 14)
		nb.pressed.connect(_on_nav_pressed.bind(key))
		hb.add_child(nb)
		nav_buttons[key] = nb
	hb.add_child(KQUi.spacer(true))

	# stat pills (v4 ink-green plates with ochre / mist edges)
	hdr_level_lbl = _make_header_pill(hb, "● Lv.0 · Lurker", KQUiV4.C_PAPER_LIGHT, KQUiV4.C_PAPER_LIGHT, Color(0, 0, 0, 0))
	hdr_karma_lbl = _make_header_pill(hb, "● Karma 0", KQUiV4.C_OCHRE_LIGHT, KQUiV4.C_OCHRE_LIGHT, Color(0, 0, 0, 0))
	hdr_streak_lbl = _make_header_pill(hb, "● 0-day streak", Color("#7fc8b0"), Color("#7fc8b0"), Color(0, 0, 0, 0))

	# help + graphics settings buttons (compact, always reachable)
	for tb in [
		_make_tool_btn("Character", "Character Sheet: 4 attributes / 6 skills / XP bar / five gate reputations", show_character_panel, 54.0),
		_make_tool_btn("Thoughts", "Thought Cabinet: 8 thoughts · 3 slots (unlocked by level) · equip / unequip", show_thought_cabinet, 64.0),
		_make_tool_btn("Shop", "Shop · stationery store: buy 12 items (nib / ink / paper / lamp) with coins and equip them to change checks, rewards and hotspot radius", show_stationery_shop, 64.0),
		_make_tool_btn("?", "How to play · 4-step guide", show_tutorial, 34.0),
		_make_tool_btn("Quality", "Graphics & quality settings", show_settings_modal, 56.0),
	]:
		hb.add_child(tb)
		_hdr_tool_btns.append(tb)

	var av_b := Button.new()
	av_b.flat = false
	av_b.focus_mode = Control.FOCUS_NONE
	av_b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	av_b.custom_minimum_size = Vector2(42, 42)
	av_b.expand_icon = true
	av_b.tooltip_text = "Virtual persona"
	av_b.add_theme_stylebox_override("normal", KQUi.style_flat(KQUiV4.C_DEEP, 21, 4.0, 4.0, KQUiV4.C_OCHRE_LIGHT, 2))
	av_b.add_theme_stylebox_override("hover", KQUi.style_flat(KQUiV4.C_NIGHT, 21, 4.0, 4.0, KQUiV4.C_LAMP, 2))
	av_b.add_theme_stylebox_override("pressed", KQUi.style_flat(KQUiV4.C_DEEP, 21, 4.0, 4.0, KQUiV4.C_LAMP, 2))
	av_b.pressed.connect(show_persona_modal)
	hb.add_child(av_b)
	hdr_avatar_btn = av_b

func _make_tool_btn(text: String, tip: String, cb: Callable, width: float = 34.0) -> Button:
	var b: KQInkButton = KQUiV4.ink_button(text, "secondary", true)
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(width, 34)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(cb)
	return b

func _make_header_pill(parent: HBoxContainer, text: String, fg: Color, _bg: Color, _border: Color) -> Label:
	var p := PanelContainer.new()
	var sb := KQUi.style_flat(Color(0.086, 0.122, 0.106, 0.94), 8, 11.0, 5.0, Color(fg.r, fg.g, fg.b, 0.42), 1)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := KQUi.label(text, 12, fg, false, true)
	p.add_child(l)
	parent.add_child(p)
	_hdr_pills.append(p)
	return l

func refresh_header() -> void:
	if hdr_level_lbl == null:
		return
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))
	if _header_compact:
		hdr_level_lbl.text = "● Lv.%d" % int(lv.idx)
	else:
		hdr_level_lbl.text = "● Lv.%d · %s" % [int(lv.idx), str(lv.title)]
	hdr_karma_lbl.text = "● Karma %d" % int(save.get("karma", 0))
	hdr_streak_lbl.text = "● %d-day streak" % int(save.get("streak", 0))
	if hdr_avatar_btn != null:
		var p: String = DataStore.avatar_path(str(save.get("avatar", "user_op")))
		if ResourceLoader.exists(p):
			hdr_avatar_btn.icon = load(p)

func _hdr_set_sb_pad(sb: StyleBox, pad: float) -> void:
	if sb == null:
		return
	sb.content_margin_left = pad
	sb.content_margin_right = pad

func _hdr_style_button(b: Button, font_size: int, pad: float) -> void:
	if b == null:
		return
	b.add_theme_font_size_override("font_size", font_size)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		if b.has_theme_stylebox_override(st):
			_hdr_set_sb_pad(b.get_theme_stylebox(st), pad)

## English labels are wider than the old CJK ones: regular density fits 1440 px with room for
## late-game pill text, compact density keeps every header control on screen at 1180 px.
func _apply_header_density() -> void:
	if _hdr_hb == null:
		return
	_header_density_ready = true
	var compact: bool = _header_compact
	_hdr_hb.add_theme_constant_override("separation", 4 if compact else 5)
	if header != null:
		var hsb: StyleBox = header.get_theme_stylebox("panel")
		_hdr_set_sb_pad(hsb, 14.0 if compact else 20.0)
	if _hdr_brand != null:
		_hdr_brand.text = "Karma & Quill" if compact else " Karma & Quill"
		_hdr_brand.icon = null if compact else _hdr_brand_icon
		_hdr_brand.add_theme_constant_override("icon_max_width", 26 if compact else 32)
		_hdr_brand.add_theme_font_size_override("font_size", 17 if compact else 21)
	for k in nav_buttons.keys():
		_hdr_style_button(nav_buttons[k], 12 if compact else 14, 5.0 if compact else 8.0)
	for tb in _hdr_tool_btns:
		_hdr_style_button(tb, 11 if compact else 13, 5.0 if compact else 8.0)
	for pl in _hdr_pills:
		var pc: PanelContainer = pl
		_hdr_set_sb_pad(pc.get_theme_stylebox("panel"), 5.0 if compact else 8.0)
		for c in pc.get_children():
			if c is Label:
				(c as Label).add_theme_font_size_override("font_size", 10 if compact else 12)
	if hdr_avatar_btn != null:
		hdr_avatar_btn.custom_minimum_size = Vector2(36, 36) if compact else Vector2(42, 42)

func _update_header_compact() -> void:
	if _hdr_hb == null:
		return
	var vw: float = size.x
	if vw < 2.0:
		vw = get_viewport_rect().size.x
	var compact: bool = vw < 1340.0
	if _header_density_ready and compact == _header_compact:
		return
	_header_compact = compact
	_apply_header_density()
	refresh_header()

func _on_nav_pressed(key: String) -> void:
	if key == "tutorial":
		show_tutorial()
		return
	if current_screen == "studio":
		_save_studio_draft()
	show_screen(key)

func _set_active_nav(key: String) -> void:
	for k in nav_buttons.keys():
		var b: Button = nav_buttons[k]
		var active: bool = str(k) == key
		if b is KQInkButton:
			(b as KQInkButton).set_kind("primary" if active else "secondary")
			_hdr_style_button(b, 12 if _header_compact else 14, 5.0 if _header_compact else 8.0)
			continue
		b.add_theme_stylebox_override("normal", KQUi.style_flat(Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.26) if active else Color(0, 0, 0, 0), 6, 13.0, 7.0, KQUiV4.C_OCHRE_LIGHT if active else Color(0, 0, 0, 0), 1 if active else 0))
		b.add_theme_stylebox_override("hover", KQUi.style_flat(Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.22), 6, 13.0, 7.0, Color(KQUiV4.C_OCHRE_LIGHT.r, KQUiV4.C_OCHRE_LIGHT.g, KQUiV4.C_OCHRE_LIGHT.b, 0.65), 1))
		b.add_theme_color_override("font_color", KQUiV4.C_PAPER_LIGHT if active else KQUiV4.C_MUTED)
		b.add_theme_color_override("font_hover_color", Color("#fff8ea"))

# ============================================================ R19 motion (120–220ms ease-out)
func _motion_screen_in() -> void:
	if screen_host == null:
		return
	if not motion_enabled:
		screen_host.modulate.a = 1.0
		return
	motion_counts["screen"] = int(motion_counts.get("screen", 0)) + 1
	if _screen_motion_tw != null and _screen_motion_tw.is_valid():
		_screen_motion_tw.kill()
	screen_host.modulate.a = 0.0
	_screen_motion_tw = screen_host.create_tween()
	_screen_motion_tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_screen_motion_tw.tween_property(screen_host, "modulate:a", 1.0, float(MOTION_SCREEN_MS) / 1000.0)

## Modal panel: fade in + rise 6px (0.18s ease-out). Geometry ends exactly where the layout put it.
func _motion_modal_in(panel: Control, base_pos: Vector2) -> void:
	if panel == null or not motion_enabled:
		return
	motion_counts["modal"] = int(motion_counts.get("modal", 0)) + 1
	panel.modulate.a = 0.0
	panel.position = base_pos + Vector2(0.0, MOTION_RISE_PX)
	var dur: float = float(MOTION_MODAL_MS) / 1000.0
	var tw: Tween = panel.create_tween()
	tw.set_parallel(true)
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(panel, "modulate:a", 1.0, dur)
	tw.tween_property(panel, "position", base_pos, dur)

## Old-paper overlay panels (character / thought cabinet / casebook / shop / check): fade + vertical page unfold.
## The panel rect itself never moves, so layout assertions stay exact.
func _motion_paper_in(panel: Control, host: Control) -> void:
	if panel == null or host == null or not motion_enabled:
		return
	motion_counts["paper"] = int(motion_counts.get("paper", 0)) + 1
	panel.modulate.a = 0.0
	var tw: Tween = panel.create_tween()
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(panel, "modulate:a", 1.0, float(MOTION_PANEL_MS) / 1000.0)
	_motion_cover_reveal(panel, host)

func _motion_cover_reveal(panel: Control, host: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not motion_enabled or panel == null or host == null:
		return
	if not is_instance_valid(panel) or not is_instance_valid(host):
		return
	if not panel.is_inside_tree() or not host.is_inside_tree():
		return
	var pr: Rect2 = panel.get_global_rect()
	var hr: Rect2 = host.get_global_rect()
	if pr.size.x <= 1.0 or pr.size.y <= 1.0:
		return
	var cover := TextureRect.new()
	cover.name = "MotionPageCover"
	cover.set_meta("v4_skip_subtree", true)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_SCALE
	if ResourceLoader.exists(V4_SKIN_PAPER):
		cover.texture = load(V4_SKIN_PAPER)
	else:
		cover.modulate = KQUiV4.C_PAPER
	cover.position = pr.position - hr.position
	cover.size = pr.size
	host.add_child(cover)
	var dur: float = float(MOTION_PAPER_MS) / 1000.0
	var tw: Tween = cover.create_tween()
	tw.set_parallel(true)
	tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(cover, "position:y", cover.position.y + pr.size.y, dur)
	tw.tween_property(cover, "size:y", 0.0, dur)
	tw.chain().tween_callback(cover.queue_free)

# ============================================================ screen router
func show_screen(name: String, arg: Dictionary = {}) -> void:
	_motion_paper_pending = false
	if char_panel_open:
		_char_panel_reset_state()
		if crpg_world != null:
			crpg_world.input_locked = false
		if overlay_host != null:
			KQUi.clear_children(overlay_host)
	if thought_panel_open:
		_thought_panel_reset_state()
		if crpg_world != null:
			crpg_world.input_locked = false
		if overlay_host != null:
			KQUi.clear_children(overlay_host)
	if casebook_panel_open:
		_casebook_panel_reset_state()
		if crpg_world != null:
			crpg_world.input_locked = false
		if overlay_host != null:
			KQUi.clear_children(overlay_host)
	if shop_panel_open:
		_shop_panel_reset_state()
		if crpg_world != null:
			crpg_world.input_locked = false
		if overlay_host != null:
			KQUi.clear_children(overlay_host)
	if current_screen == "studio" and name != "studio":
		_save_studio_draft()
	if current_screen == "adventure" and name != "adventure" and crpg_world != null:
		crpg_world.exit()
	crpg_dialog_open = false
	crpg_dialog_npc = ""
	crpg_dialog_box = null
	crpg_dialog = null
	crpg_portrait_rig = null
	crpg_portrait_frame = null
	crpg_voice_column = null
	crpg_hud_root = null
	crpg_minimap = null
	crpg_tooltip = null
	crpg_tooltip_lbl = null
	crpg_tooltip_icon = null
	crpg_tooltip_title = null
	crpg_tooltip_sub = null
	crpg_tooltip_state = null
	crpg_tooltip_accent = null
	crpg_reward_banner = null
	crpg_hover_id = ""
	crpg_hover_kind = ""
	crpg_plate_lv = null
	crpg_plate_karma = null
	crpg_plate_coins = null
	crpg_plate_xp = null
	crpg_plate_bar = null
	crpg_tracker_box = null
	crpg_pages_lbl = null
	crpg_casebook_open_btn = null
	crpg_btn_shop = null
	crpg_check_active = false
	crpg_check_phase = "ready"
	crpg_check_clue_id = ""
	crpg_check_result = {}
	crpg_check_discover = {}
	crpg_check_return_npc = ""
	crpg_check_die = null
	crpg_check_status_lbl = null
	crpg_check_roll_btn = null
	crpg_check_close_btn = null
	crpg_check_root = null
	current_screen = name
	editor_ref = null
	word_lbl = null
	word_bar = null
	anad_lbl = null
	prompt_lbl = null
	studio_extra_edit = null
	studio_commentary_root = null
	studio_commentary_box = null
	studio_commentary_count_lbl = null
	studio_commentary_entries = []
	studio_post_clue_lbl = null
	badge_wall_panel = null
	badge_wall_cards = {}
	badge_wall_pills = {}
	badge_wall_data = {}
	badge_wall_next_lbl = null
	badge_wall_progress = null
	KQUi.clear_children(screen_host)
	KQUi.clear_children(overlay_host)
	header.visible = name != "launch"
	refresh_header()
	match name:
		"launch":
			_set_active_nav("")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("study", "launch")
			_build_launch()
		"adventure":
			_set_active_nav("adventure")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("town", "adventure")
			_build_adventure()
		"home":
			_set_active_nav("home")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("study", "home")
			_build_home()
		"campaign":
			_set_active_nav("campaign")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("town", "campaign")
			_build_campaign()
		"studio":
			_set_active_nav("campaign")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("study", "studio")
			_build_studio(arg)
		"archive":
			_set_active_nav("archive")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("archive", "")
			_build_archive()
		"real":
			_set_active_nav("real")
			if scene3d != null and scene3d.has_method("set_mode"):
				scene3d.set_mode("archive", "")
			_build_real()
		_:
			show_screen("adventure")
	if current_screen == name and screen_host != null:
		_v4_reskin(screen_host, "dark" if name == "adventure" else "paper")
		_motion_screen_in()
	_update_ambient_audio(name)

# ============================================================ R20 audio (sfx + town rain ambience)
func _setup_audio() -> void:
	if sfx_players.is_empty():
		for kind in ["click", "notify", "success", "error"]:
			var path: String = "res://assets/audio/%s.wav" % kind
			if not ResourceLoader.exists(path):
				continue
			var st = load(path)
			if not (st is AudioStream):
				continue
			sfx_streams[kind] = st
			var p := AudioStreamPlayer.new()
			p.name = "Sfx_" + kind
			p.stream = st
			p.volume_db = float(SFX_VOLUME_DB.get(kind, -10.0))
			add_child(p)
			sfx_players[kind] = p
	if ambient_stream == null and ResourceLoader.exists(AMBIENT_RAIN_PATH):
		var a = load(AMBIENT_RAIN_PATH)
		if a is AudioStream:
			ambient_stream = a
			if a is AudioStreamWAV:
				var wav: AudioStreamWAV = a
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
			ambient_player = AudioStreamPlayer.new()
			ambient_player.name = "AmbientRain"
			ambient_player.stream = a
			ambient_player.volume_db = -19.0
			add_child(ambient_player)

## Play a short UI sound (click / notify / success / error). Counts are tracked even headless.
func _play_sfx(kind: String, vol_db: float = -100.0, pitch: float = 1.0) -> void:
	if not audio_sfx_enabled:
		return
	sfx_counts[kind] = int(sfx_counts.get(kind, 0)) + 1
	if DisplayServer.get_name() == "headless":
		return
	var p: AudioStreamPlayer = sfx_players.get(kind)
	if p == null:
		return
	p.volume_db = vol_db if vol_db > -90.0 else float(SFX_VOLUME_DB.get(kind, -10.0))
	p.pitch_scale = pitch
	if p.playing:
		p.stop()
	p.play()

## Town rain ambience plays on adventure + campaign, stops everywhere else.
func _update_ambient_audio(screen_name: String) -> void:
	var want: bool = screen_name == "adventure" or screen_name == "campaign"
	ambient_town = want
	if ambient_player == null or DisplayServer.get_name() == "headless":
		return
	if want:
		if not ambient_player.playing:
			ambient_player.play()
	elif ambient_player.playing:
		ambient_player.stop()

# ============================================================ shared bits
func show_toast(text: String, seconds: float = 2.6) -> void:
	toast_label.text = text
	toast_panel.visible = true
	toast_panel.modulate.a = 1.0
	toast_time = seconds

func _process(delta: float) -> void:
	if toast_time > 0.0:
		toast_time -= delta
		if toast_time <= 0.0:
			toast_panel.visible = false
		elif toast_time < 0.35:
			toast_panel.modulate.a = clampf(toast_time / 0.35, 0.0, 1.0)
	if current_screen == "studio" and studio_dirty:
		studio_save_timer += delta
		if studio_save_timer >= 1.2:
			_save_studio_draft()
	# ---- CRPG HUD live updates
	if current_screen == "adventure":
		if crpg_world != null and crpg_minimap != null:
			crpg_minimap.player_pos = crpg_world.get_player_xz()
			crpg_minimap.player_dir = crpg_world.get_facing_angle()
		if crpg_tooltip != null and crpg_tooltip.visible:
			_crpg_place_tooltip(get_viewport().get_mouse_position())
		if crpg_reward_time > 0.0:
			crpg_reward_time -= delta
			if crpg_reward_time <= 0.0:
				if crpg_reward_banner != null:
					crpg_reward_banner.visible = false
			elif crpg_reward_time < 0.45 and crpg_reward_banner != null:
				crpg_reward_banner.modulate.a = clampf(crpg_reward_time / 0.45, 0.0, 1.0)

# ============================================================ v4 reskin helpers (R03)
# One pass over a built screen/modal converts legacy v3 (navy/orange) widgets to the v4
# oil-paint palette: dark panels become old-paper sheets (writing pages) or ink-green HUD
# plates (adventure / modals), buttons use the R02 ink-button 9-slice art, labels are
# re-inked for their new surface. Manual v4 widgets can set meta v4_skip_subtree / v4_done.
const V4_SKIN_PAPER := "res://assets/ui_v4/paper_sheet.png"
const V4_SKIN_PANEL := "res://assets/ui_v4/paper_panel.png"
const V4_SKIN_DARK := "res://assets/ui_v4/paper_dark.png"
const V4_BTN_DIR := "res://assets/ui_v4/"

func _v4_bg_tint(c: Color) -> Color:
	if c.a <= 0.001:
		return Color(KQUiV4.C_DEEP.r, KQUiV4.C_DEEP.g, KQUiV4.C_DEEP.b, 0.0)
	if c.r > c.g * 1.25 and c.r > 0.35:
		return Color(KQUiV4.C_OCHRE_LIGHT.r, KQUiV4.C_OCHRE_LIGHT.g, KQUiV4.C_OCHRE_LIGHT.b, c.a)
	var lum: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	var k: float = clampf(lum * 2.2, 0.0, 1.0)
	var base: Color = KQUiV4.C_DEEP.lerp(KQUiV4.C_NIGHT, k)
	return Color(base.r, base.g, base.b, c.a)

func _v4_is_palette_color(c: Color) -> bool:
	for p in [KQUiV4.C_NIGHT, KQUiV4.C_DEEP, KQUiV4.C_PAPER, KQUiV4.C_PAPER_DARK, KQUiV4.C_PAPER_LIGHT,
			KQUiV4.C_OCHRE, KQUiV4.C_OCHRE_LIGHT, KQUiV4.C_OCHRE_DARK, KQUiV4.C_RUST, KQUiV4.C_MIST,
			KQUiV4.C_LAMP, KQUiV4.C_INK, KQUiV4.C_INK_SOFT, KQUiV4.C_BONE]:
		if absf(c.r - p.r) < 0.025 and absf(c.g - p.g) < 0.025 and absf(c.b - p.b) < 0.025:
			return true
	return false

func _v4_is_accent(c: Color) -> bool:
	var mx: float = maxf(c.r, maxf(c.g, c.b))
	var mn: float = minf(c.r, minf(c.g, c.b))
	return (mx - mn) > 0.24 and (mx - mn) / maxf(mx, 0.001) > 0.28

func _v4_accent(c: Color, on_paper: bool) -> Color:
	if not _v4_is_accent(c):
		return c
	# warm: orange / gold / yellow
	if c.r >= c.g and c.g >= c.b:
		return Color("#8a4a1e") if on_paper else KQUiV4.C_OCHRE_LIGHT
	# red / rust / purple
	if c.r > c.g and c.b >= c.g * 0.80:
		return Color("#7e2c24") if on_paper else Color("#d07a6a")
	# green / teal
	if c.g >= c.r and c.g >= c.b:
		return Color("#1f6e59") if on_paper else Color("#58cfae")
	# blue / cyan
	return Color("#3c6470") if on_paper else KQUiV4.C_MIST

func _v4_close(c: Color, p: Color) -> bool:
	return absf(c.r - p.r) < 0.03 and absf(c.g - p.g) < 0.03 and absf(c.b - p.b) < 0.03

func _v4_text_color(c: Color, on_paper: bool) -> Color:
	if c.a < 0.05:
		return c
	# NOTE: legacy C_ORANGE_LIGHT (#ffb15c) is within 0.03 of palette C_LAMP (#ffb45a),
	# so palette matching must never shield accent colours from being re-inked on paper.
	if on_paper:
		if _v4_close(c, KQUiV4.C_INK) or _v4_close(c, KQUiV4.C_INK_SOFT) or _v4_close(c, KQUiV4.C_OCHRE_DARK):
			return c
		if _v4_close(c, KQUiV4.C_PAPER) or _v4_close(c, KQUiV4.C_PAPER_DARK) or _v4_close(c, KQUiV4.C_PAPER_LIGHT) \
				or _v4_close(c, KQUiV4.C_BONE) or _v4_close(c, KQUiV4.C_NIGHT) or _v4_close(c, KQUiV4.C_DEEP):
			return KQUiV4.C_INK
		if _v4_is_accent(c):
			return _v4_accent(c, true)
		var lum: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
		if lum > 0.74:
			return KQUiV4.C_INK
		if lum > 0.30:
			return KQUiV4.C_INK_SOFT
		return c
	if _v4_close(c, KQUiV4.C_INK) or _v4_close(c, KQUiV4.C_INK_SOFT):
		return KQUiV4.C_PAPER_LIGHT
	if _v4_close(c, KQUiV4.C_PAPER) or _v4_close(c, KQUiV4.C_PAPER_DARK) or _v4_close(c, KQUiV4.C_PAPER_LIGHT) or _v4_close(c, KQUiV4.C_BONE):
		return c
	if _v4_is_accent(c):
		return _v4_accent(c, false)
	var lum2: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	if lum2 < 0.22:
		return KQUiV4.C_PAPER_LIGHT
	if lum2 < 0.46:
		return KQUiV4.C_MUTED
	if lum2 < 0.66:
		return KQUiV4.C_MUTED
	return KQUiV4.C_BONE

func _v4_badge_pair(c: Color) -> Array:
	if c.r > c.g and c.b > c.g * 0.7:
		return [KQUiV4.C_RUST, KQUiV4.C_PAPER_LIGHT]
	if c.g >= c.r and c.g >= c.b and not (c.r > c.g * 0.92 and c.r > 0.6):
		return [Color("#2f7a61"), KQUiV4.C_PAPER_LIGHT]
	if c.b > c.r and c.b > c.g:
		return [KQUiV4.C_MIST, KQUiV4.C_INK]
	if maxf(c.r, maxf(c.g, c.b)) < 0.45:
		return [Color("#4f625b"), KQUiV4.C_PAPER_LIGHT]
	return [KQUiV4.C_OCHRE, KQUiV4.C_INK]

func _v4_tex_style(tex_file: String, margin: float, l: float, t: float, r: float, b: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = KQUiV4.load_tex(tex_file)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.content_margin_left = l
	sb.content_margin_right = r
	sb.content_margin_top = t
	sb.content_margin_bottom = b
	return sb

func _v4_has_text_input(n: Node) -> bool:
	for c in n.get_children():
		if c is TextEdit:
			return true
		if _v4_has_text_input(c):
			return true
	return false

func _v4_first_label_color(n: Node) -> Color:
	for c in n.get_children():
		if c is Label:
			var c2: Color = (c as Label).get_theme_color("font_color")
			if c2.a > 0.01:
				return c2
		var r: Color = _v4_first_label_color(c)
		if r.a > 0.01:
			return r
	return Color(0, 0, 0, 0)

func _v4_walk(node: Node, on_paper: bool, mode: String, force_fg: Variant = null) -> void:
	if node.has_meta("v4_skip_subtree"):
		return
	if node.has_meta("v4_on_paper"):
		on_paper = bool(node.get_meta("v4_on_paper"))
	var done: bool = node.has_meta("v4_done")
	var child_paper: bool = on_paper
	var child_fg: Variant = force_fg
	if node is KQPaperPanel:
		done = true
		child_paper = str(node.get("variant")) != "dark"
		child_fg = null
	elif node is KQInkButton or node is KQInkTabs or node is KQPortraitFrame or node is KQVoiceColumn or node is KQXPBar or node is KQDieRoll or node is KQSkillRow:
		done = true
	elif node is OptionButton:
		if not done:
			_v4_style_option(node as OptionButton)
	elif node is Button:
		if not done:
			_v4_style_button(node as Button, on_paper)
	elif node is PanelContainer or node is Panel:
		if not done:
			var res: Dictionary = _v4_style_panel(node as Control, on_paper, mode, force_fg)
			child_paper = bool(res["on_paper"])
			child_fg = res["fg"]
	elif node is Label:
		if not done:
			var l: Label = node as Label
			var col: Color = force_fg if (force_fg != null) else _v4_text_color(l.get_theme_color("font_color"), on_paper)
			l.add_theme_color_override("font_color", col)
	elif node is RichTextLabel:
		if not done:
			var rtl: RichTextLabel = node as RichTextLabel
			var rc: Color = force_fg if (force_fg != null) else _v4_text_color(rtl.get_theme_color("default_color"), on_paper)
			rtl.add_theme_color_override("default_color", rc)
	elif node is ProgressBar:
		_v4_style_progress(node as ProgressBar, on_paper)
	elif node is LineEdit:
		_v4_style_line_edit(node as LineEdit)
	elif node is TextEdit:
		var te: TextEdit = node as TextEdit
		te.add_theme_color_override("caret_color", Color("#7a4a1f"))
		te.add_theme_color_override("selection_color", Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.36))
	elif node is ColorRect:
		var cr: ColorRect = node as ColorRect
		var cc: Color = cr.color
		if cc.a < 0.015:
			pass
		elif _v4_is_accent(cc):
			cr.color = _v4_accent(cc, on_paper)
		elif cc.a < 0.35:
			cr.color = Color(KQUiV4.C_INK.r, KQUiV4.C_INK.g, KQUiV4.C_INK.b, 0.22) if on_paper else Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, maxf(cc.a, 0.15))
		elif cc.r < 0.2 and cc.g < 0.2 and cc.b < 0.25:
			cr.color = Color(KQUiV4.C_DEEP.r, KQUiV4.C_DEEP.g, KQUiV4.C_DEEP.b, cc.a)
	elif node is TextureRect:
		_v4_style_tex_rect(node as TextureRect, on_paper)
	for c in node.get_children():
		_v4_walk(c, child_paper, mode, child_fg)

func _v4_style_tex_rect(tr: TextureRect, on_paper: bool) -> void:
	var tx: Texture2D = tr.texture
	if tx is GradientTexture2D and tx.width == 256:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		var mid: Color = Color(KQUiV4.C_OCHRE_DARK.r, KQUiV4.C_OCHRE_DARK.g, KQUiV4.C_OCHRE_DARK.b, 0.55) if on_paper else Color(KQUiV4.C_OCHRE_LIGHT.r, KQUiV4.C_OCHRE_LIGHT.g, KQUiV4.C_OCHRE_LIGHT.b, 0.75)
		g.colors = PackedColorArray([Color(mid.r, mid.g, mid.b, 0.0), mid, Color(mid.r, mid.g, mid.b, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 256
		gt.height = 4
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(1, 0)
		tr.texture = gt

func _v4_style_progress(p: ProgressBar, on_paper: bool) -> void:
	if p.has_meta("v4_done"):
		return
	var fill_c: Color = KQUiV4.C_OCHRE
	var fsb: StyleBox = p.get_theme_stylebox("fill")
	if fsb is StyleBoxFlat:
		fill_c = _v4_accent((fsb as StyleBoxFlat).bg_color, on_paper)
	var h: float = maxf(p.custom_minimum_size.y, 5.0)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.09, 0.08, 0.17) if on_paper else Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.15)
	bg.set_corner_radius_all(int(h * 0.5))
	bg.content_margin_left = 0.0
	bg.content_margin_right = 0.0
	bg.content_margin_top = 0.0
	bg.content_margin_bottom = 0.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_c
	fill.set_corner_radius_all(int(h * 0.5))
	fill.content_margin_left = 0.0
	fill.content_margin_right = 0.0
	fill.content_margin_top = 0.0
	fill.content_margin_bottom = 0.0
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fill)
	p.set_meta("v4_fill_color", fill_c)

func _v4_style_line_edit(e: LineEdit) -> void:
	if e.has_meta("v4_done"):
		return
	e.add_theme_font_override("font", KQUi.font_ui())
	e.add_theme_color_override("font_color", KQUiV4.C_BONE)
	e.add_theme_color_override("font_placeholder_color", Color("#9c9584"))
	e.add_theme_color_override("caret_color", KQUiV4.C_OCHRE_LIGHT)
	var n := KQUi.style_flat(Color(0.063, 0.094, 0.082, 0.94), 5, 12.0, 8.0, Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.50), 1)
	var f := KQUi.style_flat(Color(0.075, 0.11, 0.096, 0.98), 5, 12.0, 8.0, KQUiV4.C_OCHRE_LIGHT, 1)
	e.add_theme_stylebox_override("normal", n)
	e.add_theme_stylebox_override("focus", f)
	e.set_meta("v4_done", true)

func _v4_btn_state_tex(kind: String, state_name: String) -> StyleBoxTexture:
	var f: String = "btn_%s_%s.png" % [kind, state_name]
	if not KQUiV4.has_tex(f):
		f = "btn_%s_normal.png" % kind
	var sb := StyleBoxTexture.new()
	sb.texture = KQUiV4.load_tex(f)
	sb.texture_margin_left = 20.0
	sb.texture_margin_right = 20.0
	sb.texture_margin_top = 16.0
	sb.texture_margin_bottom = 16.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb

func _v4_apply_ink_skin(b: Button, kind: String, l: float, r: float, t: float, btm: float) -> void:
	var pl: float = clampf(l, 16.0, 30.0)
	var pr: float = clampf(r, 16.0, 30.0)
	var pt: float = clampf(t, 5.0, 14.0)
	var pb: float = clampf(btm, 5.0, 14.0)
	for st in [["normal", pt], ["hover", pt], ["pressed", pt + 1.0], ["disabled", pt]]:
		var sn: String = str(st[0])
		var sb: StyleBoxTexture = _v4_btn_state_tex(kind if kind != "danger_ghost" else "ghost", sn)
		sb.content_margin_left = pl
		sb.content_margin_right = pr
		sb.content_margin_top = float(st[1])
		sb.content_margin_bottom = pb
		if sn == "disabled":
			sb.modulate_color = Color(1, 1, 1, 0.38)
		b.add_theme_stylebox_override(sn, sb)
		if sn == "hover":
			b.add_theme_stylebox_override("focus", sb)
	var fc: Color = KQUiV4.C_INK
	var fch: Color = KQUiV4.C_INK
	var fcp: Color = KQUiV4.C_INK
	if kind == "secondary":
		fc = KQUiV4.C_PAPER_LIGHT
		fch = Color("#fff8ea")
		fcp = KQUiV4.C_OCHRE_LIGHT
	elif kind == "danger":
		fc = KQUiV4.C_BONE
		fch = Color("#fff8ea")
		fcp = Color("#ffe3cf")
	elif kind == "danger_ghost":
		fc = Color("#7e2c24")
		fch = KQUiV4.C_RUST
		fcp = Color("#6a221b")
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fch)
	b.add_theme_color_override("font_pressed_color", fcp)
	b.add_theme_color_override("font_hover_pressed_color", fcp)
	b.add_theme_color_override("font_focus_color", fc)
	b.add_theme_color_override("font_disabled_color", Color(fc.r, fc.g, fc.b, 0.42))
	b.set_meta("v4_done", true)

func _v4_style_button(b: Button, on_paper: bool) -> void:
	if b.has_meta("v4_done"):
		return
	var normal: StyleBox = b.get_theme_stylebox("normal")
	# link / flat button
	if b.flat or normal is StyleBoxEmpty or normal == null:
		var lc0: Color = b.get_theme_color("font_color")
		var lc_new: Color = _v4_text_color(lc0, on_paper)
		if not on_paper and (0.2126 * lc0.r + 0.7152 * lc0.g + 0.0722 * lc0.b) < 0.42:
			lc_new = KQUiV4.C_PAPER_LIGHT
		b.add_theme_color_override("font_color", lc_new)
		b.add_theme_color_override("font_hover_color", Color("#5a3512") if on_paper else KQUiV4.C_OCHRE_LIGHT)
		b.add_theme_color_override("font_pressed_color", KQUiV4.C_OCHRE_DARK if on_paper else KQUiV4.C_PAPER_LIGHT)
		b.set_meta("v4_done", true)
		return
	# icon-only buttons (avatar picker / header avatar)
	if b.icon != null and b.text.strip_edges() == "":
		var sel: bool = false
		if normal is StyleBoxFlat:
			var nsb: StyleBoxFlat = normal
			sel = nsb.border_width_left >= 2 and _v4_is_accent(nsb.border_color)
		b.add_theme_stylebox_override("normal", KQUi.style_flat(Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.05), 8, 6.0, 6.0, KQUiV4.C_OCHRE_LIGHT if sel else Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.22), 2 if sel else 1))
		b.add_theme_stylebox_override("hover", KQUi.style_flat(Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.18), 8, 6.0, 6.0, KQUiV4.C_OCHRE_LIGHT, 2))
		b.add_theme_stylebox_override("pressed", KQUi.style_flat(Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.28), 8, 6.0, 6.0, KQUiV4.C_OCHRE_LIGHT, 2))
		b.set_meta("v4_done", true)
		return
	var pl: float = 16.0
	var pr: float = 16.0
	var pt: float = 9.0
	var pb: float = 9.0
	var bg_orig: Color = Color(0.1, 0.13, 0.2, 0.85)
	if normal is StyleBoxFlat:
		var nsb2: StyleBoxFlat = normal
		bg_orig = nsb2.bg_color
		pl = nsb2.content_margin_left
		pr = nsb2.content_margin_right
		pt = nsb2.content_margin_top
		pb = nsb2.content_margin_bottom
	var fc0: Color = b.get_theme_color("font_color")
	var bg_lum: float = 0.2126 * bg_orig.r + 0.7152 * bg_orig.g + 0.0722 * bg_orig.b
	var is_danger_txt: bool = fc0.r > 0.68 and fc0.g < 0.62 and fc0.b < 0.62 and (fc0.r - fc0.g) > 0.18
	var is_danger_txt2: bool = ("Reset" in b.text) or ("Delete" in b.text)
	var is_primary: bool = (bg_orig.a > 0.5 and bg_lum > 0.44 and _v4_is_accent(bg_orig)) or (bg_orig.a > 0.5 and bg_lum > 0.40 and fc0.r < 0.35 and fc0.g < 0.35 and fc0.b < 0.35)
	if is_danger_txt2:
		_v4_apply_ink_skin(b, "danger", pl, pr, pt, pb)
		return
	if is_danger_txt:
		if bg_orig.a < 0.25:
			_v4_apply_ink_skin(b, "danger_ghost", pl, pr, pt, pb)
		else:
			_v4_apply_ink_skin(b, "danger", pl, pr, pt, pb)
		return
	if is_primary:
		_v4_apply_ink_skin(b, "primary", pl, pr, pt, pb)
		return
	if bg_orig.a < 0.09:
		_v4_apply_ink_skin(b, "ghost" if on_paper else "secondary", pl, pr, pt, pb)
		return
	_v4_apply_ink_skin(b, "secondary", pl, pr, pt, pb)

func _v4_style_option(o: OptionButton) -> void:
	if o.has_meta("v4_done"):
		return
	o.add_theme_color_override("font_color", KQUiV4.C_BONE)
	o.add_theme_color_override("font_hover_color", Color("#fff8ea"))
	o.add_theme_color_override("font_pressed_color", KQUiV4.C_OCHRE_LIGHT)
	for st in ["normal", "hover", "pressed", "focus"]:
		var kind_s: String = "hover" if st == "focus" else st
		var sb: StyleBoxTexture = _v4_btn_state_tex("secondary", kind_s)
		sb.content_margin_left = 14.0
		sb.content_margin_right = 28.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		o.add_theme_stylebox_override(st, sb)
	o.set_meta("v4_done", true)

func _v4_style_panel(c: Control, on_paper: bool, mode: String, fork_fg: Variant = null) -> Dictionary:
	var sb0: StyleBox = c.get_theme_stylebox("panel")
	if not (sb0 is StyleBoxFlat):
		return {"on_paper": on_paper, "fg": fork_fg}
	var sb: StyleBoxFlat = sb0
	var bg: Color = sb.bg_color
	var pl: float = sb.content_margin_left
	var pr: float = sb.content_margin_right
	var pt: float = sb.content_margin_top
	var pb: float = sb.content_margin_bottom
	var rad: int = sb.corner_radius_top_left
	var has_border: bool = (sb.border_width_left + sb.border_width_right + sb.border_width_top + sb.border_width_bottom) > 0
	var acc_orig: Color = sb.border_color if has_border else bg
	var lum: float = 0.2126 * bg.r + 0.7152 * bg.g + 0.0722 * bg.b
	# ---- badge dot / avatar ring (round, almost no padding)
	if rad >= 14 and pl <= 4.0 and pr <= 4.0 and pt <= 4.0 and pb <= 4.0:
		var lc: Color = _v4_first_label_color(c)
		if lc.a > 0.01:
			var pair: Array = _v4_badge_pair(bg)
			var nsb := StyleBoxFlat.new()
			nsb.bg_color = pair[0]
			nsb.set_corner_radius_all(maxi(rad, 10))
			nsb.set_border_width_all(1)
			nsb.border_color = Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.55)
			nsb.content_margin_left = pl
			nsb.content_margin_right = pr
			nsb.content_margin_top = pt
			nsb.content_margin_bottom = pb
			c.add_theme_stylebox_override("panel", nsb)
			c.set_meta("v4_done", true)
			return {"on_paper": on_paper, "fg": pair[1]}
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = KQUiV4.C_DEEP
		rsb.set_corner_radius_all(rad)
		rsb.set_border_width_all(2)
		rsb.border_color = KQUiV4.C_OCHRE_DARK if on_paper else KQUiV4.C_OCHRE_LIGHT
		rsb.content_margin_left = pl
		rsb.content_margin_right = pr
		rsb.content_margin_top = pt
		rsb.content_margin_bottom = pb
		c.add_theme_stylebox_override("panel", rsb)
		c.set_meta("v4_done", true)
		return {"on_paper": false, "fg": null}
	# ---- pill / tag (small padding, rounded)
	if pt <= 6.0 and pb <= 6.0 and pl >= 6.0 and pl <= 14.0 and pr >= 6.0 and pr <= 14.0 and rad <= 16:
		var orig_fg: Color = _v4_first_label_color(c)
		var fg2: Color = KQUiV4.C_PAPER_LIGHT
		if orig_fg.a > 0.01 and _v4_is_accent(orig_fg):
			fg2 = _v4_accent(orig_fg, false)
		elif _v4_is_accent(bg):
			fg2 = KQUiV4.C_OCHRE_LIGHT
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.095, 0.135, 0.12, 0.95)
		psb.set_corner_radius_all(8)
		psb.set_border_width_all(1)
		psb.border_color = Color(KQUiV4.C_OCHRE_LIGHT.r, KQUiV4.C_OCHRE_LIGHT.g, KQUiV4.C_OCHRE_LIGHT.b, 0.45)
		psb.content_margin_left = pl
		psb.content_margin_right = pr
		psb.content_margin_top = pt
		psb.content_margin_bottom = pb
		c.add_theme_stylebox_override("panel", psb)
		c.set_meta("v4_done", true)
		return {"on_paper": false, "fg": fg2}
	# ---- translucent tint / inset row
	if bg.a < 0.55:
		if bg.a < 0.015:
			return {"on_paper": on_paper, "fg": fork_fg}
		var isb := StyleBoxFlat.new()
		isb.set_corner_radius_all(5 if rad > 7 else rad)
		isb.content_margin_left = pl
		isb.content_margin_right = pr
		isb.content_margin_top = pt
		isb.content_margin_bottom = pb
		if on_paper:
			isb.bg_color = Color(0.42, 0.32, 0.19, 0.10)
			if has_border or sb.border_width_left >= 2:
				isb.set_border_width_all(1)
				isb.border_color = Color(KQUiV4.C_OCHRE_DARK.r, KQUiV4.C_OCHRE_DARK.g, KQUiV4.C_OCHRE_DARK.b, 0.38)
				if sb.border_width_left >= 2:
					isb.border_width_left = 3
					isb.border_color = Color(KQUiV4.C_OCHRE_DARK.r, KQUiV4.C_OCHRE_DARK.g, KQUiV4.C_OCHRE_DARK.b, 0.72)
			c.add_theme_stylebox_override("panel", isb)
			c.set_meta("v4_done", true)
			return {"on_paper": true, "fg": null}
		isb.bg_color = Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.055)
		if has_border or sb.border_width_left >= 2:
			isb.set_border_width_all(1)
			isb.border_color = Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.15) if not _v4_is_accent(acc_orig) else _v4_accent(acc_orig, false)
			if sb.border_width_left >= 2:
				isb.border_width_left = 3
				isb.border_color = _v4_accent(acc_orig, false) if _v4_is_accent(acc_orig) else KQUiV4.C_OCHRE
		c.add_theme_stylebox_override("panel", isb)
		c.set_meta("v4_done", true)
		return {"on_paper": false, "fg": null}
	# ---- light parchment flat (e.g. editor sheet) : keep / mark on paper
	if lum > 0.55:
		if _v4_has_text_input(c):
			return {"on_paper": true, "fg": null}
		var psb0 := _v4_tex_style("paper_sheet.png", 28.0, maxf(pl, 18.0), maxf(pt, 14.0), maxf(pr, 18.0), maxf(pb, 14.0))
		c.add_theme_stylebox_override("panel", psb0)
		c.set_meta("v4_done", true)
		return {"on_paper": true, "fg": null}
	# ---- dark panel
	if _v4_has_text_input(c):
		var dsb_te := _v4_tex_style("paper_dark.png", 36.0, maxf(pl, 14.0), maxf(pt, 12.0), maxf(pr, 14.0), maxf(pb, 12.0))
		c.add_theme_stylebox_override("panel", dsb_te)
		c.set_meta("v4_done", true)
		return {"on_paper": false, "fg": null}
	if mode == "paper":
		var psb := _v4_tex_style("paper_sheet.png", 28.0, maxf(pl, 20.0), maxf(pt, 16.0), maxf(pr, 20.0), maxf(pb, 16.0))
		c.add_theme_stylebox_override("panel", psb)
		c.set_meta("v4_done", true)
		return {"on_paper": true, "fg": null}
	var dsb := _v4_tex_style("paper_dark.png", 36.0, maxf(pl, 14.0), maxf(pt, 12.0), maxf(pr, 14.0), maxf(pb, 12.0))
	c.add_theme_stylebox_override("panel", dsb)
	c.set_meta("v4_done", true)
	return {"on_paper": false, "fg": null}

func _v4_reskin(root: Node, mode: String = "paper") -> void:
	if root == null:
		return
	_v4_walk(root, false, mode, null)

func _v4_reskin_overlay() -> void:
	if overlay_host != null and overlay_host.get_child_count() > 0:
		_v4_reskin(overlay_host, "dark")

func _gradient_rect(c1: Color, c2: Color, c3: Color, horizontal: bool = true) -> TextureRect:
	c1 = _v4_bg_tint(c1)
	c2 = _v4_bg_tint(c2)
	c3 = _v4_bg_tint(c3)
	var g := Gradient.new()
	g.colors = PackedColorArray([c1, c2, c3])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 128
	gt.height = 8
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0) if horizontal else Vector2(0, 1)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

func _make_scroll(parent: Control, margin_l: int, margin_r: int, margin_t: int, margin_b: int) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var mc := MarginContainer.new()
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.add_theme_constant_override("margin_left", margin_l)
	mc.add_theme_constant_override("margin_right", margin_r)
	mc.add_theme_constant_override("margin_top", margin_t)
	mc.add_theme_constant_override("margin_bottom", margin_b)
	sc.add_child(mc)
	var v := KQUi.vbox(14)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.add_child(v)
	return v

func _avatar_tex(key: String, size: float = 48.0) -> TextureRect:
	return KQUi.texture(DataStore.avatar_path(key), Vector2(size, size))

func _sub_color(sub_id: String) -> Color:
	var s: Dictionary = DataStore.get_sub(sub_id)
	var c: String = str(s.get("accent", "#ff8a4c"))
	if c == "":
		return Color("#ff8a4c")
	return Color(c)

func _stage_key(idx: int) -> String:
	return str(idx)

func _clip(s: String, max_len: int) -> String:
	if s.length() <= max_len:
		return s
	return s.substr(0, max_len - 1) + "…"

func _text_of(v) -> String:
	if typeof(v) == TYPE_ARRAY:
		var parts: Array = []
		for x in v:
			parts.append(str(x))
		return "\n".join(PackedStringArray(parts))
	if v == null:
		return ""
	return str(v)

func _stage_rec(idx: int) -> Dictionary:
	return save.stages[str(idx)]

func _stage_unlocked(stage: Dictionary) -> bool:
	return int(save.get("karma", 0)) >= int(stage.get("unlockAt", 0))

func _stage_threads(stage: Dictionary) -> Array:
	var out: Array = []
	for id in stage.get("threads", []):
		var p: Dictionary = DataStore.get_post(str(id))
		if not p.is_empty():
			out.append(p)
	return out

func _next_stage_to_play() -> int:
	var camp: Array = DataStore.campaign()
	for i in range(camp.size()):
		var st: Dictionary = camp[i]
		if _stage_unlocked(st) and not bool(_stage_rec(i).get("mastered", false)):
			return i
	return -1

func _goto_next_stage(from_idx: int) -> void:
	KQUi.clear_children(overlay_host)
	var camp: Array = DataStore.campaign()
	for j in range(1, camp.size()):
		var i: int = (from_idx + j) % camp.size()
		if i == from_idx:
			continue
		if _stage_unlocked(camp[i]):
			_enter_stage(i, -1, false)
			return
	show_screen("campaign")

# ============================================================ launch screen
func _build_launch() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_meta("v4_skip_subtree", true)
	screen_host.add_child(root)

	var shade := _gradient_rect(Color(0.063, 0.094, 0.082, 0.94), Color(0.114, 0.165, 0.149, 0.72), Color(0.114, 0.165, 0.149, 0.0))
	shade.anchor_left = 0.0
	shade.anchor_right = 0.66
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	root.add_child(shade)
	var top_glow := _gradient_rect(Color(0.72, 0.52, 0.27, 0.22), Color(0.72, 0.52, 0.27, 0.08), Color(0.11, 0.16, 0.14, 0.0), false)
	top_glow.anchor_left = 0.0
	top_glow.anchor_right = 1.0
	top_glow.anchor_top = 0.0
	top_glow.anchor_bottom = 0.55
	root.add_child(top_glow)

	var mc := MarginContainer.new()
	mc.anchor_left = 0.0
	mc.anchor_right = 0.57
	mc.anchor_top = 0.0
	mc.anchor_bottom = 1.0
	mc.add_theme_constant_override("margin_left", 66)
	mc.add_theme_constant_override("margin_right", 18)
	mc.add_theme_constant_override("margin_top", 36)
	mc.add_theme_constant_override("margin_bottom", 36)
	root.add_child(mc)
	var left := KQUi.vbox(15)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	mc.add_child(left)

	var kick_row := KQUi.hbox(8)
	kick_row.add_child(KQUiV4.pill("REDDIT WRITING CRPG · GODOT 4 HD 3D", KQUiV4.C_OCHRE_LIGHT, Color(0.07, 0.10, 0.09, 0.90), 11))
	kick_row.add_child(KQUiV4.pill("v4.0 · The Painted Five Gates", KQUiV4.C_PAPER_LIGHT, Color(0.13, 0.19, 0.17, 0.90), 11))
	left.add_child(kick_row)

	var title := RichTextLabel.new()
	title.bbcode_enabled = true
	title.fit_content = true
	title.scroll_active = false
	title.selection_enabled = false
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_override("normal_font", KQUi.font_serif_bold())
	title.add_theme_font_override("bold_font", KQUi.font_serif_bold())
	title.add_theme_font_size_override("normal_font_size", 72)
	title.add_theme_font_size_override("bold_font_size", 72)
	title.add_theme_color_override("default_color", KQUiV4.C_BONE)
	title.text = "[color=#d6a565]Karma[/color] & Quill"
	title.custom_minimum_size = Vector2(0, 92)
	left.add_child(title)
	var title_rule := KQUi.hbox(8)
	var gold_diamond := KQUi.label("◆", 10, KQUiV4.C_OCHRE_LIGHT, false)
	gold_diamond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_rule.add_child(gold_diamond)
	var rule_line: TextureRect = KQUiV4.divider(false, 2.0)
	rule_line.custom_minimum_size.x = 300
	rule_line.size_flags_horizontal = Control.SIZE_FILL
	title_rule.add_child(rule_line)
	title_rule.add_child(KQUi.spacer(true))
	left.add_child(title_rule)

	var sub := KQUi.label("Stroll the flagstones of the Five Gates, take commissions from scholar cats, and write answers worth upvoting.", 25, KQUiV4.C_PAPER_LIGHT, true, true, true)
	left.add_child(sub)

	var desc := KQUi.label("Play a ginger-cat writer new to Reddit: left-click to walk, talk to the five scholar-cat wardens for commissions, write English replies in the Writing Studio for a 0–100 score, Karma, coins, word cards and badges. Glowing loose pages lie scattered round the plaza — walk over to collect rewards. Works offline too.", 15, Color("#c9c1ac"), true)
	desc.custom_minimum_size.y = 52
	left.add_child(desc)

	var pills := KQUi.hflow(8, 8)
	for t in ["CRPG click-to-move · dialogue commissions", "5 communities · 20 writing prompts", "Local offline grading", "20,274 real MADOC posts"]:
		pills.add_child(KQUiV4.pill(t, KQUiV4.C_PAPER_LIGHT, Color(0.12, 0.17, 0.15, 0.86), 11))
	left.add_child(pills)

	left.add_child(KQUi.vsep(4))
	var cta := KQUi.hbox(10)
	var start_btn: KQInkButton = KQUiV4.ink_button("Enter the Five Gates Plaza →", "primary")
	start_btn.custom_minimum_size = Vector2(200, 52)
	start_btn.add_theme_font_size_override("font_size", 16)
	start_btn.pressed.connect(_on_launch_start)
	cta.add_child(start_btn)
	var tut_btn: KQInkButton = KQUiV4.ink_button("Field Guide", "secondary")
	tut_btn.custom_minimum_size = Vector2(112, 52)
	tut_btn.pressed.connect(show_tutorial)
	cta.add_child(tut_btn)
	var real_btn: KQInkButton = KQUiV4.ink_button("Browse Real Threads first", "secondary")
	real_btn.custom_minimum_size = Vector2(150, 52)
	real_btn.pressed.connect(func(): show_screen("real"))
	cta.add_child(real_btn)
	left.add_child(cta)

	left.add_child(KQUi.vsep(8))
	var stats := KQUi.hbox(0)
	stats.add_child(_launch_stat("5", "scholar-cat wardens · 20 commissions", 190))
	stats.add_child(_launch_stat("20,274", "real MADOC posts", 190))
	stats.add_child(_launch_stat("100+", "words — the sweet spot for a reply", 170))
	left.add_child(stats)

	# right bottom floating mentor card — old paper sheet on the oil-painted desk
	var card: KQPaperPanel = KQUiV4.paper_panel("sheet", 20, 16)
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -372.0
	card.offset_right = -28.0
	card.offset_top = -266.0
	card.offset_bottom = -22.0
	root.add_child(card)
	var cv := KQUi.vbox(6)
	card.add_child(cv)
	var ch := KQUi.hbox(10)
	var mentor_ring := PanelContainer.new()
	var mring := KQUi.style_flat(KQUiV4.C_DEEP, 24, 2.0, 2.0, KQUiV4.C_OCHRE_DARK, 1)
	mentor_ring.add_theme_stylebox_override("panel", mring)
	mentor_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mentor_ring.add_child(_avatar_tex("npc_historian", 42))
	ch.add_child(mentor_ring)
	var cv2 := KQUi.vbox(1)
	cv2.add_child(KQUi.label("Prof. Scholar Cat · Writing Mentor", 14, KQUiV4.C_INK, false, true))
	cv2.add_child(KQUi.label("Don't fear a bad draft — just write the first sentence.", 12, KQUiV4.C_INK_SOFT, true))
	ch.add_child(cv2)
	cv.add_child(ch)
	cv.add_child(KQUiV4.divider(true, 8.0))
	var tip := KQUi.label("Left-click to walk → click a scholar cat to talk → take a commission and write 100+ words in English → return to the Five Gates to claim your reward. New here? Read the Field Guide first.", 12, KQUiV4.C_INK_SOFT, true)
	tip.custom_minimum_size.y = 30
	cv.add_child(tip)
	var link_row := KQUi.hbox(8)
	var tut_link: KQInkButton = KQUiV4.ink_button("Open the Field Guide →", "ghost", true)
	tut_link.pressed.connect(show_tutorial)
	link_row.add_child(tut_link)
	cv.add_child(link_row)

func _launch_stat(big: String, small: String, width: float) -> VBoxContainer:
	var v := KQUi.vbox(2)
	v.custom_minimum_size.x = width
	var num := KQUi.label(big, 28, KQUiV4.C_OCHRE_LIGHT, false, true, true)
	v.add_child(num)
	var l := KQUi.label(small, 12, KQUiV4.C_MUTED, false)
	l.clip_text = true
	v.add_child(l)
	return v

func _on_launch_start() -> void:
	if not bool(save.get("tutorial_seen", false)):
		show_tutorial(true)
	else:
		show_screen("adventure")

func _enter_adventure() -> void:
	show_screen("adventure")

func _start_first_mission_or_campaign() -> void:
	if not bool(save.get("first_mission_done", false)):
		_enter_stage(0, 0, false)
	else:
		var idx: int = _next_stage_to_play()
		if idx >= 0:
			_enter_stage(idx, -1, false)
		else:
			show_screen("campaign")

# ============================================================ home screen
func _build_home() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_host.add_child(root)

	var shade := _gradient_rect(Color(0.015, 0.025, 0.048, 0.86), Color(0.018, 0.03, 0.056, 0.52), Color(0.02, 0.03, 0.05, 0.0))
	shade.anchor_left = 0.0
	shade.anchor_right = 0.70
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.offset_top = 63.0
	root.add_child(shade)

	var body := Control.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_top = 64.0
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)

	var left_sc := ScrollContainer.new()
	left_sc.anchor_left = 0.0
	left_sc.anchor_right = 0.70
	left_sc.anchor_top = 0.0
	left_sc.anchor_bottom = 1.0
	left_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(left_sc)
	var mc := MarginContainer.new()
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.add_theme_constant_override("margin_left", 28)
	mc.add_theme_constant_override("margin_right", 14)
	mc.add_theme_constant_override("margin_top", 22)
	mc.add_theme_constant_override("margin_bottom", 26)
	left_sc.add_child(mc)
	var v := KQUi.vbox(15)
	mc.add_child(v)

	# top greeting row
	var greet := KQUi.hbox(10)
	var gbar := ColorRect.new()
	gbar.color = Color("#ffb35c")
	gbar.custom_minimum_size = Vector2(4, 28)
	gbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	greet.add_child(gbar)
	greet.add_child(KQUi.label("Home", 30, KQUi.C_TEXT, false, true, true))
	greet.add_child(KQUi.label("·  Welcome back, %s" % str(save.user), 14, KQUi.C_MUTED, false))
	greet.add_child(KQUi.spacer(true))
	var char_btn := KQUi.button("Character Sheet", false, true, true)
	char_btn.pressed.connect(show_character_panel)
	greet.add_child(char_btn)
	var persona_btn := KQUi.button("Persona & save", false, true, true)
	persona_btn.pressed.connect(show_persona_modal)
	greet.add_child(persona_btn)
	v.add_child(greet)

	# quick start banner — v4 old-paper case dossier card (replaces the bright v3 bitmap)
	var banner: KQPaperPanel = KQUiV4.paper_panel("paper", 30, 20)
	banner.custom_minimum_size = Vector2(0, 204)
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.set_meta("v4_skip_subtree", true)
	var bm := MarginContainer.new()
	bm.set_anchors_preset(Control.PRESET_FULL_RECT)
	bm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.add_theme_constant_override("margin_left", 6)
	bm.add_theme_constant_override("margin_right", 6)
	bm.add_theme_constant_override("margin_top", 2)
	bm.add_theme_constant_override("margin_bottom", 2)
	banner.add_child(bm)
	var bh := KQUi.hbox(16)
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bm.add_child(bh)
	var bv := KQUi.vbox(5)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(bv)
	var qp := KQUi.hbox(6)
	qp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qp.add_child(KQUiV4.pill("Quick start · Five Gates Plaza", KQUiV4.C_OCHRE_LIGHT, KQUiV4.C_NIGHT, 11))
	bv.add_child(qp)
	var next_idx: int = _next_stage_to_play()
	var next_txt: String = "Your first commission waits at the History Gate, r/AskHistorians."
	if next_idx >= 0:
		var st: Dictionary = DataStore.campaign()[next_idx]
		next_txt = "Next commission: %s · write 100 words, score 85+ and return to the plaza for your reward."
		next_txt = next_txt % [str(st.name)]
	elif _mastered_count() >= 5:
		next_txt = "All five gates cleared! Chase higher scores, or review in the Archive."
	else:
		next_txt = "Keep earning Karma to unlock the next gate."
	var any_claim: int = _crpg_any_unclaimed_stage()
	var bhead_txt: String = next_txt
	if any_claim >= 0:
		bhead_txt = "A gate reward is waiting — return to the Five Gates Plaza to claim it. " + next_txt
	var bhead := KQUi.label(bhead_txt, 20, KQUiV4.C_INK, true, true, true)
	bv.add_child(bhead)
	var bdesc := KQUi.label("Left-click to walk → click a cat to talk → take a commission into the Writing Studio → return to the plaza to claim. Pick up glowing loose pages on the way for coins and Karma.", 13, KQUiV4.C_INK_SOFT, true)
	bv.add_child(bdesc)
	var brow := KQUi.hbox(8)
	brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var go_btn: KQInkButton = KQUiV4.ink_button("Claim reward in plaza →" if any_claim >= 0 else "Enter the Five Gates Plaza →", "primary")
	go_btn.add_theme_font_size_override("font_size", 14)
	go_btn.pressed.connect(_go_adventure_smart)
	brow.add_child(go_btn)
	var bh_tut: KQInkButton = KQUiV4.ink_button("Read the Field Guide", "ghost")
	bh_tut.add_theme_font_size_override("font_size", 14)
	bh_tut.pressed.connect(show_tutorial)
	brow.add_child(bh_tut)
	bv.add_child(brow)
	bh.add_child(KQUi.spacer(false))
	var big_cat_box := PanelContainer.new()
	var bc_sb := KQUi.style_flat(KQUiV4.C_NIGHT, 44, 4.0, 4.0, KQUiV4.C_OCHRE, 2)
	big_cat_box.add_theme_stylebox_override("panel", bc_sb)
	big_cat_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	big_cat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_cat_box.add_child(_avatar_tex(str(save.get("avatar", "user_op")), 84))
	bh.add_child(big_cat_box)
	v.add_child(banner)
	_panel_click(banner, _go_adventure_smart)

	# stat cards row
	var stats := KQUi.hbox(10)
	v.add_child(stats)
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))
	stats.add_child(_stat_card("KARMA", str(int(save.get("karma", 0))), "to next level " + (("%d" % (int(lv.next) - int(save.karma))) if int(lv.next) >= 0 else "Max level"), KQUi.C_ORANGE_LIGHT, _level_frac()))
	stats.add_child(_stat_card("LEVEL", "Lv.%d" % int(lv.idx), str(lv.title), KQUi.C_GOLD, 0.0))
	stats.add_child(_stat_card("GATES MASTERED", "%d / 5" % _mastered_count(), "avg best %s" % (str(_avg_best()) if _avg_best() > 0 else "—"), KQUi.C_GREEN, float(_mastered_count()) / 5.0))
	stats.add_child(_stat_card("STREAK", "%d days" % int(save.get("streak", 0)), "%d word cards" % save.get("word_cards", {}).size(), KQUi.C_BLUE, clampf(float(save.word_cards.size()) / 15.0, 0.0, 1.0)))

	# feature cards (4 across; every whole card is clickable)
	var feat := KQUi.hbox(10)
	v.add_child(feat)
	feat.add_child(_feature_card("01", "Adventure · The Painted Five Gates", "CRPG click-to-move: tour the five gate landmarks, take commissions from the 5 scholar cats, talk for rewards, pick up loose pages, then score high in the Writing Studio.", "Enter the Five Gates Plaza →", KQUi.C_ORANGE, _go_adventure_smart))
	feat.add_child(_feature_card("02", "Campaign", "Five gate landmarks, 20 in-depth writing prompts, local 0–100 grading and 12 badges.", "Open Campaign →", KQUi.C_GOLD, func(): show_screen("campaign")))
	feat.add_child(_feature_card("03", "Archive", "20 curated game threads, your notebook, word cards and the badge wall — plus the 3D Tidal Archive Hall.", "Open Archive →", Color("#b07cff"), func(): show_screen("archive")))
	feat.add_child(_feature_card("04", "Real Threads", "20,274 real MADOC posts (174 Reddit + 20,100 Bluesky) — reading only, never scored.", "Browse posts →", KQUi.C_BLUE, func(): show_screen("real")))

	# recent notebook strip
	var recent_head := KQUi.hbox(8)
	recent_head.add_child(KQUi.label("◆", 9, KQUi.C_GOLD, false))
	recent_head.add_child(KQUi.label("Recent writing", 16, KQUi.C_TEXT, false, true, true))
	recent_head.add_child(KQUi.ornament_rule(true, 1.5))
	v.add_child(recent_head)
	var recent := KQUi.panel(Color(0.045, 0.062, 0.10, 0.78), 14, 16.0, 12.0, KQUi.C_BORDER, 1)
	v.add_child(recent)
	var rv := KQUi.vbox(8)
	recent.add_child(rv)
	var any_recent: bool = false
	for i in range(5):
		var rec: Dictionary = _stage_rec(i)
		if int(rec.get("attempts", 0)) > 0:
			any_recent = true
			var st: Dictionary = DataStore.campaign()[i]
			var rh := KQUi.hbox(10)
			rh.add_child(KQUi.pill("Stage %d" % (i + 1), _sub_color(str(st.id)), Color(1, 1, 1, 0.06), 11))
			rh.add_child(KQUi.label(str(st.name), 14, KQUi.C_TEXT, false, true))
			rh.add_child(KQUi.label("Best %d · %d submissions" % [int(rec.get("best", 0)), int(rec.get("attempts", 0))], 12, KQUi.C_MUTED, false))
			rh.add_child(KQUi.spacer(true))
			var rb := KQUi.button("Keep writing", false, true, true)
			rb.pressed.connect(_open_stage_from_home.bind(i))
			rh.add_child(rb)
			rv.add_child(rh)
	if not any_recent:
		rv.add_child(KQUi.label("No submissions yet. After your first Submit, each stage's best score and latest attempt show up here.", 13, KQUi.C_MUTED, true))

	# right side 3D caption
	var cap := KQUi.panel(Color(0.035, 0.05, 0.085, 0.78), 16, 16.0, 13.0, Color(1, 0.82, 0.52, 0.22), 1)
	cap.anchor_left = 1.0
	cap.anchor_right = 1.0
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = -330.0
	cap.offset_right = -24.0
	cap.offset_top = -146.0
	cap.offset_bottom = -22.0
	body.add_child(cap)
	var cv := KQUi.vbox(5)
	cap.add_child(cv)
	var ch := KQUi.hbox(9)
	ch.add_child(_avatar_tex("npc_historian", 38))
	var cn := KQUi.vbox(0)
	cn.add_child(KQUi.label("Desk Island · Scholar Cats", 14, Color("#ffe1c2"), false, true))
	cn.add_child(KQUi.label("Godot 4 Forward+ · 2K PBR · Blender HD models", 11, KQUi.C_DIM, false))
	ch.add_child(cn)
	cv.add_child(ch)
	cv.add_child(KQUi.label("Quill, lamp, bookshelf and mug all sit on the desk. Move the mouse and the scholar cat turns to look at you.", 12, KQUi.C_MUTED, true))

func _open_stage_from_home(idx: int) -> void:
	if not _stage_unlocked(DataStore.campaign()[idx]):
		show_toast("This stage is still locked: %d Karma needed." % int(DataStore.campaign()[idx].get("unlockAt", 0)))
		return
	_enter_stage(idx, -1, false)

## Make a whole card/panel respond to left clicks (inner Buttons still take precedence).
func _panel_click(panel: Control, cb: Callable) -> void:
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			panel.accept_event()
			cb.call()
	)

## Make every descendant of a clickable card/decorative plate transparent to mouse hits.
func _mouse_ignore_descendants(node: Node) -> void:
	for c in node.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mouse_ignore_descendants(c)

func _stat_card(caption: String, big: String, sub: String, accent: Color, frac: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _v4_tex_style("paper_sheet.png", 28.0, 15.0, 12.0, 15.0, 12.0))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.set_meta("v4_skip_subtree", true)
	var ink_accent: Color = _v4_accent(accent, true)
	var v := KQUi.vbox(3)
	p.add_child(v)
	var cap_row := KQUi.hbox(6)
	cap_row.add_child(KQUi.label("◆", 8, ink_accent, false))
	cap_row.add_child(KQUi.label(caption, 10, KQUiV4.C_INK_SOFT, false, true))
	v.add_child(cap_row)
	v.add_child(KQUi.label(big, 25, ink_accent, false, true, true))
	var sl := KQUi.label(sub, 11, KQUiV4.C_INK_SOFT, false)
	sl.clip_text = true
	v.add_child(sl)
	var bar := KQUi.progress(clampf(frac, 0.0, 1.0) * 100.0, 100.0, ink_accent, 5.0)
	bar.add_theme_stylebox_override("background", KQUi.style_flat(Color(0.10, 0.09, 0.08, 0.16), 2, 0.0, 0.0))
	bar.add_theme_stylebox_override("fill", KQUi.style_flat(ink_accent, 2, 0.0, 0.0))
	v.add_child(bar)
	return p

func _feature_card(num: String, title: String, desc: String, cta: String, accent: Color, cb: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _v4_tex_style("paper_sheet.png", 28.0, 16.0, 14.0, 16.0, 14.0))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.set_meta("v4_skip_subtree", true)
	var ink_accent: Color = _v4_accent(accent, true)
	var v := KQUi.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var top := KQUi.hbox(8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bpair: Array = _v4_badge_pair(accent)
	var num_badge := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = bpair[0]
	bsb.set_corner_radius_all(16)
	bsb.set_border_width_all(1)
	bsb.border_color = Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.55)
	bsb.content_margin_left = 0.0
	bsb.content_margin_right = 0.0
	bsb.content_margin_top = 0.0
	bsb.content_margin_bottom = 0.0
	num_badge.add_theme_stylebox_override("panel", bsb)
	num_badge.custom_minimum_size = Vector2(32, 32)
	num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nb_l := KQUi.label(num, 12, bpair[1], false, true)
	nb_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nb_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_badge.add_child(nb_l)
	top.add_child(num_badge)
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("OPEN →", 9, Color(ink_accent.r, ink_accent.g, ink_accent.b, 0.78), false, true))
	v.add_child(top)
	v.add_child(KQUi.label(title, 18, KQUiV4.C_INK, false, true, true))
	var d := KQUi.label(desc, 12, KQUiV4.C_INK_SOFT, true)
	d.custom_minimum_size.y = 54
	v.add_child(d)
	v.add_child(KQUi.spacer(false))
	var b := KQUi.link_button(cta, 13, ink_accent)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_hover_color", Color("#5a3512"))
	b.add_theme_color_override("font_pressed_color", KQUiV4.C_OCHRE_DARK)
	b.pressed.connect(cb)
	v.add_child(b)
	KQUi.hover_lift(p, Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	_panel_click(p, cb)
	return p

# ============================================================ modal shell
func _modal_begin(title_text: String, width: float = 820.0, height: float = 620.0, kicker_text: String = "") -> Dictionary:
	if char_panel_open:
		close_character_panel()
	if thought_panel_open:
		close_thought_cabinet()
	if casebook_panel_open:
		close_casebook_panel()
	if shop_panel_open:
		close_stationery_shop()
	KQUi.clear_children(overlay_host)
	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.014, 0.026, 0.80)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_host.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_host.add_child(center)
	# R19: plain holder (not a Container) keeps the panel's layout rect stable while the modal rises 6px.
	var holder := Control.new()
	holder.name = "ModalHolder"
	holder.custom_minimum_size = Vector2(width, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, height)
	var msb := KQUi.style_flat(Color("#0d1524"), 20, 24.0, 18.0, Color(1, 0.82, 0.52, 0.30), 1)
	msb.border_width_top = 2
	msb.border_color = Color(1, 0.82, 0.52, 0.55)
	KQUi.shadow(msb, Color(0, 0, 0, 0.55), 24, Vector2(0, 10))
	panel.add_theme_stylebox_override("panel", msb)
	holder.add_child(panel)
	panel.position = Vector2.ZERO
	panel.size = Vector2(width, height)
	var rootv := KQUi.vbox(11)
	panel.add_child(rootv)
	var head_h := KQUi.hbox(9)
	rootv.add_child(head_h)
	if kicker_text != "":
		var kp := KQUi.pill(kicker_text, KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.16), 11)
		kp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head_h.add_child(kp)
	head_h.add_child(KQUi.spacer(true))
	var close_btn := KQUi.button("Close ×", false, true, true)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_modal_close)
	head_h.add_child(close_btn)
	var tl := KQUi.label(title_text, 23, KQUi.C_TEXT, true, true, true)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rootv.add_child(tl)
	rootv.add_child(KQUi.ornament_rule(true, 2.0))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rootv.add_child(sc)
	var body := KQUi.vbox(10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size.x = 10
	sc.add_child(body)
	var foot := KQUi.hbox(9)
	rootv.add_child(foot)
	_motion_modal_in(panel, Vector2.ZERO)
	call_deferred("_v4_reskin_overlay")
	return {"panel": panel, "body": body, "footer": foot, "scroll": sc, "title": tl}

func _modal_close() -> void:
	if settings_open:
		settings_open = false
	if current_screen == "studio" and bool(post_modal_clue_result.get("new", false)):
		_refresh_studio_post_clue_hint()
	post_modal_clue_card = null
	KQUi.clear_children(overlay_host)

# ============================================================ tutorial
func show_tutorial(from_launch: bool = false) -> void:
	var tut: Dictionary = DataStore.crpg_tutorial()
	if tut.is_empty():
		tut = DataStore.tutorial()
	var m: Dictionary = _modal_begin(str(tut.get("title", "First time here? Follow 4 steps")), 860.0, 680.0, str(tut.get("kicker", "HOW TO PLAY · CRPG FIELD GUIDE")))
	var body: VBoxContainer = m.body
	var lead: String = str(tut.get("lead", ""))
	if lead != "":
		body.add_child(KQUi.label(lead, 14, Color("#cfd6e2"), true))
	var steps: Array = tut.get("steps", [])
	for i in range(steps.size()):
		var step: Dictionary = steps[i] if typeof(steps[i]) == TYPE_DICTIONARY else {"title": "Step %d" % (i + 1), "desc": str(steps[i])}
		var row_p := PanelContainer.new()
		var rsb := KQUi.style_flat(Color(0.026, 0.040, 0.070, 0.86), 13, 14.0, 11.0, Color(1, 0.78, 0.48, 0.20), 1)
		rsb.border_width_left = 3
		rsb.border_color = Color(1, 0.72, 0.38, 0.55)
		row_p.add_theme_stylebox_override("panel", rsb)
		row_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rh := KQUi.hbox(12)
		row_p.add_child(rh)
		var num := KQUi.badge_dot(str(int(step.get("n", i + 1))), KQUi.C_ORANGE, 34, 14)
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rh.add_child(num)
		var rv := KQUi.vbox(3)
		rh.add_child(rv)
		rv.add_child(KQUi.label(str(step.get("t", step.get("title", ""))), 15.5, Color("#ffe4c4"), true, true, true))
		rv.add_child(KQUi.label(str(step.get("d", step.get("desc", ""))), 13, KQUi.C_MUTED, true))
		body.add_child(row_p)
	var tip_text: String = str(tut.get("tip", ""))
	if tip_text != "":
		var tip_p := PanelContainer.new()
		var tsb := KQUi.style_flat(Color(1, 0.75, 0.3, 0.08), 12, 14.0, 10.0, Color(1, 0.75, 0.35, 0.30), 1)
		tip_p.add_theme_stylebox_override("panel", tsb)
		tip_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tip_p.add_child(KQUi.label("◆ " + tip_text, 13, Color("#ffd9a0"), true))
		body.add_child(tip_p)
	var foot_text: String = str(tut.get("foot", ""))
	if foot_text != "":
		body.add_child(KQUi.label(foot_text, 12, KQUi.C_DIM, true))
	var footer: HBoxContainer = m.footer
	var cta := KQUi.button(str(tut.get("cta_primary", "Enter the Five Gates Plaza →")), true)
	cta.custom_minimum_size = Vector2(190, 44)
	cta.pressed.connect(func():
		save["tutorial_seen"] = true
		write_save()
		_modal_close()
		if current_screen == "launch" or current_screen != "adventure":
			show_screen("adventure")
		else:
			_crpg_refresh_all()
	)
	footer.add_child(cta)
	var cta_real := KQUi.button(str(tut.get("cta_real", "Browse Real Threads first")), false)
	cta_real.pressed.connect(func():
		save["tutorial_seen"] = true
		write_save()
		_modal_close()
		show_screen("real")
	)
	footer.add_child(cta_real)
	footer.add_child(KQUi.spacer(true))
	var close_b := KQUi.link_button(str(tut.get("cta_close", "Got it, I'll explore")), 13, KQUi.C_MUTED)
	close_b.pressed.connect(func():
		save["tutorial_seen"] = true
		write_save()
		_modal_close()
		if current_screen == "launch":
			show_screen("adventure")
		elif current_screen == "adventure":
			_crpg_refresh_all()
	)
	footer.add_child(close_b)

# ============================================================ persona modal
func show_persona_modal() -> void:
	var m: Dictionary = _modal_begin("Virtual persona", 760.0, 600.0, "PERSONA")
	var body: VBoxContainer = m.body
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))
	var top := KQUi.hbox(14)
	body.add_child(top)
	top.add_child(_avatar_tex(str(save.get("avatar", "user_op")), 96))
	var tv := KQUi.vbox(4)
	top.add_child(tv)
	tv.add_child(KQUi.label(str(save.user), 22, KQUi.C_TEXT, false, true))
	tv.add_child(KQUi.label("Lv.%d · %s   |   Karma %d   |   %d-day streak" % [int(lv.idx), str(lv.title), int(save.karma), int(save.streak)], 13, KQUi.C_MUTED, false))
	tv.add_child(KQUi.label("Mastered %d/5 stages · %d word cards · %d/12 badges" % [_mastered_count(), save.word_cards.size(), save.get("badges", []).size()], 13, KQUi.C_MUTED, false))
	tv.add_child(KQUi.progress(_level_frac() * 100.0, 100.0, KQUi.C_ORANGE, 6.0))

	body.add_child(KQUi.label("Pick your cartoon avatar (all cat-scholar portraits)", 14, KQUi.C_TEXT, false, true))
	var avatar_keys: Array = []
	var avatars: Dictionary = DataStore.game.get("assets", {}).get("avatars", {})
	for k in avatars.keys():
		avatar_keys.append(str(k))
	if avatar_keys.is_empty():
		avatar_keys = ["user_op", "npc_historian", "npc_mod", "npc_everyday", "npc_teacher", "npc_memeuser"]
	var grid := KQUi.hflow(10, 10)
	body.add_child(grid)
	var av_buttons: Array = []
	for k in avatar_keys:
		var ab := Button.new()
		ab.focus_mode = Control.FOCUS_NONE
		ab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ab.custom_minimum_size = Vector2(82, 82)
		ab.icon = load(DataStore.avatar_path(k))
		ab.expand_icon = true
		ab.add_theme_constant_override("icon_max_width", 62)
		ab.tooltip_text = k
		var selected: bool = k == str(save.get("avatar", "user_op"))
		ab.add_theme_stylebox_override("normal", KQUi.style_flat(Color(1, 1, 1, 0.05), 14, 6.0, 6.0, Color(1, 0.55, 0.28, 0.75) if selected else KQUi.C_BORDER, 2 if selected else 1))
		ab.add_theme_stylebox_override("hover", KQUi.style_flat(Color(1, 1, 1, 0.10), 14, 6.0, 6.0, Color(1, 0.55, 0.28, 0.6), 2))
		ab.add_theme_stylebox_override("pressed", KQUi.style_flat(Color(1, 1, 1, 0.14), 14, 6.0, 6.0, Color(1, 0.55, 0.28, 0.9), 2))
		ab.pressed.connect(func():
			save["avatar"] = k
			write_save()
			refresh_header()
			show_persona_modal()
			if current_screen == "launch":
				show_screen("launch")
			elif current_screen == "home":
				_modal_close()
				show_screen("home")
		)
		grid.add_child(ab)
		av_buttons.append(ab)

	body.add_child(KQUi.label("Username", 14, KQUi.C_TEXT, false, true))
	var name_row := KQUi.hbox(9)
	body.add_child(name_row)
	var le := KQUi.line_edit("Enter your Reddit username, e.g. u/quill_novice", 320.0)
	le.text = str(save.get("user", "u/quill_novice"))
	le.max_length = 28
	name_row.add_child(le)
	var save_name := KQUi.button("Save name", false, true)
	save_name.pressed.connect(func():
		var v: String = le.text.strip_edges()
		if v.length() < 2:
			show_toast("A username needs at least 2 characters.")
			return
		if not v.begins_with("u/"):
			v = "u/" + v
		save["user"] = v
		write_save()
		refresh_header()
		show_toast("Username saved: " + v)
	)
	name_row.add_child(save_name)
	body.add_child(KQUi.line_sep())
	body.add_child(KQUi.label("Save location (portable mode: next to the exe / project .cache):\n%s" % save_path, 12, KQUi.C_DIM, true))

	var footer: HBoxContainer = m.footer
	var done := KQUi.button("Done", true)
	done.pressed.connect(func():
		_modal_close()
		if current_screen != "launch":
			show_screen(current_screen)
	)
	footer.add_child(done)
	footer.add_child(KQUi.spacer(true))
	var reset_b := KQUi.button("Reset save…", false, true, true)
	reset_b.add_theme_color_override("font_color", Color("#ff9a9a"))
	reset_b.pressed.connect(_confirm_reset_modal)
	footer.add_child(reset_b)

func _confirm_reset_modal() -> void:
	var m: Dictionary = _modal_begin("Reset save?", 520.0, 300.0, "RESET")
	var body: VBoxContainer = m.body
	body.add_child(KQUi.label("This clears Karma, stage scores, word cards, badges and drafts. It cannot be undone.", 14, KQUi.C_TEXT, true))
	body.add_child(KQUi.label("If your save lives next to the exe / in the project folder, the original save file is overwritten too.", 12, KQUi.C_MUTED, true))
	var footer: HBoxContainer = m.footer
	var yes := KQUi.button("Confirm reset", true)
	yes.pressed.connect(func():
		save = _default_save()
		write_save()
		refresh_header()
		_modal_close()
		show_screen("home")
		show_toast("Save reset.")
	)
	footer.add_child(yes)
	var no := KQUi.button("Cancel", false)
	no.pressed.connect(_modal_close)
	footer.add_child(no)

# ============================================================ CLI test hooks
func _apply_cli_flags() -> void:
	var target: String = ""
	var extra: String = ""
	var post_id: String = ""
	var real_demo: bool = false
	var npc_id: String = ""
	var walk_arg: String = ""
	var pickup_arg: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="):
			target = a.substr(9)
		elif a.begins_with("--tab="):
			extra = a.substr(6)
		elif a.begins_with("--post="):
			post_id = a.substr(7)
		elif a.begins_with("--realpost="):
			real_demo = a.substr(11) == "1"
		elif a.begins_with("--q="):
			real_query = a.substr(4)
		elif a.begins_with("--source="):
			real_source_idx = int(a.substr(9))
		elif a.begins_with("--topic="):
			real_topic_idx = int(a.substr(8))
		elif a.begins_with("--npc="):
			npc_id = a.substr(6)
		elif a.begins_with("--walk="):
			walk_arg = a.substr(7)
		elif a.begins_with("--pickup="):
			pickup_arg = a.substr(9)
	if target == "":
		return
	await get_tree().process_frame
	match target:
		"adventure":
			show_screen("adventure")
			if npc_id != "":
				await get_tree().process_frame
				if crpg_world != null:
					crpg_world.warp_to_npc(npc_id, 1.25)
				_crpg_open_dialogue(npc_id, true)
			elif walk_arg != "":
				var wp: PackedStringArray = walk_arg.split(",")
				if wp.size() == 2 and crpg_world != null:
					await get_tree().process_frame
					crpg_world.walk_to(Vector2(float(wp[0]), float(wp[1])))
			elif pickup_arg != "":
				await get_tree().process_frame
				_on_crpg_pickup(pickup_arg)
		"settings":
			show_screen("home")
			await get_tree().process_frame
			show_settings_modal()
		"home", "campaign", "archive", "real", "launch":
			if target == "archive" and extra != "":
				archive_tab = extra
			if target == "real":
				show_screen("real")
				if real_demo and not DataStore.real_items.is_empty():
					var demo_item: Dictionary = DataStore.real_items[0]
					if real_source_idx == 1:
						for it in DataStore.real_items:
							if str(it.get("source", "")) == "Reddit":
								demo_item = it
								break
					elif real_source_idx == 2:
						for it in DataStore.real_items:
							if str(it.get("source", "")) == "Bluesky" and str(it.get("body", "")) != "":
								demo_item = it
								break
					show_real_modal(demo_item)
			else:
				show_screen(target)
				if target == "archive" and post_id != "":
					await get_tree().process_frame
					show_post_modal(post_id)
		"studio":
			active_stage_idx = 0
			studio_thread_idx = 0
			show_screen("studio", {"stage": 0})
			if extra == "demo":
				_demo_fill_text()
		"tutorial":
			show_tutorial()
		"persona":
			show_persona_modal()
		"result":
			active_stage_idx = 0
			studio_thread_idx = 0
			show_screen("studio", {"stage": 0})
			_demo_fill_text()
			await get_tree().process_frame
			_submit_studio()
		"rules":
			show_stage_modal(0)

func _demo_fill_text() -> void:
	var demo: String = "Medieval towns were not simply filthy rivers of sewage. Their sanitation was uneven, but it was organised. In Norwich, court rolls and civic records show that local authorities fined residents for dumping waste into streets and gutters, and appointed men to inspect them.\n\nWaste was largely driven by the need to keep streets passable and water clean. Cesspits and latrines were common in wealthier households, while poorer families used public latrines or open gutters. In the aftermath of the Black Death, towns like London passed stricter ordinances against throwing refuse into rivers because public health fears were rising.\n\nSo the popular image is exaggerated: medieval towns had real sanitation problems, but they also produced rules, inspectors and repairs. The evidence suggests that waste management was a practical concern long before modern sewage systems."
	if editor_ref != null:
		editor_ref.text = demo
		_on_editor_changed()
	elif studio_text == "":
		studio_text = demo
		if current_screen == "studio":
			_build_studio({"stage": active_stage_idx})
			if editor_ref != null:
				editor_ref.text = demo
				_on_editor_changed()

# ============================================================ CRPG adventure (Five Gates Plaza)
func _connect_crpg_world() -> void:
	if crpg_world == null:
		return
	crpg_world.npc_interact_requested.connect(_on_crpg_npc_interact)
	crpg_world.pickup_reached.connect(_on_crpg_pickup)
	crpg_world.hotspot_reached.connect(_on_crpg_hotspot_reached)
	crpg_world.ground_clicked.connect(_on_crpg_ground_clicked)
	crpg_world.hover_changed.connect(_on_crpg_hover_changed)
	crpg_world.hover_cleared.connect(_on_crpg_hover_cleared)

func _crpg_dict() -> Dictionary:
	if not save.has("crpg") or typeof(save["crpg"]) != TYPE_DICTIONARY:
		save["crpg"] = {"met": [], "claimed": {}, "pages": {}}
	var c: Dictionary = save["crpg"]
	if typeof(c.get("met")) != TYPE_ARRAY:
		c["met"] = []
	if typeof(c.get("claimed")) != TYPE_DICTIONARY:
		c["claimed"] = {}
	if typeof(c.get("pages")) != TYPE_DICTIONARY:
		c["pages"] = {}
	return c

func _crpg_stage_idx_for_npc(npc_id: String) -> int:
	var npc: Dictionary = DataStore.crpg_npc(npc_id)
	var sid: String = str(npc.get("stage", ""))
	var camp: Array = DataStore.campaign()
	for i in range(camp.size()):
		if str(camp[i].get("id", "")) == sid:
			return i
	return -1

func _crpg_npc_for_stage(idx: int) -> Dictionary:
	var camp: Array = DataStore.campaign()
	if idx < 0 or idx >= camp.size():
		return {}
	return DataStore.crpg_npc_by_stage(str(camp[idx].get("id", "")))

func _crpg_stage_state(idx: int) -> String:
	var camp: Array = DataStore.campaign()
	if idx < 0 or idx >= camp.size():
		return "locked"
	var rec: Dictionary = _stage_rec(idx)
	var mastered: bool = bool(rec.get("mastered", false))
	var claimed: bool = bool(_crpg_dict()["claimed"].get(str(idx), false))
	if mastered:
		return "claimed" if claimed else "ready"
	if not _stage_unlocked(camp[idx]):
		return "locked"
	if int(rec.get("attempts", 0)) > 0:
		return "active"
	return "available"

func _crpg_any_unclaimed_stage() -> int:
	for i in range(DataStore.campaign().size()):
		if _crpg_stage_state(i) == "ready":
			return i
	return -1

func _go_adventure_smart() -> void:
	var prev: String = current_screen
	show_screen("adventure")
	if prev == "adventure" and crpg_world != null:
		pass
	var idx: int = _crpg_any_unclaimed_stage()
	if idx >= 0 and current_screen == "adventure":
		_crpg_go_to_claim(idx)

func _crpg_go_to_claim(idx: int) -> void:
	var npc: Dictionary = _crpg_npc_for_stage(idx)
	if npc.is_empty() or crpg_world == null:
		return
	var nid: String = str(npc.get("id", ""))
	crpg_world.warp_to_npc(nid, 1.25)
	_crpg_open_dialogue(nid)

func _crpg_go_camp_for_stage(idx: int) -> void:
	show_screen("adventure")
	_crpg_go_to_claim(idx)

func _crpg_shadow(l: Label, alpha: float = 0.85) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, alpha))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 2)
	return l

func _crpg_bar_btn(text: String, primary: bool, cb: Callable) -> Button:
	var b: Button = KQUi.button(text, primary, true, false)
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size = Vector2(86, 40)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): _play_sfx("click"))
	b.pressed.connect(cb)
	return b

func _build_adventure() -> void:
	KQUi.clear_children(screen_host)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_host.add_child(root)
	crpg_hud_root = root

	# Bottom cinematic shade so the HUD & dialogue read well over the 3D plaza
	var bot_shade := _gradient_rect(Color(0.01, 0.015, 0.03, 0.0), Color(0.01, 0.015, 0.03, 0.20), Color(0.01, 0.015, 0.03, 0.68), false)
	bot_shade.anchor_left = 0.0
	bot_shade.anchor_right = 1.0
	bot_shade.anchor_top = 1.0
	bot_shade.anchor_bottom = 1.0
	bot_shade.offset_top = -176.0
	bot_shade.offset_bottom = 0.0
	root.add_child(bot_shade)

	# ---------------- top-left: character plate
	var plate := KQFiligree.new()
	plate.accent = Color("#f0c27a")
	plate.offset_left = 20.0
	plate.offset_top = 76.0
	plate.offset_right = 376.0
	plate.offset_bottom = 188.0
	var psb := KQUi.style_flat(Color(0.022, 0.034, 0.060, 0.90), 16, 14.0, 10.0, Color(1, 0.82, 0.52, 0.30), 1)
	KQUi.shadow(psb, Color(0, 0, 0, 0.42), 14, Vector2(0, 5))
	plate.add_theme_stylebox_override("panel", psb)
	root.add_child(plate)
	var ph := KQUi.hbox(12)
	plate.add_child(ph)
	var av_p := PanelContainer.new()
	av_p.add_theme_stylebox_override("panel", KQUi.style_flat(Color(1, 0.55, 0.25, 0.18), 22, 3.0, 3.0, Color(1, 0.78, 0.48, 0.78), 2))
	av_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crpg_plate_avatar_tex = _avatar_tex(str(save.get("avatar", "user_op")), 72)
	av_p.add_child(crpg_plate_avatar_tex)
	ph.add_child(av_p)
	var pv := KQUi.vbox(3)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(pv)
	var ptop := KQUi.hbox(6)
	ptop.add_child(KQUi.label("◆", 9, Color("#ffc57d"), false))
	crpg_plate_name_lbl = KQUi.label(str(save.get("user", "u/quill_novice")), 16, Color("#ffe6cb"), false, true, true)
	crpg_plate_name_lbl.clip_text = true
	crpg_plate_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ptop.add_child(crpg_plate_name_lbl)
	crpg_plate_lv = KQUi.label("Lv.0", 14, Color("#ffc57d"), false, true, true)
	ptop.add_child(crpg_plate_lv)
	pv.add_child(ptop)
	var pstats := KQUi.hbox(8)
	crpg_plate_karma = KQUi.label("Karma 0", 12, Color("#ffcf87"), false, true)
	crpg_plate_coins = KQUi.label("Coins 0", 12, Color("#ffe08a"), false, true)
	crpg_plate_xp = KQUi.label("Inspiration 0", 12, Color("#8ec8ff"), false, true)
	pstats.add_child(crpg_plate_karma)
	pstats.add_child(crpg_plate_coins)
	pstats.add_child(crpg_plate_xp)
	pstats.add_child(KQUi.spacer(true))
	var plate_hint := KQUi.label("Character ▸", 10.5, Color("#ffc57d"), false, true)
	plate_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pstats.add_child(plate_hint)
	pv.add_child(pstats)
	crpg_plate_bar = KQUi.progress(0.0, 100.0, Color("#ffb25c"), 5.0)
	pv.add_child(crpg_plate_bar)
	plate.tooltip_text = "Click to open the Character Sheet: attributes / skills / XP / reputation"
	_mouse_ignore_descendants(plate)
	_panel_click(plate, show_character_panel)

	# ---------------- top-right: quest tracker
	var tr := KQFiligree.new()
	tr.accent = Color("#f0c27a")
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -384.0
	tr.offset_right = -20.0
	tr.offset_top = 76.0
	tr.offset_bottom = 388.0
	var tsb := KQUi.style_flat(Color(0.022, 0.034, 0.060, 0.90), 16, 14.0, 11.0, Color(1, 0.82, 0.52, 0.28), 1)
	KQUi.shadow(tsb, Color(0, 0, 0, 0.42), 14, Vector2(0, 5))
	tr.add_theme_stylebox_override("panel", tsb)
	root.add_child(tr)
	var tv := KQUi.vbox(5)
	tr.add_child(tv)
	var th := KQUi.hbox(6)
	th.add_child(KQUi.label("◆", 9, Color("#ffd15a"), false))
	th.add_child(KQUi.label("Casebook", 16.5, Color("#ffe2c2"), false, true, true))
	th.add_child(KQUi.spacer(true))
	crpg_pages_lbl = KQUi.label("Clues 0/15 · Pages 0/5", 10.5, Color("#ffd98f"), false, true)
	crpg_pages_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(crpg_pages_lbl)
	var cb_open: Button = Button.new()
	cb_open.name = "CasebookOpenBtn"
	cb_open.text = "Expand ▸"
	cb_open.focus_mode = Control.FOCUS_NONE
	cb_open.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cb_open.custom_minimum_size = Vector2(60, 24)
	cb_open.add_theme_font_size_override("font_size", 10.5)
	cb_open.add_theme_color_override("font_color", Color("#ffe4bd"))
	cb_open.add_theme_color_override("font_hover_color", Color("#fff8ea"))
	cb_open.add_theme_stylebox_override("normal", KQUi.style_flat(Color(0.32, 0.21, 0.08, 0.62), 6, 7.0, 2.0, Color(1, 0.82, 0.52, 0.38), 1))
	cb_open.add_theme_stylebox_override("hover", KQUi.style_flat(Color(0.42, 0.28, 0.10, 0.80), 6, 7.0, 2.0, Color(1, 0.86, 0.58, 0.72), 1))
	cb_open.add_theme_stylebox_override("pressed", KQUi.style_flat(Color(0.24, 0.16, 0.06, 0.85), 6, 7.0, 2.0, Color(1, 0.82, 0.52, 0.60), 1))
	cb_open.tooltip_text = "Open the Casebook: 5 gates × 4 questions (read / clues / best / status), gate reputations and level rewards"
	cb_open.pressed.connect(show_casebook_panel)
	th.add_child(cb_open)
	crpg_casebook_open_btn = cb_open
	tv.add_child(th)
	var tsub := KQUi.label("Click an entry to find the warden · expand for the 20-question progress and reputation", 10.2, KQUi.C_MUTED, false, true)
	tsub.clip_text = true
	tsub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(tsub)
	crpg_tracker_box = KQUi.vbox(5)
	tv.add_child(crpg_tracker_box)

	# ---------------- right: minimap
	crpg_minimap = KQCrpgMinimap.new()
	crpg_minimap.anchor_left = 1.0
	crpg_minimap.anchor_right = 1.0
	crpg_minimap.offset_left = -198.0
	crpg_minimap.offset_right = -20.0
	crpg_minimap.offset_top = 398.0
	crpg_minimap.offset_bottom = 576.0
	root.add_child(crpg_minimap)
	if crpg_world != null:
		crpg_minimap.walk_radius = maxf(crpg_world.walk_radius, 1.0)
	crpg_minimap.map_clicked.connect(_on_crpg_minimap_click)
	crpg_minimap.npc_clicked.connect(_on_crpg_minimap_npc)
	var mm_cap := _crpg_shadow(KQUi.label("Left-click the minimap: ground to walk · diamond to find a warden", 10.5, Color(0.88, 0.82, 0.70, 0.86), false))
	mm_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mm_cap.anchor_left = 1.0
	mm_cap.anchor_right = 1.0
	mm_cap.offset_left = -320.0
	mm_cap.offset_right = -22.0
	mm_cap.offset_top = 580.0
	mm_cap.offset_bottom = 598.0
	root.add_child(mm_cap)

	# ---------------- top-center: area title + hint
	var ah := KQUi.vbox(1)
	ah.anchor_left = 0.5
	ah.anchor_right = 0.5
	ah.offset_left = -190.0
	ah.offset_right = 190.0
	ah.offset_top = 73.0
	ah.offset_bottom = 124.0
	ah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ah)
	var area_t := _crpg_shadow(KQUi.label(str(DataStore.crpg_hud().get("area", "FIVE GATES PLAZA · CROSSROADS OF FIVE GATES")), 12.5, Color("#ffe0b6"), false, true, true), 0.95)
	area_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ah.add_child(area_t)
	var rule2 := KQUi.ornament_rule(true, 1.5)
	rule2.custom_minimum_size.x = 210.0
	rule2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ah.add_child(rule2)
	var hint_l := _crpg_shadow(KQUi.label(str(DataStore.crpg_hud().get("hint", "Left-click the ground to walk · left-click a scholar cat to talk · click a glowing page to pick it up")), 11, Color("#e4e9f3"), true), 0.95)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ah.add_child(hint_l)

	# ---------------- bottom: action bar
	var bar := KQFiligree.new()
	bar.accent = Color("#f0c27a")
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -340.0
	bar.offset_right = 340.0
	bar.offset_top = -88.0
	bar.offset_bottom = -14.0
	var bsb := KQUi.style_flat(Color(0.022, 0.034, 0.060, 0.92), 18, 12.0, 10.0, Color(1, 0.82, 0.52, 0.30), 1)
	KQUi.shadow(bsb, Color(0, 0, 0, 0.46), 16, Vector2(0, 5))
	bar.add_theme_stylebox_override("panel", bsb)
	root.add_child(bar)
	var bh := KQUi.hbox(6)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(bh)
	crpg_btn_studio = _crpg_bar_btn("Writing Studio", true, _crpg_enter_studio_from_hud)
	crpg_btn_studio.tooltip_text = "Open the Writing Studio and start the current commission"
	bh.add_child(crpg_btn_studio)
	crpg_btn_archive = _crpg_bar_btn("Archive", false, func(): show_screen("archive"))
	bh.add_child(crpg_btn_archive)
	crpg_btn_shop = _crpg_bar_btn("Shop", false, show_stationery_shop)
	crpg_btn_shop.tooltip_text = "Five Gates Bookstall: buy and equip 4 stationery slots (nib / ink / paper / lamp) with coins"
	bh.add_child(crpg_btn_shop)
	crpg_btn_real = _crpg_bar_btn("Real Threads", false, func(): show_screen("real"))
	bh.add_child(crpg_btn_real)
	bh.add_child(_crpg_bar_btn("Persona", false, show_persona_modal))
	bh.add_child(_crpg_bar_btn("Guide", false, func(): show_tutorial()))
	bh.add_child(_crpg_bar_btn("Quality", false, show_settings_modal))

	# ---------------- dialogue panel (hidden until a scholar cat is clicked)
	crpg_dialog = KQFiligree.new()
	crpg_dialog.accent = Color("#f0c27a")
	crpg_dialog.anchor_left = 0.0
	crpg_dialog.anchor_right = 1.0
	crpg_dialog.anchor_top = 1.0
	crpg_dialog.anchor_bottom = 1.0
	crpg_dialog.offset_left = 64.0
	crpg_dialog.offset_right = -64.0
	crpg_dialog.offset_top = -548.0
	crpg_dialog.offset_bottom = -100.0
	var dsb := KQUi.style_flat(Color(0.018, 0.026, 0.044, 0.955), 18, 18.0, 14.0, Color(1, 0.82, 0.52, 0.38), 1)
	KQUi.shadow(dsb, Color(0, 0, 0, 0.55), 22, Vector2(0, 8))
	crpg_dialog.add_theme_stylebox_override("panel", dsb)
	crpg_dialog.visible = false
	root.add_child(crpg_dialog)
	# KQFiligree._ready() forces IGNORE for decorative frames; the dialogue panel must swallow world clicks.
	crpg_dialog.mouse_filter = Control.MOUSE_FILTER_STOP

	# ---------------- hover tooltip v4 (old-paper card: accent / title / state · detail · action) — R20
	crpg_tooltip = KQUiV4.paper_panel("paper", 16.0, 10.0)
	crpg_tooltip.name = "CrpgTooltipV4"
	crpg_tooltip.set_meta("v4_skip_subtree", true)
	crpg_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crpg_tooltip.visible = false
	crpg_tooltip.custom_minimum_size = Vector2(316.0, 0.0)
	root.add_child(crpg_tooltip)
	var tip_v := KQUi.vbox(2)
	tip_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crpg_tooltip.add_child(tip_v)
	var tip_h := KQUi.hbox(7)
	tip_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_v.add_child(tip_h)
	crpg_tooltip_accent = ColorRect.new()
	crpg_tooltip_accent.custom_minimum_size = Vector2(4.0, 18.0)
	crpg_tooltip_accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crpg_tooltip_accent.color = KQUiV4.C_OCHRE_DARK
	crpg_tooltip_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_h.add_child(crpg_tooltip_accent)
	crpg_tooltip_icon = KQUi.label("◆", 12.5, KQUiV4.C_OCHRE_DARK, false, true)
	crpg_tooltip_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_h.add_child(crpg_tooltip_icon)
	crpg_tooltip_title = KQUi.label("", 14.0, KQUiV4.C_INK, false, true)
	crpg_tooltip_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crpg_tooltip_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tip_h.add_child(crpg_tooltip_title)
	crpg_tooltip_state = KQUi.label("", 10.5, KQUiV4.C_OCHRE_DARK, false, true)
	crpg_tooltip_state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crpg_tooltip_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip_h.add_child(crpg_tooltip_state)
	crpg_tooltip_sub = KQUi.label("", 11.5, KQUiV4.C_INK_SOFT, false, false)
	crpg_tooltip_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_v.add_child(crpg_tooltip_sub)
	var tip_div := ColorRect.new()
	tip_div.custom_minimum_size = Vector2(0.0, 1.0)
	tip_div.color = Color(0.10, 0.09, 0.08, 0.22)
	tip_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_v.add_child(tip_div)
	crpg_tooltip_lbl = KQUi.label("", 12.0, KQUiV4.C_INK, false, true)
	crpg_tooltip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_v.add_child(crpg_tooltip_lbl)

	# ---------------- reward banner (top center, transient)
	crpg_reward_banner = KQFiligree.new()
	crpg_reward_banner.accent = Color("#ffd15a")
	crpg_reward_banner.anchor_left = 0.5
	crpg_reward_banner.anchor_right = 0.5
	crpg_reward_banner.offset_left = -215.0
	crpg_reward_banner.offset_right = 215.0
	crpg_reward_banner.offset_top = 128.0
	crpg_reward_banner.offset_bottom = 230.0
	var rsb := KQUi.style_flat(Color(0.035, 0.028, 0.018, 0.95), 16, 14.0, 9.0, Color(1, 0.82, 0.42, 0.55), 1)
	KQUi.shadow(rsb, Color(1, 0.55, 0.2, 0.22), 16, Vector2(0, 5))
	crpg_reward_banner.add_theme_stylebox_override("panel", rsb)
	crpg_reward_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crpg_reward_banner.visible = false
	root.add_child(crpg_reward_banner)
	crpg_reward_box = KQUi.vbox(4)
	crpg_reward_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crpg_reward_banner.add_child(crpg_reward_box)

	# ---------------- enter the 3D world + sync state
	if crpg_world != null:
		var cam = null
		if scene3d != null and scene3d.has_method("get_camera"):
			cam = scene3d.get_camera()
		crpg_world.enter(scene3d, cam)
	_crpg_sync_world_state()
	_crpg_refresh_plate()
	_crpg_refresh_tracker()
	_crpg_refresh_minimap()

func _crpg_sync_world_state() -> void:
	if crpg_world == null:
		return
	var states: Dictionary = {}
	for i in range(DataStore.campaign().size()):
		var npc: Dictionary = _crpg_npc_for_stage(i)
		if npc.is_empty():
			continue
		states[str(npc.get("id", ""))] = _crpg_stage_state(i)
	crpg_world.set_npc_states(states)
	crpg_world.set_pickups_taken(_crpg_dict()["pages"])
	var hstates: Dictionary = {}
	for cl in DataStore.rpg_clues():
		hstates[str(cl.get("id", ""))] = _crpg_hotspot_state_for(cl)
	crpg_world.set_hotspot_states(hstates)
	# R15 thought "Night Lamp": hotspot hover/click radius + visible ring scale
	if crpg_world.has_method("set_hotspot_radius_pct"):
		var rpct: int = RpgSystem.hotspot_radius_pct(save, _rpg_rules_dict(), DataStore.rpg_content)
		crpg_world.set_hotspot_radius_pct(rpct)

func _crpg_refresh_all() -> void:
	if current_screen != "adventure":
		return
	_crpg_sync_world_state()
	_crpg_refresh_plate()
	_crpg_refresh_tracker()
	_crpg_refresh_minimap()
	if crpg_dialog_open:
		_crpg_render_dialogue()

func _crpg_refresh_plate() -> void:
	if crpg_plate_karma == null:
		return
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))
	if crpg_plate_name_lbl != null:
		crpg_plate_name_lbl.text = str(save.get("user", "u/quill_novice"))
	if crpg_plate_lv != null:
		crpg_plate_lv.text = "Lv.%d · %s" % [int(lv.get("idx", 0)), str(lv.get("title", "Novice"))]
	crpg_plate_karma.text = "Karma %d" % int(save.get("karma", 0))
	crpg_plate_coins.text = "Coins %d" % int(save.get("coins", 0))
	crpg_plate_xp.text = "Inspiration %d" % int(save.get("xp", 0))
	if crpg_plate_bar != null:
		crpg_plate_bar.value = _level_frac() * 100.0
	if crpg_plate_avatar_tex != null:
		var p: String = DataStore.avatar_path(str(save.get("avatar", "user_op")))
		if ResourceLoader.exists(p):
			crpg_plate_avatar_tex.texture = load(p)

func _crpg_refresh_tracker() -> void:
	if crpg_tracker_box == null:
		return
	KQUi.clear_children(crpg_tracker_box)
	var pages: Dictionary = _crpg_dict()["pages"]
	var ds_node = get_node_or_null("/root/DataStore")
	var total_found: int = 0
	var total_clues: int = 15
	if ds_node != null:
		var all_cl: Array = ds_node.rpg_clues()
		total_clues = all_cl.size()
		for cl in all_cl:
			if RpgSystem.has_clue(save, str(cl.get("id", ""))):
				total_found += 1
	if crpg_pages_lbl != null:
		var got: int = 0
		for k in pages.keys():
			if bool(pages[k]):
				got += 1
		crpg_pages_lbl.text = "Clues %d/%d · Pages %d/5" % [total_found, total_clues, got]
	var rw: Dictionary = DataStore.crpg_rewards()
	for i in range(DataStore.campaign().size()):
		var st: Dictionary = DataStore.campaign()[i]
		var npc: Dictionary = _crpg_npc_for_stage(i)
		var state: String = _crpg_stage_state(i)
		var rec: Dictionary = _stage_rec(i)
		var ncol: Color = Color(str(npc.get("color", "#ff8a3d")))
		var accent: Color = ncol if state != "locked" else Color("#7d8798")
		var row := PanelContainer.new()
		var rsb := KQUi.style_flat(Color(0.03, 0.045, 0.075, 0.86), 10, 9.0, 4.0, Color(accent.r, accent.g, accent.b, 0.34), 1)
		rsb.border_width_left = 3
		rsb.border_color = Color(accent.r, accent.g, accent.b, 0.72)
		row.add_theme_stylebox_override("panel", rsb)
		row.custom_minimum_size.y = 42
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rh := KQUi.hbox(8)
		rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(rh)
		var badge: PanelContainer = KQUi.badge_dot(str(i + 1), accent, 24.0, 11)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(badge)
		var rv := KQUi.vbox(0)
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(rv)
		var tcol: Color = KQUi.C_TEXT if state != "locked" else Color(0.62, 0.66, 0.74)
		var rname := KQUi.label(str(st.get("short", st.get("name", ""))), 12.5, tcol, false, true, true)
		rname.clip_text = true
		rv.add_child(rname)
		var sub: String = ""
		match state:
			"locked":
				sub = "Locked · needs %d Karma" % int(st.get("unlockAt", 0))
			"available":
				sub = "Commission open · go to %s" % str(npc.get("name", "the warden"))
			"active":
				sub = "In progress · best %d" % int(rec.get("best", 0))
			"ready":
				sub = "Reward ready · +%d Karma" % int(rw.get("quest_karma", 15))
			"claimed":
				sub = "Completed · reward claimed"
		var sl := KQUi.label(sub, 10.5, (Color("#ffd98f") if state == "ready" else KQUi.C_MUTED), false)
		sl.clip_text = true
		rv.add_child(sl)
		var clue_found: int = 0
		var clue_total: int = 3
		var clue_complete: bool = false
		if ds_node != null:
			var csum: Dictionary = RpgSystem.stage_clue_summary(save, str(st.get("id", "")), ds_node.rpg_content)
			clue_found = int(csum.get("found", 0))
			clue_total = int(csum.get("total", 3))
			clue_complete = bool(csum.get("complete", false))
		var ccol: Color = Color("#ffd98f") if clue_complete else (Color("#9fdcb8") if clue_found > 0 else Color("#8d897b"))
		if state == "locked":
			ccol = Color("#737b88")
		var clbl := KQUi.label("Clues %d/%d" % [clue_found, clue_total], 10.0, ccol, false, true)
		clbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(clbl)
		var glyph: String = "→"
		var gcol: Color = accent
		match state:
			"locked":
				glyph = "Locked"
				gcol = Color("#7d8798")
			"available":
				glyph = "!"
			"active":
				glyph = "→"
				gcol = Color("#8ec8ff")
			"ready":
				glyph = "!"
				gcol = Color("#ffd15a")
			"claimed":
				glyph = "✓"
				gcol = Color("#7fe3b0")
		var gl := KQUi.label(glyph, 15, gcol, false, true)
		gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(gl)
		KQUi.hover_lift(row, Color(accent.r, accent.g, accent.b, 0.34), Color(accent.r, accent.g, accent.b, 0.95), rsb, 1.03)
		_panel_click(row, func(): _crpg_track_click(i))
		crpg_tracker_box.add_child(row)
	_v4_reskin(crpg_tracker_box, "dark")

func _crpg_refresh_minimap() -> void:
	if crpg_minimap == null:
		return
	var npcs: Array = []
	for i in range(DataStore.campaign().size()):
		var npc: Dictionary = _crpg_npc_for_stage(i)
		if npc.is_empty():
			continue
		var p: Array = npc.get("pos", [0.0, 0.0])
		npcs.append({"pos": Vector2(float(p[0]), float(p[1])), "color": Color(str(npc.get("color", "#ff8a3d"))), "state": _crpg_stage_state(i)})
	crpg_minimap.npcs = npcs
	var portals: Array = []
	for i in range(mini(DataStore.campaign().size(), CRPG_PORTAL_POS.size())):
		var st: Dictionary = DataStore.campaign()[i]
		var pp: Array = CRPG_PORTAL_POS[i]
		portals.append({"pos": Vector2(float(pp[0]), float(pp[1])), "color": _sub_color(str(st.get("id", "")))})
	crpg_minimap.portals = portals
	var pks: Array = []
	var pages: Dictionary = _crpg_dict()["pages"]
	for pk in DataStore.crpg_world().get("pickups", []):
		var p2: Array = pk.get("pos", [0.0, 0.0])
		pks.append({"pos": Vector2(float(p2[0]), float(p2[1])), "taken": bool(pages.get(str(pk.get("id", "")), false))})
	crpg_minimap.pickups = pks
	crpg_minimap.queue_redraw()

func _crpg_show_reward(title: String, detail: String, items: Array) -> void:
	if crpg_reward_banner == null or crpg_reward_box == null:
		return
	KQUi.clear_children(crpg_reward_box)
	var th := KQUi.hbox(6)
	th.add_child(KQUi.label("◆", 9, Color("#ffd15a"), false))
	th.add_child(KQUi.label(title, 16, Color("#ffe4bd"), false, true, true))
	crpg_reward_box.add_child(th)
	if detail != "":
		var dl := KQUi.label(detail, 11.5, Color("#cfd4df"), true)
		dl.clip_text = true
		crpg_reward_box.add_child(dl)
	var flow := KQUi.hflow(5, 5)
	for it in items:
		flow.add_child(KQUi.pill(str(it[0]), Color(str(it[1])), Color(1, 1, 1, 0.07), 11))
	crpg_reward_box.add_child(flow)
	# R16: grow the transient banner when reputation / XP / level-up pills wrap to extra rows.
	var need_h: float = maxf(102.0, crpg_reward_box.get_combined_minimum_size().y + 30.0)
	crpg_reward_banner.offset_bottom = crpg_reward_banner.offset_top + need_h
	_v4_reskin(crpg_reward_banner, "dark")
	crpg_reward_banner.visible = true
	crpg_reward_banner.modulate.a = 0.0
	crpg_reward_time = 3.4
	var tw: Tween = crpg_reward_banner.create_tween()
	tw.tween_property(crpg_reward_banner, "modulate:a", 1.0, 0.18)

func _crpg_apply_rewards(karma: int, coins: int, xp: int, title: String, detail: String, refresh_ui: bool = true, apply_coin_bonus: bool = false, rpg_xp: int = 0, rpg_stage: String = "", rpg_source: String = "", rep_gain: int = 0, rep_stage: String = "") -> Array:
	var rules: Dictionary = _rpg_rules_dict()
	var content: Dictionary = DataStore.rpg_content
	var coin_bonus: int = 0
	var coin_note: String = ""
	if coins > 0:
		var cinfo: Dictionary = RpgSystem.coin_reward_breakdown(save, coins, rules, content, true)
		if apply_coin_bonus and int(cinfo.get("bonus", 0)) > 0:
			coin_bonus = int(cinfo.get("bonus", 0))
			coins = int(cinfo.get("total", coins))
			coin_note = str(cinfo.get("note", ""))
	save["karma"] = int(save.get("karma", 0)) + karma
	save["coins"] = int(save.get("coins", 0)) + coins
	save["xp"] = int(save.get("xp", 0)) + xp
	var rep_applied: int = 0
	if rep_gain != 0 and rep_stage != "":
		var rep_before: int = RpgSystem.get_reputation(save, rep_stage)
		var rep_after: int = RpgSystem.add_reputation(save, rep_stage, rep_gain, rules)
		rep_applied = rep_after - rep_before
	var new_badges: Array = _check_badges()
	var rpg_reports: Array = []
	if rpg_xp > 0:
		rpg_reports.append(_award_rpg_xp(rpg_xp, rpg_stage, rpg_source))
	for brep in _grant_badge_xp(new_badges):
		rpg_reports.append(brep)
	var grant: Dictionary = _grant_level_rewards(rpg_reports)
	var new_thoughts: Array = grant.get("thoughts_unlocked", [])
	var rpg_xp_total: int = 0
	for rv in rpg_reports:
		if typeof(rv) == TYPE_DICTIONARY:
			rpg_xp_total += int(rv.get("xp_gained", 0))
	write_save()
	refresh_header()
	var items: Array = []
	if karma > 0:
		items.append(["+%d Karma" % karma, "#ffc57d"])
	if coins > 0:
		if coin_bonus > 0 and coin_note != "":
			items.append(["+%d coins%s" % [coins, coin_note], "#ffe08a"])
		else:
			items.append(["+%d coins" % coins, "#ffe08a"])
	if xp > 0:
		items.append(["+%d inspiration" % xp, "#8ec8ff"])
	if rep_applied > 0:
		items.append(["+%d reputation · %s" % [rep_applied, _r16_stage_short(rep_stage)], "#ffcf87"])
	if rpg_xp_total > 0:
		items.append(["+%d XP" % rpg_xp_total, "#9fe8c8"])
	if bool(grant.get("ok", false)):
		items.append(["Level up: Lv.%d" % int(grant.get("new_level", 1)), "#ffd15a"])
		if str(grant.get("summary", "")) != "":
			items.append(["Lv.%d reward · %s" % [int(grant.get("new_level", 1)), str(grant.get("summary", ""))], "#ffcf87"])
	var rule_bxp: int = RpgSystem.badge_xp_value(_rpg_rules_dict())
	for nb in new_badges:
		items.append(["★ New badge · %s · +%d XP" % [str(nb.get("name", "")), rule_bxp], "#ffd15a"])
	for ntid in new_thoughts:
		var td: Dictionary = RpgSystem.thought_def(str(ntid), content)
		items.append(["✦ New thought · " + str(td.get("name", ntid)), "#ffcf87"])
	if bool(grant.get("ok", false)):
		show_toast("Level up! Lv.%d · %s" % [int(grant.get("new_level", 1)), str(grant.get("summary", ""))], 3.2)
	if current_screen == "adventure":
		_crpg_show_reward(title, detail, items)
		if refresh_ui:
			_crpg_refresh_all()
	return new_badges

func _r16_stage_short(stage_id: String) -> String:
	for st in DataStore.campaign():
		if str(st.get("id", "")) == stage_id:
			return str(st.get("short", st.get("name", stage_id)))
	return stage_id

func _crpg_state_pill(state: String) -> PanelContainer:
	match state:
		"locked":
			return KQUi.pill("Locked", Color("#c2cad8"), Color(1, 1, 1, 0.07), 11)
		"available":
			return KQUi.pill("Commission open", Color("#bcd6ff"), Color(0.35, 0.6, 1.0, 0.16), 11)
		"active":
			return KQUi.pill("In progress", KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.15), 11)
		"ready":
			return KQUi.pill("Reward ready", Color("#2a1608"), Color("#ffc857"), 11)
		"claimed":
			return KQUi.pill("Completed", Color("#c8f2de"), Color(0.3, 0.8, 0.55, 0.15), 11)
	return KQUi.pill(state, KQUi.C_TEXT, Color(1, 1, 1, 0.08), 11)

func _crpg_dialogue_text(npc: Dictionary, idx: int, state: String, rec: Dictionary) -> String:
	var base: String = ""
	if state == "locked":
		var need: int = int(DataStore.campaign()[idx].get("unlockAt", 0))
		var cur: int = int(save.get("karma", 0))
		base = str(npc.get("greet_locked", "")) + "\n\nUnlock condition: Karma ≥ %d (now %d, %d to go)." % [need, cur, maxi(0, need - cur)]
	elif state == "ready":
		base = str(npc.get("greet_ready", npc.get("greet", "")))
	elif state == "claimed":
		base = str(npc.get("greet_claimed", npc.get("greet", "")))
	elif int(rec.get("attempts", 0)) > 0:
		base = str(npc.get("greet_active", npc.get("greet", "")))
	else:
		base = str(npc.get("greet", ""))
	if crpg_dialog_extra != "":
		base += "\n\n" + crpg_dialog_extra
	return base

func _crpg_add_choice(parent: VBoxContainer, text: String, primary: bool, cb: Callable) -> void:
	var b: Button = KQUi.button(text, primary, true, false)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 13)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): _play_sfx("click"))
	b.pressed.connect(cb)
	parent.add_child(b)

func _crpg_voice_defs() -> Dictionary:
	var src: Dictionary = DataStore.rpg_voices()
	var out: Dictionary = {}
	for vid in KQUiV4.VOICE_ORDER:
		var v: Dictionary = {}
		if src.has(vid) and src[vid] is Dictionary:
			v = src[vid]
		out[vid] = {
			"name": str(v.get("name", KQUiV4.VOICE_NAMES.get(vid, vid))),
			"en": str(v.get("en", "")),
			"color": str(v.get("color", KQUiV4.VOICE_COLOR_HEX.get(vid, "#6f8f9a"))),
		}
	for vid in src.keys():
		if out.has(vid) or not (src[vid] is Dictionary):
			continue
		var v2: Dictionary = src[vid]
		out[vid] = {"name": str(v2.get("name", vid)), "color": str(v2.get("color", "#6f8f9a"))}
	return out

func _crpg_dialogue_status(state: String, ncol: Color) -> Dictionary:
	match state:
		"locked":
			return {"text": "Locked", "color": Color("#8d897b")}
		"ready":
			return {"text": "Reward ready", "color": Color("#ffc857")}
		"claimed":
			return {"text": "Completed", "color": Color("#42d9a5")}
		"active":
			return {"text": "In progress", "color": Color("#6f8f9a")}
	return {"text": "Commission open", "color": ncol}

func _crpg_render_dialogue() -> void:
	if crpg_dialog == null:
		return
	# R09: the v4 portrait frame (owner of the live SubViewport rig) and the inner-voice column
	# persist across re-renders (e.g. "Ask for writing tips"): detach both before clearing the dialogue panel.
	for keep in [crpg_portrait_frame, crpg_voice_column]:
		if keep != null and is_instance_valid(keep) and keep.get_parent() != null:
			keep.get_parent().remove_child(keep)
	KQUi.clear_children(crpg_dialog)
	var npc: Dictionary = DataStore.crpg_npc(crpg_dialog_npc)
	if npc.is_empty():
		return
	var idx: int = _crpg_stage_idx_for_npc(crpg_dialog_npc)
	if idx < 0:
		return
	var st: Dictionary = DataStore.campaign()[idx]
	var state: String = _crpg_stage_state(idx)
	var rec: Dictionary = _stage_rec(idx)
	var ncol: Color = Color(str(npc.get("color", "#ff8a3d")))
	var h := KQUi.hbox(14)
	crpg_dialog.add_child(h)

	# ---------------- left: v4 old-paper PortraitFrame + live oil-painted SubViewport portrait
	if crpg_portrait_frame == null or not is_instance_valid(crpg_portrait_frame):
		crpg_portrait_frame = KQPortraitFrame.new()
		crpg_portrait_frame.name = "DialoguePortraitFrame"
		crpg_portrait_frame.set_meta("v4_skip_subtree", true)
	crpg_portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	crpg_portrait_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if crpg_portrait_rig == null or not is_instance_valid(crpg_portrait_rig):
		crpg_portrait_rig = KQPortraitRig.new()
		crpg_portrait_rig.name = "DialoguePortraitRig"
		crpg_portrait_rig.custom_minimum_size = Vector2(120, 120)
		crpg_portrait_rig.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		crpg_portrait_rig.size_flags_vertical = Control.SIZE_EXPAND_FILL
		crpg_portrait_frame.set_portrait_control(crpg_portrait_rig)
	elif crpg_portrait_rig.get_parent() == null:
		crpg_portrait_frame.set_portrait_control(crpg_portrait_rig)
	if crpg_portrait_rig.get_parent() != null:
		# Keep the scholar's ears / hat clear of the old-paper frame overlay (21px painted border).
		crpg_portrait_rig.offset_left = 10.0
		crpg_portrait_rig.offset_right = -10.0
		crpg_portrait_rig.offset_top = 22.0
		crpg_portrait_rig.offset_bottom = -4.0
	crpg_portrait_rig.set_character(str(npc.get("avatar", "npc_historian")), ncol)
	var status_info: Dictionary = _crpg_dialogue_status(state, ncol)
	crpg_portrait_frame.setup(
		str(npc.get("full_name", npc.get("name", ""))),
		str(status_info.get("text", "")),
		status_info.get("color", ncol),
		"LIVE · real-time painted portrait")
	h.add_child(crpg_portrait_frame)

	# ---------------- middle: stage header + lines + original choices
	var rv := KQUi.vbox(7)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(rv)
	var head := KQUi.hbox(8)
	var gate_pill := KQUi.pill("Gate %d · %s" % [idx + 1, str(st.get("name", ""))], ncol, Color(ncol.r, ncol.g, ncol.b, 0.16), 11)
	gate_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(gate_pill)
	var title_l := KQUi.label(str(npc.get("title", "")), 12.5, KQUi.C_MUTED, false)
	title_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title_l)
	head.add_child(KQUi.spacer(true))
	head.add_child(KQUi.label("ESC to leave", 10.5, KQUi.C_DIM, false))
	rv.add_child(head)
	rv.add_child(KQUi.ornament_rule(true, 1.5))
	var bl := KQUi.label(_crpg_dialogue_text(npc, idx, state, rec), 14.0, Color("#f2e7d6"), true)
	bl.custom_minimum_size.y = 60
	bl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(bl)
	var choices := KQUi.vbox(5)
	rv.add_child(choices)
	_crpg_build_choices(choices, npc, idx, state, rec)

	# ---------------- right: six inner voices (data/rpg_content.json → voices + dialog)
	if crpg_voice_column == null or not is_instance_valid(crpg_voice_column):
		crpg_voice_column = KQVoiceColumn.new()
		crpg_voice_column.name = "DialogueVoiceColumn"
		crpg_voice_column.set_meta("v4_skip_subtree", true)
	crpg_voice_column.size_flags_horizontal = Control.SIZE_SHRINK_END
	crpg_voice_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	crpg_voice_column.setup(_crpg_voice_defs())
	for item in DataStore.rpg_dialog_voices(crpg_dialog_npc, state):
		if item is Dictionary:
			crpg_voice_column.set_line(str(item.get("voice", "")), str(item.get("line", "")), true)
	h.add_child(crpg_voice_column)

	_v4_reskin(crpg_dialog, "dark")

func _crpg_build_choices(choices: VBoxContainer, npc: Dictionary, idx: int, state: String, _rec: Dictionary) -> void:
	if state == "locked":
		_crpg_add_choice(choices, "Practice in the Writing Studio first, come back with enough Karma →", true, func():
			_crpg_close_dialogue()
			_crpg_open_studio_smart(-1))
		_crpg_add_choice(choices, "Ask for writing tips", false, func(): _crpg_ask_flavor(npc))
		_crpg_add_choice(choices, "Leave", false, func(): _crpg_close_dialogue())
		return
	if state == "ready":
		var rw: Dictionary = DataStore.crpg_rewards()
		_crpg_add_choice(choices, "Claim stage reward (+%d Karma · +%d coins · +%d inspiration) →" % [int(rw.get("quest_karma", 15)), int(rw.get("quest_coins", 8)), int(rw.get("quest_xp", 25))], true, func(): _crpg_claim_quest(idx))
		_crpg_add_choice(choices, "Write another version for a higher score →", false, func():
			_crpg_close_dialogue()
			_enter_stage(idx, _next_thread_for_stage(idx), false))
		_crpg_add_npc_clue_choice(choices, idx)
		_crpg_add_choice(choices, "See this stage's rules and thread first", false, func():
			_crpg_close_dialogue()
			show_stage_modal(idx))
		_crpg_add_choice(choices, "Leave", false, func(): _crpg_close_dialogue())
		return
	var enter_label: String = "Write another version · open the Writing Studio →" if state == "claimed" else "Take the commission · open the Writing Studio →"
	_crpg_add_choice(choices, enter_label, true, func():
		_crpg_close_dialogue()
		_enter_stage(idx, _next_thread_for_stage(idx), false))
	_crpg_add_npc_clue_choice(choices, idx)
	_crpg_add_choice(choices, "See this stage's rules and thread first", false, func():
		_crpg_close_dialogue()
		show_stage_modal(idx))
	_crpg_add_choice(choices, "Ask for writing tips", false, func(): _crpg_ask_flavor(npc))
	_crpg_add_choice(choices, "Leave", false, func(): _crpg_close_dialogue())

func _crpg_ask_flavor(npc: Dictionary) -> void:
	var flavor: Array = npc.get("flavor", [])
	if flavor.is_empty():
		return
	var tip: String = str(flavor[crpg_flavor_idx % flavor.size()])
	crpg_flavor_idx += 1
	crpg_dialog_extra = "◆ Writing tip: %s" % tip
	_crpg_render_dialogue()

func _crpg_open_dialogue(npc_id: String, fresh: bool = true) -> void:
	var npc: Dictionary = DataStore.crpg_npc(npc_id)
	if npc.is_empty():
		return
	if current_screen != "adventure":
		show_screen("adventure")
	if crpg_world != null:
		crpg_world.stop()
	_crpg_hide_tooltip()
	_play_sfx("notify")
	if fresh:
		crpg_dialog_extra = ""
		crpg_flavor_idx = 0
		var c: Dictionary = _crpg_dict()
		var met: Array = c["met"]
		if not met.has(npc_id):
			met.append(npc_id)
			c["met"] = met
			var rw: Dictionary = DataStore.crpg_rewards()
			# R16: meet NPC XP source (+5 base) goes through RPG XP pipeline too
			_crpg_apply_rewards(int(rw.get("meet_karma", 1)), int(rw.get("meet_coins", 2)), int(rw.get("meet_xp", 5)), "First meeting · " + str(npc.get("full_name", npc.get("name", ""))), "A welcome gift for your first talk with the warden.", false, true, 5, str(npc.get("stage", "")), "meet_npc")
	crpg_dialog_open = true
	crpg_dialog_npc = npc_id
	if crpg_world != null:
		crpg_world.set_nameplates_visible(false)
	if crpg_dialog == null:
		show_screen("adventure")
	_crpg_render_dialogue()
	_crpg_sync_world_state()
	_crpg_refresh_plate()
	_crpg_refresh_tracker()
	_crpg_refresh_minimap()
	if crpg_dialog != null:
		crpg_dialog.visible = true
		crpg_dialog.modulate.a = 0.0
		var tw: Tween = crpg_dialog.create_tween()
		tw.tween_property(crpg_dialog, "modulate:a", 1.0, 0.16)

func _crpg_close_dialogue() -> void:
	_play_sfx("click")
	crpg_dialog_open = false
	crpg_dialog_npc = ""
	crpg_dialog_extra = ""
	if crpg_dialog != null:
		crpg_dialog.visible = false
	if crpg_world != null and current_screen == "adventure":
		crpg_world.set_nameplates_visible(true)

func _crpg_claim_quest(idx: int) -> void:
	var rec: Dictionary = _stage_rec(idx)
	if not bool(rec.get("mastered", false)):
		return
	var c: Dictionary = _crpg_dict()
	var claimed: Dictionary = c["claimed"]
	var key: String = str(idx)
	if bool(claimed.get(key, false)):
		return
	claimed[key] = true
	c["claimed"] = claimed
	var npc: Dictionary = _crpg_npc_for_stage(idx)
	var st: Dictionary = DataStore.campaign()[idx]
	var rw: Dictionary = DataStore.crpg_rewards()
	var title: String = "Commission complete · " + str(st.get("short", st.get("name", "")))
	var detail: String = "%s has accepted your reply; the reward is in your account." % str(npc.get("full_name", "Warden"))
	var rules_c: Dictionary = _rpg_rules_dict()
	var rep_rewards: Dictionary = rules_c.get("reputation", {}).get("rewards", {})
	var rep_gain: int = int(rep_rewards.get("case_closed", 10))
	# R16: claim = case-closed settlement → +25 RPG XP (quest_xp) + 10 community reputation + level-up pipeline
	# R18: XP value now read from rpg_rules.xp_rules.sources.case_closed (fallback crpg quest_xp)
	var claim_rpg_xp: int = RpgSystem.case_closed_xp_value(rules_c, int(rw.get("quest_xp", 25)))
	_play_sfx("success")
	_crpg_apply_rewards(int(rw.get("quest_karma", 15)), int(rw.get("quest_coins", 8)), int(rw.get("quest_xp", 25)), title, detail, true, true, claim_rpg_xp, str(st.get("id", "")), "case_closed", rep_gain, str(st.get("id", "")))

func _crpg_hide_tooltip() -> void:
	crpg_hover_id = ""
	crpg_hover_kind = ""
	if crpg_tooltip != null:
		crpg_tooltip.visible = false

func _crpg_place_tooltip(mp: Vector2) -> void:
	if crpg_tooltip == null or not crpg_tooltip.visible:
		return
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var ts: Vector2 = crpg_tooltip.size
	var pos := mp + Vector2(18, 22)
	if pos.x + ts.x > vs.x - 8.0:
		pos.x = mp.x - ts.x - 16.0
	if pos.y + ts.y > vs.y - 8.0:
		pos.y = mp.y - ts.y - 14.0
	pos.x = clampf(pos.x, 8.0, maxf(8.0, vs.x - ts.x - 8.0))
	pos.y = clampf(pos.y, 70.0, maxf(70.0, vs.y - ts.y - 8.0))
	crpg_tooltip.position = pos

func _on_crpg_hover_cleared() -> void:
	crpg_hover_id = ""
	crpg_hover_kind = ""
	if crpg_tooltip != null:
		crpg_tooltip.visible = false

func _crpg_hotspot_stage_short(clue: Dictionary) -> String:
	var sid: String = str(clue.get("stage", ""))
	for cst in DataStore.campaign():
		if str(cst.get("id", "")) == sid:
			return str(cst.get("short", cst.get("name", sid)))
	return sid


func _crpg_tooltip_apply(state_text: String, state_col: Color, sub_text: String, accent: Color, icon_col: Color) -> void:
	if crpg_tooltip_state != null:
		crpg_tooltip_state.text = state_text
		crpg_tooltip_state.add_theme_color_override("font_color", state_col)
	if crpg_tooltip_sub != null:
		crpg_tooltip_sub.text = sub_text
	if crpg_tooltip_accent != null:
		crpg_tooltip_accent.color = accent
	if crpg_tooltip_icon != null:
		crpg_tooltip_icon.add_theme_color_override("font_color", icon_col)


func _on_crpg_hover_changed(id: String, screen_pos: Vector2, kind: String) -> void:
	if current_screen != "adventure" or crpg_dialog_open:
		return
	crpg_hover_id = id
	crpg_hover_kind = kind
	if crpg_tooltip == null or crpg_tooltip_lbl == null:
		return
	var ink_soft: Color = KQUiV4.C_INK_SOFT
	if kind == "npc":
		var npc: Dictionary = DataStore.crpg_npc(id)
		if npc.is_empty():
			return
		var ncol := Color(str(npc.get("color", "#ffc857")))
		var nidx: int = _crpg_stage_idx_for_npc(id)
		var nstate: String = _crpg_stage_state(nidx) if nidx >= 0 else "available"
		var st_short: String = ""
		var unlock_at: int = 0
		if nidx >= 0 and nidx < DataStore.campaign().size():
			var cst: Dictionary = DataStore.campaign()[nidx]
			st_short = str(cst.get("short", cst.get("name", "")))
			unlock_at = int(cst.get("unlockAt", 0))
		var nsub: String = ""
		var nbadge: String = "Talk"
		var nbcol: Color = KQUiV4.C_OCHRE_DARK
		match nstate:
			"locked":
				nbadge = "Locked"
				nbcol = ink_soft
				nsub = "\"%s\" Gate · unlocks at %d Karma (now %d)" % [st_short, unlock_at, int(save.get("karma", 0))]
			"available":
				nsub = "\"%s\" Gate warden · not met yet · three questions, three clues" % st_short
			"active":
				nbadge = "In progress"
				nbcol = Color("#3f5f7a")
				nsub = "\"%s\" Gate warden · met · ask more or make a check" % st_short
			"ready":
				nbadge = "Reward ready"
				nbcol = Color("#8a5f14")
				nsub = "\"%s\" Gate · all four questions mastered · case-closed reward ready" % st_short
			"claimed":
				nbadge = "Completed"
				nbcol = Color("#2f6e58")
				nsub = "\"%s\" Gate · case closed · reward claimed" % st_short
		crpg_tooltip_icon.text = "◆"
		crpg_tooltip_title.text = "%s · %s" % [str(npc.get("full_name", "")), str(npc.get("title", ""))]
		_crpg_tooltip_apply(nbadge, nbcol, nsub, ncol, ncol)
		crpg_tooltip_lbl.text = "Left-click to talk · %s (%s)" % [str(npc.get("full_name", "")), str(npc.get("title", ""))]
	elif kind == "hotspot":
		var clue: Dictionary = DataStore.rpg_clue(id)
		if clue.is_empty():
			return
		var st_h: String = _crpg_hotspot_state_for(clue)
		var chk: Dictionary = clue.get("check", {})
		var rules: Dictionary = _rpg_rules_dict()
		var sk_name: String = str(rules.get("skills", {}).get(str(chk.get("skill", "")), {}).get("name", "Check"))
		var df_lbl: String = str(rules.get("difficulty_labels", {}).get(str(chk.get("difficulty", "")), ""))
		var df_val: int = int(rules.get("difficulties", {}).get(str(chk.get("difficulty", "")), 8))
		var is_thread: bool = str(clue.get("kind", "")) == "thread"
		var verb: String = "read thread" if is_thread else "investigate"
		var clue_title: String = str(clue.get("title", ""))
		var stage_short: String = _crpg_hotspot_stage_short(clue)
		var kind_txt: String = "Thread stand" if is_thread else "Scene clue"
		var red_txt: String = "Red check · once per case" if str(chk.get("type", "white")) == "red" else "White check · retry on failure"
		crpg_tooltip_icon.text = "❖" if is_thread else "✦"
		crpg_tooltip_title.text = clue_title
		match st_h:
			"found", "resolved":
				_crpg_tooltip_apply("Found", Color("#2f6e58"), "\"%s\" Gate · %s · added to the Archive clue notebook" % [stage_short, kind_txt], Color("#42d9a5"), Color("#2f6e58"))
				crpg_tooltip_lbl.text = "Clue found · %s" % clue_title
			"failed":
				_crpg_tooltip_apply("Retry", KQUiV4.C_RUST, "\"%s\" Gate · %s · %s %d (%s)" % [stage_short, kind_txt, sk_name, df_val, red_txt], KQUiV4.C_RUST, Color("#9e3b2f"))
				crpg_tooltip_lbl.text = "Retry %s · %s (white check · %s %d)" % [verb, clue_title, sk_name, df_val]
			"locked":
				_crpg_tooltip_apply("Locked", ink_soft, "\"%s\" Gate · %s · unlock conditions not met yet" % [stage_short, kind_txt], Color("#8a8f98"), Color("#6f5c47"))
				crpg_tooltip_lbl.text = "Locked or missed · %s" % clue_title
			_:
				_crpg_tooltip_apply("Click to " + verb, KQUiV4.C_OCHRE_DARK, "\"%s\" Gate · %s · %s %d · %s (%s)" % [stage_short, kind_txt, sk_name, df_val, df_lbl, red_txt], KQUiV4.C_OCHRE_DARK, KQUiV4.C_OCHRE_DARK)
				crpg_tooltip_lbl.text = "Left-click to %s · %s (%s · %s %d · %s)" % [verb, clue_title, sk_name, df_lbl, df_val, "red" if str(chk.get("type", "white")) == "red" else "white"]
	else:
		var nm: String = ""
		var note: String = ""
		for pk in DataStore.crpg_world().get("pickups", []):
			if str(pk.get("id", "")) == id:
				nm = str(pk.get("name", ""))
				note = str(pk.get("note", ""))
				break
		crpg_tooltip_icon.text = "✦"
		crpg_tooltip_title.text = nm if nm != "" else "Loose Pages"
		if note.length() > 40:
			note = note.substr(0, 40) + "…"
		_crpg_tooltip_apply("Loose page", KQUiV4.C_OCHRE_DARK, note if note != "" else "Old scraps of paper scattered round the Five Gates; pick them up for Karma and coins.", KQUiV4.C_OCHRE, KQUiV4.C_OCHRE_DARK)
		crpg_tooltip_lbl.text = "Left-click to pick up · %s (+2 Karma · +3 coins)" % nm
	crpg_tooltip.visible = true
	crpg_tooltip.reset_size()
	crpg_tooltip.size = crpg_tooltip.get_combined_minimum_size()
	_crpg_place_tooltip(screen_pos)

func _on_crpg_npc_interact(npc_id: String) -> void:
	_crpg_open_dialogue(npc_id)

func _on_crpg_ground_clicked(_pos: Vector3) -> void:
	_play_sfx("click", -18.0)
	if crpg_dialog_open:
		_crpg_close_dialogue()
	_crpg_hide_tooltip()

func _on_crpg_pickup(pid: String) -> void:
	var c: Dictionary = _crpg_dict()
	var pages: Dictionary = c["pages"]
	if bool(pages.get(pid, false)):
		if crpg_world != null:
			crpg_world.mark_pickup_taken(pid)
		return
	var pk: Dictionary = {}
	for p in DataStore.crpg_world().get("pickups", []):
		if str(p.get("id", "")) == pid:
			pk = p
			break
	if pk.is_empty():
		return
	pages[pid] = true
	c["pages"] = pages
	_play_sfx("notify")
	if crpg_world != null:
		crpg_world.mark_pickup_taken(pid)
		crpg_world.stop()
	var rw: Dictionary = DataStore.crpg_rewards()
	# R16: pickup page XP source (+5 base) goes through RPG XP pipeline
	_crpg_apply_rewards(int(rw.get("page_karma", 2)), int(rw.get("page_coins", 3)), int(rw.get("page_xp", 4)), "Pick up · " + str(pk.get("name", "Loose Pages")), str(pk.get("note", "")), true, true, 5, "", "pickup_page")

func _on_crpg_minimap_click(world_pos: Vector2) -> void:
	if current_screen != "adventure" or crpg_world == null:
		return
	crpg_world.walk_to(world_pos)

func _on_crpg_minimap_npc(index: int) -> void:
	_crpg_track_click(index)

func _crpg_track_click(idx: int) -> void:
	if crpg_world == null or idx < 0 or idx >= DataStore.campaign().size():
		return
	var st: Dictionary = DataStore.campaign()[idx]
	if _crpg_stage_state(idx) == "locked":
		show_toast("This gate isn't unlocked yet: Karma ≥ %d needed (now %d)." % [int(st.get("unlockAt", 0)), int(save.get("karma", 0))])
		return
	var npc: Dictionary = _crpg_npc_for_stage(idx)
	if npc.is_empty():
		return
	if crpg_dialog_open:
		_crpg_close_dialogue()
	_crpg_hide_tooltip()
	crpg_world.walk_to_npc(str(npc.get("id", "")))

func _crpg_open_studio_smart(prefer_idx: int = -1) -> void:
	var idx: int = prefer_idx
	if idx < 0:
		idx = _next_stage_to_play()
	if idx < 0:
		idx = mini(active_stage_idx, DataStore.campaign().size() - 1)
	idx = clampi(idx, 0, DataStore.campaign().size() - 1)
	_enter_stage(idx, _next_thread_for_stage(idx), false)

func _crpg_enter_studio_from_hud() -> void:
	var idx: int = -1
	if crpg_dialog_open and crpg_dialog_npc != "":
		idx = _crpg_stage_idx_for_npc(crpg_dialog_npc)
	_crpg_close_dialogue()
	_crpg_open_studio_smart(idx)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and char_panel_open:
			close_character_panel()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and thought_panel_open:
			close_thought_cabinet()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and casebook_panel_open:
			close_casebook_panel()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and shop_panel_open:
			close_stationery_shop()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and current_screen == "adventure" and crpg_check_active:
			if crpg_check_phase != "rolling":
				_crpg_close_check_modal()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and current_screen == "adventure" and crpg_dialog_open:
			if overlay_host == null or overlay_host.get_child_count() == 0:
				_crpg_close_dialogue()
				get_viewport().set_input_as_handled()

# ============================================================ settings (graphics & display)
func _settings() -> Dictionary:
	if not save.has("settings") or typeof(save["settings"]) != TYPE_DICTIONARY:
		save["settings"] = _default_save()["settings"]
	_merge_dict(save["settings"], _default_save()["settings"])
	var s: Dictionary = save["settings"]
	if not CRPG_QUALITY_NAMES.has(str(s.get("quality", "high"))):
		s["quality"] = "high"
	s["fullscreen"] = bool(s.get("fullscreen", false))
	s["vsync"] = bool(s.get("vsync", true))
	s["glow"] = bool(s.get("glow", true))
	s["ssao"] = bool(s.get("ssao", true))
	s["shadows"] = bool(s.get("shadows", true))
	s["particles"] = bool(s.get("particles", true))
	# R19 painterly filter keys (old saves get them through _merge_dict above too).
	s["painterly"] = bool(s.get("painterly", true))
	s["painterly_strength"] = clampf(float(s.get("painterly_strength", 0.9)), 0.0, 1.0)
	s["painterly_grain"] = clampf(float(s.get("painterly_grain", 0.06)), 0.0, 0.2)
	s["painterly_vignette"] = clampf(float(s.get("painterly_vignette", 0.42)), 0.0, 0.85)
	return s

## Recommended painterly slider values for a quality tier (single source: Painterly.PRESETS).
func _painterly_tier_values(q: String) -> Dictionary:
	var presets: Dictionary = KQPainterly.PRESETS
	var pr: Dictionary = presets.get(q, presets["high"])
	return {
		"strength": float(pr.get("brush_strength", 0.9)),
		"grain": float(pr.get("grain", 0.06)),
		"vignette": float(pr.get("vignette", 0.42)),
	}

func _painterly_fmt(key: String, v: float) -> String:
	if key == "grain":
		return "%.3f" % v
	return "%.2f" % v

func _painterly_state_text(s: Dictionary) -> String:
	var q: String = str(s.get("quality", "high"))
	var st: String = _painterly_fmt("strength", float(s.get("painterly_strength", 0.9)))
	var gr: String = _painterly_fmt("grain", float(s.get("painterly_grain", 0.06)))
	var vg: String = _painterly_fmt("vignette", float(s.get("painterly_vignette", 0.42)))
	if q == "low":
		return "Low preset forces the painterly filter off · preferences kept (brush %s / grain %s / vignette %s; switch back to Medium / High / Epic to restore)" % [st, gr, vg]
	if not bool(s.get("painterly", true)):
		return "Painterly filter off · preferences kept (brush %s / grain %s / vignette %s; turn it back on to restore)" % [st, gr, vg]
	return "Active · brush %s · grain %s · vignette %s (3D scene layer only, never blurs the UI)" % [st, gr, vg]

func _painterly_state_color(s: Dictionary) -> Color:
	if str(s.get("quality", "high")) == "low":
		return Color("#ffb08a")
	if not bool(s.get("painterly", true)):
		return Color("#b8b29f")
	return Color("#8fe0b8")

func _settings_preset_desc(q: String) -> String:
	var tv: Dictionary = _painterly_tier_values(q)
	var st: String = _painterly_fmt("strength", float(tv.get("strength", 0.9)))
	var gr: String = _painterly_fmt("grain", float(tv.get("grain", 0.06)))
	var vg: String = _painterly_fmt("vignette", float(tv.get("vignette", 0.42)))
	match q:
		"ultra":
			return "▸ Epic: 100%% resolution · 4× MSAA · Glow / SSAO / shadows / particles all on · painterly filter strongest (brush %s · grain %s · vignette %s)" % [st, gr, vg]
		"medium":
			return "▸ Medium: 86%% render resolution · MSAA and SSAO off · Glow / shadows / particles kept · painterly filter gentle (brush %s · grain %s · vignette %s)" % [st, gr, vg]
		"low":
			return "▸ Low: 70% render resolution · MSAA / Glow / SSAO / shadows / particles off · painterly filter forced off (preferences kept; switch back to Medium / High / Epic to restore)"
		_:
			return "▸ High (default): 100%% resolution · 2× MSAA · Glow / SSAO / shadows / particles all on · painterly filter standard (brush %s · grain %s · vignette %s)" % [st, gr, vg]

func _settings_summary_text(s: Dictionary) -> String:
	var q: String = str(s.get("quality", "high"))
	var p_txt: String = "Off (Low preset)" if q == "low" else ("On" if bool(s.get("painterly", true)) else "Off")
	return "Now: %s · Fullscreen %s · V-Sync %s · Glow %s · SSAO %s · Shadows %s · Particles %s · Painterly filter %s" % [
		str(CRPG_QUALITY_NAMES.get(q, q)),
		"On" if bool(s.get("fullscreen", false)) else "Off",
		"On" if bool(s.get("vsync", true)) else "Off",
		"On" if bool(s.get("glow", true)) else "Off",
		"On" if bool(s.get("ssao", true)) else "Off",
		"On" if bool(s.get("shadows", true)) else "Off",
		"On" if bool(s.get("particles", true)) else "Off",
		p_txt,
	]

func _apply_settings(write_it: bool = true) -> void:
	var s: Dictionary = _settings()
	if DisplayServer.get_name() != "headless":
		if bool(s.get("fullscreen", false)):
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(s.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)
	if scene3d != null and scene3d.has_method("apply_quality"):
		scene3d.apply_quality(s)
	if write_it:
		write_save()

func _on_quality_preset(q: String) -> void:
	var s: Dictionary = _settings()
	s["quality"] = q
	match q:
		"ultra", "high":
			s["glow"] = true
			s["ssao"] = true
			s["shadows"] = true
			s["particles"] = true
		"medium":
			s["glow"] = true
			s["ssao"] = false
			s["shadows"] = true
			s["particles"] = true
		"low":
			s["glow"] = false
			s["ssao"] = false
			s["shadows"] = false
			s["particles"] = false
	# R19: quality tier drives the painterly defaults. Ultra/high/medium adopt that tier's
	# recommended brush / grain / vignette; "low" keeps the user's slider + on/off preference
	# untouched (Painterly.apply_quality forces the filter off at low).
	if q != "low":
		var tv: Dictionary = _painterly_tier_values(q)
		s["painterly_strength"] = float(tv.get("strength", 0.9))
		s["painterly_grain"] = float(tv.get("grain", 0.06))
		s["painterly_vignette"] = float(tv.get("vignette", 0.42))
	_apply_settings(true)
	show_settings_modal()

func _on_painterly_toggle() -> void:
	var s: Dictionary = _settings()
	s["painterly"] = not bool(s.get("painterly", true))
	_apply_settings(true)
	show_settings_modal()

func _on_painterly_slider(key: String, value: float) -> void:
	var s: Dictionary = _settings()
	match key:
		"strength":
			s["painterly_strength"] = clampf(value, 0.0, 1.0)
		"grain":
			s["painterly_grain"] = clampf(value, 0.0, 0.2)
		"vignette":
			s["painterly_vignette"] = clampf(value, 0.0, 0.85)
		_:
			return
	_apply_settings(true)
	_refresh_settings_live_labels()

func _refresh_settings_live_labels() -> void:
	var s: Dictionary = _settings()
	for key in ["strength", "grain", "vignette"]:
		if not settings_painterly_value_lbls.has(key):
			continue
		var vl = settings_painterly_value_lbls[key]
		if vl != null and is_instance_valid(vl):
			(vl as Label).text = _painterly_fmt(key, float(s.get("painterly_" + key, 0.0)))
	if settings_painterly_state_lbl != null and is_instance_valid(settings_painterly_state_lbl):
		settings_painterly_state_lbl.text = _painterly_state_text(s)
		settings_painterly_state_lbl.add_theme_color_override("font_color", _painterly_state_color(s))
	if settings_cur_lbl != null and is_instance_valid(settings_cur_lbl):
		settings_cur_lbl.text = _settings_summary_text(s)

func _slider_grabber_tex(key: String, hex: String) -> Texture2D:
	if _slider_grabber_cache.has(key):
		return _slider_grabber_cache[key]
	var d: int = 14
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c: Color = Color(hex)
	var c_edge: Color = Color("#2a1c10")
	var r: float = float(d) * 0.5 - 1.0
	var mid: float = float(d - 1) * 0.5
	for y in range(d):
		for x in range(d):
			var dist: float = Vector2(float(x) - mid, float(y) - mid).length()
			if dist <= r - 1.2:
				img.set_pixel(x, y, c)
			elif dist <= r:
				img.set_pixel(x, y, c_edge)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	var tex: Texture2D = ImageTexture.create_from_image(img)
	_slider_grabber_cache[key] = tex
	return tex

func _crpg_slider_row(parent: VBoxContainer, key: String, label_text: String, minv: float, maxv: float, step: float, val: float, tip: String) -> HSlider:
	var row := KQUi.hbox(8)
	row.name = "PainterlyRow_" + key
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(row)
	var nl := KQUi.label(label_text, 12.5, Color("#ffe2c2"), false, true)
	nl.custom_minimum_size.x = 132
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.tooltip_text = tip
	row.add_child(nl)
	var sl := HSlider.new()
	sl.name = "PainterlySlider_" + key
	sl.min_value = minv
	sl.max_value = maxv
	sl.step = step
	sl.set_value_no_signal(clampf(val, minv, maxv))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.custom_minimum_size = Vector2(200, 24)
	sl.focus_mode = Control.FOCUS_NONE
	sl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sl.tooltip_text = tip
	sl.add_theme_stylebox_override("slider", KQUi.style_flat(Color(0.98, 0.90, 0.76, 0.16), 4, 0.0, 4.0, Color(1, 0.84, 0.58, 0.28), 1))
	var fill_sb := KQUi.style_flat(Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.92), 4, 0.0, 4.0, Color(1, 0.9, 0.7, 0.5), 1)
	sl.add_theme_stylebox_override("grabber_area", fill_sb)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
	sl.add_theme_icon_override("grabber", _slider_grabber_tex("ochre", "#d6a565"))
	sl.add_theme_icon_override("grabber_highlight", _slider_grabber_tex("lamp", "#ffd15a"))
	sl.add_theme_icon_override("grabber_disabled", _slider_grabber_tex("muted", "#8d897b"))
	row.add_child(sl)
	var vl := KQUi.label(_painterly_fmt(key, val), 12.0, Color("#ffe2c2"), false, true)
	vl.custom_minimum_size.x = 50
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(vl)
	settings_painterly_value_lbls[key] = vl
	sl.value_changed.connect(func(v: float): _on_painterly_slider(key, v))
	return sl

func _crpg_toggle_btn(text: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text + ("   ● On" if on else "   ○ Off")
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", KQUi.font_bold() if on else KQUi.font_ui())
	b.add_theme_font_size_override("font_size", 13)
	var fg: Color = Color("#ffe2b0") if on else Color("#b9c2d2")
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", Color("#ffffff"))
	b.add_theme_color_override("font_pressed_color", Color("#ffe3c4"))
	var bc: Color = Color(1, 0.72, 0.36, 0.62) if on else Color(1, 1, 1, 0.14)
	var bg: Color = Color(1, 0.52, 0.22, 0.16) if on else Color(0.10, 0.135, 0.20, 0.82)
	b.add_theme_stylebox_override("normal", KQUi.style_flat(bg, 11, 14.0, 9.0, bc, 1))
	b.add_theme_stylebox_override("hover", KQUi.style_flat(Color(1, 0.55, 0.25, 0.22), 11, 14.0, 9.0, Color(1, 0.74, 0.42, 0.8), 1))
	b.add_theme_stylebox_override("pressed", KQUi.style_flat(Color(1, 0.5, 0.2, 0.3), 11, 14.0, 9.0, Color(1, 0.74, 0.42, 0.9), 1))
	b.add_theme_stylebox_override("focus", KQUi.style_flat(bg, 11, 14.0, 9.0, bc, 1))
	b.pressed.connect(cb)
	return b

func _crpg_toggle_setting(key: String) -> void:
	var s: Dictionary = _settings()
	s[key] = not bool(s.get(key, false))
	_apply_settings(true)
	show_settings_modal()

func show_settings_modal() -> void:
	settings_open = true
	settings_painterly_sliders = {}
	settings_painterly_value_lbls = {}
	settings_painterly_toggle = null
	settings_painterly_state_lbl = null
	settings_preset_desc_lbl = null
	settings_cur_lbl = null
	var s: Dictionary = _settings()
	var m: Dictionary = _modal_begin("Graphics & quality settings", 780.0, 680.0, "GRAPHICS & DISPLAY")
	settings_panel_ref = m.panel
	var body: VBoxContainer = m.body
	body.add_theme_constant_override("separation", 8)
	body.add_child(KQUi.label("Every setting applies and saves instantly. Default “High”: Kuwahara painterly filter + 2K PBR textures + Glow / SSAO / real-time shadows / GPU particles all on.", 12.5, Color("#cfd6e2"), true))

	# ---- quality presets
	var qhead := KQUi.hbox(7)
	qhead.add_child(KQUi.label("◆", 9, Color("#ffd15a"), false))
	qhead.add_child(KQUi.label("Graphics preset", 15, Color("#ffe2c2"), false, true, true))
	qhead.add_child(KQUi.ornament_rule(true, 1.5))
	body.add_child(qhead)
	var qrow := KQUi.hbox(8)
	body.add_child(qrow)
	var cur_q: String = str(s.get("quality", "high"))
	var preset_tips: Dictionary = {
		"ultra": "100% resolution · 4× MSAA · Glow / SSAO / shadows / particles all on · painterly filter strongest (brush 1.00 / grain 0.070 / vignette 0.48)",
		"high": "100% resolution · 2× MSAA · Glow / SSAO / shadows / particles all on · painterly filter standard (brush 0.90 / grain 0.060 / vignette 0.42)",
		"medium": "86% render resolution · MSAA and SSAO off · Glow / shadows / particles kept · painterly filter gentle (brush 0.75 / grain 0.045 / vignette 0.36)",
		"low": "70% render resolution · MSAA / Glow / SSAO / shadows / particles off · painterly filter forced off (preferences kept)",
	}
	for q in CRPG_QUALITY_ORDER:
		var active: bool = cur_q == q
		var b := Button.new()
		b.text = str(CRPG_QUALITY_NAMES[q])
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(150, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = str(preset_tips.get(q, ""))
		b.add_theme_font_override("font", KQUi.font_bold() if active else KQUi.font_ui())
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Color("#2a1608") if active else KQUi.C_TEXT)
		b.add_theme_color_override("font_hover_color", Color("#2a1608") if active else Color("#ffffff"))
		b.add_theme_color_override("font_pressed_color", Color("#2a1608") if active else Color("#ffe3c4"))
		if active:
			b.add_theme_stylebox_override("normal", KQUi.style_flat(Color("#ffc857"), 11, 16.0, 8.0, Color(1, 0.94, 0.74, 0.9), 1))
			b.add_theme_stylebox_override("hover", KQUi.style_flat(Color("#ffd57a"), 11, 16.0, 8.0, Color(1, 0.96, 0.82, 0.95), 1))
			b.add_theme_stylebox_override("pressed", KQUi.style_flat(Color("#f0b344"), 11, 16.0, 8.0))
			b.add_theme_stylebox_override("focus", KQUi.style_flat(Color("#ffc857"), 11, 16.0, 8.0, Color(1, 0.94, 0.74, 0.9), 1))
		else:
			b.add_theme_stylebox_override("normal", KQUi.style_flat(Color(0.10, 0.135, 0.20, 0.82), 11, 16.0, 8.0, Color(1, 1, 1, 0.13), 1))
			b.add_theme_stylebox_override("hover", KQUi.style_flat(Color(0.15, 0.19, 0.27, 0.92), 11, 16.0, 8.0, Color(1, 0.68, 0.38, 0.55), 1))
			b.add_theme_stylebox_override("pressed", KQUi.style_flat(Color(0.19, 0.23, 0.32, 0.95), 11, 16.0, 8.0, Color(1, 0.68, 0.38, 0.7), 1))
			b.add_theme_stylebox_override("focus", KQUi.style_flat(Color(0.10, 0.135, 0.20, 0.82), 11, 16.0, 8.0, Color(1, 1, 1, 0.13), 1))
		b.pressed.connect(func(): _on_quality_preset(q))
		qrow.add_child(b)
	settings_preset_desc_lbl = KQUi.label(_settings_preset_desc(cur_q), 11.3, Color("#ffe0b0"), true)
	settings_preset_desc_lbl.name = "SettingsPresetDesc"
	body.add_child(settings_preset_desc_lbl)

	# ---- painterly filter (R19): master toggle + 3 sliders, linked with the quality tier
	var phead := KQUi.hbox(7)
	phead.add_child(KQUi.label("◆", 9, Color("#ffd15a"), false))
	phead.add_child(KQUi.label("Painterly filter", 15, Color("#ffe2c2"), false, true, true))
	phead.add_child(KQUi.label("PAINTERLY", 9.5, Color("#aab4c6"), false, true))
	phead.add_child(KQUi.ornament_rule(true, 1.5))
	settings_painterly_toggle = _crpg_toggle_btn("Painterly filter", bool(s.get("painterly", true)), func(): _on_painterly_toggle())
	settings_painterly_toggle.name = "PainterlyToggle"
	settings_painterly_toggle.custom_minimum_size = Vector2(178, 34)
	settings_painterly_toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
	settings_painterly_toggle.tooltip_text = "Master switch for the painterly filter (forced off on Low but preferences kept). Applies to the 3D scene layer only; UI text is never blurred."
	phead.add_child(settings_painterly_toggle)
	body.add_child(phead)
	settings_painterly_sliders["strength"] = _crpg_slider_row(body, "strength", "Brush strength", 0.0, 1.0, 0.05, float(s.get("painterly_strength", 0.9)),
		"Brush strength 0–1: blend of the Kuwahara brush with the raw image; higher means thicker paint (default 0.90).")
	settings_painterly_sliders["grain"] = _crpg_slider_row(body, "grain", "Canvas grain", 0.0, 0.2, 0.005, float(s.get("painterly_grain", 0.06)),
		"Canvas grain 0–0.2: procedural noise + weave strength (default 0.060).")
	settings_painterly_sliders["vignette"] = _crpg_slider_row(body, "vignette", "Vignette", 0.0, 0.85, 0.01, float(s.get("painterly_vignette", 0.42)),
		"Vignette 0–0.85: how dark the edges get (default 0.42).")
	settings_painterly_state_lbl = KQUi.label(_painterly_state_text(s), 11.2, _painterly_state_color(s), true)
	settings_painterly_state_lbl.name = "PainterlyState"
	body.add_child(settings_painterly_state_lbl)

	# ---- display + effect toggles (compact 3×2 grid; low tier forces all off but keeps preferences)
	var ehead := KQUi.hbox(7)
	ehead.add_child(KQUi.label("◆", 9, Color("#ffd15a"), false))
	ehead.add_child(KQUi.label("Display & effects", 15, Color("#ffe2c2"), false, true, true))
	ehead.add_child(KQUi.ornament_rule(true, 1.5))
	body.add_child(ehead)
	body.add_child(KQUi.label("Toggles work on High / Medium / Epic; Low forces Glow / SSAO / shadows / particles and the painterly filter off (buttons keep your preferences; switch back to a higher preset to restore).", 11.0, KQUi.C_MUTED, true))
	var grid := GridContainer.new()
	grid.name = "SettingsToggleGrid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	grid.add_child(_crpg_toggle_btn("Fullscreen", bool(s.get("fullscreen", false)), func(): _crpg_toggle_setting("fullscreen")))
	grid.add_child(_crpg_toggle_btn("V-Sync", bool(s.get("vsync", true)), func(): _crpg_toggle_setting("vsync")))
	grid.add_child(_crpg_toggle_btn("Glow", bool(s.get("glow", true)), func(): _crpg_toggle_setting("glow")))
	grid.add_child(_crpg_toggle_btn("SSAO", bool(s.get("ssao", true)), func(): _crpg_toggle_setting("ssao")))
	grid.add_child(_crpg_toggle_btn("Shadows", bool(s.get("shadows", true)), func(): _crpg_toggle_setting("shadows")))
	grid.add_child(_crpg_toggle_btn("GPU Particles", bool(s.get("particles", true)), func(): _crpg_toggle_setting("particles")))
	settings_cur_lbl = KQUi.label(_settings_summary_text(s), 11.2, Color("#a9d7ff"), true)
	settings_cur_lbl.name = "SettingsCurrentSummary"
	body.add_child(settings_cur_lbl)

	# ---- footer
	var foot: HBoxContainer = m.footer
	foot.add_child(KQUi.label("Settings save automatically · change them here or via Quality in the top bar any time", 11.5, KQUi.C_MUTED, false))
	foot.add_child(KQUi.spacer(true))
	var reset_b := KQUi.button("Restore defaults", false, true, true)
	reset_b.pressed.connect(func():
		save["settings"] = _default_save()["settings"]
		_apply_settings(true)
		show_settings_modal())
	foot.add_child(reset_b)
	var done_b := KQUi.button("Done", true, true, false)
	done_b.pressed.connect(func():
		settings_open = false
		_modal_close())
	foot.add_child(done_b)

# ============================================================ campaign screen (5 stages)
func _stage_progress(idx: int) -> int:
	var stage: Dictionary = DataStore.campaign()[idx]
	var mq: Array = save.get("mastered_questions", [])
	var n: int = 0
	for tid in stage.get("threads", []):
		if mq.has(str(tid)):
			n += 1
	return n

func _next_thread_for_stage(idx: int) -> int:
	var stage: Dictionary = DataStore.campaign()[idx]
	var th: Array = stage.get("threads", [])
	var mq: Array = save.get("mastered_questions", [])
	for j in range(th.size()):
		if not mq.has(str(th[j])):
			return j
	return 0

func _enter_stage(idx: int, thread_idx: int = -1, fresh: bool = false) -> void:
	active_stage_idx = clampi(idx, 0, DataStore.campaign().size() - 1)
	var stage: Dictionary = DataStore.campaign()[active_stage_idx]
	var threads: Array = _stage_threads(stage)
	if thread_idx < 0:
		thread_idx = _next_thread_for_stage(active_stage_idx)
	studio_thread_idx = clampi(thread_idx, 0, maxi(0, threads.size() - 1))
	var d: Dictionary = save.get("studio_draft", {})
	var default_mode: String = str(stage.get("defaultMode", "Reply"))
	if fresh:
		studio_text = ""
		studio_mode = default_mode
	elif int(d.get("stage", -1)) == active_stage_idx and int(d.get("thread", -1)) == studio_thread_idx:
		studio_text = str(d.get("text", ""))
		var dm: String = str(d.get("mode", ""))
		studio_mode = dm if dm != "" else default_mode
	else:
		studio_text = ""
		studio_mode = default_mode
	var modes: Array = stage.get("modes", [])
	if not modes.is_empty() and not modes.has(studio_mode):
		studio_mode = default_mode
	d["stage"] = active_stage_idx
	d["thread"] = studio_thread_idx
	d["text"] = studio_text
	d["mode"] = studio_mode
	save["studio_draft"] = d
	write_save()
	show_screen("studio", {"stage": active_stage_idx, "thread": studio_thread_idx, "fresh": false, "_prepared": true})

func _build_campaign() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_host.add_child(root)

	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_theme_constant_override("margin_left", 22)
	mc.add_theme_constant_override("margin_right", 22)
	mc.add_theme_constant_override("margin_top", 76)
	mc.add_theme_constant_override("margin_bottom", 14)
	root.add_child(mc)
	var v := KQUi.vbox(10)
	mc.add_child(v)
	var camp: Array = DataStore.campaign()
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))

	# ---- persona strip (visible values + progress) ----
	var strip := PanelContainer.new()
	var strip_sb := KQUi.style_flat(Color(0.032, 0.048, 0.082, 0.88), 16, 16.0, 11.0, Color(1, 0.82, 0.52, 0.20), 1)
	strip_sb.border_width_top = 2
	strip_sb.border_color = Color(1, 0.82, 0.52, 0.34)
	KQUi.shadow(strip_sb, Color(0, 0, 0, 0.30), 10, Vector2(0, 4))
	strip.add_theme_stylebox_override("panel", strip_sb)
	v.add_child(strip)
	var sh := KQUi.hbox(14)
	strip.add_child(sh)
	var av_box := PanelContainer.new()
	var av_sb := KQUi.style_flat(Color(1, 0.55, 0.25, 0.20), 35, 3.0, 3.0, Color(1, 0.78, 0.48, 0.65), 2)
	av_box.add_theme_stylebox_override("panel", av_sb)
	av_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av_box.add_child(_avatar_tex(str(save.get("avatar", "user_op")), 64))
	sh.add_child(av_box)
	var nv := KQUi.vbox(2)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(nv)
	var nh := KQUi.hbox(8)
	nh.add_child(KQUi.label(str(save.user), 21, KQUi.C_TEXT, false, true, true))
	var lvp := KQUi.pill("Lv.%d · %s" % [int(lv.idx), str(lv.title)], KQUi.C_GOLD, Color(1, 0.78, 0.3, 0.12), 11)
	lvp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nh.add_child(lvp)
	nv.add_child(nh)
	nv.add_child(KQUi.label("Virtual persona · ginger-cat writer new to Reddit · 5 community gates", 12, KQUi.C_MUTED, false))
	var tag_row := KQUi.hbox(6)
	tag_row.add_child(KQUi.pill("5 stages", Color("#e7ddcf"), Color(1, 1, 1, 0.06), 10))
	tag_row.add_child(KQUi.pill("12 badges", Color("#e7ddcf"), Color(1, 1, 1, 0.06), 10))
	tag_row.add_child(KQUi.pill("%d word cards" % save.word_cards.size(), Color("#e7ddcf"), Color(1, 1, 1, 0.06), 10))
	nv.add_child(tag_row)

	var vsep := ColorRect.new()
	vsep.color = Color(1, 1, 1, 0.09)
	vsep.custom_minimum_size = Vector2(1, 56)
	vsep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sh.add_child(vsep)

	# stat blocks
	var next_karma_txt: String = "Max level" if int(lv.next) < 0 else "%d / %d" % [int(save.karma), int(lv.next)]
	sh.add_child(_strip_stat("KARMA", str(int(save.karma)), next_karma_txt, KQUi.C_ORANGE_LIGHT, _level_frac()))
	sh.add_child(_strip_stat("Completion", "%d / 5" % _mastered_count(), "%d / 20 mastered" % save.get("mastered_questions", []).size(), KQUi.C_GREEN, float(_mastered_count()) / 5.0))
	sh.add_child(_strip_stat("Avg best score", str(_avg_best()) if _avg_best() > 0 else "—", "top %d" % _max_best_score(), KQUi.C_GOLD, float(_avg_best()) / 100.0))
	sh.add_child(_strip_stat("STREAK", "%d days" % int(save.get("streak", 0)), "best %d days · wrote today" % int(save.get("best_streak", 0)), KQUi.C_BLUE, clampf(float(save.streak) / 3.0, 0.0, 1.0)))

	var btn_v := KQUi.vbox(6)
	btn_v.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_child(btn_v)
	var next_idx: int = _next_stage_to_play()
	var go_b := KQUi.button(("Keep writing →" if int(save.stats.submissions) > 0 else "Start stage 1 →") if next_idx >= 0 else "All mastered ✓", true if next_idx >= 0 else false, false)
	go_b.disabled = next_idx < 0
	if next_idx >= 0:
		go_b.pressed.connect(func(): _enter_stage(next_idx, _next_thread_for_stage(next_idx), false))
	btn_v.add_child(go_b)
	var small_row := KQUi.hbox(4)
	var per_b := KQUi.link_button("Persona", 12.5, KQUi.C_MUTED)
	per_b.pressed.connect(show_persona_modal)
	small_row.add_child(per_b)
	small_row.add_child(KQUi.label("·", 12, KQUi.C_DIM, false))
	var tut_b := KQUi.link_button("4-step guide", 12.5, KQUi.C_MUTED)
	tut_b.pressed.connect(show_tutorial)
	small_row.add_child(tut_b)
	btn_v.add_child(small_row)

	# ---- 3D map viewport area (transparent; portals render behind UI) ----
	var map_area := Control.new()
	map_area.custom_minimum_size = Vector2(0, 260)
	map_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(map_area)

	var map_tag := KQUi.panel(Color(0.028, 0.043, 0.075, 0.80), 13, 13.0, 8.0, Color(1, 0.82, 0.52, 0.22), 1)
	map_tag.offset_left = 0.0
	map_tag.offset_top = 4.0
	map_tag.offset_right = 340.0
	map_tag.offset_bottom = 74.0
	map_area.add_child(map_tag)
	var mtv := KQUi.vbox(1)
	map_tag.add_child(mtv)
	mtv.add_child(KQUi.label("◆ THE PAINTED FIVE GATES", 12.5, KQUi.C_ORANGE_LIGHT, false, true))
	mtv.add_child(KQUi.label("Five gate landmarks ring the compass plaza and the tidal harbour; move the mouse to turn the diorama slightly.", 11.5, KQUi.C_MUTED, true))

	var legend := KQUi.panel(Color(0.028, 0.043, 0.075, 0.80), 13, 13.0, 8.0, Color(1, 0.82, 0.52, 0.22), 1)
	legend.anchor_left = 1.0
	legend.anchor_right = 1.0
	legend.offset_left = -338.0
	legend.offset_right = 0.0
	legend.offset_top = 4.0
	legend.offset_bottom = 72.0
	map_area.add_child(legend)
	var lgv := KQUi.vbox(4)
	legend.add_child(lgv)
	lgv.add_child(KQUi.label("Legend & shortcuts", 11.5, KQUi.C_DIM, false, true))
	var lgr := KQUi.hbox(10)
	for item in [["● Open / in progress", KQUi.C_ORANGE_LIGHT], ["● Mastered", KQUi.C_GREEN], ["● Locked", Color("#7a8496")]]:
		lgr.add_child(KQUi.label(str(item[0]), 11.5, item[1], false))
	lgv.add_child(lgr)

	# ---- 5 stage cards ----
	var row := KQUi.hbox(10)
	v.add_child(row)
	for i in range(camp.size()):
		row.add_child(_stage_card(i, camp[i]))

func _max_best_score() -> int:
	var m: int = 0
	for i in range(5):
		m = maxi(m, int(_stage_rec(i).get("best", 0)))
	return m

func _strip_stat(caption: String, value: String, sub: String, accent: Color, frac: float) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := KQUi.style_flat(Color(1, 1, 1, 0.038), 12, 12.0, 8.0, Color(accent.r, accent.g, accent.b, 0.20), 1)
	sb.border_width_top = 2
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(146, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := KQUi.vbox(1)
	p.add_child(v)
	v.add_child(KQUi.label(caption, 10, KQUi.C_MUTED, false, true))
	v.add_child(KQUi.label(value, 21, accent, false, true, true))
	var sl := KQUi.label(sub, 10.5, KQUi.C_MUTED, false)
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(sl)
	v.add_child(KQUi.progress(clampf(frac, 0.0, 1.0) * 100.0, 100.0, accent, 4.0))
	return p

func _stage_card(i: int, st: Dictionary) -> PanelContainer:
	var sub: Dictionary = DataStore.get_sub(str(st.get("id", "")))
	var accent: Color = _sub_color(str(st.get("id", "")))
	var rec: Dictionary = _stage_rec(i)
	var unlocked: bool = _stage_unlocked(st)
	var mastered: bool = bool(rec.get("mastered", false))
	var attempts: int = int(rec.get("attempts", 0))
	var best: int = int(rec.get("best", 0))
	var progress: int = _stage_progress(i)
	var border_n: Color = Color(accent.r, accent.g, accent.b, 0.55) if unlocked else Color(1, 1, 1, 0.09)
	var sb := KQUi.style_flat(Color(0.042, 0.058, 0.095, 0.91), 16, 13.0, 11.0, border_n, 1)
	sb.border_width_top = 3
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.80) if unlocked else Color(1, 1, 1, 0.12)
	if unlocked:
		sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.22)
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 4)
	else:
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 252)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	if not unlocked:
		p.modulate = Color(0.80, 0.84, 0.92, 0.90)
	var v := KQUi.vbox(5)
	p.add_child(v)

	var top := KQUi.hbox(7)
	v.add_child(top)
	top.add_child(KQUi.badge_dot(str(i + 1), accent if unlocked else Color("#586174"), 30, 13))
	top.add_child(KQUi.spacer(true))
	if not unlocked:
		top.add_child(KQUi.pill("Needs %d Karma" % int(st.get("unlockAt", 0)), Color("#9aa5b8"), Color(1, 1, 1, 0.06), 10))
	elif mastered:
		top.add_child(KQUi.pill("Mastered", KQUi.C_GREEN, Color(0.3, 0.83, 0.6, 0.14), 10))
	elif attempts > 0:
		top.add_child(KQUi.pill("In progress", KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.15), 10))
	else:
		top.add_child(KQUi.pill("Open", accent, Color(accent.r, accent.g, accent.b, 0.16), 10))

	v.add_child(KQUi.label(str(st.get("name", "")), 17, KQUi.C_TEXT if unlocked else Color("#a6afbf"), false, true, true))
	var tag := KQUi.label(str(st.get("tagline", "")), 11.5, KQUi.C_MUTED, true)
	tag.custom_minimum_size.y = 31
	if not unlocked:
		tag.modulate = Color(1, 1, 1, 0.65)
	v.add_child(tag)

	var th: Array = st.get("threads", [])
	for k in range(mini(2, th.size())):
		var post: Dictionary = DataStore.get_post(str(th[k]))
		var tl := KQUi.label("›  " + _clip(str(post.get("title", "")), 39), 11, Color("#98a4b8"), false)
		tl.clip_text = true
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if not unlocked:
			tl.modulate = Color(1, 1, 1, 0.55)
		v.add_child(tl)
	v.add_child(KQUi.spacer(false))
	v.add_child(KQUi.ornament_rule(true, 1.2))

	var pr := KQUi.hbox(7)
	pr.add_child(KQUi.label("%d/4 mastered" % progress, 11, KQUi.C_MUTED, false))
	var bar := KQUi.progress(float(progress), 4.0, accent if unlocked else Color("#5c6678"), 5.0)
	pr.add_child(bar)
	v.add_child(pr)

	var sr := KQUi.hbox(6)
	sr.add_child(KQUi.label("Best %s" % ((str(best) + " pts") if best > 0 else "—"), 12.5, accent if unlocked else KQUi.C_DIM, false, true))
	sr.add_child(KQUi.spacer(true))
	sr.add_child(KQUi.label("%d submissions" % attempts, 10.5, KQUi.C_DIM, false))
	v.add_child(sr)

	var br := KQUi.hbox(6)
	var start_b := KQUi.button("Start stage" if attempts == 0 else ("Practice again" if mastered else "Keep writing"), unlocked, true)
	start_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if unlocked:
		start_b.pressed.connect(func(): _on_stage_start(i))
	else:
		start_b.text = "Locked"
		start_b.disabled = true
	br.add_child(start_b)
	var rules_b := KQUi.button("Rules", false, true, true)
	rules_b.pressed.connect(func(): show_stage_modal(i))
	br.add_child(rules_b)
	v.add_child(br)
	if unlocked:
		KQUi.hover_lift(p, border_n, Color(accent.r, accent.g, accent.b, 0.95), sb, 1.035)
	return p

func _on_stage_start(idx: int) -> void:
	var st: Dictionary = DataStore.campaign()[idx]
	if not _stage_unlocked(st):
		show_toast("%d more Karma to unlock %s." % [maxi(0, int(st.get("unlockAt", 0)) - int(save.karma)), str(st.get("name", ""))])
		return
	_enter_stage(idx, _next_thread_for_stage(idx), false)

func show_stage_modal(idx: int) -> void:
	var st: Dictionary = DataStore.campaign()[idx]
	var sub: Dictionary = DataStore.get_sub(str(st.get("id", "")))
	var accent: Color = _sub_color(str(st.get("id", "")))
	var m: Dictionary = _modal_begin("%s · Stage %d" % [str(st.get("name", "")), idx + 1], 720.0, 560.0, "STAGE RULES")
	var body: VBoxContainer = m.body
	body.add_child(KQUi.label(str(st.get("tagline", "")), 15, accent, true, true, true))
	body.add_child(KQUi.label(str(st.get("desc", "")), 13.5, KQUi.C_MUTED, true))
	var rules: Array = st.get("rules", [])
	if rules.is_empty():
		rules = sub.get("rules", [])
	if not rules.is_empty():
		body.add_child(KQUi.label("Community rules", 14, KQUi.C_TEXT, false, true))
		for r in rules:
			body.add_child(KQUi.label("• " + str(r), 13, Color("#cfd6e2"), true))
	var fa := KQUi.hbox(12)
	body.add_child(fa)
	var fv := KQUi.vbox(4)
	fv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fv.add_child(KQUi.label("Grading focus", 13.5, KQUi.C_GREEN, false, true))
	for f in sub.get("focus", []):
		fv.add_child(KQUi.label("✓ " + str(f), 12.5, Color("#cfe8dd"), true))
	fa.add_child(fv)
	var av := KQUi.vbox(4)
	av.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av.add_child(KQUi.label("Avoid", 13.5, KQUi.C_RED, false, true))
	for a in sub.get("avoid", []):
		av.add_child(KQUi.label("× " + str(a), 12.5, Color("#f3c1bd"), true))
	fa.add_child(av)
	var badge: Dictionary = DataStore.get_badge(str(st.get("badgeId", "")))
	if not badge.is_empty():
		body.add_child(KQUi.pill("Stage badge: %s — %s" % [str(badge.get("name", "")), str(badge.get("desc", ""))], KQUi.C_GOLD, Color(1, 0.78, 0.3, 0.10), 11))
	var tips: Array = st.get("tips", [])
	if not tips.is_empty():
		var tip_p := KQUi.panel(Color(1, 1, 1, 0.04), 11, 12.0, 9.0, KQUi.C_BORDER, 1)
		tip_p.add_child(KQUi.label("Tip: " + str(tips[0]), 12.5, KQUi.C_MUTED, true))
		body.add_child(tip_p)
	var footer: HBoxContainer = m.footer
	var unlocked: bool = _stage_unlocked(st)
	var start_b := KQUi.button("Start writing →" if unlocked else "Unlocks at %d Karma" % int(st.get("unlockAt", 0)), true if unlocked else false)
	start_b.disabled = not unlocked
	if unlocked:
		start_b.pressed.connect(func():
			_modal_close()
			_enter_stage(idx, _next_thread_for_stage(idx), false)
		)
	footer.add_child(start_b)
	var close_b := KQUi.button("Close", false)
	close_b.pressed.connect(_modal_close)
	footer.add_child(close_b)

# ============================================================ studio screen
func _build_studio(arg: Dictionary) -> void:
	var camp: Array = DataStore.campaign()
	if not bool(arg.get("_prepared", false)):
		var idx: int = clampi(int(arg.get("stage", active_stage_idx)), 0, camp.size() - 1)
		active_stage_idx = idx
		var st0: Dictionary = camp[idx]
		var th0: Array = _stage_threads(st0)
		var d: Dictionary = save.get("studio_draft", {})
		var want_thread: int = int(arg.get("thread", studio_thread_idx))
		var fresh: bool = bool(arg.get("fresh", false))
		if fresh or int(d.get("stage", -1)) != active_stage_idx:
			studio_thread_idx = clampi(want_thread, 0, maxi(0, th0.size() - 1))
			studio_text = ""
			studio_mode = str(st0.get("defaultMode", "Reply"))
		else:
			studio_thread_idx = clampi(want_thread, 0, maxi(0, th0.size() - 1))
			studio_text = str(d.get("text", ""))
			var dm: String = str(d.get("mode", ""))
			studio_mode = dm if dm != "" else str(st0.get("defaultMode", "Reply"))
		var modes0: Array = st0.get("modes", [])
		if not modes0.is_empty() and not modes0.has(studio_mode):
			studio_mode = str(st0.get("defaultMode", "Reply"))
	var stage: Dictionary = camp[active_stage_idx]
	var threads: Array = _stage_threads(stage)
	if threads.is_empty():
		var msg := KQUi.label("No question data.", 16, KQUi.C_MUTED, true)
		screen_host.add_child(msg)
		return
	studio_thread_idx = clampi(studio_thread_idx, 0, threads.size() - 1)
	var post: Dictionary = threads[studio_thread_idx]
	var sub_id: String = str(post.get("sub", stage.get("id", "")))
	var sub: Dictionary = DataStore.get_sub(sub_id)
	var accent: Color = _sub_color(sub_id)
	var rubric: String = str(sub.get("rubric", "general"))
	var modes: Array = stage.get("modes", [])
	if modes.is_empty():
		modes = [str(stage.get("defaultMode", "Reply"))]
	if not modes.has(studio_mode):
		studio_mode = str(modes[0])

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_host.add_child(root)
	var shade := _gradient_rect(Color(0.015, 0.025, 0.048, 0.90), Color(0.018, 0.03, 0.056, 0.58), Color(0.02, 0.03, 0.05, 0.16))
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.offset_top = 63.0
	root.add_child(shade)

	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_theme_constant_override("margin_left", 20)
	mc.add_theme_constant_override("margin_right", 20)
	mc.add_theme_constant_override("margin_top", 74)
	mc.add_theme_constant_override("margin_bottom", 12)
	root.add_child(mc)
	var v := KQUi.vbox(9)
	mc.add_child(v)

	# top bar
	var top := KQUi.hbox(9)
	v.add_child(top)
	var back := KQUi.link_button("← Back to Campaign", 13.5, KQUi.C_MUTED)
	back.pressed.connect(func():
		_save_studio_draft()
		show_screen("campaign")
	)
	top.add_child(back)
	top.add_child(KQUi.pill("Stage %d · %s" % [active_stage_idx + 1, str(stage.get("short", stage.get("name", "")))], accent, Color(accent.r, accent.g, accent.b, 0.13), 11))
	top.add_child(KQUi.pill("Question %d / %d" % [studio_thread_idx + 1, threads.size()], Color("#e7ddcf"), Color(1, 1, 1, 0.055), 11))
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("Writing mode", 12, KQUi.C_DIM, false))
	var mode_opt: OptionButton = KQUi.option_button(modes, modes.find(studio_mode))
	mode_opt.custom_minimum_size.x = 152
	mode_opt.item_selected.connect(func(idx_m: int):
		studio_mode = str(modes[idx_m])
		_save_studio_draft()
		_refresh_editor_stats()
		show_toast("Switched to mode: " + studio_mode)
	)
	top.add_child(mode_opt)
	var switch_b := KQUi.button("Next question ↻", false, true)
	switch_b.pressed.connect(_switch_studio_thread)
	top.add_child(switch_b)
	var tut_b := KQUi.button("4-step guide", false, true, true)
	tut_b.pressed.connect(show_tutorial)
	top.add_child(tut_b)

	# ---------------- R13: inner-voice commentary strip (live hints; does not touch the grader) ----------------
	var voice_strip := KQPaperPanel.new()
	voice_strip.setup("dark", 14.0, 9.0)
	voice_strip.set_meta("v4_skip_subtree", true)
	voice_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(voice_strip)
	studio_commentary_root = voice_strip
	var vs_h := KQUi.hbox(10)
	vs_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	voice_strip.add_child(vs_h)
	var vs_head := KQUi.vbox(0)
	vs_head.custom_minimum_size.x = 142
	vs_head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vs_head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vs_h.add_child(vs_head)
	var vs_title_row := KQUi.hbox(6)
	vs_head.add_child(vs_title_row)
	vs_title_row.add_child(KQUi.label("Inner voices", 15, KQUiV4.C_PAPER_LIGHT, false, true))
	vs_title_row.add_child(KQUi.label("INNER VOICES", 9, Color(0.95, 0.90, 0.82, 0.50), false))
	studio_commentary_count_lbl = KQUi.label("Live notes · 0", 10.5, Color("#b8a48c"), false)
	vs_head.add_child(studio_commentary_count_lbl)
	studio_commentary_box = KQUi.hbox(8)
	studio_commentary_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vs_h.add_child(studio_commentary_box)

	var body := KQUi.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	# ---------------- left: editor (dark walnut frame holding a parchment manuscript sheet) ----------------
	var left_frame := PanelContainer.new()
	var lfsb := KQUi.style_flat(Color(0.070, 0.052, 0.038, 0.96), 18, 13.0, 12.0, Color(1, 0.82, 0.52, 0.42), 1)
	lfsb.border_width_top = 2
	lfsb.border_color = Color(1, 0.82, 0.52, 0.58)
	KQUi.shadow(lfsb, Color(0, 0, 0, 0.42), 14, Vector2(0, 6))
	left_frame.add_theme_stylebox_override("panel", lfsb)
	left_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left_frame)
	var lv := KQUi.vbox(8)
	left_frame.add_child(lv)
	var lhead := KQUi.hbox(8)
	lv.add_child(lhead)
	lhead.add_child(KQUi.label("◆ Writing Studio", 16, Color("#ffe0b8"), false, true, true))
	lhead.add_child(KQUi.pill("English reply", KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.18), 10))
	lhead.add_child(KQUi.spacer(true))
	lhead.add_child(KQUi.label("Goal 100–130 words · 20 words minimum to submit", 12, Color("#b8a48c"), false))
	prompt_lbl = KQUi.label(str(post.get("title", "")), 16, Color("#f7ead8"), true, true, true)
	lv.add_child(prompt_lbl)
	var sheet := PanelContainer.new()
	var sheet_sb := KQUi.style_flat(Color("#d9c5a0"), 12, 3.0, 3.0, Color("#8a6636"), 1)
	KQUi.shadow(sheet_sb, Color(0, 0, 0, 0.50), 14, Vector2(0, 6))
	sheet.add_theme_stylebox_override("panel", sheet_sb)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sheet)
	var editor: TextEdit = KQUi.text_edit(studio_text, Vector2(0, 110))
	editor.placeholder_text = "Write your reply in English…  Tip: claim first, then evidence, then a one-line takeaway."
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.text_changed.connect(_on_editor_changed)
	editor_ref = editor
	sheet.add_child(editor)

	var bottom := KQUi.hbox(9)
	lv.add_child(bottom)
	word_lbl = KQUi.label("0 / 100 words", 14, Color("#ffcf87"), false, true)
	word_lbl.custom_minimum_size.x = 108
	bottom.add_child(word_lbl)
	word_bar = KQUi.progress(0.0, 100.0, KQUi.C_ORANGE, 7.0)
	word_bar.custom_minimum_size = Vector2(150, 8)
	word_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	bottom.add_child(word_bar)
	bottom.add_child(KQUi.spacer(true))
	studio_meta_lbl = KQUi.label("Drafts auto-save", 11.5, Color("#b8a48c"), false)
	bottom.add_child(studio_meta_lbl)
	var clear_b := KQUi.button("Clear", false, true, true)
	clear_b.pressed.connect(_clear_editor)
	bottom.add_child(clear_b)
	var submit_b := KQUi.button("Submit for a score →", true)
	submit_b.custom_minimum_size = Vector2(176, 42)
	submit_b.add_theme_font_size_override("font_size", 14)
	submit_b.pressed.connect(_submit_studio)
	bottom.add_child(submit_b)

	anad_lbl = KQUi.label("ANAD reference: median 366 words / 17.7 sentences · this stage's goal: 100–130 words", 11.5, Color("#b8a48c"), true)
	lv.add_child(anad_lbl)

	# ---------------- right: prompt / rubric / scaffolds / phrase bank ----------------
	var right_sc := ScrollContainer.new()
	right_sc.custom_minimum_size = Vector2(436, 0)
	right_sc.size_flags_horizontal = Control.SIZE_FILL
	right_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(right_sc)
	var rv := KQUi.vbox(9)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.custom_minimum_size.x = 10
	right_sc.add_child(rv)

	# post preview card
	var post_p := KQUi.panel(Color(0.030, 0.044, 0.076, 0.94), 14, 14.0, 11.0, Color(1, 0.82, 0.52, 0.24), 1)
	rv.add_child(post_p)
	var pv := KQUi.vbox(5)
	post_p.add_child(pv)
	var pr_top := KQUi.hbox(7)
	pr_top.add_child(KQUi.pill(str(sub.get("name", sub_id)), accent, Color(accent.r, accent.g, accent.b, 0.13), 10))
	pr_top.add_child(KQUi.label("Thread · %s" % str(post.get("flair", "Discussion")), 11.5, KQUi.C_MUTED, false))
	pr_top.add_child(KQUi.spacer(true))
	pr_top.add_child(KQUi.label("▲ %d" % int(post.get("score", 0)), 11.5, KQUi.C_ORANGE_LIGHT, false, true))
	pv.add_child(pr_top)
	pv.add_child(KQUi.label(str(post.get("title", "")), 15, KQUi.C_TEXT, true, true))
	var body_arr: Array = post.get("body", [])
	for k in range(mini(2, body_arr.size())):
		var bl := KQUi.label(str(body_arr[k]), 12, KQUi.C_MUTED, true)
		pv.add_child(bl)
	var pf := KQUi.hbox(8)
	var author_id: String = str(post.get("author", ""))
	var authors: Dictionary = DataStore.authors()
	var author_name: String = str(authors.get(author_id, {}).get("name", author_id))
	pf.add_child(KQUi.label("u/%s · %s h ago" % [author_name, str(post.get("hours", post.get("time", "")))], 11, KQUi.C_DIM, false))
	pf.add_child(KQUi.spacer(true))
	var full_b := KQUi.link_button("Open thread & comments →", 12, accent)
	full_b.pressed.connect(func(): show_post_modal(str(post.get("id", ""))))
	pf.add_child(full_b)
	pv.add_child(pf)
	# R14: read-post thread clue hint (first read unlocks the gate's thread clue)
	var studio_thread_clue: Dictionary = _thread_clue_for_stage_idx(active_stage_idx)
	if not studio_thread_clue.is_empty():
		var th_found: bool = RpgSystem.has_clue(save, str(studio_thread_clue.get("id", "")))
		studio_post_clue_lbl = KQUi.label(("✓ Reading clue found · \"%s\"" % str(studio_thread_clue.get("title", ""))) if th_found else "◇ Open the thread to find this gate's reading clue (first time +8 XP)", 11.0, Color("#7fe3b0") if th_found else Color("#ffcf87"), true)
		pv.add_child(studio_post_clue_lbl)

	# rubric card
	var rub_p := KQUi.panel(Color(0.030, 0.044, 0.076, 0.94), 14, 14.0, 11.0, Color(1, 0.82, 0.52, 0.20), 1)
	rv.add_child(rub_p)
	var rub_v := KQUi.vbox(4)
	rub_p.add_child(rub_v)
	rub_v.add_child(KQUi.label("GRADING FOCUS · RUBRIC", 12, KQUi.C_ORANGE_LIGHT, false, true))
	var rs: String = _text_of(sub.get("ruleSummary", sub.get("tagline", "")))
	if rs != "":
		rub_v.add_child(KQUi.label(rs, 12, KQUi.C_MUTED, true))
	for f in sub.get("focus", []):
		rub_v.add_child(KQUi.label("✓ " + str(f), 12, Color("#cfe8dd"), true))
	if not sub.get("avoid", []).is_empty():
		var avoid_parts: Array = []
		for av in sub.get("avoid", []):
			avoid_parts.append(str(av))
		rub_v.add_child(KQUi.label("Avoid: " + ", ".join(PackedStringArray(avoid_parts)), 11.5, Color("#e7b1ac"), true))

	# scaffolds
	var sc_data: Array = sub.get("scaffold", [])
	if not sc_data.is_empty():
		var sc_p := KQUi.panel(Color(0.030, 0.044, 0.076, 0.94), 14, 14.0, 11.0, Color(1, 0.82, 0.52, 0.20), 1)
		rv.add_child(sc_p)
		var scv := KQUi.vbox(6)
		sc_p.add_child(scv)
		scv.add_child(KQUi.label("1-2-3 templates · click to insert at the cursor", 12, KQUi.C_ORANGE_LIGHT, false, true))
		var shown_sc: int = 0
		for sc in sc_data:
			if shown_sc >= 4:
				break
			shown_sc += 1
			var rowp := KQUi.panel(Color(1, 1, 1, 0.035), 10, 10.0, 7.0, Color(1, 1, 1, 0.06), 1)
			scv.add_child(rowp)
			var srow := KQUi.hbox(8)
			rowp.add_child(srow)
			var stv := KQUi.vbox(1)
			stv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			srow.add_child(stv)
			stv.add_child(KQUi.label("%s · %s" % [str(sc.get("label", "Template")), str(sc.get("zh", ""))], 12.5, KQUi.C_TEXT, false, true))
			var hint: String = str(sc.get("hint", sc.get("ex", "")))
			if hint != "":
				stv.add_child(KQUi.label(hint, 11.5, KQUi.C_MUTED, true))
			var ins_text: String = str(sc.get("insert", sc.get("ex", "")))
			var ins_b := KQUi.button("Insert", false, true, true)
			ins_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ins_b.pressed.connect(_insert_text.bind(ins_text))
			srow.add_child(ins_b)

	# phrase bank
	var pool: Dictionary = DataStore.upgrade_pool()
	var ups: Array = pool.get(rubric, pool.get("general", []))
	if not ups.is_empty():
		var up_p := KQUi.panel(Color(0.030, 0.044, 0.076, 0.94), 14, 14.0, 11.0, Color(1, 0.82, 0.52, 0.20), 1)
		rv.add_child(up_p)
		var upv := KQUi.vbox(6)
		up_p.add_child(upv)
		upv.add_child(KQUi.label("Upgrade phrases · click to insert (the first 2 after submitting become cards)", 12, KQUi.C_ORANGE_LIGHT, false, true))
		var flow := KQUi.hflow(6, 6)
		upv.add_child(flow)
		for k in range(mini(7, ups.size())):
			var up: Dictionary = ups[k]
			var phrase: String = str(up.get("phrase", ""))
			var ph_b := KQUi.button(phrase, false, true, true)
			ph_b.tooltip_text = "%s\n%s" % [str(up.get("zh", "")), str(up.get("ex", ""))]
			ph_b.pressed.connect(_insert_text.bind(phrase + " "))
			flow.add_child(ph_b)

	_refresh_editor_stats()

func _refresh_editor_stats() -> void:
	var words: int = KQGrader.word_count(studio_text)
	if word_lbl != null:
		if words >= 100 and words <= 130:
			word_lbl.text = "%d words · on target ✓" % words
			word_lbl.add_theme_color_override("font_color", Color("#58cfae"))
		elif words > 130:
			word_lbl.text = "%d / 100 words" % words
			word_lbl.add_theme_color_override("font_color", KQUiV4.C_OCHRE_LIGHT)
		else:
			word_lbl.text = "%d / 100 words" % words
			word_lbl.add_theme_color_override("font_color", KQUiV4.C_OCHRE_LIGHT)
	if word_bar != null:
		word_bar.value = clampf(float(words) / 100.0 * 100.0, 0.0, 100.0)
		var col: Color = Color("#58cfae") if words >= 100 else KQUiV4.C_OCHRE_LIGHT
		word_bar.add_theme_stylebox_override("fill", KQUi.style_flat(col, 4, 0.0, 0.0))
	if anad_lbl != null:
		if words == 0:
			anad_lbl.text = "ANAD reference: median 366 words / 17.7 sentences · this stage's goal: 100–130 words"
			anad_lbl.add_theme_color_override("font_color", KQUiV4.C_DIM)
		else:
			var sents: Array = KQGrader.split_sentences(studio_text)
			var ns: int = sents.size()
			var avg: float = float(words) / float(maxi(1, ns))
			var pctl: int = int(round(KQGrader.anad_percentile("sent", float(ns))))
			anad_lbl.text = "ANAD calibration: %d words / %d sentences now · %.1f words per sentence · sentence percentile P%d (median 17.7 sentences)" % [words, ns, avg, pctl]
			anad_lbl.add_theme_color_override("font_color", Color("#a8a290"))
	_refresh_studio_commentary()

# ---- R13: live inner-voice commentary strip (2-4 short remarks, clue hints first) ----
func _refresh_studio_commentary() -> void:
	if current_screen != "studio" or studio_commentary_box == null or not is_instance_valid(studio_commentary_box):
		return
	var camp: Array = DataStore.campaign()
	if camp.is_empty():
		return
	var si: int = clampi(active_stage_idx, 0, camp.size() - 1)
	var stage: Dictionary = camp[si]
	var threads: Array = _stage_threads(stage)
	if threads.is_empty():
		return
	var ti: int = clampi(studio_thread_idx, 0, threads.size() - 1)
	var post: Dictionary = threads[ti]
	var stage_id: String = str(stage.get("id", ""))
	var sub_id: String = str(post.get("sub", stage_id))
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var content: Dictionary = ds.rpg_content if typeof(ds.rpg_content) == TYPE_DICTIONARY else {}
	if content.is_empty():
		return
	var variant: int = si * 10 + ti
	var keywords: Array = post.get("keywords", []) if typeof(post.get("keywords", [])) == TYPE_ARRAY else []
	var entries: Array = KQStudioCommentary.build(save, content, stage_id, sub_id, studio_mode, studio_text, keywords, variant)
	for ent in entries:
		if typeof(ent) != TYPE_DICTIONARY:
			continue
		var fresh: bool = false
		if str(ent.get("source", "")) == "clue":
			var ckey: String = str(ent.get("clue_key", ""))
			fresh = ckey != "" and not studio_commentary_clue_seen.has(ckey)
			if fresh:
				studio_commentary_clue_seen[ckey] = true
		ent["fresh"] = fresh
	studio_commentary_entries = entries
	var found: int = RpgSystem.clue_count(save, stage_id, content)
	var total: int = RpgSystem.clues_for_stage(stage_id, content).size()
	if studio_commentary_count_lbl != null:
		studio_commentary_count_lbl.text = "Live notes · %d · Clues %d/%d" % [entries.size(), found, total]
	_render_studio_commentary()

func _render_studio_commentary() -> void:
	if studio_commentary_box == null or not is_instance_valid(studio_commentary_box):
		return
	KQUi.clear_children(studio_commentary_box)
	var vcols: Dictionary = KQUiV4.voice_colors()
	var bone: Color = KQUiV4.C_BONE
	var empty_draft: bool = studio_text.strip_edges() == ""
	for e in studio_commentary_entries:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var ent: Dictionary = e
		var vid: String = str(ent.get("voice", "evidence"))
		var col: Color = vcols.get(vid, Color("#6f8f9a"))
		var bright := Color(
			minf(1.0, col.r * 0.62 + bone.r * 0.38),
			minf(1.0, col.g * 0.62 + bone.g * 0.38),
			minf(1.0, col.b * 0.62 + bone.b * 0.38))
		var src: String = str(ent.get("source", "tip"))
		var fresh: bool = bool(ent.get("fresh", false))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.tooltip_text = "Inner voices · %s (live hints, never change the score)" % str(ent.get("voice_name", ""))
		var border_col: Color = Color(col.r, col.g, col.b, 0.38)
		var border_w: int = 1
		if src == "clue" and fresh:
			border_col = Color("#ffcf87")
			border_w = 2
		elif src == "clue":
			border_col = Color(col.r, col.g, col.b, 0.66)
		elif src == "check":
			border_col = Color(col.r, col.g, col.b, 0.58)
		var sb := KQUi.style_flat(Color(col.r * 0.16 + 0.055, col.g * 0.16 + 0.070, col.b * 0.16 + 0.070, 0.94), 5, 8.0, 6.0, border_col, border_w)
		sb.border_width_left = 4
		card.add_theme_stylebox_override("panel", sb)
		studio_commentary_box.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 5)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ch)
		var dot := KQUi.label("◆", 9, col)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(dot)
		var name_lbl := KQUi.label(str(ent.get("voice_name", vid)), 12, bright, false, true)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(name_lbl)
		var tag_txt: String = ""
		var tag_col: Color = Color("#b8a48c")
		if src == "clue":
			var ctitle: String = str(ent.get("clue_title", ""))
			tag_txt = ("✦ New clue · \"%s\"" % ctitle) if fresh else ("Clue · \"%s\"" % ctitle)
			tag_col = Color("#ffcf87") if fresh else Color("#e7c27a")
		elif src == "check":
			tag_txt = "Live notes"
			tag_col = Color("#d8ccb6")
			if str(ent.get("thought_bonus", "")) == "breath_punctuation":
				tag_txt = "Thought · Structure early"
				tag_col = Color("#ffcf87")
		else:
			tag_txt = "Opening hint" if empty_draft else "Next step"
			tag_col = Color("#b8a48c")
		var tag_lbl := KQUi.label(tag_txt, 10, tag_col, false)
		tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_lbl.clip_text = true
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(tag_lbl)
		var body_lbl := KQUi.label(str(ent.get("text", "")), 12, Color(0.95, 0.92, 0.86, 0.95), true)
		body_lbl.add_theme_constant_override("line_spacing", 1)
		body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(body_lbl)

func _on_editor_changed() -> void:
	if editor_ref == null:
		return
	studio_text = editor_ref.text
	studio_dirty = true
	studio_save_timer = 0.0
	_refresh_editor_stats()

func _save_studio_draft() -> void:
	if current_screen != "studio":
		return
	if editor_ref != null:
		studio_text = editor_ref.text
	studio_dirty = false
	studio_save_timer = 0.0
	var d: Dictionary = save.get("studio_draft", {})
	if int(d.get("stage", -1)) != active_stage_idx or int(d.get("thread", -1)) != studio_thread_idx:
		d = {"stage": active_stage_idx, "thread": studio_thread_idx, "text": studio_text, "mode": studio_mode}
	else:
		d["text"] = studio_text
		d["mode"] = studio_mode
	save["studio_draft"] = d
	write_save()
	if studio_meta_lbl != null:
		studio_meta_lbl.text = "Draft saved %s" % Time.get_time_string_from_system().substr(0, 5)

func _insert_text(insert: String) -> void:
	if editor_ref == null:
		return
	editor_ref.insert_text_at_caret(insert)
	editor_ref.grab_focus()
	_on_editor_changed()

func _clear_editor() -> void:
	if editor_ref == null:
		return
	editor_ref.text = ""
	_on_editor_changed()
	editor_ref.grab_focus()
	show_toast("Writing Studio cleared (drafts will auto-save shortly).")

func _switch_studio_thread() -> void:
	var th: Array = _stage_threads(DataStore.campaign()[active_stage_idx])
	if th.size() <= 1:
		return
	if editor_ref != null:
		studio_text = editor_ref.text
	studio_thread_idx = (studio_thread_idx + 1) % th.size()
	var d: Dictionary = save.get("studio_draft", {})
	d["stage"] = active_stage_idx
	d["thread"] = studio_thread_idx
	d["text"] = studio_text
	d["mode"] = studio_mode
	save["studio_draft"] = d
	write_save()
	show_screen("studio", {"stage": active_stage_idx, "thread": studio_thread_idx, "fresh": false, "_prepared": true, "keep_text": true})
	show_toast("Switched to question %d / %d; your draft is kept." % [studio_thread_idx + 1, th.size()])

# ============================================================ submit + grading + result
func _submit_studio() -> void:
	if editor_ref == null:
		return
	var text: String = editor_ref.text.strip_edges()
	var words: int = KQGrader.word_count(text)
	if words < 20:
		show_toast("Write at least 20 English words before submitting (goal 100+).")
		return
	var camp: Array = DataStore.campaign()
	var stage: Dictionary = camp[active_stage_idx]
	var threads: Array = _stage_threads(stage)
	if studio_thread_idx >= threads.size():
		studio_thread_idx = 0
	var post: Dictionary = threads[studio_thread_idx]
	var sub_id: String = str(post.get("sub", stage.get("id", "")))
	var keywords: Array = post.get("keywords", [])
	var ctx: Dictionary = {"keywords": keywords, "title": str(post.get("title", "")), "mode": studio_mode}
	var result: Dictionary = KQGrader.grade(sub_id, studio_mode, text, ctx)
	var score: int = int(result.get("score", 0))
	var idx: int = active_stage_idx
	var rec: Dictionary = _stage_rec(idx)
	var post_id: String = str(post.get("id", ""))
	var stage_id: String = str(stage.get("id", ""))
	var today: String = today_str()
	var was_stage_mastered: bool = bool(rec.get("mastered", false))
	var mq_before16: Array = save.get("mastered_questions", []) if typeof(save.get("mastered_questions", null)) == TYPE_ARRAY else []
	var was_question_mastered: bool = mq_before16.has(post_id)
	# R18: first-submit XP is per question too (questions 2-4 in a gate used to fall back to +5 after the gate's first attempt).
	var qp_before16: Dictionary = RpgSystem.question_progress(save, post_id)
	var first_attempt: bool = int(qp_before16.get("attempts", 0)) == 0
	rec["attempts"] = int(rec.get("attempts", 0)) + 1
	rec["best"] = maxi(int(rec.get("best", 0)), score)
	rec["last_text"] = text
	rec["last_words"] = words
	rec["last_score"] = score
	rec["last_mode"] = studio_mode
	rec["task_id"] = post_id
	rec["updated"] = today
	var fb: Array = []
	for it in result.get("issues", []):
		if fb.size() >= 5:
			break
		fb.append("%s → %s" % [str(it.get("excerpt", "")), str(it.get("suggestion", ""))])
	rec["last_feedback"] = fb
	if score >= 85:
		rec["mastered"] = true
		var mq: Array = save.get("mastered_questions", [])
		if not mq.has(post_id):
			mq.append(post_id)
		save["mastered_questions"] = mq
	save.stages[str(idx)] = rec
	# R18: +30 mastery XP is per question (first 85+ on each of the 20 questions); +5 rep stays per stage first mastery.
	var first_mastery_for_rep: bool = score >= 85 and not was_stage_mastered
	var first_mastery_for_xp: bool = score >= 85 and not was_question_mastered
	# R16: per-question casebook progress (attempts / best / read) persisted for all 20 questions.
	RpgSystem.record_question_progress(save, post_id, score, today)

	save["karma"] = int(save.get("karma", 0)) + int(result.get("karma", 0))
	# R17: stationery + thought coin bonus applies to submission feather rewards as well (Grader coins untouched)
	var rules16: Dictionary = _rpg_rules_dict()
	var content16: Dictionary = DataStore.rpg_content
	var sub_coin_base16: int = maxi(0, int(result.get("coins", 0)))
	var sub_coin_info16: Dictionary = RpgSystem.coin_reward_breakdown(save, sub_coin_base16, rules16, content16, true) if sub_coin_base16 > 0 else {}
	var sub_coin_total16: int = int(sub_coin_info16.get("total", sub_coin_base16)) if not sub_coin_info16.is_empty() else sub_coin_base16
	var sub_coin_bonus16: int = sub_coin_total16 - sub_coin_base16
	save["coins"] = int(save.get("coins", 0)) + sub_coin_total16
	result["coins_base"] = sub_coin_base16
	result["coins_total"] = sub_coin_total16
	result["coins_bonus"] = sub_coin_bonus16
	result["coins_note"] = str(sub_coin_info16.get("note", "")) if sub_coin_bonus16 > 0 else ""
	result["coins_item_bonus"] = int(sub_coin_info16.get("item_bonus", 0)) if sub_coin_bonus16 > 0 else 0
	save["xp"] = int(save.get("xp", 0)) + int(result.get("xp", 0))
	var stats: Dictionary = save.get("stats", {})
	stats["submissions"] = int(stats.get("submissions", 0)) + 1
	stats["total_words"] = int(stats.get("total_words", 0)) + words
	stats["sum_score"] = int(stats.get("sum_score", 0)) + score
	if bool(result.get("modWarning", false)):
		stats["warnings"] = int(stats.get("warnings", 0)) + 1
	save["stats"] = stats

	# streak (today was captured before progress bookkeeping)
	var last: String = str(save.get("last_day", ""))
	var first_today: bool = last != today
	if last != today:
		var yday: String = Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
		if last == yday:
			save["streak"] = int(save.get("streak", 0)) + 1
		else:
			save["streak"] = 1
		save["last_day"] = today
		save["best_streak"] = maxi(int(save.get("best_streak", 0)), int(save.get("streak", 0)))

	# collect word cards (first 2 upgrade phrases)
	var cards: Dictionary = save.get("word_cards", {})
	var added_cards: Array = []
	var up_arr: Array = result.get("upgrades", [])
	for k in range(mini(2, up_arr.size())):
		var up: Dictionary = up_arr[k]
		var ph: String = str(up.get("phrase", ""))
		if ph == "":
			continue
		var key: String = ph.to_lower()
		if cards.has(key):
			continue
		cards[key] = {"phrase": ph, "zh": str(up.get("zh", "")), "why": str(up.get("why", "")), "ex": str(up.get("ex", "")), "source": str(stage.get("name", "")), "added": today}
		added_cards.append(ph)
	save["word_cards"] = cards
	result["added_cards"] = added_cards

	save["first_mission_done"] = true
	save["tutorial_seen"] = true
	studio_text = text
	var d: Dictionary = save.get("studio_draft", {})
	d["stage"] = idx
	d["thread"] = studio_thread_idx
	d["text"] = text
	d["mode"] = studio_mode
	save["studio_draft"] = d
	var new_badges: Array = _check_badges()
	# ---- R16: full RPG XP pipeline for submissions + new badges + reputation + level rewards
	var rep_rewards16: Dictionary = rules16.get("reputation", {}).get("rewards", {})
	var rep_gain16: int = 0
	if first_mastery_for_rep:
		var rep_before16: int = RpgSystem.get_reputation(save, stage_id)
		var rep_after16: int = RpgSystem.add_reputation(save, stage_id, int(rep_rewards16.get("first_mastered", 5)), rules16)
		rep_gain16 = rep_after16 - rep_before16
	var rpg_reports16: Array = []
	var sub_xp_base16: int = RpgSystem.xp_for_submission(score, first_attempt, first_mastery_for_xp, rules16)
	rpg_reports16.append(_award_rpg_xp(sub_xp_base16, stage_id, "submission"))
	for brep16 in _grant_badge_xp(new_badges):
		rpg_reports16.append(brep16)
	var grant16: Dictionary = _grant_level_rewards(rpg_reports16)
	var rpg_xp_total16: int = 0
	for rep16 in rpg_reports16:
		if typeof(rep16) == TYPE_DICTIONARY:
			rpg_xp_total16 += int(rep16.get("xp_gained", 0))
	# R15 thought cabinet effects on submission (reward hints; grading/score itself untouched):
	# - Hold the Verdict: first submission of this case below 85 returns +1 inspiration.
	# - Five Gates Regular: first submission of the day grants +5 inspiration.
	var thought_notes: Array = []
	if RpgSystem.thought_equipped(save, "hold_conclusion") and first_attempt and score < 85:
		save["inspiration"] = int(save.get("inspiration", 0)) + 1
		thought_notes.append("Hold the Verdict · first sub-85 submission on each case refunds 1 inspiration")
	if RpgSystem.thought_equipped(save, "five_gates_regular") and first_today:
		save["inspiration"] = int(save.get("inspiration", 0)) + 5
		thought_notes.append("Five Gates Regular · first case of the day +5 inspiration")
	result["thought_notes"] = thought_notes
	result["thoughts_unlocked"] = grant16.get("thoughts_unlocked", [])
	result["rpg_xp_gained"] = rpg_xp_total16
	result["rpg_xp_base"] = sub_xp_base16
	result["rep_gain"] = rep_gain16
	result["rep_stage"] = stage_id
	result["level_grant"] = grant16
	write_save()
	refresh_header()
	# update autosave label behind result modal
	var saved_label_text: String = "Draft saved %s" % Time.get_time_string_from_system().substr(0, 5)
	if studio_meta_lbl != null:
		studio_meta_lbl.text = saved_label_text
	last_submit_result = result.duplicate(true)
	_show_result(result, stage, post, new_badges)

func _badge_conditions() -> Dictionary:
	var stats: Dictionary = save.get("stats", {})
	var mastered_count: int = 0
	var ge80: int = 0
	for i in range(5):
		var rec: Dictionary = _stage_rec(i)
		if bool(rec.get("mastered", false)):
			mastered_count += 1
		if int(rec.get("best", 0)) >= 80:
			ge80 += 1
	var lv: Dictionary = _level_for_karma(int(save.get("karma", 0)))
	return {
		"first_reply": int(stats.get("submissions", 0)) >= 1,
		"historian": bool(_stage_rec(0).get("mastered", false)),
		"diplomat": bool(_stage_rec(1).get("mastered", false)) and int(stats.get("warnings", 0)) == 0,
		"judge": bool(_stage_rec(2).get("mastered", false)),
		"explainer": bool(_stage_rec(3).get("mastered", false)),
		"meme_archivist": bool(_stage_rec(4).get("mastered", false)),
		"wordsmith": save.get("word_cards", {}).size() >= 15,
		"streak3": maxi(int(save.get("streak", 0)), int(save.get("best_streak", 0))) >= 3,
		"karma100": int(save.get("karma", 0)) >= 100,
		"explorer": mastered_count >= 5,
		"polymath": ge80 >= 3,
		"level5": int(lv.idx) >= 5
	}

func _check_badges() -> Array:
	var cond: Dictionary = _badge_conditions()
	var earned: Array = save.get("badges", [])
	var new_list: Array = []
	for b in DataStore.badges():
		var id: String = str(b.get("id", ""))
		if bool(cond.get(id, false)) and not earned.has(id):
			earned.append(id)
			new_list.append(b)
	save["badges"] = earned
	return new_list

func _score_color(score: int) -> Color:
	if score >= 85:
		return KQUi.C_GREEN
	if score >= 70:
		return KQUi.C_GOLD
	if score >= 55:
		return KQUi.C_ORANGE_LIGHT
	return KQUi.C_RED

func _show_result(result: Dictionary, stage: Dictionary, post: Dictionary, new_badges: Array) -> void:
	var camp: Array = DataStore.campaign()
	var score: int = int(result.get("score", 0))
	var col: Color = _score_color(score)
	var m: Dictionary = _modal_begin("Submission result", 936.0, 736.0, "GRADING RESULT")
	var body: VBoxContainer = m.body

	var top := KQUi.hbox(16)
	body.add_child(top)
	var ring := KQRing.new()
	ring.custom_minimum_size = Vector2(116, 116)
	ring.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ring.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ring.ring_color = col
	ring.set_value(float(score), str(score), "/ 100")
	top.add_child(ring)
	var iv := KQUi.vbox(5)
	top.add_child(iv)
	var pill_row := KQUi.hflow(6, 6)
	pill_row.add_child(KQUi.pill(str(result.get("grade_label", "")), col, Color(col.r, col.g, col.b, 0.15), 11))
	pill_row.add_child(KQUi.pill("Stage %d · %s" % [active_stage_idx + 1, str(stage.get("name", ""))], KQUi.C_TEXT, Color(1, 1, 1, 0.06), 11))
	pill_row.add_child(KQUi.pill(str(result.get("mode", studio_mode)), KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.13), 11))
	pill_row.add_child(KQUi.pill("Grading points hit %d / %d" % [_count_good_checks(result), result.get("checks", []).size()], Color("#cfe8dd"), Color(0.3, 0.83, 0.6, 0.10), 11))
	iv.add_child(pill_row)
	iv.add_child(KQUi.label(str(post.get("title", "")), 18, KQUi.C_TEXT, true, true, true))
	iv.add_child(KQUi.label("%d words · %d sentences · %.1f words/sentence · best %d · %d submissions" % [int(result.get("word_count", 0)), int(result.get("sentence_count", 0)), float(result.get("avg_sentence", 0.0)), int(_stage_rec(active_stage_idx).get("best", 0)), int(_stage_rec(active_stage_idx).get("attempts", 0))], 12, KQUi.C_MUTED, false))
	var reward_row := KQUi.hflow(6, 6)
	reward_row.add_child(KQUi.pill("+%d Karma" % int(result.get("karma", 0)), KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.15), 11))
	reward_row.add_child(KQUi.pill("+%d XP" % int(result.get("xp", 0)), KQUi.C_BLUE, Color(0.4, 0.65, 1.0, 0.13), 11))
	reward_row.add_child(KQUi.pill("+%d feathers" % int(result.get("coins", 0)), KQUi.C_GOLD, Color(1, 0.78, 0.3, 0.11), 11))
	iv.add_child(reward_row)

	# R16: RPG XP / reputation / level rewards row (keeps legacy Karma/XP/feather pills above untouched)
	var rpg_row := KQUi.hflow(6, 6)
	if int(result.get("coins_bonus", 0)) > 0:
		rpg_row.add_child(KQUi.pill("✎ Stationery · coins +%d" % int(result.get("coins_bonus", 0)), Color("#ffe0a8"), Color(0.85, 0.55, 0.25, 0.16), 11))
	var rpg_gain: int = int(result.get("rpg_xp_gained", 0))
	if rpg_gain > 0:
		rpg_row.add_child(KQUi.pill("+%d XP" % rpg_gain, Color("#9fe8c8"), Color(0.25, 0.65, 0.50, 0.16), 11))
	var rep_gain: int = int(result.get("rep_gain", 0))
	if rep_gain > 0:
		rpg_row.add_child(KQUi.pill("+%d reputation · %s" % [rep_gain, _r16_stage_short(str(result.get("rep_stage", "")))], Color("#ffe0a8"), Color(0.85, 0.55, 0.25, 0.16), 11))
	var grant_res: Dictionary = result.get("level_grant", {})
	if bool(grant_res.get("ok", false)):
		rpg_row.add_child(KQUi.pill("Level up: Lv.%d" % int(grant_res.get("new_level", 1)), Color("#1b1206"), Color("#ffc857"), 11))
		if str(grant_res.get("summary", "")) != "":
			rpg_row.add_child(KQUi.pill("Lv.%d reward · %s" % [int(grant_res.get("new_level", 1)), str(grant_res.get("summary", ""))], Color("#ffe0a8"), Color(0.85, 0.55, 0.25, 0.16), 11))
	if rpg_row.get_child_count() > 0:
		iv.add_child(rpg_row)

	if not new_badges.is_empty():
		var nb_row := KQUi.hflow(6, 6)
		var badge_xp18: int = RpgSystem.badge_xp_value(_rpg_rules_dict())
		for nb in new_badges:
			nb_row.add_child(KQUi.pill("★ New badge · %s · +%d XP" % [str(nb.get("name", "")), badge_xp18], Color("#1b1206"), Color("#ffc857"), 11))
		body.add_child(nb_row)
	elif not result.get("added_cards", []).is_empty():
		var card_row := KQUi.hflow(6, 6)
		card_row.add_child(KQUi.label("New word cards: ", 12, KQUi.C_MUTED, false))
		for ph in result.get("added_cards", []):
			card_row.add_child(KQUi.pill("+ " + str(ph), KQUi.C_PURPLE, Color(0.69, 0.55, 1.0, 0.13), 11))
		body.add_child(card_row)

	# R15 thought notes (inspiration bonuses) + newly unlocked thoughts
	var t_notes: Array = result.get("thought_notes", [])
	var t_unlocked: Array = result.get("thoughts_unlocked", [])
	if not t_notes.is_empty() or not t_unlocked.is_empty():
		var trow := KQUi.hflow(6, 6)
		for note in t_notes:
			trow.add_child(KQUi.pill("✦ Thought · " + str(note), Color("#ffe0a8"), Color(0.85, 0.55, 0.25, 0.18), 11))
		for tid in t_unlocked:
			var td: Dictionary = DataStore.rpg_thought(str(tid))
			trow.add_child(KQUi.pill("New thought · \"%s\"" % str(td.get("name", tid)), Color("#bff0dc"), Color(0.25, 0.65, 0.50, 0.16), 11))
		body.add_child(trow)

	body.add_child(KQUi.line_sep())
	var cols := KQUi.hbox(12)
	body.add_child(cols)

	# left column: strengths & issues
	var left_v := KQUi.vbox(6)
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_stretch_ratio = 1.08
	cols.add_child(left_v)
	var strengths: Array = result.get("strengths", [])
	left_v.add_child(KQUi.label("What worked", 14, KQUi.C_GREEN, false, true))
	var s_shown: int = 0
	for s in strengths:
		if s_shown >= 4:
			break
		s_shown += 1
		left_v.add_child(KQUi.label("• " + str(s), 12.5, Color("#cfe8dd"), true))
	var issues: Array = result.get("issues", [])
	left_v.add_child(KQUi.vsep(2))
	left_v.add_child(KQUi.label("Line-by-line suggestions (%d)" % issues.size(), 14, KQUi.C_TEXT, false, true))
	if issues.is_empty():
		left_v.add_child(KQUi.label("No obvious problems — the writing is clean. Polish one upgrade phrase to push for 90+.", 12.5, Color("#cfe8dd"), true))
	else:
		var shown_i: int = 0
		for it in issues:
			if shown_i >= 7:
				break
			shown_i += 1
			var ip := KQUi.panel(Color(1, 1, 1, 0.035), 10, 11.0, 8.0, Color(1, 1, 1, 0.07), 1)
			left_v.add_child(ip)
			var bb: String = "[color=#ff9f8f][b]%s[/b][/color] → [color=#9fe8c8]%s[/color]" % [_bb_escape(str(it.get("excerpt", ""))), _bb_escape(str(it.get("suggestion", "")))]
			var expl: String = str(it.get("explanation", ""))
			if expl != "":
				bb += "\n[color=#8f9bb0]%s[/color]" % _bb_escape(expl)
			ip.add_child(KQUi.rich(bb, 12.5))
		if issues.size() > 7:
			left_v.add_child(KQUi.label("… plus %d more; hit \"Revise again\" to keep polishing." % (issues.size() - 7), 11.5, KQUi.C_DIM, true))

	# right column: upgrades & revision
	var right_v := KQUi.vbox(6)
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_v)
	right_v.add_child(KQUi.label("Upgrade phrases · learn them and score higher", 14, KQUi.C_ORANGE_LIGHT, false, true))
	var ups: Array = result.get("upgrades", [])
	for k in range(mini(3, ups.size())):
		var up: Dictionary = ups[k]
		var up_p := KQUi.panel(Color(1, 1, 1, 0.035), 10, 11.0, 8.0, Color(1, 0.55, 0.25, 0.18), 1)
		right_v.add_child(up_p)
		var upv := KQUi.vbox(2)
		up_p.add_child(upv)
		upv.add_child(KQUi.label(str(up.get("phrase", "")), 14.5, Color("#ffc78f"), true, true, true))
		upv.add_child(KQUi.label(str(up.get("zh", "")), 12, KQUi.C_TEXT, true))
		upv.add_child(KQUi.label(str(up.get("why", "")), 11.5, KQUi.C_MUTED, true))
		if str(up.get("ex", "")) != "":
			upv.add_child(KQUi.label("e.g. " + str(up.get("ex", "")), 11.5, Color("#9aa6bb"), true))
	right_v.add_child(KQUi.vsep(2))
	right_v.add_child(KQUi.label("Revised draft preview (local fixes: spelling / capitals / end punctuation)", 13, KQUi.C_TEXT, false, true))
	var rev_p := KQUi.panel(Color(0.02, 0.03, 0.055, 0.85), 10, 11.0, 9.0, KQUi.C_BORDER, 1)
	right_v.add_child(rev_p)
	var rev_txt: String = str(result.get("revision", ""))
	var rev_l := KQUi.label(rev_txt if rev_txt != "" else "(empty)", 12, Color("#c9d2e0"), true)
	rev_p.add_child(rev_l)
	var rev_btns := KQUi.hbox(6)
	right_v.add_child(rev_btns)
	var copy_b := KQUi.button("Copy revised draft", false, true)
	copy_b.pressed.connect(func():
		DisplayServer.clipboard_set(rev_txt)
		show_toast("Revised draft copied to the clipboard.")
	)
	rev_btns.add_child(copy_b)
	var rewrite_b := KQUi.button("Rewrite with the revised draft", false, true)
	rewrite_b.pressed.connect(func(): _on_result_rewrite(rev_txt))
	rev_btns.add_child(rewrite_b)

	# footer buttons
	var footer: HBoxContainer = m.footer
	var next_idx: int = -1
	for i in range(active_stage_idx + 1, camp.size()):
		if _stage_unlocked(camp[i]):
			next_idx = i
			break
	if next_idx >= 0:
		var next_b := KQUi.button("Continue to next stage · %s →" % str(camp[next_idx].get("short", camp[next_idx].get("name", ""))), true)
		next_b.pressed.connect(func():
			_modal_close()
			_enter_stage(next_idx, _next_thread_for_stage(next_idx), false)
		)
		footer.add_child(next_b)
	else:
		var camp_b := KQUi.button("Back to Campaign →", true)
		camp_b.pressed.connect(func():
			_modal_close()
			show_screen("campaign")
		)
		footer.add_child(camp_b)
	var mastered_now: bool = bool(_stage_rec(active_stage_idx).get("mastered", false))
	var claimed_now: bool = bool(save.get("crpg", {}).get("claimed", {}).get(str(active_stage_idx), false))
	if mastered_now and not claimed_now:
		var claim_b := KQUi.button("Return to the Five Gates Plaza to claim your reward →", false)
		claim_b.pressed.connect(func():
			_modal_close()
			_crpg_go_camp_for_stage(active_stage_idx)
		)
		footer.add_child(claim_b)
	var again_b := KQUi.button("Revise again", false)
	again_b.pressed.connect(func():
		_modal_close()
		if editor_ref != null:
			editor_ref.grab_focus()
		show_toast("Keep polishing: edit and hit Submit again; your best score never goes down.")
	)
	footer.add_child(again_b)
	footer.add_child(KQUi.spacer(true))
	var close_b := KQUi.button("Stay on this stage", false, true, true)
	close_b.pressed.connect(_modal_close)
	footer.add_child(close_b)

func _count_good_checks(result: Dictionary) -> int:
	var n: int = 0
	for c in result.get("checks", []):
		if float(c.get("frac", 0.0)) >= 0.72:
			n += 1
	return n

func _on_result_rewrite(revision: String) -> void:
	if editor_ref == null:
		_modal_close()
		return
	editor_ref.text = revision
	_on_editor_changed()
	_save_studio_draft()
	_modal_close()
	show_toast("Revised draft loaded into the Writing Studio; polish and submit again.")
	editor_ref.grab_focus()

func _bb_escape(s: String) -> String:
	return s.replace("[", "[lb]")

# ============================================================ archive screen
func _card_count_by_sub(sub_id: String) -> int:
	var n: int = 0
	for p in DataStore.posts():
		if str(p.get("sub", "")) == sub_id:
			n += 1
	return n

func _build_archive() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_host.add_child(root)
	var shade := _gradient_rect(Color(0.015, 0.025, 0.048, 0.88), Color(0.018, 0.03, 0.056, 0.56), Color(0.02, 0.03, 0.05, 0.0))
	shade.anchor_left = 0.0
	shade.anchor_right = 0.68
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.offset_top = 63.0
	root.add_child(shade)

	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_theme_constant_override("margin_left", 22)
	mc.add_theme_constant_override("margin_right", 22)
	mc.add_theme_constant_override("margin_top", 76)
	mc.add_theme_constant_override("margin_bottom", 14)
	root.add_child(mc)
	var v := KQUi.vbox(10)
	mc.add_child(v)

	# header
	var head := KQUi.hbox(10)
	v.add_child(head)
	var abar := ColorRect.new()
	abar.color = Color("#ffb35c")
	abar.custom_minimum_size = Vector2(4, 28)
	abar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(abar)
	head.add_child(KQUi.label("Archive", 29, KQUi.C_TEXT, false, true, true))
	head.add_child(KQUi.label("·  Threads · Notebook · Word cards · Badges", 16, KQUi.C_MUTED, false, false, true))
	var sum_pill := KQUi.pill("20 curated game threads · 20,274 MADOC posts", KQUi.C_GOLD, Color(1, 0.78, 0.3, 0.10), 11)
	sum_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sum_pill)
	head.add_child(KQUi.spacer(true))
	var per_b := KQUi.button("Persona", false, true, true)
	per_b.pressed.connect(show_persona_modal)
	head.add_child(per_b)
	var tut_b := KQUi.button("4-step guide", false, true, true)
	tut_b.pressed.connect(show_tutorial)
	head.add_child(tut_b)

	var body := KQUi.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	# left column: tabs + scroll content
	var left := KQUi.vbox(9)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.48
	body.add_child(left)

	var tabs := KQUi.hbox(7)
	left.add_child(tabs)
	tabs.add_child(_archive_tab_btn("Threads · 20", "posts"))
	tabs.add_child(_archive_tab_btn("Notebook · %d" % int(save.stats.get("submissions", 0)), "notebook"))
	tabs.add_child(_archive_tab_btn("Word cards · %d" % save.word_cards.size(), "cards"))
	tabs.add_child(_archive_tab_btn("Badges · %d/12" % save.get("badges", []).size(), "badges"))
	tabs.add_child(KQUi.spacer(true))
	tabs.add_child(KQUi.label("Come back to review any day", 11.5, KQUi.C_DIM, false))

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	var content := KQUi.vbox(10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size.x = 10
	sc.add_child(content)
	match archive_tab:
		"notebook":
			_archive_notebook_tab(content)
		"cards":
			_archive_cards_tab(content)
		"badges":
			_archive_badges_tab(content)
		_:
			_archive_posts_tab(content)

	# right column: transparent 3D showcase with caption
	var right := Control.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(right)
	var cap := KQUi.panel(Color(0.035, 0.05, 0.085, 0.80), 16, 16.0, 13.0, Color(1, 0.82, 0.52, 0.22), 1)
	cap.anchor_left = 0.0
	cap.anchor_right = 1.0
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = 6.0
	cap.offset_right = 0.0
	cap.offset_top = -152.0
	cap.offset_bottom = 0.0
	right.add_child(cap)
	var cv := KQUi.vbox(5)
	cap.add_child(cv)
	var ch := KQUi.hbox(9)
	ch.add_child(_avatar_tex("npc_teacher", 38))
	var cn := KQUi.vbox(0)
	cn.add_child(KQUi.label("◆ 3D TIDAL ARCHIVE HALL", 13.5, Color("#ffe1c2"), false, true))
	cn.add_child(KQUi.label("Godot 4 Forward+ · 2K PBR · Blender HD GLB", 11, KQUi.C_DIM, false))
	ch.add_child(cn)
	cv.add_child(ch)
	cv.add_child(KQUi.label("Patina dome, rose window, giant bookshelves and card catalogue float in deep-green sea mist while paper boats bob in the tide pool. Move the mouse to turn the view slightly.", 12, KQUi.C_MUTED, true))

func _archive_tab_btn(text: String, tab: String) -> Button:
	var active: bool = archive_tab == tab
	var b: Button = KQUi.button(text, active, false)
	b.add_theme_font_size_override("font_size", 13.5)
	b.pressed.connect(func():
		archive_tab = tab
		show_screen("archive")
	)
	return b

# ---------------- archive: posts tab
func _archive_posts_tab(content: VBoxContainer) -> void:
	var filter_row := KQUi.hflow(7, 7)
	content.add_child(filter_row)
	var total_all: bool = archive_sub_filter == "all" or archive_sub_filter == ""
	var all_b := KQUi.button("All · %d" % DataStore.posts().size(), total_all, true)
	all_b.pressed.connect(func():
		archive_sub_filter = "all"
		show_screen("archive")
	)
	filter_row.add_child(all_b)
	for sid in DataStore.sub_order:
		var count: int = _card_count_by_sub(str(sid))
		if count <= 0:
			continue
		var sb := KQUi.button("%s · %d" % [str(DataStore.get_sub(str(sid)).get("short", sid)), count], archive_sub_filter == str(sid), true)
		sb.pressed.connect(func():
			archive_sub_filter = str(sid)
			show_screen("archive")
		)
		filter_row.add_child(sb)
	content.add_child(KQUi.label("Game threads: 20 in-depth posts from r/AskHistorians, r/NeutralPolitics, r/AmITheAsshole, r/ExplainLikeImFive and r/HistoryMemes, with bodies and comments. Click \"Write from this thread\" to jump straight to its stage.", 12.5, KQUi.C_MUTED, true))
	var posts: Array = DataStore.posts()
	var shown: int = 0
	for p in posts:
		if not total_all and str(p.get("sub", "")) != archive_sub_filter:
			continue
		shown += 1
		content.add_child(_post_list_card(p))
	if shown == 0:
		content.add_child(KQUi.label("No posts here yet.", 13, KQUi.C_MUTED, true))

func _post_list_card(p: Dictionary) -> PanelContainer:
	var sub_id: String = str(p.get("sub", ""))
	var sub: Dictionary = DataStore.get_sub(sub_id)
	var accent: Color = _sub_color(sub_id)
	var card := PanelContainer.new()
	var csb := KQUi.style_flat(Color(0.042, 0.058, 0.096, 0.88), 14, 15.0, 12.0, Color(accent.r, accent.g, accent.b, 0.24), 1)
	csb.border_width_top = 2
	csb.border_color = Color(accent.r, accent.g, accent.b, 0.48)
	KQUi.shadow(csb, Color(0, 0, 0, 0.24), 8, Vector2(0, 3))
	card.add_theme_stylebox_override("panel", csb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	KQUi.hover_lift(card, Color(accent.r, accent.g, accent.b, 0.24), Color(accent.r, accent.g, accent.b, 0.85), csb, 1.025)
	var v := KQUi.vbox(5)
	card.add_child(v)
	var top := KQUi.hbox(7)
	v.add_child(top)
	top.add_child(KQUi.pill(str(sub.get("name", sub_id)), accent, Color(accent.r, accent.g, accent.b, 0.13), 10))
	top.add_child(KQUi.pill(str(p.get("flair", "Discussion")), Color("#d5dbe8"), Color(1, 1, 1, 0.055), 10))
	var authors: Dictionary = DataStore.authors()
	var author_id: String = str(p.get("author", ""))
	var aname: String = str(authors.get(author_id, {}).get("name", author_id))
	top.add_child(KQUi.label("u/%s · %s h ago · ▲ %d" % [aname, str(p.get("hours", p.get("time", ""))), int(p.get("score", 0))], 11.5, KQUi.C_MUTED, false))
	top.add_child(KQUi.spacer(true))
	var n_comments: int = 0
	for c in p.get("comments", []):
		n_comments += 1 + c.get("replies", []).size()
	top.add_child(KQUi.label("%d comments" % n_comments, 11.5, KQUi.C_DIM, false))
	v.add_child(KQUi.label(str(p.get("title", "")), 16, KQUi.C_TEXT, true, true, true))
	var body_arr: Array = p.get("body", [])
	if not body_arr.is_empty():
		v.add_child(KQUi.label(_clip(str(body_arr[0]), 170), 12, KQUi.C_MUTED, true))
	var kw_row := KQUi.hflow(5, 5)
	var kws: Array = p.get("keywords", [])
	for k in range(mini(4, kws.size())):
		kw_row.add_child(KQUi.pill("#" + str(kws[k]), Color("#a9b5c8"), Color(1, 1, 1, 0.045), 10))
	v.add_child(kw_row)
	var acts := KQUi.hbox(7)
	v.add_child(acts)
	var open_b := KQUi.button("Open thread & comments →", true, true)
	open_b.pressed.connect(func(): show_post_modal(str(p.get("id", ""))))
	acts.add_child(open_b)
	var write_b := KQUi.button("Write from this thread →", false, true)
	write_b.pressed.connect(func(): _enter_post_studio(str(p.get("id", ""))))
	acts.add_child(write_b)
	acts.add_child(KQUi.spacer(true))
	_panel_click(card, func(): show_post_modal(str(p.get("id", ""))))
	return card

# ---------------- archive: notebook tab
func _archive_notebook_tab(content: VBoxContainer) -> void:
	archive_notebook_clue_rows = {}
	archive_notebook_clue_headers = {}
	var stats_row := KQUi.hbox(8)
	content.add_child(stats_row)
	var st: Dictionary = save.get("stats", {})
	var subs_n: int = int(st.get("submissions", 0))
	var avg: int = int(round(float(st.get("sum_score", 0)) / float(maxi(1, subs_n)))) if subs_n > 0 else 0
	stats_row.add_child(_mini_stat("Submissions", str(subs_n), KQUi.C_ORANGE_LIGHT))
	stats_row.add_child(_mini_stat("English words written", str(int(st.get("total_words", 0))), KQUi.C_BLUE))
	stats_row.add_child(_mini_stat("Average score", str(avg) if subs_n > 0 else "—", KQUi.C_GOLD))
	stats_row.add_child(_mini_stat("Questions mastered", "%d / 20" % save.get("mastered_questions", []).size(), KQUi.C_GREEN))
	var total_clues_found: int = RpgSystem.clue_count(save, "", DataStore.rpg_content)
	var total_clue_defs: int = DataStore.rpg_clues().size()
	stats_row.add_child(_mini_stat("Clues found", "%d / %d" % [total_clues_found, total_clue_defs], Color("#b78445")))
	content.add_child(KQUi.label("Notebook: every stage's latest draft, best score and line-by-line notes stay here; each stage's clue section lists the 3 clues found (dialogue / scene / reading).", 12.5, KQUi.C_MUTED, true))
	var camp: Array = DataStore.campaign()
	for i in range(camp.size()):
		var stage: Dictionary = camp[i]
		var rec: Dictionary = _stage_rec(i)
		var accent: Color = _sub_color(str(stage.get("id", "")))
		var unlocked: bool = _stage_unlocked(stage)
		var card := PanelContainer.new()
		var csb := KQUi.style_flat(Color(0.042, 0.058, 0.096, 0.88), 14, 15.0, 12.0, Color(accent.r, accent.g, accent.b, 0.22), 1)
		csb.border_width_top = 2
		csb.border_color = Color(accent.r, accent.g, accent.b, 0.45)
		KQUi.shadow(csb, Color(0, 0, 0, 0.22), 8, Vector2(0, 3))
		card.add_theme_stylebox_override("panel", csb)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(card)
		var v := KQUi.vbox(6)
		card.add_child(v)
		var top := KQUi.hbox(8)
		v.add_child(top)
		top.add_child(KQUi.badge_dot(str(i + 1), accent if unlocked else Color("#5b6476"), 30, 13))
		var nv := KQUi.vbox(1)
		nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nv)
		nv.add_child(KQUi.label(str(stage.get("name", "")), 15.5, KQUi.C_TEXT, false, true))
		nv.add_child(KQUi.label("%d/4 mastered · %d submissions · best %s" % [_stage_progress(i), int(rec.get("attempts", 0)), (str(int(rec.get("best", 0))) + " pts") if int(rec.get("best", 0)) > 0 else "—"], 11.5, KQUi.C_MUTED, false))
		if bool(rec.get("mastered", false)):
			top.add_child(KQUi.pill("Mastered", KQUi.C_GREEN, Color(0.3, 0.83, 0.6, 0.13), 10))
		elif not unlocked:
			top.add_child(KQUi.pill("Needs %d Karma" % int(stage.get("unlockAt", 0)), KQUi.C_MUTED, Color(1, 1, 1, 0.06), 10))
		elif int(rec.get("attempts", 0)) > 0:
			top.add_child(KQUi.pill("In progress", KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.14), 10))
		var go_b := KQUi.button("Open stage →" if unlocked else "Locked", unlocked, true)
		go_b.disabled = not unlocked
		if unlocked:
			go_b.pressed.connect(func():
				_enter_stage(i, _next_thread_for_stage(i), false)
			)
		top.add_child(go_b)
		# R14: per-stage clue notes (n/3 + texts for found clues)
		_archive_notebook_clue_block(v, str(stage.get("id", "")))
		if int(rec.get("attempts", 0)) == 0:
			v.add_child(KQUi.label("This page is still blank. After your first Submit, your latest attempts and revision notes appear here.", 12, KQUi.C_DIM, true))
		else:
			var meta: String = "Last %d · %d words · %s · updated %s" % [int(rec.get("last_score", 0)), int(rec.get("last_words", 0)), str(rec.get("last_mode", "")), str(rec.get("updated", ""))]
			v.add_child(KQUi.label(meta, 11.5, KQUi.C_DIM, false))
			var excerpt_p := KQUi.panel(Color(0.02, 0.03, 0.052, 0.7), 10, 11.0, 8.0, Color(1, 1, 1, 0.06), 1)
			excerpt_p.add_child(KQUi.label(_clip(str(rec.get("last_text", "")), 330), 12, Color("#c6cfdd"), true))
			v.add_child(excerpt_p)
			var fb: Array = rec.get("last_feedback", [])
			if not fb.is_empty():
				v.add_child(KQUi.label("Last revision notes: ", 12, KQUi.C_ORANGE_LIGHT, false, true))
				for f in fb:
					v.add_child(KQUi.label("• " + str(f), 11.5, KQUi.C_MUTED, true))

func _archive_notebook_clue_block(parent: VBoxContainer, stage_id: String) -> void:
	var defs_raw: Array = DataStore.rpg_clues_for_stage(stage_id)
	var defs: Array = []
	for kk in ["npc", "spot", "thread"]:
		for c in defs_raw:
			if typeof(c) == TYPE_DICTIONARY and str(c.get("kind", "")) == kk:
				defs.append(c)
	for c in defs_raw:
		if typeof(c) == TYPE_DICTIONARY and not defs.has(c):
			defs.append(c)
	var found_n: int = 0
	for c in defs:
		if RpgSystem.has_clue(save, str(c.get("id", ""))):
			found_n += 1
	var total_n: int = defs.size()
	var complete: bool = total_n > 0 and found_n >= total_n
	var block := PanelContainer.new()
	block.name = "ClueNotes_%s" % stage_id
	block.set_meta("v4_skip_subtree", true)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.42, 0.32, 0.19, 0.075)
	bsb.set_border_width_all(1)
	bsb.border_width_left = 3
	bsb.border_color = Color(0.55, 0.40, 0.22, 0.42)
	bsb.set_corner_radius_all(5)
	bsb.content_margin_left = 10.0
	bsb.content_margin_right = 10.0
	bsb.content_margin_top = 7.0
	bsb.content_margin_bottom = 8.0
	block.add_theme_stylebox_override("panel", bsb)
	parent.add_child(block)
	var v := KQUi.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(v)
	var head := KQUi.hbox(7)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	head.add_child(KQUi.label("◆ Clue notes", 12.5, Color("#5b3a18"), false, true))
	head.add_child(KQUi.label("CLUE NOTES", 8.5, Color("#8a7a63"), false))
	head.add_child(KQUi.spacer(true))
	if complete:
		head.add_child(_clue_kind_badge("All found", Color("#2c7a60"), 9))
	var cnt_lbl := KQUi.label("Clues %d/%d" % [found_n, total_n], 12.5, Color("#2c7a60") if complete else Color("#8a5f2c"), false, true)
	head.add_child(cnt_lbl)
	archive_notebook_clue_headers[stage_id] = cnt_lbl
	var cols := KQUi.hbox(7)
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cols)
	var rows: Array = []
	for c in defs:
		var cid: String = str(c.get("id", ""))
		var kind: String = str(c.get("kind", ""))
		var found: bool = RpgSystem.has_clue(save, cid)
		var kcol: Color = _clue_kind_color(kind)
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.name = "Clue_%s" % cid
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.99, 0.95, 0.86, 0.52) if found else Color(0.99, 0.95, 0.86, 0.25)
		csb.border_color = Color(kcol.r, kcol.g, kcol.b, 0.40 if found else 0.20)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(4)
		csb.content_margin_left = 8.0
		csb.content_margin_right = 8.0
		csb.content_margin_top = 5.0
		csb.content_margin_bottom = 6.0
		cell.add_theme_stylebox_override("panel", csb)
		cols.add_child(cell)
		var cv := KQUi.vbox(3)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(cv)
		var ch := KQUi.hbox(5)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ch)
		ch.add_child(_clue_kind_badge(_clue_kind_label(kind), kcol, 9))
		ch.add_child(KQUi.spacer(true))
		ch.add_child(KQUi.label("✓ Found" if found else "Not found", 10.0, Color("#2c7a60") if found else Color("#8a7a63"), false, true))
		var t_lbl: Label = null
		var x_lbl: Label = null
		if found:
			t_lbl = KQUi.label(str(c.get("title", "")), 12.5, KQUiV4.C_INK, true, true)
			t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(t_lbl)
			x_lbl = KQUi.label(str(c.get("text", "")), 10.8, Color("#4a3a28"), true)
			x_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(x_lbl)
		else:
			t_lbl = KQUi.label("Not found yet", 12.0, Color("#7d6b55"), true, true)
			t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(t_lbl)
			x_lbl = KQUi.label(_clue_kind_hint(kind), 10.5, Color("#8a7a63"), true)
			x_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(x_lbl)
		rows.append({"id": cid, "kind": kind, "found": found, "title": str(c.get("title", "")), "text": str(c.get("text", "")), "cell": cell, "title_lbl": t_lbl, "text_lbl": x_lbl})
	archive_notebook_clue_rows[stage_id] = rows

func _mini_stat(caption: String, value: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := KQUi.style_flat(Color(1, 1, 1, 0.038), 11, 12.0, 8.0, Color(accent.r, accent.g, accent.b, 0.22), 1)
	sb.border_width_top = 2
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := KQUi.vbox(1)
	p.add_child(v)
	v.add_child(KQUi.label(caption, 10.5, KQUi.C_MUTED, false))
	v.add_child(KQUi.label(value, 20, accent, false, true, true))
	return p

# ---------------- archive: word cards tab
func _archive_cards_tab(content: VBoxContainer) -> void:
	var cards: Dictionary = save.get("word_cards", {})
	var mastered: Array = save.get("cards_mastered", [])
	var n_all: int = cards.size()
	var n_mastered: int = 0
	for k in cards.keys():
		if mastered.has(str(k)):
			n_mastered += 1
	var top_p := KQUi.panel(Color(0.042, 0.058, 0.096, 0.86), 14, 14.0, 11.0, Color(0.69, 0.55, 1.0, 0.24), 1)
	content.add_child(top_p)
	var tv := KQUi.vbox(5)
	top_p.add_child(tv)
	var th := KQUi.hbox(8)
	tv.add_child(th)
	th.add_child(KQUi.label("Word card deck", 15.5, KQUi.C_TEXT, false, true))
	th.add_child(KQUi.pill("%d collected" % n_all, KQUi.C_PURPLE, Color(0.69, 0.55, 1.0, 0.14), 10))
	th.add_child(KQUi.pill("%d mastered" % n_mastered, KQUi.C_GREEN, Color(0.3, 0.83, 0.6, 0.12), 10))
	th.add_child(KQUi.spacer(true))
	th.add_child(KQUi.label("Wordsmith badge: collect 15 cards (%d to go)" % maxi(0, 15 - n_all), 11.5, KQUi.C_MUTED, false))
	tv.add_child(KQUi.progress(float(mini(n_all, 15)), 15.0, KQUi.C_PURPLE, 6.0))
	var frow := KQUi.hbox(6)
	tv.add_child(frow)
	for spec in [["all", "All"], ["unmastered", "To review"], ["mastered", "Mastered"]]:
		var fb := KQUi.button(str(spec[1]), archive_card_filter == str(spec[0]), true)
		fb.pressed.connect(func():
			archive_card_filter = str(spec[0])
			show_screen("archive")
		)
		frow.add_child(fb)
	content.add_child(KQUi.label("After you submit, the first 2 upgrade phrases from the grading are added to your deck automatically. Click \"Mark as mastered\" to archive a phrase you know well.", 12.5, KQUi.C_MUTED, true))
	if n_all == 0:
		var empty_p := KQUi.panel(Color(0.045, 0.062, 0.102, 0.74), 14, 16.0, 18.0, KQUi.C_BORDER, 1)
		content.add_child(empty_p)
		var ev := KQUi.vbox(8)
		empty_p.add_child(ev)
		ev.add_child(KQUi.label("Your card deck is empty.", 16, KQUi.C_TEXT, false, true))
		ev.add_child(KQUi.label("Write a 100-word English reply on stage 1 and submit; the upgrade phrases that fit you become cards.", 12.5, KQUi.C_MUTED, true))
		var go := KQUi.button("Write on stage 1 →", true, true)
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		go.pressed.connect(func(): _enter_stage(0, 0, false))
		ev.add_child(go)
		return
	var grid := KQUi.hflow(9, 9)
	content.add_child(grid)
	var keys: Array = cards.keys()
	keys.sort()
	for key in keys:
		var is_m: bool = mastered.has(str(key))
		if archive_card_filter == "mastered" and not is_m:
			continue
		if archive_card_filter == "unmastered" and is_m:
			continue
		var c: Dictionary = cards[key]
		var card := KQUi.panel(Color(0.05, 0.066, 0.108, 0.86), 13, 13.0, 11.0, Color(0.69, 0.55, 1.0, 0.30) if is_m else Color(1, 1, 1, 0.10), 1)
		card.custom_minimum_size = Vector2(258, 0)
		grid.add_child(card)
		var cv := KQUi.vbox(4)
		card.add_child(cv)
		cv.add_child(KQUi.label(str(c.get("phrase", "")), 15.5, Color("#ffc78f") if not is_m else KQUi.C_GREEN, true, true, true))
		if str(c.get("zh", "")) != "":
			cv.add_child(KQUi.label(str(c.get("zh", "")), 12.5, KQUi.C_TEXT, true))
		if str(c.get("why", "")) != "":
			cv.add_child(KQUi.label(str(c.get("why", "")), 11.5, KQUi.C_MUTED, true))
		if str(c.get("ex", "")) != "":
			cv.add_child(KQUi.label("e.g. " + str(c.get("ex", "")), 11.5, Color("#9aa6bb"), true))
		var foot := KQUi.hbox(6)
		cv.add_child(foot)
		foot.add_child(KQUi.label(str(c.get("source", "")), 10.5, KQUi.C_DIM, false))
		foot.add_child(KQUi.spacer(true))
		var mb := KQUi.button("Mastered ✓" if is_m else "Mark as mastered", is_m, true, false)
		mb.pressed.connect(func():
			_toggle_card_mastered(str(key))
		)
		foot.add_child(mb)

func _toggle_card_mastered(key: String) -> void:
	var arr: Array = save.get("cards_mastered", [])
	if arr.has(key):
		arr.erase(key)
		show_toast("Moved «%s» back to To review." % key)
	else:
		arr.append(key)
		show_toast("Mastered «%s»." % key)
	save["cards_mastered"] = arr
	write_save()
	if current_screen == "archive" and archive_tab == "cards":
		show_screen("archive")

# ---------------- archive: badges tab (R18 v4 paper cabinet)
func _archive_badges_tab(content: VBoxContainer) -> void:
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules18: Dictionary = ds.rpg_rules()
	var wall: Dictionary = RpgSystem.badge_wall_data(save, ds.badges(), rules18)
	badge_wall_data = wall
	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = KQUiV4.C_INK_SOFT
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	var c_green: Color = Color("#2c7a60")
	var c_rust: Color = KQUiV4.C_RUST
	var c_locked: Color = Color("#7d7466")
	var got_n: int = int(wall.get("earned_count", 0))
	var total_n: int = int(wall.get("total", 0))
	var remaining: int = int(wall.get("remaining", 0))
	var xp_each: int = int(wall.get("xp_per_badge", 25))
	var items: Array = wall.get("items", [])

	var panel: KQPaperPanel = KQUiV4.paper_panel("paper", 22.0, 14.0)
	panel.name = "BadgeWallPaper"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.set_meta("v4_skip_subtree", true)
	content.add_child(panel)
	badge_wall_panel = panel
	var vb := KQUi.vbox(6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	# ---- header: title + 4 pills
	var top := KQUi.hbox(7)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top)
	var title_l := KQUi.label("BADGE WALL", 19.0, c_ink, false, true, true)
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(title_l)
	var en_l := KQUi.label("TWELVE MARKS OF THE FIVE GATES", 8.8, c_soft, false)
	en_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	en_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(en_l)
	top.add_child(KQUi.spacer(true))
	badge_wall_pills = {}
	badge_wall_pills["earned"] = _thought_add_pill(top, "%d/%d lit" % [got_n, total_n], c_ochre, 10)
	badge_wall_pills["xp"] = _thought_add_pill(top, "+%d XP for each first unlock" % xp_each, c_green, 10)
	badge_wall_pills["remaining"] = _thought_add_pill(top, ("%d unlit" % remaining) if remaining > 0 else "All lit", (c_rust if remaining > 0 else c_green), 10)
	badge_wall_pills["potential"] = _thought_add_pill(top, ("+%d XP still to earn" % int(wall.get("potential_xp", 0))) if remaining > 0 else "Badge XP already credited", (c_ochre if remaining > 0 else c_soft), 10)

	# ---- progress bar + next badge line
	var prow := KQUi.hbox(8)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(prow)
	badge_wall_progress = KQUi.progress(float(got_n), float(maxi(1, total_n)), KQUiV4.C_OCHRE, 8.0)
	badge_wall_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_wall_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_wall_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(badge_wall_progress)
	var next_entry: Dictionary = wall.get("next", {})
	var next_txt: String = ""
	if next_entry.is_empty():
		next_txt = "12/12 collected · the +%d XP first-unlock bonus for every badge is credited" % xp_each
	else:
		next_txt = "Next up · \"%s\" · %s" % [str(next_entry.get("name", "")), str(next_entry.get("progress_text", ""))]
	badge_wall_next_lbl = KQUi.label(next_txt, 10.6, c_ink, false, true)
	badge_wall_next_lbl.size_flags_horizontal = Control.SIZE_SHRINK_END
	badge_wall_next_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(badge_wall_next_lbl)

	vb.add_child(KQUi.label("Each badge grants +%d XP the first time it lights up (counted straight into your level and level rewards). Gold means lit; dim badges show live progress for the ones not yet unlocked, and \"Next up\" is the closest one." % xp_each, 10.2, c_soft, true))

	# ---- 12 badge cards: 4 columns x 3 rows
	var grid := GridContainer.new()
	grid.name = "BadgeWallGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(grid)
	badge_wall_cards = {}
	for i in range(items.size()):
		var e: Dictionary = items[i]
		var id: String = str(e.get("id", ""))
		var got: bool = bool(e.get("got", false))
		var is_next: bool = bool(e.get("is_next", false))
		var accent: Color = c_ochre if got else (c_rust if is_next else Color("#8a8172"))
		var card := PanelContainer.new()
		card.name = "BadgeCard_" + id
		card.custom_minimum_size = Vector2(132, 150)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.set_meta("v4_skip_subtree", true)
		var card_bg: Color = Color(0.16, 0.12, 0.08, 0.035)
		var card_bd: Color = Color(0.55, 0.50, 0.42, 0.34)
		if got:
			card_bg = Color(0.80, 0.55, 0.24, 0.13)
			card_bd = Color(0.58, 0.38, 0.16, 0.80)
		elif is_next:
			card_bg = Color(0.72, 0.28, 0.19, 0.075)
			card_bd = Color(0.62, 0.23, 0.18, 0.62)
		var csb := KQUi.style_flat(card_bg, 10, 8.0, 7.0, card_bd, 1)
		csb.border_width_left = 4
		csb.border_color = Color(accent.r, accent.g, accent.b, 0.88 if (got or is_next) else 0.45)
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)
		var cv := KQUi.vbox(2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)

		var top_h := KQUi.hbox(5)
		top_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(top_h)
		var dot: PanelContainer = KQUi.badge_dot("★" if got else ("✦" if is_next else "·"), accent, 24.0, 12 if got else 13)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_h.add_child(dot)
		var name_lbl := KQUi.label(str(e.get("name", id)), 12.0, (c_ink if (got or is_next) else c_locked), false, true, true)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.max_lines_visible = 2
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_h.add_child(name_lbl)

		var row2 := KQUi.hbox(4)
		row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(row2)
		var st_txt: String = "Earned" if got else ("Next up" if is_next else "Locked")
		var st_col: Color = c_ochre if got else (c_rust if is_next else c_locked)
		var st_pill: PanelContainer = _crpg_paper_pill(st_txt, st_col, 8.6)
		st_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row2.add_child(st_pill)
		row2.add_child(KQUi.spacer(true))
		var no_l := KQUi.label("NO.%02d" % (i + 1), 8.3, c_soft, false, true)
		no_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row2.add_child(no_l)

		var desc_lbl := KQUi.label(str(e.get("desc", "")), 9.5, (c_soft if got else c_locked), true)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.max_lines_visible = 2
		desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(desc_lbl)

		cv.add_child(KQUi.spacer(true))
		var pbar: ProgressBar = KQUi.progress(float(e.get("current", 0)), float(maxi(1, int(e.get("target", 1)))), accent, 5.0)
		pbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(pbar)
		var prog_lbl := KQUi.label(str(e.get("progress_text", "")), 9.0, (c_ink if got else (c_rust if is_next else c_soft)), false)
		prog_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prog_lbl.max_lines_visible = 2
		prog_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(prog_lbl)
		var hint_lbl := KQUi.label("Condition · " + str(e.get("hint", "")), 8.4, Color(0.34, 0.27, 0.18, 0.72), false)
		hint_lbl.clip_text = true
		hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(hint_lbl)

		badge_wall_cards[id] = {
			"card": card, "dot": dot, "name_lbl": name_lbl, "state_pill": st_pill,
			"state_lbl": st_pill.get_child(0) as Label, "desc_lbl": desc_lbl,
			"progress": pbar, "progress_lbl": prog_lbl, "hint_lbl": hint_lbl,
			"entry": e, "got": got, "is_next": is_next, "name": str(e.get("name", id))
		}

func _badge_hint(id: String) -> String:
	return RpgSystem.badge_hint(id)

# ============================================================ real threads screen (20,274 posts)
func _build_real() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_host.add_child(root)
	var shade := _gradient_rect(Color(0.015, 0.025, 0.048, 0.88), Color(0.018, 0.03, 0.056, 0.56), Color(0.02, 0.03, 0.05, 0.0))
	shade.anchor_left = 0.0
	shade.anchor_right = 0.68
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.offset_top = 63.0
	root.add_child(shade)

	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_theme_constant_override("margin_left", 22)
	mc.add_theme_constant_override("margin_right", 22)
	mc.add_theme_constant_override("margin_top", 76)
	mc.add_theme_constant_override("margin_bottom", 14)
	root.add_child(mc)
	var v := KQUi.vbox(9)
	mc.add_child(v)

	var head := KQUi.hbox(10)
	v.add_child(head)
	var rbar := ColorRect.new()
	rbar.color = Color("#6bb0ff")
	rbar.custom_minimum_size = Vector2(4, 28)
	rbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(rbar)
	head.add_child(KQUi.label("Real Threads", 29, KQUi.C_TEXT, false, true, true))
	head.add_child(KQUi.label("·  MADOC reading library", 16, KQUi.C_MUTED, false, false, true))
	var meta: Dictionary = DataStore.real_meta
	var total_n: int = DataStore.real_items.size()
	var red_n: int = 0
	var blue_n: int = 0
	for it in DataStore.real_items:
		if str(it.get("source", "")) == "Reddit":
			red_n += 1
		else:
			blue_n += 1
	var tp := KQUi.pill("%d MADOC posts · Reddit %d / Bluesky %d" % [total_n, red_n, blue_n], KQUi.C_BLUE, Color(0.4, 0.65, 1.0, 0.12), 11)
	tp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tp)
	head.add_child(KQUi.spacer(true))
	var back_a := KQUi.button("Open Archive →", false, true, true)
	back_a.pressed.connect(func(): show_screen("archive"))
	head.add_child(back_a)

	var body := KQUi.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	var left := KQUi.vbox(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.55
	body.add_child(left)

	# filter panel
	var fp := KQUi.panel(Color(0.040, 0.056, 0.092, 0.88), 13, 13.0, 9.0, Color(0.45, 0.68, 1.0, 0.24), 1)
	left.add_child(fp)
	var fv := KQUi.vbox(7)
	fp.add_child(fv)
	var frow := KQUi.hbox(7)
	fv.add_child(frow)
	var source_labels: Array = ["All sources", "Reddit (%d)" % red_n, "Bluesky (%d)" % blue_n]
	var src_opt: OptionButton = KQUi.option_button(source_labels, real_source_idx)
	src_opt.custom_minimum_size.x = 150
	src_opt.item_selected.connect(func(idx: int):
		real_source_idx = idx
		_refresh_real_list(true)
	)
	frow.add_child(src_opt)
	var topic_labels: Array = ["All topics"]
	var torder: Array = DataStore.topic_order()
	for t in torder:
		topic_labels.append(str(t))
	var t_idx: int = clampi(real_topic_idx, 0, topic_labels.size() - 1)
	var topic_opt: OptionButton = KQUi.option_button(topic_labels, t_idx)
	topic_opt.custom_minimum_size.x = 186
	topic_opt.item_selected.connect(func(idx: int):
		real_topic_idx = idx
		_refresh_real_list(true)
	)
	frow.add_child(topic_opt)
	real_search_edit = KQUi.line_edit("Search title / body / community…", 220.0)
	real_search_edit.text = real_query
	real_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	real_search_edit.text_submitted.connect(func(t: String):
		real_query = t.strip_edges()
		_refresh_real_list(true)
	)
	frow.add_child(real_search_edit)
	var search_b := KQUi.button("Search", true, true)
	search_b.pressed.connect(func():
		real_query = real_search_edit.text.strip_edges()
		_refresh_real_list(true)
	)
	frow.add_child(search_b)
	var reset_b := KQUi.button("Reset", false, true, true)
	reset_b.pressed.connect(func():
		real_source_idx = 0
		real_topic_idx = 0
		real_query = ""
		show_screen("real")
	)
	frow.add_child(reset_b)
	var note_row := KQUi.hbox(8)
	fv.add_child(note_row)
	note_row.add_child(KQUi.label("Source: MADOC (CC BY 4.0, Zenodo) · reading only, never scored · 174 Reddit + 20,100 Bluesky posts", 11.5, KQUi.C_DIM, false))
	note_row.add_child(KQUi.spacer(true))
	real_count_lbl = KQUi.label("", 11.5, KQUi.C_ORANGE_LIGHT, false, true)
	note_row.add_child(real_count_lbl)

	var list_sc := ScrollContainer.new()
	list_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(list_sc)
	real_list_box = KQUi.vbox(8)
	real_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	real_list_box.custom_minimum_size.x = 10
	list_sc.add_child(real_list_box)
	real_more_btn = KQUi.button("Load more", false, false)
	real_more_btn.pressed.connect(func():
		real_shown += 30
		_refresh_real_list(false)
	)
	left.add_child(real_more_btn)

	# right column transparent 3D + caption
	var right := Control.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.0
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(right)
	var cap := KQUi.panel(Color(0.035, 0.05, 0.085, 0.80), 16, 16.0, 13.0, Color(0.45, 0.68, 1.0, 0.24), 1)
	cap.anchor_left = 0.0
	cap.anchor_right = 1.0
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = 6.0
	cap.offset_right = 0.0
	cap.offset_top = -160.0
	cap.offset_bottom = 0.0
	right.add_child(cap)
	var cv := KQUi.vbox(5)
	cap.add_child(cv)
	var ch := KQUi.hbox(9)
	ch.add_child(_avatar_tex("npc_memeuser", 38))
	var cn := KQUi.vbox(0)
	cn.add_child(KQUi.label("◆ 3D Tidal Archive Hall · reading mode", 13.5, Color("#ffe1c2"), false, true))
	cn.add_child(KQUi.label("Any title opens its full text via \"Read full text\"", 11, KQUi.C_DIM, false))
	ch.add_child(cn)
	cv.add_child(ch)
	real_side_lbl = KQUi.label("Showing 0 posts.", 12, KQUi.C_MUTED, true)
	cv.add_child(real_side_lbl)
	cv.add_child(KQUi.label("These are real posts from the MADOC dataset, kept apart from the 20 curated game threads in the Archive.", 11.5, KQUi.C_DIM, true))

	_refresh_real_list(true)

func _refresh_real_list(reset_shown: bool) -> void:
	if real_list_box == null or not is_instance_valid(real_list_box):
		return
	if reset_shown:
		real_shown = 30
	var src_names: Array = ["All", "Reddit", "Bluesky"]
	var src: String = str(src_names[clampi(real_source_idx, 0, 2)])
	var torder: Array = DataStore.topic_order()
	var topic: String = "All"
	if real_topic_idx > 0 and real_topic_idx - 1 < torder.size():
		topic = str(torder[real_topic_idx - 1])
	var q: String = real_query.to_lower()
	real_filtered = []
	for it in DataStore.real_items:
		if src != "All" and str(it.get("source", "")) != src:
			continue
		if topic != "All":
			var tarr = it.get("topics", [])
			if typeof(tarr) == TYPE_ARRAY:
				if not tarr.has(topic):
					continue
			elif str(tarr).find(topic) < 0:
				continue
		if q != "":
			var hay: String = (str(it.get("title", "")) + " " + str(it.get("body", "")) + " " + str(it.get("community", ""))).to_lower()
			if hay.find(q) < 0:
				continue
		real_filtered.append(it)
	KQUi.clear_children(real_list_box)
	var upto: int = mini(real_shown, real_filtered.size())
	for i in range(upto):
		real_list_box.add_child(_real_card(real_filtered[i]))
	if real_filtered.is_empty():
		var empty_p := KQUi.panel(Color(0.045, 0.062, 0.102, 0.74), 13, 15.0, 18.0, KQUi.C_BORDER, 1)
		real_list_box.add_child(empty_p)
		var ev := KQUi.vbox(6)
		empty_p.add_child(ev)
		ev.add_child(KQUi.label("No matching posts.", 15, KQUi.C_TEXT, false, true))
		ev.add_child(KQUi.label("Try a shorter keyword, or hit \"Reset\" to return to all 20,274 posts.", 12.5, KQUi.C_MUTED, true))
		var rb := KQUi.button("Reset filters", true, true)
		rb.pressed.connect(func():
			real_source_idx = 0
			real_topic_idx = 0
			real_query = ""
			show_screen("real")
		)
		ev.add_child(rb)
	if real_count_lbl != null:
		real_count_lbl.text = "%d matches · showing %d" % [real_filtered.size(), upto]
	if real_more_btn != null:
		var more: int = real_filtered.size() - upto
		real_more_btn.visible = more > 0
		real_more_btn.text = "Load more (%d remaining)" % more
	if real_side_lbl != null:
		real_side_lbl.text = "Current filter: %d posts (%s) · reading only, never scored." % [real_filtered.size(), ("All sources" if src == "All" else src)]

func _real_card(it: Dictionary) -> PanelContainer:
	var src: String = str(it.get("source", "Bluesky"))
	var src_col: Color = Color("#ff8a4c") if src == "Reddit" else Color("#5fa8ff")
	var card := PanelContainer.new()
	var rsb := KQUi.style_flat(Color(0.042, 0.058, 0.096, 0.88), 13, 14.0, 10.0, Color(src_col.r, src_col.g, src_col.b, 0.26), 1)
	rsb.border_width_left = 3
	rsb.border_color = Color(src_col.r, src_col.g, src_col.b, 0.55)
	KQUi.shadow(rsb, Color(0, 0, 0, 0.22), 7, Vector2(0, 3))
	card.add_theme_stylebox_override("panel", rsb)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	KQUi.hover_lift(card, Color(src_col.r, src_col.g, src_col.b, 0.26), Color(src_col.r, src_col.g, src_col.b, 0.85), rsb, 1.022)
	var v := KQUi.vbox(4)
	card.add_child(v)
	var top := KQUi.hbox(7)
	v.add_child(top)
	top.add_child(KQUi.pill(src, src_col, Color(src_col.r, src_col.g, src_col.b, 0.14), 10))
	top.add_child(KQUi.pill("c/" + str(it.get("community", "bluesky")), Color("#d5dbe8"), Color(1, 1, 1, 0.05), 10))
	top.add_child(KQUi.label("%s · %d words" % [str(it.get("date", "")), int(it.get("words", 0))], 11, KQUi.C_DIM, false))
	var body: String = str(it.get("body", "")).strip_edges()
	if body == "":
		top.add_child(KQUi.pill("Title only", Color("#9aa6bb"), Color(1, 1, 1, 0.05), 10))
	top.add_child(KQUi.spacer(true))
	var read_b := KQUi.link_button("Read full text →", 12, src_col)
	read_b.pressed.connect(func(): show_real_modal(it))
	top.add_child(read_b)
	var title: String = str(it.get("title", "")).strip_edges()
	if title == "":
		title = "(untitled)"
	var tl := KQUi.label(title, 15, KQUi.C_TEXT, true, true, true)
	tl.max_lines_visible = 2
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(tl)
	if body != "":
		var sn := KQUi.label(_clip(body.replace("\n", " "), 170), 12, KQUi.C_MUTED, true)
		sn.max_lines_visible = 2
		sn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(sn)
	var bottom := KQUi.hflow(5, 5)
	v.add_child(bottom)
	var topics = it.get("topics", [])
	if typeof(topics) == TYPE_ARRAY:
		for k in range(mini(3, topics.size())):
			bottom.add_child(KQUi.pill("#" + str(topics[k]), Color("#9aa6bb"), Color(1, 1, 1, 0.04), 10))
	_panel_click(card, func(): show_real_modal(it))
	return card

func show_real_modal(it: Dictionary) -> void:
	var src: String = str(it.get("source", "Bluesky"))
	var m: Dictionary = _modal_begin(str(it.get("title", "(untitled)")), 860.0, 560.0, src.to_upper() + " · REAL THREAD")
	var body: VBoxContainer = m.body
	var meta_row := KQUi.hflow(6, 6)
	meta_row.add_child(KQUi.pill(src, Color("#ff8a4c") if src == "Reddit" else Color("#5fa8ff"), Color(1, 1, 1, 0.06), 10))
	meta_row.add_child(KQUi.pill("c/" + str(it.get("community", "bluesky")), Color("#d5dbe8"), Color(1, 1, 1, 0.05), 10))
	meta_row.add_child(KQUi.pill(str(it.get("date", "")), KQUi.C_MUTED, Color(1, 1, 1, 0.05), 10))
	meta_row.add_child(KQUi.pill("%d words · %d characters" % [int(it.get("words", 0)), int(it.get("chars", 0))], KQUi.C_MUTED, Color(1, 1, 1, 0.05), 10))
	body.add_child(meta_row)
	var topics = it.get("topics", [])
	if typeof(topics) == TYPE_ARRAY and not topics.is_empty():
		var tr := KQUi.hflow(5, 5)
		for t in topics:
			tr.add_child(KQUi.pill("#" + str(t), Color("#9aa6bb"), Color(1, 1, 1, 0.04), 10))
		body.add_child(tr)
	var txt: String = str(it.get("body", "")).strip_edges()
	if txt == "":
		body.add_child(KQUi.label("(MADOC kept only this post's title and metadata; the body is empty. Reading only, never scored.)", 13, KQUi.C_MUTED, true))
	else:
		for para in txt.split("\n"):
			if str(para).strip_edges() != "":
				body.add_child(KQUi.label(str(para), 13.5, Color("#d2d8e3"), true))
	body.add_child(KQUi.label("Real posts provide only title / body and topic tags; reading only — never scored and never counted toward game progress. For in-depth threads with comments, see the 20 curated game threads in the Archive.", 11.5, KQUi.C_DIM, true))
	var footer: HBoxContainer = m.footer
	var arch_b := KQUi.button("Open Archive →", false, true)
	arch_b.pressed.connect(func():
		_modal_close()
		show_screen("archive")
	)
	footer.add_child(arch_b)
	footer.add_child(KQUi.spacer(true))
	var close_b := KQUi.button("Close", false)
	close_b.pressed.connect(_modal_close)
	footer.add_child(close_b)

func _add_comments(parent: VBoxContainer, comments: Array, depth: int) -> void:
	if depth > 3:
		return
	for c in comments:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var authors: Dictionary = DataStore.authors()
		var aid: String = str(c.get("author", ""))
		var aname: String = str(authors.get(aid, {}).get("name", aid))
		var p := KQUi.panel(Color(1, 1, 1, 0.04) if depth == 0 else Color(1, 1, 1, 0.025), 10, 11.0, 8.0, Color(1, 1, 1, 0.065), 1)
		parent.add_child(p)
		var cv := KQUi.vbox(3)
		p.add_child(cv)
		var h := KQUi.hbox(7)
		cv.add_child(h)
		h.add_child(KQUi.label("u/" + aname, 12, KQUi.C_ORANGE_LIGHT if depth == 0 else KQUi.C_MUTED, false, true))
		h.add_child(KQUi.label("▲ %s" % str(c.get("votes", 0)), 11, KQUi.C_DIM, false))
		if depth > 0:
			h.add_child(KQUi.label("Reply", 10.5, KQUi.C_DIM, false))
		cv.add_child(KQUi.label(str(c.get("text", "")), 12.5, Color("#d2d8e3") if depth == 0 else KQUi.C_MUTED, true))
		var replies = c.get("replies", [])
		if typeof(replies) == TYPE_ARRAY and not replies.is_empty():
			var mc := MarginContainer.new()
			mc.add_theme_constant_override("margin_left", 24)
			mc.add_theme_constant_override("margin_top", 5)
			cv.add_child(mc)
			var rv := KQUi.vbox(5)
			rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mc.add_child(rv)
			_add_comments(rv, replies, depth + 1)

func _stage_index_for_post(post_id: String) -> int:
	var camp: Array = DataStore.campaign()
	for i in range(camp.size()):
		for tid in camp[i].get("threads", []):
			if str(tid) == post_id:
				return i
	return -1

func _enter_post_studio(post_id: String) -> void:
	var camp: Array = DataStore.campaign()
	for i in range(camp.size()):
		var th: Array = camp[i].get("threads", [])
		for j in range(th.size()):
			if str(th[j]) == post_id:
				if not _stage_unlocked(camp[i]):
					show_toast("%s is still locked: %d Karma needed." % [str(camp[i].get("name", "")), int(camp[i].get("unlockAt", 0))])
					return
				_enter_stage(i, j, false)
				return

# ============================================================ R14: read-post thread clues + notebook notes
func _thread_clue_for_stage_idx(idx: int) -> Dictionary:
	if idx < 0 or idx >= DataStore.campaign().size():
		return {}
	var sid: String = str(DataStore.campaign()[idx].get("id", ""))
	for c in DataStore.rpg_clues_for_stage(sid):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("kind", "")) == "thread":
			return c
	return {}

func _clue_kind_label(kind: String) -> String:
	match kind:
		"npc":
			return "Dialogue"
		"spot":
			return "Scene"
		"thread":
			return "read thread"
	return kind

func _clue_kind_color(kind: String) -> Color:
	match kind:
		"npc":
			return Color("#9e3b2f")
		"spot":
			return Color("#3f6670")
		"thread":
			return Color("#8a5f2c")
	return Color("#6f5c47")

func _clue_kind_hint(kind: String) -> String:
	match kind:
		"npc":
			return "Make a dialogue check with a scholar cat in the Five Gates"
		"spot":
			return "Click an investigation hotspot in the Five Gates"
		"thread":
			return "Open this gate's thread in the Writing Studio or the Archive"
	return "Keep investigating"

func _clue_kind_badge(text: String, col: Color, font_size: int = 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.13)
	sb.border_color = Color(col.r, col.g, col.b, 0.48)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 1.0
	p.add_theme_stylebox_override("panel", sb)
	var l := KQUi.label(text, font_size, col, false, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

func _refresh_studio_post_clue_hint() -> void:
	if studio_post_clue_lbl == null or not is_instance_valid(studio_post_clue_lbl):
		return
	var clue: Dictionary = _thread_clue_for_stage_idx(active_stage_idx)
	if clue.is_empty():
		return
	if RpgSystem.has_clue(save, str(clue.get("id", ""))):
		studio_post_clue_lbl.text = "✓ Reading clue found · \"%s\"" % str(clue.get("title", ""))
		studio_post_clue_lbl.add_theme_color_override("font_color", Color("#7fe3b0"))
	else:
		studio_post_clue_lbl.text = "◇ Open the thread to find this gate's reading clue (first time +8 XP)"
		studio_post_clue_lbl.add_theme_color_override("font_color", Color("#ffcf87"))

## Reading a game post from studio/archive discovers that gate's thread clue once (+8 XP via RpgSystem).
func _read_post_clue_unlock(post_id: String) -> Dictionary:
	post_modal_clue_result = {}
	post_modal_clue_card = null
	if current_screen != "studio" and current_screen != "archive":
		return {"ok": false, "new": false, "reason": "not_reading_surface", "post_id": post_id}
	var si: int = _stage_index_for_post(post_id)
	if si < 0:
		return {"ok": false, "new": false, "reason": "no_stage", "post_id": post_id}
	var clue: Dictionary = _thread_clue_for_stage_idx(si)
	if clue.is_empty():
		return {"ok": false, "new": false, "reason": "no_thread_clue", "post_id": post_id}
	var ds := get_node_or_null("/root/DataStore")
	var content: Dictionary = ds.rpg_content if ds != null else DataStore.rpg_content
	var res: Dictionary = RpgSystem.discover_clue(save, str(clue.get("id", "")), _rpg_rules_dict(), content)
	res["post_id"] = post_id
	res["stage_idx"] = si
	res["stage_id"] = str(DataStore.campaign()[si].get("id", ""))
	res["kind"] = "thread"
	post_modal_clue_result = res
	if bool(res.get("new", false)):
		write_save()
		refresh_header()
		_refresh_studio_post_clue_hint()
	return res

func _append_post_clue_card(body: VBoxContainer, unlock_res: Dictionary, clue: Dictionary, _accent: Color) -> void:
	if clue.is_empty() or not bool(unlock_res.get("ok", false)):
		return
	var new_unlock: bool = bool(unlock_res.get("new", false))
	var panel: KQPaperPanel = KQPaperPanel.new().setup("sheet", 15.0, 8.0)
	panel.name = "PostClueUnlockCard"
	panel.set_meta("v4_skip_subtree", true)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	post_modal_clue_card = panel
	body.add_child(panel)
	var v := KQUi.vbox(4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = Color("#4a3a28")
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	if new_unlock:
		var h := KQUi.hbox(8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(h)
		h.add_child(_clue_kind_badge("Reading clue", _clue_kind_color("thread"), 10))
		var tl := KQUi.label("✦ New clue · \"%s\"" % str(clue.get("title", "")), 16.0, c_ink, false, true, true)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tl)
		h.add_child(KQUi.label("+%d XP · first time found" % int(unlock_res.get("xp_gained", 0)), 12.0, c_ochre, false, true))
		var txt := KQUi.label(str(clue.get("text", "")), 12.5, c_soft, true)
		txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(txt)
		var vl: String = str(clue.get("voice_line", ""))
		if vl != "":
			var sk: String = str(clue.get("check", {}).get("skill", ""))
			var vname: String = str(_crpg_voice_defs().get(sk, {}).get("name", sk))
			var vl_lbl := KQUi.label("\"%s\" — whisper of %s" % [vl, vname], 12.0, c_ochre, true)
			vl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(vl_lbl)
		var lv: Dictionary = unlock_res.get("levelup", {})
		if int(lv.get("levels_gained", 0)) > 0:
			var lv_sum: String = _grant_summary_from_report(lv)
			var lv_txt: String = "Level up! Lv.%d · level rewards granted" % int(lv.get("new_level", 1))
			if lv_sum != "":
				lv_txt += "(%s)" % lv_sum
			lv_txt += "; spend skill points in the Character Sheet."
			v.add_child(KQUi.label(lv_txt, 12.0, KQUiV4.C_RUST, true))
	else:
		var h2 := KQUi.hbox(8)
		h2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(h2)
		h2.add_child(_clue_kind_badge("Reading clue", _clue_kind_color("thread"), 10))
		var tl2 := KQUi.label("✓ Found · \"%s\"" % str(clue.get("title", "")), 13.0, c_ink, false, true)
		tl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h2.add_child(tl2)
		h2.add_child(KQUi.label("No repeat XP", 11.0, c_soft, false))

func show_post_modal(post_id: String) -> void:
	var p: Dictionary = DataStore.get_post(post_id)
	if p.is_empty():
		return
	# R16: opening the original post marks this casebook question as read (persisted once).
	if RpgSystem.mark_post_read(save, post_id):
		write_save()
	var sub: Dictionary = DataStore.get_sub(str(p.get("sub", "")))
	var accent: Color = _sub_color(str(p.get("sub", "")))
	var m: Dictionary = _modal_begin(str(p.get("title", "")), 860.0, 690.0, "GAME THREAD · post & comments")
	var body: VBoxContainer = m.body
	var unlock_res: Dictionary = _read_post_clue_unlock(post_id)
	var meta_row := KQUi.hflow(6, 6)
	meta_row.add_child(KQUi.pill(str(sub.get("name", "")), accent, Color(accent.r, accent.g, accent.b, 0.14), 10))
	meta_row.add_child(KQUi.pill(str(p.get("flair", "Discussion")), Color("#d5dbe8"), Color(1, 1, 1, 0.05), 10))
	var authors: Dictionary = DataStore.authors()
	var aid: String = str(p.get("author", ""))
	meta_row.add_child(KQUi.pill("u/" + str(authors.get(aid, {}).get("name", aid)), KQUi.C_MUTED, Color(1, 1, 1, 0.05), 10))
	meta_row.add_child(KQUi.pill("%s h ago · ▲ %d upvotes" % [str(p.get("hours", p.get("time", ""))), int(p.get("score", 0))], KQUi.C_ORANGE_LIGHT, Color(1, 0.45, 0.2, 0.12), 10))
	body.add_child(meta_row)
	var unlocked_clue: Dictionary = {}
	if bool(unlock_res.get("ok", false)):
		unlocked_clue = _thread_clue_for_stage_idx(int(unlock_res.get("stage_idx", -1)))
	_append_post_clue_card(body, unlock_res, unlocked_clue, accent)
	if bool(unlock_res.get("new", false)):
		var ttl: String = str(unlocked_clue.get("title", ""))
		var tmsg: String = "Reading clue found · \"%s\" +%d XP" % [ttl, int(unlock_res.get("xp_gained", 0))]
		var lv: Dictionary = unlock_res.get("levelup", {})
		if int(lv.get("levels_gained", 0)) > 0:
			tmsg += " · Level up Lv.%d" % int(lv.get("new_level", 1))
		show_toast(tmsg, 3.0)
	var bp: Array = p.get("body", [])
	for para in bp:
		body.add_child(KQUi.label(str(para), 13.5, Color("#d2d8e3"), true))
	var kw: Array = p.get("keywords", [])
	if not kw.is_empty():
		var kr := KQUi.hflow(5, 5)
		for k in kw:
			kr.add_child(KQUi.pill("#" + str(k), Color("#9aa6bb"), Color(1, 1, 1, 0.04), 10))
		body.add_child(kr)
	body.add_child(KQUi.line_sep())
	var comments: Array = p.get("comments", [])
	body.add_child(KQUi.label("Comments · %d top-level comments (with nested replies)" % comments.size(), 14, KQUi.C_TEXT, false, true))
	_add_comments(body, comments, 0)

	var footer: HBoxContainer = m.footer
	var si: int = _stage_index_for_post(post_id)
	var unlocked: bool = si >= 0 and _stage_unlocked(DataStore.campaign()[si])
	if si >= 0:
		var go_b := KQUi.button("Write from this thread →" if unlocked else "Unlocks at %d Karma" % int(DataStore.campaign()[si].get("unlockAt", 0)), unlocked, false)
		go_b.disabled = not unlocked
		if unlocked:
			go_b.pressed.connect(func():
				_modal_close()
				_enter_post_studio(post_id)
			)
		footer.add_child(go_b)
	footer.add_child(KQUi.spacer(true))
	var close_b := KQUi.button("Close", false)
	close_b.pressed.connect(_modal_close)
	footer.add_child(close_b)

# ---- end of Game.gd
# ============================================================ R11: clue hotspots + 2d6 check modal
func set_rpg_rng_seed(s: int) -> void:
	if crpg_rng == null:
		crpg_rng = RandomNumberGenerator.new()
	crpg_rng.seed = s

func _on_crpg_hotspot_reached(clue_id: String) -> void:
	if current_screen != "adventure":
		return
	_crpg_start_clue_check(clue_id, "world")

func _crpg_stage_locked_state(stage_id: String) -> bool:
	var idx: int = RpgSystem.STAGE_ORDER.find(stage_id)
	if idx < 0 or idx >= DataStore.campaign().size():
		return false
	return not _stage_unlocked(DataStore.campaign()[idx])

func _crpg_hotspot_state_for(clue: Dictionary) -> String:
	var cid: String = str(clue.get("id", ""))
	if cid == "":
		return "available"
	if RpgSystem.has_clue(save, cid):
		return "found"
	var stage: String = str(clue.get("stage", ""))
	if _crpg_stage_locked_state(stage):
		return "locked"
	var chk = clue.get("check", {})
	if typeof(chk) != TYPE_DICTIONARY or chk.is_empty():
		return "available"
	var ctx := {"record_key": cid, "stage": stage}
	var blk: String = RpgSystem.check_block_reason(save, chk, ctx)
	if blk == "resolved":
		return "resolved"
	if blk == "once_only" or blk == "locked":
		return "locked"
	var checks = save.get("rpg", {}).get("checks", {})
	if typeof(checks) == TYPE_DICTIONARY and checks.has(cid):
		var rec = checks[cid]
		if typeof(rec) == TYPE_DICTIONARY and bool(rec.get("failed", false)):
			return "failed"
	return "available"

func _crpg_npc_clue_for_stage(idx: int) -> Dictionary:
	if idx < 0 or idx >= DataStore.campaign().size():
		return {}
	var sid: String = str(DataStore.campaign()[idx].get("id", ""))
	for c in DataStore.rpg_clues_for_stage(sid):
		if str(c.get("kind", "")) == "npc":
			return c
	return {}

func _crpg_add_npc_clue_choice(choices: VBoxContainer, idx: int) -> void:
	var clue: Dictionary = _crpg_npc_clue_for_stage(idx)
	if clue.is_empty():
		return
	var cid: String = str(clue.get("id", ""))
	var chk: Dictionary = clue.get("check", {})
	var rules: Dictionary = _rpg_rules_dict()
	var sk_def: Dictionary = rules.get("skills", {}).get(str(chk.get("skill", "")), {})
	var sk_name: String = str(sk_def.get("name", "Check"))
	var df_key: String = str(chk.get("difficulty", "medium"))
	var df_val: int = int(rules.get("difficulties", {}).get(df_key, 8))
	var df_lbl: String = str(rules.get("difficulty_labels", {}).get(df_key, df_key))
	var is_red: bool = str(chk.get("type", "white")) == "red"
	if RpgSystem.has_clue(save, cid):
		var done_lbl := KQUi.label("✓ Clue found · %s (%s)" % [str(clue.get("title", "")), sk_name], 12.0, Color("#7fe3b0"), true, true)
		choices.add_child(done_lbl)
		return
	var stage: String = str(clue.get("stage", ""))
	var blk: String = RpgSystem.check_block_reason(save, chk, {"record_key": cid, "stage": stage})
	if blk != "":
		var gone_lbl := KQUi.label("✕ Red check used up · %s (this gate has 2 other clues to find)" % str(clue.get("title", "")), 12.0, Color("#e0a090"), true, true)
		choices.add_child(gone_lbl)
		return
	var btext: String = "Check · %s (%s · %s %d · %s)" % [str(clue.get("title", "")), sk_name, df_lbl, df_val, "red" if is_red else "white"]
	_crpg_add_choice(choices, btext, false, func(): _crpg_start_clue_check(cid, "npc"))

func _crpg_start_clue_check(clue_id: String, _source: String = "") -> Dictionary:
	if current_screen != "adventure":
		return {}
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return {}
	var clue: Dictionary = ds.rpg_clue(clue_id)
	if clue.is_empty():
		return {}
	var stage: String = str(clue.get("stage", ""))
	if _crpg_stage_locked_state(stage):
		var idx: int = RpgSystem.STAGE_ORDER.find(stage)
		var need: int = int(DataStore.campaign()[idx].get("unlockAt", 0)) if idx >= 0 and idx < DataStore.campaign().size() else 0
		show_toast("This gate isn't unlocked yet: Karma ≥ %d needed (now %d)." % [need, int(save.get("karma", 0))])
		return {}
	if RpgSystem.has_clue(save, clue_id):
		show_toast("Clue found · %s" % str(clue.get("title", "")))
		return {}
	var chk = clue.get("check", {})
	if typeof(chk) != TYPE_DICTIONARY or chk.is_empty():
		return {}
	var ctx := {"record_key": clue_id, "stage": stage}
	var blk: String = RpgSystem.check_block_reason(save, chk, ctx)
	if blk != "":
		if blk == "once_only" or blk == "locked":
			show_toast("A red check is once per case — this clue has slipped past you.")
		else:
			show_toast("This check is already closed and succeeded.")
		return {}
	if crpg_dialog_open:
		crpg_check_return_npc = crpg_dialog_npc
		_crpg_close_dialogue()
	else:
		crpg_check_return_npc = ""
	if crpg_world != null:
		crpg_world.stop()
		crpg_world.input_locked = true
		crpg_world.set_nameplates_visible(false)
	_crpg_hide_tooltip()
	crpg_check_active = true
	crpg_check_clue_id = clue_id
	crpg_check_phase = "ready"
	crpg_check_result = {}
	crpg_check_discover = {}
	_motion_paper_pending = true
	_crpg_render_check_modal()
	return {"ok": true, "clue_id": clue_id}

func _crpg_paper_pill(text: String, fg: Color, font_size: int = 11) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(fg.r, fg.g, fg.b, 0.10)
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := KQUi.label(text, font_size, fg, false, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

func _crpg_render_check_modal() -> void:
	if not crpg_check_active or overlay_host == null:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var clue: Dictionary = ds.rpg_clue(crpg_check_clue_id)
	if clue.is_empty():
		return
	var rules: Dictionary = _rpg_rules_dict()
	var chk: Dictionary = clue.get("check", {})
	var stage: String = str(clue.get("stage", ""))
	var idx: int = RpgSystem.STAGE_ORDER.find(stage)
	if idx < 0:
		idx = 0
	var st: Dictionary = DataStore.campaign()[idx] if idx < DataStore.campaign().size() else {}
	var sk_id: String = str(chk.get("skill", "evidence"))
	var sk_def: Dictionary = rules.get("skills", {}).get(sk_id, {})
	var sk_name: String = str(sk_def.get("name", sk_id))
	var attr_id: String = str(sk_def.get("attribute", "intellect"))
	var attr_def: Dictionary = rules.get("attributes", {}).get(attr_id, {})
	var attr_name: String = str(attr_def.get("name", attr_id))
	var df_key: String = str(chk.get("difficulty", "medium"))
	var df_val: int = int(rules.get("difficulties", {}).get(df_key, 8))
	var df_lbl: String = str(rules.get("difficulty_labels", {}).get(df_key, df_key))
	var is_red: bool = str(chk.get("type", "white")) == "red"
	var stage_col: Color = KQUiV4.COMMUNITY_COLORS.get(stage, KQUiV4.C_OCHRE_DARK)
	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = KQUiV4.C_INK_SOFT
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	var c_rust: Color = KQUiV4.C_RUST
	var c_green: Color = Color("#2c7a60")
	var mods: Dictionary = RpgSystem.collect_modifiers(save, sk_id, rules, ds.rpg_content, {"stage": stage})
	var skill_val: int = int(mods.get("skill_value", 2))
	var attr_mod: int = int(mods.get("attribute_mod", 0))
	var attr_points: int = int(mods.get("attribute_value", 1))
	var total_mod: int = int(mods.get("total", 0))
	var kind: String = str(clue.get("kind", "npc"))
	var source_label: String = "Dialogue check"
	if kind == "spot":
		source_label = "Scene investigation"
	elif kind == "thread":
		source_label = "read thread"

	crpg_check_die = null
	crpg_check_status_lbl = null
	crpg_check_roll_btn = null
	crpg_check_close_btn = null
	KQUi.clear_children(overlay_host)

	var root := Control.new()
	root.name = "ClueCheckModal"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_host.add_child(root)
	crpg_check_root = root
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.018, 0.020, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel: KQPaperPanel = KQUiV4.paper_panel("paper", 30.0, 20.0)
	panel.name = "CheckPaper"
	panel.custom_minimum_size = Vector2(760, 0)
	panel.set_meta("v4_skip_subtree", true)
	center.add_child(panel)
	if _motion_paper_pending:
		_motion_paper_pending = false
		_motion_paper_in(panel, root)
	var vb := KQUi.vbox(8)
	vb.custom_minimum_size = Vector2(700, 0)
	panel.add_child(vb)

	# ---- header: type pill + gate pill + source + ESC hint
	var top := KQUi.hbox(8)
	top.add_child(_crpg_paper_pill(("Red check · once per case" if is_red else "White check · retry on failure"), (c_rust if is_red else c_ochre), 11))
	top.add_child(_crpg_paper_pill("Gate %d · %s" % [idx + 1, str(st.get("short", st.get("name", "")))], stage_col, 11))
	top.add_child(_crpg_paper_pill(source_label, c_soft, 11))
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("ESC to step away", 10.5, c_soft, false))
	vb.add_child(top)

	var title := KQUi.label("Check · %s" % str(clue.get("title", "")), 24, c_ink, false, true, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(title)
	var sub := KQUi.label("Skill: %s  ·  Difficulty: %s %d  ·  %s" % [sk_name, df_lbl, df_val, ("Red check closes on failure" if is_red else "White check can be retried")], 12.0, c_soft, true)
	vb.add_child(sub)
	vb.add_child(KQUiV4.divider(true, 10))

	# ---- center: dice + modifier breakdown
	var mid := KQUi.hbox(16)
	vb.add_child(mid)
	var left := KQUi.vbox(5)
	left.custom_minimum_size = Vector2(166, 0)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_child(left)
	var die_wrap := CenterContainer.new()
	die_wrap.custom_minimum_size = Vector2(166, 74)
	left.add_child(die_wrap)
	crpg_check_die = KQDieRoll.new()
	crpg_check_die.set_meta("v4_skip_subtree", true)
	if crpg_check_phase == "rolled" and not crpg_check_result.is_empty():
		var dice_now: Array = crpg_check_result.get("dice", [1, 1])
		crpg_check_die.set_result(int(dice_now[0]), int(dice_now[1]), "auto")
	else:
		crpg_check_die.setup(3, 4, "normal")
		crpg_check_die.modulate.a = 0.5
	die_wrap.add_child(crpg_check_die)
	crpg_check_die.roll_finished.connect(_on_crpg_check_die_finished)
	var dice_cap := KQUi.label("2d6 dice", 11.5, c_soft, false, true)
	dice_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(dice_cap)

	var right := KQUi.vbox(4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(right)
	right.add_child(KQUi.label("Skill · %s  +%d" % [sk_name, skill_val], 13.5, c_ink, false, true))
	var attr_line: String = "Attribute · %s %d  →  modifier %s%d" % [attr_name, attr_points, ("+" if attr_mod >= 0 else ""), attr_mod]
	right.add_child(KQUi.label(attr_line, 13.0, c_soft, false, true))
	var extra_parts: Array = []
	var br: Array = mods.get("breakdown", [])
	for e in br:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var src: String = str(e.get("source", ""))
		if src == "thought" or src == "item":
			extra_parts.append("%s +%d (%s)" % [str(e.get("label", "")), int(e.get("value", 0)), ("Thought" if src == "thought" else "Stationery")])
	var bonus_line: String = "Extra modifiers · none" if extra_parts.is_empty() else "Extra modifiers · " + ", ".join(extra_parts)
	var bonus_l := KQUi.label(bonus_line, 12.5, c_soft, true)
	right.add_child(bonus_l)
	var formula := KQUi.label("2d6 + %d  ≥  difficulty %d" % [total_mod, df_val], 22, c_ink, false, true, true)
	right.add_child(formula)
	var tip_txt: String = "Double 6 always passes (critical: +1 inspiration · +3 reputation)  ·  double 1 always fails (fumble: +1 inspiration)"
	right.add_child(KQUi.label(tip_txt, 11.0, c_soft, true))

	# ---- result / clue card
	var verdict_col: Color = c_ochre
	var card_bg: Color = Color(0.12, 0.10, 0.07, 0.055)
	var card_border: Color = Color(0.45, 0.35, 0.22, 0.32)
	var res_card := PanelContainer.new()
	if crpg_check_phase == "rolled" and not crpg_check_result.is_empty():
		if bool(crpg_check_result.get("crit_success", false)):
			verdict_col = Color("#8a5a1f")
		elif bool(crpg_check_result.get("success", false)):
			verdict_col = c_green
		else:
			verdict_col = c_rust
		card_bg = Color(verdict_col.r, verdict_col.g, verdict_col.b, 0.10)
		card_border = Color(verdict_col.r, verdict_col.g, verdict_col.b, 0.55)
	res_card.add_theme_stylebox_override("panel", KQUi.style_flat(card_bg, 10, 14.0, 10.0, card_border, 1))
	res_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(res_card)
	var rc := KQUi.vbox(6)
	rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_card.add_child(rc)

	if crpg_check_phase != "rolled" or crpg_check_result.is_empty():
		crpg_check_status_lbl = KQUi.label("Click \"Roll · 2d6\" and let the six inner voices stake the bet for you.", 14, c_soft, true)
		rc.add_child(crpg_check_status_lbl)
		rc.add_child(KQUi.label("Check formula: 2d6 + skill + attribute modifier + thought/stationery modifiers. A passed check opens the clue; first-time finds also give 8 XP.", 11.5, c_soft, true))
	else:
		var r: Dictionary = crpg_check_result
		var dices: Array = r.get("dice", [1, 1])
		var d1: int = int(dices[0])
		var d2: int = int(dices[1])
		var crit_s: bool = bool(r.get("crit_success", false))
		var crit_f: bool = bool(r.get("crit_fail", false))
		var ok: bool = bool(r.get("success", false))
		var verdict: String = "Check failed"
		if crit_s:
			verdict = "Critical success!"
		elif ok:
			verdict = "Check passed"
		elif crit_f:
			verdict = "Critical failure…"
		var head_r := KQUi.hbox(8)
		head_r.add_child(KQUi.label(verdict, 23, verdict_col, false, true, true))
		head_r.add_child(_crpg_paper_pill(("Red check" if is_red else "White check"), verdict_col, 10))
		if crit_s:
			head_r.add_child(_crpg_paper_pill("Double 6 · fate flips for you", verdict_col, 10))
		elif crit_f:
			head_r.add_child(_crpg_paper_pill("Double 1 · even failure pays", verdict_col, 10))
		head_r.add_child(KQUi.spacer(true))
		var sum_txt: String = "%d + %d + %d = %d" % [d1, d2, int(r.get("mod_total", 0)), int(r.get("total", 0))]
		var cmp_txt: String = "≥" if int(r.get("total", 0)) >= int(r.get("difficulty", 8)) else "<"
		head_r.add_child(KQUi.label("%s %s %d" % [sum_txt, cmp_txt, int(r.get("difficulty", 8))], 16, c_ink, false, true, true))
		rc.add_child(head_r)
		var lines: Array = []
		if ok:
			lines.append("Check passed: +%d XP." % int(r.get("xp_gained", 0)))
			if bool(crpg_check_discover.get("new", false)):
				lines.append("Clue found for the first time: +%d XP." % int(crpg_check_discover.get("xp_gained", 0)))
			if crit_s:
				lines.append("Double 6 critical: +%d inspiration, +3 gate reputation." % int(r.get("inspiration_gained", 0)))
			var lv: Dictionary = r.get("levelup", {})
			if int(lv.get("levels_gained", 0)) > 0:
				var lg16: Dictionary = r.get("level_grant", {})
				var lv_sum: String = str(lg16.get("summary", "")) if not lg16.is_empty() else _grant_summary_from_report(lv)
				var lv_txt: String = "Level up! Lv.%d — level rewards granted" % int(lv.get("new_level", 1))
				if lv_sum != "":
					lv_txt += "(%s)" % lv_sum
				lv_txt += "(spend skill points in the Character Sheet)."
				lines.append(lv_txt)
		else:
			if crit_f:
				lines.append("Double 1 always fails, but failure pays too: +%d inspiration." % int(r.get("inspiration_gained", 0)))
			if is_red:
				lines.append("A red check is once per case — this clue is gone. This gate still has 2 other clues to find.")
			else:
				var insp_gain: int = int(r.get("inspiration_gained", 0))
				if insp_gain > 0 and not crit_f:
					lines.append("Consolation: +%d inspiration." % insp_gain)
				lines.append("A failed white check can be retried: raise skills or change thoughts/stationery, then come back.")
		rc.add_child(KQUi.label("\n".join(lines), 13.0, c_ink, true))
		if ok:
			var cc := PanelContainer.new()
			cc.add_theme_stylebox_override("panel", KQUi.style_flat(Color(0.90, 0.85, 0.74, 0.52), 8, 12.0, 8.0, Color(0.45, 0.35, 0.22, 0.42), 1))
			cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rc.add_child(cc)
			var cvb := KQUi.vbox(4)
			cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cc.add_child(cvb)
			var chd := KQUi.hbox(6)
			chd.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chd.add_child(KQUi.label("◆ Clue found", 12.5, verdict_col, false, true))
			chd.add_child(KQUi.label(str(clue.get("title", "")), 17, c_ink, false, true, true))
			cvb.add_child(chd)
			cvb.add_child(KQUi.label(str(clue.get("text", "")), 12.5, c_soft, true))
			var vd: Dictionary = _crpg_voice_defs()
			var vname: String = str(vd.get(sk_id, {}).get("name", sk_name))
			cvb.add_child(KQUi.label("\"%s\" — whisper of %s" % [str(clue.get("voice_line", "")), vname], 12.5, c_ochre, true))

	# ---- footer buttons
	var foot := KQUi.hbox(10)
	vb.add_child(foot)
	var fhint := KQUi.label(("Red check · once per case" if is_red else "White check · retry on failure"), 11, c_soft, false, true)
	fhint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fhint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(fhint)
	if crpg_check_phase == "rolled" and not crpg_check_result.is_empty():
		var was_ok: bool = bool(crpg_check_result.get("success", false))
		if was_ok:
			crpg_check_close_btn = KQUiV4.ink_button("Take the clue →", "primary")
			crpg_check_close_btn.pressed.connect(func(): _crpg_close_check_modal())
			foot.add_child(crpg_check_close_btn)
		else:
			var can_retry: bool = RpgSystem.can_attempt_check(save, chk, {"record_key": crpg_check_clue_id, "stage": stage})
			if can_retry:
				crpg_check_roll_btn = KQUiV4.ink_button("Try again · 2d6", "primary")
				crpg_check_roll_btn.pressed.connect(func(): _crpg_retry_check())
				foot.add_child(crpg_check_roll_btn)
			crpg_check_close_btn = KQUiV4.ink_button(("Come back later" if can_retry else "Got it"), ("ghost" if can_retry else "secondary"))
			crpg_check_close_btn.pressed.connect(func(): _crpg_close_check_modal())
			foot.add_child(crpg_check_close_btn)
	else:
		crpg_check_roll_btn = KQUiV4.ink_button("Roll · 2d6", "primary")
		crpg_check_roll_btn.pressed.connect(func(): _crpg_roll_check(true, []))
		foot.add_child(crpg_check_roll_btn)
		crpg_check_close_btn = KQUiV4.ink_button("Not now", "ghost")
		crpg_check_close_btn.pressed.connect(func(): _crpg_close_check_modal())
		foot.add_child(crpg_check_close_btn)

func _crpg_roll_check(animate: bool = true, forced_dice: Array = []) -> Dictionary:
	if not crpg_check_active or crpg_check_phase != "ready":
		return {}
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return {}
	var clue: Dictionary = ds.rpg_clue(crpg_check_clue_id)
	if clue.is_empty():
		return {}
	var chk: Dictionary = clue.get("check", {})
	var stage: String = str(clue.get("stage", ""))
	var rules: Dictionary = _rpg_rules_dict()
	var dice: Array = forced_dice.duplicate()
	if dice.size() < 2:
		if crpg_rng == null:
			crpg_rng = RandomNumberGenerator.new()
			crpg_rng.randomize()
		dice = [crpg_rng.randi_range(1, 6), crpg_rng.randi_range(1, 6)]
	var check_def: Dictionary = chk.duplicate(true)
	check_def["stage"] = stage
	var ctx := {"record_key": crpg_check_clue_id, "stage": stage}
	var res: Dictionary = RpgSystem.resolve_check(save, check_def, rules, ds.rpg_content, dice, ctx)
	if bool(res.get("blocked", false)):
		crpg_check_result = res
		crpg_check_phase = "rolled"
		_play_sfx("error")
		_crpg_render_check_modal()
		return res
	crpg_check_result = res
	_play_sfx("success" if bool(res.get("success", false)) else "error")
	var disc: Dictionary = {}
	if bool(res.get("success", false)):
		disc = RpgSystem.discover_clue(save, crpg_check_clue_id, rules, ds.rpg_content)
	crpg_check_discover = disc
	# R16: funnel check + clue XP reports through the shared level-reward aggregator.
	var check_grant16: Dictionary = _grant_level_rewards([res.get("levelup", {}), disc.get("levelup", {})])
	if bool(check_grant16.get("ok", false)):
		crpg_check_result["level_grant"] = check_grant16
	write_save()
	refresh_header()
	crpg_check_phase = "rolling"
	if crpg_check_status_lbl != null and is_instance_valid(crpg_check_status_lbl):
		crpg_check_status_lbl.text = "Dice are rolling… all six voices hold their breath."
		crpg_check_status_lbl.add_theme_color_override("font_color", KQUiV4.C_OCHRE_DARK)
	if crpg_check_roll_btn != null and is_instance_valid(crpg_check_roll_btn):
		crpg_check_roll_btn.disabled = true
		crpg_check_roll_btn.text = "Rolling…"
	if crpg_check_close_btn != null and is_instance_valid(crpg_check_close_btn):
		crpg_check_close_btn.disabled = true
	_crpg_sync_world_state()
	_crpg_refresh_tracker()
	_crpg_refresh_minimap()
	if crpg_check_die != null and is_instance_valid(crpg_check_die):
		crpg_check_die.modulate.a = 1.0
		crpg_check_die.roll(int(dice[0]), int(dice[1]), "auto", animate)
		if not animate and crpg_check_active and crpg_check_phase == "rolling":
			_on_crpg_check_die_finished(int(dice[0]), int(dice[1]))
	else:
		crpg_check_phase = "rolled"
		_crpg_render_check_modal()
	return res

func _on_crpg_check_die_finished(_dice_a: int, _dice_b: int) -> void:
	if not crpg_check_active or crpg_check_phase != "rolling":
		return
	crpg_check_phase = "rolled"
	_crpg_render_check_modal()

func _crpg_retry_check() -> void:
	if not crpg_check_active:
		return
	crpg_check_phase = "ready"
	crpg_check_result = {}
	crpg_check_discover = {}
	_crpg_render_check_modal()
	_crpg_roll_check(true, [])

func _crpg_close_check_modal() -> void:
	if not crpg_check_active and (overlay_host == null or overlay_host.get_child_count() == 0):
		return
	var ret_npc: String = crpg_check_return_npc
	crpg_check_return_npc = ""
	_motion_paper_pending = false
	crpg_check_active = false
	crpg_check_phase = "ready"
	crpg_check_clue_id = ""
	crpg_check_result = {}
	crpg_check_discover = {}
	crpg_check_die = null
	crpg_check_status_lbl = null
	crpg_check_roll_btn = null
	crpg_check_close_btn = null
	crpg_check_root = null
	if overlay_host != null:
		KQUi.clear_children(overlay_host)
	if crpg_world != null:
		crpg_world.input_locked = false
		if current_screen == "adventure":
			crpg_world.set_nameplates_visible(true)
		_crpg_hide_tooltip()
	if current_screen == "adventure":
		_crpg_refresh_all()
		if ret_npc != "":
			_crpg_open_dialogue(ret_npc, false)

# ============================================================ R12 character panel (attributes / skills / XP / reputation)
func _char_panel_reset_state() -> void:
	char_panel_open = false
	char_panel_root = null
	char_panel_paper = null
	char_xp_bar = null
	char_xp_info_lbl = null
	char_skill_points_lbl = null
	char_attr_points_lbl = null
	char_skill_rows = {}
	char_attr_rows = {}
	char_attr_plus = {}
	char_rep_rows = {}
	char_hint_lbl = null
	char_reset_btn = null
	char_close_btn = null

func _char_color(hex: String, fallback: Color) -> Color:
	var h: String = hex.strip_edges()
	if h == "":
		return fallback
	var c: Color = Color(h)
	if c.a <= 0.01:
		return fallback
	return c

func show_character_panel() -> void:
	if overlay_host == null or crpg_check_active:
		return
	if thought_panel_open:
		_thought_panel_reset_state()
	if casebook_panel_open:
		_casebook_panel_reset_state()
	if shop_panel_open:
		_shop_panel_reset_state()
	if char_panel_open:
		_render_character_panel()
		return
	char_panel_open = true
	_motion_paper_pending = true
	if current_screen == "adventure" and crpg_world != null:
		crpg_world.stop()
		crpg_world.input_locked = true
		crpg_world.set_nameplates_visible(false)
		_crpg_hide_tooltip()
	_render_character_panel()

func close_character_panel() -> void:
	if not char_panel_open:
		return
	_motion_paper_pending = false
	_char_panel_reset_state()
	if overlay_host != null:
		KQUi.clear_children(overlay_host)
	if crpg_world != null:
		crpg_world.input_locked = false
		if current_screen == "adventure":
			crpg_world.set_nameplates_visible(not crpg_dialog_open)
			crpg_world.stop()
		_crpg_hide_tooltip()
	if current_screen == "adventure":
		_crpg_refresh_all()

func _char_build_attr_row(attr_id: String, adef: Dictionary, val: int, max_attr: int, attr_points: int,
		rules: Dictionary, accent: Color) -> PanelContainer:
	var c_bone: Color = KQUiV4.C_BONE
	var row := PanelContainer.new()
	row.name = "AttrRow_" + attr_id
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := KQUi.style_flat(Color(0.07, 0.105, 0.095, 0.72), 6, 10.0, 5.0, Color(accent.r, accent.g, accent.b, 0.45), 1)
	sb.border_width_left = 3
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.90)
	row.add_theme_stylebox_override("panel", sb)
	var rh := KQUi.hbox(8)
	row.add_child(rh)
	var tv := KQUi.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rh.add_child(tv)
	var top := KQUi.hbox(6)
	top.add_child(KQUi.label(str(adef.get("name", attr_id)), 14.5, c_bone, false, true, true))
	top.add_child(KQUi.label(str(adef.get("en", attr_id.to_upper())), 9.0, Color(c_bone.r, c_bone.g, c_bone.b, 0.46), false, false))
	var attr_skills: Array = adef.get("skills", [])
	var names: Array = []
	for sid in attr_skills:
		var sd: Dictionary = rules.get("skills", {}).get(str(sid), {})
		names.append(str(sd.get("name", sid)))
	if not names.is_empty():
		top.add_child(KQUi.label("Governs " + " · ".join(names), 10.0, Color(c_bone.r, c_bone.g, c_bone.b, 0.60), false, false))
	tv.add_child(top)
	var desc: String = str(adef.get("desc", ""))
	if desc != "":
		var dl := KQUi.label(desc, 10.2, Color(c_bone.r, c_bone.g, c_bone.b, 0.56), false, false)
		dl.clip_text = true
		dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(dl)
	var mod: int = RpgSystem.attribute_modifier(val, rules)
	var mod_txt: String = ("modifier +%d" % mod) if mod >= 0 else ("modifier %d" % mod)
	var mod_l := KQUi.label(mod_txt, 11.5, KQUiV4.C_OCHRE_LIGHT, false, true)
	mod_l.custom_minimum_size.x = 54
	mod_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mod_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rh.add_child(mod_l)
	var pips = KQSkillRow.Pips.new()
	pips.custom_minimum_size = Vector2(54, 18)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.set_state(val, max_attr, accent)
	rh.add_child(pips)
	var vl := KQUi.label("%d/%d" % [val, max_attr], 13.0, c_bone, false, true)
	vl.custom_minimum_size.x = 28
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rh.add_child(vl)
	var plus: KQInkButton = KQUiV4.ink_button("+", "primary", true)
	plus.name = "AttrPlus_" + attr_id
	plus.custom_minimum_size = Vector2(30, 30)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.tooltip_text = "Spend 1 attribute point (now %d/%d)" % [val, max_attr]
	plus.visible = attr_points > 0
	plus.disabled = not (attr_points > 0 and val < max_attr)
	plus.pressed.connect(_char_spend_attr.bind(attr_id))
	rh.add_child(plus)
	char_attr_rows[attr_id] = row
	char_attr_plus[attr_id] = plus
	return row

func _char_build_rep_row(stage_id: String, info: Dictionary, rep: int, tier_label: String, accent: Color) -> HBoxContainer:
	var row := KQUi.hbox(6)
	row.name = "RepRow_" + stage_id
	row.custom_minimum_size.y = 22
	var bar := ColorRect.new()
	bar.color = accent
	bar.custom_minimum_size = Vector2(3, 14)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var nm := KQUi.label(str(info.get("name", stage_id)), 12.5, KQUiV4.C_INK, false, true)
	nm.custom_minimum_size.x = 54
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nm)
	var pb: ProgressBar = KQUi.progress(float(rep), 100.0, accent, 6.0)
	pb.add_theme_stylebox_override("background", KQUi.style_flat(Color(0.10, 0.085, 0.06, 0.14), 3, 0.0, 0.0))
	pb.add_theme_stylebox_override("fill", KQUi.style_flat(accent, 3, 0.0, 0.0))
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pb)
	var vl := KQUi.label("%d" % rep, 12.5, KQUiV4.C_INK, false, true)
	vl.custom_minimum_size.x = 26
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(vl)
	var tl := KQUi.label(tier_label, 10.5, KQUiV4.C_INK_SOFT, false, true)
	tl.custom_minimum_size.x = 54
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tl)
	char_rep_rows[stage_id] = row
	return row

func _render_character_panel() -> void:
	if not char_panel_open or overlay_host == null:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	RpgSystem.ensure_rpg(save, rules, content)
	var rpg: Dictionary = save.get("rpg", {})
	var prog: Dictionary = RpgSystem.xp_progress(save, rules)
	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = KQUiV4.C_INK_SOFT
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	var c_green: Color = Color("#2c7a60")
	var c_rust: Color = KQUiV4.C_RUST
	_char_panel_reset_state()
	char_panel_open = true
	KQUi.clear_children(overlay_host)

	var root := Control.new()
	root.name = "CharacterPanel"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_host.add_child(root)
	char_panel_root = root
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.018, 0.020, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel: KQPaperPanel = KQUiV4.paper_panel("paper", 30.0, 16.0)
	panel.name = "CharacterPaper"
	panel.custom_minimum_size = Vector2(1120, 0)
	panel.set_meta("v4_skip_subtree", true)
	center.add_child(panel)
	if _motion_paper_pending:
		_motion_paper_pending = false
		_motion_paper_in(panel, root)
	char_panel_paper = panel
	var vb := KQUi.vbox(7)
	vb.custom_minimum_size = Vector2(1060, 0)
	panel.add_child(vb)

	# ---- top pills + close hint
	var top := KQUi.hbox(8)
	top.add_child(_crpg_paper_pill("CHARACTER SHEET", c_ochre, 11))
	top.add_child(_crpg_paper_pill("Level Lv.%d" % int(prog.get("level", 1)), c_green, 11))
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("ESC to close", 10.5, c_soft, false))
	vb.add_child(top)

	# ---- identity row
	var head := KQUi.hbox(14)
	vb.add_child(head)
	var av_box := PanelContainer.new()
	av_box.add_theme_stylebox_override("panel", KQUi.style_flat(KQUiV4.C_NIGHT, 8, 3.0, 3.0, KQUiV4.C_OCHRE_DARK, 2))
	av_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av_box.add_child(_avatar_tex(str(save.get("avatar", "user_op")), 64))
	head.add_child(av_box)
	var hv := KQUi.vbox(2)
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(hv)
	hv.add_child(KQUi.label(str(save.get("user", "u/quill_novice")), 25, c_ink, false, true, true))
	var clue_n: int = RpgSystem.clue_count(save, "", content)
	var sub_txt: String = "Karma %d  ·  Coins %d  ·  Inspiration %d  ·  Clues %d/%d" % [
		int(save.get("karma", 0)), int(save.get("coins", 0)), int(save.get("inspiration", 0)),
		clue_n, ds.rpg_clues().size()
	]
	hv.add_child(KQUi.label(sub_txt, 12.0, c_soft, false, true))
	var sp: int = int(rpg.get("skill_points", 0))
	var ap: int = int(rpg.get("attr_points", 0))
	var pts_v := KQUi.vbox(2)
	pts_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pts_v.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(pts_v)
	char_skill_points_lbl = KQUi.label("Skill points %d" % sp, 14.0, (c_green if sp > 0 else c_soft), false, true)
	char_skill_points_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pts_v.add_child(char_skill_points_lbl)
	char_attr_points_lbl = KQUi.label("Attribute points %d" % ap, 14.0, (c_rust if ap > 0 else c_soft), false, true)
	char_attr_points_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pts_v.add_child(char_attr_points_lbl)

	# ---- XP strip (dark ink-green plate so the v4 XP bar reads clearly)
	var xp_strip: KQPaperPanel = KQUiV4.paper_panel("dark", 16.0, 7.0)
	xp_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_strip.set_meta("v4_skip_subtree", true)
	vb.add_child(xp_strip)
	var xh := KQUi.hbox(12)
	xh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_strip.add_child(xh)
	char_xp_bar = KQUiV4.xp_bar(int(prog.get("level", 1)), int(prog.get("into_level", 0)), maxi(1, int(prog.get("need", 80))))
	char_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	char_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xh.add_child(char_xp_bar)
	var xinfo: String = "Max level Lv.%d" % int(prog.get("level", 1)) if int(prog.get("need", 0)) <= 0 else "%d XP to next level  ·  total XP %d" % [int(prog.get("to_next", 0)), int(prog.get("xp", 0))]
	char_xp_info_lbl = KQUi.label(xinfo, 12.5, KQUiV4.C_PAPER_LIGHT, false, true)
	char_xp_info_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xh.add_child(char_xp_info_lbl)
	vb.add_child(KQUiV4.divider(true, 10))

	# ---- body: left attributes + reputation | right skills
	var body := KQUi.hbox(18)
	vb.add_child(body)
	var left := KQUi.vbox(6)
	left.custom_minimum_size = Vector2(408, 0)
	body.add_child(left)

	var ah := KQUi.hbox(6)
	ah.add_child(KQUi.label("◆ ATTRIBUTES", 15.0, c_ink, false, true, true))
	ah.add_child(KQUi.spacer(true))
	ah.add_child(KQUi.label("+1 modifier per point", 10.5, c_soft, false, true))
	left.add_child(ah)
	var max_attr: int = int(rules.get("attribute_rules", {}).get("max", 3))
	var attr_order: Array = rules.get("attribute_order", KQUiV4.ATTRIBUTE_ORDER)
	for attr_id_v in attr_order:
		var attr_id: String = str(attr_id_v)
		var adef: Dictionary = rules.get("attributes", {}).get(attr_id, {})
		var acol: Color = _char_color(str(adef.get("color", "#6f8f9a")), KQUiV4.C_OCHRE_DARK)
		var aval: int = int(rpg.get("attributes", {}).get(attr_id, 1))
		left.add_child(_char_build_attr_row(attr_id, adef, aval, max_attr, ap, rules, acol))

	var rhead := KQUi.hbox(6)
	rhead.add_child(KQUi.label("◆ REPUTATION", 15.0, c_ink, false, true, true))
	rhead.add_child(KQUi.spacer(true))
	rhead.add_child(KQUi.label("Case closed +10 · first 85+ +5 · double 6 +3", 10.0, c_soft, false, true))
	left.add_child(rhead)
	for stage_v in RpgSystem.STAGE_ORDER:
		var stage_id: String = str(stage_v)
		var info: Dictionary = ds.rpg_reputation_info(stage_id)
		if info.is_empty():
			info = {"name": stage_id}
		var rcol: Color = _char_color(str(info.get("color", "#6f8f9a")), KQUiV4.C_OCHRE_DARK)
		var rep_val: int = RpgSystem.get_reputation(save, stage_id)
		var tier_lbl: String = str(RpgSystem.reputation_tier(rep_val, content).get("label", "Curious Stranger"))
		left.add_child(_char_build_rep_row(stage_id, info, rep_val, tier_lbl, rcol))

	var right := KQUi.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var sh := KQUi.hbox(8)
	sh.add_child(KQUi.label("◆ SKILLS", 15.0, c_ink, false, true, true))
	sh.add_child(KQUi.spacer(true))
	var spent: int = int(rpg.get("skill_points_spent", 0))
	var reset_cost: int = int(rules.get("skill_rules", {}).get("reset_coins", 20))
	char_reset_btn = KQUiV4.ink_button("Reset skills · %d coins" % reset_cost, "ghost", true)
	char_reset_btn.name = "ResetSkillsBtn"
	char_reset_btn.disabled = spent <= 0 or int(save.get("coins", 0)) < reset_cost
	char_reset_btn.tooltip_text = "Spend %d coins to refund every skill point spent (currently %d spent)" % [reset_cost, spent]
	char_reset_btn.pressed.connect(_char_reset_skills)
	sh.add_child(char_reset_btn)
	right.add_child(sh)

	var s_points: int = int(rpg.get("skill_points", 0))
	var point_cost: int = int(rules.get("skill_rules", {}).get("point_cost", 1))
	var skill_order: Array = rules.get("skill_order", KQUiV4.SKILL_IDS)
	for sid_v in skill_order:
		var sid: String = str(sid_v)
		var sdef: Dictionary = rules.get("skills", {}).get(sid, {})
		var scol: Color = _char_color(str(sdef.get("color", "#6f8f9a")), KQUiV4.C_OCHRE_DARK)
		var sval: int = int(rpg.get("skills", {}).get(sid, 2))
		var scap: int = RpgSystem.skill_cap(rpg, sid, rules)
		var can_add: bool = s_points >= point_cost and sval < scap
		var row: KQSkillRow = KQUiV4.skill_row(sid, str(sdef.get("name", sid)), str(sdef.get("en", sid.to_upper())), scol, sval, scap, can_add)
		row.name = "SkillRow_" + sid
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.set_meta("v4_skip_subtree", true)
		row.plus_pressed.connect(_char_spend_skill)
		right.add_child(row)
		char_skill_rows[sid] = row

	var hint_p := PanelContainer.new()
	hint_p.add_theme_stylebox_override("panel", KQUi.style_flat(Color(0.12, 0.10, 0.07, 0.06), 8, 12.0, 7.0, Color(0.35, 0.28, 0.18, 0.28), 1))
	hint_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(hint_p)
	if sp > 0 or ap > 0:
		char_hint_lbl = KQUi.label("Available: %d skill points / %d attribute points. Click \"+\" on a row to spend and save instantly; +1 skill point per level, +1 attribute point every 4 levels." % [sp, ap], 11.5, c_ochre, true, true)
	else:
		char_hint_lbl = KQUi.label("+1 skill point per level, +1 attribute point every 4 levels; an attribute above 1 raises the cap of the skills it governs from 6 to 7. Resetting skills costs %d coins and refunds every point spent." % reset_cost, 11.5, c_soft, true)
	hint_p.add_child(char_hint_lbl)

	# ---- footer
	var foot := KQUi.hbox(10)
	vb.add_child(foot)
	var fl := KQUi.label("Points save instantly · migrated old saves show their skill points here", 11.0, c_soft, false, true)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(fl)
	var shop_n: int = int(RpgSystem.stationery_summary(save, rules, content).get("equipped_count", 0))
	var sh_btn: KQInkButton = KQUiV4.ink_button("Bookstall · stationery %d/4" % shop_n, "secondary", true)
	sh_btn.name = "CharShopBtn"
	sh_btn.tooltip_text = "Open the Five Gates Bookstall: buy and equip 4 stationery slots (nib / ink / paper / lamp) with coins"
	sh_btn.pressed.connect(show_stationery_shop)
	foot.add_child(sh_btn)
	var th_btn: KQInkButton = KQUiV4.ink_button("Thought Cabinet · %d/%d" % [(rpg.get("thoughts_equipped", []) as Array).size(), RpgSystem.thought_slots_unlocked(save, rules)], "secondary", true)
	th_btn.name = "CharThoughtBtn"
	th_btn.tooltip_text = "Open the Thought Cabinet: equip / unequip thoughts (1/2/3 slots unlocked by level)"
	th_btn.pressed.connect(show_thought_cabinet)
	foot.add_child(th_btn)
	char_close_btn = KQUiV4.ink_button("Close ×", "secondary")
	char_close_btn.name = "CharCloseBtn"
	char_close_btn.pressed.connect(close_character_panel)
	foot.add_child(char_close_btn)

func _char_spend_skill(skill_id: String) -> void:
	if not char_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules() if ds != null else {}
	var res: Dictionary = RpgSystem.spend_skill_point(save, skill_id, rules)
	if not bool(res.get("ok", false)):
		var why: String = str(res.get("reason", ""))
		if why == "no_points":
			show_toast("No skill points to spend: you gain 1 per level.")
		elif why == "cap":
			show_toast("This skill is at its current cap %d: raise the governing attribute to lift the cap from 6 to 7." % int(res.get("cap", 6)))
		else:
			show_toast("Can't spend a skill point.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_character_panel()
	var sname: String = str(rules.get("skills", {}).get(skill_id, {}).get("name", skill_id))
	show_toast("Skill point spent: %s → %d (%d left)" % [sname, int(res.get("value", 0)), int(res.get("points_left", 0))])

func _char_spend_attr(attr_id: String) -> void:
	if not char_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules() if ds != null else {}
	var res: Dictionary = RpgSystem.spend_attr_point(save, attr_id, rules)
	if not bool(res.get("ok", false)):
		var why: String = str(res.get("reason", ""))
		if why == "no_points":
			show_toast("No attribute points to spend: you gain 1 every 4 levels.")
		elif why == "cap":
			show_toast("This attribute is at its cap %d." % int(res.get("cap", 3)))
		else:
			show_toast("Can't spend an attribute point.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_character_panel()
	var adef: Dictionary = rules.get("attributes", {}).get(attr_id, {})
	var aname: String = str(adef.get("name", attr_id))
	var mod: int = RpgSystem.attribute_modifier(int(res.get("value", 1)), rules)
	var mod_txt: String = ("+%d" % mod) if mod >= 0 else str(mod)
	show_toast("Attribute raised: %s → %d (modifier %s · governed skills cap 7)" % [aname, int(res.get("value", 1)), mod_txt])

func _char_reset_skills() -> void:
	if not char_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules() if ds != null else {}
	var rpg: Dictionary = save.get("rpg", {})
	if int(rpg.get("skill_points_spent", 0)) <= 0:
		show_toast("No skill points spent yet — nothing to reset.")
		return
	var res: Dictionary = RpgSystem.reset_skills(save, rules)
	if not bool(res.get("ok", false)):
		if str(res.get("reason", "")) == "coins":
			show_toast("Not enough coins: resetting skills needs %d coins (you have %d)." % [int(res.get("cost", 20)), int(res.get("coins", 0))])
		else:
			show_toast("Can't reset skills right now.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_character_panel()
	show_toast("Skills reset: %d skill points refunded, %d coins spent." % [int(res.get("refunded", 0)), int(res.get("cost", 20))])

# ============================================================ R15 thought cabinet (8 thoughts / slots by level / equip-unequip)
func _thought_panel_reset_state() -> void:
	thought_panel_open = false
	thought_panel_root = null
	thought_panel_paper = null
	thought_cards = {}
	thought_slot_widgets = []
	thought_summary_lbl = null
	thought_slots_pill_lbl = null
	thought_unlocked_pill_lbl = null
	thought_close_btn = null
	thought_panel_newly_unlocked = []

func show_thought_cabinet() -> void:
	if overlay_host == null or crpg_check_active:
		return
	if thought_panel_open:
		_render_thought_cabinet()
		return
	if char_panel_open:
		_char_panel_reset_state()
	if casebook_panel_open:
		_casebook_panel_reset_state()
	if shop_panel_open:
		_shop_panel_reset_state()
	thought_panel_open = true
	_motion_paper_pending = true
	if current_screen == "adventure" and crpg_world != null:
		crpg_world.stop()
		crpg_world.input_locked = true
		crpg_world.set_nameplates_visible(false)
		_crpg_hide_tooltip()
	_render_thought_cabinet()

func close_thought_cabinet() -> void:
	if not thought_panel_open:
		return
	_motion_paper_pending = false
	_thought_panel_reset_state()
	if overlay_host != null:
		KQUi.clear_children(overlay_host)
	if crpg_world != null:
		crpg_world.input_locked = false
		if current_screen == "adventure":
			crpg_world.set_nameplates_visible(not crpg_dialog_open)
			crpg_world.stop()
		_crpg_hide_tooltip()
	if current_screen == "adventure":
		_crpg_refresh_all()

func _thought_add_pill(parent: Control, text: String, fg: Color, font_size: int = 11) -> Label:
	var p: PanelContainer = _crpg_paper_pill(text, fg, font_size)
	parent.add_child(p)
	return p.get_child(0) as Label

func _render_thought_cabinet() -> void:
	if not thought_panel_open or overlay_host == null:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	RpgSystem.ensure_rpg(save, rules, content)
	var newly: Array = RpgSystem.refresh_thought_unlocks(save, rules, content)
	thought_panel_newly_unlocked = newly
	if not newly.is_empty():
		write_save()
		refresh_header()
	thought_cards = {}
	thought_slot_widgets = []
	thought_summary_lbl = null
	thought_slots_pill_lbl = null
	thought_unlocked_pill_lbl = null
	thought_close_btn = null
	KQUi.clear_children(overlay_host)

	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = KQUiV4.C_INK_SOFT
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	var c_green: Color = Color("#2c7a60")
	var c_rust: Color = KQUiV4.C_RUST
	var c_locked: Color = Color("#6f6455")
	var rpg: Dictionary = save.get("rpg", {})
	var prog: Dictionary = RpgSystem.xp_progress(save, rules)
	var level: int = int(prog.get("level", 1))
	var slots: int = RpgSystem.thought_slots_unlocked(save, rules)
	var equipped: Array = rpg.get("thoughts_equipped", [])
	var unlocked: Array = rpg.get("thoughts_unlocked", [])
	var thoughts: Array = ds.rpg_thoughts()
	var slots_full: bool = equipped.size() >= slots

	var root := Control.new()
	root.name = "ThoughtCabinet"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_host.add_child(root)
	thought_panel_root = root
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.018, 0.018, 0.76)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel: KQPaperPanel = KQUiV4.paper_panel("paper", 30.0, 14.0)
	panel.name = "ThoughtPaper"
	panel.custom_minimum_size = Vector2(1160, 0)
	panel.set_meta("v4_skip_subtree", true)
	center.add_child(panel)
	if _motion_paper_pending:
		_motion_paper_pending = false
		_motion_paper_in(panel, root)
	thought_panel_paper = panel
	var vb := KQUi.vbox(6)
	vb.custom_minimum_size = Vector2(1100, 0)
	panel.add_child(vb)

	# ---- top pills + ESC hint
	var top := KQUi.hbox(8)
	_thought_add_pill(top, "THOUGHT CABINET", c_ochre, 11)
	_thought_add_pill(top, "Level Lv.%d" % level, c_green, 11)
	thought_slots_pill_lbl = _thought_add_pill(top, "Slots %d/%d" % [equipped.size(), slots], (c_rust if slots_full else c_ochre), 11)
	thought_unlocked_pill_lbl = _thought_add_pill(top, "Unlocked %d/%d" % [unlocked.size(), thoughts.size()], (c_green if unlocked.size() >= thoughts.size() else c_soft), 11)
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("ESC to close", 10.5, c_soft, false))
	vb.add_child(top)

	vb.add_child(KQUi.label("Invite ideas into the cabinet: equipped thoughts reshape checks, rewards and writing/scene hints. Slots unlock by level (Lv.1: 1 slot · Lv.2: 2 slots · Lv.4: 3 slots); unequip any time.", 11.0, c_soft, true))

	# ---- slots strip (dark ink-green plate; 3 slot cards)
	var strip: KQPaperPanel = KQUiV4.paper_panel("dark", 14.0, 6.0)
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_meta("v4_skip_subtree", true)
	vb.add_child(strip)
	var sh := KQUi.hbox(8)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(sh)
	var slot_unlock_levels := [1, 2, 4]
	for si in range(3):
		var slot_no: int = si + 1
		var slot_on: bool = si < slots
		var filled_id: String = ""
		if slot_on and si < equipped.size():
			filled_id = str(equipped[si])
		var filled_def: Dictionary = RpgSystem.thought_def(filled_id, content) if filled_id != "" else {}
		var sc := PanelContainer.new()
		sc.name = "ThoughtSlot_%d" % slot_no
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.set_meta("v4_skip_subtree", true)
		var sbg: Color = Color(0.12, 0.16, 0.13, 0.58) if slot_on else Color(0.07, 0.08, 0.075, 0.40)
		var sbcol: Color = Color(KQUiV4.C_OCHRE.r, KQUiV4.C_OCHRE.g, KQUiV4.C_OCHRE.b, 0.72) if filled_id != "" else (Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.28) if slot_on else Color(0.5, 0.5, 0.48, 0.18))
		var ssb := KQUi.style_flat(sbg, 8, 10.0, 5.0, sbcol, 1)
		ssb.border_width_left = 3
		ssb.border_color = sbcol
		sc.add_theme_stylebox_override("panel", ssb)
		sh.add_child(sc)
		var sv := KQUi.vbox(0)
		sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.add_child(sv)
		var title_txt: String = ("Slot %d · open" % slot_no) if slot_on else ("Slot %d · unlocks at Lv.%d" % [slot_no, int(slot_unlock_levels[si])])
		var tl := KQUi.label(title_txt, 9.5, (Color("#ffcf87") if filled_id != "" else Color(0.85, 0.80, 0.72, 0.62 if slot_on else 0.36)), false, true)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(tl)
		var main_txt: String = ""
		var main_col: Color = KQUiV4.C_PAPER_LIGHT
		if filled_id != "":
			main_txt = "\"%s\" · equipped" % str(filled_def.get("name", filled_id))
			main_col = KQUiV4.C_PAPER_LIGHT
		elif slot_on:
			main_txt = "Empty slot · pick a thought below to equip"
			main_col = Color(0.88, 0.84, 0.76, 0.72)
		else:
			main_txt = "Not open · unlocks at Lv.%d" % int(slot_unlock_levels[si])
			main_col = Color(0.78, 0.78, 0.76, 0.42)
		var ml := KQUi.label(main_txt, 12.0, main_col, false, true)
		ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ml.clip_text = true
		sv.add_child(ml)
		thought_slot_widgets.append({"panel": sc, "title_lbl": tl, "name_lbl": ml, "slot": slot_no, "unlocked": slot_on})

	# ---- active effects summary strip
	var sum_p := PanelContainer.new()
	sum_p.name = "ThoughtEffectSummary"
	var sum_sb := KQUi.style_flat(Color(0.12, 0.10, 0.07, 0.06), 8, 10.0, 5.0, Color(0.35, 0.28, 0.18, 0.24), 1)
	sum_sb.border_width_left = 3
	sum_sb.border_color = Color(0.55, 0.38, 0.18, 0.55)
	sum_p.add_theme_stylebox_override("panel", sum_sb)
	sum_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sum_p)
	var sum_h := KQUi.hbox(8)
	sum_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_p.add_child(sum_h)
	var sum_tag := KQUi.label("Active now", 11.0, c_ochre, false, true)
	sum_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_h.add_child(sum_tag)
	var active_lines: Array = []
	for tid_v in equipped:
		var td_a: Dictionary = RpgSystem.thought_def(str(tid_v), content)
		if td_a.is_empty():
			continue
		for ln_v in td_a.get("effect_lines", []):
			var lns: String = str(ln_v)
			if lns != "" and not active_lines.has(lns):
				active_lines.append(lns)
	var sum_txt: String = "No thought equipped · checks, rewards and hints stay as they are." if active_lines.is_empty() else "  |  ".join(active_lines)
	thought_summary_lbl = KQUi.label(sum_txt, 11.2, (c_soft if active_lines.is_empty() else c_ink), true, active_lines.size() > 0)
	thought_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thought_summary_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thought_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_h.add_child(thought_summary_lbl)

	# ---- 8 thought cards (4 x 2)
	var grid := GridContainer.new()
	grid.name = "ThoughtGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	for i in range(thoughts.size()):
		if typeof(thoughts[i]) != TYPE_DICTIONARY:
			continue
		var td: Dictionary = thoughts[i]
		var tid: String = str(td.get("id", ""))
		var tname: String = str(td.get("name", tid))
		var is_eq: bool = equipped.has(tid)
		var is_un: bool = unlocked.has(tid)
		var card := PanelContainer.new()
		card.name = "ThoughtCard_" + tid
		card.custom_minimum_size = Vector2(263, 206)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.set_meta("v4_skip_subtree", true)
		var card_bg: Color
		var card_bd: Color
		if is_eq:
			card_bg = Color(0.80, 0.50, 0.22, 0.13)
			card_bd = Color(0.55, 0.35, 0.14, 0.78)
		elif is_un:
			card_bg = Color(0.16, 0.12, 0.08, 0.06)
			card_bd = Color(0.17, 0.48, 0.38, 0.52)
		else:
			card_bg = Color(0.16, 0.12, 0.08, 0.025)
			card_bd = Color(0.35, 0.28, 0.18, 0.20)
		var csb := KQUi.style_flat(card_bg, 10, 11.0, 8.0, card_bd, 1)
		csb.border_width_left = 4
		csb.border_color = card_bd
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)
		var cv := KQUi.vbox(3)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)
		var ch := KQUi.hbox(5)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ch)
		var no_l := KQUi.label("%02d" % (i + 1), 9.0, (c_ochre if not is_eq else c_rust), false, true)
		no_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ch.add_child(no_l)
		var name_l := KQUi.label(tname, 15.0, (c_ink if is_un else c_locked), false, true, true)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(name_l)
		var st_txt: String = "Equipped" if is_eq else ("Equip" if is_un else "Locked")
		var st_col: Color = (c_green if is_eq else (c_ochre if is_un else c_locked))
		var st_pill: PanelContainer = _crpg_paper_pill(st_txt, st_col, 9)
		st_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(st_pill)
		var en_l := KQUi.label(str(td.get("en", "")), 8.5, Color(0.34, 0.27, 0.18, 0.62 if is_un else 0.36), false)
		en_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(en_l)
		var tag_l := KQUi.label(str(td.get("tagline", "")), 10.2, (c_soft if is_un else c_locked), true)
		tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(tag_l)
		var desc_l := KQUi.label(str(td.get("desc", "")), 9.6, (Color(0.33, 0.26, 0.17, 0.78) if is_un else Color(0.42, 0.37, 0.31, 0.55)), true)
		desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(desc_l)
		for ln_v in td.get("effect_lines", []):
			var el := KQUi.label("◆ " + str(ln_v), 10.6, (c_ochre if is_eq else (c_ink if is_un else Color(0.42, 0.37, 0.31, 0.66))), true, true)
			el.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(el)
		var cond_l: Label = null
		if not is_un:
			cond_l = KQUi.label("Unlock condition · " + str(td.get("unlock", {}).get("label", "")), 9.8, Color("#7a4c3e"), false, true)
			cond_l.clip_text = true
			cond_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cond_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(cond_l)
		var vsp := Control.new()
		vsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vsp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(vsp)
		var brow := KQUi.hbox(5)
		brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(brow)
		var hint_txt: String = ""
		var hint_col: Color = c_soft
		if is_eq:
			var eidx: int = equipped.find(tid)
			hint_txt = ("Active · slot %d" % (eidx + 1)) if eidx >= 0 and eidx < slots else "Active"
			hint_col = c_green
		elif is_un:
			if slots_full:
				hint_txt = "Slots full · unequip one first"
				hint_col = c_rust
			else:
				hint_txt = "Equip · %d slot(s) free" % maxi(0, slots - equipped.size())
				hint_col = c_green
		else:
			hint_txt = "Unlocks automatically once the condition is met"
			hint_col = c_locked
		var hint_l := KQUi.label(hint_txt, 9.8, hint_col, false, true)
		hint_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hint_l.clip_text = true
		hint_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hint_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brow.add_child(hint_l)
		var btn: KQInkButton
		if not is_un:
			btn = KQUiV4.ink_button("Locked", "ghost", true)
			btn.disabled = true
			btn.tooltip_text = "Unlock condition · " + str(td.get("unlock", {}).get("label", ""))
		elif is_eq:
			btn = KQUiV4.ink_button("Unequip", "secondary", true)
			btn.pressed.connect(_thought_unequip.bind(tid))
			btn.tooltip_text = "Unequip \"%s\" to free up 1 thought slot" % tname
		elif slots_full:
			btn = KQUiV4.ink_button("Slots are full", "ghost", true)
			btn.disabled = true
			btn.tooltip_text = "Thought slots are full (%d/%d): unequip an equipped thought first" % [equipped.size(), slots]
		else:
			btn = KQUiV4.ink_button("Equip", "primary", true)
			btn.pressed.connect(_thought_equip.bind(tid))
			btn.tooltip_text = "Equip \"%s\"; uses 1 thought slot" % tname
		btn.name = "ThoughtEquip_" + tid
		btn.custom_minimum_size = Vector2(78, 28)
		btn.add_theme_font_size_override("font_size", 10.8)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		brow.add_child(btn)
		thought_cards[tid] = {"card": card, "btn": btn, "status_lbl": st_pill.get_child(0) as Label, "condition_lbl": cond_l, "hint_lbl": hint_l, "name_lbl": name_l}

	# ---- footer
	var foot := KQUi.hbox(10)
	vb.add_child(foot)
	var fl := KQUi.label("Equip / unequip applies and saves instantly · checks, rewards, writing and scene hints all change with your thoughts", 10.8, c_soft, false, true)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(fl)
	var char_b: KQInkButton = KQUiV4.ink_button("Character Sheet →", "secondary", true)
	char_b.name = "ThoughtCharBtn"
	char_b.tooltip_text = "Back to the Character Sheet (4 attributes / 6 skills / reputation)"
	char_b.pressed.connect(show_character_panel)
	foot.add_child(char_b)
	thought_close_btn = KQUiV4.ink_button("Close ×", "secondary", true)
	thought_close_btn.name = "ThoughtCloseBtn"
	thought_close_btn.pressed.connect(close_thought_cabinet)
	foot.add_child(thought_close_btn)

	if not newly.is_empty():
		var nnames: Array = []
		for ntid_v in newly:
			var ntd: Dictionary = RpgSystem.thought_def(str(ntid_v), content)
			nnames.append(str(ntd.get("name", ntid_v)))
		var show_n: Array = nnames.slice(0, mini(3, nnames.size()))
		var tail: String = "…" if nnames.size() > 3 else ""
		show_toast("New thought unlocked ×%d: %s%s" % [newly.size(), ", ".join(show_n), tail], 3.2)

func _thought_equip(thought_id: String) -> void:
	if not thought_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var res: Dictionary = RpgSystem.equip_thought(save, thought_id, rules, content)
	if not bool(res.get("ok", false)):
		var why: String = str(res.get("reason", ""))
		var td0: Dictionary = RpgSystem.thought_def(thought_id, content)
		if why == "no_slot":
			show_toast("Thought slots are full (%d/%d): unequip an equipped thought first." % [int(res.get("slots_used", 0)), int(res.get("slots", 1))])
		elif why == "locked":
			show_toast("This thought isn't unlocked yet: %s." % str(td0.get("unlock", {}).get("label", "")))
		else:
			show_toast("Can't equip this thought.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_thought_cabinet()
	var td: Dictionary = RpgSystem.thought_def(thought_id, content)
	var el: Array = td.get("effect_lines", [])
	var eff_txt: String = (" · " + str(el[0])) if not el.is_empty() else ""
	show_toast("Equipped thought \"%s\" · slots %d/%d%s" % [str(td.get("name", thought_id)), int(res.get("slots_used", 0)), int(res.get("slots", 1)), eff_txt], 2.8)

func _thought_unequip(thought_id: String) -> void:
	if not thought_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	var content: Dictionary = ds.rpg_content if ds != null else {}
	var rules: Dictionary = ds.rpg_rules() if ds != null else {}
	if not RpgSystem.unequip_thought(save, thought_id):
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_thought_cabinet()
	var td: Dictionary = RpgSystem.thought_def(thought_id, content)
	var equipped: Array = save.get("rpg", {}).get("thoughts_equipped", [])
	show_toast("Unequipped thought \"%s\" · slots %d/%d" % [str(td.get("name", thought_id)), equipped.size(), RpgSystem.thought_slots_unlocked(save, rules)], 2.8)

# ============================================================ R16 casebook panel (5 gates x 4 questions / 5 reputation bars / level rewards)
func _casebook_data() -> Dictionary:
	var ds := get_node_or_null("/root/DataStore")
	if ds == null:
		return {"gates": [], "totals": {}}
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var camp: Array = ds.campaign()
	var titles: Dictionary = {}
	for st in camp:
		for tid in st.get("threads", []):
			var p: Dictionary = ds.get_post(str(tid))
			if not p.is_empty():
				titles[str(tid)] = str(p.get("title", tid))
	return RpgSystem.casebook_data(save, rules, content, camp, titles)

func _casebook_status_color(status: String) -> Color:
	match status:
		"mastered":
			return Color("#1f5c49")
		"active":
			return KQUiV4.C_OCHRE_DARK
		"ready":
			return KQUiV4.C_RUST
		"claimed":
			return Color("#2c7a60")
		"locked":
			return Color("#6f6455")
	return Color("#7d7466")

func _casebook_panel_reset_state() -> void:
	casebook_panel_open = false
	casebook_panel_root = null
	casebook_panel_paper = null
	casebook_gate_cards = {}
	casebook_question_widgets = {}
	casebook_rep_rows = {}
	casebook_close_btn = null
	casebook_char_btn = null
	casebook_thought_btn = null
	casebook_panel_data = {}

func show_casebook_panel() -> void:
	if overlay_host == null or crpg_check_active:
		return
	if casebook_panel_open:
		_render_casebook_panel()
		return
	if char_panel_open:
		_char_panel_reset_state()
	if thought_panel_open:
		_thought_panel_reset_state()
	if shop_panel_open:
		_shop_panel_reset_state()
	casebook_panel_open = true
	_motion_paper_pending = true
	if current_screen == "adventure" and crpg_world != null:
		crpg_world.stop()
		crpg_world.input_locked = true
		crpg_world.set_nameplates_visible(false)
		_crpg_hide_tooltip()
	_render_casebook_panel()

func close_casebook_panel() -> void:
	if not casebook_panel_open:
		return
	_motion_paper_pending = false
	_casebook_panel_reset_state()
	if overlay_host != null:
		KQUi.clear_children(overlay_host)
	if crpg_world != null:
		crpg_world.input_locked = false
		if current_screen == "adventure":
			crpg_world.set_nameplates_visible(not crpg_dialog_open)
			crpg_world.stop()
		_crpg_hide_tooltip()
	if current_screen == "adventure":
		_crpg_refresh_all()

func _casebook_switch_to(which: String) -> void:
	if not casebook_panel_open:
		return
	_casebook_panel_reset_state()
	if which == "char":
		show_character_panel()
	elif which == "thought":
		show_thought_cabinet()

func _casebook_open_question(gate_idx: int, q_idx: int) -> void:
	var camp: Array = DataStore.campaign()
	if gate_idx < 0 or gate_idx >= camp.size():
		return
	var st: Dictionary = camp[gate_idx]
	if not _stage_unlocked(st):
		show_toast("This gate isn't unlocked yet: Karma ≥ %d needed (now %d)." % [int(st.get("unlockAt", 0)), int(save.get("karma", 0))])
		return
	if casebook_panel_open:
		close_casebook_panel()
	_enter_stage(gate_idx, q_idx, false)

func _render_casebook_panel() -> void:
	if not casebook_panel_open or overlay_host == null:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	RpgSystem.ensure_rpg(save, rules, content)
	var data: Dictionary = _casebook_data()
	casebook_panel_data = data
	casebook_gate_cards = {}
	casebook_question_widgets = {}
	casebook_rep_rows = {}
	casebook_panel_root = null
	casebook_panel_paper = null
	casebook_close_btn = null
	casebook_char_btn = null
	casebook_thought_btn = null
	casebook_panel_open = true
	KQUi.clear_children(overlay_host)

	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = KQUiV4.C_INK_SOFT
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	var c_green: Color = Color("#2c7a60")
	var c_rust: Color = KQUiV4.C_RUST
	var c_locked: Color = Color("#6f6455")
	var gates: Array = data.get("gates", [])
	var totals: Dictionary = data.get("totals", {})
	var prog: Dictionary = RpgSystem.xp_progress(save, rules)
	var level: int = int(prog.get("level", 1))

	var root := Control.new()
	root.name = "CasebookPanel"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_host.add_child(root)
	casebook_panel_root = root
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.018, 0.018, 0.76)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel: KQPaperPanel = KQUiV4.paper_panel("paper", 30.0, 14.0)
	panel.name = "CasebookPaper"
	panel.custom_minimum_size = Vector2(1188, 0)
	panel.set_meta("v4_skip_subtree", true)
	center.add_child(panel)
	if _motion_paper_pending:
		_motion_paper_pending = false
		_motion_paper_in(panel, root)
	casebook_panel_paper = panel
	var vb := KQUi.vbox(6)
	vb.custom_minimum_size = Vector2(1128, 0)
	panel.add_child(vb)

	# ---- top pills + ESC hint
	var top := KQUi.hbox(7)
	_thought_add_pill(top, "CASEBOOK", c_ochre, 11)
	_thought_add_pill(top, "Read %d/%d" % [int(totals.get("read", 0)), int(totals.get("questions", 0))], c_ink, 11)
	_thought_add_pill(top, "Mastered %d/%d" % [int(totals.get("mastered", 0)), int(totals.get("questions", 0))], c_green, 11)
	_thought_add_pill(top, "Reward ready %d" % int(totals.get("claimable", 0)), (c_rust if int(totals.get("claimable", 0)) > 0 else c_soft), 11)
	_thought_add_pill(top, "Claimed %d" % int(totals.get("claimed", 0)), (c_green if int(totals.get("claimed", 0)) > 0 else c_soft), 11)
	_thought_add_pill(top, "Clues %d/%d" % [int(totals.get("clues", 0)), int(totals.get("clue_cap", 15))], c_ochre, 11)
	_thought_add_pill(top, "Level Lv.%d" % level, c_green, 11)
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("ESC to close", 10.5, c_soft, false))
	vb.add_child(top)

	vb.add_child(KQUi.label("The Adventure Handbook grows into the Casebook: five gates × four questions (20). Each question tracks read / clues n/3 / best score / status; claiming a case-closed reward turns it Claimed, 85+ marks a question Mastered, and each gate keeps its own reputation. Click a question to jump straight to the Writing Studio.", 10.8, c_soft, true))

	# ---- 5 gate columns (each: header + rep bar + 4 question rows)
	var grid := GridContainer.new()
	grid.name = "CasebookGrid"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)
	for gi in range(gates.size()):
		var g: Dictionary = gates[gi]
		var stage_id: String = str(g.get("stage_id", ""))
		var g_status: String = str(g.get("status", "unread"))
		var g_unlocked: bool = bool(g.get("unlocked", true))
		var accent: Color = KQUiV4.COMMUNITY_COLORS.get(stage_id, KQUiV4.C_OCHRE_DARK)
		if not g_unlocked:
			accent = Color("#7d7466")
		var st_col: Color = _casebook_status_color(g_status)
		var sub_def: Dictionary = ds.get_sub(stage_id)
		var sub_name: String = str(sub_def.get("name", "r/" + stage_id))
		var card := PanelContainer.new()
		card.name = "CasebookGate_" + stage_id
		card.custom_minimum_size = Vector2(215, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.set_meta("v4_skip_subtree", true)
		var card_bg: Color = Color(0.16, 0.12, 0.08, 0.05)
		if g_status == "ready":
			card_bg = Color(0.80, 0.50, 0.22, 0.11)
		elif g_status == "claimed":
			card_bg = Color(0.20, 0.45, 0.34, 0.08)
		elif g_status == "locked":
			card_bg = Color(0.16, 0.12, 0.08, 0.025)
		var csb := KQUi.style_flat(card_bg, 10, 9.0, 8.0, Color(accent.r, accent.g, accent.b, 0.55 if g_unlocked else 0.22), 1)
		csb.border_width_top = 4
		csb.border_color = Color(accent.r, accent.g, accent.b, 0.90 if g_unlocked else 0.36)
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)
		var cv := KQUi.vbox(4)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)

		# gate header row
		var gh := KQUi.hbox(5)
		gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(gh)
		var gno := KQUi.label("%02d" % (gi + 1), 9.5, (accent if g_unlocked else c_locked), false, true)
		gno.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gh.add_child(gno)
		var gname := KQUi.label(str(g.get("short", stage_id)), 14.5, (c_ink if g_unlocked else c_locked), false, true, true)
		gname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gname.clip_text = true
		gname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gh.add_child(gname)
		var gpill: PanelContainer = _crpg_paper_pill(str(g.get("status_label", "Unread")), st_col, 8.6)
		gh.add_child(gpill)
		var gsub_txt: String = sub_name
		if not g_unlocked:
			gsub_txt = "Locked · needs %d Karma" % int(g.get("lock_karma", 0))
		var gsub := KQUi.label(gsub_txt, 9.0, (c_soft if g_unlocked else c_locked), false)
		gsub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(gsub)

		# clue + read summary
		var info := KQUi.hbox(4)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(info)
		var clue_col: Color = (c_rust if bool(g.get("clue_complete", false)) else (c_green if int(g.get("clues_found", 0)) > 0 else c_locked))
		if not g_unlocked:
			clue_col = c_locked
		var clbl := KQUi.label(str(g.get("clues_text", "Clues 0/3")), 9.4, clue_col, false, true)
		clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(clbl)
		var rst := KQUi.label("Read %d/4" % int(g.get("read_count", 0)), 9.0, (c_soft if g_unlocked else c_locked), false)
		rst.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(rst)

		# reputation bar row (all 5 communities)
		var rh := KQUi.hbox(4)
		rh.name = "CasebookRep_" + stage_id
		rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.custom_minimum_size.y = 18
		cv.add_child(rh)
		var rtag := KQUi.label("Reputation", 8.8, (c_soft if g_unlocked else c_locked), false, true)
		rtag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rtag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(rtag)
		var rep_val: int = int(g.get("rep", 0))
		var rbar: ProgressBar = KQUi.progress(float(rep_val), 100.0, (accent if g_unlocked else c_locked), 6.0)
		rbar.add_theme_stylebox_override("background", KQUi.style_flat(Color(0.10, 0.085, 0.06, 0.14), 3, 0.0, 0.0))
		rbar.add_theme_stylebox_override("fill", KQUi.style_flat((accent if g_unlocked else c_locked), 3, 0.0, 0.0))
		rbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(rbar)
		var rval := KQUi.label("%d" % rep_val, 9.2, (c_ink if g_unlocked else c_locked), false, true)
		rval.custom_minimum_size.x = 20
		rval.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rval.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rval.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(rval)
		var rtier := KQUi.label(str(g.get("rep_tier", "Curious Stranger")), 8.4, (c_soft if g_unlocked else c_locked), false, true)
		rtier.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rtier.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(rtier)
		casebook_rep_rows[stage_id] = {"row": rh, "bar": rbar, "value_lbl": rval, "tier_lbl": rtier}

		# separator
		var sep := ColorRect.new()
		sep.color = Color(0.35, 0.28, 0.18, 0.20)
		sep.custom_minimum_size.y = 1
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(sep)

		# 4 question rows
		var qs: Array = g.get("questions", [])
		for qi in range(qs.size()):
			var q: Dictionary = qs[qi]
			var pid: String = str(q.get("post_id", ""))
			var q_status: String = str(q.get("status", "unread"))
			var q_col: Color = _casebook_status_color(q_status)
			var qrow := PanelContainer.new()
			qrow.name = "CasebookQ_" + pid
			qrow.custom_minimum_size.y = 50
			qrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			qrow.mouse_filter = Control.MOUSE_FILTER_STOP
			qrow.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if g_unlocked else Control.CURSOR_ARROW
			qrow.tooltip_text = ("Click to open the Writing Studio: question %d · %s" % [int(q.get("q_no", qi + 1)), str(q.get("title", pid))]) if g_unlocked else ("Locked: Karma ≥ %d needed" % int(g.get("lock_karma", 0)))
			qrow.set_meta("v4_skip_subtree", true)
			var qbg: Color = Color(0.16, 0.12, 0.08, 0.035)
			if q_status == "mastered":
				qbg = Color(0.16, 0.48, 0.37, 0.11)
			elif q_status == "ready":
				qbg = Color(0.80, 0.50, 0.22, 0.10)
			elif q_status == "active":
				qbg = Color(0.62, 0.43, 0.16, 0.08)
			elif q_status == "claimed":
				qbg = Color(0.20, 0.45, 0.34, 0.06)
			elif not g_unlocked:
				qbg = Color(0.16, 0.12, 0.08, 0.02)
			var qsb := KQUi.style_flat(qbg, 7, 6.0, 4.0, Color(q_col.r, q_col.g, q_col.b, 0.42 if g_unlocked else 0.18), 1)
			qsb.border_width_left = 3
			qsb.border_color = Color(q_col.r, q_col.g, q_col.b, 0.84 if g_unlocked else 0.30)
			qrow.add_theme_stylebox_override("panel", qsb)
			cv.add_child(qrow)
			var qv := KQUi.vbox(1)
			qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			qrow.add_child(qv)
			var qh := KQUi.hbox(4)
			qh.mouse_filter = Control.MOUSE_FILTER_IGNORE
			qv.add_child(qh)
			var qno := KQUi.label("Q%d" % int(q.get("q_no", qi + 1)), 8.6, (q_col if g_unlocked else c_locked), false, true)
			qno.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			qno.mouse_filter = Control.MOUSE_FILTER_IGNORE
			qh.add_child(qno)
			var qtitle_raw: String = str(q.get("title", pid))
			var qtitle: String = qtitle_raw if qtitle_raw.length() <= 20 else (qtitle_raw.substr(0, 19).strip_edges() + "…")
			var qt := KQUi.label(qtitle, 10.0, (c_ink if g_unlocked else c_locked), false, true, true)
			qt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			qt.clip_text = true
			qt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			qh.add_child(qt)
			var qpill: PanelContainer = _crpg_paper_pill(str(q.get("status_label", "Unread")), q_col, 8.4)
			qh.add_child(qpill)
			var meta := KQUi.label("%s · %s · %s" % [str(q.get("read_label", "Unread")), str(q.get("clues_text", "Clues 0/3")), str(q.get("best_text", "Best —"))], 8.8, (c_soft if g_unlocked else c_locked), false)
			meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
			meta.clip_text = true
			qv.add_child(meta)
			_panel_click(qrow, _casebook_open_question.bind(gi, qi))
			_mouse_ignore_descendants(qrow)
			casebook_question_widgets[pid] = {
				"row": qrow, "q_no": int(q.get("q_no", qi + 1)), "post_id": pid,
				"gate_idx": gi, "q_idx": qi, "gate_id": stage_id,
				"title_lbl": qt, "meta_lbl": meta, "status_lbl": qpill.get_child(0) as Label,
				"status": q_status, "status_label": str(q.get("status_label", "Unread")),
				"read": bool(q.get("read", false)), "best": int(q.get("best", 0)), "clues_text": str(q.get("clues_text", ""))
			}
		casebook_gate_cards[stage_id] = {
			"card": card, "index": gi, "status": g_status, "status_lbl": gpill.get_child(0) as Label,
			"clues_text": str(g.get("clues_text", "")), "rep": int(g.get("rep", 0)),
			"rep_tier": str(g.get("rep_tier", "")), "unlocked": g_unlocked, "q_widgets": qs.size()
		}

	# ---- footer
	var foot := KQUi.hbox(8)
	vb.add_child(foot)
	var fl := KQUi.label("Click a question for the Writing Studio · opening the thread marks it \"Read\" · 85+ marks it \"Mastered\" · claiming a case-closed reward gives +10 reputation and settles level rewards", 10.2, c_soft, false, true)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(fl)
	casebook_char_btn = KQUiV4.ink_button("Character Sheet →", "secondary", true)
	casebook_char_btn.name = "CasebookCharBtn"
	casebook_char_btn.tooltip_text = "Switch to the Character Sheet (4 attributes / 6 skills / XP bar / five gate reputations)"
	casebook_char_btn.pressed.connect(_casebook_switch_to.bind("char"))
	foot.add_child(casebook_char_btn)
	casebook_thought_btn = KQUiV4.ink_button("Thought Cabinet →", "secondary", true)
	casebook_thought_btn.name = "CasebookThoughtBtn"
	casebook_thought_btn.tooltip_text = "Switch to the Thought Cabinet (8 thoughts · slots unlock by level)"
	casebook_thought_btn.pressed.connect(_casebook_switch_to.bind("thought"))
	foot.add_child(casebook_thought_btn)
	casebook_close_btn = KQUiV4.ink_button("Close ×", "secondary", true)
	casebook_close_btn.name = "CasebookCloseBtn"
	casebook_close_btn.pressed.connect(close_casebook_panel)
	foot.add_child(casebook_close_btn)

# ============================================================ R17 stationery shop (4 slots / 12 items / buy + equip + effects)
func _shop_panel_reset_state() -> void:
	shop_panel_open = false
	shop_panel_root = null
	shop_panel_paper = null
	shop_slots_strip = null
	shop_slot_cards = {}
	shop_item_widgets = {}
	shop_pills = {}
	shop_summary_lbl = null
	shop_desc_lbl = null
	shop_close_btn = null
	shop_char_btn = null
	shop_thought_btn = null
	shop_panel_data = {}

func show_stationery_shop() -> void:
	if overlay_host == null or crpg_check_active:
		return
	if shop_panel_open:
		_render_stationery_shop()
		return
	if char_panel_open:
		_char_panel_reset_state()
	if thought_panel_open:
		_thought_panel_reset_state()
	if casebook_panel_open:
		_casebook_panel_reset_state()
	shop_panel_open = true
	_motion_paper_pending = true
	if current_screen == "adventure" and crpg_world != null:
		crpg_world.stop()
		crpg_world.input_locked = true
		crpg_world.set_nameplates_visible(false)
		_crpg_hide_tooltip()
	_render_stationery_shop()

func close_stationery_shop() -> void:
	if not shop_panel_open:
		return
	_motion_paper_pending = false
	_shop_panel_reset_state()
	if overlay_host != null:
		KQUi.clear_children(overlay_host)
	if crpg_world != null:
		crpg_world.input_locked = false
		if current_screen == "adventure":
			crpg_world.set_nameplates_visible(not crpg_dialog_open)
			crpg_world.stop()
		_crpg_hide_tooltip()
	if current_screen == "adventure":
		_crpg_refresh_all()

func _shop_switch_to(which: String) -> void:
	if not shop_panel_open:
		return
	_shop_panel_reset_state()
	if which == "char":
		show_character_panel()
	elif which == "thought":
		show_thought_cabinet()

func _shop_buy(item_id: String) -> void:
	if not shop_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var res: Dictionary = RpgSystem.buy_stationery(save, item_id, rules, content)
	if not bool(res.get("ok", false)):
		var why: String = str(res.get("reason", ""))
		var item0: Dictionary = RpgSystem.shop_item_def(item_id, content)
		if why == "coins":
			show_toast("Not enough coins: \"%s\" costs %d coins, %d short." % [str(item0.get("name", item_id)), int(res.get("price", 0)), maxi(0, int(res.get("price", 0)) - int(res.get("coins", 0)))])
		elif why == "owned":
			show_toast("You already own \"%s\" — no need to buy it again." % str(item0.get("name", item_id)))
		else:
			show_toast("Can't buy this item.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_stationery_shop()
	var item: Dictionary = res.get("item", {})
	show_toast("Bought \"%s\" · -%d coins (%d left) · hit \"Equip\" to use it" % [str(item.get("name", item_id)), int(res.get("price", 0)), int(res.get("coins", 0))], 3.0)

func _shop_equip(item_id: String) -> void:
	if not shop_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var res: Dictionary = RpgSystem.equip_stationery(save, item_id, rules, content)
	var item: Dictionary = RpgSystem.shop_item_def(item_id, content)
	if not bool(res.get("ok", false)):
		var why: String = str(res.get("reason", ""))
		var slot: String = str(item.get("slot", ""))
		var labels: Dictionary = RpgSystem.stationery_slot_labels(rules)
		if why == "slot_locked":
			var need_lv: int = RpgSystem.stationery_slot_unlock_level(slot, rules)
			show_toast("Slot locked: \"%s\" needs Lv.%d (you are Lv.%d)." % [str(item.get("name", item_id)), need_lv, int(RpgSystem.xp_progress(save, rules).get("level", 1))])
		elif why == "not_owned":
			show_toast("You don't have \"%s\" yet: buy it in the Bookstall first." % str(item.get("name", item_id)))
		else:
			show_toast("Can't equip this item.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_stationery_shop()
	var slot2: String = str(res.get("slot", item.get("slot", "")))
	var slot_name: String = str(RpgSystem.stationery_slot_labels(rules).get(slot2, slot2))
	var eff: Array = item.get("effect_lines", [])
	var eff_txt: String = (" · " + str(eff[0])) if not eff.is_empty() else ""
	show_toast("Equipped \"%s\" · %s slot%s" % [str(item.get("name", item_id)), slot_name, eff_txt], 2.8)

func _shop_unequip(slot: String) -> void:
	if not shop_panel_open:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	var prev_name: String = str(RpgSystem.stationery_equipped_item(save, slot, content).get("name", "Stationery"))
	var res: Dictionary = RpgSystem.unequip_stationery(save, slot, rules)
	if not bool(res.get("ok", false)):
		show_toast("Nothing equipped in this slot.")
		return
	write_save()
	refresh_header()
	_crpg_refresh_all()
	_render_stationery_shop()
	var slot_name: String = str(RpgSystem.stationery_slot_labels(rules).get(slot, slot))
	show_toast("Unequipped \"%s\" · %s slot free" % [prev_name, slot_name], 2.6)

func _render_stationery_shop() -> void:
	if not shop_panel_open or overlay_host == null:
		return
	var ds = get_node_or_null("/root/DataStore")
	if ds == null:
		return
	var rules: Dictionary = ds.rpg_rules()
	var content: Dictionary = ds.rpg_content
	RpgSystem.ensure_rpg(save, rules, content)
	RpgSystem.normalize_stationery_progress(save, rules, content)
	var data: Dictionary = RpgSystem.stationery_summary(save, rules, content)
	var catalog: Array = RpgSystem.shop_catalog(save, rules, content)
	shop_panel_data = {"summary": data, "catalog": catalog}
	shop_slot_cards = {}
	shop_item_widgets = {}
	shop_pills = {}
	shop_summary_lbl = null
	shop_desc_lbl = null
	shop_close_btn = null
	shop_char_btn = null
	shop_thought_btn = null
	shop_panel_open = true
	KQUi.clear_children(overlay_host)

	var c_ink: Color = KQUiV4.C_INK
	var c_soft: Color = KQUiV4.C_INK_SOFT
	var c_ochre: Color = KQUiV4.C_OCHRE_DARK
	var c_green: Color = Color("#2c7a60")
	var c_rust: Color = KQUiV4.C_RUST
	var c_locked: Color = Color("#6f6455")
	var slot_colors: Dictionary = {"nib": Color("#a24f2c"), "ink": Color("#3c5b86"), "paper": Color("#8a6b38"), "lamp": Color("#b57a22")}
	var level: int = int(data.get("level", 1))
	var coins: int = int(save.get("coins", 0))
	var equipped_count: int = int(data.get("equipped_count", 0))
	var owned_count: int = int(data.get("owned_count", 0))
	var total_items: int = int(data.get("total_items", 12))
	var slot_unlocked_count: int = int(data.get("slot_unlocked_count", 1))
	var active_lines: Array = data.get("active_lines", [])

	var root := Control.new()
	root.name = "ShopPanel"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_host.add_child(root)
	shop_panel_root = root
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.018, 0.018, 0.76)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel: KQPaperPanel = KQUiV4.paper_panel("paper", 30.0, 14.0)
	panel.name = "ShopPaper"
	panel.custom_minimum_size = Vector2(1188, 0)
	panel.set_meta("v4_skip_subtree", true)
	center.add_child(panel)
	if _motion_paper_pending:
		_motion_paper_pending = false
		_motion_paper_in(panel, root)
	shop_panel_paper = panel
	var vb := KQUi.vbox(6)
	vb.custom_minimum_size = Vector2(1128, 0)
	panel.add_child(vb)

	# ---- top pills + ESC hint
	var top := KQUi.hbox(7)
	shop_pills["title"] = _thought_add_pill(top, "STATIONERY & SHOP", c_ochre, 11)
	shop_pills["coins"] = _thought_add_pill(top, "Coins %d" % coins, (c_rust if coins < 30 else c_ochre), 11)
	shop_pills["owned"] = _thought_add_pill(top, "Owned %d/%d" % [owned_count, total_items], c_ink, 11)
	shop_pills["equipped"] = _thought_add_pill(top, "Equipped %d/4" % equipped_count, (c_green if equipped_count > 0 else c_soft), 11)
	shop_pills["slots"] = _thought_add_pill(top, "Slots %d/4" % slot_unlocked_count, (c_green if slot_unlocked_count >= 4 else c_ochre), 11)
	shop_pills["level"] = _thought_add_pill(top, "Level Lv.%d" % level, c_green, 11)
	top.add_child(KQUi.spacer(true))
	top.add_child(KQUi.label("ESC to close", 10.5, c_soft, false))
	vb.add_child(top)

	shop_desc_lbl = KQUi.label("Five Gates Bookstall: buy 12 stationery items (nib / ink / paper / lamp) with coins and equip or unequip them below. The 4 slots unlock by level: Lv.1 nib · Lv.2 ink · Lv.3 paper + lamp. Equipped items immediately change check modifiers, coin rewards, XP, clue XP and hotspot highlight radius, and stack with Thought Cabinet effects.", 10.8, c_soft, true)
	vb.add_child(shop_desc_lbl)

	# ---- 4-slot strip (dark ink-green plate matching thought cabinet)
	var strip: KQPaperPanel = KQUiV4.paper_panel("dark", 14.0, 6.0)
	strip.name = "ShopSlotsStrip"
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.set_meta("v4_skip_subtree", true)
	vb.add_child(strip)
	shop_slots_strip = strip
	var sh := KQUi.hbox(6)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(sh)
	for slot_v in data.get("slots", []):
		var sd: Dictionary = slot_v
		var slot: String = str(sd.get("slot", ""))
		var slot_name: String = str(sd.get("slot_name", slot))
		var unlocked: bool = bool(sd.get("unlocked", true))
		var unlock_level: int = int(sd.get("unlock_level", 1))
		var item_name: String = str(sd.get("item_name", ""))
		var item_id: String = str(sd.get("item_id", ""))
		var filled: bool = item_name != ""
		var accent: Color = slot_colors.get(slot, c_ochre)
		var sc := PanelContainer.new()
		sc.name = "ShopSlot_" + slot
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.set_meta("v4_skip_subtree", true)
		var sbg: Color = Color(0.12, 0.16, 0.13, 0.58) if unlocked else Color(0.07, 0.08, 0.075, 0.40)
		var sbcol: Color = Color(accent.r, accent.g, accent.b, 0.85) if filled else (Color(KQUiV4.C_PAPER.r, KQUiV4.C_PAPER.g, KQUiV4.C_PAPER.b, 0.26) if unlocked else Color(0.5, 0.5, 0.48, 0.18))
		var ssb := KQUi.style_flat(sbg, 8, 9.0, 5.0, sbcol, 1)
		ssb.border_width_left = 3
		ssb.border_color = sbcol
		sc.add_theme_stylebox_override("panel", ssb)
		sh.add_child(sc)
		var sv := KQUi.vbox(1)
		sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sc.add_child(sv)
		var s1 := KQUi.hbox(5)
		s1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(s1)
		var sl1 := KQUi.label("%s · %s" % [slot_name, slot.to_upper()], 9.6, (Color("#ffcf87") if filled else Color(0.85, 0.80, 0.72, 0.62 if unlocked else 0.36)), false, true)
		sl1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s1.add_child(sl1)
		var st_txt: String = "Equipped" if filled else ("Empty slot · open" if unlocked else "Unlocks at Lv.%d" % unlock_level)
		var st_col: Color = (Color("#9fe8c8") if filled else (Color(0.85, 0.80, 0.72, 0.66) if unlocked else Color(0.78, 0.78, 0.76, 0.42)))
		var sl2 := KQUi.label(st_txt, 9.0, st_col, false, true)
		sl2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s1.add_child(sl2)
		var sl3_txt: String = ("\"%s\"" % item_name) if filled else ("Empty slot · pick below" if unlocked else "Not open · reach Lv.%d" % unlock_level)
		var sl3 := KQUi.label(sl3_txt, 12.0, (KQUiV4.C_PAPER_LIGHT if filled else Color(0.88, 0.84, 0.76, 0.72 if unlocked else 0.42)), false, true, true)
		sl3.clip_text = true
		sl3.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(sl3)
		var eff_txt: String = ""
		var eff_lines: Array = sd.get("effect_lines", [])
		if filled:
			eff_txt = " · ".join(eff_lines)
		elif unlocked:
			eff_txt = "Not equipped · no bonus"
		else:
			eff_txt = "Unlocks the %s slot for stationery" % slot_name
		var sl4 := KQUi.label(eff_txt, 9.2, (Color("#ffcf87") if filled else Color(0.82, 0.78, 0.70, 0.58 if unlocked else 0.34)), false, true)
		sl4.clip_text = true
		sl4.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sv.add_child(sl4)
		shop_slot_cards[slot] = {"panel": sc, "title_lbl": sl1, "status_lbl": sl2, "name_lbl": sl3, "effect_lbl": sl4, "unlocked": unlocked, "item_id": item_id, "slot_name": slot_name}

	# ---- active stationery effects summary strip
	var sum_p := PanelContainer.new()
	sum_p.name = "ShopEffectSummary"
	var sum_sb := KQUi.style_flat(Color(0.12, 0.10, 0.07, 0.06), 8, 10.0, 5.0, Color(0.35, 0.28, 0.18, 0.24), 1)
	sum_sb.border_width_left = 3
	sum_sb.border_color = Color(0.55, 0.38, 0.18, 0.55)
	sum_p.add_theme_stylebox_override("panel", sum_sb)
	sum_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sum_p)
	var sum_h := KQUi.hbox(8)
	sum_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_p.add_child(sum_h)
	var sum_tag := KQUi.label("Stationery active", 11.0, c_ochre, false, true)
	sum_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sum_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_h.add_child(sum_tag)
	shop_summary_lbl = KQUi.label(str(data.get("summary_text", "")), 11.2, (c_soft if active_lines.is_empty() else c_ink), true, not active_lines.is_empty())
	shop_summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_summary_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shop_summary_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_h.add_child(shop_summary_lbl)
	var sum_stack := KQUi.label("Stacks with thoughts", 9.6, c_soft, false, true)
	sum_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sum_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_h.add_child(sum_stack)

	# ---- 12 shop cards arranged 4 columns (slots) x 3 rows (tiers)
	var ordered: Array = []
	for slot_o in data.get("slot_order", []):
		for st_v in catalog:
			if typeof(st_v) == TYPE_DICTIONARY and str(st_v.get("slot", "")) == str(slot_o):
				ordered.append(st_v)
	var grid := GridContainer.new()
	grid.name = "ShopGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)
	var slot_seen: Dictionary = {}
	for st_v2 in ordered:
		var st: Dictionary = st_v2
		var iid: String = str(st.get("item_id", ""))
		var item: Dictionary = st.get("item", {})
		var item_name: String = str(item.get("name", iid))
		var slot: String = str(st.get("slot", ""))
		var slot_name: String = str(st.get("slot_name", slot))
		var state: String = str(st.get("state", "buyable"))
		var state_label: String = str(st.get("state_label", "Buy"))
		var price: int = int(st.get("price", 0))
		var unlock_level: int = int(st.get("unlock_level", 1))
		var accent: Color = slot_colors.get(slot, c_ochre)
		var st_col: Color = c_green
		if state == "owned":
			st_col = c_ochre
		elif state == "slot_locked":
			st_col = c_locked
		elif state == "coins_low":
			st_col = c_rust
		var card := PanelContainer.new()
		card.name = "ShopItem_" + iid
		card.custom_minimum_size = Vector2(270, 128)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.set_meta("v4_skip_subtree", true)
		var card_bg: Color = Color(0.16, 0.12, 0.08, 0.05)
		var card_bd: Color = Color(accent.r, accent.g, accent.b, 0.52)
		if state == "equipped":
			card_bg = Color(0.80, 0.50, 0.22, 0.12)
			card_bd = Color(0.55, 0.35, 0.14, 0.76)
		elif state == "owned":
			card_bg = Color(0.16, 0.12, 0.08, 0.06)
			card_bd = Color(accent.r, accent.g, accent.b, 0.58)
		elif state == "slot_locked":
			card_bg = Color(0.16, 0.12, 0.08, 0.025)
			card_bd = Color(0.35, 0.28, 0.18, 0.20)
		elif state == "coins_low":
			card_bg = Color(0.16, 0.12, 0.08, 0.035)
			card_bd = Color(0.45, 0.28, 0.20, 0.28)
		var csb := KQUi.style_flat(card_bg, 9, 9.0, 6.0, card_bd, 1)
		csb.border_width_left = 4
		csb.border_color = card_bd
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)
		var cv := KQUi.vbox(2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(cv)
		var ch := KQUi.hbox(4)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(ch)
		var name_l: Label = KQUi.label(item_name, 13.6, (c_ink if state != "slot_locked" else c_locked), false, true, true)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.clip_text = true
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.tooltip_text = "%s · %s slot · %s" % [item_name, slot_name, str(item.get("desc", ""))]
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(name_l)
		var st_pill: PanelContainer = _crpg_paper_pill(state_label, st_col, 8.2)
		st_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(st_pill)
		var desc_l: Label = KQUi.label(str(item.get("desc", "")), 9.4, (c_soft if state != "slot_locked" else Color(0.42, 0.37, 0.31, 0.62)), true)
		desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(desc_l)
		for ln_v in item.get("effect_lines", []):
			var eff_col: Color = (c_ochre if state == "equipped" else (c_ink if state == "owned" else (c_soft if state != "slot_locked" else Color(0.42, 0.37, 0.31, 0.66))))
			var el: Label = KQUi.label("◆ " + str(ln_v), 10.0, eff_col, true, state == "equipped")
			el.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cv.add_child(el)
		var vsp := Control.new()
		vsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vsp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(vsp)
		var brow := KQUi.hbox(4)
		brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(brow)
		var price_txt: String = ("Owned · %d coins" % price) if bool(st.get("owned", false)) else ("%d coins" % price)
		var price_col: Color = (c_soft if bool(st.get("owned", false)) else (c_rust if not bool(st.get("affordable", true)) else c_ink))
		var price_lbl: Label = KQUi.label(price_txt, 10.0, price_col, false, true)
		price_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		price_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brow.add_child(price_lbl)
		var btn: KQInkButton
		if state == "equipped":
			btn = KQUiV4.ink_button("Unequip", "secondary", true)
			btn.pressed.connect(_shop_unequip.bind(slot))
			btn.tooltip_text = "Unequip \"%s\" from the %s slot to free it" % [item_name, slot_name]
		elif state == "owned":
			btn = KQUiV4.ink_button("Equip", "primary", true)
			btn.pressed.connect(_shop_equip.bind(iid))
			btn.tooltip_text = "Equip \"%s\" in the %s slot (applies and saves instantly)" % [item_name, slot_name]
		elif state == "slot_locked":
			btn = KQUiV4.ink_button("Unlocks at Lv.%d" % unlock_level, "ghost", true)
			btn.disabled = true
			btn.tooltip_text = "The %s slot unlocks at Lv.%d (you are Lv.%d)" % [slot_name, unlock_level, level]
		elif state == "coins_low":
			btn = KQUiV4.ink_button("Not enough coins", "ghost", true)
			btn.disabled = true
			btn.tooltip_text = "%d coins short (price %d, you have %d)" % [maxi(0, price - coins), price, coins]
		else:
			btn = KQUiV4.ink_button("Buy", "primary", true)
			btn.pressed.connect(_shop_buy.bind(iid))
			btn.tooltip_text = "Buy \"%s\" for %d coins" % [item_name, price]
		btn.name = "ShopBtn_" + iid
		btn.custom_minimum_size = Vector2(76, 26)
		btn.add_theme_font_size_override("font_size", 10.4)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		brow.add_child(btn)
		var s_idx: int = int(slot_seen.get(slot, 0))
		slot_seen[slot] = s_idx + 1
		shop_item_widgets[iid] = {
			"card": card, "btn": btn, "status_lbl": st_pill.get_child(0) as Label,
			"price_lbl": price_lbl, "name_lbl": name_l, "state": state, "state_label": state_label,
			"slot": slot, "slot_index": s_idx, "item": item, "price": price,
			"owned": bool(st.get("owned", false)), "equipped": bool(st.get("equipped", false)),
			"slot_unlocked": bool(st.get("slot_unlocked", true))
		}

	# ---- footer
	var foot := KQUi.hbox(8)
	vb.add_child(foot)
	var fl := KQUi.label("Prices are paid in coins · buying / equipping / unequipping saves instantly · checks, coin rewards, XP, clue XP and hotspot radius all take effect", 10.2, c_soft, false, true)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(fl)
	shop_char_btn = KQUiV4.ink_button("Character Sheet →", "secondary", true)
	shop_char_btn.name = "ShopCharBtn"
	shop_char_btn.tooltip_text = "Switch to the Character Sheet (4 attributes / 6 skills / XP bar / five gate reputations)"
	shop_char_btn.pressed.connect(_shop_switch_to.bind("char"))
	foot.add_child(shop_char_btn)
	shop_thought_btn = KQUiV4.ink_button("Thought Cabinet →", "secondary", true)
	shop_thought_btn.name = "ShopThoughtBtn"
	shop_thought_btn.tooltip_text = "Switch to the Thought Cabinet (8 thoughts · slots unlock by level)"
	shop_thought_btn.pressed.connect(_shop_switch_to.bind("thought"))
	foot.add_child(shop_thought_btn)
	shop_close_btn = KQUiV4.ink_button("Close ×", "secondary", true)
	shop_close_btn.name = "ShopCloseBtn"
	shop_close_btn.pressed.connect(close_stationery_shop)
	foot.add_child(shop_close_btn)
