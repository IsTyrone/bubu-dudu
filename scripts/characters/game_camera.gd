class_name GameCamera
extends Camera2D

const TILE := 96.0
const LOOK_AHEAD := 2.4 * TILE # how far ahead to look at a run
const LOOK_SPEED := 2.2 # higher = swings round faster when turning
const FOLLOW_Y := 6.0 # higher = follows height faster
const JUMP_ROOM := 4.7 * TILE # jumps lower than this don't move the camera up
const ABOVE_FEET := 150.0
const SHAKE := 9.0 # px, for the hardest landing

var look := 0.0
var ground_y := 0.0 # the height the camera is following
var trauma := 0.0

@onready var player: Player = get_parent()


func _ready() -> void:
	top_level = true # move independently instead of being glued to the player


func _physics_process(delta: float) -> void:
	look = lerpf(look, _look_target(), 1.0 - exp(-LOOK_SPEED * delta))
	if player.is_on_floor() or player.position.y > ground_y:
		ground_y = player.position.y
	else:
		ground_y = minf(ground_y, player.position.y + JUMP_ROOM)
	var y := lerpf(position.y, _inside(Vector2(0, ground_y - ABOVE_FEET)).y, 1.0 - exp(-FOLLOW_Y * delta))
	position = _inside(Vector2(player.position.x + look, y))

	trauma = maxf(trauma - 3.5 * delta, 0.0)
	var t := Engine.get_physics_frames()
	offset = Vector2(sin(t * 1.9), cos(t * 2.7)) * SHAKE * trauma * trauma


func shake(amount: float) -> void:
	trauma = clampf(amount, trauma, 1.0)


# Jump straight to the player, for the start of a level and respawns.
func snap() -> void:
	look = _look_target()
	ground_y = player.position.y
	trauma = 0.0
	position = _inside(Vector2(player.position.x + look, ground_y - ABOVE_FEET))
	reset_physics_interpolation()


func _look_target() -> float:
	var facing := -1.0 if player.sprite.flip_h else 1.0
	return facing * LOOK_AHEAD * (0.35 + 0.65 * clampf(absf(player.velocity.x) / (8.0 * TILE), 0.0, 1.0))


# Keeps the view within the level, so the camera never builds up lag at an edge.
func _inside(at: Vector2) -> Vector2:
	var half := get_viewport_rect().size / 2.0
	return at.clamp(Vector2(limit_left, limit_top) + half, Vector2(limit_right, limit_bottom) - half)
