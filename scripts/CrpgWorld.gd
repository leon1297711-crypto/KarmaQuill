extends Node3D
class_name KQCrpgWorld
## CRPG layer for Karma & Quill: isometric Crossroads plaza with a click-to-move
## scholar-cat player, five NPC gatekeepers, collectible pages and floating markers.
## Lives next to Scene3D; built fully from primitive meshes at runtime (no extra import cost).

signal npc_interact_requested(id: String)
signal pickup_reached(id: String)
signal hotspot_reached(id: String)
signal ground_clicked(pos: Vector3)
signal hover_changed(id: String, screen_pos: Vector2, kind: String)
signal hover_cleared()

const CYAN: Color = Color("#66d7ff")
const GOLD: Color = Color("#ffc857")
const GREEN: Color = Color("#5fe0a5")
const BLUE: Color = Color("#7fb4ff")
const GRAY: Color = Color("#8a93a6")
const RUST: Color = Color("#e0704a")
const SCHOLARS_MODEL_PATH := "res://assets/models/scholars_painted.glb"
const SCHOLAR_SCALE := 0.98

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
var hotspots: Array = []         # 15 clue hotspots: 5 npc (dialogue) + 5 spot + 5 thread (world objects)
var hotspot_by_id: Dictionary = {}
var hotspot_states: Dictionary = {}   # clue_id -> available/failed/found/resolved/locked
var pending_hotspot: String = ""

var walk_radius: float = 5.30
var speed: float = 3.55
var interact_radius: float = 1.65
var npc_screen_radius: float = 84.0
var pickup_screen_radius: float = 56.0
var hotspot_screen_radius: float = 62.0
var hotspot_screen_radius_base: float = 62.0
var hotspot_radius_pct: int = 0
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
var _scholars_scene: PackedScene = null
var nameplate_layer: CanvasLayer = null
var nameplate_root: Control = null
var nameplates_enabled: bool = true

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
	nameplates_enabled = true
	if nameplate_root != null:
		nameplate_root.visible = true
	has_target = false
	pending_npc = ""
	pending_pickup = ""
	pending_hotspot = ""
	_hide_marker()
	if player != null:
		player.position = spawn_pos
		player.rotation = Vector3(0.0, PI, 0.0)
	facing_dir = Vector2(0.0, -1.0)
	_clear_hover()

func exit() -> void:
	active = false
	visible = false
	if nameplate_root != null:
		nameplate_root.visible = false
	_clear_hover()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func set_nameplates_visible(v: bool) -> void:
	nameplates_enabled = v
	if nameplate_root != null:
		nameplate_root.visible = v and active and visible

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

func set_hotspot_states(states: Dictionary) -> void:
	hotspot_states = states.duplicate()
	for id in hotspot_by_id.keys():
		_apply_hotspot_state(str(id), str(hotspot_states.get(id, "available")))

func hotspot_state(id: String) -> String:
	return str(hotspot_states.get(id, "available"))

func _apply_hotspot_state(id: String, state: String) -> void:
	var rec: Dictionary = hotspot_by_id.get(id, {})
	if rec.is_empty() or not bool(rec.get("world_obj", false)):
		return
	var base: Color = rec.get("color", GOLD)
	var col: Color = base
	var energy: float = 2.2
	match state:
		"found", "resolved":
			col = GREEN
			energy = 1.6
		"failed":
			col = RUST
			energy = 2.0
		"locked":
			col = Color("#6f7580")
			energy = 0.55
	var gm: StandardMaterial3D = rec.get("gem_mat")
	if gm != null:
		gm.albedo_color = Color(col.r * 0.32, col.g * 0.32, col.b * 0.32, 1.0)
		gm.emission = col
		gm.emission_energy_multiplier = energy
	var rm: StandardMaterial3D = rec.get("ring_mat")
	if rm != null:
		rm.albedo_color = Color(col.r * 0.32, col.g * 0.32, col.b * 0.32, 1.0)
		rm.emission = col
		rm.emission_energy_multiplier = energy * 0.8
	var lt: OmniLight3D = rec.get("light")
	if lt != null:
		lt.light_color = col
		lt.light_energy = 0.85 if state == "available" or state == "failed" else (0.55 if state == "found" or state == "resolved" else 0.18)

func _npc_state_caption(state: String) -> String:
	match state:
		"locked":
			return "Locked"
		"active":
			return "In progress"
		"ready":
			return "Reward ready"
		"claimed":
			return "Completed"
	return "Talk"


func _npc_state_caption_color(state: String) -> Color:
	match state:
		"locked":
			return Color("#9aa5b2")
		"active":
			return Color("#cfe0ff")
		"ready":
			return Color("#ffe4a3")
		"claimed":
			return Color("#bfe6cf")
	return Color("#ffd9a0")


func _apply_npc_state(id: String, state: String) -> void:
	if not npc_nodes.has(id):
		return
	var rec: Dictionary = npc_nodes[id]
	var mat: StandardMaterial3D = rec["marker_mat"]
	var ring: StandardMaterial3D = rec["ring_mat"]
	var n_col: Color = rec.get("color", GOLD)
	var marker: Node3D = rec["marker"]
	var gl: Node3D = rec.get("marker_glyph")
	var gl_mat: StandardMaterial3D = rec.get("marker_glyph_mat")
	var badge: MeshInstance3D = rec.get("marker_badge")
	var badge_mat: StandardMaterial3D = rec.get("marker_badge_mat")
	var halo: MeshInstance3D = rec.get("marker_halo")
	var halo_mat: StandardMaterial3D = rec.get("marker_halo_mat")
	var label3d: Label3D = rec.get("label")
	if label3d != null:
		label3d.modulate = Color(1.0, 0.95, 0.86, 1.0)
	var st_lbl: Label = rec.get("ui_state_lbl")
	if st_lbl != null:
		st_lbl.text = _npc_state_caption(state)
		st_lbl.add_theme_color_override("font_color", _npc_state_caption_color(state))
	var gl_col := GOLD
	var badge_col := Color("#141b18")
	match state:
		"locked":
			marker.visible = false
			if gl != null:
				gl.visible = false
			ring.albedo_color = Color(0.20, 0.22, 0.28, 1.0)
			ring.emission = Color(0.0, 0.0, 0.0)
			ring.emission_energy_multiplier = 0.0
			rec["label"].modulate = Color(0.62, 0.66, 0.74, 0.80)
		"available":
			marker.visible = true
			if gl != null:
				gl.visible = true
			gl_col = GOLD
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
			gl_col = BLUE.lerp(Color.WHITE, 0.25)
			badge_col = Color("#0e1722")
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
			gl_col = GOLD
			badge_col = Color("#251a0a")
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
				gl.visible = false
			badge_col = Color("#0e2119")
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
	if gl_mat != null:
		gl_mat.albedo_color = gl_col
		gl_mat.emission = gl_col
	if badge != null:
		badge.visible = state != "locked"
	if badge_mat != null:
		badge_mat.albedo_color = badge_col
	if halo != null and halo_mat != null:
		halo.visible = state != "locked"
		var hc: Color = n_col.lerp(GOLD, 0.5)
		var he: float = 1.5
		match state:
			"available":
				hc = n_col.lerp(GOLD, 0.55)
				he = 1.6
			"active":
				hc = BLUE
				he = 1.5
			"ready":
				hc = GOLD
				he = 2.4
			"claimed":
				hc = GREEN
				he = 0.9
		halo_mat.albedo_color = Color(hc.r * 0.45, hc.g * 0.45, hc.b * 0.45, 1.0)
		halo_mat.emission = hc
		halo_mat.emission_energy_multiplier = he

# ============================================================ public controls
func move_to_world(p: Vector2) -> void:
	if not _built:
		return
	var q: Vector2 = _clamp_walk(p)
	_set_target(Vector3(q.x, _ground_y(q), q.y), CYAN)
	pending_npc = ""
	pending_pickup = ""
	pending_hotspot = ""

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
		pending_hotspot = ""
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
	pending_hotspot = ""
	_set_target(Vector3(stand.x, _ground_y(stand), stand.y), GOLD)
	_spawn_marker(target, GOLD)

func walk_to_hotspot(id: String, immediate: bool = false) -> void:
	if not _built or not hotspot_by_id.has(id):
		return
	var rec: Dictionary = hotspot_by_id[id]
	if not bool(rec.get("world_obj", false)):
		return
	var hp: Vector3 = rec["pos"]
	var pp: Vector3 = player.position if player != null else spawn_pos
	var dist: float = Vector2(hp.x - pp.x, hp.z - pp.z).length()
	if immediate or dist <= 1.20:
		has_target = false
		pending_npc = ""
		pending_pickup = ""
		pending_hotspot = ""
		_hide_marker()
		var d0 := Vector2(hp.x - pp.x, hp.z - pp.z)
		if d0.length() > 0.01:
			facing_dir = d0.normalized()
		hotspot_reached.emit(id)
		return
	var away: Vector2 = Vector2(pp.x - hp.x, pp.z - hp.z)
	if away.length() < 0.05:
		away = Vector2(0.0, 1.0)
	away = away.normalized()
	var stand: Vector2 = _clamp_walk(Vector2(hp.x + away.x * 0.86, hp.z + away.y * 0.86))
	pending_npc = ""
	pending_pickup = ""
	pending_hotspot = id
	_set_target(Vector3(stand.x, _ground_y(stand), stand.y), GOLD)
	_spawn_marker(target, GOLD)

func warp_to_hotspot(id: String, dist: float = 0.86) -> void:
	if not _built or not hotspot_by_id.has(id):
		return
	var rec: Dictionary = hotspot_by_id[id]
	if not bool(rec.get("world_obj", false)):
		return
	var hp: Vector3 = rec["pos"]
	var q: Vector2 = _clamp_walk(Vector2(hp.x, hp.z + dist))
	player.position = Vector3(q.x, _ground_y(q), q.y)
	player.rotation = Vector3(0.0, PI, 0.0)
	facing_dir = Vector2(0.0, -1.0)
	has_target = false
	pending_npc = ""
	pending_pickup = ""
	pending_hotspot = ""
	_hide_marker()

func get_hotspot_xz(id: String) -> Vector2:
	if hotspot_by_id.has(id):
		var p: Vector3 = hotspot_by_id[id]["pos"]
		return Vector2(p.x, p.z)
	return Vector2.ZERO

func get_world_hotspots() -> Array:
	var out: Array = []
	for h in hotspots:
		if bool(h.get("world_obj", false)):
			out.append(h)
	return out

func warp_to(pos2: Vector2) -> void:
	if player == null:
		return
	var q: Vector2 = _clamp_walk(pos2)
	player.position = Vector3(q.x, _ground_y(q), q.y)
	has_target = false
	pending_npc = ""
	pending_pickup = ""
	pending_hotspot = ""
	_hide_marker()

func stop() -> void:
	has_target = false
	pending_npc = ""
	pending_pickup = ""
	pending_hotspot = ""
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
	pending_pickup = ""
	pending_hotspot = ""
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
	elif pending_hotspot != "":
		var hid: String = pending_hotspot
		pending_hotspot = ""
		if hotspot_by_id.has(hid):
			var hp: Vector3 = hotspot_by_id[hid]["pos"]
			var dv: Vector2 = Vector2(hp.x - player.position.x, hp.z - player.position.z)
			if dv.length() <= 1.35:
				if dv.length() > 0.01:
					facing_dir = dv.normalized()
				hotspot_reached.emit(hid)
			else:
				walk_to_hotspot(hid)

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
					pending_hotspot = ""
					_set_target(Vector3(stand.x, _ground_y(stand), stand.y), GOLD)
					_spawn_marker(target, GOLD)
				get_viewport().set_input_as_handled()
				return
			elif kind == "hotspot":
				walk_to_hotspot(str(hit["id"]), false)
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
		pending_hotspot = ""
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
	# clue hotspots (R11): spot investigation + thread reading stand
	for h in hotspots:
		if not bool(h.get("world_obj", false)):
			continue
		var hp: Vector3 = h["pos"] + Vector3(0.0, 0.78, 0.0)
		if cam.is_position_behind(hp):
			continue
		var hs: Vector2 = cam.unproject_position(hp)
		var hd: float = hs.distance_to(sp)
		if hd <= hotspot_screen_radius and hd * 0.82 < best_d:
			best_d = hd * 0.82
			best = {"kind": "hotspot", "id": str(h["id"])}
	# npcs
	for n in npc_data:
		var id: String = str(n["id"])
		var wp2: Vector3 = n["pos"] + Vector3(0.0, 1.25, 0.0)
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
	_process_hotspots(delta)
	_process_ui_labels()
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
		vis.position.y = sin(_t * 1.7 + phase) * 0.018
		vis.rotation.y = sin(_t * 0.8 + phase) * 0.085
		var hd: Node3D = rec.get("head")
		if hd != null:
			hd.rotation.z = sin(_t * 1.15 + phase) * 0.04
			hd.rotation.y = sin(_t * 0.56 + phase) * 0.06
		var extra: Node3D = rec["extra"]
		if extra != null:
			extra.position.y = float(rec["extra_base_y"]) + sin(_t * 1.9 + phase * 1.4) * 0.055
			extra.rotation.y += delta * (0.55 if prop == "book" or prop == "quill" else 0.9)
		var marker: Node3D = rec["marker"]
		if marker != null:
			marker.position.y = float(rec.get("marker_base_y", 3.24)) + sin(_t * 2.3 + phase) * 0.08
			marker.rotation.y += delta * 1.7
			if st == "ready":
				var pul: float = 1.0 + 0.16 * sin(_t * 5.0 + phase)
				marker.scale = Vector3(pul, pul, pul)
			elif st == "available":
				marker.scale = Vector3.ONE
			elif st == "claimed":
				marker.scale = Vector3(0.72, 0.72, 0.72)
		var halo: MeshInstance3D = rec.get("marker_halo")
		if halo != null and halo.visible:
			halo.position.y = float(rec.get("marker_base_y", 3.24)) + sin(_t * 2.3 + phase) * 0.08
			halo.rotation.y += delta * (1.9 if st == "ready" else 1.15)
			var hsc: float = 1.0 + (0.10 if st == "ready" else 0.03) * sin(_t * (4.5 if st == "ready" else 2.2) + phase)
			halo.scale = Vector3(hsc, 1.0, hsc)
		if st == "ready":
			var rm: StandardMaterial3D = rec["ring_mat"]
			rm.emission_energy_multiplier = 2.4 + 0.9 * sin(_t * 4.0 + phase)
		if st == "claimed":
			rec["ring_mat"].emission_energy_multiplier = 0.8 + 0.2 * sin(_t * 2.0 + phase)

func _process_hotspots(delta: float) -> void:
	for h in hotspots:
		if not bool(h.get("world_obj", false)):
			continue
		var gem: Node3D = h.get("gem")
		if gem == null:
			continue
		var phase: float = float(h.get("phase", 0.0))
		gem.position.y = float(h.get("gem_base_y", 0.95)) + sin(_t * 2.1 + phase) * 0.06
		gem.rotation.y += delta * 1.35
		var st: String = str(hotspot_states.get(str(h["id"]), "available"))
		var gm: StandardMaterial3D = h.get("gem_mat")
		if gm != null:
			var pul: float = 0.5 + 0.5 * sin(_t * 3.0 + phase)
			var hovered: bool = (_hover_kind == "hotspot" and _hover_id == str(h["id"]))
			match st:
				"available":
					gm.emission_energy_multiplier = 2.0 + 0.7 * pul + (0.9 if hovered else 0.0)
				"failed":
					gm.emission_energy_multiplier = 1.5 + 0.5 * pul
				"found", "resolved":
					gm.emission_energy_multiplier = 1.2 + 0.3 * pul
				_:
					gm.emission_energy_multiplier = 0.45
		var lt: OmniLight3D = h.get("light")
		if lt != null and st == "available":
			lt.light_energy = 0.8 + 0.25 * sin(_t * 3.2 + phase)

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
	_build_nameplate_layer()
	_build_npcs()
	_build_pickups()
	_build_hotspots()

# ============================================================ build: 2D nameplates above the oil-paint filter
## Painterly post-process (CanvasLayer 0) smears small Label3D text. Nameplates are therefore
## drawn on a CanvasLayer(1) that sits above the filter but below the main UI CanvasLayer(1)
## (Scene3D -> CrpgWorld -> UI tree order), and projected from each NPC's head every frame.
func _build_nameplate_layer() -> void:
	if nameplate_layer != null:
		return
	nameplate_layer = CanvasLayer.new()
	nameplate_layer.name = "CrpgNameplateLayer"
	nameplate_layer.layer = 1
	add_child(nameplate_layer)
	nameplate_root = Control.new()
	nameplate_root.name = "CrpgNameplates"
	nameplate_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nameplate_layer.add_child(nameplate_root)
	nameplate_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process_ui_labels() -> void:
	if nameplate_root == null:
		return
	if not active or not visible or camera == null or not is_instance_valid(camera) or not nameplates_enabled:
		nameplate_root.visible = false
		return
	nameplate_root.visible = true
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	for id in npc_nodes.keys():
		var rec: Dictionary = npc_nodes[id]
		var plate: PanelContainer = rec.get("ui_plate")
		if plate == null:
			continue
		var root: Node3D = rec["root"]
		var wy: float = float(rec.get("label_world_y", 3.02))
		var wp: Vector3 = Vector3(root.position.x, root.position.y + wy, root.position.z)
		if camera.is_position_behind(wp):
			plate.visible = false
			continue
		var sp: Vector2 = camera.unproject_position(wp)
		if sp.x < -80.0 or sp.y < -20.0 or sp.x > vp_size.x + 80.0 or sp.y > vp_size.y + 20.0:
			plate.visible = false
			continue
		var ul: Label = rec.get("ui_label")
		var st: String = str(npc_states.get(id, "available"))
		var hovered: bool = (_hover_id == id)
		var font_col := Color("#f6ecd4")
		var border_col: Color = rec.get("color", GOLD)
		var bg_col := Color(0.062, 0.078, 0.072, 0.86)
		var pad := Vector2(18.0, 6.0)
		match st:
			"locked":
				font_col = Color("#9aa5b2")
				border_col = Color(0.45, 0.49, 0.53, 0.65)
				bg_col = Color(0.055, 0.065, 0.068, 0.74)
			"active":
				font_col = Color("#e4efff")
			"ready":
				font_col = Color("#ffe4a3")
				border_col = GOLD
				bg_col = Color(0.10, 0.082, 0.04, 0.90)
			"claimed":
				font_col = Color("#dfeee2")
				border_col = GREEN.lerp(border_col, 0.45)
		if hovered:
			font_col = Color("#fff6db")
			border_col = Color("#ffd37a")
			bg_col = Color(0.11, 0.09, 0.055, 0.94)
			pad = Vector2(22.0, 8.0)
		ul.add_theme_color_override("font_color", font_col)
		var sb: StyleBoxFlat = rec.get("ui_style")
		if sb != null:
			sb.bg_color = bg_col
			sb.border_color = border_col
		var st_lbl: Label = rec.get("ui_state_lbl")
		var st_min: Vector2 = st_lbl.get_minimum_size() if st_lbl != null else Vector2.ZERO
		var ul_min: Vector2 = ul.get_minimum_size()
		var psz: Vector2 = Vector2(maxf(ul_min.x, st_min.x), ul_min.y + st_min.y) + pad
		plate.size = psz
		plate.position = Vector2(sp.x - psz.x * 0.5, sp.y - psz.y)
		plate.visible = true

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

# ============================================================ build: painted scholar actors (R08)
func _load_scholars_scene() -> PackedScene:
	if _scholars_scene == null and ResourceLoader.exists(SCHOLARS_MODEL_PATH):
		_scholars_scene = load(SCHOLARS_MODEL_PATH) as PackedScene
	return _scholars_scene

func _scholar_key(avatar: String) -> String:
	return KQPortraitRig.actor_key_for_avatar(avatar)

## Take one character root out of the 6-character `scholars_painted.glb` scene.
## The GLB roots (writer/historian/mod/clerk/teacher/meme) carry staging offsets,
## so we zero their transform and mount them under the actor parent at scale.
func _spawn_scholar(key: String, parent: Node3D, scale_factor: float = SCHOLAR_SCALE) -> Node3D:
	var ps: PackedScene = _load_scholars_scene()
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	var target: Node3D = null
	for ch in inst.get_children():
		if ch is Node3D and str(ch.name) == key + "_root":
			target = ch
			break
	if target == null:
		inst.free()
		return null
	inst.remove_child(target)
	inst.free()
	target.position = Vector3.ZERO
	target.rotation = Vector3.ZERO
	target.scale = Vector3(scale_factor, scale_factor, scale_factor)
	parent.add_child(target)
	return target

## Primitive fallback only used if the painted GLB is missing / fails to load.
func _build_fallback_scholar(parent: Node3D, col: Color, key: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = "FallbackActor"
	parent.add_child(holder)
	var robe_col: Color = col.lerp(Color("#141a2a"), 0.45)
	var fur := _mat(Color("#e8894a") if key == "writer" else Color("#e8c99d"), 0.85)
	holder.add_child(_cyl(0.24, 0.44, 1.15, _mat(robe_col, 0.80), Vector3(0.0, 0.58, 0.0), 20))
	holder.add_child(_sphere(0.31, fur, Vector3(0.0, 1.55, 0.02), 20, 10))
	for sx in [-1.0, 1.0]:
		var ear := _cone(0.11, 0.22, fur, Vector3(0.19 * sx, 1.86, 0.0), 12)
		ear.rotation = Vector3(0.0, 0.0, -0.28 * sx)
		holder.add_child(ear)
	holder.add_child(_sphere(0.13, _mat(Color("#fff0d8"), 0.86), Vector3(0.0, 1.47, 0.27), 14, 7))
	return holder

func _build_player() -> void:
	player = Node3D.new()
	player.name = "CrpgPlayer"
	world_root.add_child(player)
	player.position = spawn_pos
	player.rotation = Vector3(0.0, PI, 0.0)

	# soft blob shadow (wider for the painted scholar's coat/feet)
	player_shadow = _cyl(0.48, 0.48, 0.008, _mat_shadow(0.40), Vector3(0.0, 0.022, 0.0), 28)
	player_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child(player_shadow)

	player_model = Node3D.new()
	player_model.name = "Model"
	player.add_child(player_model)

	# Player = orange scholar-cat writer (`writer_root`, 11.5k tris) from scholars_painted.glb.
	var actor: Node3D = _spawn_scholar("writer", player_model)
	if actor != null:
		player_head = actor.get_node_or_null("writer_head") as Node3D
	else:
		_build_fallback_scholar(player_model, Color("#e8894a"), "writer")
	player_tail = null
	player_ear_l = null
	player_ear_r = null

# ============================================================ build: NPCs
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
	var key: String = _scholar_key(avatar)
	var root := Node3D.new()
	root.name = "NPC_" + id
	root.position = pos
	# face the centre of the plaza (+Z is the scholar model's front)
	root.rotation = Vector3(0.0, atan2(-pos.x, -pos.z), 0.0)
	world_root.add_child(root)

	# Painted ground rings: bronze rim + faction-coloured glow ring (kept from v3.1 CRPG).
	var ring_mat := _mat_glow(col, 1.6)
	var ring := _torus(0.50, 0.565, ring_mat, Vector3(0.0, 0.045, 0.0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var ring2 := _torus(0.33, 0.355, ring_mat, Vector3(0.0, 0.050, 0.0))
	ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring2)
	var bronze := _torus(0.575, 0.615, _mat(Color("#c69b4c"), 0.42, 0.55), Vector3(0.0, 0.036, 0.0))
	bronze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bronze)
	var shadow := _cyl(0.43, 0.43, 0.008, _mat_shadow(0.36), Vector3(0.0, 0.026, 0.0), 24)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shadow)

	var vis := Node3D.new()
	vis.name = "Vis"
	root.add_child(vis)
	# NPC = matching painted scholar cat from scholars_painted.glb (historian/mod/clerk/teacher/meme).
	var actor: Node3D = _spawn_scholar(key, vis)
	if actor == null:
		_build_fallback_scholar(vis, col, key)
	var head_node: Node3D = null
	if actor != null:
		head_node = actor.get_node_or_null(key + "_head") as Node3D

	# floating nameplate (kept, raised above the taller painted scholar)
	var label_y: float = 3.10 if (key == "teacher" or key == "meme") else 2.92
	var lbl := Label3D.new()
	lbl.text = str(n.get("full_name", n.get("name", "")))
	lbl.font = KQUi.font_bold()
	lbl.font_size = 54
	lbl.pixel_size = 0.0068
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.025, 0.032, 0.038, 0.95)
	lbl.modulate = Color(1.0, 0.95, 0.86, 1.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.shaded = false
	lbl.double_sided = true
	lbl.fixed_size = false
	lbl.position = Vector3(0.0, label_y, 0.0)
	lbl.render_priority = 5
	root.add_child(lbl)
	lbl.visible = false  # 3D labels get smeared by the painterly filter; crisp 2D plate is drawn below
	var plate := PanelContainer.new()
	plate.name = "Plate_" + id
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.062, 0.078, 0.072, 0.86)
	sb.border_color = Color(col.r, col.g, col.b, 0.80)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 9.0
	sb.content_margin_right = 9.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	plate.add_theme_stylebox_override("panel", sb)
	var col_box := VBoxContainer.new()
	col_box.name = "PlateCol"
	col_box.add_theme_constant_override("separation", -1)
	col_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.alignment = BoxContainer.ALIGNMENT_CENTER
	plate.add_child(col_box)
	var ul := Label.new()
	ul.text = lbl.text
	ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ul.add_theme_font_override("font", KQUi.font_bold())
	ul.add_theme_font_size_override("font_size", 12)
	ul.add_theme_color_override("font_color", Color("#f6ecd4"))
	ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.add_child(ul)
	# R20: state caption under the name — crisp 2D pill text above the painterly filter.
	var st_lbl := Label.new()
	st_lbl.name = "StateCaption"
	st_lbl.text = "Talk"
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.add_theme_font_override("font", KQUi.font_bold())
	st_lbl.add_theme_font_size_override("font_size", 9)
	st_lbl.add_theme_color_override("font_color", Color("#ffd9a0"))
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_box.add_child(st_lbl)
	nameplate_root.add_child(plate)
	plate.visible = false

	# floating quest marker: dark painted diamond medallion + state-coloured glyph
	var marker_mat := _mat_glow(col, 2.4)
	marker_mat.no_depth_test = true
	var mk := _sphere(0.20, marker_mat, Vector3.ZERO, 4, 2)
	mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mk.scale = Vector3(0.9, 1.45, 0.9)
	var mk_pivot := Node3D.new()
	mk_pivot.name = "MarkerPivot"
	mk_pivot.position = Vector3(0.0, label_y + 2.05, 0.0)
	root.add_child(mk_pivot)
	mk_pivot.add_child(mk)
	# R20: rotating halo ring around the medallion — colour & energy follow the NPC state.
	var halo_mat := StandardMaterial3D.new()
	halo_mat.resource_name = "npc_halo_" + id
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.albedo_color = Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 1.0)
	halo_mat.emission_enabled = true
	halo_mat.emission = col.lerp(GOLD, 0.5)
	halo_mat.emission_energy_multiplier = 1.6
	halo_mat.no_depth_test = true
	halo_mat.render_priority = 10
	var halo := _torus(0.56, 0.62, halo_mat, Vector3.ZERO)
	halo.name = "MarkerHalo"
	halo.rotation = Vector3(0.42, 0.0, 0.0)
	halo.position = Vector3(0.0, label_y + 2.05, 0.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(halo)
	# Exclamation mark built from meshes (Label3D ASCII "!" is dropped by the system font / painterly pass).
	# Dark diamond medallion + emissive gold bar & dot reads clearly above the town roofs.
	var glyph_mat := StandardMaterial3D.new()
	glyph_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glyph_mat.albedo_color = GOLD
	glyph_mat.emission_enabled = true
	glyph_mat.emission = GOLD
	glyph_mat.emission_energy_multiplier = 1.15
	glyph_mat.no_depth_test = true
	glyph_mat.render_priority = 11
	var glyph_root := Node3D.new()
	glyph_root.name = "MarkerGlyph"
	glyph_root.position = Vector3(0.0, label_y + 2.05, 0.0)
	root.add_child(glyph_root)
	# Dark ink diamond medallion behind the exclamation mark (mesh, so no font/painterly drop-out).
	var badge_mat := StandardMaterial3D.new()
	badge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	badge_mat.albedo_color = Color("#141b18")
	badge_mat.no_depth_test = true
	badge_mat.render_priority = 9
	var badge_mesh := BoxMesh.new()
	badge_mesh.size = Vector3(0.88, 0.88, 0.04)
	badge_mesh.material = badge_mat
	var badge := MeshInstance3D.new()
	badge.name = "MarkerBadge"
	badge.mesh = badge_mesh
	badge.rotation = Vector3(0.0, 0.0, PI * 0.25)
	badge.position = Vector3(0.0, 0.0, 0.0)
	badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyph_root.add_child(badge)
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(0.17, 0.58, 0.06)
	bar_mesh.material = glyph_mat
	var bar := MeshInstance3D.new()
	bar.name = "Bar"
	bar.mesh = bar_mesh
	bar.position = Vector3(0.0, 0.17, 0.045)
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyph_root.add_child(bar)
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.115
	dot_mesh.height = 0.23
	dot_mesh.radial_segments = 12
	dot_mesh.rings = 6
	dot_mesh.material = glyph_mat
	var dot := MeshInstance3D.new()
	dot.name = "Dot"
	dot.mesh = dot_mesh
	dot.position = Vector3(0.0, -0.33, 0.045)
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glyph_root.add_child(dot)

	npc_nodes[id] = {
		"root": root,
		"vis": vis,
		"actor": actor,
		"head": head_node,
		"extra": null,
		"marker": mk_pivot,
		"marker_glyph": glyph_root,
		"marker_glyph_mat": glyph_mat,
		"marker_badge": badge,
		"marker_badge_mat": badge_mat,
		"marker_halo": halo,
		"marker_halo_mat": halo_mat,
		"marker_mat": marker_mat,
		"ui_plate": plate,
		"ui_label": ul,
		"ui_state_lbl": st_lbl,
		"ui_style": sb,
		"label_world_y": label_y + 0.08,
		"ring_mat": ring_mat,
		"label": lbl,
		"phase": float(idx) * 1.37 + 0.4,
		"prop": key,
		"color": col,
		"extra_base_y": 0.0,
		"marker_base_y": label_y + 2.05,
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

# ============================================================ build: R11 clue hotspots
func _build_hotspots() -> void:
	hotspots.clear()
	hotspot_by_id.clear()
	var pos_by_id: Dictionary = {}
	for hdata in DataStore.crpg_world().get("hotspots", []):
		if hdata is Dictionary:
			pos_by_id[str(hdata.get("id", ""))] = hdata
	var stage_color: Dictionary = {}
	for i in range(DataStore.campaign().size()):
		var st: Dictionary = DataStore.campaign()[i]
		var sid: String = str(st.get("id", ""))
		var cv = st.get("color", KQUiV4.COMMUNITY_COLORS.get(sid, Color("#b78445")))
		stage_color[sid] = cv if cv is Color else Color(str(cv))
	var all_clues: Array = DataStore.rpg_clues()
	for i in range(all_clues.size()):
		var clue: Dictionary = all_clues[i]
		var cid: String = str(clue.get("id", ""))
		if cid == "":
			continue
		var sid2: String = str(clue.get("stage", ""))
		var kind: String = str(clue.get("kind", ""))
		var col: Color = stage_color.get(sid2, GOLD)
		var rec: Dictionary = {
			"id": cid, "clue_id": cid, "stage": sid2, "kind": kind,
			"title": str(clue.get("title", "")), "color": col,
			"world_obj": kind != "npc", "node": null, "vis": null, "gem": null,
			"phase": float(i) * 1.37 + 0.4,
		}
		if kind == "npc":
			var npc: Dictionary = DataStore.crpg_npc_by_stage(sid2)
			var np = npc.get("pos", [0.0, 0.0])
			var np2 := Vector2(float(np[0]), float(np[1]))
			rec["npc_id"] = str(npc.get("id", ""))
			rec["pos"] = Vector3(np2.x, _ground_y(np2), np2.y)
			rec["state"] = "available"
			hotspots.append(rec)
			hotspot_by_id[cid] = rec
			continue
		var entry: Dictionary = pos_by_id.get(cid, {})
		var hp = entry.get("pos", [0.0, 0.0])
		var hp2 := Vector2(float(hp[0]), float(hp[1]))
		var gpos := Vector3(hp2.x, _ground_y(hp2), hp2.y)
		rec["pos"] = gpos
		_build_one_hotspot(rec, kind, col, gpos)
		hotspots.append(rec)
		hotspot_by_id[cid] = rec
	_apply_all_hotspot_states()

func _apply_all_hotspot_states() -> void:
	for h in hotspots:
		if bool(h.get("world_obj", false)):
			_apply_hotspot_state(str(h["id"]), str(hotspot_states.get(str(h["id"]), "available")))

## R15 thought "Night Lamp": widen both the hotspot hover/click capture radius and the visible ring.
func set_hotspot_radius_pct(pct: int) -> void:
	hotspot_radius_pct = maxi(0, pct)
	var scale_f: float = 1.0 + float(hotspot_radius_pct) / 100.0
	hotspot_screen_radius = hotspot_screen_radius_base * scale_f
	for h in hotspots:
		if typeof(h) != TYPE_DICTIONARY:
			continue
		var ring = h.get("ring", null)
		if ring != null and is_instance_valid(ring):
			ring.scale = Vector3.ONE * scale_f


func _build_one_hotspot(rec: Dictionary, kind: String, col: Color, gpos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Hotspot_" + str(rec["id"])
	root.position = gpos
	world_root.add_child(root)
	var ring_mat := _mat_glow(col, 1.7)
	var ring := _torus(0.24 if kind == "spot" else 0.28, 0.275 if kind == "spot" else 0.315, ring_mat, Vector3(0.0, 0.035, 0.0))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	var vis := Node3D.new()
	vis.name = "Vis"
	root.add_child(vis)
	var wood := _mat(Color("#5c4029"), 0.82)
	var dark := _mat(Color("#2c2119"), 0.85)
	var paper := _mat(Color("#efe1c0"), 0.86)
	var gold_mat := _mat(Color("#c79a55"), 0.42, 0.35)
	if kind == "spot":
		# investigation hotspot: low stone stele + open old archive + floating clue crystal
		vis.add_child(_cyl(0.21, 0.27, 0.18, _mat(Color("#9b8a6e"), 0.86), Vector3(0.0, 0.09, 0.0), 10))
		vis.add_child(_cyl(0.16, 0.20, 0.05, _mat(Color("#c7b48e"), 0.8), Vector3(0.0, 0.205, 0.0), 10))
		var board := _box(Vector3(0.46, 0.05, 0.34), paper, Vector3(0.0, 0.27, 0.0))
		board.rotation = Vector3(0.0, 0.42, 0.0)
		vis.add_child(board)
		var ink1 := _box(Vector3(0.30, 0.018, 0.022), dark, Vector3(-0.02, 0.30, 0.02))
		ink1.rotation = Vector3(0.0, 0.42, 0.0)
		vis.add_child(ink1)
		var ink2 := _box(Vector3(0.22, 0.018, 0.022), dark, Vector3(-0.02, 0.30, 0.07))
		ink2.rotation = Vector3(0.0, 0.42, 0.0)
		vis.add_child(ink2)
		var seal := _sphere(0.035, gold_mat, Vector3(0.15, 0.30, -0.08), 8, 4)
		vis.add_child(seal)
		rec["gem_base_y"] = 0.92
	else:
		# thread stand: wooden post + noticeboard pinned with old paper + ink line + floating clue crystal
		vis.add_child(_cyl(0.045, 0.06, 0.86, wood, Vector3(0.0, 0.43, 0.0), 8))
		vis.add_child(_box(Vector3(0.62, 0.46, 0.07), paper, Vector3(0.0, 0.86, 0.0)))
		vis.add_child(_box(Vector3(0.68, 0.05, 0.09), wood, Vector3(0.0, 1.11, 0.0)))
		vis.add_child(_box(Vector3(0.68, 0.05, 0.09), wood, Vector3(0.0, 0.61, 0.0)))
		vis.add_child(_box(Vector3(0.42, 0.028, 0.02), dark, Vector3(-0.03, 0.98, 0.042)))
		vis.add_child(_box(Vector3(0.36, 0.028, 0.02), dark, Vector3(-0.06, 0.89, 0.042)))
		vis.add_child(_box(Vector3(0.30, 0.028, 0.02), dark, Vector3(-0.09, 0.80, 0.042)))
		vis.add_child(_sphere(0.05, gold_mat, Vector3(0.22, 0.70, 0.045), 8, 4))
		rec["gem_base_y"] = 1.42
	var gem_mat := _mat_glow(col, 2.2)
	var gem := Node3D.new()
	gem.position = Vector3(0.0, float(rec["gem_base_y"]), 0.04)
	vis.add_child(gem)
	var gem_mi := _sphere(0.085, gem_mat, Vector3.ZERO, 4, 2)
	gem_mi.scale = Vector3(0.82, 1.42, 0.82)
	gem_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gem.add_child(gem_mi)
	var halo := _torus(0.12, 0.14, gem_mat, Vector3(0.0, 0.0, 0.0))
	halo.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gem.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 0.85
	light.omni_range = 1.75
	light.position = Vector3(0.0, float(rec["gem_base_y"]), 0.15)
	light.shadow_enabled = false
	root.add_child(light)
	rec["node"] = root
	rec["vis"] = vis
	rec["gem"] = gem
	rec["gem_mat"] = gem_mat
	rec["ring_mat"] = ring_mat
	rec["ring"] = ring
	rec["light"] = light
