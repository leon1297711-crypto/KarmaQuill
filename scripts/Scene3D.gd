extends Node3D
class_name KQScene3D
## Real-time 3D backdrop built from Blender-exported high-detail GLBs (v3).
## study_island.glb   -> launch / home / studio   (desk island, scholar cat, easel, bookshelf)
## portal_islands.glb -> campaign                 (compass dais, 5 themed portal islands, path)
## archive_orbit.glb  -> archive / real / persona (library island, crystal, orbit books, starmap arches)
## Forward+ renderer with ACES tonemapping, glow, SSAO, sky shader and GPU particles.

const PainterlyScript := preload("res://scripts/Painterly.gd")

var camera: Camera3D
var world_env: WorldEnvironment
var painterly = null  # KQPainterly: oil-paint post-process on its own CanvasLayer(0), below UI(1)
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var rim_light: DirectionalLight3D
var study_root: Node3D
var portal_root: Node3D
var archive_root: Node3D
var study_lamp: OmniLight3D
var archive_glow: OmniLight3D
var starfield: MultiMeshInstance3D
var particles_study: GPUParticles3D
var particles_campaign: GPUParticles3D
var particles_archive: GPUParticles3D
var portal_lights: Array = []

var mode: String = "study"
var variant: String = "launch"
var t: float = 0.0
var mouse: Vector2 = Vector2.ZERO

var _cam_base_pos: Vector3 = Vector3(0.25, 3.25, 10.9)
var _cam_base_look: Vector3 = Vector3(0.15, 1.55, 0.0)
var _cam_fov: float = 34.0
var _cam_parallax: float = 1.0
var _study_base_pos: Vector3 = Vector3(1.65, -0.15, 0.0)
var _study_scale: float = 0.94
var _cat_head: Node3D
var _cat_head_base: Vector3
var _quill_pivot: Node3D
var _quill_base_pos: Vector3
var _quill_base_rot: Vector3
var _portal_rings: Array = []
var _portal_gems: Array = []
var _portal_base_scale: Array = []
var _portal_gem_base: Array = []
var _compass_ring: Node3D
var _book_orbit: Node3D
var _orbit_a: Node3D
var _orbit_b: Node3D
var _crystal_root: Node3D
var _crystal_base_y: float
var _archive_quill: Node3D
var _archive_quill_base_y: float
var _load_ok: Dictionary = {"study": false, "campaign": false, "archive": false}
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
	particles_study = _make_particles("StudyFireflies", 34, Vector3(3.4, 1.7, 2.4), Vector3(0.2, 1.9, 0.0), Color("#ffd27a"), Color("#ff9b45"), 1.0, 0.16)
	particles_campaign = _make_particles("CampaignMotes", 58, Vector3(8.2, 1.6, 4.2), Vector3(0.0, 2.2, 0.0), Color("#fff0c8"), Color("#7fe6ff"), 1.1, 0.22)
	particles_archive = _make_particles("ArchiveMotes", 42, Vector3(3.6, 2.2, 2.6), Vector3(0.0, 2.0, 0.0), Color("#c8fbff"), Color("#8f9dff"), 1.0, 0.18)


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


func _load_models() -> void:
	study_root = _instance_glb("res://assets/models/study_island.glb", "StudyScene")
	portal_root = _instance_glb("res://assets/models/portal_islands.glb", "CampaignScene")
	archive_root = _instance_glb("res://assets/models/archive_orbit.glb", "ArchiveScene")
	_load_ok["study"] = study_root != null
	_load_ok["campaign"] = portal_root != null
	_load_ok["archive"] = archive_root != null

	if study_root != null:
		_cat_head = _find(study_root, "CatHead") as Node3D
		if _cat_head != null:
			_cat_head_base = _cat_head.rotation
		_quill_pivot = _find(study_root, "QuillPivot") as Node3D
		if _quill_pivot != null:
			_quill_base_pos = _quill_pivot.position
			_quill_base_rot = _quill_pivot.rotation
		study_lamp = OmniLight3D.new()
		study_lamp.light_color = Color("#ff9f5e")
		study_lamp.light_energy = 1.8
		study_lamp.omni_range = 5.2
		study_lamp.omni_attenuation = 1.4
		study_lamp.position = Vector3(-2.39, 2.34, -0.34)
		study_lamp.shadow_enabled = true
		study_lamp.shadow_blur = 1.6
		study_root.add_child(study_lamp)

	if portal_root != null:
		for i in range(1, 6):
			var ring := _find(portal_root, "PortalRing_%d" % i) as Node3D
			if ring != null:
				_portal_rings.append(ring)
				_portal_base_scale.append(ring.scale)
			var top_gem := _find(portal_root, "PortalTopGem_%d" % i) as Node3D
			if top_gem != null:
				_portal_gems.append(top_gem)
				_portal_gem_base.append(top_gem.position)
		_compass_ring = _find(portal_root, "CompassRing") as Node3D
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
			portal_root.add_child(ol)
			portal_lights.append(ol)

	if archive_root != null:
		_book_orbit = _find(archive_root, "BookOrbit") as Node3D
		_orbit_a = _find(archive_root, "OrbitRing_A") as Node3D
		_orbit_b = _find(archive_root, "OrbitRing_B") as Node3D
		_crystal_root = _find(archive_root, "ArchiveCrystalRoot") as Node3D
		if _crystal_root != null:
			_crystal_base_y = _crystal_root.position.y
		_archive_quill = _find(archive_root, "ArchiveQuillRoot") as Node3D
		if _archive_quill != null:
			_archive_quill_base_y = _archive_quill.position.y
		archive_glow = OmniLight3D.new()
		archive_glow.light_color = Color("#4fd8ff")
		archive_glow.light_energy = 1.2
		archive_glow.omni_range = 8.0
		archive_glow.omni_attenuation = 1.6
		archive_glow.position = Vector3(0.0, 2.6, 0.0)
		archive_glow.shadow_enabled = false
		archive_root.add_child(archive_glow)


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
	if particles_study != null:
		var on: bool = mode == "study" and _q_particles
		particles_study.emitting = on
		particles_study.visible = on
	if particles_campaign != null:
		var on2: bool = (mode == "campaign" or mode == "crpg") and _q_particles
		particles_campaign.emitting = on2
		particles_campaign.visible = on2
	if particles_archive != null:
		var on3: bool = mode == "archive" and _q_particles
		particles_archive.emitting = on3
		particles_archive.visible = on3

func set_mode(new_mode: String, new_variant: String = "") -> void:
	_apply_mode(new_mode, new_variant, false)


func _apply_mode(new_mode: String, new_variant: String, instant: bool) -> void:
	mode = new_mode
	variant = new_variant
	var show_study: bool = mode == "study"
	var show_campaign: bool = mode == "campaign"
	var show_crpg: bool = mode == "crpg"
	var show_portal: bool = show_campaign or show_crpg
	var show_archive: bool = mode == "archive"
	if study_root != null:
		study_root.visible = show_study
	if portal_root != null:
		portal_root.visible = show_portal
	if archive_root != null:
		archive_root.visible = show_archive
	if particles_study != null:
		particles_study.emitting = show_study and _q_particles
		particles_study.visible = show_study and _q_particles
	if particles_campaign != null:
		particles_campaign.emitting = show_portal and _q_particles
		particles_campaign.visible = show_portal and _q_particles
	if particles_archive != null:
		particles_archive.emitting = show_archive and _q_particles
		particles_archive.visible = show_archive and _q_particles
	if starfield != null:
		starfield.visible = not show_campaign

	var env := world_env.environment
	if show_study:
		_cam_fov = 34.0
		_cam_parallax = 1.0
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
		if study_root != null:
			study_root.position = _study_base_pos
			study_root.scale = Vector3(_study_scale, _study_scale, _study_scale)
		key_light.light_energy = 1.42
		fill_light.light_energy = 0.48
		rim_light.light_energy = 0.52
		env.ambient_light_energy = 0.40
		env.fog_density = 0.0032
		env.glow_intensity = 0.48
	elif show_crpg:
		# CRPG: isometric 3/4 view over the giant compass plaza; dais top sits at y≈0.02.
		_cam_fov = 35.0
		_cam_parallax = 0.10
		_cam_base_pos = Vector3(0.0, 14.2, 14.4)
		_cam_base_look = Vector3(0.0, 0.35, -0.85)
		if portal_root != null:
			portal_root.position = Vector3(0.0, 0.36, 0.0)
		key_light.light_energy = 1.38
		fill_light.light_energy = 0.66
		rim_light.light_energy = 0.58
		env.ambient_light_energy = 0.50
		env.fog_density = 0.0032
		env.glow_intensity = 0.58
	elif show_campaign:
		_cam_fov = 37.0
		_cam_parallax = 0.45
		_cam_base_pos = Vector3(0.0, 13.0, 16.3)
		_cam_base_look = Vector3(0.0, 0.95, -0.45)
		if portal_root != null:
			portal_root.position = Vector3(0.0, -0.35, 0.0)
		key_light.light_energy = 1.2
		fill_light.light_energy = 0.6
		rim_light.light_energy = 0.6
		env.ambient_light_energy = 0.48
		env.fog_density = 0.0038
		env.glow_intensity = 0.55
	elif show_archive:
		_cam_fov = 34.0
		_cam_parallax = 0.7
		_cam_base_pos = Vector3(0.2, 4.0, 11.4)
		_cam_base_look = Vector3(0.15, 1.6, 0.0)
		if archive_root != null:
			archive_root.position = Vector3(3.05, -0.05, -1.3)
			archive_root.scale = Vector3(0.55, 0.55, 0.55)
		key_light.light_energy = 1.15
		fill_light.light_energy = 0.55
		rim_light.light_energy = 0.62
		env.ambient_light_energy = 0.44
		env.fog_density = 0.0034
		env.glow_intensity = 0.5
	camera.fov = _cam_fov
	if instant:
		camera.position = _cam_base_pos
		camera.look_at(_cam_base_look, Vector3.UP)
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = _q_glow
		world_env.environment.ssao_enabled = _q_ssao
	if key_light != null:
		key_light.shadow_enabled = _q_shadows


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

	if mode == "study" and study_root != null and study_root.visible:
		study_root.position.y = _study_base_pos.y + sin(t * 0.75) * 0.05
		if _cat_head != null:
			var target_y: float = _cat_head_base.y + mouse.x * 0.42 + sin(t * 0.37) * 0.045
			var target_x: float = _cat_head_base.x - mouse.y * 0.17 + sin(t * 0.52) * 0.025
			_cat_head.rotation.y = lerp_angle(_cat_head.rotation.y, target_y, clampf(delta * 4.0, 0.0, 1.0))
			_cat_head.rotation.x = lerp_angle(_cat_head.rotation.x, target_x, clampf(delta * 4.0, 0.0, 1.0))
		if _quill_pivot != null:
			_quill_pivot.position.y = _quill_base_pos.y + sin(t * 1.2) * 0.075
			_quill_pivot.rotation.y = _quill_base_rot.y + sin(t * 0.55) * 0.20
			_quill_pivot.rotation.z = _quill_base_rot.z + sin(t * 0.75 + 0.8) * 0.055
	elif (mode == "campaign" or mode == "crpg") and portal_root != null and portal_root.visible:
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
	elif mode == "archive" and archive_root != null and archive_root.visible:
		archive_root.rotation.y = sin(t * 0.11) * 0.07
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
	if mode == "study":
		root = study_root
	elif mode == "campaign" or mode == "crpg":
		root = portal_root
	else:
		root = archive_root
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
		"mode": mode, "variant": variant, "loaded": _load_ok,
		"meshes": meshes, "lights": lights,
		"cam": [snappedf(camera.position.x, 0.01), snappedf(camera.position.y, 0.01), snappedf(camera.position.z, 0.01)],
		"visible_study": study_root != null and study_root.visible,
		"visible_campaign": portal_root != null and portal_root.visible,
		"visible_archive": archive_root != null and archive_root.visible,
		"cat_head": _cat_head != null, "book_orbit": _book_orbit != null,
		"painterly": get_painterly_params()
	}