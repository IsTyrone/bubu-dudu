extends SceneTree
# Needs a real window, because it checks pixels: a bumped block must be drawn again afterwards.
#   tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tests/test_block_visible.gd


func _initialize() -> void:
	Levels.save_path = "user://test_block_visible.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	var level: Node = load("res://scenes/levels/level_1.tscn").instantiate()
	level.get_node("Enemies").free() # tested in test_enemy.gd
	level.get_node("Goal").free() # tested in test_levels.gd
	root.add_child(level)
	await physics_frame # let the scene finish loading
	var player: Node = level.get_node("Player")
	var ground: Node = level.get_node("Ground")
	player.position = Vector2(44.5, 12) * 96.0
	player.camera.snap()
	for i in 30:
		await physics_frame
	var before := await _block_color(ground)
	for round_number in 2: # the second hit must work too
		ground.bump(Vector2i(47, 9))
		for i in 40:
			await physics_frame
	var after := await _block_color(ground)
	var ok := before.is_equal_approx(after) and before.r > before.b + 0.2
	print("ok    block is drawn again after bouncing" if ok else "FAIL  block colour was %s, now %s" % [before, after])
	ground.bump(Vector2i(48, 9)) # a question block
	for i in 60:
		await physics_frame
	var empty := await _block_color(ground, 48)
	var empty_ok := empty.r > empty.b + 0.1 and empty.r < 0.6
	print("ok    empty question block is drawn" if empty_ok else "FAIL  empty question block colour is %s" % empty)
	quit(0 if ok and empty_ok else 1)


# Samples the brown rim, which the moving glint never covers.
func _block_color(ground: Node2D, x := 47) -> Color:
	await RenderingServer.frame_post_draw
	var at: Vector2 = root.get_final_transform() * ground.get_global_transform_with_canvas() * (Vector2(x + 0.5, 9.95) * 96.0)
	return root.get_texture().get_image().get_pixelv(Vector2i(at))
