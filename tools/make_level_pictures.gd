extends SceneTree
# Takes the pictures for the level select screen. Run it again after changing a level (it opens a window for a moment). Add "-- 9" for only level 9, or "-- race" for the races:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tools/make_level_pictures.gd

const VIEW := [14.0, 33.0, 46.0, 31.0, 38.0, 34.0, 35.0, 26.0, 133.5] # the column to show, for each level


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/levels")
	await process_frame
	root.get_node("Christmas").on = false # the pictures are for the whole year
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only[0] == "race":
		await _races()
	for i in Levels.LIST.size():
		if not only.is_empty() and int(only[0]) != i + 1:
			continue
		var level: Node = load(Levels.LIST[i].scene).instantiate()
		level.get_node("Hud").visible = false
		root.add_child(level)
		await physics_frame
		var player: Player = level.get_node("Player")
		player.position = Vector2(VIEW[i], 3) * 96.0
		for n in 90:
			await physics_frame
		await _photo(str(i + 1))
		level.free()
	print("pictures saved")
	quit()


# Bubu alone, Dudu alone and both, closer than in the race.
func _races() -> void:
	Levels.save_path = "user://pictures.cfg" # never saved: the plain bears, not the outfits worn on this computer
	Track.level = 0
	for i in 3:
		Race.first = i % 2
		var race: Race = load(Race.SCENE).instantiate()
		root.add_child(race)
		race.get_node("Hud").visible = false
		race.set_physics_process(false)
		for side in 2:
			var racer := race.racers[side]
			racer.visible = i == 2 or side == 0
			racer.position.x = (33.2 if i < 2 else 34.2 - side * 1.9) * Track.TILE
			racer.y = Track.height(racer.position.x)
			racer.speed = Racer.SPEED
			racer.start_boost(9.0 if side == 0 else 0.0)
			for n in 30:
				racer.drive(0.0, true, false, false, 1.0)
			racer.drive(0.1, true, false, false, 1.0)
		race.camera.zoom = Vector2(3.4, 3.4)
		race.camera.position = Vector2(33.5 * Track.TILE, Track.height(33.5 * Track.TILE) - 75.0)
		for n in 30:
			await physics_frame
		await _photo("race_%d" % i)
		race.free()
	Race.first = 0
	for i in 3: # one of each road: a hill, a high road, islands
		Track.level = i
		var race: Race = load(Race.SCENE).instantiate()
		root.add_child(race)
		race.get_node("Hud").visible = false
		race.set_physics_process(false)
		var x: float = [36.0 * Track.TILE, race.track.marks.get("p", 0.0) + 6.5 * Track.TILE, race.track.marks.get("i", 0.0) + 5.5 * Track.TILE][i]
		for side in 2:
			var racer := race.racers[side]
			racer.position.x = x + [[60.0, -190.0], [260.0, -330.0], [300.0, -110.0]][i][side]
			racer.y = Track.height(racer.position.x) - [[0.0, 0.0], [2.0 * Track.STAIR * Track.TILE, Track.STAIR * Track.TILE], [170.0, 0.0]][i][side]
			racer.speed = Racer.SPEED
			for n in 20:
				racer.body.rotation = 0.0
				racer._show(0.1)
		race.camera.zoom = Vector2(1.9, 1.9)
		race.camera.position = Vector2(x, Track.height(x) - [70.0, 170.0, 60.0][i])
		for n in 30:
			await physics_frame
		await _photo("race_level_%d" % i)
		race.free()


func _photo(title: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(680, 382, Image.INTERPOLATE_LANCZOS)
	image = image.get_region(Rect2i(0, 11, 680, 360)) # the shape of a card
	_round(image, 26)
	image.save_png("res://assets/levels/%s.png" % title)


func _round(image: Image, r: int) -> void:
	var size := image.get_size()
	for x in r:
		for y in r:
			var alpha := clampf(r - Vector2(r - x - 0.5, r - y - 0.5).length() + 0.5, 0.0, 1.0)
			for at: Vector2i in [Vector2i(x, y), Vector2i(size.x - 1 - x, y), Vector2i(x, size.y - 1 - y), Vector2i(size.x - 1 - x, size.y - 1 - y)]:
				image.set_pixelv(at, Color(image.get_pixelv(at), alpha))
