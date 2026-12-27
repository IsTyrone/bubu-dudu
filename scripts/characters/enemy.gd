class_name Enemy
extends Area2D
# Drop scenes/enemy.tscn (Kuku) or scenes/febri.tscn into a level with its origin on the ground.
# It needs at least two tiles to walk on.
# It walks back and forth, turning at walls and ledges. Jump on it or punch it to beat it; touch it any other way and it hits.

const TILE := 96.0

@export var speed := 1.6 # tiles per second
@export var attack := "punch" # animation shown when it touches the player
@export var attack_time := 0.7

var dir := -1.0
var attacking := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var ground: Ground = get_tree().get_first_node_in_group("ground")


func _ready() -> void:
	speed *= [1.0, 1.5, 2.0][Levels.mode()] # at 2, Febri is just slower than Dudu walks
	add_to_group("enemies") # the player's punch looks for them


func _physics_process(delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player and _meet(body, delta):
			return
	attacking = maxf(attacking - delta, 0.0)
	if attacking == 0.0:
		if _blocked():
			dir = -dir
		position.x += dir * speed * TILE * delta
		sprite.play("walk")
	sprite.flip_h = dir < 0.0


func _blocked() -> bool:
	var ahead := global_position + Vector2(dir * 36.0, 0)
	return not _solid(ahead + Vector2(0, 10)) or _solid(ahead - Vector2(0, 10))


func _solid(at: Vector2) -> bool:
	return ground.get_cell_source_id(ground.local_to_map(ground.to_local(at))) != -1


# True if the player beat this enemy.
func _meet(player: Player, delta: float) -> bool:
	if player.hurt > 0.0 or player.done:
		return false
	# Contact is noticed a tick late, so look at where the feet were then.
	var feet := player.global_position.y - delta * player.velocity.y
	if player.velocity.y > 0.0 and not player.is_on_floor() and feet < global_position.y - 50.0:
		player.stomp()
		_squish()
		return true
	if player.safe == 0.0:
		dir = 1.0 if player.global_position.x > global_position.x else -1.0
		sprite.flip_h = dir < 0.0
		sprite.play(attack)
		if has_node("Gas"):
			$Gas.position.x = dir * absf($Gas.position.x)
			$Gas.direction.x = dir
			$Gas.restart()
		attacking = attack_time
		player.knock_back(dir)
	return false


# Punched: flies off spinning in the direction of the punch.
func knock_out(push: float) -> void:
	_stop()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	tween.tween_property(self, "position:x", position.x + push * 330.0, 0.6)
	tween.tween_property(sprite, "rotation", push * TAU, 0.6)
	tween.tween_property(self, "position:y", position.y - 150.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", position.y + 40.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.25)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.2).set_delay(0.4)
	tween.chain().tween_callback(queue_free)


func _stop() -> void:
	set_physics_process(false)
	remove_from_group("enemies")
	sprite.pause()


func _squish() -> void:
	_stop()
	var size := sprite.scale
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(sprite, "scale", size * Vector2(1.35, 0.3), 0.08)
	tween.tween_interval(0.3)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
