class_name SantaHat
extends Sprite2D
# Sits on the head of the animated sprite it is a child of. tools/make_christmas.py measured where the head is in every frame.

const SPOTS: JSON = preload("res://assets/characters/hat_spots.json")

@onready var bear: AnimatedSprite2D = get_parent()


func _ready() -> void:
	texture = preload("res://assets/characters/christmas_hat.png")


func _process(_delta: float) -> void:
	# Bubu and Dudu together have no spots: Bubu wears a hat in the picture already.
	var who := bear.sprite_frames.resource_path.get_file().get_slice("_", 0) # "bubu" or "dudu"
	visible = SPOTS.data.has(who)
	if not visible:
		return
	var spot: Array = SPOTS.data[who][bear.animation][bear.frame] # x, y, tilt, size
	var side := -1.0 if bear.flip_h else 1.0
	flip_h = bear.flip_h
	position = bear.offset + Vector2(spot[0] * side, spot[1])
	rotation_degrees = spot[2] * side
	scale = Vector2.ONE * spot[3]
