extends SceneTree
func _initialize() -> void:
	var res = load("res://assets/models/study_island.glb")
	if res == null:
		print("no res")
		quit(1)
		return
	var inst: Node = res.instantiate()
	root.add_child(inst)
	await process_frame
	for nm in ["CatRoot", "Cat_Torso", "Cat_Belly", "CatHead", "Cat_Skull", "Cat_Eye-1", "Cat_Muzzle-1", "Cat_Glasses-1", "Easel_Book", "Book_HeadingL", "QuillPivot", "Lamp_Shade", "Mug"]:
		var n: Node = _find(inst, nm)
		if n == null:
			print(nm, " NOT FOUND")
		elif n is Node3D:
			var n3: Node3D = n
			print(nm, " parent=", n3.get_parent().name if n3.get_parent() != null else "-", " pos=", n3.position, " global=", n3.global_position, " rot=", n3.rotation, " scale=", n3.scale)
		else:
			print(nm, " type=", n.get_class())
	quit(0)
func _find(n: Node, name: String) -> Node:
	if str(n.name) == name:
		return n
	for c in n.get_children():
		var r = _find(c, name)
		if r != null:
			return r
	return null