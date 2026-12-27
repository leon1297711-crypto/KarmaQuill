extends PanelContainer
class_name KQVoiceColumn
## v4 inner-voice column: the six voices (Evidence/Logic/Rhetoric/Empathy/Oratory/Composure).
## Idle rows sit at 0.55 alpha; a triggered voice lights up in its accent colour with one line of text.

signal voice_pressed(voice_id: String)

const ART_DIR := "res://assets/ui_v4/"
const C_BONE := Color("#f2ead8")
const C_NIGHT := Color("#1d2a26")
const C_INK := Color("#1a1714")
const IDLE_ALPHA := 0.55

const ORDER: Array[String] = ["evidence", "logic", "rhetoric", "empathy", "oratory", "composure"]
const DEFAULT_NAMES := {
	"evidence": "Evidence", "logic": "Logic", "rhetoric": "Rhetoric",
	"empathy": "Empathy", "oratory": "Oratory", "composure": "Composure",
}
const DEFAULT_COLORS := {
	"evidence": Color("#6f8f9a"),
	"logic": Color("#b78445"),
	"rhetoric": Color("#9e3b2f"),
	"empathy": Color("#42d9a5"),
	"oratory": Color("#ff8a3d"),
	"composure": Color("#e6d8b8"),
}
const SILENT_LINE := "……"

var _rows: Dictionary = {}
var _ids: Array[String] = []
var _list: VBoxContainer
var _header_title: Label


func _init() -> void:
	custom_minimum_size = Vector2(264, 0)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_style()

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	root.add_child(head)
	_header_title = KQUi.label("Inner voices", 14, C_BONE, false, true)
	head.add_child(_header_title)
	head.add_child(KQUi.spacer(true))
	var en := KQUi.label("INNER VOICES", 9, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.44), false, false)
	head.add_child(en)

	var rule := _make_rule()
	root.add_child(rule)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 5)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_list)

	_build_rows({})


func _make_rule() -> TextureRect:
	var tr := TextureRect.new()
	var p: String = ART_DIR + "divider_ochre.png"
	if ResourceLoader.exists(p):
		tr.texture = load(p)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.custom_minimum_size = Vector2(40, 9)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _build_style() -> void:
	var path: String = ART_DIR + "paper_dark.png"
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
		fb.bg_color = Color(0.114, 0.165, 0.149, 0.92)
		fb.set_corner_radius_all(5)
		fb.set_border_width_all(1)
		fb.border_color = Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.14)
		fb.content_margin_left = 12.0
		fb.content_margin_right = 12.0
		fb.content_margin_top = 12.0
		fb.content_margin_bottom = 12.0
		add_theme_stylebox_override("panel", fb)


## Optional voices dict: id -> {"name": "Evidence", "color": Color or "#6f8f9a", "line": "..."}
func setup(voices: Dictionary = {}) -> KQVoiceColumn:
	_build_rows(voices)
	return self


func _build_rows(voices: Dictionary) -> void:
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	_rows.clear()
	_ids.clear()
	var ids: Array = []
	for vid in ORDER:
		ids.append(vid)
	for vid in voices.keys():
		if not ids.has(vid):
			ids.append(vid)
	for vid in ids:
		var meta: Dictionary = {}
		if voices.has(vid) and voices[vid] is Dictionary:
			meta = voices[vid]
		var vname: String = str(meta.get("name", DEFAULT_NAMES.get(vid, vid)))
		var vcolor: Color = _parse_color(meta.get("color", DEFAULT_COLORS.get(vid, Color("#6f8f9a"))))
		var row := _make_row(vid, vname, vcolor)
		_rows[vid] = row
		_ids.append(vid)
		_list.add_child(row["panel"])
	reset()
	for vid in ids:
		if voices.has(vid) and voices[vid] is Dictionary:
			var meta: Dictionary = voices[vid]
			if meta.has("line") and str(meta["line"]) != "":
				set_line(vid, str(meta["line"]), true)


func _parse_color(v: Variant) -> Color:
	if v is Color:
		return v
	if v is String:
		return Color(str(v))
	return Color("#6f8f9a")


func _make_row(vid: String, vname: String, vcolor: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.tooltip_text = "Inner voices · " + vname
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(5)
	sb.set_border_width_all(1)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.gui_input.connect(_on_row_gui_input.bind(vid))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hb)

	var marker := KQUi.label("◆", 10, vcolor)
	hb.add_child(marker)
	var name_lbl := KQUi.label(vname, 13, C_BONE, false, true)
	hb.add_child(name_lbl)
	hb.add_child(KQUi.spacer(true))
	var dot := KQUi.label("●", 8, vcolor)
	dot.modulate.a = 0.0
	hb.add_child(dot)

	var line_lbl := KQUi.label(SILENT_LINE, 11, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.42), true, false)
	line_lbl.add_theme_constant_override("line_spacing", 1)
	vb.add_child(line_lbl)

	return {
		"panel": panel, "sb": sb, "marker": marker, "name_lbl": name_lbl,
		"dot": dot, "line_lbl": line_lbl, "color": vcolor, "title": vname,
		"active": false, "text": "",
	}


## Trigger a voice: highlight it and show its line.
func speak(voice_id: String, line: String) -> void:
	set_line(voice_id, line, true)


func set_line(voice_id: String, line: String, active: bool = true) -> void:
	if not _rows.has(voice_id):
		return
	var row: Dictionary = _rows[voice_id]
	row["active"] = active
	row["text"] = line
	_style_row(voice_id)


## Highlight exactly the listed voices (others go idle); their stored lines are kept.
func activate(ids: Array) -> void:
	for vid in _rows.keys():
		_rows[vid]["active"] = ids.has(vid)
		_style_row(vid)


func silence(voice_id: String) -> void:
	if not _rows.has(voice_id):
		return
	_rows[voice_id]["active"] = false
	_rows[voice_id]["text"] = ""
	_style_row(voice_id)


func reset() -> void:
	for vid in _rows.keys():
		_rows[vid]["active"] = false
		_rows[vid]["text"] = ""
		_style_row(vid)


func _style_row(vid: String) -> void:
	var row: Dictionary = _rows[vid]
	var active: bool = bool(row["active"])
	var color: Color = row["color"]
	var sb: StyleBoxFlat = row["sb"]
	if active:
		sb.bg_color = Color(
			C_NIGHT.r * 0.62 + color.r * 0.22,
			C_NIGHT.g * 0.62 + color.g * 0.22,
			C_NIGHT.b * 0.62 + color.b * 0.22, 0.94)
		sb.border_color = Color(color.r, color.g, color.b, 0.84)
		sb.border_width_left = 3
	else:
		sb.bg_color = Color(0.07, 0.105, 0.095, 0.55)
		sb.border_color = Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.10)
		sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1

	var bright: Color = Color(
		minf(1.0, color.r * 0.62 + C_BONE.r * 0.38),
		minf(1.0, color.g * 0.62 + C_BONE.g * 0.38),
		minf(1.0, color.b * 0.62 + C_BONE.b * 0.38))
	var name_lbl: Label = row["name_lbl"]
	name_lbl.add_theme_color_override("font_color", bright if active else Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.74))
	var marker: Label = row["marker"]
	marker.add_theme_color_override("font_color", color)
	marker.modulate.a = 1.0 if active else 0.55
	var dot: Label = row["dot"]
	dot.add_theme_color_override("font_color", color)
	dot.modulate.a = 1.0 if active else 0.0
	var line_lbl: Label = row["line_lbl"]
	var txt: String = str(row["text"]) if active and str(row["text"]) != "" else SILENT_LINE
	line_lbl.text = txt
	line_lbl.add_theme_color_override("font_color", Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.92) if active else Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.40))
	var panel: PanelContainer = row["panel"]
	panel.modulate.a = 1.0 if active else IDLE_ALPHA


func _on_row_gui_input(ev: InputEvent, vid: String) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			voice_pressed.emit(vid)


func get_voice_count() -> int:
	return _ids.size()


func get_voice_ids() -> Array[String]:
	return _ids.duplicate()


func get_active_ids() -> Array:
	var out: Array = []
	for vid in _ids:
		if bool(_rows[vid]["active"]):
			out.append(vid)
	return out


func get_line(vid: String) -> String:
	if not _rows.has(vid):
		return ""
	return str(_rows[vid]["text"])


func get_displayed_line(vid: String) -> String:
	if not _rows.has(vid):
		return ""
	return str((_rows[vid]["line_lbl"] as Label).text)


func is_active(vid: String) -> bool:
	return _rows.has(vid) and bool(_rows[vid]["active"])


func get_row_panel(vid: String) -> PanelContainer:
	if not _rows.has(vid):
		return null
	return _rows[vid]["panel"]