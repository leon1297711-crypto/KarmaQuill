extends Node3D
class_name KQCrpgWorld
## CRPG layer for Karma & Quill: isometric Crossroads plaza with a click-to-move
## scholar-cat player, five NPC gatekeepers, collectible pages and floating markers.
## Lives next to Scene3D; built fully from primitive meshes at runtime (no extra import cost).

signal npc_interact_requested(id: String)
signal pickup_reached(id: String)
signal ground_clicked(pos: Vector3)
signal hover_changed(id: String, screen_pos: Vector2, kind: String)
signal hover_cleared()

const CYAN: Color = Color("#66d7ff")
const GOLD: Color = Color("#ffc857")
const GREEN: Color = Color("#5fe0a5")
const BLUE: Color = Color("#7fb4ff")
const GRAY: Color = Color("#8a93a6")

var scene3d: Node = null
var camera: Camera3D = null
var active: bool = false
var input_locked: bool = false

var world_root: Node3D = null
var player: Node3D = null
var player_model: Node3D = null
var player_shadow: MeshInstance3D = null
var player_head: Node3D = null
var player_tail: Node3D = null
var player_ear_l: Node3D = null
var player_ear_r: Node3D = null

var npc_data: Array = []          # [{id, pos: Vector3, ...}]
var npc_by_id: Dictionary = {}
var npc_nodes: Dictionary = {}    # id -> {root, vis, extra, marker, marker_mat, ring_mat, label, phase, prop}
var npc_states: Dictionary = {}   # id -> locked/available/active/ready/claimed
var pickups: Array = []           # [{id, name, note, pos: Vector3, node, vis, ring_mat, light, taken}]
var pickups_taken: Dictionary = {}

var walk_radius: float = 5.30
var speed: float = 3.55
var interact_radius: float = 1.65
var npc_screen_radius: float = 84.0
var pickup_screen_radius: float = 56.0
# Ground model for the painted five-gates town: raised cobble plaza + lower lanes + obstacles.
var ground_y: float = 0.045
var plaza_y: float = 0.130
var plaza_radius: float = 3.42
var _blockers: Array = []
var spawn_pos: Vector3 = Vector3(0.0, 0.045, 4.15)

var target: Vector3 = Vector3(0.0, 0.045, 4.15)
var has_target: bool = false
var pending_npc: String = ""
var pending_pickup: String = ""
var facing_dir: Vector2 = Vector2(0.0, -1.0)

var marker: Node3D = null
var marker_ring_mat: StandardMaterial3D = null
var marker_gem_mat: StandardMaterial3D = null
var marker_life: float = 0.0
var marker_visible: bool = false

var _built: bool = false
var _t: float = 0.0
var _mouse_pos: Vector2 = Vector2.ZERO
var _mouse_valid: bool = false

func _input(event: InputEvent) -> void:
	# Track the latest mouse position in viewport coordinates. Using the event position (instead of
	# polling Viewport.get_mouse_position) keeps hover/tooltips in sync for real + synthetic input.
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_mouse_pos = event.position
		_mouse_valid = true
var _move_t: float = 0.0
var _hover_id: String = ""
var _hover_kind: String = ""
var _light_warm: OmniLight3D = null

func _ready() -> void:
	set_process(true)
	visible = false

# ============================================================ lifecycle
func enter(scene: Node, cam: Camera3D) -> void:
	scene3d = scene
	camera = cam
	if not _built:
		_build_all()
	active = true
	visible = true
	has_target = false
	pending_npc = ""
	pending_pickup = ""
	_hide_marker()
	if player != null:
		player.position = spawn_pos
		player.rotation = Vector3(0.0, PI, 0.0)
	facing_dir = Vector2(0.0, -1.0)
	_clear_hover()

func exit() -> void:
	active = false
	visible = false
	_clear_hover()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func is_built() -> bool:
	return _built

func _get_camera() -> Camera3D:
	if camera == null and scene3d != null and scene3d.has_method("get_camera"):
		camera = scene3d.get_camera()
	return camera

# ============================================================ data sync
func set_npc_states(states: Dictionary) -> void:
	npc_states = states.duplicate()
	for id in npc_states.keys():
		if not npc_nodes.has(id):
			continue
		_apply_npc_state(str(id), str(npc_states[id]))

func set_pickups_taken(taken: Dictionary) -> void:
	pickups_taken = taken.duplicate()
	for pk in pickups:
		var is_taken: bool = bool(pickups_taken.get(pk["id"], false))
		pk["taken"] = is_taken
		if pk["node"] != null:
			pk["node"].visible = not is_taken

func mark_pickup_taken(id: String) -> void:
	pickups_taken[id] = true
	for pk in pickups:
		if pk["id"] == id:
			pk["taken"] = true
			if pk["node"] != null:
				pk["node"].visible = false
	_clear_hover()

func _apply_npc_state(id: String, state: String) -> void:
	if not npc_nodes.has(id):
		return
	var rec: Dictionary = npc_nodes[id]
	var mat: StandardMaterial3D = rec["marker_mat"]
	var ring: StandardMaterial3D = rec["ring_mat"]
	var n_col: Color = rec.get("color", GOLD)
	var marker: Node3D = rec["marker"]
	var gl: Label3D = rec.get("marker_glyph")
	match state:
		"locked":
			marker.visible = false
			if gl != null:
				gl.visible = false
				gl.text = "锁"
			ring.albedo_color = Color(0.20, 0.22, 0.28, 1.0)
			ring.emission = Color(0.0, 0.0, 0.0)
			ring.emission_energy_multiplier = 0.0
			rec["label"].modulate = Color(0.62, 0.66, 0.74, 0.80)
		"available":
			marker.visible = true
			if gl != null:
				gl.visible = true
				gl.text = "!"
				gl.modulate = GOLD
			mat.albedo_color = Color(0.24, 0.16, 0.04)
			mat.emission = n_col.lerp(GOLD, 0.5)
			mat.emission_energy_multiplier = 2.4
			ring.albedo_color = Color(n_col.r * 0.35, n_col.g * 0.35, n_col.b * 0.35)
			ring.emission = n_col
			ring.emission_energy_multiplier = 1.5
			rec["label"].modulate = Color(1.0, 0.95, 0.86, 1.0)
		"active":
			marker.visible = true
			if gl != null:
				gl.visible = true
				gl.text = "!"
				gl.modulate = BLUE.lerp(Color.WHITE, 0.25)
			mat.albedo_color = Color(0.06, 0.10, 0.20)
			mat.emission = BLUE
			mat.emission_energy_multiplier = 2.2
			ring.albedo_color = Color(n_col.r * 0.35, n_col.g * 0.35, n_col.b * 0.35)
			ring.emission = BLUE.lerp(n_col, 0.4)
			ring.emission_energy_multiplier = 1.6
			rec["label"].modulate = Color(0.92, 0.96, 1.0, 1.0)
		"ready":
			marker.visible = true
			if gl != null:
				gl.visible = true
				gl.text = "!"
				gl.modulate = GOLD
			mat.albedo_color = Color(0.30, 0.20, 0.04)
			mat.emission = GOLD
			mat.emission_energy_multiplier = 3.4
			ring.albedo_color = Color(0.35, 0.26, 0.08)
			ring.emission = GOLD
			ring.emission_energy_multiplier = 2.6
			rec["label"].modulate = Color(1.0, 0.93, 0.72, 1.0)
		"claimed":
			marker.visible = true
			if gl != null:
				gl.visible = true
				gl.text = "✓"
				gl.modulate = GREEN.lerp(Color.WHITE, 0.2)
			mat.albedo_color = Color(0.05, 0.16, 0.11)
			mat.emission = GREEN
			mat.emission_energy_multiplier = 1.6
			ring.albedo_color = Color(n_col.r * 0.32, n_col.g * 0.32, n_col.b * 0.32)
			ring.emission = n_col.lerp(GREEN, 0.5)
			ring.emission_energy_multiplier = 0.9
			rec["label"].modulate = Color(0.90, 0.93, 0.90, 0.95)
		_:
			marker.visible = state != "locked"
			if gl != null:
				gl.visible = state != "locked"

# ============================================================ public controls
func move_to_world(p: Vector2) -> void:
	if not _built:
		return
	var q: Vector2 = _clamp_walk(p)
	_set_target(Vector3(q.x, _ground_y(q), q.y), CYAN)
	pending_npc = ""
	pending_pickup = ""

func walk_to(pos: Vector2) -> void:
	if not active:
		return
	move_to_world(pos)
	_spawn_marker(target, CYAN)
	ground_clicked.emit(target)

func walk_to_npc(id: String, immediate: bool = false) -> void:
	if not _built or not npc_by_id.has(id):
		return
	var n: Dictionary = npc_by_id[id]
	var np: Vector3 = n["pos"]
	var pp: Vector3 = player.position if player != null else spawn_pos
	if immediate or Vector2(np.x - pp.x, np.z - pp.z).length() <= interact_radius:
		has_target = false
		pending_npc = ""
		pending_pickup = ""
		_hide_marker()
		facing_dir = Vector2(np.x - pp.x, np.z - pp.z).normalized()
		npc_interact_requested.emit(id)
		return
	var away: Vector2 = Vector2(pp.x - np.x, pp.z - np.z)
	if away.length() < 0.05:
		away = Vector2(0.0, 1.0)
	away = away.normalized()
	var stand: Vector2 = _clamp_walk(Vector2(np.x + away.x * 1.24, np.z + away.y * 1.24))
	pending_npc = id
	pending_pickup = ""
	_set_target(Vector3(stand.x, _ground_y(stand), stand.y), GOLD)
	_spawn_marker(target, GOLD)

func warp_to(pos2: Vector2) -> void:
	if player == null:
		return
	var q: Vector2 = _clamp_walk(pos2)
	player.position = Vector3(q.x, _ground_y(q), q.y)
	has_target = false
	_hide_marker()

func stop() -> void:
	has_target = false
	pending_npc = ""
	pending_pickup = ""
	_hide_marker()

func set_new_target(pos3: Vector3, col: Color) -> void:
	_set_target(pos3, col)
	_spawn_marker(target, col)

func warp_to_npc(id: String, dist: float = 1.15) -> void:
	if not npc_by_id.has(id):
		return
	var np: Vector3 = npc_by_id[id]["pos"]
	var q: Vector2 = _clamp_walk(Vector2(np.x, np.z + dist))
	player.position = Vector3(q.x, _ground_y(q), q.y)
	player.rotation = Vector3(0.0, PI, 0.0)
	facing_dir = Vector2(0.0, -1.0)
	has_target = false
	pending_npc = ""
	_hide_marker()

func get_player_world() -> Vector3:
	return player.position if player != null else spawn_pos

func get_player_xz() -> Vector2:
	var p: Vector3 = get_player_world()
	return Vector2(p.x, p.z)

func get_npc_xz(id: String) -> Vector2:
	if npc_by_id.has(id):
		var p: Vector3 = npc_by_id[id]["pos"]
		return Vector2(p.x, p.z)
	return Vector2.ZERO

func get_facing_angle() -> float:
	return atan2(facing_dir.x, facing_dir.y)

func get_pickup_xz(id: String) -> Vector2:
	for pk in pickups:
		if pk["id"] == id:
			var p: Vector3 = pk["pos"]
			return Vector2(p.x, p.z)
	return Vector2.ZERO

func are_pickups_ready() -> bool:
	return _built

# ============================================================ movement helpers
## Ground height at a world XZ (0 = town center): raised plaza top inside plaza_radius, lane height outside.
func ground_height_at(p: Vector2) -> float:
	return _ground_y(p)

func _ground_y(p: Vector2) -> float:
	if plaza_radius > 0.0 and p.length() <= plaza_radius:
		return plaza_y
	return ground_y

func _clamp_walk(p: Vector2) -> Vector2:
	var ln: float = p.length()
	if ln > walk_radius:
		p = p / ln * walk_radius
	# Push out of obstacles (houses, gates, lamps, monument, benches, harbour basin) with sliding.
	for _pass in range(2):
		for b in _blockers:
			var bt: String = str(b.get("type", "circle"))
			if bt == "box":
				var dx: float = p.x - float(b.get("x", 0.0))
				var dz: float = p.y - float(b.get("z", 0.0))
				var hx: float = float(b.get("hx", 0.5))
				var hz: float = float(b.get("hz", 0.5))
				if absf(dx) < hx and absf(dz) < hz:
					if (hx - absf(dx)) < (hz - absf(dz)):
						p.x = float(b.get("x", 0.0)) + (hx if dx >= 0.0 else -hx)
					else:
						p.y = float(b.get("z", 0.0)) + (hz if dz >= 0.0 else -hz)
			else:
				var cx: float = float(b.get("x", 0.0))
				var cz: float = float(b.get("z", 0.0))
				var rr: float = float(b.get("r", 0.5)) + 0.02
				var dv: Vector2 = p - Vector2(cx, cz)
				var dl: float = dv.length()
				if dl < rr:
					if dl < 0.001:
						dv = Vector2(1.0, 0.0)
						dl = 1.0
					p = Vector2(cx, cz) + dv / dl * rr
	ln = p.length()
	if ln > walk_radius:
		p = p / ln * walk_radius
	elif _blockers.is_empty() and ln > 0.001 and ln < 0.92:
		p = p / ln * 0.92
	return p

func _set_target(pos: Vector3, _col: Color) -> void:
	var q2 := Vector2(pos.x, pos.z)
	target = Vector3(q2.x, _ground_y(q2), q2.y)
	has_target = true
	marker_life = 0.0

func _spawn_marker(pos: Vector3, col: Color) -> void:
	if marker == null:
		return
	var q2 := Vector2(pos.x, pos.z)
	marker.position = Vector3(q2.x, _ground_y(q2) + 0.03, q2.y)
	marker.visible = true
	marker_visible = true
	marker_life = 0.0
	marker_ring_mat.albedo_color = Color(col.r, col.g, col.b, 1.0)
	marker_ring_mat.emission = col
	marker_gem_mat.emission = col
	marker.scale = Vector3(1.35, 1.35, 1.35)

func _hide_marker() -> void:
	if marker != null:
		marker.visible = false
	marker_visible = false

func _arrive() -> void:
	has_target = false
	_hide_marker()
	if player != null:
		var pp2 := Vector2(player.position.x, player.position.z)
		player.position.y = _ground_y(pp2)
	if pending_npc != "":
		var id: String = pending_npc
		pending_npc = ""
		var np: Vector3 = npc_by_id[id]["pos"]
		if Vector2(np.x - player.position.x, np.z - player.position.z).length() <= interact_radius + 0.35:
			var d: Vector2 = Vector2(np.x - player.position.x, np.z - player.position.z)
			if d.length() > 0.01:
				facing_dir = d.normalized()
			npc_interact_requested.emit(id)
		else:
			walk_to_npc(id)
	elif pending_pickup != "":
		var pid: String = pending_pickup
		pending_pickup = ""
		for pk in pickups:
			if pk["id"] == pid and not bool(pk["taken"]):
				_collect_pickup(pk)
				break

func _collect_pickup(pk: Dictionary) -> void:
	if bool(pk["taken"]):
		return
	pickup_reached.emit(str(pk["id"]))

# ============================================================ input
func _unhandled_input(event: InputEvent) -> void:
	if not active or input_locked or not _built:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit: Dictionary = _pick_screen(event.position)
		if not hit.is_empty():
			var kind: String = str(hit.get("kind", ""))
			if kind == "npc":
				var id: String = str(hit["id"])
				var np: Vector3 = npc_by_id[id]["pos"]
				var pp: Vector3 = player.position
				if Vector2(np.x - pp.x, np.z - pp.z).length() <= interact_radius:
					has_target = false
					_hide_marker()
					var d: Vector2 = Vector2(np.x - pp.x, np.z - pp.z)
					if d.length() > 0.01:
						facing_dir = d.normalized()
					pending_npc = ""
					pending_pickup = ""
					npc_interact_requested.emit(id)
				else:
					walk_to_npc(id)
				get_viewport().set_input_as_handled()
				return
			elif kind == "pickup":
				var pid: String = str(hit["id"])
				var pk: Dictionary = {}
				for p in pickups:
					if p["id"] == pid:
						pk = p
						break
				if pk.is_empty():
					return
				var pkp: Vector3 = pk["pos"]
				var pl: Vector3 = player.position
				if Vector2(pkp.x - pl.x, pkp.z - pl.z).length() <= 1.15:
					has_target = false
					_hide_marker()
					_collect_pickup(pk)
				else:
					var away: Vector2 = Vector2(pl.x - pkp.x, pl.z - pkp.z)
					if away.length() < 0.05:
						away = Vector2(0.0, 1.0)
					away = away.normalized()
					var stand: Vector2 = _clamp_walk(Vector2(pkp.x + away.x * 0.80, pkp.z + away.y * 0.80))
					pending_npc = ""
					pending_pickup = pid
					_set_target(Vector3(stand.x, _ground_y(stand), stand.y), GOLD)
					_spawn_marker(target, GOLD)
				get_viewport().set_input_as_handled()
				return
		# ground click
		var gp = _screen_to_ground(event.position)
		if gp == null:
			return
		var g: Vector3 = gp
		var q: Vector2 = _clamp_walk(Vector2(g.x, g.z))
		pending_npc = ""
		pending_pickup = ""
		_set_target(Vector3(q.x, _ground_y(q), q.y), CYAN)
		_spawn_marker(target, CYAN)
		ground_clicked.emit(target)
		get_viewport().set_input_as_handled()

func _screen_to_ground(sp: Vector2):
	var cam: Camera3D = _get_camera()
	if cam == null:
		return null
	var origin: Vector3 = cam.project_ray_origin(sp)
	var dir: Vector3 = cam.project_ray_normal(sp)
	if absf(dir.y) < 0.0001:
		return null
	var t: float = (ground_y - origin.y) / dir.y
	if t > 0.0:
		# Raised plaza top: intersect the higher plane first and accept it inside the plaza disc.
		if plaza_radius > 0.0:
			var tp: float = (plaza_y - origin.y) / dir.y
			if tp > 0.0:
				var pp: Vector3 = origin + dir * tp
				if Vector2(pp.x, pp.z).length() <= plaza_radius + 0.14:
					return Vector3(pp.x, plaza_y, pp.z)
		if t > 0.0:
			return origin + dir * t
	return null

func _pick_screen(sp: Vector2) -> Dictionary:
	var cam: Camera3D = _get_camera()
	if cam == null:
		return {}
	var best: Dictionary = {}
	var best_d: float = 1e9
	# pickups (smaller click target, checked first on overlap)
	for pk in pickups:
		if bool(pk["taken"]):
			continue
		var wp: Vector3 = pk["pos"] + Vector3(0.0, 0.55, 0.0)
		if cam.is_position_behind(wp):
			continue
		var sc: Vector2 = cam.unproject_position(wp)
		var dd: float = sc.distance_to(sp)
		if dd <= pickup_screen_radius and dd < best_d:
			best_d = dd
			best = {"kind": "pickup", "id": pk["id"]}
	# npcs
	for n in npc_data:
		var id: String = str(n["id"])
		var wp2: Vector3 = n["pos"] + Vector3(0.0, 1.05, 0.0)
		if cam.is_position_behind(wp2):
			continue
		var sc2: Vector2 = cam.unproject_position(wp2)
		var dd2: float = sc2.distance_to(sp)
		# slightly narrower hit box near the feet; generous around the body
		if dd2 <= npc_screen_radius and dd2 * 0.6 < best_d:
			best_d = dd2 * 0.6
			best = {"kind": "npc", "id": id}
	return best

func _update_hover() -> void:
	if not active or not _built or input_locked:
		_clear_hover()
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	if vp.gui_get_hovered_control() != null:
		_clear_hover()
		return
	var mp: Vector2 = _mouse_pos if _mouse_valid else vp.get_mouse_position()
	var hit: Dictionary = _pick_screen(mp)
	var id: String = str(hit.get("id", ""))
	var kind: String = str(hit.get("kind", ""))
	if id == _hover_id and kind == _hover_kind:
		return
	_clear_hover()
	if id != "":
		_hover_id = id
		_hover_kind = kind
		if kind == "npc" and npc_nodes.has(id):
			var rec: Dictionary = npc_nodes[id]
			rec["label"].modulate = Color(1.0, 1.0, 0.92, 1.0)
			rec["label"].outline_modulate = Color(0.95, 0.72, 0.30, 0.95)
			rec["label"].scale = Vector3(1.12, 1.12, 1.12)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
		hover_changed.emit(id, mp, kind)

func _clear_hover() -> void:
	if _hover_id == "":
		if active:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		return
	if _hover_kind == "npc" and npc_nodes.has(_hover_id):
		var rec: Dictionary = npc_nodes[_hover_id]
		rec["label"].scale = Vector3.ONE
		rec["label"].outline_modulate = Color(0.02, 0.03, 0.05, 0.95)
		var st: String = str(npc_states.get(_hover_id, "available"))
		_apply_label_state(rec, st)
	_hover_id = ""
	_hover_kind = ""
	if active:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hover_cleared.emit()

func _apply_label_state(rec: Dictionary, state: String) -> void:
	match state:
		"locked":
			rec["label"].modulate = Color(0.62, 0.66, 0.74, 0.80)
		"available":
			rec["label"].modulate = Color(1.0, 0.95, 0.86, 1.0)
		"active":
			rec["label"].modulate = Color(0.92, 0.96, 1.0, 1.0)
		"ready":
			rec["label"].modulate = Color(1.0, 0.93, 0.72, 1.0)
		"claimed":
			rec["label"].modulate = Color(0.90, 0.93, 0.90, 0.95)

# ============================================================ per-frame animation
func _process(delta: float) -> void:
	if not active or not _built:
		return
	_t += delta
	_process_player(delta)
	_process_marker(delta)
	_process_npcs(delta)
	_process_pickups(delta)
	_update_hover()

func _process_player(delta: float) -> void:
	if player == null:
		return
	var moving: bool = false
	if has_target:
		var cur: Vector3 = player.position
		var dx: float = target.x - cur.x
		var dz: float = target.z - cur.z
		var dist: float = sqrt(dx * dx + dz * dz)
		if dist <= 0.07:
			_arrive()
		else:
			var step: float = minf(dist, speed * delta)
			var dir: Vector2 = Vector2(dx, dz) / dist
			var np: Vector2 = _clamp_walk(Vector2(cur.x + dir.x * step, cur.z + dir.y * step))
			var want_y: float = _ground_y(np)
			player.position = Vector3(np.x, lerpf(cur.y, want_y, clampf(delta * 14.0, 0.0, 1.0)), np.y)
			facing_dir = facing_dir.lerp(dir, clampf(delta * 12.0, 0.0, 1.0))
			if facing_dir.length() > 0.001:
				facing_dir = facing_dir.normalized()
			var want_rot: float = atan2(dir.x, dir.y)
			player.rotation.y = lerp_angle(player.rotation.y, want_rot, clampf(delta * 11.0, 0.0, 1.0))
			_move_t += delta * speed
			moving = true
			if dist - step <= 0.07:
				_arrive()
	if player_model != null:
		var bob: float = (absf(sin(_move_t * 2.6)) * 0.075) if moving else (sin(_t * 1.9) * 0.022 + 0.022)
		player_model.position.y = bob
		player_model.rotation.z = (sin(_move_t * 2.6) * 0.075) if moving else 0.0
		player_model.rotation.x = (0.07 if moving else 0.0)
	if player_tail != null:
		player_tail.rotation.y = sin(_t * (5.2 if moving else 2.6)) * 0.42
		player_tail.rotation.x = 0.18 + sin(_t * 2.0) * 0.08
	if player_head != null:
		player_head.rotation.z = sin(_t * 1.5) * 0.045
		player_head.rotation.y = sin(_t * 0.9) * 0.08
	if player_ear_l != null and player_ear_r != null:
		var twitch: float = maxf(0.0, sin(_t * 1.3 + 0.7)) * 0.10
		player_ear_l.rotation.z = 0.34 - twitch
		player_ear_r.rotation.z = -0.34 + twitch
	if player_shadow != null:
		var sc: float = 1.0 - (0.10 if moving else 0.0)
		player_shadow.scale = Vector3(sc, 1.0, sc)

func _process_marker(delta: float) -> void:
	if marker == null or not marker_visible:
		return
	marker_life += delta
	var pulse: float = 1.0 + sin(marker_life * 6.0) * 0.10
	var appear: float = clampf(marker_life / 0.16, 0.0, 1.0)
	var base: float = 1.0 + (1.0 - appear) * 0.8
	marker.scale = Vector3(base * pulse, 1.0, base * pulse)
	marker.rotation.y += delta * 1.8
	if marker.has_node("Gem"):
		var gem: Node3D = marker.get_node("Gem")
		gem.position.y = 0.42 + sin(marker_life * 4.2) * 0.05
		gem.rotation.y += delta * 2.8
	if marker_ring_mat != null:
		marker_ring_mat.emission_energy_multiplier = 1.8 + 0.7 * sin(marker_life * 6.0)

func _process_npcs(delta: float) -> void:
	for id in npc_nodes.keys():
		var rec: Dictionary = npc_nodes[id]
		var phase: float = rec["phase"]
		var vis: Node3D = rec["vis"]
		var prop: String = rec["prop"]
		var st: String = str(npc_states.get(id, "available"))
		vis.position.y = sin(_t * 1.7 + phase) * 0.035
		vis.rotation.y = sin(_t * 0.8 + phase) * 0.20
		var extra: Node3D = rec["extra"]
		if extra != null:
			extra.position.y = float(rec["extra_base_y"]) + sin(_t * 1.9 + phase * 1.4) * 0.055
			extra.rotation.y += delta * (0.55 if prop == "book" or prop == "quill" else 0.9)
		var marker: Node3D = rec["marker"]
		if marker != null:
			marker.position.y = 1.92 + sin(_t * 2.3 + phase) * 0.075
			marker.rotation.y += delta * 1.7
			if st == "ready":
				var pul: float = 1.0 + 0.16 * sin(_t * 5.0 + phase)
				marker.scale = Vector3(pul, pul, pul)
			elif st == "available":
				marker.scale = Vector3.ONE
			elif st == "claimed":
				marker.scale = Vector3(0.72, 0.72, 0.72)
		if st == "ready":
			var rm: StandardMaterial3D = rec["ring_mat"]
			rm.emission_energy_multiplier = 2.4 + 0.9 * sin(_t * 4.0 + phase)
		if st == "claimed":
			rec["ring_mat"].emission_energy_multiplier = 0.8 + 0.2 * sin(_t * 2.0 + phase)

func _process_pickups(delta: float) -> void:
	for pk in pickups:
		if bool(pk["taken"]):
			continue
		var vis: Node3D = pk["vis"]
		vis.position.y = 0.56 + sin(_t * 2.2 + float(pk["phase"])) * 0.07
		vis.rotation.y += delta * 0.9
		if pk["light"] != null:
			pk["light"].light_energy = 0.75 + 0.25 * sin(_t * 3.0 + float(pk["phase"]))

# ============================================================ build: root
func _build_all() -> void:
	_built = true
	var w: Dictionary = DataStore.crpg_world()
	walk_radius = float(w.get("walk_radius", 7.15))
	speed = float(w.get("speed", 3.55))
	interact_radius = float(w.get("interact_radius", 1.65))
	npc_screen_radius = float(w.get("npc_screen_radius", 84.0))
	pickup_screen_radius = float(w.get("pickup_screen_radius", 56.0))
	ground_y = float(w.get("ground_y", 0.035))
	plaza_y = float(w.get("plaza_y", ground_y))
	plaza_radius = float(w.get("plaza_radius", 0.0))
	_blockers = w.get("blockers", [])
	var sp = w.get("spawn", [0.0, 4.15])
	var sp2 := Vector2(float(sp[0]), float(sp[1]))
	spawn_pos = Vector3(sp2.x, _ground_y(sp2), sp2.y)
	target = spawn_pos
	world_root = Node3D.new()
	world_root.name = "CrpgActors"
	add_child(world_root)
	_light_warm = OmniLight3D.new()
	_light_warm.light_color = Color("#ffcf9a")
	_light_warm.light_energy = 0.55
	_light_warm.omni_range = 12.0
	_light_warm.position = Vector3(0.0, 5.0, 1.5)
	world_root.add_child(_light_warm)
	_build_marker()
	_build_player()
	_build_npcs()
	_build_pickups()

# ============================================================ build: materials & primitives
func _mat(color: Color, rough: float = 0.68, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func _mat_glow(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r * 0.32, color.g * 0.32, color.b * 0.32, 1.0)
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

func _mat_shadow(alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.0, 0.0, 0.0, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_receive_shadows = true
	return m

func _sphere(radius: float, mat: Material, pos: Vector3 = Vector3.ZERO, segs: int = 16, rings: int = 8) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segs
	mesh.rings = rings
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	return mi

func _cyl(top_r: float, bot_r: float, height: float, mat: Material, pos: Vector3 = Vector3.ZERO, segs: int = 16) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = segs
	mesh.rings = 1
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	return mi

func _cone(radius: float, height: float, mat: Material, pos: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segs
	mesh.rings = 1
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	return mi

func _torus(inner_r: float, outer_r: float, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_r
	mesh.outer_radius = outer_r
	mesh.rings = 28
	mesh.ring_segments = 8
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	return mi

func _box(size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	return mi

# ============================================================ build: click marker
func _build_marker() -> void:
	marker = Node3D.new()
	marker.name = "ClickMarker"
	world_root.add_child(marker)
	marker_ring_mat = _mat_glow(CYAN, 2.2)
	var ring := _torus(0.29, 0.345, marker_ring_mat, Vector3(0.0, 0.02, 0.0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(ring)
	var inner := _torus(0.10, 0.125, marker_ring_mat, Vector3(0.0, 0.022, 0.0))
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(inner)
	var gem := Node3D.new()
	gem.name = "Gem"
	gem.position = Vector3(0.0, 0.42, 0.0)
	marker.add_child(gem)
	marker_gem_mat = _mat_glow(CYAN, 2.6)
	var gm := _sphere(0.075, marker_gem_mat, Vector3.ZERO, 4, 2)
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gem.add_child(gm)
	marker.visible = false

# ============================================================ build: player scholar cat
func _build_player() -> void:
	player = Node3D.new()
	player.name = "CrpgPlayer"
	world_root.add_child(player)
	player.position = spawn_pos
	player.rotation = Vector3(0.0, PI, 0.0)

	# soft blob shadow
	player_shadow = _cyl(0.38, 0.38, 0.008, _mat_shadow(0.36), Vector3(0.0, 0.012, 0.0), 24)
	player_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child(player_shadow)

	player_model = Node3D.new()
	player_model.name = "Model"
	player.add_child(player_model)

	var fur := _mat(Color("#e8894a"), 0.82)
	var fur_dark := _mat(Color("#c96b34"), 0.82)
	var cream := _mat(Color("#ffe8c8"), 0.86)
	var ink := _mat(Color("#1b1c22"), 0.35)
	var pink := _mat(Color("#ef9a9a"), 0.75)
	var white := _mat(Color("#fff8ec"), 0.55)
	var scarf := _mat(Color("#c0392b"), 0.70)
	var scarf_dark := _mat(Color("#8f2a20"), 0.72)
	var gold := _mat(Color("#e2ae52"), 0.32, 0.65)
	var cap_mat := _mat(Color("#2b3350"), 0.68)
	var quill := _mat(Color("#fff3dc"), 0.60)

	# paws
	player_model.add_child(_sphere(0.095, cream, Vector3(-0.135, 0.085, 0.075), 12, 6))
	player_model.add_child(_sphere(0.095, cream, Vector3(0.135, 0.085, 0.075), 12, 6))
	# body
	var body := _sphere(0.30, fur, Vector3(0.0, 0.46, 0.0), 20, 10)
	body.scale = Vector3(0.98, 1.12, 0.92)
	player_model.add_child(body)
	# belly
	var belly := _sphere(0.215, cream, Vector3(0.0, 0.42, 0.155), 16, 8)
	belly.scale = Vector3(0.88, 1.06, 0.55)
	player_model.add_child(belly)
	# scarf
	var sc := _torus(0.185, 0.285, scarf, Vector3(0.0, 0.705, 0.0))
	player_model.add_child(sc)
	var sc_tail := _box(Vector3(0.10, 0.30, 0.045), scarf_dark, Vector3(0.17, 0.56, 0.215))
	sc_tail.rotation = Vector3(0.15, 0.0, -0.18)
	player_model.add_child(sc_tail)
	var sc_end := _sphere(0.065, scarf, Vector3(0.195, 0.40, 0.235), 10, 5)
	player_model.add_child(sc_end)

	# tail (wagging group)
	player_tail = Node3D.new()
	player_tail.name = "Tail"
	player_tail.position = Vector3(0.0, 0.30, -0.22)
	player_model.add_child(player_tail)
	var tail_pts := [Vector3(0.0, 0.0, -0.10), Vector3(0.0, 0.06, -0.26), Vector3(0.0, 0.20, -0.38), Vector3(0.0, 0.36, -0.42), Vector3(0.0, 0.48, -0.38)]
	var tail_rs := [0.085, 0.080, 0.072, 0.062, 0.050]
	for i in range(tail_pts.size()):
		var seg_mat: Material = cream if i == tail_pts.size() - 1 else fur
		player_tail.add_child(_sphere(tail_rs[i], seg_mat, tail_pts[i], 12, 6))

	# head
	player_head = Node3D.new()
	player_head.name = "Head"
	player_head.position = Vector3(0.0, 1.02, 0.03)
	player_model.add_child(player_head)
	var head_mesh := _sphere(0.315, fur, Vector3.ZERO, 22, 11)
	head_mesh.scale = Vector3(1.0, 0.95, 0.96)
	player_head.add_child(head_mesh)
	# forehead stripes
	player_head.add_child(_box(Vector3(0.05, 0.015, 0.15), fur_dark, Vector3(-0.075, 0.285, 0.06)))
	player_head.add_child(_box(Vector3(0.05, 0.015, 0.17), fur_dark, Vector3(0.0, 0.295, 0.06)))
	player_head.add_child(_box(Vector3(0.05, 0.015, 0.15), fur_dark, Vector3(0.075, 0.285, 0.06)))
	# ears (pivot groups so they can twitch)
	player_ear_l = Node3D.new()
	player_ear_l.position = Vector3(-0.19, 0.25, 0.0)
	player_ear_l.rotation = Vector3(0.0, 0.0, 0.34)
	player_head.add_child(player_ear_l)
	var el := _cone(0.105, 0.20, fur, Vector3(0.0, 0.07, 0.0), 14)
	el.scale = Vector3(1.0, 1.0, 0.55)
	player_ear_l.add_child(el)
	var el_in := _cone(0.058, 0.12, pink, Vector3(0.0, 0.055, 0.03), 12)
	el_in.scale = Vector3(1.0, 1.0, 0.45)
	player_ear_l.add_child(el_in)
	player_ear_r = Node3D.new()
	player_ear_r.position = Vector3(0.19, 0.25, 0.0)
	player_ear_r.rotation = Vector3(0.0, 0.0, -0.34)
	player_head.add_child(player_ear_r)
	var er := _cone(0.105, 0.20, fur, Vector3(0.0, 0.07, 0.0), 14)
	er.scale = Vector3(1.0, 1.0, 0.55)
	player_ear_r.add_child(er)
	var er_in := _cone(0.058, 0.12, pink, Vector3(0.0, 0.055, 0.03), 12)
	er_in.scale = Vector3(1.0, 1.0, 0.45)
	player_ear_r.add_child(er_in)
	# muzzle + cheeks
	var muzzle := _sphere(0.175, cream, Vector3(0.0, -0.075, 0.235), 16, 8)
	muzzle.scale = Vector3(1.05, 0.78, 0.72)
	player_head.add_child(muzzle)
	player_head.add_child(_sphere(0.036, pink, Vector3(0.0, -0.03, 0.365), 10, 5))
	# cheeks blush
	var bl := _sphere(0.065, pink, Vector3(-0.205, -0.04, 0.215), 10, 5)
	bl.scale = Vector3(1.0, 0.65, 0.4)
	player_head.add_child(bl)
	var br := _sphere(0.065, pink, Vector3(0.205, -0.04, 0.215), 10, 5)
	br.scale = Vector3(1.0, 0.65, 0.4)
	player_head.add_child(br)
	# eyes
	for sx in [-1.0, 1.0]:
		var eye := _sphere(0.060, ink, Vector3(0.122 * sx, 0.055, 0.262), 12, 6)
		eye.scale = Vector3(1.0, 1.12, 0.62)
		player_head.add_child(eye)
		player_head.add_child(_sphere(0.021, white, Vector3(0.104 * sx, 0.082, 0.300), 8, 4))
		player_head.add_child(_sphere(0.010, white, Vector3(0.138 * sx, 0.038, 0.302), 8, 4))
	# round gold glasses
	for sx in [-1.0, 1.0]:
		var rim := _torus(0.072, 0.090, gold, Vector3(0.122 * sx, 0.055, 0.305))
		rim.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		player_head.add_child(rim)
	player_head.add_child(_box(Vector3(0.085, 0.016, 0.016), gold, Vector3(0.0, 0.062, 0.315)))
	# whiskers
	for sx in [-1.0, 1.0]:
		for k in range(2):
			var wh := _box(Vector3(0.19, 0.010, 0.010), white, Vector3((0.24 + 0.0) * sx, -0.065 - k * 0.045, 0.27))
			wh.rotation = Vector3(0.0, 0.35 * sx, 0.10 * sx * (1.0 if k == 0 else -1.0))
			player_head.add_child(wh)

	# scholar cap (flat mortarboard-style with gold band + feather quill)
	var cap := Node3D.new()
	cap.name = "Cap"
	cap.position = Vector3(0.0, 0.29, -0.025)
	cap.rotation = Vector3(-0.10, 0.0, -0.09)
	player_head.add_child(cap)
	var cap_brim := _cyl(0.335, 0.335, 0.028, cap_mat, Vector3(0.0, 0.0, 0.0), 24)
	cap.add_child(cap_brim)
	var cap_brim_rim := _torus(0.315, 0.345, gold, Vector3(0.0, 0.0, 0.0))
	cap.add_child(cap_brim_rim)
	var cap_crown := _cyl(0.18, 0.205, 0.16, cap_mat, Vector3(0.0, 0.09, 0.0), 16)
	cap.add_child(cap_crown)
	cap.add_child(_torus(0.185, 0.215, gold, Vector3(0.0, 0.03, 0.0)))
	cap.add_child(_sphere(0.035, gold, Vector3(0.0, 0.185, 0.0), 10, 5))
	# feather quill tucked in the cap
	var qf := Node3D.new()
	qf.position = Vector3(0.18, 0.13, -0.05)
	qf.rotation = Vector3(0.1, 0.0, -0.62)
	cap.add_child(qf)
	var feather := _box(Vector3(0.055, 0.34, 0.014), quill, Vector3(0.0, 0.14, 0.0))
	qf.add_child(feather)
	qf.add_child(_box(Vector3(0.030, 0.20, 0.020), gold, Vector3(0.0, 0.05, 0.004)))
	qf.add_child(_cyl(0.010, 0.010, 0.18, gold, Vector3(0.0, -0.05, 0.0), 8))

	# satchel with a tiny scroll on the back
	var satchel := _sphere(0.13, _mat(Color("#6d4a2c"), 0.75), Vector3(-0.23, 0.44, -0.12), 12, 6)
	satchel.scale = Vector3(0.85, 0.95, 0.65)
	player_model.add_child(satchel)
	var scroll := _cyl(0.035, 0.035, 0.20, cream, Vector3(-0.28, 0.57, -0.12), 10)
	scroll.rotation = Vector3(0.0, 0.0, 0.35)
	player_model.add_child(scroll)

# ============================================================ build: NPCs
func _fur_palette(avatar: String) -> Dictionary:
	match avatar:
		"npc_historian":
			return {"fur": Color("#f3e3c6"), "dark": Color("#c9ab80"), "muzzle": Color("#fff7ea"), "ear": Color("#f2b8b2")}
		"npc_mod":
			return {"fur": Color("#9aa6b8"), "dark": Color("#687383"), "muzzle": Color("#eef2f7"), "ear": Color("#e7b4b8")}
		"npc_everyday":
			return {"fur": Color("#f5efe6"), "dark": Color("#d98a4a"), "muzzle": Color("#fffaf2"), "ear": Color("#f2b2aa")}
		"npc_teacher":
			return {"fur": Color("#d9bb8f"), "dark": Color("#6a4b33"), "muzzle": Color("#fff1da"), "ear": Color("#d99c95")}
		"npc_memeuser":
			return {"fur": Color("#333744"), "dark": Color("#1c1f28"), "muzzle": Color("#cfd6e2"), "ear": Color("#e59aa2")}
	return {"fur": Color("#e8894a"), "dark": Color("#c96b34"), "muzzle": Color("#ffe8c8"), "ear": Color("#ef9a9a")}

func _build_npcs() -> void:
	npc_data.clear()
	npc_by_id.clear()
	for n in DataStore.crpg_npcs():
		var p = n.get("pos", [0.0, 0.0])
		var copy: Dictionary = n.duplicate(true)
		var p2 := Vector2(float(p[0]), float(p[1]))
		copy["pos"] = Vector3(p2.x, _ground_y(p2), p2.y)
		npc_data.append(copy)
		npc_by_id[str(copy["id"])] = copy
	for i in range(npc_data.size()):
		_build_one_npc(npc_data[i], i)

func _build_one_npc(n: Dictionary, idx: int) -> void:
	var id: String = str(n["id"])
	var col := Color(str(n.get("color", "#ff8a3d")))
	var pos: Vector3 = n["pos"]
	var avatar: String = str(n.get("avatar", "npc_historian"))
	var pal: Dictionary = _fur_palette(avatar)
	var root := Node3D.new()
	root.name = "NPC_" + id
	root.position = pos
	# face the centre of the plaza
	root.rotation = Vector3(0.0, atan2(-pos.x, -pos.z), 0.0)
	world_root.add_child(root)

	# pedestal + glowing ring (ring stays horizontal in world space; root yaw doesn't matter for a circle)
	var stone := _mat(Color("#2c3242"), 0.85)
	var stone_top := _mat(Color("#3a4358"), 0.78)
	root.add_child(_cyl(0.47, 0.51, 0.10, stone, Vector3(0.0, 0.05, 0.0), 24))
	root.add_child(_cyl(0.42, 0.45, 0.035, stone_top, Vector3(0.0, 0.11, 0.0), 24))
	root.add_child(_torus(0.455, 0.49, _mat(Color("#c69b4c"), 0.35, 0.65), Vector3(0.0, 0.105, 0.0)))
	var ring_mat := _mat_glow(col, 1.6)
	var ring := _torus(0.52, 0.575, ring_mat, Vector3(0.0, 0.118, 0.0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	# a second thin inner ring
	var ring2 := _torus(0.34, 0.36, ring_mat, Vector3(0.0, 0.132, 0.0))
	ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring2)

	var vis := Node3D.new()
	vis.name = "Vis"
	vis.position = Vector3(0.0, 0.13, 0.0)
	root.add_child(vis)

	var fur := _mat(pal["fur"], 0.84)
	var fur_dark := _mat(pal["dark"], 0.84)
	var muzzle_m := _mat(pal["muzzle"], 0.86)
	var ear_in := _mat(pal["ear"], 0.78)
	var ink := _mat(Color("#15161c"), 0.32)
	var white := _mat(Color("#fff9f0"), 0.55)
	var pink := _mat(Color("#e98f93"), 0.72)
	var gold := _mat(Color("#e2ae52"), 0.32, 0.65)
	var robe_col: Color = col.lerp(Color("#141a2a"), 0.52)
	robe_col = Color(clampf(robe_col.r, 0.08, 0.75), clampf(robe_col.g, 0.08, 0.75), clampf(robe_col.b, 0.08, 0.75), 1.0)
	var robe := _mat(robe_col, 0.78)
	var robe_trim := _mat(col.lerp(Color("#f4d08a"), 0.45), 0.55)

	# robe body
	var body := _cyl(0.185, 0.36, 0.60, robe, Vector3(0.0, 0.36, 0.0), 20)
	vis.add_child(body)
	vis.add_child(_torus(0.345, 0.385, robe_trim, Vector3(0.0, 0.09, 0.0)))
	vis.add_child(_torus(0.205, 0.245, robe_trim, Vector3(0.0, 0.43, 0.0)))
	# arms
	vis.add_child(_sphere(0.095, robe, Vector3(-0.26, 0.46, 0.10), 12, 6))
	vis.add_child(_sphere(0.095, robe, Vector3(0.26, 0.46, 0.10), 12, 6))
	vis.add_child(_sphere(0.075, fur, Vector3(-0.29, 0.37, 0.18), 10, 5))
	vis.add_child(_sphere(0.075, fur, Vector3(0.29, 0.37, 0.18), 10, 5))

	# head
	var head_pos := Vector3(0.0, 0.86, 0.02)
	var head := _sphere(0.255, fur, head_pos, 20, 10)
	head.scale = Vector3(1.0, 0.95, 0.96)
	vis.add_child(head)
	# ears
	for sx in [-1.0, 1.0]:
		var ear := _cone(0.088, 0.17, fur, head_pos + Vector3(0.155 * sx, 0.215, -0.01), 12)
		ear.rotation = Vector3(0.0, 0.0, -0.30 * sx)
		ear.scale = Vector3(1.0, 1.0, 0.55)
		vis.add_child(ear)
		var ear_i := _cone(0.048, 0.10, ear_in, head_pos + Vector3(0.152 * sx, 0.20, 0.02), 10)
		ear_i.rotation = Vector3(0.0, 0.0, -0.30 * sx)
		ear_i.scale = Vector3(1.0, 1.0, 0.45)
		vis.add_child(ear_i)
	# muzzle
	var mz := _sphere(0.145, muzzle_m, head_pos + Vector3(0.0, -0.06, 0.19), 14, 7)
	mz.scale = Vector3(1.02, 0.78, 0.72)
	vis.add_child(mz)
	vis.add_child(_sphere(0.028, pink, head_pos + Vector3(0.0, -0.022, 0.305), 8, 4))
	# eyes
	for sx in [-1.0, 1.0]:
		var eye := _sphere(0.048, ink, head_pos + Vector3(0.098 * sx, 0.045, 0.212), 10, 5)
		eye.scale = Vector3(1.0, 1.12, 0.62)
		vis.add_child(eye)
		vis.add_child(_sphere(0.016, white, head_pos + Vector3(0.083 * sx, 0.067, 0.242), 8, 4))
		var cheek := _sphere(0.052, pink, head_pos + Vector3(0.168 * sx, -0.035, 0.172), 10, 5)
		cheek.scale = Vector3(1.0, 0.62, 0.4)
		vis.add_child(cheek)
	# whiskers
	for sx in [-1.0, 1.0]:
		for k in range(2):
			var wh := _box(Vector3(0.16, 0.009, 0.009), white, head_pos + Vector3(0.20 * sx, -0.055 - k * 0.038, 0.215))
			wh.rotation = Vector3(0.0, 0.35 * sx, 0.10 * sx * (1.0 if k == 0 else -1.0))
			vis.add_child(wh)

	# per-NPC outfit + floating prop
	var extra := Node3D.new()
	extra.name = "Extra"
	vis.add_child(extra)
	var prop: String = str(n.get("prop", "book"))
	match prop:
		"book":
			# scholar flat hat
			vis.add_child(_cyl(0.30, 0.30, 0.026, _mat(Color("#243457"), 0.7), head_pos + Vector3(0.0, 0.225, -0.01), 22))
			vis.add_child(_torus(0.285, 0.312, gold, head_pos + Vector3(0.0, 0.225, -0.01)))
			vis.add_child(_cyl(0.155, 0.175, 0.14, _mat(Color("#243457"), 0.7), head_pos + Vector3(0.0, 0.30, -0.01), 16))
			vis.add_child(_torus(0.16, 0.188, gold, head_pos + Vector3(0.0, 0.245, -0.01)))
			# floating book
			extra.position = Vector3(0.46, 0.92, 0.16)
			var book := _box(Vector3(0.28, 0.06, 0.21), _mat(Color("#3d6fc4"), 0.5), Vector3.ZERO)
			book.rotation = Vector3(0.18, 0.25, -0.12)
			extra.add_child(book)
			var pages := _box(Vector3(0.25, 0.046, 0.185), _mat(Color("#fff2d8"), 0.8), Vector3(0.0, -0.008, 0.012))
			pages.rotation = Vector3(0.18, 0.25, -0.12)
			extra.add_child(pages)
			var mark := _box(Vector3(0.03, 0.07, 0.02), _mat(Color("#e04f4f"), 0.6), Vector3(0.11, 0.0, -0.17))
			mark.rotation = Vector3(0.18, 0.25, -0.12)
			extra.add_child(mark)
		"gavel":
			# blue stole + medallion
			var stole := _box(Vector3(0.13, 0.46, 0.035), _mat(Color("#2f5fb8"), 0.72), Vector3(0.0, 0.35, 0.225))
			stole.rotation = Vector3(-0.30, 0.0, 0.0)
			vis.add_child(stole)
			vis.add_child(_torus(0.13, 0.16, gold, Vector3(0.0, 0.53, 0.245)))
			var med := _box(Vector3(0.10, 0.10, 0.03), gold, Vector3(0.0, 0.43, 0.26))
			med.rotation = Vector3(0.0, 0.0, PI * 0.25)
			vis.add_child(med)
			# floating gavel
			extra.position = Vector3(0.48, 0.95, 0.18)
			var handle := _cyl(0.026, 0.030, 0.36, _mat(Color("#8a5a2c"), 0.62), Vector3(0.0, 0.0, 0.0), 10)
			handle.rotation = Vector3(0.0, 0.0, 0.55)
			extra.add_child(handle)
			var head_b := _box(Vector3(0.17, 0.11, 0.11), _mat(Color("#c99b52"), 0.38, 0.5), Vector3(0.115, 0.155, 0.0))
			head_b.rotation = Vector3(0.0, 0.0, 0.55)
			extra.add_child(head_b)
		"quill":
			# judge wig: fluffy white lobes around the head
			var wig := _mat(Color("#f4efe4"), 0.85)
			vis.add_child(_sphere(0.16, wig, head_pos + Vector3(-0.225, 0.03, -0.06), 12, 6))
			vis.add_child(_sphere(0.16, wig, head_pos + Vector3(0.225, 0.03, -0.06), 12, 6))
			vis.add_child(_sphere(0.17, wig, head_pos + Vector3(0.0, 0.20, -0.06), 12, 6))
			vis.add_child(_sphere(0.13, wig, head_pos + Vector3(-0.14, 0.17, 0.02), 12, 6))
			vis.add_child(_sphere(0.13, wig, head_pos + Vector3(0.14, 0.17, 0.02), 12, 6))
			# big floating quill
			extra.position = Vector3(0.50, 0.92, 0.18)
			extra.rotation = Vector3(0.0, 0.0, -0.35)
			extra.add_child(_box(Vector3(0.07, 0.42, 0.016), _mat(Color("#fff4df"), 0.6), Vector3(0.0, 0.12, 0.0)))
			extra.add_child(_box(Vector3(0.036, 0.24, 0.022), gold, Vector3(0.0, 0.02, 0.006)))
			extra.add_child(_cyl(0.012, 0.016, 0.22, _mat(Color("#d9b98a"), 0.6), Vector3(0.0, -0.16, 0.0), 8))
		"blocks":
			# mortarboard + round glasses
			vis.add_child(_cyl(0.29, 0.29, 0.028, _mat(Color("#2a2f44"), 0.66), head_pos + Vector3(0.0, 0.235, 0.0), 22))
			var top := _box(Vector3(0.34, 0.03, 0.34), _mat(Color("#2a2f44"), 0.66), head_pos + Vector3(0.0, 0.252, 0.0))
			top.rotation = Vector3(0.0, PI * 0.25, 0.0)
			vis.add_child(top)
			vis.add_child(_sphere(0.03, gold, head_pos + Vector3(0.0, 0.285, 0.0), 8, 4))
			for sx in [-1.0, 1.0]:
				var rim := _torus(0.058, 0.075, gold, head_pos + Vector3(0.098 * sx, 0.045, 0.252))
				rim.rotation = Vector3(PI * 0.5, 0.0, 0.0)
				vis.add_child(rim)
			# floating letter blocks
			extra.position = Vector3(0.47, 0.90, 0.16)
			var b1 := _box(Vector3(0.125, 0.125, 0.125), _mat(Color("#e0564f"), 0.6), Vector3(-0.06, 0.02, 0.0))
			b1.rotation = Vector3(0.2, 0.4, 0.1)
			extra.add_child(b1)
			var b2 := _box(Vector3(0.115, 0.115, 0.115), _mat(Color("#3d8fd6"), 0.6), Vector3(0.10, -0.03, 0.03))
			b2.rotation = Vector3(-0.15, 0.5, -0.1)
			extra.add_child(b2)
			extra.add_child(_box(Vector3(0.065, 0.065, 0.132), _mat(Color("#ffcf6a"), 0.6), Vector3(0.02, 0.115, -0.01)))
		"controller":
			# backwards cap
			vis.add_child(_cyl(0.24, 0.265, 0.11, _mat(Color("#c0392b"), 0.68), head_pos + Vector3(0.0, 0.21, -0.01), 20))
			vis.add_child(_torus(0.24, 0.275, gold, head_pos + Vector3(0.0, 0.165, -0.01)))
			var brim := _cyl(0.17, 0.17, 0.022, _mat(Color("#c0392b"), 0.68), head_pos + Vector3(0.0, 0.165, -0.25), 16)
			brim.scale = Vector3(1.0, 1.0, 0.8)
			vis.add_child(brim)
			# headphones
			vis.add_child(_torus(0.255, 0.295, _mat(Color("#232733"), 0.6), head_pos + Vector3(0.0, 0.075, -0.01)))
			vis.add_child(_sphere(0.085, _mat(Color("#e0564f"), 0.55), head_pos + Vector3(-0.27, 0.03, 0.0), 12, 6))
			vis.add_child(_sphere(0.085, _mat(Color("#e0564f"), 0.55), head_pos + Vector3(0.27, 0.03, 0.0), 12, 6))
			# floating gamepad
			extra.position = Vector3(0.48, 0.90, 0.18)
			extra.add_child(_box(Vector3(0.27, 0.075, 0.15), _mat(Color("#2a2e3c"), 0.55), Vector3.ZERO))
			extra.add_child(_sphere(0.072, _mat(Color("#2a2e3c"), 0.55), Vector3(-0.15, -0.02, 0.0), 10, 5))
			extra.add_child(_sphere(0.072, _mat(Color("#2a2e3c"), 0.55), Vector3(0.15, -0.02, 0.0), 10, 5))
			extra.add_child(_sphere(0.022, _mat(Color("#ffd15a"), 0.5), Vector3(0.075, 0.045, 0.03), 8, 4))
			extra.add_child(_sphere(0.022, _mat(Color("#6bd0ff"), 0.5), Vector3(-0.075, 0.045, 0.03), 8, 4))
			extra.add_child(_sphere(0.020, _mat(Color("#ff6b6b"), 0.5), Vector3(0.035, 0.045, 0.045), 8, 4))
		_:
			pass

	# floating nameplate
	var lbl := Label3D.new()
	lbl.text = str(n.get("full_name", n.get("name", "")))
	lbl.font = KQUi.font_bold()
	lbl.font_size = 42
	lbl.pixel_size = 0.0038
	lbl.outline_size = 12
	lbl.outline_modulate = Color(0.02, 0.03, 0.05, 0.95)
	lbl.modulate = Color(1.0, 0.95, 0.86, 1.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.shaded = false
	lbl.double_sided = true
	lbl.fixed_size = false
	lbl.position = Vector3(0.0, 1.62, 0.0)
	lbl.render_priority = 5
	root.add_child(lbl)

	# floating quest marker (octahedron look via 4x2 sphere) + big "!" glyph so it reads from the iso camera
	var marker_mat := _mat_glow(col, 2.4)
	var mk := _sphere(0.14, marker_mat, Vector3.ZERO, 4, 2)
	mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mk.scale = Vector3(0.9, 1.45, 0.9)
	var mk_pivot := Node3D.new()
	mk_pivot.name = "MarkerPivot"
	mk_pivot.position = Vector3(0.0, 1.96, 0.0)
	root.add_child(mk_pivot)
	mk.position = Vector3.ZERO
	mk_pivot.add_child(mk)
	var glyph := Label3D.new()
	glyph.name = "MarkerGlyph"
	glyph.text = "!"
	glyph.font = KQUi.font_bold()
	glyph.font_size = 96
	glyph.pixel_size = 0.0046
	glyph.outline_size = 20
	glyph.outline_modulate = Color(0.05, 0.03, 0.01, 0.96)
	glyph.modulate = GOLD
	glyph.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glyph.no_depth_test = true
	glyph.shaded = false
	glyph.double_sided = true
	glyph.fixed_size = false
	glyph.position = Vector3(0.0, 2.34, 0.0)
	glyph.render_priority = 8
	glyph.outline_render_priority = 7
	root.add_child(glyph)

	npc_nodes[id] = {
		"root": root,
		"vis": vis,
		"extra": extra,
		"marker": mk_pivot,
		"marker_glyph": glyph,
		"marker_mat": marker_mat,
		"ring_mat": ring_mat,
		"label": lbl,
		"phase": float(idx) * 1.37 + 0.4,
		"prop": prop,
		"color": col,
		"extra_base_y": extra.position.y,
	}

# ============================================================ build: collectible pages
func _build_pickups() -> void:
	pickups.clear()
	var arr: Array = DataStore.crpg_world().get("pickups", [])
	for i in range(arr.size()):
		var pk: Dictionary = arr[i].duplicate(true)
		var p = pk.get("pos", [0.0, 0.0])
		var p2 := Vector2(float(p[0]), float(p[1]))
		var gpos := Vector3(p2.x, _ground_y(p2), p2.y)
		pk["pos"] = gpos
		pk["phase"] = float(i) * 1.6 + 0.3
		pk["taken"] = false
		var root := Node3D.new()
		root.name = "Pickup_" + str(pk["id"])
		root.position = gpos
		world_root.add_child(root)

		var gring_mat := _mat_glow(GOLD, 1.7)
		var gr := _torus(0.26, 0.30, gring_mat, Vector3(0.0, 0.03, 0.0))
		gr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gr)
		var gr2 := _torus(0.10, 0.12, gring_mat, Vector3(0.0, 0.032, 0.0))
		gr2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gr2)

		var vis := Node3D.new()
		vis.name = "Vis"
		vis.position = Vector3(0.0, 0.56, 0.0)
		root.add_child(vis)
		var parch := _mat(Color("#f5e2b8"), 0.82)
		var parch2 := _mat(Color("#d9be8a"), 0.85)
		var roll := _cyl(0.068, 0.068, 0.40, parch, Vector3.ZERO, 14)
		roll.rotation = Vector3(0.0, 0.0, PI * 0.5)
		vis.add_child(roll)
		var band := _torus(0.070, 0.088, _mat(Color("#e2ae52"), 0.35, 0.6), Vector3(0.0, 0.0, 0.0))
		band.rotation = Vector3(0.0, 0.0, PI * 0.5)
		vis.add_child(band)
		var left_end := _cyl(0.072, 0.072, 0.02, parch2, Vector3(-0.20, 0.0, 0.0), 14)
		left_end.rotation = Vector3(0.0, 0.0, PI * 0.5)
		vis.add_child(left_end)
		var one_end := _cyl(0.072, 0.072, 0.02, parch2, Vector3(0.20, 0.0, 0.0), 14)
		one_end.rotation = Vector3(0.0, 0.0, PI * 0.5)
		vis.add_child(one_end)
		# little star gem above the scroll
		var star_mat := _mat_glow(GOLD, 2.6)
		var star := _sphere(0.055, star_mat, Vector3(0.0, 0.28, 0.0), 4, 2)
		star.scale = Vector3(0.75, 1.3, 0.75)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vis.add_child(star)
		# warm local light
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.82, 0.52)
		light.light_energy = 0.85
		light.omni_range = 1.8
		light.position = Vector3(0.0, 0.50, 0.0)
		light.shadow_enabled = false
		root.add_child(light)

		pk["node"] = root
		pk["vis"] = vis
		pk["ring_mat"] = gring_mat
		pk["light"] = light
		pickups.append(pk)