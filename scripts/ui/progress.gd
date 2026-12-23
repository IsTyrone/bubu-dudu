extends ProgressBar
# How far the player is between the start of the level and the flag.

@onready var player: Player = owner.get_node("Player")
@onready var goal: Node2D = owner.get_node_or_null("Goal")
@onready var start := player.position.x


func _ready() -> void:
	visible = goal != null
	set_process(visible)


func _process(_delta: float) -> void:
	value = inverse_lerp(start, goal.position.x, player.position.x)
	$Bear.texture = player.sprite.sprite_frames.get_frame_texture("idle", 0)
	$Bear.position.x = ratio * size.x
	$Flag.position.x = size.x
