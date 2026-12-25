extends HBoxContainer
class_name KQInkTabs
## v4 ink tabs: text tabs with a hand-painted ochre underline under the active tab.
## Tone "dark" is for ink-green panels, "paper" is for old-paper sheets.

signal tab_changed(index: int)

const ART_DIR := "res://assets/ui_v4/"
const C_INK := Color("#1a1714")
const C_BONE := Color("#f2ead8")
const C_OCHRE_LIGHT := Color("#d6a565")
const C_OCHRE_DARK := Color("#8a5f2c")

var items: Array = []
var current: int = 0
var tone: String = "dark"
var _btns: Array[Button] = []
var _unders: Array[TextureRect] = []
var _under_tex: Texture2D = null


func _init() -> void:
	add_theme_constant_override("separation", 4)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	alignment = BoxContainer.ALIGNMENT_BEGIN
	if ResourceLoader.exists(ART_DIR + "tab_underline.png"):
		_under_tex = load(ART_DIR + "tab_underline.png")


func setup(p_items: Array, selected: int = 0, p_tone: String = "dark") -> KQInkTabs:
	items = p_items.duplicate()
	tone = p_tone
	current = clampi(selected, 0, maxi(0, items.size() - 1))
	_rebuild()
	return self


func set_items(p_items: Array, selected: int = 0) -> void:
	items = p_items.duplicate()
	current = clampi(selected, 0, maxi(0, items.size() - 1))
	_rebuild()


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_btns.clear()
	_unders.clear()
	for i in range(items.size()):
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 0)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		add_child(holder)

		var b := Button.new()
		b.text = str(items[i])
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_constant_override("outline_size", 0)
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 14.0
		empty.content_margin_right = 14.0
		empty.content_margin_top = 9.0
		empty.content_margin_bottom = 5.0
		b.add_theme_stylebox_override("normal", empty)
		b.add_theme_stylebox_override("hover", empty)
		b.add_theme_stylebox_override("pressed", empty)
		b.add_theme_stylebox_override("focus", empty)
		b.custom_minimum_size.y = 36.0
		b.pressed.connect(_on_tab_pressed.bind(i))
		b.mouse_entered.connect(_on_tab_hover.bind(i, true))
		b.mouse_exited.connect(_on_tab_hover.bind(i, false))
		holder.add_child(b)
		_btns.append(b)

		var u := TextureRect.new()
		u.texture = _under_tex
		u.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		u.stretch_mode = TextureRect.STRETCH_SCALE
		u.custom_minimum_size = Vector2(24.0, 8.0)
		u.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		u.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(u)
		_unders.append(u)
	_refresh()


func _refresh() -> void:
	var c_active: Color = C_BONE if tone == "dark" else C_INK
	var c_idle: Color = Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.58) if tone == "dark" else Color(C_INK.r, C_INK.g, C_INK.b, 0.58)
	var c_hover: Color = C_OCHRE_LIGHT if tone == "dark" else C_OCHRE_DARK
	for i in range(_btns.size()):
		var b: Button = _btns[i]
		var active: bool = i == current
		b.add_theme_font_override("font", KQUi.font_bold() if active else KQUi.font_ui())
		b.add_theme_color_override("font_color", c_active if active else c_idle)
		b.add_theme_color_override("font_hover_color", c_hover)
		b.add_theme_color_override("font_pressed_color", c_hover)
		b.add_theme_color_override("font_focus_color", c_active if active else c_idle)
		var u: TextureRect = _unders[i]
		u.modulate = Color(1, 1, 1, 1.0 if active else 0.0)


func _on_tab_hover(idx: int, entered: bool) -> void:
	if idx < 0 or idx >= _unders.size() or idx == current:
		return
	_unders[idx].modulate = Color(1, 1, 1, 0.40 if entered else 0.0)


func _on_tab_pressed(idx: int) -> void:
	if idx == current:
		return
	select(idx, true)


## Programmatic selection; pass emit=true to fire tab_changed.
func select(index: int, emit: bool = false) -> void:
	if index < 0 or index >= items.size():
		return
	current = index
	_refresh()
	if emit:
		tab_changed.emit(index)


func get_current() -> int:
	return current


func get_tab_buttons() -> Array[Button]:
	return _btns


func get_underline(idx: int) -> TextureRect:
	if idx < 0 or idx >= _unders.size():
		return null
	return _unders[idx]