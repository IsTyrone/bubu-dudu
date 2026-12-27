extends CanvasLayer
# Shown when the last life in insane mode is lost, then goes back to the levels. Esc goes there sooner.

const SOUND := "res://songs/effects/game_over.mp3" # not in the public repository; without it there is no sound
const TIME := 2.6 # seconds, until the sound has ended


func _ready() -> void:
	Music.stream_paused = true
	if ResourceLoader.exists(SOUND):
		$Sound.stream = load(SOUND)
		$Sound.play()
	$Title.pivot_offset = get_viewport().get_visible_rect().size / 2.0
	$Title.scale = Vector2(0.6, 0.6)
	$Shade.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property($Shade, "modulate:a", 1.0, 0.3)
	tween.tween_property($Title, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(Levels.fade_to.bind(get_parent(), Levels.SELECT)).set_delay(TIME)


func _exit_tree() -> void:
	Music.stream_paused = false
