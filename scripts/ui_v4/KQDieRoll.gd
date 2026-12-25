extends Control
class_name KQDieRoll
## v4 2d6 dice widget: two old-paper d6 with ink pips.
## 6/6 = golden crit frame, 1/1 = rust red crit frame. Rolling animation 0.6s, settles on final faces.
## Headless/tests: pass animate=false (or use set_result) for an instant, deterministic result.

signal roll_finished(dice_a: int, dice_b: int)

const ART_DIR := "res://assets/ui_v4/"
const C_INK := Color("#1a1714")
const C_BONE := Color("#f2ead8")
const C_PAPER := Color("#e6d8b8")
const C_OCHRE_LIGHT := Color("#d6a565")
const C_RUST := Color("#9e3b2f")
const DIE := 60.0
const GAP := 16.0
const PAD := 4.0
const ROLL_TIME := 0.6

var dice_a: int = 1
var dice_b: int = 1
var state: String = "normal"
var rolling: bool = false

var _elapsed: float = 0.0
var _tick: float = 0.0
var _final_a: int = 1
var _final_b: int = 1
var _final_state: String = "normal"
var _rng := RandomNumberGenerator.new()
var _face_tex: Texture2D = null
var _fallback_sb: StyleBoxFlat
var _frame_gold_sb: StyleBoxFlat
var _frame_rust_sb: StyleBoxFlat


func _init() -> void:
	custom_minimum_size = Vector2(144, 68)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_rng.seed = 20261226
	resized.connect(queue_redraw)
	var p: String = ART_DIR + "die_face.png"
	if ResourceLoader.exists(p):
		_face_tex = load(p)

	_fallback_sb = StyleBoxFlat.new()
	_fallback_sb.bg_color = C_PAPER
	_fallback_sb.set_corner_radius_all(11)
	_fallback_sb.set_border_width_all(2)
	_fallback_sb.border_color = C_INK

	_frame_gold_sb = _make_frame_sb(C_OCHRE_LIGHT, 3.0)
	_frame_rust_sb = _make_frame_sb(C_RUST, 3.0)


func _make_frame_sb(c: Color, w: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.draw_center = false
	sb.set_corner_radius_all(13)
	sb.set_border_width_all(int(w))
	sb.border_color = c
	return sb


static func resolve_state(a: int, b: int, requested: String = "auto") -> String:
	if requested == "auto" or requested == "":
		if a == 6 and b == 6:
			return "crit_success"
		if a == 1 and b == 1:
			return "crit_fail"
		return "normal"
	return requested


## Instant setup (no animation); "auto" derives crit frames from the faces.
func setup(a: int = 1, b: int = 1, p_state: String = "auto") -> KQDieRoll:
	return set_result(a, b, p_state)


func set_result(a: int, b: int, p_state: String = "auto") -> KQDieRoll:
	rolling = false
	set_process(false)
	dice_a = clampi(a, 1, 6)
	dice_b = clampi(b, 1, 6)
	state = resolve_state(dice_a, dice_b, p_state)
	queue_redraw()
	return self


## Roll to (a, b). animate=true plays the 0.6s tumble then emits roll_finished; animate=false settles at once.
func roll(a: int, b: int, p_state: String = "auto", animate: bool = true) -> void:
	_final_a = clampi(a, 1, 6)
	_final_b = clampi(b, 1, 6)
	_final_state = resolve_state(_final_a, _final_b, p_state)
	if not animate:
		dice_a = _final_a
		dice_b = _final_b
		state = _final_state
		rolling = false
		set_process(false)
		queue_redraw()
		roll_finished.emit(dice_a, dice_b)
		return
	rolling = true
	_elapsed = 0.0
	_tick = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if not rolling:
		return
	_elapsed += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.055
		dice_a = _rng.randi_range(1, 6)
		dice_b = _rng.randi_range(1, 6)
		queue_redraw()
	if _elapsed >= ROLL_TIME:
		dice_a = _final_a
		dice_b = _final_b
		state = _final_state
		rolling = false
		set_process(false)
		queue_redraw()
		roll_finished.emit(dice_a, dice_b)


static func pips_for(face: int) -> Array:
	match face:
		1:
			return [Vector2(1, 1)]
		2:
			return [Vector2(0, 0), Vector2(2, 2)]
		3:
			return [Vector2(0, 0), Vector2(1, 1), Vector2(2, 2)]
		4:
			return [Vector2(0, 0), Vector2(2, 0), Vector2(0, 2), Vector2(2, 2)]
		5:
			return [Vector2(0, 0), Vector2(2, 0), Vector2(1, 1), Vector2(0, 2), Vector2(2, 2)]
		6:
			return [Vector2(0, 0), Vector2(2, 0), Vector2(0, 1), Vector2(2, 1), Vector2(0, 2), Vector2(2, 2)]
	return []


func _draw() -> void:
	var off_a := Vector2.ZERO
	var off_b := Vector2.ZERO
	if rolling:
		off_a = Vector2(sin(_elapsed * 53.0) * 1.8, cos(_elapsed * 41.0) * 1.4)
		off_b = Vector2(cos(_elapsed * 47.0) * 1.8, sin(_elapsed * 59.0) * 1.4)
	var st: String = "normal" if rolling else state
	_draw_die(Vector2(PAD, PAD) + off_a, dice_a, st)
	_draw_die(Vector2(PAD + DIE + GAP, PAD) + off_b, dice_b, st)


func _draw_die(pos: Vector2, face: int, st: String) -> void:
	var r := Rect2(pos, Vector2(DIE, DIE))
	if _face_tex != null:
		draw_texture_rect(_face_tex, r, false)
	else:
		draw_style_box(_fallback_sb, r)
	var pips: Array = pips_for(face)
	for p in pips:
		var c: Vector2 = pos + Vector2(15.0 + float(p.x) * 15.0, 15.0 + float(p.y) * 15.0)
		draw_circle(c, 4.3, C_INK)
		draw_circle(c + Vector2(-1.2, -1.2), 1.1, Color(C_BONE.r, C_BONE.g, C_BONE.b, 0.22))
	if st == "crit_success" or st == "crit_fail":
		var frame_sb: StyleBoxFlat = _frame_gold_sb if st == "crit_success" else _frame_rust_sb
		draw_style_box(frame_sb, r.grow(2.5))
		var outer := StyleBoxFlat.new()
		outer.bg_color = Color(0, 0, 0, 0)
		outer.draw_center = false
		outer.set_corner_radius_all(15)
		outer.set_border_width_all(1)
		outer.border_color = Color(frame_sb.border_color.r, frame_sb.border_color.g, frame_sb.border_color.b, 0.40)
		draw_style_box(outer, r.grow(5.5))


func get_total() -> int:
	return dice_a + dice_b


func is_critical() -> String:
	if rolling:
		return ""
	if dice_a == 6 and dice_b == 6:
		return "crit_success"
	if dice_a == 1 and dice_b == 1:
		return "crit_fail"
	return ""