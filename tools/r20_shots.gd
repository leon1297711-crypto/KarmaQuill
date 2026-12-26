extends SceneTree
## R20 probe: 五门镇氛围（雨丝 / 雾 / 灯闪 / 湿地面反射）+ NPC 头顶标记与状态副行 + hover tooltip v4 + 音频。
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r20_shots.gd
##        godot --path D:/KarmaQuill-godot --resolution 1180x700 --script res://tools/r20_shots.gd -- --small

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node
var small_mode: bool = false
var vp: Vector2 = Vector2(1440, 860)
var audit_total: int = 0
var audit_issues: int = 0


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	small_mode = OS.get_cmdline_user_args().has("--small")
	vp = root.get_viewport().get_visible_rect().size
	print("[r20] viewport=", str(vp), " small=", small_mode)
	game.save_path = "res://.cache/r20_shot_save.json"
	_setup_save()
	game.save_path = "res://.cache/r20_shot_save.json"
	game._apply_settings(true)
	game.show_screen("adventure", {"fresh": true})
	game._crpg_sync_world_state()
	await _settle(1.35)

	var s3d = game.scene3d
	var w = game.crpg_world
	var info: Dictionary = s3d.town_atmosphere_info()
	print("[r20] atmosphere=", str(info))
	print("[r20] audio sfx=", str(game.sfx_players.keys()), " ambient_town=", game.ambient_town, " rain_len=", (game.ambient_stream.get_length() if game.ambient_stream != null else -1.0), " loop_mode=", ((game.ambient_stream as AudioStreamWAV).loop_mode if game.ambient_stream is AudioStreamWAV else -1))
	print("[r20] fog_density=", s3d.world_env.environment.fog_density, " fog_base=", s3d._town_fog_base, " lamp0=", s3d._town_lights[0].light_energy, " t=", s3d._atmo_t)
	print("[r20] sfx_counts=", str(game.sfx_counts))

	# ---- nameplates + state captions (all five states visible at once)
	var order: Array = [0, 1, 2, 3, 4]
	for i in range(order.size()):
		var npc: Dictionary = game._crpg_npc_for_stage(i)
		var nid: String = str(npc.get("id", ""))
		if nid == "" or not w.npc_nodes.has(nid):
			continue
		var rec: Dictionary = w.npc_nodes[nid]
		var plate: PanelContainer = rec.get("ui_plate")
		var cap: Label = rec.get("ui_state_lbl")
		var halo: MeshInstance3D = rec.get("marker_halo")
		print("[r20] npc stage=", i, " id=", nid, " state=", game._crpg_stage_state(i), " plate_visible=", plate.visible, " plate_rect=", plate.get_global_rect(), " name=", (rec.get("ui_label") as Label).text, " caption=", (cap.text if cap != null else "?"), " halo_visible=", (halo.visible if halo != null else false))
		if plate != null and plate.visible:
			_audit_single("nameplate_" + nid, plate, plate.get_global_rect())
	_audit_header("adventure")
	_audit_labels("adventure_hud", game.crpg_hud_root, Rect2(Vector2.ZERO, vp))

	# ---- hover the AVAILABLE (stage 3, left-side 讲学猫) NPC → old-paper tooltip v4, clear of other plates
	var ready_npc: Dictionary = game._crpg_npc_for_stage(3)
	var ready_id: String = str(ready_npc.get("id", ""))
	var sp: Vector2 = Vector2(vp.x * 0.5, vp.y * 0.55)
	if w.npc_nodes.has(ready_id):
		var rec2: Dictionary = w.npc_nodes[ready_id]
		var root_n: Node3D = rec2.get("root")
		var cam: Camera3D = s3d.get_camera()
		var wp: Vector3 = root_n.position + Vector3(0.0, 1.35, 0.0)
		if cam != null and not cam.is_position_behind(wp):
			sp = cam.unproject_position(wp)
			print("[r20] hover npc=", ready_id, " world=", wp, " screen=", sp)
	await _move_mouse(sp)
	await _frames(6)
	await create_timer(0.2).timeout
	await _frames(3)
	print("[r20] hover kind=", game.crpg_hover_kind, " id=", game.crpg_hover_id, " tooltip_visible=", (game.crpg_tooltip.visible if game.crpg_tooltip != null else false))
	if game.crpg_tooltip != null:
		print("[r20] tooltip rect=", game.crpg_tooltip.get_global_rect(), " title=", game.crpg_tooltip_title.text, " state=", game.crpg_tooltip_state.text, " sub=", game.crpg_tooltip_sub.text, " action=", game.crpg_tooltip_lbl.text)
		if game.crpg_tooltip.visible:
			_audit_single("tooltip_v4", game.crpg_tooltip, game.crpg_tooltip.get_global_rect())
			var tr: Rect2 = game.crpg_tooltip.get_global_rect()
			var inside: bool = tr.position.x >= 7.0 and tr.position.y >= 68.0 and tr.end.x <= vp.x - 7.0 and tr.end.y <= vp.y - 7.0
			print("[r20] tooltip inside viewport=", inside)

	# ---- shot
	await _shot("atmosphere" if not small_mode else "atmosphere_1180")

	# ---- low quality: rain + mist off (no particles), fog / puddles kept; then restore
	game.save.settings.quality = "low"
	game._apply_settings(true)
	await _settle(0.35)
	var info_low: Dictionary = s3d.town_atmosphere_info()
	print("[r20] low: rain_emitting=", info_low.rain_emitting, " mist_visible=", info_low.mist_visible, " fog_density=", info_low.fog_density, " puddles=", info_low.puddles, " streaks=", info_low.lamp_streaks)
	game.save.settings.quality = "high"
	game._apply_settings(true)
	await _settle(0.25)

	print("[r20] AUDIT total=", audit_total, " issues=", audit_issues)
	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r20_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r20] DONE small=", small_mode, " audit_issues=", audit_issues)
	quit(0)


func _setup_save() -> void:
	var ds = game.get_node("/root/DataStore")
	var rules: Dictionary = ds.rpg_rules()
	var camp: Array = ds.campaign()
	var s: Dictionary = game._default_save()
	# Karma 150 unlocks gates 0..3; gate 4 (Karma 420) stays locked → all five NPC states shown.
	s["karma"] = 150
	s["coins"] = 36
	s["inspiration"] = 2
	s["xp"] = 90
	s["streak"] = 2
	s["best_streak"] = 2
	s["last_day"] = "2026-12-26"
	s["badges"] = ["first_reply", "historian", "diplomat", "judge", "explainer", "karma100", "wordsmith", "polymath"]
	s["stats"] = {"submissions": 9, "total_words": 980, "warnings": 0, "sum_score": 760}
	var cards: Dictionary = {}
	for i in range(15):
		cards["w_%02d" % i] = {"phrase": "phrase %d" % i, "zh": "", "why": "", "ex": "", "source": "showcase", "added": "2026-12-26"}
	s["word_cards"] = cards
	var bests: Array = [90, 88, 0, 0, 0]
	var stages: Dictionary = s["stages"].duplicate(true)
	for gi in range(5):
		var pid: String = str(camp[gi]["threads"][0])
		var rec: Dictionary = stages[str(gi)]
		if gi == 0:
			rec["attempts"] = 2
			rec["best"] = 90
			rec["mastered"] = true
			rec["task_id"] = pid
			rec["last_score"] = 90
			rec["updated"] = "2026-12-25"
		elif gi == 1:
			rec["attempts"] = 2
			rec["best"] = 88
			rec["mastered"] = true
			rec["task_id"] = pid
			rec["last_score"] = 88
			rec["updated"] = "2026-12-26"
		elif gi == 2:
			rec["attempts"] = 2
			rec["best"] = int(bests[gi])
			rec["mastered"] = false
			rec["task_id"] = pid
			rec["last_score"] = 72
			rec["updated"] = "2026-12-26"
		stages[str(gi)] = rec
	var npc_list: Array = ds.crpg_npcs()
	var met_ids: Array = []
	for n in npc_list:
		met_ids.append(str(n.get("id", "")))
	s["stages"] = stages
	s["crpg"] = {"met": met_ids.slice(0, 3), "claimed": {"0": true}, "pages": {"page_1": true}}
	s["rpg"] = RpgSystem.default_rpg(rules)
	RpgSystem.ensure_rpg(s, rules, ds.rpg_content)
	s["rpg"]["level"] = 4
	s["rpg"]["xp"] = RpgSystem.total_xp_to_level(4, rules) + 30
	s["rpg"]["rewards_claimed_level"] = 4
	game.save = s


func _audit_single(tag: String, node: Control, bounds: Rect2) -> void:
	audit_total += 1
	var issues: Array = []
	_collect_audit(node, bounds, issues)
	print("[r20] AUDIT ", tag, " bounds=", bounds, " issues=", issues.size(), (" " + str(issues)) if issues.size() > 0 else "")
	if issues.size() > 0:
		audit_issues += 1


func _audit_header(tag: String) -> void:
	audit_total += 1
	var hb: HBoxContainer = _find_first_hbox(game.header)
	if hb == null:
		print("[r20] AUDIT header ", tag, " FAIL no hbox")
		audit_issues += 1
		return
	var issues: Array = []
	var prev_end: float = -1.0
	var prev_txt: String = ""
	for c in hb.get_children():
		if not (c is Control) or not c.is_visible_in_tree():
			continue
		var ctrl: Control = c as Control
		var r: Rect2 = ctrl.get_global_rect()
		if r.size.x < 1.0:
			continue
		var label: String = ctrl.name
		if ctrl is Button:
			label = (ctrl as Button).text.left(8)
		if r.position.x < -1.0 or r.end.x > vp.x + 1.0:
			issues.append("%s [%.0f..%.0f]" % [label, r.position.x, r.end.x])
		if prev_end > 0.0 and r.position.x < prev_end - 1.0:
			issues.append("overlap %s<->%s" % [prev_txt, label])
		if r.end.x > prev_end:
			prev_end = r.end.x
			prev_txt = label
	print("[r20] AUDIT header ", tag, " last_right=", prev_end, " vp_w=", vp.x, " issues=", issues.size(), (" " + str(issues)) if issues.size() > 0 else "")
	if issues.size() > 0:
		audit_issues += 1


func _audit_labels(tag: String, bounds_node: Node, bounds: Rect2) -> void:
	audit_total += 1
	var issues: Array = []
	_collect_labels(bounds_node, bounds, issues)
	print("[r20] AUDIT ", tag, " issues=", issues.size(), (" " + str(issues)) if issues.size() > 0 else "")
	if issues.size() > 0:
		audit_issues += 1


func _collect_audit(node: Node, bounds: Rect2, issues: Array) -> void:
	if node is Label:
		var l: Label = node as Label
		if l.is_visible_in_tree() and l.text.strip_edges() != "":
			var r: Rect2 = l.get_global_rect()
			if not bounds.grow(1.5).encloses(r):
				if issues.size() < 10:
					issues.append("OUT:%s@(%.0f,%.0f,%.0f,%.0f)" % [l.text.substr(0, 14), r.position.x, r.position.y, r.size.x, r.size.y])
			elif l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var ms: Vector2 = l.get_minimum_size()
				if ms.x > r.size.x + 1.5 or ms.y > r.size.y + 2.0:
					if issues.size() < 10:
						issues.append("CLIP:%s min=%s size=%s" % [l.text.substr(0, 14), str(ms), str(r.size)])
	for c in node.get_children():
		_collect_audit(c, bounds, issues)


func _collect_labels(node: Node, bounds: Rect2, issues: Array) -> void:
	if node is Label:
		var l: Label = node as Label
		if l.is_visible_in_tree() and l.text.strip_edges() != "":
			var r: Rect2 = l.get_global_rect()
			if r.size.x > 0.5 and r.size.y > 0.5 and not bounds.grow(2.0).encloses(r):
				if issues.size() < 10:
					issues.append("OUT:%s@(%.0f,%.0f,%.0f,%.0f)" % [l.text.substr(0, 14), r.position.x, r.position.y, r.size.x, r.size.y])
	for c in node.get_children():
		_collect_labels(c, bounds, issues)


func _find_first_hbox(node: Node) -> HBoxContainer:
	if node is HBoxContainer:
		return node as HBoxContainer
	for c in node.get_children():
		var r: HBoxContainer = _find_first_hbox(c)
		if r != null:
			return r
	return null


func _move_mouse(canvas_pos: Vector2) -> void:
	Input.warp_mouse(root.get_final_transform() * canvas_pos)
	await _frames(1)
	var wp: Vector2 = root.get_final_transform() * canvas_pos
	var mm := InputEventMouseMotion.new()
	mm.position = wp
	mm.global_position = wp
	mm.relative = Vector2(3, 3)
	root.push_input(mm)
	await _frames(1)


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _settle(seconds: float) -> void:
	await create_timer(seconds).timeout
	await _frames(8)


func _shot(tag: String) -> void:
	await _frames(6)
	await create_timer(0.25).timeout
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = SHOT_DIR + "v4_round-20_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r20] shot ", path, " size=", str(img.get_size()), " err=", err)