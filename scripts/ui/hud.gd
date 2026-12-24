extends CanvasLayer

const SETTINGS := preload("res://scenes/ui/settings.tscn")

var coins := 0
var bump: Tween

@onready var counter: Control = $Coins
@onready var label: Label = $Coins/Count


func _ready() -> void:
	$Pause.pressed.connect(_pause)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Levels.fade_to(owner, Levels.SELECT)
	elif event.is_action_pressed("pause"):
		_pause()


# Stops the level and opens the settings on top. Not after the flag, or while the screen is fading.
func _pause() -> void:
	if get_tree().paused or owner.has_node("Fade") or owner.get_node("Player").done:
		return
	var settings := SETTINGS.instantiate()
	settings.level = owner
	settings.closed.connect(func() -> void: get_tree().paused = false)
	owner.add_child(settings)
	get_tree().paused = true


func add_coin() -> void:
	coins += 1
	label.text = "x %d" % coins
	if bump:
		bump.kill()
	counter.scale = Vector2.ONE * 1.3
	bump = create_tween()
	bump.tween_property(counter, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
