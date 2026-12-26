extends Area2D
# The small flag halfway: after touching it, falling brings the player back here instead of to the start. Not in hard mode.
# Put its origin on the ground, away from enemies.


func _ready() -> void:
	if Levels.is_hard():
		visible = false
		return
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null:
		return
	set_deferred("monitoring", false)
	player.spawn = position
	$Hearts.restart()
	$Sound.play()
	var tween := create_tween().set_parallel()
	tween.tween_property($Flag, "modulate", Color.WHITE, 0.25)
	tween.tween_property($Flag, "scale", Vector2.ONE * 0.75, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
