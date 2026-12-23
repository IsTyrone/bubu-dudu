extends SceneTree
# Takes the pictures for the level select screen. Run it again after changing a level (it opens a window for a moment):
#   tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tools/make_level_pictures.gd

const VIEW := [14.0, 33.0, 46.0, 31.0, 38.0, 34.0, 35.0, 26.0] # the column to show, for each level


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/levels")
	for i in Levels.LIST.size():
		var level: Node = load(Levels.LIST[i].scene).instantiate()
		level.get_node("Hud").visible = false
		root.add_child(level)
		await physics_frame
		var player: Player = level.get_node("Player")
		player.position = Vector2(VIEW[i], 3) * 96.0
		for n in 90:
			await physics_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(680, 382, Image.INTERPOLATE_LANCZOS)
		image = image.get_region(Rect2i(0, 11, 680, 360)) # the shape of a card
		_round(image, 26)
		image.save_png("res://assets/levels/%d.png" % (i + 1))
		level.free()
	print("pictures saved")
	quit()


func _round(image: Image, r: int) -> void:
	var size := image.get_size()
	for x in r:
		for y in r:
			var alpha := clampf(r - Vector2(r - x - 0.5, r - y - 0.5).length() + 0.5, 0.0, 1.0)
			for at: Vector2i in [Vector2i(x, y), Vector2i(size.x - 1 - x, y), Vector2i(x, size.y - 1 - y), Vector2i(size.x - 1 - x, size.y - 1 - y)]:
				image.set_pixelv(at, Color(image.get_pixelv(at), alpha))
