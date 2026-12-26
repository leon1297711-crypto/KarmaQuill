extends Control
class_name KQPortraitRig
## R08 live dialogue portrait: renders one of the six painted scholar cats from
## `scholars_painted.glb` inside its own SubViewport with warm studio lights, a
## faction-coloured painted halo and the same oil-paint post-process shader used
## by the main 3D scene, then displays the result through a TextureRect.
## Old static avatar PNGs stay untouched (header / persona popup / minimap).

const SCHOLARS_SCENE_PATH := "res://assets/models/scholars_painted.glb"
const SHADER_PATH := "res://shaders/painterly.gdshader"
const PORTRAIT_RES := Vector2i(256, 288)
const ACTOR_KEYS := ["writer", "historian", "mod", "clerk", "teacher", "meme"]

static var _scene_cache: PackedScene = null

var current_key: String = ""
var accent: Color = Color("#b78445")
var subviewport: SubViewport = null
var texture_rect: TextureRect = null
var stage_root: Node3D = null
var actor_root: Node3D = null
var camera: Camera3D = null
var halo_mat: StandardMaterial3D = null
var halo_ring_mat: StandardMaterial3D = null
var key_light: OmniLight3D = null
var fill_light: OmniLight3D = null
var rim_light: OmniLight3D = null
var shader_mat: ShaderMaterial = null
var filter_rect: ColorRect = null
var filter_layer: CanvasLayer = null

var _built: bool = false
var _shader_ok: bool = false
var _load_ok: bool = false
var _actor: Node3D = null
var _head: Node3D = null
var _mesh_count: int = 0
var _t: float = 0.0


static func actor_key_for_avatar(avatar: String) -> String:
	var s: String = avatar.strip_edges().to_lower()
	if s.begins_with("npc_"):
		s = s.substr(4)
	match s:
		"historian", "ada":
			return "historian"
		"mod", "niko":
			return "mod"
		"everyday", "clerk", "momo":
			return "clerk"
		"teacher", "susu":
			return "teacher"
		"memeuser", "meme", "pipi":
			return "meme"
		"writer", "user_op", "player":
			return "writer"
	return "writer"


func _init() -> void:
	name = "PortraitRig"
	custom_minimum_size = Vector2(132, 146)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	clip_contents = true


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	subviewport = SubViewport.new()
	subviewport.name = "PortraitViewport"
	subviewport.size = PORTRAIT_RES
	subviewport.own_world_3d = true
	subviewport.transparent_bg = false
	subviewport.disable_3d = false
	subviewport.msaa_3d = Viewport.MSAA_4X
	subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(subviewport)

	texture_rect = TextureRect.new()
	texture_rect.name = "PortraitSurface"
	texture_rect.texture = subviewport.get_texture()
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_rect.stretch_mode = TextureRect.STRETCH_SCALE
	texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_rect.focus_mode = Control.FOCUS_NONE
	add_child(texture_rect)
	texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_stage()
	_build_filter()
	set_process(true)


func _build_stage() -> void:
	stage_root = Node3D.new()
	stage_root.name = "PortraitStage"
	subviewport.add_child(stage_root)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111a17")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffd9ae")
	env.ambient_light_energy = 0.56
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 1.30
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.15
	var we := WorldEnvironment.new()
	we.name = "PortraitEnv"
	we.environment = env
	stage_root.add_child(we)

	# Painted halo disc + bronze rings behind the scholar.
	halo_mat = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.albedo_color = Color("#3b2a1e")
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 3.4)
	quad.material = halo_mat
	var halo := MeshInstance3D.new()
	halo.name = "HaloDisc"
	halo.mesh = quad
	halo.position = Vector3(0.0, 1.93, -1.45)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage_root.add_child(halo)

	halo_ring_mat = StandardMaterial3D.new()
	halo_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_ring_mat.albedo_color = Color("#c79a56")
	var torus := TorusMesh.new()
	torus.inner_radius = 1.02
	torus.outer_radius = 1.09
	torus.rings = 48
	torus.ring_segments = 10
	torus.material = halo_ring_mat
	var ring := MeshInstance3D.new()
	ring.name = "HaloRing"
	ring.mesh = torus
	ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	ring.position = Vector3(0.0, 1.93, -1.38)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage_root.add_child(ring)

	var torus2 := TorusMesh.new()
	torus2.inner_radius = 1.18
	torus2.outer_radius = 1.205
	torus2.rings = 48
	torus2.ring_segments = 6
	torus2.material = halo_ring_mat
	var ring2 := MeshInstance3D.new()
	ring2.name = "HaloRingOuter"
	ring2.mesh = torus2
	ring2.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	ring2.position = Vector3(0.0, 1.93, -1.40)
	ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage_root.add_child(ring2)

	# A small stack of painted volumes at the bottom-left grounds the cameo like a desk corner.
	var book_mat := StandardMaterial3D.new()
	book_mat.albedo_color = Color("#4f3b2a")
	book_mat.roughness = 0.86
	var book := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.95, 0.14, 0.55)
	bm.material = book_mat
	book.mesh = bm
	book.position = Vector3(-0.92, 0.60, 0.20)
	book.rotation = Vector3(0.0, 0.34, -0.07)
	book.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage_root.add_child(book)
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color("#d9c8a2")
	paper_mat.roughness = 0.92
	var pages := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.86, 0.08, 0.48)
	pm.material = paper_mat
	pages.mesh = pm
	pages.position = Vector3(-0.91, 0.70, 0.20)
	pages.rotation = Vector3(0.0, 0.34, -0.07)
	pages.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage_root.add_child(pages)

	actor_root = Node3D.new()
	actor_root.name = "ActorRoot"
	stage_root.add_child(actor_root)

	# Studio lights: warm key from front-left, soft cool fill, faction-coloured rim behind.
	key_light = OmniLight3D.new()
	key_light.name = "KeyLight"
	key_light.light_color = Color("#ffd9a8")
	key_light.light_energy = 2.35
	key_light.omni_range = 9.0
	key_light.position = Vector3(-1.65, 2.85, 2.45)
	stage_root.add_child(key_light)
	fill_light = OmniLight3D.new()
	fill_light.name = "FillLight"
	fill_light.light_color = Color("#a9c0cc")
	fill_light.light_energy = 1.05
	fill_light.omni_range = 8.0
	fill_light.position = Vector3(1.9, 1.70, 2.60)
	stage_root.add_child(fill_light)
	rim_light = OmniLight3D.new()
	rim_light.name = "RimLight"
	rim_light.light_color = Color("#ff9a4d")
	rim_light.light_energy = 2.0
	rim_light.omni_range = 7.0
	rim_light.position = Vector3(1.55, 2.55, -1.25)
	stage_root.add_child(rim_light)

	camera = Camera3D.new()
	camera.name = "PortraitCamera"
	camera.fov = 32.0
	camera.near = 0.05
	camera.far = 30.0
	stage_root.add_child(camera)
	camera.look_at_from_position(Vector3(0.46, 2.22, 4.05), Vector3(0.0, 2.03, 0.0), Vector3.UP)
	camera.current = true


func _build_filter() -> void:
	# CanvasLayer inside the SubViewport draws the oil-paint filter over the portrait 3D only.
	filter_layer = CanvasLayer.new()
	filter_layer.name = "PortraitFilterLayer"
	filter_layer.layer = 10
	subviewport.add_child(filter_layer)
	filter_rect = ColorRect.new()
	filter_rect.name = "PortraitFilterRect"
	filter_rect.color = Color(1, 1, 1, 1)
	filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filter_layer.add_child(filter_rect)
	filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shader_mat = ShaderMaterial.new()
	if ResourceLoader.exists(SHADER_PATH):
		shader_mat.shader = load(SHADER_PATH)
		_shader_ok = shader_mat.shader != null
	if _shader_ok:
		shader_mat.set_shader_parameter("enabled", true)
		shader_mat.set_shader_parameter("brush_taps", 2)
		shader_mat.set_shader_parameter("brush_px", 1.45)
		shader_mat.set_shader_parameter("brush_strength", 0.82)
		shader_mat.set_shader_parameter("edge_darken", 0.24)
		shader_mat.set_shader_parameter("saturation", 0.90)
		shader_mat.set_shader_parameter("contrast", 1.07)
		shader_mat.set_shader_parameter("palette_mix", 0.15)
		shader_mat.set_shader_parameter("grain", 0.055)
		shader_mat.set_shader_parameter("vignette", 0.34)
	filter_rect.material = shader_mat


func _apply_accent(col: Color) -> void:
	accent = col
	if halo_mat != null:
		halo_mat.albedo_color = Color(accent.r * 0.30 + 0.045, accent.g * 0.30 + 0.050, accent.b * 0.30 + 0.042, 1.0)
	if halo_ring_mat != null:
		var gold := Color("#f0cc8c")
		halo_ring_mat.albedo_color = accent.lerp(gold, 0.45)
	if rim_light != null:
		rim_light.light_color = accent.lerp(Color("#ffd2a0"), 0.28)


## Show a character. `avatar_or_key` accepts avatar keys (`npc_historian`, `user_op`, ...)
## or actor keys (`historian`, `writer`, ...). Reuses the same actor when called twice.
func set_character(avatar_or_key: String, color: Color = Color("#b78445")) -> void:
	_ensure_built()
	_apply_accent(color if color.a > 0.01 else Color("#b78445"))
	var k: String = actor_key_for_avatar(avatar_or_key)
	if k == current_key and _actor != null:
		return
	current_key = k
	_spawn_actor(k)


func _spawn_actor(k: String) -> void:
	if _actor != null and is_instance_valid(_actor):
		_actor.queue_free()
	_actor = null
	_head = null
	_mesh_count = 0
	_load_ok = false
	if _scene_cache == null and ResourceLoader.exists(SCHOLARS_SCENE_PATH):
		_scene_cache = load(SCHOLARS_SCENE_PATH) as PackedScene
	if _scene_cache == null:
		return
	var inst: Node3D = _scene_cache.instantiate()
	var target: Node3D = null
	for ch in inst.get_children():
		if ch is Node3D and str(ch.name) == k + "_root":
			target = ch
			break
	if target == null:
		inst.free()
		return
	inst.remove_child(target)
	inst.free()
	target.position = Vector3.ZERO
	target.rotation = Vector3.ZERO
	target.scale = Vector3.ONE
	actor_root.add_child(target)
	_actor = target
	_head = target.get_node_or_null(k + "_head") as Node3D
	_mesh_count = _count_meshes(target)
	_load_ok = _mesh_count > 0


func _count_meshes(n: Node) -> int:
	var c: int = 1 if n is MeshInstance3D else 0
	for ch in n.get_children():
		c += _count_meshes(ch)
	return c


func _process(delta: float) -> void:
	if not _built or subviewport == null:
		return
	var vis: bool = is_visible_in_tree() and size.x > 1.0 and size.y > 1.0
	var want: int = SubViewport.UPDATE_ALWAYS if vis else SubViewport.UPDATE_DISABLED
	if subviewport.render_target_update_mode != want:
		subviewport.render_target_update_mode = want
	if not vis:
		return
	_t += delta
	if actor_root != null:
		actor_root.rotation.y = sin(_t * 0.62) * 0.055
		actor_root.position.y = sin(_t * 1.15) * 0.012
	if _head != null:
		_head.rotation.z = sin(_t * 1.02) * 0.028
		_head.rotation.y = sin(_t * 0.58) * 0.055
	if rim_light != null:
		rim_light.light_energy = 1.9 + 0.22 * sin(_t * 1.7)


func get_portrait_texture() -> Texture2D:
	if subviewport == null:
		return null
	return subviewport.get_texture()


func get_debug_info() -> Dictionary:
	return {
		"key": current_key,
		"built": _built,
		"load_ok": _load_ok,
		"shader_ok": _shader_ok,
		"meshes": _mesh_count,
		"head_found": _head != null,
		"viewport": str(subviewport.size) if subviewport != null else "",
		"update_mode": subviewport.render_target_update_mode if subviewport != null else -1,
		"visible": is_visible_in_tree(),
	}