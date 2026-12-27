extends SceneTree
## R02 probe: v4 UI kit (art, palette, components, legacy KQUi compatibility) + component gallery screenshot.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/ui_v4_probe.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
const SHOT_PATH := SHOT_DIR + "v4_round-02_components.png"
const C_INK := Color("#1a1714")
const C_BONE := Color("#f2ead8")
const C_OCHRE := Color("#b78445")
const C_OCHRE_LIGHT := Color("#d6a565")
const C_OCHRE_DARK := Color("#8a5f2c")
const C_INK_SOFT := Color("#6f5c47")

var checks: int = 0
var fails: int = 0
var refs: Dictionary = {}
var gallery: Control


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("[ui_v4] PASS " + label)
	else:
		fails += 1
		print("[ui_v4] FAIL " + label)


func _initialize() -> void:
	await process_frame
	_static_checks()
	_build_gallery()
	for i in range(10):
		await process_frame
	await _component_checks()
	_restore_gallery_visuals()
	for i in range(12):
		await process_frame
	await create_timer(0.25).timeout
	await _shot(SHOT_PATH)
	print("[ui_v4] DONE passes=%d failures=%d total=%d" % [checks - fails, fails, checks])
	quit(1 if fails > 0 else 0)


func _shot(path: String) -> void:
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var err: int = img.save_png(path)
	print("[ui_v4] shot=%s size=%s err=%d" % [path, str(img.get_size()), err])


# ================================================================ static checks
func _static_checks() -> void:
	var art: Dictionary = KQUiV4.check_art()
	print("[ui_v4] art=%s" % str(art))
	_check(bool(art.get("ok", false)) and int(art.get("found", 0)) == 28 and int(art.get("total", 0)) == 28,
		"assets/ui_v4: 28 textures + manifest present")
	var mf: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui_v4/manifest.json"))
	_check(mf is Dictionary and (mf as Dictionary).has("files") and ((mf as Dictionary)["files"] as Array).size() == 28,
		"manifest.json parses and lists 28 files")

	# palette (ART_BIBLE §2)
	_check(KQUiV4.C_NIGHT == Color("#1d2a26") and KQUiV4.C_PAPER == Color("#e6d8b8") and KQUiV4.C_OCHRE == Color("#b78445"),
		"palette night/paper/ochre match ART_BIBLE")
	_check(KQUiV4.C_RUST == Color("#9e3b2f") and KQUiV4.C_MIST == Color("#6f8f9a") and KQUiV4.C_LAMP == Color("#ffb45a"),
		"palette rust/mist/lamp match ART_BIBLE")
	_check(KQUiV4.C_INK == Color("#1a1714") and KQUiV4.C_BONE == Color("#f2ead8") and KQUiV4.C_DEEP == Color("#101815"),
		"palette ink/bone/deep match ART_BIBLE")
	_check(KQUiV4.C_BG == KQUiV4.C_NIGHT and KQUiV4.C_ORANGE == KQUiV4.C_OCHRE and KQUiV4.C_RED == KQUiV4.C_RUST,
		"semantic aliases (BG/ORANGE/RED) point at the oil palette")

	# voices + skills metadata
	var vc: Dictionary = KQUiV4.voice_colors()
	_check(vc.size() == 6 and vc["evidence"] == Color("#6f8f9a") and vc["empathy"] == Color("#42d9a5") and vc["composure"] == Color("#e6d8b8"),
		"6 voice colours match GAME_DESIGN §3.4")
	_check(KQUiV4.VOICE_NAMES["evidence"] == "Evidence" and KQUiV4.VOICE_NAMES["logic"] == "Logic" and KQUiV4.VOICE_NAMES["rhetoric"] == "Rhetoric"
		and KQUiV4.VOICE_NAMES["empathy"] == "Empathy" and KQUiV4.VOICE_NAMES["oratory"] == "Oratory" and KQUiV4.VOICE_NAMES["composure"] == "Composure",
		"6 voice names: Evidence/Logic/Rhetoric/Empathy/Oratory/Composure")
	var defs: Array = KQUiV4.skill_defs()
	var ids: Array = []
	for d in defs:
		ids.append(d["id"])
	_check(defs.size() == 6 and ids == ["evidence", "logic", "rhetoric", "empathy", "oratory", "composure"],
		"skill_defs(): 6 skills in canonical order")
	_check(KQUiV4.ATTRIBUTE_NAMES.size() == 4 and KQUiV4.ATTRIBUTE_NAMES["intellect"] == "Intellect" and KQUiV4.ATTRIBUTE_NAMES["composure"] == "Composure",
		"4 attributes Intellect/Empathy/Expression/Composure defined")

	# legacy KQUi compatibility (must stay untouched & working)
	_check(KQUi.C_ORANGE == Color("#ff6a2a") and KQUi.C_BG == Color("#070b13") and KQUi.C_GOLD == Color("#ffc857"),
		"legacy KQUi constants unchanged")
	var lp: PanelContainer = KQUi.panel()
	_check(lp != null and lp.has_theme_stylebox_override("panel"), "legacy KQUi.panel() still works")
	var lb: Button = KQUi.button("Old button", true, false, false)
	_check(lb != null and lb.has_theme_stylebox_override("normal") and lb.text == "Old button", "legacy KQUi.button() still works")
	var lt: TextEdit = KQUi.text_edit("Old paper")
	_check(lt != null and lt.text == "Old paper" and lt.has_theme_stylebox_override("normal"), "legacy KQUi.text_edit() still works")
	var lpill: PanelContainer = KQUi.pill("Old label", KQUi.C_ORANGE_LIGHT, Color(1, 0.4, 0.1, 0.12))
	_check(lpill != null and lpill.get_child_count() == 1, "legacy KQUi.pill() still works")
	var lprog: ProgressBar = KQUi.progress(3, 10)
	_check(lprog != null and absf(lprog.value - 3.0) < 0.001, "legacy KQUi.progress() still works")
	_check(KQUi.font_ui() != null and KQUi.font_serif_bold() != null and KQUi.font_italic() != null, "legacy KQUi fonts still load")

	# helper factories
	_check(KQUiV4.divider(true).texture != null and KQUiV4.divider(false).texture != null, "divider() ink/ochre textures load")
	_check(KQUiV4.stamp("seal").texture != null and KQUiV4.stamp("closed").texture != null and KQUiV4.stamp("mastered").texture != null,
		"stamp() seal/closed/mastered textures load")
	var vig: TextureRect = KQUiV4.vignette_overlay()
	var grn: TextureRect = KQUiV4.grain_overlay(0.5)
	_check(vig.texture != null and grn.texture != null and grn.stretch_mode == TextureRect.STRETCH_TILE and absf(grn.modulate.a - 0.5) < 0.01,
		"vignette + tileable grain overlays available")
	var pl: PanelContainer = KQUiV4.pill("Test", KQUiV4.C_OCHRE_LIGHT, Color(0.72, 0.52, 0.27, 0.14))
	_check(pl.get_child_count() == 1 and (pl.get_child(0) as Label).text == "Test", "pill() helper builds label chip")


# ================================================================ gallery
func _build_gallery() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#121b18")
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vig: TextureRect = KQUiV4.vignette_overlay()
	root.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var grain: TextureRect = KQUiV4.grain_overlay(0.42)
	root.add_child(grain)
	grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	gallery = Control.new()
	gallery.name = "Gallery"
	root.add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gallery.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	gallery.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	# ---------------- header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.custom_minimum_size.y = 42
	page.add_child(header)
	var brand := KQUiV4.label("KARMA & QUILL", 26, C_BONE, false, true, true)
	header.add_child(brand)
	header.add_child(KQUiV4.pill("v4.0 · The Painted Five Gates UI KIT", C_OCHRE_LIGHT, Color(0.72, 0.52, 0.27, 0.20), 11))
	header.add_child(KQUiV4.spacer(true))
	var hsub := KQUiV4.label("R02 component showcase · Aged paper dossier / Ink-green HUD / Inner voices / 2d6 check", 12, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.62))
	header.add_child(hsub)
	var seal_top := KQUiV4.stamp("seal")
	seal_top.custom_minimum_size = Vector2(46, 46)
	header.add_child(seal_top)

	# ---------------- body
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)

	_build_col_paper(body)
	_build_col_dark(body)
	_build_col_portrait(body)


func _cap_ink(t: String) -> Label:
	return KQUiV4.label(t, 11, C_INK_SOFT, false, true)


func _cap_bone(t: String) -> Label:
	return KQUiV4.label(t, 11, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.64), false, true)


func _build_col_paper(body: HBoxContainer) -> void:
	var col := KQUiV4.paper_panel("paper", 24, 16)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.24
	body.add_child(col)

	var v := KQUiV4.vbox(7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(KQUiV4.ink_label("Aged paper dossier · PaperPanel", 21, true, true))
	head.add_child(KQUiV4.spacer(true))
	head.add_child(KQUiV4.ink_label("D O S S I E R   ·   0 1", 10, false, false, Color(C_INK_SOFT.r, C_INK_SOFT.g, C_INK_SOFT.b, 0.75)))

	v.add_child(KQUiV4.label("Old paper #e6d8b8 · Ink green #1d2a26 · Ochre gold #b78445 · Rust red #9e3b2f · Mist blue #6f8f9a", 12, C_INK_SOFT, true))
	v.add_child(KQUiV4.divider(true, 10))

	v.add_child(_cap_ink("InkTabs · paper tabs (active item gets a hand-drawn ochre underline)"))
	var tabs_paper := KQUiV4.ink_tabs(["Threads", "Notebook", "Word cards", "Badges"], 1, "paper")
	v.add_child(tabs_paper)
	refs["tabs_paper"] = tabs_paper

	v.add_child(KQUiV4.divider(true, 10))
	v.add_child(_cap_ink("InkButton · primary / secondary / ghost / danger"))
	var row_b := HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 9)
	v.add_child(row_b)
	var b_primary := KQUiV4.ink_button("Submit for a score", "primary")
	var b_secondary := KQUiV4.ink_button("See you later", "secondary")
	var b_ghost := KQUiV4.ink_button("Preview", "ghost")
	var b_danger := KQUiV4.ink_button("Reset draft", "danger")
	row_b.add_child(b_primary)
	row_b.add_child(b_secondary)
	row_b.add_child(b_ghost)
	row_b.add_child(b_danger)
	refs["b_primary"] = b_primary
	refs["b_secondary"] = b_secondary
	refs["b_ghost"] = b_ghost
	refs["b_danger"] = b_danger

	var row_bs := HBoxContainer.new()
	row_bs.add_theme_constant_override("separation", 8)
	v.add_child(row_bs)
	var bs_primary := KQUiV4.ink_button("+ New clue", "primary", true)
	var bs_secondary := KQUiV4.ink_button("Later", "secondary", true)
	var bs_ghost := KQUiV4.ink_button("Edit", "ghost", true)
	var bs_danger := KQUiV4.ink_button("Delete", "danger", true)
	var bs_disabled := KQUiV4.ink_button("Submitted", "secondary", true)
	bs_disabled.disabled = true
	row_bs.add_child(bs_primary)
	row_bs.add_child(bs_secondary)
	row_bs.add_child(bs_ghost)
	row_bs.add_child(bs_danger)
	row_bs.add_child(bs_disabled)
	refs["b_small_primary"] = bs_primary
	refs["b_small_disabled"] = bs_disabled

	v.add_child(KQUiV4.divider(true, 10))
	v.add_child(_cap_ink("Stamps · stamp_seal / stamp_closed / stamp_mastered"))
	var stamp_row := HBoxContainer.new()
	stamp_row.add_theme_constant_override("separation", 10)
	v.add_child(stamp_row)
	var st_seal := KQUiV4.stamp("seal")
	st_seal.custom_minimum_size = Vector2(60, 60)
	stamp_row.add_child(st_seal)
	var st_closed := KQUiV4.stamp("closed")
	st_closed.custom_minimum_size = Vector2(158, 60)
	stamp_row.add_child(st_closed)
	var st_mastered := KQUiV4.stamp("mastered")
	st_mastered.custom_minimum_size = Vector2(158, 60)
	stamp_row.add_child(st_mastered)

	v.add_child(KQUiV4.divider(true, 10))

	# nested paper_sheet card — writing-studio flavour
	var sheet := KQUiV4.paper_panel("sheet", 16, 12)
	v.add_child(sheet)
	var sv := KQUiV4.vbox(5)
	sv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.add_child(sv)
	var sh_head := HBoxContainer.new()
	sv.add_child(sh_head)
	sh_head.add_child(KQUiV4.ink_label("Dossier #07 · History Gate", 15, true, true))
	sh_head.add_child(KQUiV4.spacer(true))
	sh_head.add_child(KQUiV4.label("Thread read", 11, C_OCHRE_DARK, false, true))
	sv.add_child(KQUiV4.divider(true, 8))
	var sample := KQUiV4.label("The accounts of 1789 in this thread leave out the grain riots, the price of bread, and who actually paid for the Bastille's gunpowder.", 13, Color("#3a3026"), true, false, true)
	sv.add_child(sample)
	var sh_foot := HBoxContainer.new()
	sv.add_child(sh_foot)
	sh_foot.add_child(KQUiV4.label("Clues 2 / 3", 11, C_OCHRE_DARK, false, true))
	sh_foot.add_child(KQUiV4.spacer(true))
	sh_foot.add_child(KQUiV4.label("Best score 86", 11, C_INK, false, true))
	sh_foot.add_child(KQUiV4.spacer(true))
	sh_foot.add_child(KQUiV4.label("Open dossier →", 11, C_OCHRE_DARK, false, true))

	v.add_child(KQUiV4.spacer(true))
	v.add_child(KQUiV4.label("Assets: tools/gen_ui_art_v4.py → assets/ui_v4/ (28 pieces, procedural with fixed seed) · legacy KQUi API stays compatible", 10, Color(C_INK_SOFT.r, C_INK_SOFT.g, C_INK_SOFT.b, 0.85)))


func _build_col_dark(body: HBoxContainer) -> void:
	var col := KQUiV4.dark_panel(20, 16)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.04
	body.add_child(col)

	var v := KQUiV4.vbox(7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(v)

	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(KQUiV4.label("Ink-green HUD · PaperDark", 19, C_BONE, false, true, true))
	head.add_child(KQUiV4.spacer(true))
	head.add_child(KQUiV4.label("HUD / RPG", 9, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.46), false, true))
	v.add_child(KQUiV4.label("Character card · XP bar · skill rows · 2d6 check (bone-white text on dark)", 11, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.62), true))

	var tabs_dark := KQUiV4.ink_tabs(["Adventure", "Notebook", "Badges", "Character"], 0, "dark")
	v.add_child(tabs_dark)
	refs["tabs_dark"] = tabs_dark

	v.add_child(_cap_bone("XPBar · XP bar (ink tick marks at 25 / 50 / 75%)"))
	var xp1 := KQUiV4.xp_bar(3, 76, 160)
	v.add_child(xp1)
	var xp2 := KQUiV4.xp_bar(6, 236, 280)
	v.add_child(xp2)
	refs["xp1"] = xp1
	refs["xp2"] = xp2

	v.add_child(KQUiV4.divider(false, 10))

	var sk_head := HBoxContainer.new()
	v.add_child(sk_head)
	sk_head.add_child(_cap_bone("SkillRow · 6 skills (+ marks unspent points)"))
	sk_head.add_child(KQUiV4.spacer(true))
	sk_head.add_child(KQUiV4.pill("Skill points 2", C_OCHRE_LIGHT, Color(0.72, 0.52, 0.27, 0.18), 10))

	var sk_vals := {"evidence": 3, "logic": 2, "rhetoric": 3, "empathy": 2, "oratory": 2, "composure": 2}
	var sk_plus := {"logic": true, "composure": true}
	var skill_rows: Dictionary = {}
	for sd in KQUiV4.skill_defs():
		var sid: String = str(sd["id"])
		var row := KQUiV4.skill_row(sid, str(sd["cn"]), str(sd["en"]), sd["color"], int(sk_vals[sid]), 6, bool(sk_plus.get(sid, false)))
		v.add_child(row)
		skill_rows[sid] = row
	refs["skill_rows"] = skill_rows

	v.add_child(KQUiV4.divider(false, 10))
	var dice_head := HBoxContainer.new()
	v.add_child(dice_head)
	dice_head.add_child(_cap_bone("DieRoll · 2d6 (0.6s roll, 6/6 gold frame · 1/1 rust-red frame)"))
	dice_head.add_child(KQUiV4.spacer(true))
	dice_head.add_child(KQUiV4.label("2d6 + skill", 10, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.48), false, false))

	var dice_row := HBoxContainer.new()
	dice_row.add_theme_constant_override("separation", 22)
	dice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dice_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(dice_row)

	var blk1 := VBoxContainer.new()
	blk1.add_theme_constant_override("separation", 3)
	dice_row.add_child(blk1)
	var die_crit := KQUiV4.die_roll(6, 6)
	blk1.add_child(die_crit)
	var cap1 := KQUiV4.label("6 · 6 Critical success · gold frame", 11, C_OCHRE_LIGHT, false, true)
	cap1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blk1.add_child(cap1)

	var blk2 := VBoxContainer.new()
	blk2.add_theme_constant_override("separation", 3)
	dice_row.add_child(blk2)
	var die_fail := KQUiV4.die_roll(1, 1)
	blk2.add_child(die_fail)
	var cap2 := KQUiV4.label("1 · 1 Critical failure · rust-red frame", 11, Color("#d68878"), false, true)
	cap2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blk2.add_child(cap2)

	refs["die_crit"] = die_crit
	refs["die_fail"] = die_fail

	v.add_child(KQUiV4.spacer(true))
	v.add_child(KQUiV4.label("Ink green 60% · old paper 30% · ochre gold/rust red 10% — one focal point per screen", 10, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.42)))


func _build_col_portrait(body: HBoxContainer) -> void:
	var col3 := VBoxContainer.new()
	col3.add_theme_constant_override("separation", 10)
	col3.custom_minimum_size.x = 318
	col3.size_flags_horizontal = Control.SIZE_FILL
	col3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(col3)

	var voice := KQUiV4.voice_column({
		"logic": {"line": "Too few connectors; the second paragraph jumps ahead."},
		"rhetoric": {"line": "\"Important\" repeats three times; try another word."},
	})
	voice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	voice.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col3.add_child(voice)
	refs["voice"] = voice

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_SHRINK_END
	col3.add_child(center)

	var portrait := KQUiV4.portrait_frame("Ada", "Talk", C_OCHRE_LIGHT, "History Gate · AskHistorians")
	var av := "res://assets/avatars/npc_historian.png"
	if ResourceLoader.exists(av):
		portrait.set_portrait_texture(load(av))
	center.add_child(portrait)
	refs["portrait"] = portrait


# ================================================================ component checks
func _component_checks() -> void:
	# ---- PaperPanel
	var pp := KQUiV4.paper_panel("paper", 22, 16)
	var sb_pp: StyleBox = pp.get_stylebox()
	_check(sb_pp is StyleBoxTexture and (sb_pp as StyleBoxTexture).texture != null
		and (sb_pp as StyleBoxTexture).texture_margin_left == 36.0
		and (sb_pp as StyleBoxTexture).content_margin_left == 22.0,
		"PaperPanel(paper): StyleBoxTexture, 36px slice, pad 22")
	var ppd := KQUiV4.dark_panel(18, 14)
	var sb_ppd: StyleBox = ppd.get_stylebox()
	_check(ppd.get_variant() == "dark" and sb_ppd is StyleBoxTexture
		and (sb_ppd as StyleBoxTexture).texture.resource_path.ends_with("paper_dark.png"),
		"PaperPanel(dark): uses paper_dark.png texture")
	var pps := KQUiV4.paper_panel("sheet")
	var sb_pps: StyleBox = pps.get_stylebox()
	_check(pps.get_variant() == "sheet" and sb_pps is StyleBoxTexture
		and (sb_pps as StyleBoxTexture).texture_margin_left == 28.0,
		"PaperPanel(sheet): 28px slice, paper_sheet.png")

	# ---- InkButton
	var bp: Button = refs["b_primary"]
	var bs: Button = refs["b_secondary"]
	var bg: Button = refs["b_ghost"]
	var bd: Button = refs["b_danger"]
	_check(bp.get_theme_stylebox("normal") is StyleBoxTexture and (bp.get_theme_stylebox("normal") as StyleBoxTexture).texture != null,
		"InkButton(primary): normal uses texture stylebox")
	_check(bp.get_theme_color("font_color") == C_INK and bs.get_theme_color("font_color") == C_BONE
		and bg.get_theme_color("font_color") == C_INK and bd.get_theme_color("font_color") == C_BONE,
		"InkButton font colours: primary/ghost ink, secondary/danger bone")
	var sb_n: StyleBox = bp.get_theme_stylebox("normal")
	var sb_p: StyleBox = bp.get_theme_stylebox("pressed")
	_check(absf((sb_p.content_margin_top - sb_n.content_margin_top) - 1.0) < 0.001 and sb_p.content_margin_bottom < sb_n.content_margin_bottom,
		"InkButton pressed state sinks text by 1px")
	var bsp: Button = refs["b_small_primary"]
	var bsd: Button = refs["b_small_disabled"]
	var sb_dis: StyleBox = bsd.get_theme_stylebox("disabled")
	_check(bsp.custom_minimum_size.y == 32.0 and bp.custom_minimum_size.y == 44.0, "InkButton small=32px / normal=44px min height")
	_check(bsd.disabled and sb_dis is StyleBoxTexture and absf((sb_dis as StyleBoxTexture).modulate_color.a - 0.4) < 0.01,
		"InkButton disabled: texture stylebox modulated to 40%")

	# ---- InkTabs
	var td: KQInkTabs = refs["tabs_dark"]
	var tab_sig: Array = []
	td.tab_changed.connect(func(i: int) -> void: tab_sig.append(i))
	_check(td.get_tab_buttons().size() == 4 and td.get_current() == 0, "InkTabs: 4 tabs built, current=0")
	td.get_tab_buttons()[2].pressed.emit()
	_check(td.get_current() == 2 and tab_sig == [2], "InkTabs: pressing tab 2 changes selection and emits tab_changed(2)")
	_check(absf(td.get_underline(2).modulate.a - 1.0) < 0.001 and td.get_underline(0).modulate.a == 0.0,
		"InkTabs: active tab underline visible, others hidden")
	td.select(0)
	_check(td.get_current() == 0 and td.get_underline(0).modulate.a == 1.0 and td.get_underline(2).modulate.a == 0.0,
		"InkTabs.select(): updates underline without emitting")
	var tp: KQInkTabs = refs["tabs_paper"]
	_check(tp.get_current() == 1 and tp.tone == "paper" and tp.get_underline(1).modulate.a == 1.0, "InkTabs(paper tone): selected=1 underline visible")

	# ---- XPBar
	var xp1: KQXPBar = refs["xp1"]
	var xp2: KQXPBar = refs["xp2"]
	_check(absf(xp1.get_ratio() - 76.0 / 160.0) < 0.001 and absf(xp2.get_ratio() - 236.0 / 280.0) < 0.001, "XPBar: ratio matches 76/160 and 236/280")
	_check(xp1._txt_track != null and xp1._txt_fill != null and xp1.level == 3 and xp1.xp == 76 and xp1.xp_needed == 160,
		"XPBar: track/fill textures loaded, level/xp values stored")
	xp1.set_progress(2, 100, 100)
	_check(absf(xp1.get_ratio() - 1.0) < 0.001 and xp1.level == 2, "XPBar.set_progress(): ratio clamps to 1.0")
	xp1.set_progress(3, 76, 160)

	# ---- SkillRow
	var rows: Dictionary = refs["skill_rows"]
	_check(rows.size() == 6, "SkillRow: all 6 skills instantiated")
	var logic_row: KQSkillRow = rows["logic"]
	var evi_row: KQSkillRow = rows["evidence"]
	_check(logic_row.get_value() == 2 and logic_row.is_plus_visible() and not evi_row.is_plus_visible(),
		"SkillRow: '+' visible only when can_add")
	_check(logic_row._pips.value == 2 and logic_row._pips.max_value == 6, "SkillRow pips reflect value 2 / max 6")
	var plus_sig: Array = []
	logic_row.plus_pressed.connect(func(id: String) -> void: plus_sig.append(id))
	logic_row.press_plus()
	_check(plus_sig == ["logic"], "SkillRow.press_plus(): emits plus_pressed('logic')")
	evi_row.press_plus()
	_check(plus_sig == ["logic"], "SkillRow: hidden '+' emits nothing")
	evi_row.set_value(4, 6, true)
	_check(evi_row.get_value() == 4 and evi_row._pips.value == 4 and evi_row.is_plus_visible(), "SkillRow.set_value(): updates pips and '+' visibility")
	evi_row.set_value(3, 6, false)
	logic_row.can_add = true

	# ---- VoiceColumn
	var voice: KQVoiceColumn = refs["voice"]
	_check(voice.get_voice_count() == 6 and voice.get_voice_ids() == ["evidence", "logic", "rhetoric", "empathy", "oratory", "composure"],
		"VoiceColumn: 6 voices in canonical order")
	_check(voice.is_active("logic") and voice.is_active("rhetoric") and not voice.is_active("evidence"),
		"VoiceColumn: initial sample highlights logic + rhetoric")
	_check(voice.get_displayed_line("logic") == "Too few connectors; the second paragraph jumps ahead." and voice.get_row_panel("logic").modulate.a == 1.0,
		"VoiceColumn: active voice shows its line at full alpha")
	_check(voice.get_displayed_line("evidence") == "……" and absf(voice.get_row_panel("evidence").modulate.a - 0.55) < 0.01,
		"VoiceColumn: idle voice at 0.55 alpha with '……'")
	voice.speak("oratory", "Hold the Verdict.")
	_check(voice.is_active("oratory") and voice.get_active_ids() == ["logic", "rhetoric", "oratory"] and voice.get_line("oratory") == "Hold the Verdict.",
		"VoiceColumn.speak(): activates voice and stores line")
	voice.silence("oratory")
	_check(not voice.is_active("oratory") and voice.get_line("oratory") == "" and voice.get_displayed_line("oratory") == "……",
		"VoiceColumn.silence(): clears line and returns to idle")
	var v_sig: Array = []
	voice.voice_pressed.connect(func(id: String) -> void: v_sig.append(id))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	voice.get_row_panel("evidence").gui_input.emit(click)
	_check(v_sig == ["evidence"], "VoiceColumn row click emits voice_pressed('evidence')")
	var tmp_v := KQUiV4.voice_column({"logic": {"line": "Custom line", "name": "Logic"}})
	_check(tmp_v.is_active("logic") and tmp_v.get_line("logic") == "Custom line" and tmp_v.get_voice_count() == 6,
		"VoiceColumn.setup(voices): custom line stays active after build")

	# ---- PortraitFrame
	var pf: KQPortraitFrame = refs["portrait"]
	_check(pf.get_name_text() == "Ada" and pf.get_status_text() == "Talk" and pf.get_subtitle() == "History Gate · AskHistorians",
		"PortraitFrame: name/status/subtitle stored")
	_check(pf.has_portrait() and not pf._placeholder.visible and pf._content.get_child_count() == 1,
		"PortraitFrame.set_portrait_texture(): portrait shown, placeholder hidden")
	_check(pf.get_portrait_overlay().texture != null and pf.get_portrait_slot() != null, "PortraitFrame: paper frame overlay + slot present")
	pf.set_status("Reward ready", C_OCHRE)
	_check(pf._status_lbl.text == "Reward ready" and pf._status_sb.bg_color.r < 0.25 and pf._status_sb.bg_color.a > 0.85
		and pf._status_lbl.get_theme_color("font_color").r > 0.7,
		"PortraitFrame.set_status(): ink pill, accent border, readable text")
	var tmp_pf := KQUiV4.portrait_frame("Momo", "Waiting to talk")
	_check(not tmp_pf.has_portrait() and tmp_pf._placeholder.visible, "PortraitFrame: fresh frame shows placeholder")
	var dummy := ColorRect.new()
	tmp_pf.set_portrait_control(dummy)
	_check(tmp_pf.has_portrait() and dummy.get_parent() == tmp_pf._content and not tmp_pf._placeholder.visible,
		"PortraitFrame.set_portrait_control(): mounts live Control (R08 SubViewport ready)")
	tmp_pf.clear_portrait()
	_check(not tmp_pf.has_portrait() and tmp_pf._placeholder.visible and tmp_pf._content.get_child_count() == 0,
		"PortraitFrame.clear_portrait(): restores placeholder")

	# ---- DieRoll
	var dc: KQDieRoll = refs["die_crit"]
	var df: KQDieRoll = refs["die_fail"]
	_check(dc.state == "crit_success" and dc.is_critical() == "crit_success" and dc.get_total() == 12,
		"DieRoll(6,6): crit_success, total 12")
	_check(df.state == "crit_fail" and df.is_critical() == "crit_fail" and df.get_total() == 2,
		"DieRoll(1,1): crit_fail, total 2")
	var pip_counts: Array = []
	for f in range(1, 7):
		pip_counts.append(KQDieRoll.pips_for(f).size())
	_check(pip_counts == [1, 2, 3, 4, 5, 6], "DieRoll.pips_for(1..6): 1/2/3/4/5/6 pips")
	var dn := KQUiV4.die_roll(3, 5)
	_check(dn.state == "normal" and dn.is_critical() == "", "DieRoll(3,5): normal state, no crit")
	var inst_sig: Array = []
	dn.roll_finished.connect(func(a: int, b: int) -> void: inst_sig.append([a, b]))
	dn.roll(4, 2, "auto", false)
	_check(not dn.rolling and dn.dice_a == 4 and dn.dice_b == 2 and inst_sig == [[4, 2]], "DieRoll.roll(animate=false): instant settle + signal")

	# animated roll needs _process -> mount a temp die in the tree
	var dtmp := KQUiV4.die_roll(1, 1)
	dtmp.visible = false
	root.add_child(dtmp)
	var anim_sig: Array = []
	dtmp.roll_finished.connect(func(a: int, b: int) -> void: anim_sig.append([a, b]))
	dtmp.roll(5, 3, "auto", true)
	_check(dtmp.rolling and dtmp.state == "crit_fail", "DieRoll.roll(animate=true): enters rolling, keeps previous frame until settle")
	await create_timer(0.85).timeout
	_check(not dtmp.rolling and dtmp.dice_a == 5 and dtmp.dice_b == 3 and dtmp.state == "normal" and anim_sig == [[5, 3]],
		"DieRoll 0.6s tumble settles on 5,3, state normal, emits roll_finished")
	dtmp.queue_free()


func _restore_gallery_visuals() -> void:
	var td: KQInkTabs = refs["tabs_dark"]
	td.select(0)
	var tp: KQInkTabs = refs["tabs_paper"]
	tp.select(1)
	var voice: KQVoiceColumn = refs["voice"]
	voice.reset()
	voice.speak("logic", "Too few connectors; the second paragraph jumps ahead.")
	voice.speak("rhetoric", "\"Important\" repeats three times; try another word.")
	var pf: KQPortraitFrame = refs["portrait"]
	pf.set_status("Talk", C_OCHRE_LIGHT)
	var dc: KQDieRoll = refs["die_crit"]
	dc.set_result(6, 6, "auto")
	var df: KQDieRoll = refs["die_fail"]
	df.set_result(1, 1, "auto")