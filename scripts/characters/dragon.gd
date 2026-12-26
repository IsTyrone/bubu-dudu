class_name Dragon
extends Enemy
# Walks slowly, and breathes a fireball at a player who comes near. Give it a wide piece of ground, away from the checkpoint.

const FIREBALL := preload("res://scenes/characters/fireball.tscn")
const SIGHT := Vector2(9, 3) * TILE

var rest := 1.0 # seconds until it can breathe fire again
var breath := 0.0 # it leans back this long before the fire comes, so you can see it coming

@onready var player: Player = owner.get_node("Player")


func _physics_process(delta: float) -> void:
	super(delta)
	rest = maxf(rest - delta, 0.0)
	if breath > 0.0 and is_physics_processing():
		breath -= delta
		if breath <= 0.0:
			_blow()
	var to := player.global_position - global_position
	if rest == 0.0 and attacking == 0.0 and absf(to.x) < SIGHT.x and absf(to.y) < SIGHT.y and not player.done and is_physics_processing():
		_breathe(signf(to.x) if to.x else dir)


func _breathe(side: float) -> void:
	dir = side
	sprite.flip_h = dir < 0.0
	sprite.play(attack)
	attacking = attack_time
	rest = 1.6 if Levels.is_hard() else 3.2
	breath = 0.24


func _blow() -> void:
	$FireSound.play()
	var ball: Fireball = FIREBALL.instantiate()
	ball.dir = dir
	ball.position = position + Vector2(dir * 56.0, -50.0)
	get_parent().add_child(ball)
