extends "res://scripts/objects/goal.gd"
# The end of the special level: Dudu needs to go! He thinks of it at the start and toots on the way.
# He has to wait there for Bubu, who comes from far with the paper and throws it to him.

const NEAR := 150.0 # px from the toilet where she stops
const WALK := 2.2 # seconds she takes
const SITTING := Vector2(0.42, 0.42) # the toilet is the same picture's, at the same size
const PAWS := Vector2(3, -37) # where he catches it, from the seat

var next := 4.0 # seconds until the next toot


func _ready() -> void:
	super()
	_grow([Vector3(-66, 25, 0.42), Vector3(-50, 30, 0.34), Vector3(41, 30, 0.36), Vector3(60, 25, 0.44), Vector3(72, 27, 0.3)])
	$Bubu.sprite_frames = Skins.strip("bubu_paper", [0, 1, 2, 3], 8.0) # she walks with the paper
	$Thought.reparent.call_deferred(player, false)
	var tween := $Thought.create_tween()
	tween.tween_interval(4.0)
	tween.tween_property($Thought, "modulate:a", 0.0, 0.4)
	tween.tween_callback($Thought.queue_free)


func _process(delta: float) -> void:
	super(delta)
	next -= delta
	if next <= 0.0 and not player.done:
		next = randf_range(4.0, 7.0)
		_toot()


func _toot() -> void:
	var behind := 1.0 if player.sprite.flip_h or player.done else -1.0
	$Gas.global_position = player.global_position + Vector2(behind * 34.0, -30.0)
	$Gas.direction.x = behind
	$Gas.restart()
	$TootSound.play()


func _celebrate() -> void:
	player.rest()
	if player.has_node("Thought"):
		player.get_node("Thought").visible = false
	player.sprite.flip_h = true
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(player, "global_position:x", $Seat.global_position.x, 0.35)
	tween.parallel().tween_property(player, "global_position:y", $Seat.global_position.y - 60.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(player, "global_position:y", $Seat.global_position.y - 30.0, 0.08)
	tween.tween_callback(func() -> void:
		player.sprite.sprite_frames = Skins.strip("dudu_poop", [16], 1.0) # nothing in his paws yet
		player.sprite.flip_h = false # drawn facing left
		player.sprite.scale = SITTING
		player.global_position.y = $Seat.global_position.y
		player.sprite.play("idle")
		$Bubu.play("idle"))
	tween.tween_property($Bubu, "position:x", NEAR, WALK)
	for i in 6: # he can hardly wait
		tween.parallel().tween_property(player.sprite, "scale", SITTING * Vector2(1.04, 0.95), 0.12).set_delay(0.3 + i * 0.3)
		tween.parallel().tween_property(player.sprite, "scale", SITTING, 0.12).set_delay(0.45 + i * 0.3)
	tween.tween_callback($Bubu.pause)
	tween.tween_interval(0.45)
	tween.tween_property($Bubu, "rotation", 0.22, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT) # she leans back, and throws
	tween.tween_callback(func() -> void:
		$Bubu.sprite_frames = preload("res://characters/bubu_frames.tres")
		$Bubu.flip_h = true
		$Bubu.play("jump")
		$Paper.visible = true
		player.get_node("JumpSound").play())
	tween.tween_property($Bubu, "rotation", -0.2, 0.12)
	tween.parallel().tween_method(_fly, 0.0, 1.0, 0.6)
	tween.tween_callback(func() -> void: # caught!
		$Paper.visible = false
		$Bubu.play("idle")
		player.sprite.sprite_frames = Skins.strip("dudu_poop", range(16), 10.0)
		player.sprite.play("idle"))
	tween.tween_property($Bubu, "rotation", 0.0, 0.2)
	tween.parallel().tween_property(player.sprite, "scale", SITTING * Vector2(1.1, 0.88), 0.08)
	tween.tween_property(player.sprite, "scale", SITTING, 0.2)
	for i in 3:
		tween.tween_interval(0.45)
		tween.tween_callback(_toot)
	tween.tween_interval(0.5)
	tween.tween_callback(player.get_node("SwapHearts").restart)
	tween.tween_interval(0.8)
	await tween.finished


# The paper on its way from her to him. part: 0 to 1.
func _fly(part: float) -> void:
	$Paper.position = Vector2(NEAR + 19, -54).lerp($Seat.position + PAWS, part) + Vector2(0, -330.0 * part * (1.0 - part))
	$Paper.rotation = -TAU * part
