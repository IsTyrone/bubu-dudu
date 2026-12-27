class_name Fireball
extends Area2D
# Flies straight until it hits the ground, the player or nothing for a while. Jump over it.

const SPEED := 5.0 * 96.0
const LIFE := 2.0

var dir := 1.0
var time := 0.0
var speed := SPEED * (1.5 if Levels.mode() == 2 else 1.0)

@onready var ground: Ground = get_tree().get_first_node_in_group("ground")


func _ready() -> void:
	$Sprite.flip_h = dir < 0.0


func _physics_process(delta: float) -> void:
	time += delta
	position.x += dir * speed * delta
	$Sprite.scale.y = 0.55 + 0.06 * sin(time * 30.0)
	modulate.a = clampf((LIFE - time) / 0.25, 0.0, 1.0)
	for body in get_overlapping_bodies():
		if body is Player and body.safe == 0.0 and not body.done:
			body.knock_back(dir)
			queue_free()
			return
	if time > LIFE or ground.get_cell_source_id(ground.local_to_map(ground.to_local(global_position + Vector2(dir * 24.0, 0)))) != -1:
		queue_free()
