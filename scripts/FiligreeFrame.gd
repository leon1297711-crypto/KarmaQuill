extends PanelContainer
class_name KQFiligree
## Ornate CRPG frame: dark plate + gold corner brackets and inner hairline.
## Purely decorative: never blocks mouse input, children (buttons) still receive clicks.

var accent: Color = Color("#f0c27a")
var show_inner_line: bool = true
var show_corners: bool = true
var corner_arm: float = 20.0
var line_alpha: float = 0.55

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 24.0 or h < 24.0:
		return
	var c: Color = accent
	if show_inner_line:
		var inset: float = 5.0
		var inner := Rect2(Vector2(inset, inset), Vector2(w - inset * 2.0, h - inset * 2.0))
		draw_rect(inner, Color(c.r, c.g, c.b, 0.14), false, 1.0)
	if show_corners:
		var arm: float = clampf(corner_arm, 8.0, minf(w, h) * 0.35)
		var off: float = 9.0
		var col: Color = Color(c.r, c.g, c.b, line_alpha)
		var col_soft: Color = Color(c.r, c.g, c.b, 0.22)
		# outer corner brackets (inset 2px)
		var o: float = 2.0
		# top-left
		draw_line(Vector2(o, o + arm), Vector2(o, o), col, 2.0, true)
		draw_line(Vector2(o, o), Vector2(o + arm, o), col, 2.0, true)
		draw_line(Vector2(o + 5.0, o + 5.0), Vector2(o + 5.0, o + arm * 0.62), col_soft, 1.0, true)
		draw_line(Vector2(o + 5.0, o + 5.0), Vector2(o + arm * 0.62, o + 5.0), col_soft, 1.0, true)
		# top-right
		draw_line(Vector2(w - o, o + arm), Vector2(w - o, o), col, 2.0, true)
		draw_line(Vector2(w - o, o), Vector2(w - o - arm, o), col, 2.0, true)
		draw_line(Vector2(w - o - 5.0, o + 5.0), Vector2(w - o - 5.0, o + arm * 0.62), col_soft, 1.0, true)
		draw_line(Vector2(w - o - 5.0, o + 5.0), Vector2(w - o - arm * 0.62, o + 5.0), col_soft, 1.0, true)
		# bottom-left
		draw_line(Vector2(o, h - o - arm), Vector2(o, h - o), col, 2.0, true)
		draw_line(Vector2(o, h - o), Vector2(o + arm, h - o), col, 2.0, true)
		# bottom-right
		draw_line(Vector2(w - o, h - o - arm), Vector2(w - o, h - o), col, 2.0, true)
		draw_line(Vector2(w - o, h - o), Vector2(w - o - arm, h - o), col, 2.0, true)
		# tiny diamonds at the 4 inner corners
		for pt in [Vector2(off + 4.0, off + 4.0), Vector2(w - off - 4.0, off + 4.0), Vector2(off + 4.0, h - off - 4.0), Vector2(w - off - 4.0, h - off - 4.0)]:
			var d: float = 3.2
			draw_colored_polygon(PackedVector2Array([pt + Vector2(0, -d), pt + Vector2(d, 0), pt + Vector2(0, d), pt + Vector2(-d, 0)]), Color(c.r, c.g, c.b, 0.70))