extends SceneTree
# Checks the touch buttons and the fit on every iPad size:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --path . --script res://tests/test_touch.gd

# short and long side of the screen in CSS pixels
const SCREENS := {
	"iPad 10, 11 (A16), Air 4-5 and Air 11\"": [820, 1180], "iPad mini 8.3\"": [744, 1133], "iPad mini 7.9\" and iPad 9.7\"": [768, 1024],
	"iPad 10.2\"": [810, 1080], "iPad 10.5\"": [834, 1112], "iPad Pro 11\"": [834, 1194], "iPad Pro 11\" M4": [834, 1210],
	"iPad 12.9\" and Air 13\"": [1024, 1366], "iPad Pro 13\"": [1032, 1376], "iPhone 15": [393, 852], "Galaxy A56": [384, 832], "Galaxy A56, smaller text": [412, 892], "a small phone": [375, 667],
}

var failed := 0
var touch: CanvasLayer


func _initialize() -> void:
	await ticks(5)
	touch = root.get_node("Touch")
	check(not touch.on, "a PC starts with the keyboard")
	change_scene_to_file(Levels.LIST[0].scene)
	await ticks(20)
	check(not touch.visible and current_scene.get_node("Hud/Help").visible, "a PC shows the keys and no buttons")
	for title: String in SCREENS:
		var side: Array = SCREENS[title]
		for toolbar in [0, 74]: # as an app, and in Safari
			var view := Vector2(side[1], side[0] - toolbar)
			var phone: bool = side[0] < 600
			var shown: Vector2 = touch.view_for(view, 864.0)
			var point := 1.0 / minf(view.x / shown.x, view.y / shown.y)
			var safe := Vector2(59, 21) * point if title == "iPhone 15" else Vector2.ZERO
			var size: float = touch.button_size(point, side[0], side[1])
			touch._place(size, shown, safe)
			check(fits(shown, safe), "%s%s: buttons of %.0f (%.0f points) fit side by side, view %.0fx%.0f" % [title, " in the browser" if toolbar else "", size, size / point, shown.x, shown.y])
			check(not phone or absf(shown.x / shown.y - view.x / view.y) < 0.12, "%s: no black bars to speak of" % title)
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
	return spots.size() == 7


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
