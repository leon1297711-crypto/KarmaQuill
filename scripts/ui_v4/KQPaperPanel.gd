extends PanelContainer
class_name KQPaperPanel
## v4 old-paper / ink-green panel (9-slice painterly textures from assets/ui_v4/).
## Variants: "paper" (old paper dossier), "sheet" (lighter card sheet), "dark" (ink-green 0.92 HUD panel).

const ART_DIR := "res://assets/ui_v4/"

@export var variant: String = "paper"
@export var pad_h: float = 20.0
@export var pad_v: float = 18.0
var _style: StyleBox


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rebuild()


func _ready() -> void:
	_rebuild()


## Chainable setup: panel.setup("dark", 16, 12)
func setup(p_variant: String = "paper", p_pad_h: float = 20.0, p_pad_v: float = 18.0) -> KQPaperPanel:
	variant = p_variant
	pad_h = p_pad_h
	pad_v = p_pad_v
	_rebuild()
	return self


func _rebuild() -> void:
	var tex_name: String = "paper_panel.png"
	var margin: int = 36
	match variant:
		"sheet":
			tex_name = "paper_sheet.png"
			margin = 28
		"dark":
			tex_name = "paper_dark.png"
			margin = 36
	var path: String = ART_DIR + tex_name
	if ResourceLoader.exists(path):
		var sb := StyleBoxTexture.new()
		sb.texture = load(path)
		sb.texture_margin_left = float(margin)
		sb.texture_margin_right = float(margin)
		sb.texture_margin_top = float(margin)
		sb.texture_margin_bottom = float(margin)
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.content_margin_left = pad_h
		sb.content_margin_right = pad_h
		sb.content_margin_top = pad_v
		sb.content_margin_bottom = pad_v
		_style = sb
	else:
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color("#1d2a26") if variant == "dark" else Color("#e6d8b8")
		fb.set_corner_radius_all(5)
		fb.set_border_width_all(1)
		fb.border_color = Color("#101815") if variant == "dark" else Color("#1a1714")
		fb.content_margin_left = pad_h
		fb.content_margin_right = pad_h
		fb.content_margin_top = pad_v
		fb.content_margin_bottom = pad_v
		_style = fb
	add_theme_stylebox_override("panel", _style)


func get_stylebox() -> StyleBox:
	return _style


func get_variant() -> String:
	return variant