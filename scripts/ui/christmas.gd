extends Node
# Decorates every screen in December and the first days of January (this is the "Christmas" autoload).
# Nothing is saved in the scenes, so the game looks normal again by itself afterwards.

const SNOW := preload("res://assets/effects/snow.png")
const LAST_DAY := 6 # of January

var on := is_season(Time.get_date_dict_from_system())


static func is_season(date: Dictionary) -> bool:
	return date.month == 12 or (date.month == 1 and date.day <= LAST_DAY)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if on and scene and not scene.has_node("Christmas"):
		_decorate(scene)


func _decorate(scene: Node) -> void:
	var layer := CanvasLayer.new()
	layer.name = "Christmas"
	layer.layer = 0 # in front of the world, behind the buttons and counters
	scene.add_child(layer)
	var falling := scene.get_node_or_null("Falling/Bits") as CPUParticles2D
	if falling == null or falling.texture != SNOW: # some levels already have snow
		layer.add_child(_snow())
	layer.add_child(FairyLights.new())

	if scene.has_node("Player"):
		_dress(scene.get_node("Player"))
	else:
		_cover_in_snow(scene)
	if scene.has_node("Goal"):
		var tree := _picture("res://assets/world/christmas_tree.png", scene.get_node("Goal"), Vector2(-190, 6)) # the level ends just after the flag
		tree.z_index = -1
	if scene.has_node("Bubu"): # the main menu
		_piggyback(scene)


# Hats for Bubu and Dudu, and the Christmas pictures for the two together. Works on copies, so the originals stay as they are.
func _dress(player: Player) -> void:
	var duo: CharacterStats = player.characters[2].duplicate()
	duo.frames = load("res://characters/duoxmas_frames.tres")
	player.characters = player.characters.duplicate()
	player.characters[2] = duo
	player.sprite.add_child(SantaHat.new())


func _snow() -> CPUParticles2D:
	var snow := CPUParticles2D.new()
	snow.name = "Snow"
	snow.texture = SNOW
	snow.position = Vector2(1300, -20)
	snow.amount = 90
	snow.lifetime = 9.0
	snow.preprocess = 9.0
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(1500, 10)
	snow.direction = Vector2(-0.25, 1)
	snow.spread = 12.0
	snow.gravity = Vector2.ZERO
	snow.initial_velocity_min = 90.0
	snow.initial_velocity_max = 170.0
	snow.scale_amount_min = 0.15
	snow.scale_amount_max = 0.45
	snow.color = Color(1, 1, 1, 0.85)
	return snow


# Swaps the menus' pictures for their snowy versions, where there is one.
func _cover_in_snow(scene: Node) -> void:
	for picture: Sprite2D in scene.find_children("*", "Sprite2D"):
		var snowy := picture.texture.resource_path.replace(".png", "_snow.png")
		if ResourceLoader.exists(snowy):
			picture.texture = load(snowy)
	if scene.has_node("Ground"):
		scene.get_node("Ground").tile_set = load("res://assets/tiles/tileset_snow.tres")


# Bubu rides on Dudu instead of standing beside him.
func _piggyback(scene: Node) -> void:
	scene.get_node("Bubu").hide()
	scene.get_node("Dudu").hide()
	var ride := _picture("res://assets/characters/christmas_ride.png", scene, Vector2(645, 1176), 4)
	var hearts: Node2D = scene.get_node("Hearts")
	hearts.position.y = 470.0 # rise from behind Bubu, not over the face
	hearts.restart()
	scene.move_child(ride, hearts.get_index() + 1)
	ride.create_tween().set_loops().tween_callback(func() -> void: ride.frame = (ride.frame + 1) % 4).set_delay(0.2)


# Stands on the given spot.
func _picture(path: String, parent: Node, feet: Vector2, frames := 1) -> Sprite2D:
	var picture := Sprite2D.new()
	picture.texture = load(path)
	picture.hframes = frames
	picture.position = feet
	picture.offset.y = -picture.texture.get_height() / 2.0
	parent.add_child(picture)
	return picture
