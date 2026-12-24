extends Node2D
# The first screen. Click Play, or press Enter, Space or A on a gamepad.

const SETTINGS := preload("res://scenes/ui/settings.tscn")

var time := 0.0
var ride_speed := 12.0 # pictures per second

@onready var play: Button = $Ui/Play
@onready var gear: Button = $Ui/Settings


func _ready() -> void:
	play.pressed.connect(Levels.fade_to.bind(self, Levels.SELECT))
	play.pressed.connect(Touch.fill_screen)
	gear.pressed.connect(_open_settings)
	play.grab_focus()


func _open_settings() -> void:
	var settings := SETTINGS.instantiate()
	settings.closed.connect(_on_settings_closed)
	for button: Button in [play, gear]: # the arrow keys stay inside the window
		button.focus_mode = Control.FOCUS_NONE
	add_child(settings)


func _on_settings_closed() -> void:
	for button: Button in [play, gear]:
		button.focus_mode = Control.FOCUS_ALL
	gear.grab_focus()


func _process(delta: float) -> void:
	Levels.rest_camera($Camera)
	time += delta
	$Ride.frame = int(time * ride_speed) % ($Ride.hframes * $Ride.vframes)
	var size := 1.08 if play.is_hovered() else 1.0 + 0.025 * sin(time * 3.5)
	play.scale = play.scale.lerp(Vector2(size, size), 1.0 - exp(-14.0 * delta))
