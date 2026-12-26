extends SceneTree
# Made levels 2 to 9 from the plans below, and added a longer end and the flag to level 1. It never overwrites a level that exists,
# so your own changes in the editor are safe. Delete a level's scene and run this to get the original back.

const TILE := 96.0
const WIDTH := 140 # columns in every level; also set as the camera's limit_right in player.tscn
const OLD_WIDTH := 80 # of level 1, before it was made longer
const FLAG_X := 137

# Which plants were drawn for a theme; the ordinary ones do for the rest.
const PLANTS := {"": [], "_snow": ["bush", "tuft"], "_autumn": ["bush", "tuft"], "_blossom": ["bush"], "_desert": ["bush", "tuft"]}
const NO_FLOWERS := ["_snow", "_desert"]
# What drifts down in front of the level: picture, how many, size, colours
const FALLING := {
	snow = ["snow", 90, 0.45, ["ffffff", "ffffff"]],
	petals = ["petal", 45, 0.6, ["ffd0e2", "ff9cc4"]],
	leaves = ["petal", 28, 0.8, ["ffb347", "d9502b"]],
}

# Added after the end of level 1
const MORE_MEADOW := {file = "level_1", theme = "",
	ground = [[80, 87, 12], [91, 98, 12], [99, 104, 11], [108, 116, 11], [117, 119, 10], [120, 127, 12], [131, 139, 12]],
	blocks = [[82, 84, 8, [83]], [93, 95, 8, [94]], [110, 113, 7, [111, 112]], [122, 124, 8, [123]]],
	kuku = [97, 114, 126], febri = [103, 125], bird = [94, 122], dragon = [112]}

# ground: [first column, last column, row of the grass]; columns left out are pits.
# blocks: [first column, last column, row, columns that are question blocks]
const PLANS := [
	{file = "level_2", root = "Level2", sky = "sunset", theme = "",
		tint = {Mountains = "f0a8b8", CloudsFar = "ffc4b8", Clouds = "ffd6c4", HillsFar = "ffbfa0", HillsNear = "ffce9c", Ground = "ffe2cc", Plants = "ffd8b8"},
		ground = [[0, 11, 12], [12, 17, 10], [18, 24, 12], [28, 36, 11], [37, 43, 9], [47, 56, 11], [61, 68, 12], [69, 71, 10], [72, 82, 12], [86, 93, 10], [94, 99, 8], [103, 111, 10], [112, 117, 12], [121, 128, 11], [129, 139, 12]],
		blocks = [[20, 22, 8, [21]], [32, 34, 7, [32, 34]], [50, 53, 7, [51, 52]], [88, 90, 6, [89]], [105, 108, 6, [106, 107]], [123, 125, 7, [124]]],
		kuku = [15, 34, 53, 74, 91, 109, 126], febri = [22, 41, 65, 97, 115, 133], bird = [31, 108], dragon = [77]},
	{file = "level_3", root = "Level3", sky = "night", theme = "",
		tint = {Mountains = "6570b8", CloudsFar = "6a78c0", Clouds = "7f8cd0", HillsFar = "5a72ae", HillsNear = "5878a0", Ground = "a4b2ee", Plants = "8ea4dc"},
		ground = [[0, 8, 12], [12, 20, 11], [24, 31, 9], [32, 38, 11], [43, 50, 12], [51, 53, 11], [54, 56, 10], [57, 59, 9], [60, 66, 7], [70, 78, 12], [82, 90, 10], [94, 97, 8], [101, 110, 8], [111, 113, 10], [114, 120, 12], [124, 131, 10], [132, 139, 12]],
		blocks = [[15, 17, 7, [16]], [34, 36, 7, [34, 36]], [45, 48, 8, [46, 47]], [84, 87, 6, [85, 86]], [103, 106, 4, [104, 105]], [126, 128, 6, [127]]],
		kuku = [17, 36, 64, 75, 88, 118, 129], febri = [28, 48, 73, 96, 108, 135], bird = [35, 105], dragon = [117]},
	{file = "level_4", root = "Level4", sky = "snow", theme = "_snow", falling = "snow", tint = {},
		ground = [[0, 10, 12], [11, 13, 11], [14, 16, 10], [17, 23, 9], [28, 35, 10], [39, 46, 8], [47, 57, 11], [61, 67, 12], [70, 80, 11], [81, 83, 10], [84, 86, 9], [87, 95, 8], [99, 105, 10], [109, 115, 8], [116, 122, 10], [126, 133, 12], [134, 139, 11]],
		blocks = [[5, 7, 8, [6]], [30, 32, 6, [30, 32]], [41, 43, 4, [42]], [50, 52, 7, [51]], [63, 65, 8, [64]], [73, 76, 7, [74, 75]], [89, 92, 4, [90, 91]], [101, 103, 6, [102]], [118, 120, 6, [118, 120]], [128, 130, 8, [129]]],
		kuku = [20, 43, 65, 75, 93, 113, 131], febri = [15, 33, 51, 73, 90, 104, 121], bird = [31, 111], dragon = [53]},
	{file = "level_5", root = "Level5", sky = "autumn", theme = "_autumn", falling = "leaves",
		tint = {Mountains = "e6cdd2", CloudsFar = "fff0dc", Clouds = "fff4e4"},
		ground = [[0, 13, 12], [17, 25, 11], [26, 31, 9], [35, 43, 11], [44, 52, 12], [56, 60, 10], [64, 72, 10], [73, 78, 12], [82, 90, 11], [91, 96, 9], [100, 109, 11], [113, 121, 12], [122, 125, 10], [126, 139, 12]],
		blocks = [[5, 8, 8, [6, 7]], [19, 22, 7, [20]], [37, 39, 7, [37, 39]], [47, 50, 8, [48]], [66, 69, 6, [67, 68]], [84, 87, 7, [85]], [102, 105, 7, [103, 104]], [115, 118, 8, [116]], [129, 131, 8, [130]]],
		kuku = [23, 41, 51, 71, 88, 107, 119], febri = [29, 49, 76, 94, 105, 131], bird = [40, 104], dragon = [117]},
	{file = "level_6", root = "Level6", sky = "blossom", theme = "_blossom", falling = "petals",
		tint = {Mountains = "e8d2f0", CloudsFar = "ffeaf4", Clouds = "fff2f8"},
		ground = [[0, 10, 12], [11, 16, 10], [20, 27, 10], [31, 38, 12], [39, 41, 10], [42, 44, 8], [45, 52, 7], [56, 64, 9], [68, 76, 11], [80, 84, 9], [88, 93, 9], [97, 105, 11], [106, 112, 12], [116, 119, 10], [123, 139, 12]],
		blocks = [[4, 6, 8, [5]], [22, 25, 6, [23, 24]], [33, 35, 8, [34]], [47, 50, 3, [48, 49]], [58, 61, 5, [58, 61]], [70, 73, 7, [71, 72]], [99, 102, 7, [100]], [108, 110, 8, [109]], [126, 129, 8, [127, 128]]],
		kuku = [15, 26, 37, 51, 63, 75, 92, 111, 131], febri = [24, 48, 59, 72, 104, 126], bird = [34, 101], dragon = [49]},
	{file = "level_7", root = "Level7", sky = "desert", theme = "_desert",
		tint = {Mountains = "ffc896", CloudsFar = "fff4e0", Clouds = "fffaf0"},
		ground = [[0, 12, 12], [16, 20, 11], [24, 28, 10], [32, 41, 12], [42, 47, 10], [51, 59, 8], [63, 70, 10], [71, 79, 12], [83, 86, 11], [90, 93, 10], [97, 104, 9], [105, 112, 11], [116, 124, 12], [128, 139, 11]],
		blocks = [[6, 9, 8, [7, 8]], [34, 37, 8, [35, 36]], [43, 45, 6, [44]], [53, 56, 4, [54, 55]], [65, 67, 6, [66]], [74, 77, 8, [74, 77]], [99, 102, 5, [100, 101]], [107, 109, 7, [108]], [118, 121, 8, [119, 120]]],
		kuku = [19, 27, 40, 58, 69, 78, 92, 111, 123], febri = [36, 46, 55, 75, 102, 119, 131], bird = [37, 100], dragon = [120]},
	{file = "level_8", root = "Level8", sky = "aurora", theme = "_snow", falling = "snow",
		tint = {Mountains = "7a90cc", CloudsFar = "6f8cc4", Clouds = "86a4d8", HillsFar = "7d98d0", HillsNear = "92aade", Ground = "bccaf6", Plants = "a8bcf0"},
		ground = [[0, 9, 12], [10, 12, 10], [13, 20, 8], [24, 29, 10], [33, 35, 9], [39, 47, 8], [51, 56, 11], [60, 68, 12], [69, 71, 10], [72, 79, 8], [83, 85, 8], [89, 98, 10], [102, 104, 9], [108, 115, 7], [116, 121, 9], [122, 126, 11], [130, 139, 12]],
		blocks = [[4, 6, 8, [5]], [15, 18, 4, [16, 17]], [25, 27, 6, [26]], [41, 44, 4, [42, 43]], [62, 65, 8, [63, 64]], [74, 77, 4, [75, 76]], [91, 95, 6, [92, 94]], [110, 112, 3, [111]], [117, 119, 5, [118]]],
		kuku = [19, 28, 46, 55, 67, 78, 97, 114, 125], febri = [16, 43, 65, 75, 93, 111, 120, 133], bird = [27, 94], dragon = [43]},
	{file = "level_9", root = "Level9", sky = "sunset", theme = "_autumn", only = 1, goal = "res://scenes/objects/toilet.tscn", flag = 133, # room for Bubu to come from far
		tint = {Mountains = "e0b48c", CloudsFar = "f6dfa8", Clouds = "fff0c4", HillsFar = "e6cf8a", HillsNear = "dcd68c", Ground = "f2e2c0", Plants = "e8dca8"},
		ground = [[0, 12, 12], [16, 24, 11], [25, 30, 9], [34, 41, 10], [45, 53, 12], [54, 56, 10], [57, 64, 8], [68, 76, 10], [80, 88, 12], [92, 99, 10], [103, 110, 8], [114, 121, 10], [125, 139, 12]],
		blocks = [[5, 8, 8, [6, 7]], [18, 21, 7, [19]], [36, 38, 6, [37]], [47, 50, 8, [48, 49]], [59, 61, 4, [60]], [70, 73, 6, [72]], [82, 85, 8, [83, 84]], [94, 96, 6, [95]], [105, 107, 4, [106]], [116, 119, 6, [117, 118]], [128, 130, 8, [129]]],
		kuku = [22, 51, 98], febri = [28, 40, 62, 87, 109, 120, 131], bird = [37, 107], dragon = [84]},
]

var level: Node
var breeze: Material


func _initialize() -> void:
	await process_frame # the levels use the autoloads
	level = load("res://scenes/levels/level_1.tscn").instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	breeze = level.get_node("Plants/FlowerWhite1").material
	if level.get_node("Walls/Right").shape.distance == -OLD_WIDTH * TILE:
		_widen()
		_fill(MORE_MEADOW)
		_save("level_1")
	level.free()
	for plan: Dictionary in PLANS:
		if ResourceLoader.exists("res://scenes/levels/%s.tscn" % plan.file):
			print(plan.file, " exists, left alone")
			continue
		level = load("res://scenes/levels/level_1.tscn").instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		level.name = plan.root
		breeze = level.get_node("Plants/FlowerWhite1").material
		for group in ["Coins", "Enemies", "Plants"]:
			for child in level.get_node(group).get_children():
				child.free()
		level.get_node("Ground").clear()
		_widen()
		_look(plan)
		_fill(plan)
		_save(plan.file)
		level.free()
	quit()


func _widen() -> void:
	level.get_node("Walls/Right").shape.distance = -WIDTH * TILE
	level.get_node("Background/PitShade").scale.x = WIDTH * TILE / 64.0 # the picture is 64 px wide


func _fill(plan: Dictionary) -> void:
	_ground(plan)
	_coins(plan)
	_plants(plan)
	for x: int in plan.kuku:
		_place("Enemies", "res://scenes/characters/enemy.tscn", "Kuku", Vector2(x + 0.5, _top(plan, x)))
	for x: int in plan.febri:
		_place("Enemies", "res://scenes/characters/febri.tscn", "Febri", Vector2(x + 0.5, _top(plan, x)))
	for x: int in plan.bird:
		_place("Enemies", "res://scenes/characters/bird.tscn", "Bird", Vector2(x + 0.5, _top(plan, x) - 1.4))
	for x: int in plan.dragon:
		_place("Enemies", "res://scenes/characters/dragon.tscn", "Dragon", Vector2(x + 0.5, _top(plan, x)))
	if plan.has("goal"):
		var old := level.get_node("Goal")
		var goal: Node = load(plan.goal).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		var place := old.get_index()
		old.free()
		goal.name = "Goal"
		level.add_child(goal)
		level.move_child(goal, place)
		goal.owner = level
	level.get_node("Player").only = plan.get("only", -1)
	var halfway: Array = plan.ground.filter(func(part: Array) -> bool: return part[1] >= FLAG_X / 2)[0]
	level.get_node("Checkpoint").position = Vector2((halfway[0] + halfway[1] + 1) / 2.0, halfway[2]) * TILE # check that no enemy walks here
	level.get_node("Goal").position = Vector2(plan.get("flag", FLAG_X) + 0.5, _top(plan, FLAG_X)) * TILE


func _look(plan: Dictionary) -> void:
	level.get_node("Background/Sky/Picture").texture = load("res://assets/world/sky_%s.png" % plan.sky)
	for part: String in plan.tint:
		var node: CanvasItem = level.get_node(part if level.has_node(part) else "Background/" + part)
		node.modulate = Color(plan.tint[part])
	if plan.theme != "":
		level.get_node("Background/HillsFar/Picture").texture = load("res://assets/world/hills_far%s.png" % plan.theme)
		level.get_node("Background/HillsNear/Picture").texture = load("res://assets/world/hills_near%s.png" % plan.theme)
	var tiles := "res://assets/tiles/tileset%s.tres" % plan.theme
	if ResourceLoader.exists(tiles):
		level.get_node("Ground").tile_set = load(tiles)
	if plan.has("falling"):
		_falling(FALLING[plan.falling])


func _falling(kind: Array) -> void:
	var layer := CanvasLayer.new() # stays with the screen, in front of the level and behind the coin counter
	layer.name = "Falling"
	layer.layer = 0
	level.add_child(layer)
	layer.owner = level
	var bits := CPUParticles2D.new()
	bits.name = "Bits"
	bits.position = Vector2(1300, -20)
	bits.texture = load("res://assets/effects/%s.png" % kind[0])
	bits.amount = kind[1]
	bits.lifetime = 9.0
	bits.preprocess = 9.0
	bits.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bits.emission_rect_extents = Vector2(1500, 10)
	bits.direction = Vector2(-0.25, 1)
	bits.spread = 12.0
	bits.gravity = Vector2.ZERO
	bits.initial_velocity_min = 90.0
	bits.initial_velocity_max = 170.0
	bits.angle_max = 360.0
	bits.angular_velocity_min = -60.0
	bits.angular_velocity_max = 60.0
	bits.scale_amount_min = kind[2] / 3.0
	bits.scale_amount_max = kind[2]
	var colors := Gradient.new()
	colors.set_color(0, Color(kind[3][0], 0.85))
	colors.set_color(1, Color(kind[3][1], 0.85))
	bits.color_initial_ramp = colors
	layer.add_child(bits)
	bits.owner = level


func _ground(plan: Dictionary) -> void:
	var ground: TileMapLayer = level.get_node("Ground")
	for part: Array in plan.ground:
		for x in range(part[0], part[1] + 1):
			for y in range(part[2], 14):
				ground.set_cell(Vector2i(x, y), 0, Ground.GRASS if y == part[2] else Ground.DIRT)
	for row: Array in plan.blocks:
		for x in range(row[0], row[1] + 1):
			ground.set_cell(Vector2i(x, row[2]), 0, Ground.QUESTION if x in row[3] else Ground.BLOCK)


func _coins(plan: Dictionary) -> void:
	for row: Array in plan.blocks: # above the blocks
		for x in range(row[0], row[1] + 1):
			_coin(Vector2(x + 0.5, row[2] - 0.7))
	for i in plan.ground.size():
		var part: Array = plan.ground[i]
		if i > 0 and part[0] - plan.ground[i - 1][1] > 1: # an arc over the pit
			var from := Vector2(plan.ground[i - 1][1] + 0.3, plan.ground[i - 1][2] - 1.6)
			var to := Vector2(part[0] + 0.9, part[2] - 1.6)
			for n in 5:
				var t := n / 4.0
				_coin(from.lerp(to, t) - Vector2(0, 5.2 * t * (1.0 - t)))
		var under_blocks: bool = plan.blocks.any(func(b: Array) -> bool: return b[1] >= part[0] and b[0] <= part[1])
		if not under_blocks and part[1] < FLAG_X: # a few along the ground
			for n in 3:
				_coin(Vector2((part[0] + part[1] + 1) / 2.0 + (n - 1) * 1.0, part[2] - 0.7))


func _coin(at: Vector2) -> void:
	_place("Coins", "res://scenes/objects/coin.tscn", "Coin", at)


func _plants(plan: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plan.file)
	var last_big := -10
	for part: Array in plan.ground:
		for x in range(part[0], part[1] + 1):
			var middle: bool = x > part[0] + 1 and x < part[1] - 1
			var y: float = part[2] * TILE
			if middle and x - last_big >= 6 and x != plan.get("flag", FLAG_X) and rng.randf() < 0.6:
				last_big = x
				var rock := rng.randf() < 0.3
				_plant("rock" if rock else "bush", Vector2((x + 0.5) * TILE, y + 8), rng.randf_range(0.8, 1.0), plan.theme, not rock)
				continue
			for i in rng.randi_range(0, 2):
				var kind: String = ["tuft", "tuft", "flower_pink", "flower_yellow", "flower_white"][rng.randi_range(0, 4)]
				_plant(kind, Vector2((x + 0.5) * TILE + rng.randf_range(-28, 28), y + 5), rng.randf_range(0.5, 0.72), plan.theme, true)


func _plant(kind: String, at: Vector2, size: float, theme: String, sways: bool) -> void:
	if theme in NO_FLOWERS and kind.begins_with("flower"):
		kind = "tuft"
	var sprite := Sprite2D.new()
	sprite.name = "%s%d" % [kind.to_pascal_case(), level.get_node("Plants").get_child_count() + 1]
	sprite.texture = load("res://assets/world/%s%s.png" % [kind, theme if kind in PLANTS[theme] else ""])
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height())
	sprite.position = at.round()
	sprite.scale = Vector2(size, size)
	sprite.material = breeze if sways else null
	level.get_node("Plants").add_child(sprite)
	sprite.owner = level


func _place(group: String, scene: String, title: String, at: Vector2) -> void:
	var node: Node2D = load(scene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	node.name = "%s%d" % [title, level.get_node(group).get_child_count() + 1]
	node.position = (at * TILE).round()
	level.get_node(group).add_child(node)
	node.owner = level


func _top(plan: Dictionary, x: int) -> int:
	for part: Array in plan.ground:
		if x >= part[0] and x <= part[1]:
			return part[2]
	return 0


func _save(file: String) -> void:
	var scene := PackedScene.new()
	assert(scene.pack(level) == OK)
	assert(ResourceSaver.save(scene, "res://scenes/levels/%s.tscn" % file) == OK)
	print(file, " saved")
