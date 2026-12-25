extends RefCounted
class_name KQUi
## Shared UI kit (v3 "Ink & Ember" edition): colours, system fonts, panels, buttons,
## parchment writing sheet, ornaments and hover helpers.

const C_BG := Color("#070b13")
const C_BG2 := Color("#0b111d")
const C_PANEL := Color(0.055, 0.072, 0.108, 0.80)
const C_PANEL_SOLID := Color("#101827")
const C_PANEL_SOFT := Color(0.06, 0.078, 0.115, 0.58)
const C_PANEL_GLASS := Color(0.05, 0.064, 0.10, 0.52)
const C_BORDER := Color(1, 1, 1, 0.09)
const C_BORDER_STRONG := Color(1, 1, 1, 0.16)
const C_TEXT := Color("#f4efe5")
const C_MUTED := Color("#9aa5b8")
const C_DIM := Color("#6c778a")
const C_ORANGE := Color("#ff6a2a")
const C_ORANGE_LIGHT := Color("#ffb15c")
const C_GOLD := Color("#ffc857")
const C_GOLD_DEEP := Color("#d9983f")
const C_BLUE := Color("#67a6ff")
const C_GREEN := Color("#4bd39a")
const C_RED := Color("#ff6b6b")
const C_PURPLE := Color("#b08cff")
const C_PAPER := Color("#f0e4cc")
const C_INK := Color("#2b2118")
const C_INK_SOFT := Color("#6f5a44")

static var _f_ui: SystemFont = null
static var _f_bold: SystemFont = null
static var _f_serif: SystemFont = null
static var _f_serif_bold: SystemFont = null
static var _f_italic: SystemFont = null

static func font_ui() -> SystemFont:
	if _f_ui == null:
		_f_ui = SystemFont.new()
		_f_ui.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Segoe UI", "Arial"])
		_f_ui.allow_system_fallback = true
		_f_ui.font_weight = 450
	return _f_ui

static func font_bold() -> SystemFont:
	if _f_bold == null:
		_f_bold = SystemFont.new()
		_f_bold.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Segoe UI", "Arial"])
		_f_bold.allow_system_fallback = true
		_f_bold.font_weight = 700
	return _f_bold

static func font_serif() -> SystemFont:
	if _f_serif == null:
		_f_serif = SystemFont.new()
		_f_serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "Noto Serif", "SimSun", "Songti SC"])
		_f_serif.allow_system_fallback = true
		_f_serif.font_weight = 500
	return _f_serif

static func font_serif_bold() -> SystemFont:
	if _f_serif_bold == null:
		_f_serif_bold = SystemFont.new()
		_f_serif_bold.font_names = PackedStringArray(["Georgia", "Times New Roman", "Noto Serif", "SimSun", "Songti SC"])
		_f_serif_bold.allow_system_fallback = true
		_f_serif_bold.font_weight = 700
	return _f_serif_bold

static func font_italic() -> SystemFont:
	if _f_italic == null:
		_f_italic = SystemFont.new()
		_f_italic.font_names = PackedStringArray(["Georgia", "Times New Roman", "Noto Serif", "SimSun", "Songti SC"])
		_f_italic.allow_system_fallback = true
		_f_italic.font_weight = 500
		_f_italic.font_italic = true
	return _f_italic

static func style_flat(bg: Color, radius: int = 14, pad_h: float = 16.0, pad_v: float = 14.0, border_color: Color = Color(1, 1, 1, 0.0), border_w: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if border_w > 0:
		sb.border_width_left = border_w
		sb.border_width_right = border_w
		sb.border_width_top = border_w
		sb.border_width_bottom = border_w
		sb.border_color = border_color
	return sb

## Add a soft drop shadow to a StyleBoxFlat (returns the same box for chaining).
static func shadow(sb: StyleBoxFlat, color: Color = Color(0, 0, 0, 0.32), size: int = 10, offset: Vector2 = Vector2(0, 4)) -> StyleBoxFlat:
	sb.shadow_color = color
	sb.shadow_size = size
	sb.shadow_offset = offset
	return sb

static func panel(bg: Color = C_PANEL, radius: int = 16, pad_h: float = 18.0, pad_v: float = 16.0, border_color: Color = C_BORDER, border_w: int = 1) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := style_flat(bg, radius, pad_h, pad_v, border_color, border_w)
	if bg.a > 0.3:
		shadow(sb, Color(0, 0, 0, 0.22), 8, Vector2(0, 3))
	p.add_theme_stylebox_override("panel", sb)
	return p

static func accent_panel(bg: Color, accent: Color, radius: int = 14, pad_h: float = 16.0, pad_v: float = 14.0) -> PanelContainer:
	var sb := style_flat(bg, radius, pad_h, pad_v, Color(accent.r, accent.g, accent.b, 0.45), 1)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb)
	return p

## Thin gradient rule (gold -> transparent) used as a section divider.
static func ornament_rule(width_fill: bool = true, height: float = 2.0) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 0.78, 0.42, 0.0), Color(1, 0.82, 0.5, 0.75), Color(1, 0.78, 0.42, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.custom_minimum_size = Vector2(60 if not width_fill else 10, height)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL if width_fill else Control.SIZE_SHRINK_BEGIN
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

## Gradient fill rect with custom stops; handy for accent bars.
static func gradient_rect(colors: Array, horizontal: bool = true, radius: int = 0) -> TextureRect:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in range(colors.size()):
		offs.append(float(i) / float(maxi(1, colors.size() - 1)))
		cols.append(colors[i])
	g.offsets = offs
	g.colors = cols
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 8
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0) if horizontal else Vector2(0, 1)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

## Subtle hover feedback for cards: brightens slightly and glows the border.
static func hover_lift(ctrl: Control, normal_border: Color, hover_border: Color, sb: StyleBoxFlat = null, lift: float = 1.045) -> void:
	if ctrl == null:
		return
	ctrl.mouse_entered.connect(func():
		var tw: Tween = ctrl.create_tween()
		tw.set_parallel(true)
		tw.tween_property(ctrl, "modulate", Color(lift, lift, lift, 1.0), 0.13).set_trans(Tween.TRANS_SINE)
		if sb != null:
			tw.tween_property(sb, "border_color", hover_border, 0.13)
	)
	ctrl.mouse_exited.connect(func():
		var tw: Tween = ctrl.create_tween()
		tw.set_parallel(true)
		tw.tween_property(ctrl, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16).set_trans(Tween.TRANS_SINE)
		if sb != null:
			tw.tween_property(sb, "border_color", normal_border, 0.16)
	)

static func label(text: String, size: int = 15, color: Color = C_TEXT, wrap: bool = false, bold: bool = false, serif: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", (font_serif_bold() if serif and bold else (font_serif() if serif else (font_bold() if bold else font_ui()))))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size.x = 10
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func rich(bb: String, size: int = 15, color: Color = C_TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.selection_enabled = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", font_ui())
	r.add_theme_font_override("bold_font", font_bold())
	r.add_theme_font_override("italics_font", font_ui())
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_size_override("italics_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.text = bb
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return r

static func button(text: String, primary: bool = false, small: bool = false, ghost: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font_bold() if primary else font_ui())
	b.add_theme_font_size_override("font_size", 13 if small else 15)
	b.add_theme_constant_override("outline_size", 0)
	var pad_h: float = 13.0 if small else 18.0
	var pad_v: float = 8.0 if small else 12.0
	var radius: int = 9 if small else 11
	if primary:
		var n := shadow(style_flat(Color("#ff6f30"), radius, pad_h, pad_v, Color(1, 0.82, 0.6, 0.38), 1), Color(1, 0.36, 0.1, 0.30), 10, Vector2(0, 4))
		var h := shadow(style_flat(Color("#ff8a49"), radius, pad_h, pad_v, Color(1, 0.9, 0.72, 0.62), 1), Color(1, 0.42, 0.14, 0.42), 13, Vector2(0, 5))
		var p := style_flat(Color("#de5620"), radius, pad_h, pad_v, Color(1, 0.76, 0.52, 0.35), 1)
		var d := style_flat(Color(0.36, 0.28, 0.24, 0.55), radius, pad_h, pad_v, Color(1, 1, 1, 0.06), 1)
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", p)
		b.add_theme_stylebox_override("disabled", d)
		b.add_theme_stylebox_override("focus", h)
		b.add_theme_color_override("font_color", Color("#fffaf3"))
		b.add_theme_color_override("font_hover_color", Color("#ffffff"))
		b.add_theme_color_override("font_pressed_color", Color("#fff0e2"))
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	else:
		var bg: Color = Color(1, 1, 1, 0.045) if ghost else Color(0.10, 0.135, 0.20, 0.82)
		var bg_h: Color = Color(1, 0.5, 0.22, 0.13) if ghost else Color(0.15, 0.19, 0.27, 0.92)
		var bg_p: Color = Color(1, 0.5, 0.22, 0.19) if ghost else Color(0.19, 0.23, 0.32, 0.95)
		var bc: Color = Color(1, 1, 1, 0.11) if ghost else Color(1, 1, 1, 0.13)
		var bc_h: Color = Color(1, 0.68, 0.38, 0.55) if ghost else Color(1, 0.68, 0.38, 0.55)
		var n := style_flat(bg, radius, pad_h, pad_v, bc, 1)
		var h := style_flat(bg_h, radius, pad_h, pad_v, bc_h, 1)
		var p := style_flat(bg_p, radius, pad_h, pad_v, Color(1, 0.68, 0.38, 0.7), 1)
		var d := style_flat(Color(1, 1, 1, 0.02), radius, pad_h, pad_v, Color(1, 1, 1, 0.06), 1)
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", p)
		b.add_theme_stylebox_override("disabled", d)
		b.add_theme_stylebox_override("focus", h)
		b.add_theme_color_override("font_color", C_TEXT if not ghost else Color("#e2d6c6"))
		b.add_theme_color_override("font_hover_color", Color("#ffffff"))
		b.add_theme_color_override("font_pressed_color", Color("#ffe3c4"))
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	return b

static func link_button(text: String, size: int = 14, color: Color = C_MUTED) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font_ui())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", C_ORANGE_LIGHT)
	b.add_theme_color_override("font_pressed_color", C_ORANGE)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

static func pill(text: String, fg: Color = C_ORANGE_LIGHT, bg: Color = Color(1, 0.42, 0.16, 0.13), font_size: int = 11) -> PanelContainer:
	var p := panel(bg, 12, 10.0, 4.0, Color(fg.r, fg.g, fg.b, 0.32), 1)
	var l := label(text, font_size, fg, false, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

static func badge_dot(text: String, color: Color, diameter: float = 30.0, font_size: int = 13) -> PanelContainer:
	var cb := Color(clampf(color.r * 1.0 + 0.02, 0, 1), clampf(color.g * 1.0 + 0.02, 0, 1), clampf(color.b * 1.0 + 0.02, 0, 1), 1.0)
	var sb := style_flat(cb, int(diameter * 0.5), 0.0, 0.0, Color(1, 1, 1, 0.42), 1)
	sb.shadow_color = Color(color.r, color.g, color.b, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(diameter, diameter)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# choose dark ink for bright fills, white for dark fills
	var lum: float = 0.2126 * cb.r + 0.7152 * cb.g + 0.0722 * cb.b
	var ink: Color = Color("#1a120b") if lum > 0.45 else Color("#fff8ee")
	var l := label(text, font_size, ink, false, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h

static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

static func hflow(sep_h: int = 10, sep_v: int = 10) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", sep_h)
	h.add_theme_constant_override("v_separation", sep_v)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h

static func spacer(expand_h: bool = true, expand_v: bool = false) -> Control:
	var s := Control.new()
	if expand_h:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_v:
		s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

static func progress(value: float, max_value: float, color: Color = C_ORANGE, height: float = 7.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.min_value = 0.0
	p.max_value = maxf(1.0, max_value)
	p.value = clampf(value, 0.0, maxf(1.0, max_value))
	p.custom_minimum_size = Vector2(40, height)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := style_flat(Color(1, 1, 1, 0.085), int(height * 0.5), 0.0, 0.0)
	var fill := style_flat(color, int(height * 0.5), 0.0, 0.0)
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fill)
	return p

static func line_sep(color: Color = C_BORDER, thickness: float = 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, thickness)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func texture(path: String, size: Vector2 = Vector2(40, 40)) -> TextureRect:
	var t := TextureRect.new()
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = size
	t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func _paper_style() -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	if ResourceLoader.exists("res://assets/ui/paper_editor.png"):
		sb.texture = load("res://assets/ui/paper_editor.png")
	sb.texture_margin_left = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_bottom = 0.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	return sb

static func _paper_focus_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color("#c9893f")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 22.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 18.0
	return sb

## Parchment manuscript sheet — used by the Writing Studio editor.
static func text_edit(text: String = "", min_size: Vector2 = Vector2(0, 120)) -> TextEdit:
	var e := TextEdit.new()
	e.text = text
	e.custom_minimum_size = min_size
	e.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	e.add_theme_font_override("font", font_serif())
	e.add_theme_font_size_override("font_size", 18)
	e.add_theme_color_override("font_color", C_INK)
	e.add_theme_color_override("font_readonly_color", C_INK_SOFT)
	e.add_theme_color_override("font_placeholder_color", Color("#968268"))
	e.add_theme_color_override("caret_color", Color("#c2410c"))
	e.add_theme_color_override("selection_color", Color(1.0, 0.60, 0.28, 0.40))
	e.add_theme_color_override("current_line_color", Color(0.36, 0.24, 0.12, 0.055))
	e.add_theme_constant_override("line_spacing", 5)
	e.add_theme_stylebox_override("normal", _paper_style())
	e.add_theme_stylebox_override("focus", _paper_focus_style())
	e.add_theme_stylebox_override("read_only", _paper_style())
	return e

static func line_edit(placeholder: String, min_width: float = 240.0) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(min_width, 38)
	e.add_theme_font_override("font", font_ui())
	e.add_theme_font_size_override("font_size", 14)
	e.add_theme_color_override("font_color", C_TEXT)
	e.add_theme_color_override("font_placeholder_color", C_DIM)
	e.add_theme_color_override("caret_color", C_ORANGE_LIGHT)
	e.add_theme_stylebox_override("normal", style_flat(Color(0.08, 0.11, 0.17, 0.85), 10, 12.0, 8.0, C_BORDER_STRONG, 1))
	e.add_theme_stylebox_override("focus", style_flat(Color(0.10, 0.13, 0.20, 0.95), 10, 12.0, 8.0, Color(1, 0.62, 0.32, 0.65), 1))
	return e

static func option_button(items: Array, selected: int = 0) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.add_theme_font_override("font", font_ui())
	o.add_theme_font_size_override("font_size", 14)
	o.add_theme_color_override("font_color", C_TEXT)
	o.add_theme_color_override("font_hover_color", Color("#ffffff"))
	o.add_theme_color_override("font_pressed_color", C_TEXT)
	o.add_theme_stylebox_override("normal", style_flat(Color(0.09, 0.12, 0.185, 0.88), 9, 12.0, 8.0, C_BORDER_STRONG, 1))
	o.add_theme_stylebox_override("hover", style_flat(Color(0.13, 0.17, 0.25, 0.95), 9, 12.0, 8.0, Color(1, 0.62, 0.32, 0.55), 1))
	o.add_theme_stylebox_override("pressed", style_flat(Color(0.15, 0.19, 0.27, 0.97), 9, 12.0, 8.0, Color(1, 0.62, 0.32, 0.7), 1))
	o.add_theme_stylebox_override("focus", style_flat(Color(1, 1, 1, 0.10), 9, 12.0, 8.0, Color(1, 0.55, 0.28, 0.45), 1))
	for it in items:
		o.add_item(str(it))
	if selected >= 0 and selected < items.size():
		o.select(selected)
	return o

static func clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

static func chip(text: String, bg: Color, fg: Color, radius: int = 10) -> PanelContainer:
	return pill(text, fg, bg, 11)

static func hsep(amount: int = 8) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(amount, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func vsep(amount: int = 8) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, amount)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c