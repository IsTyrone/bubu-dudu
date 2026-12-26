extends SceneTree
# Checks the Christmas decorations, whatever today's date is:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_christmas.gd

var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_christmas.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	await ticks(2)
	var christmas := root.get_node("Christmas")
	for day: Array in [[11, 30, false], [12, 1, true], [12, 31, true], [1, 6, true], [1, 7, false], [7, 6, false]]:
		check(christmas.is_season({month = day[0], day = day[1]}) == day[2], "month %d, day %d: %s" % [day[0], day[1], "decorated" if day[2] else "normal"])

	christmas.on = false
	await open(Levels.LIST[0].scene)
	check(not current_scene.has_node("Christmas") and hats() == 0, "nothing is decorated outside the season")
	christmas.on = true
	for level: Dictionary in Levels.LIST:
		await open(level.scene)
		var snows := int(current_scene.has_node("Christmas/Snow"))
		var falling := current_scene.get_node_or_null("Falling/Bits")
		snows += int(falling != null and falling.texture == christmas.SNOW)
		check(hats() == (1 if level.scene.contains("level_9") else 2) and snows == 1, "%s has a hat for each bear and one snowfall" % level.name)

	var player: Player = current_scene.get_node("Player")
	var hat: Hat = player.sprite.find_children("*", "Hat", true, false)[0]
	for stats: CharacterStats in player.characters.slice(0, 2):
		var who := stats.frames.resource_path.get_file().get_slice("_", 0)
		for anim in stats.frames.get_animation_names():
			var spots: Array = Hat.SPOTS.data[who].get(anim, [])
			check(spots.size() == stats.frames.get_frame_count(anim), "%s %s: a place for the hat in every picture" % [who, anim])
	player.set_physics_process(false)
	player.sprite.pause()
	hat._process(0.0)
	var right := hat.position.x
	player.sprite.flip_h = not player.sprite.flip_h
	hat._process(0.0)
	check(hat.flip_h == player.sprite.flip_h and is_equal_approx(hat.position.x, -right), "the hat turns around with the bear")

	player._use_character(2)
	hat._process(0.0)
	check(player.sprite.sprite_frames.resource_path.contains("duoxmas") and not hat.visible, "together they use the Christmas pictures, without a second hat")
	christmas.on = false
	await open(Levels.LIST[0].scene)
	check(current_scene.get_node("Player").characters[2].frames.resource_path.contains("duo_"), "and the normal pictures outside the season")
	christmas.on = true

	Player.chosen = 2
	await open(Levels.LIST[0].scene)
	check(current_scene.get_node("Player").sprite.sprite_frames.resource_path.contains("duoxmas"), "starting a level together also shows the Christmas pictures")
	Player.chosen = 0
	await open(Levels.MENU)
	check(current_scene.get_node("Ride").texture.resource_path.contains("christmas") and current_scene.has_node("Christmas/Snow"), "the main menu shows the Christmas piggyback and snow")
	christmas.on = false
	await open(Levels.MENU)
	check(current_scene.get_node("Ride").texture.resource_path.contains("menu_ride"), "and the normal piggyback outside the season")
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func open(scene: String) -> void:
	change_scene_to_file(scene)
	await ticks(5)


func hats() -> int:
	return current_scene.find_children("*", "Hat", true, false).filter(func(hat: Hat) -> bool: return hat.visible).size()


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
