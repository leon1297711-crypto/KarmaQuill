extends Control
class_name KQRing
## Circular progress ring drawn with CanvasItem primitives.

var pct: float = 0.0:
	set(v):
		pct = clampf(v, 0.0, 100.0)
		queue_redraw()
var main_text: String = ""
var sub_text: String = ""
var ring_color: Color = Color("#ff8a3d")
var track_color: Color = Color(1, 1, 1, 0.11)
var ring_width: float = 9.0
var main_size: int = 24
var sub_size: int = 10

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 96)

func set_value(v: float, main_t: String = "", sub_t: String = "") -> void:
	pct = v
	main_text = main_t
	sub_text = sub_t
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius: float = maxf(8.0, minf(size.x, size.y) * 0.5 - 9.0)
	var from_angle: float = -PI * 0.5
	# inner warm plate so the score pops against the modal
	draw_circle(center, radius - ring_width * 0.5 - 1.0, Color(0.035, 0.05, 0.085, 0.85))
	draw_arc(center, radius, 0.0, TAU, 72, track_color, ring_width, true)
	if pct > 0.01:
		var to_angle: float = from_angle + TAU * (pct / 100.0)
		# soft layered glow
		draw_arc(center, radius, from_angle, to_angle, 72, Color(ring_color.r, ring_color.g, ring_color.b, 0.14), ring_width + 8.0, true)
		draw_arc(center, radius, from_angle, to_angle, 72, Color(ring_color.r, ring_color.g, ring_color.b, 0.26), ring_width + 3.5, true)
		draw_arc(center, radius, from_angle, to_angle, 72, ring_color, ring_width, true)
		var cap := center + Vector2(cos(to_angle), sin(to_angle)) * radius
		draw_circle(cap, ring_width * 0.55, Color(1, 1, 1, 0.92))
		draw_circle(cap, ring_width * 0.30, ring_color.lightened(0.35))
	var font_b = KQUi.font_serif_bold()
	var font_u = KQUi.font_ui()
	if main_text != "":
		var ms: int = main_size + 4
		var asc: float = font_b.get_ascent(ms)
		var desc: float = font_b.get_descent(ms)
		var ty: float = center.y + (asc - desc) * 0.5
		if sub_text != "":
			ty -= 7.0
		draw_string(font_b, Vector2(0, ty), main_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, ms, KQUi.C_TEXT)
	if sub_text != "":
		draw_string(font_u, Vector2(0, center.y + main_size * 0.5 + sub_size + 4.0), sub_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, sub_size, KQUi.C_MUTED)