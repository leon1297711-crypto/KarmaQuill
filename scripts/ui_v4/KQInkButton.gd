extends Button
class_name KQInkButton
## v4 painterly ink button. Kinds: "primary" (ochre), "secondary" (ink-green + bone/ochre edge),
## "danger" (rust red), "ghost" (transparent, for paper sheets). Uses 9-slice textures in assets/ui_v4/.

const ART_DIR := "res://assets/ui_v4/"
const C_INK := Color("#1a1714")
const C_BONE := Color("#f2ead8")
const C_OCHRE := Color("#b78445")
const C_OCHRE_LIGHT := Color("#d6a565")
const C_RUST := Color("#9e3b2f")
const C_NIGHT := Color("#1d2a26")

var kind: String = "primary"
var small: bool = false


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_theme()


## Chainable setup: button.setup("Submit for a score", "primary")
func setup(p_text: String, p_kind: String = "primary", p_small: bool = false) -> KQInkButton:
	text = p_text
	kind = p_kind
	small = p_small
	_apply_theme()
	return self


func set_kind(p_kind: String) -> void:
	kind = p_kind
	_apply_theme()


func _apply_theme() -> void:
	var pad_h: float = 12.0 if small else 19.0
	var pad_v: float = 6.0 if small else 11.0
	var fsize: int = 13 if small else 15
	add_theme_font_override("font", KQUi.font_bold())
	add_theme_font_size_override("font_size", fsize)
	add_theme_constant_override("outline_size", 0)
	add_theme_constant_override("h_separation", 6)
	custom_minimum_size.y = 32.0 if small else 44.0

	_apply_state("normal", pad_h, pad_v)
	_apply_state("hover", pad_h, pad_v)
	_apply_state("pressed", pad_h, pad_v + 1.0, pad_v - 1.0)
	_apply_state("disabled", pad_h, pad_v)

	# primary / ghost carry ink text; secondary / danger (dark fills) carry bone text
	var ink_text: bool = kind == "primary" or kind == "ghost"
	var fc: Color = C_INK if ink_text else C_BONE
	var fc_hover: Color = C_INK if ink_text else Color("#fff8ea")
	var fc_pressed: Color = C_INK if ink_text else (C_OCHRE_LIGHT if kind == "secondary" else Color("#ffe3cf"))
	add_theme_color_override("font_color", fc)
	add_theme_color_override("font_focus_color", fc)
	add_theme_color_override("font_hover_color", fc_hover)
	add_theme_color_override("font_pressed_color", fc_pressed)
	add_theme_color_override("font_hover_pressed_color", fc_pressed)
	add_theme_color_override("font_disabled_color", Color(fc.r, fc.g, fc.b, 0.40))


func _apply_state(state_name: String, pad_h: float, pad_top: float, pad_bottom: float = -1.0) -> void:
	if pad_bottom < 0.0:
		pad_bottom = pad_top
	var path: String = "%sbtn_%s_%s.png" % [ART_DIR, kind, state_name]
	if not ResourceLoader.exists(path) and state_name == "disabled":
		# no dedicated disabled texture: reuse the normal painted plate, dimmed via modulate_color
		path = "%sbtn_%s_normal.png" % [ART_DIR, kind]
	var sb: StyleBox
	if ResourceLoader.exists(path):
		var t := StyleBoxTexture.new()
		t.texture = load(path)
		t.texture_margin_left = 20.0
		t.texture_margin_right = 20.0
		t.texture_margin_top = 18.0
		t.texture_margin_bottom = 18.0
		t.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		t.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		t.content_margin_left = pad_h
		t.content_margin_right = pad_h
		t.content_margin_top = pad_top
		t.content_margin_bottom = pad_bottom
		if state_name == "disabled":
			t.modulate_color = Color(1, 1, 1, 0.40)
		sb = t
	else:
		var flat := StyleBoxFlat.new()
		flat.bg_color = _fallback_color(state_name)
		flat.set_corner_radius_all(6)
		flat.set_border_width_all(1)
		flat.border_color = C_INK if kind != "secondary" else Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.45)
		flat.content_margin_left = pad_h
		flat.content_margin_right = pad_h
		flat.content_margin_top = pad_top
		flat.content_margin_bottom = pad_bottom
		sb = flat
	add_theme_stylebox_override(state_name, sb)
	if state_name == "hover":
		add_theme_stylebox_override("focus", sb)


func _fallback_color(state_name: String) -> Color:
	match kind:
		"primary":
			return C_OCHRE if state_name != "pressed" else Color("#946a38")
		"danger":
			return C_RUST if state_name != "pressed" else Color("#7c2c23")
		"secondary":
			return Color(0.114, 0.165, 0.149, 0.92) if state_name != "pressed" else Color("#141f1b")
		_:
			return Color(0, 0, 0, 0.06) if state_name != "pressed" else Color(0.72, 0.52, 0.27, 0.25)