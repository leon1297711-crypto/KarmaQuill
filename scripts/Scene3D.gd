extends Node3D
class_name KQScene3D
## Real-time 3D backdrop for the painted five-gates town (v4.0).
## Painted GLBs (default "painted" backdrop):
##   study_island_painted.glb -> launch / home / studio  (oil-painted desk island + scholar cat + easel)
##   five_gates_town.glb      -> town / crpg / campaign  (oil-painted harbour town, 5 themed gates, isometric)
##   archive_hall.glb         -> archive / real / persona (oil-painted tidal archive hall)
## Classic v3.1 GLBs (study_island / portal_islands / archive_orbit) are kept as a lazy "classic" fallback.
## Forward+ renderer with ACES tonemapping, glow, SSAO, sky shader and GPU particles.

const PainterlyScript := preload("res://scripts/Painterly.gd")

var camera: Camera3D
var world_env: WorldEnvironment
var painterly = null  # KQPainterly: oil-paint post-process on its own CanvasLayer(0), below UI(1)
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var rim_light: DirectionalLight3D
var study_root: Node3D            # painted study island
var town_root: Node3D             # painted five-gates town
var archive_root: Node3D          # painted archive hall
var portal_root: Node3D = null    # classic fallback only (portal_islands.glb)
var _classic_study_root: Node3D
var _classic_portal_root: Node3D
var _classic_archive_root: Node3D
var backdrop: String = "painted"  # "painted" (v4.0 default) | "classic" (v3.1 fallback)
var _classic_loaded: bool = false
var study_lamp: OmniLight3D
var _classic_study_lamp: OmniLight3D
var archive_glow: OmniLight3D
var _classic_archive_glow: OmniLight3D
var _town_lights: Array = []
var starfield: MultiMeshInstance3D
var particles_study: GPUParticles3D
var particles_campaign: GPUParticles3D
var particles_archive: GPUParticles3D
var particles_town: GPUParticles3D
var particles_archive_warm: GPUParticles3D
var portal_lights: Array = []
# ---- R20 town atmosphere: rain streaks, drifting mist, gas-lamp flicker, wet cobbles + lamp reflections
var particles_town_rain: GPUParticles3D
var _town_mist: Array = []
var _town_puddles: Array = []
var _town_lamp_streaks: Array = []
var _town_wet_mats: Array = []
var _town_wet_orig: Dictionary = {}
var _town_fog_base: float = 0.0050
var _town_fog_energy_base: float = 0.60
var _town_rain_amount: int = 480
var _town_rain_center: Vector3 = Vector3(0.0, 8.6, 0.5)
var _town_rain_lifetime: float = 1.5
var _town_rain_dir: Vector3 = Vector3(0.208, -0.978, 0.03)
var _atmo_t: float = 0.0
const TOWN_WET_ROUGH := {
	"tw_cobble_a": 0.26, "tw_cobble_b": 0.24, "tw_cobble_warm": 0.27,
	"tw_plaza": 0.22, "tw_water": 0.07,
}
const TOWN_RAIN_GRAVITY: Vector3 = Vector3(0.65, -2.2, 0.12)

var mode: String = "study"
var variant: String = "launch"
var t: float = 0.0
var mouse: Vector2 = Vector2.ZERO

var _cam_base_pos: Vector3 = Vector3(0.25, 3.25, 10.9)
var _cam_base_look: Vector3 = Vector3(0.15, 1.55, 0.0)
var _cam_fov: float = 34.0
var _cam_parallax: float = 1.0
var _study_base_pos: Vector3 = Vector3(2.45, -0.35, 0.10)
var _study_scale: float = 0.78
# active animation refs (painted or classic depending on `backdrop`)
var _cat_head: Node3D
var _cat_head_base: Vector3
var _quill_pivot: Node3D
var _quill_base_pos: Vector3
var _quill_base_rot: Vector3
# painted study refs
var _p_cat_head: Node3D
var _p_cat_head_base: Vector3
var _p_quill_pivot: Node3D
var _p_quill_base_pos: Vector3
var _p_quill_base_rot: Vector3
# classic study refs
var _c_cat_head: Node3D
var _c_cat_head_base: Vector3
var _c_quill_pivot: Node3D
var _c_quill_base_pos: Vector3
var _c_quill_base_rot: Vector3
# classic portal refs
var _portal_rings: Array = []
var _portal_gems: Array = []
var _portal_base_scale: Array = []
var _portal_gem_base: Array = []
var _compass_ring: Node3D
# classic archive refs
var _book_orbit: Node3D
var _orbit_a: Node3D
var _orbit_b: Node3D
var _crystal_root: Node3D
var _crystal_base_y: float
var _archive_quill: Node3D
var _archive_quill_base_y: float
var _load_ok: Dictionary = {"study": false, "campaign": false, "archive": false, "town": false}
var _sky_mat: ShaderMaterial
var _quality: Dictionary = {"quality": "high", "glow": true, "ssao": true, "shadows": true, "particles": true}
var _q_particles: bool = true
var _q_glow: bool = true
var _q_ssao: bool = true
var _q_shadows: bool = true


func _ready() -> void:
	_build_environment()
	_build_camera()
	_build_lights()
	_build_starfield()
	_build_particles()
	_load_models()
	_build_painterly()
	_apply_mode("study", "launch", true)
	set_process(true)


func _find(root: Node, target: String) -> Node:
	if root == null:
		return null
	if str(root.name) == target:
		return root
	for c in root.get_children():
		var r: Node = _find(c, target)
		if r != null:
			return r
	return null


const SKY_SHADER := """
shader_type sky;
uniform vec3 col_top : source_color = vec3(0.010, 0.016, 0.040);
uniform vec3 col_mid : source_color = vec3(0.028, 0.040, 0.105);
uniform vec3 col_horizon : source_color = vec3(0.070, 0.045, 0.135);
uniform vec3 col_nebula_a : source_color = vec3(0.16, 0.10, 0.36);
uniform vec3 col_nebula_b : source_color = vec3(0.04, 0.17, 0.30);
uniform vec3 col_star : source_color = vec3(0.86, 0.91, 1.0);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i);
	float n100 = hash13(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash13(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash13(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash13(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash13(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash13(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash13(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

float fbm3(vec3 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec3(11.3, 7.1, 5.7);
		a *= 0.5;
	}
	return s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(col_horizon, col_mid, smoothstep(0.36, 0.56, h));
	col = mix(col, col_top, smoothstep(0.50, 0.92, h));
	// soft nebula clouds around the horizon and upper left
	float n1 = fbm3(d * 3.2 + vec3(4.1, 1.7, 0.0));
	float n2 = fbm3(d * 5.1 + vec3(9.3, 0.4, 4.4));
	float cloud = smoothstep(0.48, 0.82, n1 * 0.72 + n2 * 0.36);
	float band = exp(-pow((d.y - 0.10) * 3.0, 2.0)) * 0.75 + smoothstep(0.05, 0.55, d.x * 0.5 + 0.5) * 0.45;
	col += col_nebula_a * cloud * band * 0.62;
	col += col_nebula_b * smoothstep(0.55, 0.86, n2) * exp(-pow((d.y + 0.05) * 2.6, 2.0)) * 0.45;
	// sparse blue-noise-ish stars, three scales
	for (int layer = 0; layer < 3; layer++) {
		float sc = 42.0 + float(layer) * 38.0;
		vec3 p = d * sc;
		vec3 cell = floor(p);
		vec3 fp = fract(p) - 0.5;
		float rnd = hash13(cell + vec3(3.0 + float(layer) * 17.0));
		if (rnd > 0.86) {
			vec3 off = vec3(hash13(cell + 1.3), hash13(cell + 5.7), hash13(cell + 9.1)) - 0.5;
			float dist = length(fp - off * 0.55);
			float br = smoothstep(0.085, 0.0, dist) * (0.35 + 0.65 * hash13(cell + 23.0));
			float twinkle = 0.85 + 0.15 * sin(TIME * (0.6 + rnd * 2.2) + rnd * 40.0);
			col += col_star * br * twinkle * (0.85 - 0.18 * float(layer));
		}
	}
	col *= 0.92 + 0.08 * (h * 2.0 - 1.0);
	COLOR = col;
}
"""

const SKY_CLASSIC := {
	"col_top": Color(0.010, 0.016, 0.040),
	"col_mid": Color(0.028, 0.040, 0.105),
	"col_horizon": Color(0.070, 0.045, 0.135),
	"col_nebula_a": Color(0.16, 0.10, 0.36),
	"col_nebula_b": Color(0.04, 0.17, 0.30),
	"col_star": Color(0.86, 0.91, 1.0),
}
# Dusk-teal ink palette from ART_BIBLE (see Blender previews' backdrop): deep ink top, misty teal horizon.
const SKY_PAINTED := {
	"col_top": Color(0.024, 0.048, 0.043),
	"col_mid": Color(0.050, 0.098, 0.086),
	"col_horizon": Color(0.130, 0.200, 0.172),
	"col_nebula_a": Color(0.215, 0.345, 0.305),
	"col_nebula_b": Color(0.430, 0.560, 0.600),
	"col_star": Color(0.10, 0.16, 0.14),
}


func _build_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = Shader.new()
	_sky_mat.shader.code = SKY_SHADER
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8296e8")
	env.ambient_light_energy = 0.42
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.tonemap_white = 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(1, 0.0)
	env.set_glow_level(2, 0.5)
	env.set_glow_level(3, 1.0)
	env.set_glow_level(4, 0.8)
	env.set_glow_level(5, 0.5)
	env.set_glow_level(6, 0.25)
	env.ssao_enabled = true
	env.ssao_radius = 1.1
	env.ssao_intensity = 1.5
	env.ssao_power = 1.4
	env.ssao_detail = 0.5
	env.ssao_light_affect = 0.18
	env.ssao_ao_channel_affect = 0.3
	env.fog_enabled = true
	env.fog_light_color = Color("#0b1226")
	env.fog_light_energy = 0.5
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.15
	env.fog_aerial_perspective = 0.35
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	world_env.environment = env
	add_child(world_env)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.near = 0.1
	camera.far = 140.0
	camera.current = true
	camera.position = _cam_base_pos
	add_child(camera)
	camera.look_at(_cam_base_look, Vector3.UP)


func _build_lights() -> void:
	key_light = DirectionalLight3D.new()
	key_light.light_color = Color("#ffe2c6")
	key_light.light_energy = 1.45
	key_light.rotation_degrees = Vector3(-42, -32, 0)
	key_light.shadow_enabled = true
	key_light.shadow_blur = 1.4
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	key_light.directional_shadow_max_distance = 38.0
	key_light.directional_shadow_split_1 = 0.08
	key_light.directional_shadow_split_2 = 0.22
	key_light.directional_shadow_split_3 = 0.5
	key_light.directional_shadow_blend_splits = true
	key_light.light_angular_distance = 1.2
	add_child(key_light)
	fill_light = DirectionalLight3D.new()
	fill_light.light_color = Color("#7ba6ff")
	fill_light.light_energy = 0.5
	fill_light.rotation_degrees = Vector3(-18, 138, 0)
	add_child(fill_light)
	rim_light = DirectionalLight3D.new()
	rim_light.light_color = Color("#5cd9ff")
	rim_light.light_energy = 0.55
	rim_light.rotation_degrees = Vector3(-22, 190, 0)
	add_child(rim_light)


func _build_starfield() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	sm.radial_segments = 8
	sm.rings = 4
	mm.mesh = sm
	mm.instance_count = 90
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	for i in range(mm.instance_count):
		var px: float = rng.randf_range(-42.0, 42.0)
		var py: float = rng.randf_range(-14.0, 24.0)
		var pz: float = rng.randf_range(-48.0, -18.0)
		var sc: float = rng.randf_range(0.5, 2.2)
		var b := Basis().scaled(Vector3(sc, sc, sc))
		mm.set_instance_transform(i, Transform3D(b, Vector3(px, py, pz)))
	starfield = MultiMeshInstance3D.new()
	starfield.multimesh = mm
	starfield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#dfe6ff")
	mat.emission_enabled = true
	mat.emission = Color("#c4d3ff")
	mat.emission_energy_multiplier = 2.2
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	starfield.material_override = mat
	add_child(starfield)


func _make_particles(name: String, amount: int, extent: Vector3, center: Vector3, color_a: Color, color_b: Color, size: float, speed: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = name
	p.amount = amount
	p.lifetime = 9.0
	p.preprocess = 6.0
	p.randomness = 1.0
	p.fixed_fps = 30
	p.interpolate = true
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extent
	pm.direction = Vector3(0.2, 1.0, 0.1)
	pm.spread = 70.0
	pm.initial_velocity_min = speed * 0.3
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0.0, 0.035 + speed * 0.08, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 2.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.2
	pm.scale_min = 0.55
	pm.scale_max = 1.45
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.15, 1.0))
	curve.add_point(Vector2(0.75, 0.85))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, color_a)
	grad.set_color(1, color_b)
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var mesh := SphereMesh.new()
	mesh.radius = 0.0085
	mesh.height = 0.017
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color("#ffe2a6")
	mat.emission_energy_multiplier = 0.82
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = mat
	p.draw_pass_1 = mesh
	p.position = center
	p.visibility_aabb = AABB(-extent - Vector3(3, 3, 3), extent * 2.0 + Vector3(6, 6, 6))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	add_child(p)
	return p


func _build_particles() -> void:
	particles_study = _make_particles("StudyFireflies", 34, Vector3(3.0, 1.5, 2.4), Vector3(2.0, 1.8, 0.2), Color("#ffd27a"), Color("#ff9b45"), 1.0, 0.16)
	particles_campaign = _make_particles("CampaignMotes", 58, Vector3(8.2, 1.6, 4.2), Vector3(0.0, 2.2, 0.0), Color("#fff0c8"), Color("#7fe6ff"), 1.1, 0.22)
	particles_archive = _make_particles("ArchiveMotes", 42, Vector3(3.6, 2.2, 2.6), Vector3(0.0, 2.0, 0.0), Color("#c8fbff"), Color("#8f9dff"), 1.0, 0.18)
	particles_town = _make_particles("TownFireflies", 64, Vector3(6.2, 1.2, 6.2), Vector3(0.0, 2.3, 0.0), Color("#ffe0a0"), Color("#ffb45a"), 1.0, 0.16)
	particles_archive_warm = _make_particles("ArchiveWarmMotes", 36, Vector3(2.8, 1.8, 2.4), Vector3(3.9, 2.0, 0.4), Color("#ffe0a0"), Color("#ffb45a"), 1.0, 0.15)


func _instance_glb(path: String, root_name: String) -> Node3D:
	if not ResourceLoader.exists(path):
		push_error("Missing GLB: " + path)
		return null
	var res = load(path)
	if res == null or not (res is PackedScene):
		push_error("Invalid GLB: " + path)
		return null
	var inst: Node = (res as PackedScene).instantiate()
	if not (inst is Node3D):
		inst.queue_free()
		return null
	inst.name = root_name
	add_child(inst)
	return inst as Node3D


func _setup_painted_study(root: Node3D) -> void:
	if root == null:
		return
	_p_cat_head = _find(root, "CatHead") as Node3D
	if _p_cat_head != null:
		_p_cat_head_base = _p_cat_head.rotation
	_p_quill_pivot = _find(root, "QuillPivot") as Node3D
	if _p_quill_pivot != null:
		_p_quill_base_pos = _p_quill_pivot.position
		_p_quill_base_rot = _p_quill_pivot.rotation
	study_lamp = OmniLight3D.new()
	study_lamp.light_color = Color("#ffb45a")
	study_lamp.light_energy = 1.8
	study_lamp.omni_range = 6.0
	study_lamp.omni_attenuation = 1.4
	study_lamp.position = Vector3(-2.65, 2.05, -0.45)
	study_lamp.shadow_enabled = true
	study_lamp.shadow_blur = 1.6
	root.add_child(study_lamp)


func _setup_painted_town(root: Node3D) -> void:
	if root == null:
		return
	var spots := [
		Vector3(0.865, 2.30, -4.069), Vector3(-3.77, 2.30, -1.758), Vector3(-1.286, 2.30, 3.956),
		Vector3(1.286, 2.30, 3.956), Vector3(3.909, 2.30, 1.423), Vector3(3.909, 2.30, -1.423),
		Vector3(4.55, 1.85, 5.45), Vector3(0.0, 3.25, 0.45),
	]
	var energies := [0.95, 0.95, 0.95, 0.95, 0.95, 0.95, 0.90, 1.15]
	_town_lights.clear()
	for i in range(spots.size()):
		var ol := OmniLight3D.new()
		ol.name = "TownWarmLight_%d" % i
		ol.light_color = Color("#ffb45a") if i < 7 else Color("#ffcf8f")
		ol.light_energy = float(energies[i])
		ol.omni_range = 5.2 if i < 6 else 6.0
		ol.omni_attenuation = 1.5
		ol.position = spots[i]
		ol.shadow_enabled = false
		ol.set_meta("base_energy", float(energies[i]))
		root.add_child(ol)
		_town_lights.append(ol)
	# ---- R20 atmosphere built on top of the painted town (children of town_root → auto-hidden off-town)
	_setup_town_wetness(root)
	_setup_town_mist(root, spots)
	_setup_town_rain(root)


## Wet cobbles & harbour water: lower roughness / slight metallic so the overcast sky & gas lamps glint.
func _setup_town_wetness(root: Node3D) -> void:
	_town_wet_mats.clear()
	_town_wet_orig.clear()
	_town_puddles.clear()
	_town_lamp_streaks.clear()
	if root == null:
		return
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi: MeshInstance3D = n
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var mat = mi.get_active_material(si)
					if not (mat is BaseMaterial3D):
						continue
					var bm: BaseMaterial3D = mat
					var rn: String = str(bm.resource_name)
					if not TOWN_WET_ROUGH.has(rn):
						continue
					var oid: int = bm.get_instance_id()
					if _town_wet_orig.has(oid):
						continue
					_town_wet_orig[oid] = {"roughness": bm.roughness, "metallic": bm.metallic, "specular": bm.metallic_specular, "albedo": bm.albedo_color}
					var wet_rough: float = float(TOWN_WET_ROUGH[rn])
					var is_water: bool = rn == "tw_water"
					bm.roughness = wet_rough
					bm.metallic = 0.26 if is_water else 0.10
					bm.metallic_specular = 0.88 if is_water else 0.74
					if not is_water:
						bm.albedo_color = bm.albedo_color.darkened(0.13)
					_town_wet_mats.append(bm)
		for c in n.get_children():
			stack.append(c)
	# shallow puddles (dark glossy pools catching sky colour)
	var puddle_mat := StandardMaterial3D.new()
	puddle_mat.resource_name = "r20_puddle"
	puddle_mat.albedo_color = Color(0.10, 0.165, 0.175, 0.66)
	puddle_mat.roughness = 0.05
	puddle_mat.metallic = 0.38
	puddle_mat.metallic_specular = 0.92
	puddle_mat.emission_enabled = true
	puddle_mat.emission = Color("#1d3a3c")
	puddle_mat.emission_energy_multiplier = 0.32
	puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var puddle_spots: Array = [
		[0.95, 0.140, 1.05, 0.62, 0.42], [-1.55, 0.140, 0.55, 0.50, 0.34], [1.70, 0.140, -1.35, 0.46, 0.30],
		[2.35, 0.053, 2.85, 0.70, 0.46], [-2.75, 0.053, 2.35, 0.58, 0.36], [3.15, 0.053, -0.25, 0.52, 0.34],
		[-0.55, 0.053, 3.65, 0.64, 0.40], [0.45, 0.053, -4.25, 0.56, 0.36], [-3.25, 0.053, -2.55, 0.52, 0.34],
		[4.05, 0.053, 1.65, 0.48, 0.30],
	]
	for sp_v in puddle_spots:
		var pm := MeshInstance3D.new()
		var pmesh := CylinderMesh.new()
		pmesh.top_radius = 1.0
		pmesh.bottom_radius = 1.0
		pmesh.height = 0.004
		pmesh.radial_segments = 28
		pmesh.rings = 1
		pmesh.material = puddle_mat
		pm.mesh = pmesh
		pm.name = "TownPuddle_%d" % _town_puddles.size()
		pm.position = Vector3(float(sp_v[0]), float(sp_v[1]), float(sp_v[2]))
		pm.scale = Vector3(float(sp_v[3]), 1.0, float(sp_v[4]))
		pm.rotation.y = float(_town_puddles.size()) * 0.7
		pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pm)
		_town_puddles.append(pm)
	# warm gas-lamp reflections smeared over the wet cobbles toward the camera (+Z)
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.80, 0.48, 0.62))
	grad.set_color(1, Color(1.0, 0.58, 0.28, 0.0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 64
	gtex.height = 128
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var streak_spots: Array = [
		[0.865, -4.069, 0.165, 0.0], [-3.77, -1.758, 0.165, 0.0], [-1.286, 3.956, 0.165, 0.0],
		[1.286, 3.956, 0.165, 0.0], [3.909, 1.423, 0.165, 0.0], [3.909, -1.423, 0.165, 0.0],
	]
	for li in range(streak_spots.size()):
		var ls = streak_spots[li]
		var s_mat := StandardMaterial3D.new()
		s_mat.resource_name = "r20_lamp_streak_%d" % li
		s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		s_mat.albedo_texture = gtex
		s_mat.albedo_color = Color(1.0, 0.76, 0.44, 0.88)
		s_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		s_mat.disable_receive_shadows = true
		var qm := QuadMesh.new()
		qm.size = Vector2(1.05, 2.55)
		qm.material = s_mat
		var sm := MeshInstance3D.new()
		sm.name = "TownLampStreak_%d" % li
		sm.mesh = qm
		# QuadMesh lies in XY (normal +Z): stand it up then lay it flat facing the sky.
		var lx: float = float(ls[0])
		var lz: float = float(ls[1])
		# extend from just in front of the lamp base toward the camera side (+Z), slight outward lean
		var dir_z: Vector2 = Vector2(lx, lz).normalized() if Vector2(lx, lz).length() > 0.01 else Vector2(0, 1)
		var center := Vector3(lx + dir_z.x * 0.25, float(ls[2]), lz + dir_z.y * 0.25 + 1.05)
		sm.position = center
		sm.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sm)
		_town_lamp_streaks.append(sm)


## Low drifting mist patches over the lanes & harbour (soft radial mist-blue sheets, slow drift).
func _setup_town_mist(root: Node3D, spots: Array) -> void:
	_town_mist.clear()
	if root == null:
		return
	var grad := Gradient.new()
	grad.set_color(0, Color(0.74, 0.85, 0.85, 0.30))
	grad.set_color(1, Color(0.62, 0.78, 0.80, 0.0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 96
	gtex.height = 96
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var mist_spots: Array = [
		[-4.6, 0.55, 3.2, 7.4, 0.00], [4.8, 0.60, 3.0, 8.0, 1.30], [-5.2, 0.75, -3.0, 7.8, 2.45],
		[1.2, 1.15, -5.6, 8.8, 3.70], [5.4, 1.05, -4.4, 8.4, 4.90], [-0.6, 1.45, 0.6, 6.8, 5.60],
	]
	for i in range(mist_spots.size()):
		var ms = mist_spots[i]
		var mat := StandardMaterial3D.new()
		mat.resource_name = "r20_mist_%d" % i
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = gtex
		mat.albedo_color = Color(0.86, 0.95, 0.94, 0.90)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_receive_shadows = true
		mat.disable_fog = false
		var qm := QuadMesh.new()
		qm.size = Vector2(float(ms[3]), float(ms[3]) * 0.62)
		qm.material = mat
		var mnode := MeshInstance3D.new()
		mnode.name = "TownMist_%d" % i
		mnode.mesh = qm
		mnode.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		mnode.position = Vector3(float(ms[0]), float(ms[1]), float(ms[2]))
		mnode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mnode)
		_town_mist.append({
			"node": mnode, "base": Vector3(float(ms[0]), float(ms[1]), float(ms[2])),
			"phase": float(ms[4]), "drift": Vector2(0.5 + 0.12 * float(i), 0.22 + 0.05 * float(i)),
		})


## Slanted rain streaks (GPUParticles3D, 12° lean toward +X, fine BoxMesh streaks faded with a colour ramp).
func _setup_town_rain(root: Node3D) -> void:
	if root == null:
		return
	if particles_town_rain != null and is_instance_valid(particles_town_rain):
		particles_town_rain.queue_free()
	var p := GPUParticles3D.new()
	p.name = "TownRain"
	p.amount = _town_rain_amount
	p.lifetime = _town_rain_lifetime
	p.preprocess = _town_rain_lifetime
	p.randomness = 1.0
	p.fixed_fps = 30
	p.interpolate = true
	p.local_coords = false
	p.explosiveness = 0.0
	p.visibility_aabb = AABB(Vector3(-14.0, -10.0, -14.0), Vector3(28.0, 20.0, 28.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(10.5, 0.3, 10.5)
	pm.direction = _town_rain_dir
	pm.spread = 2.4
	pm.initial_velocity_min = 4.7
	pm.initial_velocity_max = 5.7
	pm.gravity = TOWN_RAIN_GRAVITY
	pm.scale_min = 0.82
	pm.scale_max = 1.28
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.10, 1.0))
	curve.add_point(Vector2(0.82, 0.92))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(0.82, 0.92, 0.93, 0.0))
	grad.set_color(1, Color(0.70, 0.84, 0.88, 0.0))
	grad.add_point(0.28, Color(0.82, 0.92, 0.93, 0.52))
	grad.add_point(0.70, Color(0.78, 0.88, 0.92, 0.40))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.020, 0.62, 0.020)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "r20_rain_streak"
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.disable_receive_shadows = true
	mesh.material = mat
	p.draw_pass_1 = mesh
	p.position = _town_rain_center
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	root.add_child(p)
	particles_town_rain = p


## Deterministic gas-lamp flicker (slow breathing + rare soft dip/flare), range ~0.65–1.25.
func town_lamp_flicker(tm: float, idx: int) -> float:
	var fi: float = float(idx)
	var slow: float = sin(tm * 1.05 + fi * 1.7) * 0.075
	var mid: float = sin(tm * 2.9 + fi * 0.6) * 0.030
	var dip: float = pow(maxf(0.0, sin(tm * 0.43 + fi * 2.31)), 28.0) * 0.20
	var flare: float = pow(maxf(0.0, sin(tm * 0.61 + fi * 1.13 + 2.0)), 40.0) * 0.12
	return clampf(1.0 + slow + mid - dip + flare, 0.65, 1.25)


## R20 snapshot for tests / probes.
func town_atmosphere_info() -> Dictionary:
	var env: Environment = world_env.environment if world_env != null else null
	var rain_on: bool = particles_town_rain != null and is_instance_valid(particles_town_rain) and particles_town_rain.emitting
	var mist_vis: int = 0
	for m in _town_mist:
		var nd: Node3D = m.get("node")
		if nd != null and is_instance_valid(nd) and nd.visible:
			mist_vis += 1
	var rain_dir: Vector3 = Vector3.ZERO
	if particles_town_rain != null and particles_town_rain.process_material is ParticleProcessMaterial:
		rain_dir = (particles_town_rain.process_material as ParticleProcessMaterial).direction
	return {
		"rain": particles_town_rain != null and is_instance_valid(particles_town_rain),
		"rain_emitting": rain_on, "rain_amount": _town_rain_amount, "rain_lifetime": _town_rain_lifetime,
		"rain_dir": [snappedf(rain_dir.x, 0.001), snappedf(rain_dir.y, 0.001), snappedf(rain_dir.z, 0.001)],
		"rain_lean_deg": snappedf(rad_to_deg(atan2(rain_dir.x, absf(rain_dir.y))), 0.01),
		"mist": _town_mist.size(), "mist_visible": mist_vis,
		"puddles": _town_puddles.size(), "lamp_streaks": _town_lamp_streaks.size(),
		"wet_mats": _town_wet_mats.size(),
		"fog_density": snappedf(env.fog_density, 0.00001) if env != null else 0.0,
		"fog_base": _town_fog_base, "fog_energy": snappedf(env.fog_light_energy, 0.001) if env != null else 0.0,
		"flicker_l0": snappedf(town_lamp_flicker(_atmo_t, 0), 0.0001),
	}


func _setup_painted_archive(root: Node3D) -> void:
	if root == null:
		return
	archive_glow = OmniLight3D.new()
	archive_glow.light_color = Color("#ffb45a")
	archive_glow.light_energy = 2.1
	archive_glow.omni_range = 9.5
	archive_glow.omni_attenuation = 1.5
	archive_glow.position = Vector3(0.0, 3.6, 3.0)
	archive_glow.shadow_enabled = false
	root.add_child(archive_glow)


func _load_models() -> void:
	study_root = _instance_glb("res://assets/models/study_island_painted.glb", "StudyScene")
	town_root = _instance_glb("res://assets/models/five_gates_town.glb", "TownScene")
	archive_root = _instance_glb("res://assets/models/archive_hall.glb", "ArchiveScene")
	_load_ok["study"] = study_root != null
	_load_ok["town"] = town_root != null
	_load_ok["archive"] = archive_root != null
	_setup_painted_study(study_root)
	_setup_painted_town(town_root)
	_setup_painted_archive(archive_root)
	_refresh_anim_refs()


## Lazy-load the v3.1 classic GLBs for fallback (`set_backdrop("classic")`); files stay untouched on disk.
func _ensure_classic_loaded() -> void:
	if _classic_loaded:
		return
	_classic_loaded = true
	_classic_study_root = _instance_glb("res://assets/models/study_island.glb", "ClassicStudyScene")
	_classic_portal_root = _instance_glb("res://assets/models/portal_islands.glb", "CampaignScene")
	_classic_archive_root = _instance_glb("res://assets/models/archive_orbit.glb", "ClassicArchiveScene")
	portal_root = _classic_portal_root
	_load_ok["campaign"] = _classic_portal_root != null
	_load_ok["classic_study"] = _classic_study_root != null
	_load_ok["classic_campaign"] = _classic_portal_root != null
	_load_ok["classic_archive"] = _classic_archive_root != null

	if _classic_study_root != null:
		_c_cat_head = _find(_classic_study_root, "CatHead") as Node3D
		if _c_cat_head != null:
			_c_cat_head_base = _c_cat_head.rotation
		_c_quill_pivot = _find(_classic_study_root, "QuillPivot") as Node3D
		if _c_quill_pivot != null:
			_c_quill_base_pos = _c_quill_pivot.position
			_c_quill_base_rot = _c_quill_pivot.rotation
		_classic_study_lamp = OmniLight3D.new()
		_classic_study_lamp.light_color = Color("#ff9f5e")
		_classic_study_lamp.light_energy = 1.8
		_classic_study_lamp.omni_range = 5.2
		_classic_study_lamp.omni_attenuation = 1.4
		_classic_study_lamp.position = Vector3(-2.39, 2.34, -0.34)
		_classic_study_lamp.shadow_enabled = true
		_classic_study_lamp.shadow_blur = 1.6
		_classic_study_root.add_child(_classic_study_lamp)

	if _classic_portal_root != null:
		for i in range(1, 6):
			var ring := _find(_classic_portal_root, "PortalRing_%d" % i) as Node3D
			if ring != null:
				_portal_rings.append(ring)
				_portal_base_scale.append(ring.scale)
			var top_gem := _find(_classic_portal_root, "PortalTopGem_%d" % i) as Node3D
			if top_gem != null:
				_portal_gems.append(top_gem)
				_portal_gem_base.append(top_gem.position)
		_compass_ring = _find(_classic_portal_root, "CompassRing") as Node3D
		var pcols := [Color("#ff8a3d"), Color("#6a9bff"), Color("#4fe6b2"), Color("#ffd05a"), Color("#ff6a6f")]
		var ppos := [Vector3(-6.4, 2.7, -1.9), Vector3(-3.2, 2.9, 0.9), Vector3(0.0, 2.7, -1.6), Vector3(3.2, 2.9, 0.95), Vector3(6.4, 2.6, -1.45)]
		for i in range(5):
			var ol := OmniLight3D.new()
			ol.light_color = pcols[i]
			ol.light_energy = 1.15
			ol.omni_range = 5.5
			ol.omni_attenuation = 1.8
			ol.position = ppos[i]
			ol.shadow_enabled = false
			_classic_portal_root.add_child(ol)
			portal_lights.append(ol)

	if _classic_archive_root != null:
		_book_orbit = _find(_classic_archive_root, "BookOrbit") as Node3D
		_orbit_a = _find(_classic_archive_root, "OrbitRing_A") as Node3D
		_orbit_b = _find(_classic_archive_root, "OrbitRing_B") as Node3D
		_crystal_root = _find(_classic_archive_root, "ArchiveCrystalRoot") as Node3D
		if _crystal_root != null:
			_crystal_base_y = _crystal_root.position.y
		_archive_quill = _find(_classic_archive_root, "ArchiveQuillRoot") as Node3D
		if _archive_quill != null:
			_archive_quill_base_y = _archive_quill.position.y
		_classic_archive_glow = OmniLight3D.new()
		_classic_archive_glow.light_color = Color("#4fd8ff")
		_classic_archive_glow.light_energy = 1.2
		_classic_archive_glow.omni_range = 8.0
		_classic_archive_glow.omni_attenuation = 1.6
		_classic_archive_glow.position = Vector3(0.0, 2.6, 0.0)
		_classic_archive_glow.shadow_enabled = false
		_classic_archive_root.add_child(_classic_archive_glow)
	_refresh_anim_refs()


func _refresh_anim_refs() -> void:
	if backdrop == "classic":
		_cat_head = _c_cat_head
		_cat_head_base = _c_cat_head_base
		_quill_pivot = _c_quill_pivot
		_quill_base_pos = _c_quill_base_pos
		_quill_base_rot = _c_quill_base_rot
	else:
		_cat_head = _p_cat_head
		_cat_head_base = _p_cat_head_base
		_quill_pivot = _p_quill_pivot
		_quill_base_pos = _p_quill_base_pos
		_quill_base_rot = _p_quill_base_rot


## Switch 3D art set: "painted" (v4.0 default) or "classic" (v3.1 fallback, lazily loaded).
func set_backdrop(kind: String) -> void:
	var k: String = "classic" if kind == "classic" else "painted"
	if k == backdrop and (k != "classic" or _classic_loaded):
		return
	backdrop = k
	if backdrop == "classic":
		_ensure_classic_loaded()
	_refresh_anim_refs()
	_apply_mode(mode, variant, true)


func get_backdrop() -> String:
	return backdrop


func get_camera() -> Camera3D:
	return camera

## Apply an in-game quality preset (called by Game.gd whenever settings change).
func apply_quality(settings: Dictionary) -> void:
	_quality = settings.duplicate()
	var q: String = str(_quality.get("quality", "high"))
	var scale: float = 1.0
	var msaa: int = Viewport.MSAA_2X
	var glow_on: bool = true
	var ssao_on: bool = true
	var shadow_on: bool = true
	var particles_on: bool = true
	match q:
		"ultra":
			scale = 1.0
			msaa = Viewport.MSAA_4X
		"high":
			scale = 1.0
			msaa = Viewport.MSAA_2X
		"medium":
			scale = 0.86
			msaa = Viewport.MSAA_DISABLED
			ssao_on = false
		"low":
			scale = 0.70
			msaa = Viewport.MSAA_DISABLED
			glow_on = false
			ssao_on = false
			shadow_on = false
			particles_on = false
		_:
			pass
	# explicit per-effect toggles can further refine a preset
	glow_on = glow_on and bool(_quality.get("glow", true))
	ssao_on = ssao_on and bool(_quality.get("ssao", true))
	shadow_on = shadow_on and bool(_quality.get("shadows", true))
	particles_on = particles_on and bool(_quality.get("particles", true))
	_q_glow = glow_on
	_q_ssao = ssao_on
	_q_shadows = shadow_on
	_q_particles = particles_on
	if is_inside_tree():
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.scaling_3d_scale = scale
			vp.msaa_3d = msaa
	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		env.glow_enabled = _q_glow
		env.ssao_enabled = _q_ssao
	if key_light != null:
		key_light.shadow_enabled = _q_shadows
	_sync_particles()
	# v4.0 painterly post-process: preset from ART_BIBLE §4; "low" tier auto-disables the filter.
	if painterly == null:
		_build_painterly()
	if painterly != null:
		painterly.apply_quality(q, _quality)


func _build_painterly() -> void:
	if painterly != null:
		return
	painterly = PainterlyScript.new()
	painterly.name = "PainterlyPost"
	add_child(painterly)


## v4.0 R01 public API: override painterly uniforms at runtime (see scripts/Painterly.gd set_params).
func set_painterly_params(params: Dictionary) -> void:
	if painterly == null:
		_build_painterly()
	if painterly != null:
		painterly.set_params(params)


func get_painterly_params() -> Dictionary:
	if painterly == null:
		return {}
	return painterly.get_params()


func _sync_particles() -> void:
	var painted: bool = backdrop != "classic"
	var on_study: bool = mode == "study" and _q_particles and painted
	var on_campaign: bool = (not painted) and (mode == "campaign" or mode == "crpg" or mode == "town") and _q_particles
	var on_archive: bool = mode == "archive" and _q_particles and (not painted)
	var on_town: bool = painted and (mode == "town" or mode == "campaign" or mode == "crpg") and _q_particles
	var on_archive_warm: bool = mode == "archive" and _q_particles and painted
	if particles_study != null:
		particles_study.emitting = on_study
		particles_study.visible = on_study
	if particles_campaign != null:
		particles_campaign.emitting = on_campaign
		particles_campaign.visible = on_campaign
	if particles_archive != null:
		particles_archive.emitting = on_archive
		particles_archive.visible = on_archive
	if particles_town != null:
		particles_town.emitting = on_town
		particles_town.visible = on_town
	if particles_archive_warm != null:
		particles_archive_warm.emitting = on_archive_warm
		particles_archive_warm.visible = on_archive_warm
	# R20 town atmosphere: rain streaks + drifting mist follow the particle toggle (off at low tier).
	var on_town_rain: bool = painted and (mode == "town" or mode == "campaign" or mode == "crpg") and _q_particles
	if particles_town_rain != null:
		particles_town_rain.emitting = on_town_rain
		particles_town_rain.visible = on_town_rain
	for m in _town_mist:
		var mn: Node3D = m.get("node")
		if mn != null and is_instance_valid(mn):
			mn.visible = on_town_rain


func set_mode(new_mode: String, new_variant: String = "") -> void:
	_apply_mode(new_mode, new_variant, false)


func _apply_sky_theme(painted: bool) -> void:
	if _sky_mat == null:
		return
	var pal: Dictionary = SKY_PAINTED if painted else SKY_CLASSIC
	for k in pal.keys():
		_sky_mat.set_shader_parameter(k, pal[k])


func _set_lights_style(style: String) -> void:
	match style:
		"study":
			key_light.light_color = Color("#f2e0c4")
			key_light.light_energy = 1.42
			key_light.rotation_degrees = Vector3(-42, -32, 0)
			fill_light.light_color = Color("#e0a56a")
			fill_light.light_energy = 0.62
			fill_light.rotation_degrees = Vector3(-18, 138, 0)
			rim_light.light_color = Color("#6f8f9a")
			rim_light.light_energy = 0.75
			rim_light.rotation_degrees = Vector3(-22, 190, 0)
		"town":
			key_light.light_color = Color("#dbe8dd")
			key_light.light_energy = 1.22
			key_light.rotation_degrees = Vector3(-50, -34, 0)
			fill_light.light_color = Color("#ffb672")
			fill_light.light_energy = 0.40
			fill_light.rotation_degrees = Vector3(-20, 142, 0)
			rim_light.light_color = Color("#6f8f9a")
			rim_light.light_energy = 0.62
			rim_light.rotation_degrees = Vector3(-24, 196, 0)
		"archive":
			key_light.light_color = Color("#dcebe2")
			key_light.light_energy = 1.25
			key_light.rotation_degrees = Vector3(-44, -32, 0)
			fill_light.light_color = Color("#ffb672")
			fill_light.light_energy = 0.38
			fill_light.rotation_degrees = Vector3(-18, 138, 0)
			rim_light.light_color = Color("#6f8f9a")
			rim_light.light_energy = 0.62
			rim_light.rotation_degrees = Vector3(-22, 190, 0)
		"classic_study":
			key_light.light_color = Color("#ffe2c6")
			key_light.light_energy = 1.42
			key_light.rotation_degrees = Vector3(-42, -32, 0)
			fill_light.light_color = Color("#7ba6ff")
			fill_light.light_energy = 0.48
			fill_light.rotation_degrees = Vector3(-18, 138, 0)
			rim_light.light_color = Color("#5cd9ff")
			rim_light.light_energy = 0.52
			rim_light.rotation_degrees = Vector3(-22, 190, 0)
		"classic_crpg":
			key_light.light_color = Color("#ffe2c6")
			key_light.light_energy = 1.38
			key_light.rotation_degrees = Vector3(-42, -32, 0)
			fill_light.light_color = Color("#7ba6ff")
			fill_light.light_energy = 0.66
			fill_light.rotation_degrees = Vector3(-18, 138, 0)
			rim_light.light_color = Color("#5cd9ff")
			rim_light.light_energy = 0.58
			rim_light.rotation_degrees = Vector3(-22, 190, 0)
		"classic_campaign":
			key_light.light_color = Color("#ffe2c6")
			key_light.light_energy = 1.2
			key_light.rotation_degrees = Vector3(-42, -32, 0)
			fill_light.light_color = Color("#7ba6ff")
			fill_light.light_energy = 0.6
			fill_light.rotation_degrees = Vector3(-18, 138, 0)
			rim_light.light_color = Color("#5cd9ff")
			rim_light.light_energy = 0.6
			rim_light.rotation_degrees = Vector3(-22, 190, 0)
		"classic_archive":
			key_light.light_color = Color("#ffe2c6")
			key_light.light_energy = 1.15
			key_light.rotation_degrees = Vector3(-42, -32, 0)
			fill_light.light_color = Color("#7ba6ff")
			fill_light.light_energy = 0.55
			fill_light.rotation_degrees = Vector3(-18, 138, 0)
			rim_light.light_color = Color("#5cd9ff")
			rim_light.light_energy = 0.62
			rim_light.rotation_degrees = Vector3(-22, 190, 0)


func _apply_mode(new_mode: String, new_variant: String, instant: bool) -> void:
	mode = new_mode
	variant = new_variant
	var painted: bool = backdrop != "classic"
	# legacy "crpg" maps onto the painted town in adventure framing
	if mode == "crpg" and painted:
		mode = "town"
		if variant == "":
			variant = "adventure"
	var show_study: bool = mode == "study"
	var show_town: bool = painted and (mode == "town" or mode == "campaign" or mode == "crpg")
	var show_portal: bool = (not painted) and (mode == "town" or mode == "campaign" or mode == "crpg")
	var show_archive: bool = mode == "archive"

	if study_root != null:
		study_root.visible = painted and show_study
	if _classic_study_root != null:
		_classic_study_root.visible = (not painted) and show_study
	if town_root != null:
		town_root.visible = show_town
	if _classic_portal_root != null:
		_classic_portal_root.visible = show_portal
	if archive_root != null:
		archive_root.visible = painted and show_archive
	if _classic_archive_root != null:
		_classic_archive_root.visible = (not painted) and show_archive
	if starfield != null:
		if painted:
			starfield.visible = not show_town
		else:
			starfield.visible = mode != "campaign"
	_apply_sky_theme(painted)

	var env := world_env.environment
	if show_study:
		_cam_fov = 34.0
		_cam_parallax = 1.0
		if painted:
			_set_lights_style("study")
			_study_base_pos = Vector3(2.45, -0.35, 0.10)
			_study_scale = 0.78
			_cam_base_pos = Vector3(0.25, 3.15, 11.0)
			_cam_base_look = Vector3(0.55, 1.25, 0.0)
			if variant == "studio":
				_study_base_pos = Vector3(2.35, -0.42, 0.10)
				_study_scale = 0.80
				_cam_base_pos = Vector3(0.25, 3.25, 11.2)
				_cam_base_look = Vector3(0.45, 1.28, 0.0)
				_cam_parallax = 0.9
			elif variant != "launch":
				_study_base_pos = Vector3(2.25, -0.45, 0.10)
				_study_scale = 0.80
				_cam_base_pos = Vector3(0.25, 3.22, 11.0)
				_cam_base_look = Vector3(0.40, 1.30, 0.0)
			if study_root != null:
				study_root.position = _study_base_pos
				study_root.scale = Vector3(_study_scale, _study_scale, _study_scale)
				study_root.rotation = Vector3.ZERO
			env.ambient_light_color = Color("#5e7a6c")
			env.ambient_light_energy = 0.58
			env.fog_light_color = Color("#123029")
			env.fog_light_energy = 0.55
			env.fog_density = 0.0034
			env.glow_intensity = 0.50
			env.tonemap_exposure = 1.06
			env.adjustment_brightness = 1.02
			env.adjustment_contrast = 1.05
			env.adjustment_saturation = 1.05
		else:
			_set_lights_style("classic_study")
			_study_scale = 0.94
			if variant == "launch":
				_study_base_pos = Vector3(2.22, -0.10, 0.0)
				_cam_base_pos = Vector3(0.25, 3.22, 10.9)
				_cam_base_look = Vector3(0.18, 1.58, 0.0)
				_study_scale = 0.93
			elif variant == "studio":
				_study_base_pos = Vector3(1.55, -0.32, 0.0)
				_cam_base_pos = Vector3(0.25, 3.30, 11.2)
				_cam_base_look = Vector3(0.15, 1.52, 0.0)
				_study_scale = 0.95
			else:
				_study_base_pos = Vector3(2.05, -0.20, 0.0)
				_cam_base_pos = Vector3(0.25, 3.22, 11.0)
				_cam_base_look = Vector3(0.18, 1.56, 0.0)
				_study_scale = 0.93
			if _classic_study_root != null:
				_classic_study_root.position = _study_base_pos
				_classic_study_root.scale = Vector3(_study_scale, _study_scale, _study_scale)
				_classic_study_root.rotation = Vector3.ZERO
			env.ambient_light_color = Color("#8296e8")
			env.ambient_light_energy = 0.40
			env.fog_light_color = Color("#0b1226")
			env.fog_light_energy = 0.50
			env.fog_density = 0.0032
			env.glow_intensity = 0.48
			env.tonemap_exposure = 1.02
			env.adjustment_brightness = 1.0
			env.adjustment_contrast = 1.06
			env.adjustment_saturation = 1.08
	elif show_town:
		# Painted five-gates town: isometric camera over the harbour plaza (adventure uses r≈8.3m island).
		_set_lights_style("town")
		if town_root != null:
			town_root.position = Vector3(0.0, 0.0, 0.0)
			town_root.scale = Vector3.ONE
			town_root.rotation = Vector3.ZERO
		if mode == "campaign":
			_cam_fov = 36.0
			_cam_parallax = 0.42
			_cam_base_pos = Vector3(0.0, 21.6, 21.8)
			_cam_base_look = Vector3(0.0, 1.10, -0.90)
		else:
			_cam_fov = 36.0
			_cam_parallax = 0.12
			_cam_base_pos = Vector3(0.0, 20.2, 20.4)
			_cam_base_look = Vector3(0.0, 1.15, -1.10)
		env.ambient_light_color = Color("#4a685c")
		env.ambient_light_energy = 0.64
		env.fog_light_color = Color("#1b3a33")
		env.fog_light_energy = 0.66
		_town_fog_energy_base = 0.66
		_town_fog_base = 0.0056 if mode == "campaign" else 0.0064
		env.fog_density = _town_fog_base
		env.fog_sky_affect = 0.22
		env.fog_aerial_perspective = 0.45
		env.glow_intensity = 0.62
		env.tonemap_exposure = 1.06
		env.adjustment_brightness = 1.03
		env.adjustment_contrast = 1.05
		env.adjustment_saturation = 1.06
	elif show_portal:
		# Classic v3.1 portal islands fallback.
		env.ambient_light_color = Color("#8296e8")
		env.fog_light_color = Color("#0b1226")
		env.tonemap_exposure = 1.02
		env.adjustment_brightness = 1.0
		env.adjustment_contrast = 1.06
		env.adjustment_saturation = 1.08
		if mode == "crpg":
			_set_lights_style("classic_crpg")
			_cam_fov = 35.0
			_cam_parallax = 0.10
			_cam_base_pos = Vector3(0.0, 14.2, 14.4)
			_cam_base_look = Vector3(0.0, 0.35, -0.85)
			if _classic_portal_root != null:
				_classic_portal_root.position = Vector3(0.0, 0.36, 0.0)
			env.ambient_light_energy = 0.50
			env.fog_density = 0.0032
			env.glow_intensity = 0.58
		else:
			_set_lights_style("classic_campaign")
			_cam_fov = 37.0
			_cam_parallax = 0.45
			_cam_base_pos = Vector3(0.0, 13.0, 16.3)
			_cam_base_look = Vector3(0.0, 0.95, -0.45)
			if _classic_portal_root != null:
				_classic_portal_root.position = Vector3(0.0, -0.35, 0.0)
			env.ambient_light_energy = 0.48
			env.fog_density = 0.0038
			env.glow_intensity = 0.55
	elif show_archive:
		if painted:
			_set_lights_style("archive")
			_cam_fov = 34.0
			_cam_parallax = 0.7
			_cam_base_pos = Vector3(0.25, 3.85, 11.5)
			_cam_base_look = Vector3(0.40, 1.35, 0.0)
			if archive_root != null:
				archive_root.position = Vector3(3.95, -0.85, -0.50)
				archive_root.scale = Vector3(0.30, 0.30, 0.30)
				archive_root.rotation = Vector3(0.0, 0.10, 0.0)
			env.ambient_light_color = Color("#456457")
			env.ambient_light_energy = 0.58
			env.fog_light_color = Color("#132920")
			env.fog_light_energy = 0.55
			env.fog_density = 0.0040
			env.glow_intensity = 0.56
			env.tonemap_exposure = 1.05
			env.adjustment_brightness = 1.02
			env.adjustment_contrast = 1.05
			env.adjustment_saturation = 1.05
		else:
			_set_lights_style("classic_archive")
			_cam_fov = 34.0
			_cam_parallax = 0.7
			_cam_base_pos = Vector3(0.2, 4.0, 11.4)
			_cam_base_look = Vector3(0.15, 1.6, 0.0)
			if _classic_archive_root != null:
				_classic_archive_root.position = Vector3(3.05, -0.05, -1.3)
				_classic_archive_root.scale = Vector3(0.55, 0.55, 0.55)
				_classic_archive_root.rotation = Vector3.ZERO
			env.ambient_light_color = Color("#8296e8")
			env.ambient_light_energy = 0.44
			env.fog_light_color = Color("#0b1226")
			env.fog_light_energy = 0.50
			env.fog_density = 0.0034
			env.glow_intensity = 0.5
			env.tonemap_exposure = 1.02
			env.adjustment_brightness = 1.0
			env.adjustment_contrast = 1.06
			env.adjustment_saturation = 1.08
	camera.fov = _cam_fov
	if instant:
		camera.position = _cam_base_pos
		camera.look_at(_cam_base_look, Vector3.UP)
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = _q_glow
		world_env.environment.ssao_enabled = _q_ssao
	if key_light != null:
		key_light.shadow_enabled = _q_shadows
	_sync_particles()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var vp_size: Vector2 = get_viewport().get_visible_rect().size
		if vp_size.x > 1.0 and vp_size.y > 1.0:
			mouse = Vector2((event.position.x / vp_size.x - 0.5) * 2.0, (event.position.y / vp_size.y - 0.5) * 2.0)


func _process(delta: float) -> void:
	t += delta
	if camera != null:
		var breathe := Vector3(sin(t * 0.31) * 0.05, sin(t * 0.43 + 1.0) * 0.035, sin(t * 0.23) * 0.05)
		var desired: Vector3 = _cam_base_pos + Vector3(mouse.x * 0.42, -mouse.y * 0.24, 0.0) * _cam_parallax + breathe
		camera.position = camera.position.lerp(desired, clampf(delta * 3.0, 0.0, 1.0))
		var look_target: Vector3 = _cam_base_look + Vector3(mouse.x * 0.22, -mouse.y * 0.14, 0.0) * _cam_parallax + breathe * 0.25
		camera.look_at(look_target, Vector3.UP)
		camera.fov = lerpf(camera.fov, _cam_fov + sin(t * 0.27) * 0.25, clampf(delta * 4.0, 0.0, 1.0))

	var painted: bool = backdrop != "classic"
	var sr: Node3D = _classic_study_root if not painted else study_root
	if mode == "study" and sr != null and sr.visible:
		sr.position.y = _study_base_pos.y + sin(t * 0.75) * 0.05
		if _cat_head != null:
			var target_y: float = _cat_head_base.y + mouse.x * 0.42 + sin(t * 0.37) * 0.045
			var target_x: float = _cat_head_base.x - mouse.y * 0.17 + sin(t * 0.52) * 0.025
			_cat_head.rotation.y = lerp_angle(_cat_head.rotation.y, target_y, clampf(delta * 4.0, 0.0, 1.0))
			_cat_head.rotation.x = lerp_angle(_cat_head.rotation.x, target_x, clampf(delta * 4.0, 0.0, 1.0))
		if _quill_pivot != null:
			_quill_pivot.position.y = _quill_base_pos.y + sin(t * 1.2) * 0.075
			_quill_pivot.rotation.y = _quill_base_rot.y + sin(t * 0.55) * 0.20
			_quill_pivot.rotation.z = _quill_base_rot.z + sin(t * 0.75 + 0.8) * 0.055
	elif painted and town_root != null and town_root.visible:
		_atmo_t = t
		for i in range(_town_lights.size()):
			var tl: OmniLight3D = _town_lights[i]
			var be: float = float(tl.get_meta("base_energy", 1.0))
			tl.light_energy = be * town_lamp_flicker(t, i)
		# drifting low mist patches
		for m in _town_mist:
			var mnode: Node3D = m.get("node")
			if mnode == null or not is_instance_valid(mnode):
				continue
			var base: Vector3 = m.get("base", Vector3.ZERO)
			var ph: float = float(m.get("phase", 0.0))
			var drift: Vector2 = m.get("drift", Vector2(0.5, 0.2))
			mnode.position = Vector3(
				base.x + sin(t * 0.11 + ph) * drift.x,
				base.y + sin(t * 0.23 + ph * 1.3) * 0.12,
				base.z + cos(t * 0.09 + ph * 0.7) * drift.y)
			mnode.rotation.y = sin(t * 0.07 + ph) * 0.35
		# warm lamp reflections shimmer on the wet cobbles
		for li in range(_town_lamp_streaks.size()):
			var ls: MeshInstance3D = _town_lamp_streaks[li]
			if ls == null or not is_instance_valid(ls):
				continue
			var f: float = town_lamp_flicker(t, li)
			ls.scale = Vector3(0.92 + 0.10 * f, 1.0, 0.94 + 0.12 * f)
		# depth fog breathes slowly (ink-green ↔ mist-blue)
		if world_env != null and world_env.environment != null:
			world_env.environment.fog_density = _town_fog_base * (1.0 + 0.07 * sin(t * 0.23))
			world_env.environment.fog_light_energy = _town_fog_energy_base * (1.0 + 0.08 * sin(t * 0.19 + 1.0))
		if mode == "campaign":
			town_root.rotation.y = sin(t * 0.11) * 0.03
		else:
			town_root.rotation.y = 0.0
	elif (not painted) and portal_root != null and portal_root.visible:
		for i in range(_portal_rings.size()):
			var ring: Node3D = _portal_rings[i]
			var base_s: Vector3 = _portal_base_scale[i]
			var pulse: float = 1.0 + sin(t * 1.35 + i * 0.9) * 0.03
			ring.scale = base_s * pulse
		for i in range(_portal_gems.size()):
			var gem: Node3D = _portal_gems[i]
			gem.rotation.y = sin(t * 0.8 + i) * 0.38
			gem.position.y = _portal_gem_base[i].y + sin(t * 1.1 + i * 0.8) * 0.085
		if _compass_ring != null:
			_compass_ring.rotation.y = t * 0.032
		for i in range(portal_lights.size()):
			var ol: OmniLight3D = portal_lights[i]
			ol.light_energy = 1.05 + sin(t * 1.6 + i * 1.3) * 0.22
	elif mode == "archive":
		if painted and archive_root != null and archive_root.visible:
			archive_root.rotation.y = 0.10 + sin(t * 0.11) * 0.045
			if archive_glow != null:
				archive_glow.light_energy = 2.1 + sin(t * 1.6) * 0.22
		elif (not painted) and _classic_archive_root != null and _classic_archive_root.visible:
			_classic_archive_root.rotation.y = sin(t * 0.11) * 0.07
			if _book_orbit != null:
				_book_orbit.rotation.y = -t * 0.16
				_book_orbit.position.y = 2.28 + sin(t * 0.7) * 0.06
			if _orbit_a != null:
				_orbit_a.rotation.y = t * 0.11
			if _orbit_b != null:
				_orbit_b.rotation.y = -t * 0.09
			if _crystal_root != null:
				_crystal_root.rotation.y = t * 0.42
				_crystal_root.position.y = _crystal_base_y + sin(t * 1.15) * 0.09
			if _archive_quill != null:
				_archive_quill.position.y = _archive_quill_base_y + sin(t * 0.9 + 1.0) * 0.11


func get_debug_info() -> Dictionary:
	var meshes: int = 0
	var lights: int = 0
	var root: Node3D = null
	var painted: bool = backdrop != "classic"
	if mode == "study":
		root = study_root if painted else _classic_study_root
	elif mode == "archive":
		root = archive_root if painted else _classic_archive_root
	else:
		root = town_root if painted else _classic_portal_root
	if root != null:
		var stack: Array = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			if n is MeshInstance3D:
				meshes += 1
			if n is Light3D:
				lights += 1
			for c in n.get_children():
				stack.append(c)
	return {
		"mode": mode, "variant": variant, "loaded": _load_ok, "backdrop": backdrop,
		"meshes": meshes, "lights": lights,
		"cam": [snappedf(camera.position.x, 0.01), snappedf(camera.position.y, 0.01), snappedf(camera.position.z, 0.01)],
		"visible_study": study_root != null and study_root.visible,
		"visible_campaign": (portal_root != null and portal_root.visible) or (town_root != null and town_root.visible and mode == "campaign"),
		"visible_town": town_root != null and town_root.visible,
		"visible_portal": portal_root != null and portal_root.visible,
		"visible_archive": archive_root != null and archive_root.visible,
		"cat_head": _cat_head != null, "book_orbit": _book_orbit != null,
		"painterly": get_painterly_params(),
		"atmosphere": town_atmosphere_info()
	}