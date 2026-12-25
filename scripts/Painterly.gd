extends CanvasLayer
class_name KQPainterly
## v4.0 oil-paint post-process host.
## A full-rect ColorRect on CanvasLayer(0): drawn AFTER the 3D world and BEFORE the UI CanvasLayer(1),
## so the shader filters only the 3D scene and never blurs the Control UI.

const SHADER_PATH := "res://shaders/painterly.gdshader"

const DEFAULTS := {
	"enabled": true,
	"quality": "high",
	"brush_taps": 3,
	"brush_px": 1.5,
	"brush_strength": 0.9,
	"edge_darken": 0.28,
	"saturation": 0.82,
	"contrast": 1.06,
	"palette_mix": 0.18,
	"grain": 0.06,
	"vignette": 0.42,
}

# Preset table: values chosen from docs/v4/ART_BIBLE.md §4.
const PRESETS := {
	"ultra": {"enabled": true, "brush_taps": 4, "brush_px": 1.6, "brush_strength": 1.0, "edge_darken": 0.32, "saturation": 0.80, "contrast": 1.07, "palette_mix": 0.22, "grain": 0.07, "vignette": 0.48},
	"high": {"enabled": true, "brush_taps": 3, "brush_px": 1.5, "brush_strength": 0.9, "edge_darken": 0.28, "saturation": 0.82, "contrast": 1.06, "palette_mix": 0.18, "grain": 0.06, "vignette": 0.42},
	"medium": {"enabled": true, "brush_taps": 2, "brush_px": 1.2, "brush_strength": 0.75, "edge_darken": 0.22, "saturation": 0.86, "contrast": 1.04, "palette_mix": 0.14, "grain": 0.045, "vignette": 0.36},
	"low": {"enabled": false, "brush_taps": 1, "brush_px": 1.0, "brush_strength": 0.0, "edge_darken": 0.0, "saturation": 1.0, "contrast": 1.0, "palette_mix": 0.0, "grain": 0.0, "vignette": 0.0},
}

var rect: ColorRect
var mat: ShaderMaterial
var params: Dictionary = {}
var shader_ok: bool = false


func _ready() -> void:
	layer = 0
	name = "PainterlyPost"
	params = DEFAULTS.duplicate()

	rect = ColorRect.new()
	rect.name = "PainterlyRect"
	rect.color = Color(1, 1, 1, 1)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.focus_mode = Control.FOCUS_NONE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_PATH):
		mat.shader = load(SHADER_PATH)
		shader_ok = mat.shader != null
	else:
		push_warning("Painterly shader missing: " + SHADER_PATH)
	rect.material = mat
	_push_params()


## Merge arbitrary param overrides (enabled / brush_taps / brush_px / brush_strength / edge_darken /
## saturation / contrast / palette_mix / grain / vignette). Unknown keys are ignored.
func set_params(d: Dictionary) -> void:
	if d == null:
		return
	for k in ["enabled", "brush_taps", "brush_px", "brush_strength", "edge_darken", "saturation", "contrast", "palette_mix", "grain", "vignette", "quality"]:
		if d.has(k):
			if k in ["enabled"]:
				params[k] = bool(d[k])
			elif k in ["brush_taps"]:
				params[k] = clampi(int(d[k]), 1, 4)
			elif k in ["quality"]:
				params[k] = str(d[k])
			else:
				params[k] = float(d[k])
	_push_params()


func get_params() -> Dictionary:
	var out: Dictionary = params.duplicate()
	out["shader_ok"] = shader_ok
	out["layer"] = layer
	return out


## Called by Scene3D.apply_quality(): pick ART_BIBLE preset for the quality tier; "low" auto-disables.
## Optional settings keys (v4.19 sliders): painterly(bool), painterly_strength(0..1), painterly_grain(0..0.2),
## painterly_vignette(0..0.85).
func apply_quality(q: String, settings: Dictionary = {}) -> void:
	var preset: Dictionary = (PRESETS.get(q, PRESETS["high"]) as Dictionary).duplicate()
	preset["quality"] = q
	var on: bool = bool(preset.get("enabled", true))
	if settings != null:
		if settings.has("painterly"):
			on = bool(settings["painterly"])
		if settings.has("painterly_strength"):
			preset["brush_strength"] = clampf(float(settings["painterly_strength"]), 0.0, 1.0)
			if float(settings["painterly_strength"]) <= 0.001 and not settings.has("painterly"):
				on = false
		if settings.has("painterly_grain"):
			preset["grain"] = clampf(float(settings["painterly_grain"]), 0.0, 0.2)
		if settings.has("painterly_vignette"):
			preset["vignette"] = clampf(float(settings["painterly_vignette"]), 0.0, 0.85)
	# "low" always turns the filter off (per ART_BIBLE §4); a higher tier restores it.
	if q == "low" and not (settings != null and settings.has("painterly")):
		on = false
	preset["enabled"] = on
	set_params(preset)


func _push_params() -> void:
	if mat == null:
		return
	mat.set_shader_parameter("enabled", bool(params.get("enabled", true)))
	mat.set_shader_parameter("brush_taps", int(params.get("brush_taps", 3)))
	mat.set_shader_parameter("brush_px", float(params.get("brush_px", 1.5)))
	mat.set_shader_parameter("brush_strength", float(params.get("brush_strength", 0.9)))
	mat.set_shader_parameter("edge_darken", float(params.get("edge_darken", 0.28)))
	mat.set_shader_parameter("saturation", float(params.get("saturation", 0.82)))
	mat.set_shader_parameter("contrast", float(params.get("contrast", 1.06)))
	mat.set_shader_parameter("palette_mix", float(params.get("palette_mix", 0.18)))
	mat.set_shader_parameter("grain", float(params.get("grain", 0.06)))
	mat.set_shader_parameter("vignette", float(params.get("vignette", 0.42)))
	if rect != null:
		rect.visible = bool(params.get("enabled", true)) or true  # keep rect alive; shader outputs raw screen when disabled