extends CanvasLayer
# The settings window, opened from the main menu, or in a level as the pause window.

signal closed

var level: Node # the paused level or race, if there is one
var back := Levels.SELECT # where its Exit button goes


func _ready() -> void:
	$Panel/Volume.value = Music.volume
	$Panel/Volume.value_changed.connect(_on_volume)
	$Panel/Mute.pressed.connect(_on_mute)
	$Panel/Previous.pressed.connect(_on_song.bind(-1))
	$Panel/Next.pressed.connect(_on_song.bind(1))
	$Panel/Close.pressed.connect(_close)
	$Panel/Resume.pressed.connect(_close)
	$Panel/Resume.visible = level != null
	if level:
		$Panel/Title.text = "Paused"
		$Panel/Exit.text = "Levels" if back == Levels.SELECT else "Leave"
		$Panel/Exit.position.x = 80.0
		$Panel/Exit.pressed.connect(_leave)
	else:
		$Panel/Exit.pressed.connect(get_tree().quit)
		$Panel/Exit.visible = not OS.has_feature("web") # a web page can't close its own tab
	$Panel.scale = Vector2.ONE * minf(get_viewport().get_visible_rect().size.y / 900.0, 1.0) # phones see less
	_show_values()
	($Panel/Resume if level else $Panel/Volume).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled() # or Esc would also leave the level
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


func _leave() -> void:
	_close()
	Levels.fade_to(level, back)


func _close() -> void:
	closed.emit()
	queue_free()
