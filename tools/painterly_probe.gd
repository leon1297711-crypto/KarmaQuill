extends SceneTree
## R01 probe: painterly post-process on/off capture + quality-tier / layer-order checks.
## Usage: godot --path D:/KarmaQuill-godot --script res://tools/painterly_probe.gd

var game: Node
var scene3d: Node
var fails: int = 0

func _check(ok: bool, label: String) -> void:
	if ok:
		print("[painterly] PASS " + label)
	else:
		fails += 1
		print("[painterly] FAIL " + label)

func _shot(path: String) -> void:
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var err: int = img.save_png(path)
	print("[painterly] shot=%s size=%s err=%d" % [path, str(img.get_size()), err])

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/Main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	for i in range(10):
		await process_frame
	game = main.get_node("UI/Game")
	scene3d = main.get_node("Scene3D")
	game.save = game._default_save()
	game.save["tutorial_seen"] = true
	game._apply_settings(false)
	Input.warp_mouse(Vector2(4, 4))

	# --- static checks: layer order, shader loaded, default high enabled
	var p_ui: CanvasLayer = main.get_node("UI")
	var p0: Dictionary = scene3d.get_painterly_params()
	print("[painterly] viewport=%s ui_layer=%d painterly=%s" % [str(root.get_window().size), p_ui.layer, str(p0)])
	_check(scene3d.painterly != null, "Scene3D has painterly node")
	_check(int(p0.get("layer", -1)) == 0, "painterly CanvasLayer is layer 0 (above 3D, below UI)")
	_check(p_ui.layer > 0, "UI CanvasLayer stays above painterly (layer=%d)" % p_ui.layer)
	_check(bool(p0.get("shader_ok", false)), "painterly shader loaded")
	_check(bool(p0.get("enabled", false)), "high quality enables painterly by default")
	_check(int(p0.get("brush_taps", 0)) == 3, "high preset brush_taps=3")

	# --- low quality auto-off, then back on
	scene3d.apply_quality({"quality": "low", "glow": false, "ssao": false, "shadows": false, "particles": false})
	_check(not bool(scene3d.get_painterly_params().get("enabled", true)), "low quality auto-disables painterly")
	scene3d.apply_quality({"quality": "medium", "glow": true, "ssao": false, "shadows": true, "particles": true})
	var pm: Dictionary = scene3d.get_painterly_params()
	_check(bool(pm.get("enabled", false)) and int(pm.get("brush_taps", 0)) == 2, "medium enables painterly with taps=2")
	scene3d.apply_quality({"quality": "ultra", "glow": true, "ssao": true, "shadows": true, "particles": true})
	var pu: Dictionary = scene3d.get_painterly_params()
	_check(bool(pu.get("enabled", false)) and int(pu.get("brush_taps", 0)) == 4, "ultra enables painterly with taps=4")
	scene3d.apply_quality({"quality": "high", "glow": true, "ssao": true, "shadows": true, "particles": true})
	_check(bool(scene3d.get_painterly_params().get("enabled", false)), "restored high enables painterly")

	# --- launch screen on/off
	game.show_screen("launch")
	for i in range(36):
		await process_frame
	await create_timer(0.5).timeout
	await _shot("D:/KarmaQuill-godot/docs/screenshots/v4_round-01_launch.png")
	scene3d.set_painterly_params({"enabled": false})
	_check(not bool(scene3d.get_painterly_params().get("enabled", true)), "set_painterly_params(enabled=false) applied")
	await _shot("D:/KarmaQuill-godot/docs/screenshots/v4_round-01_launch_off.png")
	scene3d.set_painterly_params({"enabled": true})
	_check(bool(scene3d.get_painterly_params().get("enabled", false)), "set_painterly_params(enabled=true) restored")

	# --- adventure (five gates plaza) on/off
	game.show_screen("adventure")
	for i in range(40):
		await process_frame
	await create_timer(0.6).timeout
	Input.warp_mouse(Vector2(4, 4))
	await _shot("D:/KarmaQuill-godot/docs/screenshots/v4_round-01_adventure.png")
	scene3d.set_painterly_params({"enabled": false})
	await _shot("D:/KarmaQuill-godot/docs/screenshots/v4_round-01_adventure_off.png")
	scene3d.set_painterly_params({"enabled": true})

	print("[painterly] DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)