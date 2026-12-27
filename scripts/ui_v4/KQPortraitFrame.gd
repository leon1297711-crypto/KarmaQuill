extends PanelContainer
class_name KQPortraitFrame
## v4 dialogue portrait frame: old-paper card + recessed portrait slot (texture OR live Control,
## e.g. the R08 SubViewport portrait) + name plate + status pill.

const ART_DIR := "res://assets/ui_v4/"
const C_INK := Color("#1a1714")
const C_PAPER := Color("#e6d8b8")
const C_MIST := Color("#6f8f9a")

var _slot: Control
var _bg: TextureRect
var _placeholder: Label
var _content: Control
var _overlay: TextureRect
var _portrait_tex: TextureRect = null
var _name_lbl: Label
var _sub_lbl: Label
var _status_wrap: PanelContainer
var _status_lbl: Label
var _status_sb: StyleBoxFlat

var _name_text: String = "Unnamed Scholar"
var _subtitle: String = "Five Gates Scholar"
var _status_text: String = "Not met yet"
var _status_color: Color = Color("#6f8f9a")


func _load_art(file_name: String) -> Texture2D:
	var p: String = ART_DIR + file_name
	if ResourceLoader.exists(p):
		return load(p)
	return null


func _init() -> void:
	custom_minimum_size = Vector2(296, 344)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_build_style()

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	_slot = Control.new()
	_slot.custom_minimum_size = Vector2(272, 240)
	_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slot.clip_contents = true
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_slot)

	_bg = TextureRect.new()
	_bg.texture = _load_art("portrait_bg.png")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(_bg)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_placeholder = Label.new()
	_placeholder.text = "Meow"
	_placeholder.add_theme_font_override("font", KQUi.font_serif_bold())
	_placeholder.add_theme_font_size_override("font_size", 88)
	_placeholder.add_theme_color_override("font_color", Color(C_INK.r, C_INK.g, C_INK.b, 0.20))
	_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(_placeholder)
	_placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.clip_contents = true
	_slot.add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_overlay = TextureRect.new()
	_overlay.texture = _load_art("portrait_frame.png")
	_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_overlay.stretch_mode = TextureRect.STRETCH_SCALE
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_name_lbl = KQUi.label(_name_text, 18, C_INK, false, true, true)
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	root.add_child(_name_lbl)

	_sub_lbl = KQUi.label(_subtitle, 11, Color(C_INK.r, C_INK.g, C_INK.b, 0.62), false, false)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_sub_lbl)

	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(status_row)
	_status_wrap = PanelContainer.new()
	_status_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_sb = StyleBoxFlat.new()
	_status_sb.set_corner_radius_all(10)
	_status_wrap.add_theme_stylebox_override("panel", _status_sb)
	status_row.add_child(_status_wrap)
	_status_lbl = KQUi.label(_status_text, 11, _status_color, false, true)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_wrap.add_child(_status_lbl)
	_apply_status_style()


func _build_style() -> void:
	var path: String = ART_DIR + "paper_panel.png"
	if ResourceLoader.exists(path):
		var sb := StyleBoxTexture.new()
		sb.texture = load(path)
		sb.texture_margin_left = 36.0
		sb.texture_margin_right = 36.0
		sb.texture_margin_top = 36.0
		sb.texture_margin_bottom = 36.0
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.content_margin_left = 12.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 12.0
		sb.content_margin_bottom = 12.0
		add_theme_stylebox_override("panel", sb)
	else:
		var fb := StyleBoxFlat.new()
		fb.bg_color = C_PAPER
		fb.set_corner_radius_all(5)
		fb.set_border_width_all(2)
		fb.border_color = C_INK
		fb.content_margin_left = 12.0
		fb.content_margin_right = 12.0
		fb.content_margin_top = 12.0
		fb.content_margin_bottom = 12.0
		add_theme_stylebox_override("panel", fb)


## Chainable setup: frame.setup("Ada", "Talk", Color("#6f8f9a"), "History Gate · AskHistorians")
func setup(p_name: String, p_status: String = "Not met yet", p_status_color: Color = Color("#6f8f9a"),
		p_subtitle: String = "Five Gates Scholar") -> KQPortraitFrame:
	_name_text = p_name
	_status_text = p_status
	_status_color = p_status_color
	_subtitle = p_subtitle
	if _name_lbl != null:
		_name_lbl.text = _name_text
		_sub_lbl.text = _subtitle
		_status_lbl.text = _status_text
		_apply_status_style()
	return self


func set_name_text(t: String) -> void:
	_name_text = t
	if _name_lbl != null:
		_name_lbl.text = t


func set_subtitle(t: String) -> void:
	_subtitle = t
	if _sub_lbl != null:
		_sub_lbl.text = t


func set_status(t: String, c: Color = Color("#6f8f9a")) -> void:
	_status_text = t
	_status_color = c
	if _status_lbl != null:
		_status_lbl.text = t
		_apply_status_style()


func _apply_status_style() -> void:
	if _status_sb == null:
		return
	# ink-green pill with accent edge + lightened accent text: reads clearly on old paper
	var c: Color = _status_color
	var text_col := Color(
		minf(1.0, c.r * 0.68 + 0.94 * 0.32),
		minf(1.0, c.g * 0.68 + 0.92 * 0.32),
		minf(1.0, c.b * 0.68 + 0.85 * 0.32))
	_status_sb.bg_color = Color(0.114, 0.165, 0.149, 0.90)
	_status_sb.border_color = Color(c.r, c.g, c.b, 0.78)
	_status_sb.set_border_width_all(1)
	_status_sb.content_margin_left = 12.0
	_status_sb.content_margin_right = 12.0
	_status_sb.content_margin_top = 3.0
	_status_sb.content_margin_bottom = 3.0
	if _status_lbl != null:
		_status_lbl.add_theme_color_override("font_color", text_col)


## Show a static portrait texture inside the frame (replaces placeholder / live control).
func set_portrait_texture(tex: Texture2D) -> void:
	if tex == null:
		clear_portrait()
		return
	_clear_content()
	_portrait_tex = TextureRect.new()
	_portrait_tex.texture = tex
	_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_portrait_tex)
	_portrait_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_placeholder.visible = false


## Mount a live Control (e.g. SubViewportContainer rig) inside the frame; returns it.
func set_portrait_control(ctrl: Control) -> Control:
	_clear_content()
	_portrait_tex = null
	_placeholder.visible = false
	_content.add_child(ctrl)
	ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return ctrl


func clear_portrait() -> void:
	_clear_content()
	_portrait_tex = null
	_placeholder.visible = true


func _clear_content() -> void:
	for ch in _content.get_children():
		_content.remove_child(ch)
		ch.queue_free()


func has_portrait() -> bool:
	return _portrait_tex != null and _portrait_tex.texture != null or (_content.get_child_count() > 0)


func get_name_text() -> String:
	return _name_text


func get_status_text() -> String:
	return _status_text


func get_subtitle() -> String:
	return _subtitle


func get_portrait_slot() -> Control:
	return _slot


func get_portrait_overlay() -> TextureRect:
	return _overlay