class_name Track
extends Node2D
# The road of a race, and what lies on it. The hills go on without a break; the road lies on them in pieces, some higher than others,
# with holes between them. "Up" is always px above the hills.

const TILE := 96.0
const FINISH := 420.0 * TILE
const LENGTH := FINISH + 40.0 * TILE
const STEP := 8.0 * TILE # px from one height to the next
const LOW := 1040.0 # y of the hills at height 0
const FIRST := 16
const HEART_LOW := 60.0 # px above the road
const HEART_HIGH := 215.0 # only with a jump
const STAIR := 1.4 # tiles up to the first shelf of a high road, and again to the second
const ISLAND := 5.5 # tiles
const SMALL_HOLE := 3.0 # between islands

# hills: how many tiles high they are, every eight tiles; the last one goes on to the end.
# order: one letter for each thing on the road, over and over. h hearts, r rock, d two rocks, a rock with hearts over it, b boost
# (never a rock or hole straight after it), o hole, u ledge to jump up, n back down, i islands, p a high road over the rocks.
# gap: tiles from one thing to the next. hole and ledge: tiles. A jump goes 6.4 tiles far at full speed, and 2 tiles high.
const LEVELS := [
	{name = "Easy", road = "", plants = "_blossom", gap = 7, hole = 0.0, ledge = 0.0, order = "hrahbhdhrabhardhabhrdbha",
		hills = [0, 0, 0, 1, 0, 1.5, 3, 2, 2, 0.5, 2, 0, 0, 1.5, 0, 1.5, 0, 2, 3.5, 3.5, 1.5, 2.5, 0.5, 0, 1, 2.5, 0.5, 2.5, 1, 0, 0, 2, 3.5, 2, 3, 1, 0, 1.5, 1.5, 0, 2, 0.5, 2, 3.5, 1.5, 0, 0, 1, 2, 0.5, 0, 0, 0]},
	{name = "Hard", road = "_autumn", plants = "_autumn", gap = 8, hole = 3.3, ledge = 1.0, order = "hrouhandbhopharhodhuranbhoh", sky = "autumn",
		tint = {Mountains = "e6cdd2", CloudsFar = "fff0dc", Clouds = "fff4e4"}, falling = ["petal", 28, 0.8, "ffb347", "d9502b"],
		hills = [0, 0, 0, 0.5, 0, 1, 1.5, 0.5, 0, 0, 1, 1, 0, 0.5, 1.5, 0.5, 0, 1, 0, 0, 1.5, 1, 0, 0.5, 0, 1, 1.5, 0]},
	{name = "Insane", road = "_snow", plants = "_snow", gap = 8, hole = 4.3, ledge = 1.35, order = "hdouhornihabhporudnhoihbhduaonrp", sky = "aurora",
		tint = {Mountains = "7a90cc", CloudsFar = "6f8cc4", Clouds = "86a4d8", HillsFar = "7d98d0", HillsNear = "92aade"}, shade = "ccd8fa", falling = ["snow", 90, 0.45, "ffffff", "ffffff"],
		hills = [0, 0, 0.5, 0, 1, 0, 1, 1.5, 0, 0, 1, 0, 0.5, 1.5, 0, 1, 0.5, 0, 1.5, 0, 1, 0, 0]},
]

static var level := 0 # which of them
static var pieces: Array[Dictionary] = [] # from and to in px, up, and shelf: true if you can jump through it from below

var items: Array[Dictionary] = [] # kind, x, up, node, and who took it
var hurdles: Array[Dictionary] = [] # x and up of what needs a jump, and how many seconds before it. For the computer and the tests
var marks := {} # where each letter was first used, for the pictures

@onready var now: Dictionary = LEVELS[level]
@onready var shade := Color(now.get("shade", "ffffff")) # of the road and the plants; hearts stay bright


func _ready() -> void:
	pieces = []
	_lay()
	_soil()
	for piece in pieces:
		_strip(piece)
	_plants()
	for item in items:
		_show_item(item)
	for x: float in [1.9 * TILE, FINISH]:
		_line(x)


# Goes along the road and puts down one letter after the other.
func _lay() -> void:
	var from := -10.0 # where this piece of road began
	var up := 0.0 # tiles
	var at := float(FIRST)
	var n := 0
	while at * TILE < FINISH - 12.0 * TILE:
		var what: String = now.order[n % now.order.length()]
		if what in "ip" and at > 380.0: # too long to fit before the finish
			what = "h"
		if not marks.has(what):
			marks[what] = at * TILE
		n += 1
		match what:
			"h":
				_hearts(at, up, HEART_LOW, 0.0)
			"r", "d", "a":
				_rock(at, up)
				if what == "d":
					_add("rock", at + 0.55, up)
				if what == "a":
					_hearts(at, up, HEART_HIGH, 25.0)
			"b":
				_add("boost", at, up)
			"o":
				from = _hole(from, at, now.hole, up, up)
				at += now.hole - 1.0
			"u", "n":
				_piece(from, at, up)
				if what == "u":
					hurdles.append({x = at * TILE, up = up * TILE, lead = 0.28})
				up = now.ledge if what == "u" else 0.0
				from = at
			"i":
				for height: float in [0.0, 0.6, 0.0]:
					from = _hole(from, at, SMALL_HOLE, up, height)
					up = height
					at += SMALL_HOLE + ISLAND
				at -= ISLAND + 1.0
			"p":
				_piece(at, at + 3.5, STAIR, true)
				_piece(at + 5.5, at + 20.0, STAIR * 2.0, true)
				_add("boost", at + 9.0, STAIR * 2.0)
				_hearts(at + 14.0, STAIR * 2.0, HEART_LOW, 0.0)
				for x: float in [8.0, 16.0]:
					_rock(at + x, up)
				at += 20.0
		at += now.gap
	_piece(from, LENGTH / TILE + 10.0, up)


func _piece(from: float, to: float, up: float, shelf := false) -> void:
	pieces.append({from = from * TILE, to = to * TILE, up = up * TILE, shelf = shelf})


# Ends the road at a hole. Gives back where the next piece begins.
func _hole(from: float, at: float, wide: float, up: float, next_up: float) -> float:
	_piece(from, at, up)
	hurdles.append({x = at * TILE, up = up * TILE, lead = 0.07 if next_up <= up else 0.12})
	_hearts(at + wide / 2.0, maxf(up, next_up), HEART_HIGH, 25.0)
	return at + wide


func _rock(at: float, up: float) -> void:
	_add("rock", at, up)
	hurdles.append({x = at * TILE, up = up * TILE, lead = 0.28})


# Three in a row, or in an arc.
func _hearts(at: float, up: float, above: float, arc: float) -> void:
	for i in [-1, 0, 1]:
		_add("heart", at + i * 90.0 / TILE, up, above - absf(i) * arc)


func _add(kind: String, at: float, up: float, above := 0.0) -> void:
	items.append({kind = kind, x = at * TILE, up = up * TILE + above, taken = [false, false]})


# y of the hills
static func height(x: float) -> float:
	var hills: Array = LEVELS[level].hills
	var at := maxf(x, 0.0) / STEP
	var from: float = hills[int(at) % hills.size()] if level > 0 else hills[mini(int(at), hills.size() - 1)]
	var to: float = hills[(int(at) + 1) % hills.size()] if level > 0 else hills[mini(int(at) + 1, hills.size() - 1)]
	return LOW - lerpf(from, to, (1.0 - cos(PI * fmod(at, 1.0))) / 2.0) * TILE


# Down is more than 0.
static func slope(x: float) -> float:
	return (height(x + 8.0) - height(x - 8.0)) / 16.0


# How far up the road is under something that is this far up, or -INF over a hole.
static func road(x: float, up: float) -> float:
	var best := -INF
	for piece in pieces:
		if x >= piece.from and x <= piece.to and piece.up <= up + 2.0:
			best = maxf(best, piece.up)
	return best


# Is this inside the ground? After driving into a ledge, or against the far side of a hole.
static func inside(x: float, up: float) -> bool:
	return pieces.any(func(piece: Dictionary) -> bool: return not piece.shelf and x >= piece.from and x <= piece.to and piece.up > up + 2.0)


# Where a kart that fell comes back: x and up, on the next piece with room to drive.
static func safe_spot(x: float) -> Vector2:
	for piece in pieces:
		if not piece.shelf and piece.to > x + 200.0:
			return Vector2(maxf(x, piece.from + 90.0), piece.up)
	return Vector2(x, 0)


# The next one on this height, or an empty dictionary.
func next_hurdle(x: float, up: float) -> Dictionary:
	for hurdle in hurdles:
		if hurdle.x > x and absf(hurdle.up - up) < 100.0:
			return hurdle
	return {}


func _show_item(item: Dictionary) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = {"heart": preload("res://assets/effects/heart.png"), "rock": load("res://assets/world/rock%s.png" % now.road), "boost": preload("res://assets/race/boost.png")}[item.kind]
	sprite.position = Vector2(item.x, height(item.x) - item.up)
	match item.kind:
		"rock":
			sprite.position.y -= 20.0 # between the two lanes
			sprite.scale = Vector2(0.95, 0.95)
			sprite.rotation = atan(slope(item.x)) * 0.6
		"boost":
			sprite.position.y -= 12.0
			sprite.rotation = atan(slope(item.x))
	add_child(sprite)
	item.node = sprite


# Plain soil under the pieces that stand on the ground, as deep as the screen can show.
func _soil() -> void:
	for piece in pieces:
		if not piece.shelf:
			_mesh(piece, 400.0, 2000.0, null, load("res://assets/race/road%s.png" % now.road).get_image().get_pixel(4, 500))


# The road itself, with road.png or shelf.png bent over the hills, and dark sides where it ends.
func _strip(piece: Dictionary) -> void:
	var picture: Texture2D = load("res://assets/race/%s%s.png" % ["shelf" if piece.shelf else "road", now.road])
	_mesh(piece, 4.0, picture.get_height() - 4.0, picture, Color.WHITE) # not the very edges, or the soil shows as a line above the grass
	for x: float in [piece.from, piece.to]:
		if x < 0.0 or x > LENGTH:
			continue
		var side := Line2D.new()
		side.width = 5.0
		side.default_color = Color("56608a") if now.road == "_snow" else Color("7a4a2a")
		var top: float = height(x) - piece.up - ABOVE
		side.points = [Vector2(x, top + 6.0), Vector2(x, top + (picture.get_height() - 5.0 if piece.shelf else 2000.0))]
		add_child(side)


const ABOVE := 86.0 # px from the top of the picture to where the front wheels touch


# A strip of triangles that follows the hills, from one height of the picture to another.
func _mesh(piece: Dictionary, top: float, bottom: float, picture: Texture2D, color: Color) -> void:
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	var steps := ceili((piece.to - piece.from) / 24.0)
	for i in steps + 1:
		var x := lerpf(piece.from, piece.to, i / float(steps))
		for down: float in [top, bottom]:
			points.append(Vector2(x, height(x) - piece.up - ABOVE + down))
			places.append(Vector2(x / 384.0, down / picture.get_height() if picture else 0.0))
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = places
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, parts, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var strip := MeshInstance2D.new()
	strip.mesh = mesh
	strip.texture = picture
	strip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	strip.modulate = color * shade
	add_child(strip)


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var x := 0.0
	while x < LENGTH:
		var kind: String = ["bush", "flower_pink", "flower_white", "tuft", "flower_yellow", "tuft"][rng.randi_range(0, 5)]
		if now.plants == "_snow" and kind.begins_with("flower"):
			kind = "tuft"
		var file := "res://assets/world/%s%s.png" % [kind, now.plants]
		var big := kind == "bush"
		var up := road(x, 200.0 if level > 0 else 0.0)
		var room := 110.0 if big else 40.0
		if up > -INF and road(x - room, up) == up and road(x + room, up) == up and not inside(x + room, up) and not inside(x - room, up):
			var plant := Sprite2D.new()
			plant.texture = load(file if ResourceLoader.exists(file) else "res://assets/world/%s.png" % kind)
			plant.offset.y = -plant.texture.get_height() / 2.0
			plant.position = Vector2(x, height(x) - up - 66.0)
			plant.scale = Vector2.ONE * (rng.randf_range(0.8, 1.0) if big else rng.randf_range(0.5, 0.72))
			plant.modulate = shade
			add_child(plant)
		x += rng.randf_range(60, 330)


# Checks across the road, slanted because the lane behind starts and ends further, and a flag behind it.
func _line(x: float) -> void:
	for i in 16:
		var check := ColorRect.new()
		check.size = Vector2(18, 17)
		check.position = Vector2(x + 20.0 + (i % 4) * 18.0 + (3 - i / 4) * 40.0, height(x) - 57.0 + (i / 4) * 17.0)
		check.color = Color("fff6d6") if (i + i / 4) % 2 else Color("7a1f45")
		add_child(check)
	var flag := Sprite2D.new()
	flag.texture = preload("res://assets/world/flag.png")
	flag.position = Vector2(x + 180.0, height(x) - 62.0)
	flag.offset = Vector2(54, -166)
	add_child(flag)
