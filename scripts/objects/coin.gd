class_name Coin
extends Area2D
# Drop scenes/coin.tscn anywhere in a level.

var diamond := false # one to spend on skins, from a question block

@onready var sprite: Sprite2D = $Sprite
@onready var size := sprite.scale
var time := 0.0


func _ready() -> void:
	if diamond:
		sprite.texture = preload("res://assets/world/diamond.png")
		$Sound.pitch_scale = 1.5
	time = position.x / 300.0 # neighbours spin one after another, like a wave
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	time += delta
	sprite.position.y = 5.0 * sin(time * 3.0)
	sprite.scale.x = size.x * maxf(absf(cos(time * 2.4)), 0.12)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_collect()


# For a coin that comes out of a question block: it flies up and is collected by itself.
func pop_out() -> void:
	monitoring = false
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y - 130.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_collect)


func _collect() -> void:
	set_deferred("monitoring", false)
	set_process(false)
	get_tree().call_group("hud", "add_diamond" if diamond else "add_coin")
	$Sparkles.restart()
	$Sound.play()
	sprite.scale = size
	var tween := create_tween().set_parallel()
	tween.tween_property(sprite, "scale", size * 1.6, 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position:y", -34.0, 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.18)
	tween.chain().tween_interval($Sparkles.lifetime)
	tween.chain().tween_callback(queue_free)
