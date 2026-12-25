extends Control
class_name KQXPBar
## v4 XP bar: old-paper level badge + ink-green groove + brushed ochre fill + ink tick marks.
## Used in the top bar / character panel (display only).

const ART_DIR := "res://assets/ui_v4/"
const C_PAPER := Color("#e6d8b8")
const C_INK := Color("#1a1714")
const C_BONE := Color("#f2ead8")

var level: int = 1
var xp: int = 0
var xp_needed: int = 80

var _txt_track: StyleBoxTexture = null
var _txt_fill: StyleBoxTexture = null
var _badge_sb: StyleBoxFlat = null
var _empty_sb: StyleBoxFlat = null


func _init() -> void:
	custom_minimum_size = Vector2(240, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(queue_redraw)
	_ensure_styles()


func setup(p_level: int = 1, p_xp: int = 0, p_needed: int = 80) -> KQXPBar:
	return set_progress(p_level, p_xp, p_needed)


func set_progress(p_level: int, p_xp: int, p_needed: int) -> KQXPBar:
	level = maxi(1, p_level)
	xp = maxi(0, p_xp)
	xp_needed = maxi(1, p_needed)
	queue_redraw()
	return self


func get_ratio() -> float:
	return clampf(float(xp) / float(maxi(1, xp_needed)), 0.0, 1.0)


func _ensure_styles() -> void:
	_badge_sb = StyleBoxFlat.new()
	_badge_sb.bg_color = C_PAPER
	_badge_sb.set_corner_radius_all(5)
	_badge_sb.set_border_width_all(2)
	_badge_sb.border_color = C_INK
	_badge_sb.shadow_color = Color(0.063, 0.094, 0.082, 0.55)
	_badge_sb.shadow_size = 3
	_badge_sb.shadow_offset = Vector2(0, 2)
	_empty_sb = StyleBoxFlat.new()
	_empty_sb.bg_color = Color("#101815")
	_empty_sb.set_corner_radius_all(5)
	_empty_sb.set_border_width_all(1)
	_empty_sb.border_color = Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.20)
	var tp: String = ART_DIR + "xp_track.png"
	if ResourceLoader.exists(tp):
		_txt_track = StyleBoxTexture.new()
		_txt_track.texture = load(tp)
		_txt_track.texture_margin_left = 8.0
		_txt_track.texture_margin_right = 8.0
		_txt_track.texture_margin_top = 8.0
		_txt_track.texture_margin_bottom = 8.0
		_txt_track.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		_txt_track.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	var fp: String = ART_DIR + "xp_fill.png"
	if ResourceLoader.exists(fp):
		_txt_fill = StyleBoxTexture.new()
		_txt_fill.texture = load(fp)
		_txt_fill.texture_margin_left = 8.0
		_txt_fill.texture_margin_right = 8.0
		_txt_fill.texture_margin_top = 8.0
		_txt_fill.texture_margin_bottom = 8.0
		_txt_fill.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		_txt_fill.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 120.0 or h < 16.0:
		return
	if _badge_sb == null:
		_ensure_styles()

	var f_bold: Font = KQUi.font_bold()
	var f_ui: Font = KQUi.font_ui()

	# --- level badge (old paper)
	var badge_w: float = 56.0
	var badge_h: float = 28.0
	var badge_rect := Rect2(0.0, (h - badge_h) * 0.5, badge_w, badge_h)
	draw_style_box(_badge_sb, badge_rect)
	var lvl_txt: String = "Lv.%d" % level
	var lvl_w: float = f_bold.get_string_size(lvl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(f_bold, Vector2(badge_rect.position.x + (badge_w - lvl_w) * 0.5, badge_rect.position.y + 19.5),
		lvl_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, C_INK)

	# --- right-side XP caption
	var cap: String = "%d / %d XP" % [xp, xp_needed]
	var cap_size: int = 12
	var cap_w: float = f_ui.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_size).x
	var cap_x: float = w - cap_w
	draw_string(f_ui, Vector2(cap_x, h * 0.5 + 4.5), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_size,
		Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.82))

	# --- groove + fill
	var bar_x: float = badge_w + 10.0
	var bar_w: float = maxf(48.0, cap_x - 12.0 - bar_x)
	var bar_h: float = 18.0
	var bar_rect := Rect2(bar_x, (h - bar_h) * 0.5, bar_w, bar_h)
	if _txt_track != null:
		draw_style_box(_txt_track, bar_rect)
	else:
		draw_style_box(_empty_sb, bar_rect)

	var ratio: float = get_ratio()
	if ratio > 0.001:
		var fill_w: float = clampf(bar_w * ratio, 15.0, bar_w)
		var fill_rect := Rect2(bar_x, bar_rect.position.y, fill_w, bar_h)
		if _txt_fill != null:
			draw_style_box(_txt_fill, fill_rect)
		else:
			draw_rect(fill_rect, Color("#b78445"))

	# --- ink tick marks at 25 / 50 / 75 %
	for q in [0.25, 0.5, 0.75]:
		var tx: float = bar_x + bar_w * float(q)
		draw_line(Vector2(tx, bar_rect.position.y - 3.0), Vector2(tx, bar_rect.position.y + bar_h + 3.0),
			Color(C_INK.r, C_INK.g, C_INK.b, 0.88), 2.0)
		draw_line(Vector2(tx + 2.0, bar_rect.position.y - 2.0), Vector2(tx + 2.0, bar_rect.position.y + bar_h + 2.0),
			Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.24), 1.0)
	# subtle bone frame around the groove (keeps it readable on dark panels)
	draw_rect(bar_rect, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.14), false, 1.0)