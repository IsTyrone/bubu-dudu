extends SceneTree
# Checks the touch buttons and the fit on every device in tools/devices.json:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tests/test_touch.gd

var failed := 0
var touch: CanvasLayer


func _initialize() -> void:
	Levels.save_path = "user://test_touch.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	await ticks(5)
	touch = root.get_node("Touch")
	touch.pause_when_away = false
	check(not touch.on, "a PC starts with the keyboard")
	change_scene_to_file(Levels.LIST[0].scene)
	await ticks(20)
	check(not touch.visible and current_scene.get_node("Hud/Help").visible, "a PC shows the keys and no buttons")
	var devices: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/devices.json"))
	check(devices.size() > 20, "the list of devices is there")
	for device: Dictionary in devices:
		var sides: Array = device.get("screen", [device.short, device.long]) # what the browser says
		var app := Vector2(device.long, device.short)
		var browser: Array = device.get("safari", [device.long, device.short - 74])
		for view: Vector2 in [app, Vector2(browser[0], browser[1])]:
			var title := "%s, %.0fx%.0f" % [device.name, view.x, view.y]
			var shown: Vector2 = touch.view_for(view, touch.PHONE, touch.least_width(view.x))
			var point := 1.0 / minf(view.x / shown.x, view.y / shown.y)
			var safe := Vector2(device.side, device.bottom) * point
			var size: float = touch.button_size(point, sides[0], sides[1])
			touch._place(size, shown, safe)
			check(fits(shown, safe), "%s: buttons of %.0f (%.0f points) fit side by side, view %.0fx%.0f" % [title, size, size / point, shown.x, shown.y])
			check(size / point >= 44.0, "%s: buttons big enough for a thumb" % title)
			check(96.0 / point >= 27.0, "%s: a block is %.0f points" % [title, 96.0 / point]) # Display Zoom, the smallest, has bigger points
			check(absf(shown.x / shown.y - view.x / view.y) < 0.01, "%s: no black bars" % title)
	root.size = Vector2i(1180, 820)
	await ticks(5)
	var seen := root.get_visible_rect().size
	check(absf(seen.x / seen.y - 1180.0 / 820.0) < 0.01, "an iPad 10 has no black bars")

	var player: Player = current_scene.get_node("Player")
	var from := player.position.x
	finger("Right", true)
	await ticks(30)
	check(touch.on and touch.visible and not current_scene.get_node("Hud/Help").visible, "a touch brings up the buttons and hides the keys")
	finger("Right", false)
	await ticks(3)
	finger("Right", true)
	await ticks(30)
	check(player.position.x > from + 60.0, "the arrow walks")
	finger("Jump", true, 1)
	await ticks(8)
	check(not player.is_on_floor() and Input.is_action_pressed("move_right"), "jumping while holding the arrow")
	finger("Jump", false, 1)
	await ticks(60)
	finger("Right", false)
	await tap("Run")
	check(Input.is_action_pressed("run"), "Run stays on after a tap")
	await tap("Run")
	check(not Input.is_action_pressed("run"), "and goes off with another")
	await tap("Swap")
	check(player.current == 1, "Swap changes the bear")
	await tap("Punch")
	check(player.fight > 0.0, "Punch punches")
	await ticks(60)
	await tap("Swap")
	check(player.current == 2 and not touch.get_node("Punch").visible, "no punch button for the two together")
	finger("Right", true)
	await ticks(3)
	finger("Pause", true, 1)
	await ticks(3)
	finger("Pause", false, 1)
	await ticks(3)
	check(paused and not touch.get_node("Jump").visible and not Input.is_action_pressed("move_right"), "Pause stops the level, even while walking, and lets go of the arrow")
	finger("Right", false)
	current_scene.get_node("Settings/Panel/Resume").pressed.emit()
	await ticks(3)
	check(not paused and touch.get_node("Jump").visible, "Resume brings the buttons back")
	player.cheer()
	await ticks(3)
	check(not touch.get_node("Jump").visible, "the buttons leave when the level is finished")
	player.done = false
	await ticks(3)
	await tap("Levels")
	await ticks(60)
	check(current_scene.name == "LevelSelect" and not touch.get_node("Jump").visible, "the squares go back to the pictures")
	var key := InputEventKey.new()
	key.keycode = KEY_D
	key.pressed = true
	Input.parse_input_event(key)
	await ticks(3)
	check(not touch.on, "a keyboard brings the keys back")
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func fits(shown: Vector2, safe: Vector2) -> bool:
	var spots: Array[Rect2] = []
	for button in touch.get_children():
		if button is TouchScreenButton:
			var spot := Rect2(button.position, Vector2.ONE * 200.0 * button.scale.x)
			if not Rect2(safe.x, 0, shown.x - 2 * safe.x, shown.y - safe.y / 2.0).grow(0.1).encloses(spot) or spots.any(func(other: Rect2) -> bool: return other.intersects(spot)):
				return false
			spots.append(spot)
	return spots.size() == 8


func finger(button: String, down: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	var at: TouchScreenButton = touch.get_node(button)
	event.position = root.get_final_transform() * (at.position + Vector2.ONE * 100.0 * at.scale.x)
	Input.parse_input_event(event)


func tap(button: String) -> void:
	finger(button, true)
	await ticks(3)
	finger(button, false)
	await ticks(3)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
