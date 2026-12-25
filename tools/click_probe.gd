extends SceneTree
## Probe which Control is actually under each visible Button center on each screen.

func _initialize() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	for i in range(10):
		await process_frame
	var game: Node = main.get_node("UI/Game")
	game.save = game._default_save()
	game.refresh_header()
	for scr in ["launch", "home", "campaign", "adventure", "archive", "real", "studio"]:
		game.show_screen(scr)
		for i in range(6):
			await process_frame
		print("=== ", scr)
		var buttons: Array = game.find_children("*", "Button", true, false)
		var checked: int = 0
		for b in buttons:
			if not b.is_visible_in_tree():
				continue
			var txt: String = b.text.strip_edges()
			if txt == "":
				continue
			checked += 1
			var c: Vector2 = b.get_global_rect().get_center()
			var wp: Vector2 = root.get_final_transform() * c
			var mm := InputEventMouseMotion.new()
			mm.position = wp
			mm.global_position = wp
			root.push_input(mm)
			await process_frame
			await process_frame
			await process_frame
			var h: Control = root.gui_get_hovered_control()
			var htxt: String = "null"
			if h != null:
				htxt = h.get_class()
				if h is Button:
					htxt += "[" + h.text + "]"
				else:
					htxt += "[" + str(h.name) + "]"
			var ok: bool = (h == b) or (h != null and b.is_ancestor_of(h))
			if not ok:
				print("  BLOCKED '", txt, "' center=", c, " rect=", b.get_global_rect(), " hovered=", htxt)
		print("  checked=", checked)
	quit(0)