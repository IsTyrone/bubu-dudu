extends SceneTree
# Checks the settings window, the music and the progress bar:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_settings.gd

var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_settings.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	await ticks(5)
	var music := root.get_node("Music")
	music.save_path = "user://test_settings.cfg" # never the real settings
	DirAccess.remove_absolute(music.save_path)
	music.christmas = false # whatever today's date is
	music.load_settings()
	var songs: bool = not music.songs.is_empty() # they aren't in the public repository
	if not songs:
		print("skip  no songs in the songs folder")
	check(music.song == "default.wav" and music.playing == songs, "the default song plays at the start")
	check(music.songs.size() == (6 if songs else 0), "all the songs are found")
	for file: String in music.songs:
		check(music.LOUDNESS.has(file), "%s has a loudness" % file)
		check(load("res://songs/" + file).loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops" % file)

	music.christmas = true
	music.load_settings()
	check(music.song == (music.CHRISTMAS if songs else "default.wav"), "the Christmas song plays in the season")
	music.set_volume(0.5)
	music.christmas = false
	music.load_settings()
	check(music.song == "default.wav", "and the default comes back afterwards, even if the volume was changed")
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await ticks(20)
	current_scene.get_node("Ui/Settings").pressed.emit()
	await ticks(5)
	var panel := current_scene.get_node("Settings/Panel")
	panel.get_node("Volume").value = 0.3
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.3) and panel.get_node("Percent").text == "30%", "the slider changes the volume")
	panel.get_node("Mute").pressed.emit()
	check(AudioServer.is_bus_mute(0) and panel.get_node("Mute").text == "Unmute", "Mute silences the music")
	var heard := {}
	for i in music.songs.size():
		panel.get_node("Next").pressed.emit()
		check(is_equal_approx(music.volume_db + music.LOUDNESS[music.song], music.EVEN), "%s plays as loud as the others" % music.song)
		heard[music.stream.resource_path] = music.playing and panel.get_node("Song").text == music.title()
	check(heard.size() == music.songs.size() and false not in heard.values(), "Next goes through every song")
	check(music.song == "default.wav", "and back to the first")
	panel.get_node("Previous").pressed.emit()
	var chosen: String = music.song
	check((chosen != "default.wav") == songs, "Previous goes the other way")
	music.volume = 1.0
	music.muted = false
	music.christmas = true
	music.song = ""
	music.load_settings()
	check(is_equal_approx(music.volume, 0.3) and music.muted and music.song == chosen, "the settings are remembered, and a song the player picked stays at Christmas")
	check(panel.get_node("Exit").visible and panel.get_node("Exit").pressed.is_connected(quit), "Exit closes the game")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await ticks(5)
	check(not current_scene.has_node("Settings") and current_scene.get_node("Ui/Settings").has_focus(), "Esc closes the window")

	for level: Dictionary in Levels.LIST:
		change_scene_to_file(level.scene)
		await ticks(20)
		var bar: ProgressBar = current_scene.get_node("Hud/Progress")
		var player: Player = current_scene.get_node("Player")
		var goal: Node2D = current_scene.get_node("Goal")
		var seen := [bar.value]
		var start := player.position.x # the checkpoint moves the spawn
		for part: float in [0.5, 0.97]:
			player.position = Vector2(lerpf(start, goal.position.x, part), 200)
			player.reset_physics_interpolation()
			await ticks(3)
			seen.append(bar.value)
		var mark: Sprite2D = bar.get_node("Halfway")
		check(absf(mark.position.x / bar.size.x - inverse_lerp(start, goal.position.x, current_scene.get_node("Checkpoint").position.x)) < 0.01, "%s: the bar shows the checkpoint" % level.name)
		check(seen[0] < 0.01 and absf(seen[1] - 0.5) < 0.02 and absf(seen[2] - 0.97) < 0.02, "%s: the bar follows the player" % level.name)
	check(music.playing == songs, "the music keeps playing in the levels")
	await pause_window(music, songs)
	DirAccess.remove_absolute(music.save_path)
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func pause_window(music: Node, songs: bool) -> void:
	change_scene_to_file(Levels.LIST[0].scene)
	await ticks(20)
	var level := current_scene
	var player: Player = level.get_node("Player")
	press(KEY_P)
	await ticks(5)
	check(paused and level.has_node("Settings") and level.get_node("Settings/Panel/Title").text == "Paused", "P pauses the level")
	check(level.get_node("Settings/Panel/Resume").has_focus(), "Resume is selected for keyboard and gamepad")
	var at := player.position
	Input.action_press("move_right")
	await ticks(20)
	check(player.position == at and music.playing == songs and not music.stream_paused and music.can_process(), "the bears wait, the music plays on")
	Input.action_release("move_right")
	press(KEY_ESCAPE)
	await ticks(60)
	check(not paused and current_scene == level and not level.has_node("Settings"), "Esc closes the window without leaving the level")
	level.get_node("Hud/Pause").pressed.emit()
	await ticks(5)
	level.get_node("Settings/Panel/Resume").pressed.emit()
	await ticks(5)
	check(not paused and not level.has_node("Settings"), "the button pauses, Resume goes on")
	press(KEY_P)
	await ticks(5)
	level.get_node("Settings/Panel/Exit").pressed.emit()
	await ticks(60)
	check(not paused and current_scene.name == "LevelSelect", "Levels goes back to the pictures")
	var touch := root.get_node("Touch")
	touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not paused, "switching to another app in a menu does nothing")
	change_scene_to_file(Levels.LIST[4].scene)
	await ticks(20)
	touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	touch.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await ticks(5)
	check(paused and current_scene.find_children("Settings*", "CanvasLayer", false, false).size() == 1, "in a level it pauses, once")
	current_scene.get_node("Settings/Panel/Resume").pressed.emit()
	await ticks(5)

	var light := root.get_node("LightMode")
	var leaves: CPUParticles2D = current_scene.get_node("Falling/Bits")
	var many := leaves.amount
	await ticks(5)
	check(not light.on and leaves.amount == many, "all the leaves fall on a fast device")
	light.on = true
	await ticks(5)
	check(leaves.amount == ceili(many / 3.0), "and fewer on a slow one")
	light.on = false


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
