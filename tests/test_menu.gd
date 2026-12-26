extends SceneTree
# Checks that the game opens on the menu and that Play leads to the level pictures:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_menu.gd

var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_menu.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/ui/main_menu.tscn", "the game opens on the menu")
	for way in ["click", "Enter"]:
		change_scene_to_file("res://scenes/ui/main_menu.tscn")
		await ticks(20)
		var play: Button = current_scene.get_node("Ui/Play")
		check(play.has_focus(), "Play is selected, so keyboard and gamepad work")
		if way == "click":
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.position = play.get_global_rect().get_center()
			await tap(press)
		else:
			var press := InputEventKey.new()
			press.keycode = KEY_ENTER
			await tap(press)
		await ticks(60)
		check(current_scene != null and current_scene.name == "LevelSelect", "%s opens the level pictures" % way)
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func tap(event: InputEvent) -> void:
	for down in [true, false]:
		event.pressed = down
		root.push_input(event.duplicate(), true)
		await ticks(2)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
