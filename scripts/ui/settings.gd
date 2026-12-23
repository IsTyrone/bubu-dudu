extends CanvasLayer
# The settings window, opened from the main menu.

signal closed


func _ready() -> void:
	$Panel/Volume.value = Music.volume
	$Panel/Volume.value_changed.connect(_on_volume)
	$Panel/Mute.pressed.connect(_on_mute)
	$Panel/Previous.pressed.connect(_on_song.bind(-1))
	$Panel/Next.pressed.connect(_on_song.bind(1))
	$Panel/Close.pressed.connect(_close)
	$Panel/Exit.pressed.connect(get_tree().quit)
	$Panel/Exit.visible = not OS.has_feature("web") # a web page can't close its own tab
	_show_values()
	$Panel/Volume.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()


func _on_volume(value: float) -> void:
	Music.set_volume(value)
	_show_values()


func _on_mute() -> void:
	Music.set_muted(not Music.muted)
	_show_values()


func _on_song(step: int) -> void:
	Music.change_song(step)
	_show_values()


func _show_values() -> void:
	$Panel/Percent.text = "%d%%" % roundi(Music.volume * 100.0)
	$Panel/Mute.text = "Unmute" if Music.muted else "Mute"
	$Panel/Mute.icon = load("res://assets/ui/%s.png" % ("muted" if Music.muted else "sound"))
	$Panel/Song.text = Music.title()


func _close() -> void:
	closed.emit()
	queue_free()
