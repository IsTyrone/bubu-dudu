class_name Levels
# The list of levels, the saved scores and the fade between screens.
# To add a level: make its scene (copy one, it needs a Goal), add a line here, then run tools/make_level_pictures.gd.
# shortcut: the level select screen fits ten cards; add a page or make them smaller for more.

const LIST := [
	{name = "Sunny Meadow", scene = "res://scenes/levels/level_1.tscn", picture = "res://assets/levels/1.png"},
	{name = "Sunset Hills", scene = "res://scenes/levels/level_2.tscn", picture = "res://assets/levels/2.png"},
	{name = "Starry Night", scene = "res://scenes/levels/level_3.tscn", picture = "res://assets/levels/3.png"},
	{name = "Snowy Peaks", scene = "res://scenes/levels/level_4.tscn", picture = "res://assets/levels/4.png"},
	{name = "Maple Woods", scene = "res://scenes/levels/level_5.tscn", picture = "res://assets/levels/5.png"},
	{name = "Cherry Blossoms", scene = "res://scenes/levels/level_6.tscn", picture = "res://assets/levels/6.png"},
	{name = "Sandy Desert", scene = "res://scenes/levels/level_7.tscn", picture = "res://assets/levels/7.png"},
	{name = "Northern Lights", scene = "res://scenes/levels/level_8.tscn", picture = "res://assets/levels/8.png"},
	{name = "Dudu Gotta Go!", scene = "res://scenes/levels/level_9.tscn", picture = "res://assets/levels/9.png"}, # only Dudu, to the toilet
]
const MENU := "res://scenes/ui/main_menu.tscn"
const MODES := ["Easy", "Hard", "Insane"]
const GAMES := "res://scenes/ui/games.tscn"
const SELECT := "res://scenes/ui/level_select.tscn"

static var save_path := "user://progress.cfg" # tests use another file


static func index_of(scene: String) -> int:
	for i in LIST.size():
		if LIST[i].scene == scene:
			return i
	return -1


# Most coins collected in a finished run, or -1 if the level was never finished.
static func best(index: int) -> int:
	return stored("coins", _key(index), -1)


# Coins to buy games with: the best scores of all levels together, less what was spent. The scores themselves stay.
static func coins() -> int:
	var sum := 0
	for i in LIST.size():
		sum += maxi(best(i), 0)
	return sum - int(stored("games", "spent", 0))


static func owns(game: String) -> bool:
	return game in stored("games", "owned", [])


# False if there aren't enough coins.
static func buy(game: String, price: int) -> bool:
	if owns(game) or coins() < price:
		return false
	store("games", "spent", stored("games", "spent", 0) + price)
	store("games", "owned", stored("games", "owned", []) + [game])
	return true


# The name a score is saved under: where the scenes were at first, so that old scores still count.
static func _key(index: int) -> String:
	return "res://scenes/" + LIST[index].scene.get_file().replace("level_1.", "test_level.")


static func save_score(index: int, coins: int) -> void:
	if coins <= best(index):
		return
	store("coins", _key(index), coins)


# Hard: faster enemies, more fire and no checkpoint, but twice the chance of a diamond.
# Insane: the same, but faster still, with even more fire and only a few lives (see hud.gd).
static func is_hard() -> bool:
	return mode() > 0


# 0 easy, 1 hard, 2 insane. Older versions saved true for hard, which counts as 1.
static func mode() -> int:
	return int(stored("mode", "hard", 0))


static func stored(section: String, key: String, default: Variant) -> Variant:
	var file := ConfigFile.new()
	file.load(save_path) # a missing file just means nothing was saved yet
	return file.get_value(section, key, default)


static func store(section: String, key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(save_path)
	file.set_value(section, key, value)
	if file.save(save_path) != OK:
		push_warning("could not save the progress")


static func fade_to(from: Node, scene: String) -> void:
	if from.has_node("Fade"): # already leaving
		return
	var layer := CanvasLayer.new()
	layer.name = "Fade"
	layer.layer = 100
	var cover := ColorRect.new() # also catches clicks during the fade
	cover.color = Color("fff6d6")
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.modulate.a = 0.0
	layer.add_child(cover)
	from.add_child(layer)
	var tween := from.create_tween()
	tween.tween_property(cover, "modulate:a", 1.0, 0.3)
	tween.tween_callback(from.get_tree().change_scene_to_file.bind(scene))


# For the menus: keeps the ground at the bottom of the screen, however tall that is.
static func rest_camera(camera: Camera2D) -> void:
	camera.position.y = 1344.0 - camera.get_viewport_rect().size.y / 2.0
