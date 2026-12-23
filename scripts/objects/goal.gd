extends Area2D
# The flag at the end of a level. Put its origin on the ground.

const FINISH := preload("res://scenes/ui/finish.tscn")


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null or player.done:
		return
	player.cheer()
	await get_tree().create_timer(1.1).timeout
	var finish := FINISH.instantiate()
	finish.level = Levels.index_of(owner.scene_file_path)
	finish.coins = owner.get_node("Hud").coins
	owner.add_child(finish)
