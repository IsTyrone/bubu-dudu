extends Area2D
# The flag at the end of a level. Put its origin on the ground.
# The other bear waits beside it and gets a kiss. (Bubu and Dudu together have nobody waiting.)

const FINISH := preload("res://scenes/ui/finish.tscn")
const CLOSE := 76.0 # px between the two when they meet
const LYING := 55.0 # px from Dudu's feet to the middle of him lying down
const ROOM_LEFT := 150.0 # px from the flag to there, at most: the level ends soon after
const DEEP := 18.0 # px he sinks into the grass
const KISSES := [0, 0, 1, 1, 2, 3, 3, 3, 2, 2, 2, 3, 3, 3, 3, 3] # pictures in bubu_kiss.png

var waiting_for := -1 # the bear the partner was chosen for

@onready var player: Player = owner.get_node("Player")
@onready var partner: AnimatedSprite2D = get_node_or_null("Partner")


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if partner:
		partner.add_child(Hat.new())


func _process(_delta: float) -> void:
	if partner and player.current != waiting_for and not player.done:
		waiting_for = player.current
		partner.visible = player.current < 2
		if partner.visible:
			partner.sprite_frames = Skins.dress(player.characters[1 - player.current].frames)
			partner.play("idle")


func _on_body_entered(body: Node2D) -> void:
	if body != player or player.done:
		return
	player.cheer()
	while not player.is_on_floor() or absf(player.velocity.x) > 1.0:
		await get_tree().physics_frame
		if not is_inside_tree(): # the player left the level meanwhile
			return
	_send_away()
	await _celebrate()
	var finish := FINISH.instantiate()
	finish.level = Levels.index_of(owner.scene_file_path)
	finish.coins = owner.get_node("Hud").coins
	owner.add_child(finish)


# No enemy walks through the ending.
func _send_away() -> void:
	for enemy: Node2D in owner.get_node("Enemies").get_children():
		if absf(enemy.global_position.x - global_position.x) < 1800.0:
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
			var tween := create_tween()
			tween.tween_property(enemy, "modulate:a", 0.0, 0.3)
			tween.tween_callback(enemy.queue_free)


# Grass in front of something on the ground, the same as this level's. Each spot is x, y and size.
func _grow(spots: Array[Vector3]) -> void:
	for plant: Sprite2D in owner.get_node("Plants").get_children():
		if not plant.name.begins_with("Tuft"):
			continue
		for spot in spots:
			var tuft: Sprite2D = plant.duplicate()
			tuft.position = Vector2(spot.x, spot.y)
			tuft.z_index = 1
			add_child(tuft)
			tuft.scale = Vector2(spot.z, 0.0)
			tuft.create_tween().tween_property(tuft, "scale:y", spot.z, 0.15)
		return


func _celebrate() -> void:
	if partner == null or not partner.visible:
		await get_tree().create_timer(0.8).timeout
		return
	player.rest()
	var bubu: AnimatedSprite2D = player.sprite if player.current == 0 else partner
	var dudu: AnimatedSprite2D = partner if player.current == 0 else player.sprite
	var home := player.sprite.position
	var side := signf(partner.global_position.x - player.global_position.x)
	player.sprite.flip_h = side < 0.0
	partner.flip_h = side > 0.0
	var away := side if player.current == 0 else -side # from Bubu to Dudu: he falls that way
	# Where the player stands, so that Dudu still lies inside the level.
	var stand := minf(player.global_position.x, global_position.x + ROOM_LEFT - (CLOSE + LYING if away > 0.0 else 0.0))
	var lying := stand + (side * CLOSE if player.current == 0 else 0.0) + away * LYING
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	partner.play("walk")
	if player.global_position.x - stand > 4.0:
		player.sprite.play("walk")
	tween.tween_property(partner, "global_position:x", stand + side * CLOSE, 0.45)
	tween.parallel().tween_property(player, "global_position:x", stand, 0.45)
	# Bubu jumps into his arms, and over he goes, onto his back
	tween.tween_callback(func() -> void:
		bubu.z_index += 1
		bubu.play("jump")
		dudu.play("fall")
		player.get_node("JumpSound").play())
	tween.tween_property(bubu, "position:y", -46.0, 0.2).as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(bubu, "position:x", away * CLOSE * 0.6, 0.2).as_relative()
	tween.tween_property(dudu, "rotation", away * PI * 0.47, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(dudu, "position:y", DEEP - 34.0, 0.3).as_relative().set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(bubu, "position", Vector2(away * CLOSE * 0.6, 30.0 + DEEP), 0.3).as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(bubu, "rotation", away * 0.5, 0.3)
	tween.tween_callback(func() -> void: # one picture of the two together takes over
		partner.visible = false
		bubu.z_index -= 1 # behind the hearts again
		player.global_position.x = lying
		player.sprite.position = home + Vector2(0, DEEP)
		$Shadow.global_position = Vector2(lying, global_position.y + DEEP - 2.0)
		$Shadow.visible = true
		var x := lying - global_position.x
		_grow([Vector3(x - 66, 26, 0.4), Vector3(x - 40, 26, 0.34), Vector3(x - 8, 27, 0.38), Vector3(x + 24, 26, 0.32), Vector3(x + 50, 26, 0.4), Vector3(x + 68, 26, 0.42)])
		player.sprite.rotation = 0.0
		player.sprite.sprite_frames = Skins.strip("bubu_kiss", KISSES, 8.0)
		player.sprite.flip_h = away < 0.0
		player.sprite.play("idle")
		$Kiss.global_position = player.global_position + Vector2(0, -90)
		var size := player.normal_scale * 1.15
		player.sprite.scale = size * Vector2(1.14, 0.82)
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(player.sprite, "scale", size, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	tween.tween_interval(0.04) # the dust has to be moved there first
	tween.tween_callback(player.get_node("LandDust").restart)
	for wait: float in [0.61, 0.75]: # when their lips meet in KISSES
		tween.tween_interval(wait)
		tween.tween_callback(func() -> void:
			$Kiss.restart()
			$KissSound.play())
	tween.tween_interval(0.8)
	await tween.finished
