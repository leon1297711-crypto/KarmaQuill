extends RefCounted
class_name KQUiV4
## Karma & Quill v4.0 UI kit facade ("Oil-paint Five-Gates Town").
## Palette, fonts (borrowed from KQUi so v3 helpers keep working), art lookups and factories for:
##   PaperPanel / InkButton / InkTabs / XPBar / SkillRow / PortraitFrame / VoiceColumn / DieRoll.
## The legacy KQUi class (scripts/UiKit.gd) is left untouched and fully compatible.

const ART_DIR := "res://assets/ui_v4/"

# ---------------------------------------------------------------- palette (ART_BIBLE §2)
const C_NIGHT := Color("#1d2a26")        # ink-green night — 60% background / panels
const C_DEEP := Color("#101815")         # deep ink — vignette, shadows
const C_PAPER := Color("#e6d8b8")        # old paper — 30% dossier surfaces
const C_PAPER_DARK := Color("#cbb892")   # old paper dark — edges, dividers
const C_PAPER_LIGHT := Color("#eee2c8")
const C_OCHRE := Color("#b78445")        # ochre gold — 10% accent / interactive
const C_OCHRE_LIGHT := Color("#d6a565")
const C_OCHRE_DARK := Color("#8a5f2c")
const C_RUST := Color("#9e3b2f")         # rust red — danger / red checks
const C_MIST := Color("#6f8f9a")         # mist blue — cold light, secondary info
const C_LAMP := Color("#ffb45a")         # lamp warm — gas lamps, glows, pickups
const C_INK := Color("#1a1714")          # ink black — text & outlines on paper
const C_INK_SOFT := Color("#6f5c47")
const C_BONE := Color("#f2ead8")         # bone white — text on dark

# Semantic aliases (shared vocabulary with v3 KQUi, re-pointed to the oil palette)
const C_BG := C_NIGHT
const C_BG2 := C_DEEP
const C_PANEL_DARK := Color(0.114, 0.165, 0.149, 0.92)
const C_PANEL_SOLID := C_NIGHT
const C_TEXT := C_BONE
const C_MUTED := Color("#b8b29f")
const C_DIM := Color("#8d897b")
const C_ORANGE := C_OCHRE
const C_ORANGE_LIGHT := C_OCHRE_LIGHT
const C_GOLD := C_LAMP
const C_GOLD_DEEP := C_OCHRE_DARK
const C_BLUE := C_MIST
const C_GREEN := Color("#42d9a5")
const C_RED := C_RUST
const C_PURPLE := Color("#8b7aa8")

# ---------------------------------------------------------------- inner voices (GAME_DESIGN §3.4)
const VOICE_ORDER := ["evidence", "logic", "rhetoric", "empathy", "oratory", "composure"]
const VOICE_NAMES := {
	"evidence": "Evidence", "logic": "Logic", "rhetoric": "Rhetoric",
	"empathy": "Empathy", "oratory": "Oratory", "composure": "Composure",
}
const VOICE_COLOR_HEX := {
	"evidence": "#6f8f9a", "logic": "#b78445", "rhetoric": "#9e3b2f",
	"empathy": "#42d9a5", "oratory": "#ff8a3d", "composure": "#e6d8b8",
}

# ---------------------------------------------------------------- 4 attributes / 6 skills (GAME_DESIGN §3.1)
const ATTRIBUTE_ORDER := ["intellect", "psyche", "expression", "composure"]
const ATTRIBUTE_NAMES := {
	"intellect": "Intellect", "psyche": "Psyche", "expression": "Expression", "composure": "Composure",
}
const SKILL_IDS := ["evidence", "logic", "rhetoric", "empathy", "oratory", "composure"]

# ---------------------------------------------------------------- community accents (ART_BIBLE §5)
const COMMUNITY_COLORS := {
	"askhistorians": Color("#c88449"),
	"neutralpolitics": Color("#6f8f9a"),
	"amitheasshole": Color("#4fae8c"),
	"explainlikeimfive": Color("#c9a24a"),
	"historymemes": Color("#b3544a"),
}

const ART_FILES := [
	"paper_panel.png", "paper_sheet.png", "paper_dark.png",
	"divider_ink.png", "divider_ochre.png", "tab_underline.png",
	"btn_primary_normal.png", "btn_primary_hover.png", "btn_primary_pressed.png",
	"btn_danger_normal.png", "btn_danger_hover.png", "btn_danger_pressed.png",
	"btn_secondary_normal.png", "btn_secondary_hover.png", "btn_secondary_pressed.png",
	"btn_ghost_normal.png", "btn_ghost_hover.png", "btn_ghost_pressed.png",
	"stamp_seal.png", "stamp_closed.png", "stamp_mastered.png",
	"vignette.png", "paper_grain.png",
	"portrait_frame.png", "portrait_bg.png",
	"xp_track.png", "xp_fill.png", "die_face.png",
]


# ---------------------------------------------------------------- art lookup
static func tex_path(file_name: String) -> String:
	return ART_DIR + file_name


static func has_tex(file_name: String) -> bool:
	return ResourceLoader.exists(ART_DIR + file_name)


static func load_tex(file_name: String) -> Texture2D:
	var p: String = ART_DIR + file_name
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


static func check_art() -> Dictionary:
	var missing: Array = []
	for f in ART_FILES:
		if not ResourceLoader.exists(ART_DIR + f):
			missing.append(f)
	var manifest_ok: bool = ResourceLoader.exists(ART_DIR + "manifest.json") or FileAccess.file_exists(ART_DIR + "manifest.json")
	return {
		"ok": missing.is_empty() and manifest_ok,
		"found": ART_FILES.size() - missing.size(),
		"total": ART_FILES.size(),
		"missing": missing,
		"manifest_ok": manifest_ok,
	}


# ---------------------------------------------------------------- voices / skills data
static func voice_colors() -> Dictionary:
	var out: Dictionary = {}
	for k in VOICE_COLOR_HEX.keys():
		out[k] = Color(VOICE_COLOR_HEX[k])
	return out


## Ordered skill definitions with display names, attribute owner, voice accent and initial values.
static func skill_defs() -> Array:
	var vc: Dictionary = voice_colors()
	return [
		{"id": "evidence", "cn": "Evidence", "en": "EVIDENCE", "attr": "Intellect", "attr_id": "intellect", "color": vc["evidence"]},
		{"id": "logic", "cn": "Logic", "en": "LOGIC", "attr": "Intellect", "attr_id": "intellect", "color": vc["logic"]},
		{"id": "rhetoric", "cn": "Rhetoric", "en": "RHETORIC", "attr": "Psyche", "attr_id": "psyche", "color": vc["rhetoric"]},
		{"id": "empathy", "cn": "Empathy", "en": "EMPATHY", "attr": "Psyche", "attr_id": "psyche", "color": vc["empathy"]},
		{"id": "oratory", "cn": "Oratory", "en": "ORATORY", "attr": "Expression", "attr_id": "expression", "color": vc["oratory"]},
		{"id": "composure", "cn": "Composure", "en": "COMPOSURE", "attr": "Composure", "attr_id": "composure", "color": vc["composure"]},
	]


# ---------------------------------------------------------------- fonts (via legacy KQUi, untouched)
static func font_ui() -> SystemFont:
	return KQUi.font_ui()


static func font_bold() -> SystemFont:
	return KQUi.font_bold()


static func font_serif() -> SystemFont:
	return KQUi.font_serif()


static func font_serif_bold() -> SystemFont:
	return KQUi.font_serif_bold()


static func font_italic() -> SystemFont:
	return KQUi.font_italic()


# ---------------------------------------------------------------- labels & layout helpers
static func label(text: String, size: int = 15, color: Color = C_BONE, wrap: bool = false,
		bold: bool = false, serif: bool = false) -> Label:
	return KQUi.label(text, size, color, wrap, bold, serif)


static func ink_label(text: String, size: int = 14, bold: bool = false, serif: bool = false,
		color: Color = C_INK) -> Label:
	return KQUi.label(text, size, color, false, bold, serif)


static func hbox(sep: int = 10) -> HBoxContainer:
	return KQUi.hbox(sep)


static func vbox(sep: int = 10) -> VBoxContainer:
	return KQUi.vbox(sep)


static func spacer(expand_h: bool = true, expand_v: bool = false) -> Control:
	return KQUi.spacer(expand_h, expand_v)


static func hsep(amount: int = 8) -> Control:
	return KQUi.hsep(amount)


static func vsep(amount: int = 8) -> Control:
	return KQUi.vsep(amount)


static func pill(text: String, fg: Color = C_OCHRE_LIGHT, bg: Color = Color(0.72, 0.52, 0.27, 0.14), font_size: int = 11) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(1)
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.50)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	p.add_theme_stylebox_override("panel", sb)
	var l := KQUi.label(text, font_size, fg, false, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


static func divider(on_paper: bool = false, height: float = 12.0) -> TextureRect:
	var tr := TextureRect.new()
	var f: String = "divider_ink.png" if on_paper else "divider_ochre.png"
	tr.texture = load_tex(f)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.custom_minimum_size = Vector2(40, height)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func vignette_overlay() -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load_tex("vignette.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return tr


static func grain_overlay(alpha: float = 0.55) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = load_tex("paper_grain.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.modulate = Color(1, 1, 1, alpha)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return tr


static func stamp(kind: String = "seal") -> TextureRect:
	var f: String = "stamp_seal.png"
	var min_sz := Vector2(128, 128)
	match kind:
		"closed":
			f = "stamp_closed.png"
			min_sz = Vector2(176, 68)
		"mastered":
			f = "stamp_mastered.png"
			min_sz = Vector2(176, 68)
	var tr := TextureRect.new()
	tr.texture = load_tex(f)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = min_sz
	tr.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


# ---------------------------------------------------------------- component factories
static func paper_panel(variant: String = "paper", pad_h: float = 20.0, pad_v: float = 18.0) -> KQPaperPanel:
	var p := KQPaperPanel.new()
	p.setup(variant, pad_h, pad_v)
	return p


static func dark_panel(pad_h: float = 18.0, pad_v: float = 16.0) -> KQPaperPanel:
	return paper_panel("dark", pad_h, pad_v)


static func ink_button(text: String, kind: String = "primary", small: bool = false) -> KQInkButton:
	var b := KQInkButton.new()
	b.setup(text, kind, small)
	return b


static func ink_tabs(items: Array, selected: int = 0, tone: String = "dark") -> KQInkTabs:
	var t := KQInkTabs.new()
	t.setup(items, selected, tone)
	return t


static func xp_bar(level: int = 1, xp: int = 0, xp_needed: int = 80) -> KQXPBar:
	var b := KQXPBar.new()
	b.setup(level, xp, xp_needed)
	return b


static func skill_row(skill_id: String, cn: String, en: String, color: Color,
		value: int = 2, max_value: int = 6, can_add: bool = false) -> KQSkillRow:
	var r := KQSkillRow.new()
	r.setup(skill_id, cn, en, color, value, max_value, can_add)
	return r


static func portrait_frame(name_text: String = "Unnamed Scholar", status: String = "Not met yet",
		status_color: Color = C_MIST, subtitle: String = "Five Gates Scholar") -> KQPortraitFrame:
	var f := KQPortraitFrame.new()
	f.setup(name_text, status, status_color, subtitle)
	return f


static func voice_column(voices: Dictionary = {}) -> KQVoiceColumn:
	var c := KQVoiceColumn.new()
	c.setup(voices)
	return c


static func die_roll(a: int = 1, b: int = 1, state: String = "auto") -> KQDieRoll:
	var d := KQDieRoll.new()
	d.setup(a, b, state)
	return d