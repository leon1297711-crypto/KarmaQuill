extends SceneTree
## R08 temporary screenshot probe: painted scholar actors in the town + live portrait rig.
## Usage: godot --path D:/KarmaQuill-godot --resolution 1440x860 --script res://tools/r08_shots.gd

const SHOT_DIR := "D:/KarmaQuill-godot/docs/screenshots/"
var game: Node
var main: Node


func _initialize() -> void:
	main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(10)
	game = main.get_node("UI/Game")
	game.save = game._default_save()
	game.refresh_header()
	await _settle(0.6)
	game.show_screen("adventure")
	await _settle(1.8)
	Input.warp_mouse(Vector2(1432, 854))
	await _settle(0.6)
	await _shot("adventure")
	var w = game.crpg_world
	for id in w.npc_nodes.keys():
		var rec: Dictionary = w.npc_nodes[id]
		var actor: Node3D = rec.get("actor")
		print("[r08] npc=", id, " actor=", actor.name if actor != null else "FALLBACK", " head=", rec.get("head") != null, " label=", str(rec["label"].text))
	print("[r08] player actor=", _find_first(w.player_model).name if _find_first(w.player_model) != null else "FALLBACK")

	# Live portrait inside the real dialogue panel (historian / 艾达).
	w.warp_to_npc("npc_historian", 1.25)
	game._crpg_open_dialogue("npc_historian", false)
	await _settle(1.1)
	await _shot("portrait")
	print("[r08] rig_historian=", game.crpg_portrait_rig.get_debug_info())
	# Six rigs (256x288 each) for the portrait lineup + teacher dialogue full shot.
	var order := [["historian", "npc_historian"], ["mod", "npc_mod"], ["clerk", "npc_everyday"], ["teacher", "npc_teacher"], ["meme", "npc_memeuser"], ["writer", ""]]
	for item in order:
		var key: String = item[0]
		if key == "writer":
			game.crpg_portrait_rig.set_character("writer", Color("#e8894a"))
			await _settle(0.5)
		else:
			game._crpg_open_dialogue(item[1], false)
			await _settle(0.75)
		print("[r08] rig_", key, "=", game.crpg_portrait_rig.get_debug_info())
		await RenderingServer.frame_post_draw
		await _frames(2)
		await RenderingServer.frame_post_draw
		var pimg: Image = game.crpg_portrait_rig.subviewport.get_texture().get_image()
		var ppath: String = SHOT_DIR + "v4_round-08_rig_" + key + ".png"
		var perr: int = pimg.save_png(ppath)
		print("[r08] rig png ", ppath, " size=", str(pimg.get_size()), " err=", perr)
		if key == "teacher":
			await _shot("portrait_teacher")
	print("[r08] DONE")
	quit(0)


func _find_first(n: Node) -> Node3D:
	if n is Node3D and n.get_child_count() > 0:
		for c in n.get_children():
			if c is Node3D and str(c.name).ends_with("_root"):
				return c
	return null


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
	var path: String = SHOT_DIR + "v4_round-08_" + tag + ".png"
	var err: int = img.save_png(path)
	print("[r08] ", path, " size=", str(img.get_size()), " err=", err)