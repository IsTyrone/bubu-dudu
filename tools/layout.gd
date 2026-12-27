extends SceneTree
# Prints where every button and label of every scene is. tools/export.js compares the exported game with the project:
# scenes that inherit another one can lose positions when they are exported.


func _initialize() -> void:
	await process_frame
	_look_in("res://scenes")
	quit()


func _look_in(folder: String) -> void:
	for name in ResourceLoader.list_directory(folder):
		var path := folder.path_join(name)
		if name.ends_with("/"):
			_look_in(path.trim_suffix("/"))
		elif name.ends_with(".tscn"):
			var scene: Node = load(path).instantiate()
			for node: Node in [scene] + scene.find_children("*", "Control", true, false):
				if node is Control:
					print("LAYOUT %s %s %s" % [path, scene.get_path_to(node), [node.anchor_left, node.anchor_top, node.anchor_right, node.anchor_bottom, node.offset_left, node.offset_top, node.offset_right, node.offset_bottom]])
			scene.free()
