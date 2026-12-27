extends SceneTree
## R13 screenshot probe: 写作台「内心声音」实时点评条（线索优先 + Grader 检查项实时短评）.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r13_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
const SHOWCASE_TEXT := "People in medieval towns threw trash into the streets. People did not care about the smell. People kept dumping waste outside their houses. Later, some people made rules, but people still threw trash everywhere."
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.save_path = "res://.cache/r13_shot_save.json"
	_setup_showcase_save()
	game.studio_commentary_clue_seen.clear()
	game.refresh_header()
	await _settle(0.4)
	game.show_screen("studio", {"stage": 0, "thread": 0, "fresh": true})
	await _settle(1.2)

	# --- 1) live draft: 2 collected clues (new highlight) + 共情/辩才 live checks = 4 cards
	game.studio_commentary_clue_seen.clear()
	game.editor_ref.text = SHOWCASE_TEXT
	game._on_editor_changed()
	await _settle(0.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.3)
	_dump("voices")
	await _shot("studio_voices")

	# --- 2) cleared draft: clue hints persist without repeating the fresh highlight + onboarding tip
	if game.editor_ref != null:
		game.editor_ref.text = ""
		game._on_editor_changed()
	await _settle(0.6)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.25)
	_dump("empty")
	await _shot("studio_empty")

	var tmp_abs: String = ProjectSettings.globalize_path("res://.cache/r13_shot_save.json")
	if FileAccess.file_exists(tmp_abs):
		DirAccess.remove_absolute(tmp_abs)
	print("[r13] DONE")
	quit(0)


func _setup_showcase_save() -> void:
	game.save["karma"] = 820
	game.save["coins"] = 46
	game.save["inspiration"] = 3
	game.save["xp"] = 312
	game.save["save_version"] = 4
	game.save["streak"] = 4
	game.save["best_streak"] = 6
	var rpg: Dictionary = game.save["rpg"]
	rpg["xp"] = 420
	rpg["level"] = 4
	rpg["skill_points"] = 2
	rpg["attr_points"] = 1
	rpg["skill_points_spent"] = 2
	rpg["attr_points_spent"] = 0
	rpg["rewards_claimed_level"] = 4
	rpg["migrated_from"] = "v3.1"
	rpg["milestones"] = ["Lv2 · 2 thought slot(s)", "Lv3 · All four stationery slots open", "Lv4 · 3 thought slot(s)"]
	rpg["attributes"] = {"intellect": 2, "psyche": 1, "expression": 1, "composure": 1}
	rpg["skills"] = {"evidence": 4, "logic": 3, "rhetoric": 3, "empathy": 2, "oratory": 2, "composure": 3}
	rpg["reputation"] = {
		"askhistorians": 44, "neutralpolitics": 22, "amitheasshole": 30,
		"explainlikeimfive": 8, "historymemes": 3
	}
	rpg["clues"] = {"clue_askhistorians_npc": true, "clue_askhistorians_thread": true}
	game.save["crpg"]["met"] = {"npc_historian": true, "npc_mod": true}
	game.save["studio_draft"] = {"stage": 0, "thread": 0, "text": "", "mode": "History Answer"}


func _dump(tag: String) -> void:
	var strip_rect: Rect2 = game.studio_commentary_root.get_global_rect() if game.studio_commentary_root != null else Rect2()
	print("[r13] ", tag, " viewport=", str(root.get_viewport().get_visible_rect().size), " screen=", game.current_screen, " strip_rect=", strip_rect)
	print("[r13] ", tag, " entries=", game.studio_commentary_entries.size(), " cards=", game.studio_commentary_box.get_child_count() if game.studio_commentary_box != null else -1, " count_lbl='", game.studio_commentary_count_lbl.text if game.studio_commentary_count_lbl != null else "", "'")
	for i in range(game.studio_commentary_entries.size()):
		var e: Dictionary = game.studio_commentary_entries[i]
		print("[r13] ", tag, " #", i, " ", e.get("source", ""), "|", e.get("voice", ""), "|", e.get("issue_key", ""), "|fresh=", e.get("fresh", false), "|", e.get("text", ""))
	if game.overlay_host != null:
		print("[r13] ", tag, " overlay=", game.overlay_host.get_child_count(), " toast=", game.toast_label.text if game.toast_label != null else "")


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _settle(seconds: float) -> void:
	await create_timer(seconds).timeout
	await _frames(8)


func _shot(tag: String) -> void:
	await _frames(6)
	await create_timer(0.35).timeout
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var path: String = SHOT_DIR + "v4_round-13_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r13] ", path, " size=", str(img.get_size()), " err=", err)