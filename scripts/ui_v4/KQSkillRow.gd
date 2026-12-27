extends PanelContainer
class_name KQSkillRow
## v4 RPG skill row: accent bar + CN/EN name + diamond pips + value + optional "+" spend button.

signal plus_pressed(skill_id: String)

const C_INK := Color("#1a1714")
const C_BONE := Color("#f2ead8")


class Pips extends Control:
	const P_INK := Color("#1a1714")
	const P_BONE := Color("#f2ead8")
	var value: int = 2
	var max_value: int = 6
	var accent: Color = Color("#6f8f9a")

	func _init() -> void:
		custom_minimum_size = Vector2(96, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		resized.connect(queue_redraw)

	func set_state(v: int, m: int, c: Color) -> void:
		value = v
		max_value = maxi(1, m)
		accent = c
		queue_redraw()

	func _draw() -> void:
		var n: int = maxi(1, max_value)
		var step: float = clampf(size.x / float(n), 8.0, 15.0)
		var r: float = 4.4
		var cy: float = size.y * 0.5
		for i in range(n):
			var cx: float = i * step + step * 0.5
			var pts := PackedVector2Array([
				Vector2(cx, cy - r * 1.28), Vector2(cx + r, cy), Vector2(cx, cy + r * 1.28), Vector2(cx - r, cy)
			])
			if i < value:
				draw_colored_polygon(pts, accent)
				var outline := pts.duplicate()
				outline.append(pts[0])
				draw_polyline(outline, P_INK, 1.4, true)
			else:
				draw_colored_polygon(pts, Color(P_BONE.r, P_BONE.g, P_BONE.b, 0.08))
				var outline2 := pts.duplicate()
				outline2.append(pts[0])
				draw_polyline(outline2, Color(P_BONE.r, P_BONE.g, P_BONE.b, 0.42), 1.2, true)


var skill_id: String = "evidence"
var title_cn: String = "Evidence"
var title_en: String = "EVIDENCE"
var accent: Color = Color("#6f8f9a")
var value: int = 2
var max_value: int = 6
var can_add: bool = false

var _bar: ColorRect
var _cn_lbl: Label
var _en_lbl: Label
var _val_lbl: Label
var _plus_btn: KQInkButton
var _pips: Pips
var _sb: StyleBoxFlat


func _init() -> void:
	_sb = StyleBoxFlat.new()
	_sb.bg_color = Color(0.07, 0.105, 0.095, 0.55)
	_sb.set_corner_radius_all(5)
	_sb.set_border_width_all(1)
	_sb.border_color = Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.10)
	_sb.content_margin_left = 10.0
	_sb.content_margin_right = 8.0
	_sb.content_margin_top = 6.0
	_sb.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", _sb)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	_bar = ColorRect.new()
	_bar.custom_minimum_size = Vector2(3, 26)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.color = accent
	row.add_child(_bar)

	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -1)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_box)

	_cn_lbl = KQUi.label(title_cn, 15, C_BONE, false, true)
	name_box.add_child(_cn_lbl)
	_en_lbl = KQUi.label(title_en, 9, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.46), false, false)
	name_box.add_child(_en_lbl)

	_pips = Pips.new()
	row.add_child(_pips)

	_val_lbl = KQUi.label("2/6", 14, C_BONE, false, true)
	_val_lbl.custom_minimum_size = Vector2(32, 0)
	_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_val_lbl)

	_plus_btn = KQInkButton.new()
	_plus_btn.setup("+", "primary", true)
	_plus_btn.custom_minimum_size = Vector2(30, 30)
	_plus_btn.tooltip_text = "Spend 1 skill point"
	_plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plus_btn.pressed.connect(func() -> void: plus_pressed.emit(skill_id))
	_plus_btn.visible = false
	row.add_child(_plus_btn)

	_refresh()


## Chainable setup: row.setup("evidence", "Evidence", "EVIDENCE", Color("#6f8f9a"), 2, 6, true)
func setup(p_id: String, p_cn: String, p_en: String, p_color: Color, p_value: int = 2,
		p_max: int = 6, p_can_add: bool = false) -> KQSkillRow:
	skill_id = p_id
	title_cn = p_cn
	title_en = p_en
	accent = p_color
	value = p_value
	max_value = p_max
	can_add = p_can_add
	_refresh()
	return self


func set_value(v: int, m: int = -1, p_can_add: bool = false) -> void:
	value = v
	if m > 0:
		max_value = m
	can_add = p_can_add
	_refresh()


func _refresh() -> void:
	if _cn_lbl == null:
		return
	_cn_lbl.text = title_cn
	_en_lbl.text = title_en
	_bar.color = accent
	_pips.set_state(value, max_value, accent)
	_val_lbl.text = "%d/%d" % [value, max_value]
	_plus_btn.visible = can_add
	_plus_btn.disabled = not can_add


func get_value() -> int:
	return value


func get_max_value() -> int:
	return max_value


func is_plus_visible() -> bool:
	return _plus_btn != null and _plus_btn.visible


func press_plus() -> void:
	if _plus_btn != null and _plus_btn.visible and not _plus_btn.disabled:
		_plus_btn.pressed.emit()