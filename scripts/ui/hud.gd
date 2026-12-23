extends CanvasLayer

var coins := 0
var bump: Tween

@onready var counter: Control = $Coins
@onready var label: Label = $Coins/Count


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Levels.fade_to(owner, Levels.SELECT)


func add_coin() -> void:
	coins += 1
	label.text = "x %d" % coins
	if bump:
		bump.kill()
	counter.scale = Vector2.ONE * 1.3
	bump = create_tween()
	bump.tween_property(counter, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
