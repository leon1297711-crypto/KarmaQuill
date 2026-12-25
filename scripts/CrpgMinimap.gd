extends Control
class_name KQCrpgMinimap
## Circular CRPG minimap for the Crossroads plaza.
## Click a free spot to walk there, or click an NPC gem to walk to that NPC.

signal map_clicked(world_pos: Vector2)
signal npc_clicked(index: int)

var walk_radius: float = 7.15
var player_pos: Vector2 = Vector2.ZERO
var player_dir: float = 0.0
var npcs: Array = []      # [{pos: Vector2, color: Color, state: String}]
var portals: Array = []   # [{pos: Vector2, color: Color}]
var pickups: Array = []   # [{pos: Vector2, taken: bool}]
var hover_npc: int = -1
var _t: float = 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(178, 178)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false

func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()

func _map_center() -> Vector2:
	return size * 0.5

func _map_radius() -> float:
	return minf(size.x, size.y) * 0.5 - 13.0

func world_to_map(p: Vector2) -> Vector2:
	return _map_center() + p / walk_radius * _map_radius()

func map_to_world(mp: Vector2) -> Vector2:
	var d: Vector2 = (mp - _map_center()) / _map_radius() * walk_radius
	if d.length() > walk_radius:
		d = d.normalized() * walk_radius
	return d

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var nearest: int = -1
		var best: float = 17.0
		for i in range(npcs.size()):
			var sp: Vector2 = world_to_map(npcs[i]["pos"])
			var dd: float = sp.distance_to(ev.position)
			if dd < best:
				best = dd
				nearest = i
		if nearest != hover_npc:
			hover_npc = nearest
			queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var nearest: int = -1
		var best: float = 17.0
		for i in range(npcs.size()):
			var sp: Vector2 = world_to_map(npcs[i]["pos"])
			var dd: float = sp.distance_to(ev.position)
			if dd < best:
				best = dd
				nearest = i
		if nearest >= 0:
			npc_clicked.emit(nearest)
		else:
			map_clicked.emit(map_to_world(ev.position))

func _draw() -> void:
	var c: Vector2 = _map_center()
	var r: float = _map_radius()
	# backdrop disc + rings
	draw_circle(c, r + 7.0, Color(0.03, 0.04, 0.07, 0.62))
	draw_circle(c, r, Color(0.020, 0.030, 0.052, 0.94))
	draw_arc(c, r, 0.0, TAU, 72, Color(0.94, 0.76, 0.48, 0.78), 1.8, true)
	draw_arc(c, r - 4.0, 0.0, TAU, 72, Color(0.94, 0.76, 0.48, 0.26), 1.0, true)
	# inner compass rings
	draw_arc(c, r * 0.62, 0.0, TAU, 56, Color(0.85, 0.80, 0.68, 0.16), 1.0, true)
	draw_arc(c, r * 0.25, 0.0, TAU, 36, Color(0.85, 0.80, 0.68, 0.14), 1.0, true)
	for k in range(4):
		var a: float = k * PI * 0.5
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * 5.0, c + d * (r - 5.0), Color(0.85, 0.80, 0.68, 0.10), 1.0, true)
	# 8-point star (faint)
	for k in range(8):
		var a: float = k * PI * 0.25
		var d := Vector2(cos(a), sin(a))
		var length: float = r * (0.55 if k % 2 == 0 else 0.34)
		draw_line(c + d * 3.0, c + d * length, Color(0.95, 0.78, 0.50, 0.10), 1.0, true)
	# portals on rim
	for p in portals:
		var wp: Vector2 = p["pos"]
		var dir: Vector2 = wp.normalized() if wp.length() > 0.01 else Vector2.UP
		var sp: Vector2 = c + dir * (r - 2.5)
		var col: Color = p["color"]
		_diamond(sp, 5.4, Color(col.r, col.g, col.b, 0.95), Color(0.02, 0.03, 0.05, 0.9), 1.0)
		draw_line(c + dir * 9.0, sp - dir * 7.0, Color(col.r, col.g, col.b, 0.14), 1.0, true)
	# pickups
	for pk in pickups:
		if bool(pk.get("taken", false)):
			continue
		var sp: Vector2 = world_to_map(pk["pos"])
		var tw: float = 0.72 + 0.28 * sin(_t * 3.2 + sp.x * 0.13)
		draw_circle(sp, 3.4, Color(1.0, 0.86, 0.45, 0.20 * tw))
		_diamond(sp, 3.0, Color(1.0, 0.88, 0.55, 0.95), Color(0.2, 0.12, 0.02, 0.8), 0.8)
	# npcs
	for i in range(npcs.size()):
		var n: Dictionary = npcs[i]
		var sp: Vector2 = world_to_map(n["pos"])
		var col: Color = n["color"]
		var state: String = str(n.get("state", "available"))
		var alpha: float = 0.42 if state == "locked" else 1.0
		if i == hover_npc:
			draw_arc(sp, 12.0, 0.0, TAU, 24, Color(1.0, 0.92, 0.72, 0.85), 1.5, true)
		if state == "ready":
			var pulse: float = 0.5 + 0.5 * sin(_t * 4.4)
			draw_arc(sp, 9.5 + pulse * 2.5, 0.0, TAU, 24, Color(1.0, 0.84, 0.42, 0.45 + 0.35 * pulse), 1.5, true)
		elif state == "available":
			draw_arc(sp, 8.5, 0.0, TAU, 24, Color(1, 1, 1, 0.38), 1.0, true)
		if state == "claimed":
			draw_circle(sp, 7.0, Color(0.30, 0.80, 0.55, 0.20))
		_diamond(sp, 7.0, Color(col.r, col.g, col.b, alpha), Color(0.02, 0.03, 0.05, 0.95), 1.3)
		draw_circle(sp, 2.0, Color(1, 1, 1, alpha * 0.85))
	# player arrow
	var pp: Vector2 = world_to_map(player_pos)
	draw_circle(pp, 10.0, Color(0.32, 0.72, 1.0, 0.14))
	var fwd := Vector2(sin(player_dir), cos(player_dir))
	if fwd.length() < 0.01:
		fwd = Vector2(0, -1)
	fwd = fwd.normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([pp + fwd * 8.5, pp - fwd * 5.0 + right * 5.0, pp - fwd * 2.0, pp - fwd * 5.0 - right * 5.0])
	draw_colored_polygon(tri, Color(0.55, 0.85, 1.0, 0.98))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[3], tri[0]]), Color(0.03, 0.05, 0.09, 0.95), 1.3, true)
	# north tick
	var fnt: Font = KQUi.font_bold()
	draw_string(fnt, Vector2(c.x - 5.0, 13.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.88, 0.62, 0.72))

func _diamond(pos: Vector2, r: float, fill: Color, outline: Color, ow: float) -> void:
	var pts := PackedVector2Array([pos + Vector2(0, -r), pos + Vector2(r, 0), pos + Vector2(0, r), pos + Vector2(-r, 0)])
	draw_colored_polygon(pts, fill)
	if ow > 0.0:
		var loop := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		draw_polyline(loop, outline, ow, true)