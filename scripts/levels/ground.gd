class_name Ground
extends TileMapLayer
# Paint levels with just four tiles: grass, dirt, block and question block. When the game starts, grass and dirt
# get rounded edges and variety by themselves, and blocks bounce when hit from below.
# A question block also gives one coin, or with some luck a diamond, then stays as an empty block.

const GRASS := Vector2i(0, 0)
const DIRT := Vector2i(1, 0)
const BLOCK := Vector2i(2, 0)
const QUESTION := Vector2i(0, 3)
const EMPTY := Vector2i(8, 3)
const COIN := preload("res://scenes/objects/coin.tscn")
const BOUNCE := 24.0

static var diamond_chance := 0.2 # twice that in hard mode; tests change it

var bouncing := {} # cells whose real tile is hidden while a copy of it bounces


func _ready() -> void:
	add_to_group("ground") # enemies look for it
	var area := get_used_rect()
	for cell in get_used_cells():
		var kind := get_cell_atlas_coords(cell)
		if kind != GRASS and kind != DIRT:
			continue
		var edges := int(_open(cell + Vector2i.LEFT, area)) + 2 * int(_open(cell + Vector2i.RIGHT, area)) # 0 to 3
		var look := absi(cell.x * 7 + cell.y * 5) % 3 if edges == 0 else edges + 2
		if kind == GRASS:
			set_cell(cell, 0, Vector2i(look, 1))
		elif cell.y == area.end.y - 1:
			# the bottom of the level fades darker
			var plain := absi(cell.x * 7 + cell.x / 4) % 4
			set_cell(cell, 0, Vector2i(5 + plain, 1) if edges == 0 and plain > 0 else Vector2i(6 + edges, 2))
		else:
			set_cell(cell, 0, Vector2i(look, 2))


# Is this side of the ground exposed? The two ends of the level don't count.
func _open(cell: Vector2i, area: Rect2i) -> bool:
	return cell.x >= area.position.x and cell.x < area.end.x and get_cell_atlas_coords(cell) in [Vector2i(-1, -1), BLOCK, QUESTION]


# Is it a diamond this time? For question blocks and beaten birds.
static func lucky() -> bool:
	return randf() < diamond_chance * (2.0 if Levels.is_hard() else 1.0)


func bump(cell: Vector2i) -> void:
	var kind := get_cell_atlas_coords(cell)
	if kind not in [BLOCK, QUESTION] or bouncing.has(cell):
		return
	if kind == QUESTION:
		kind = EMPTY
		set_cell(cell, 0, EMPTY)
		var coin: Coin = COIN.instantiate()
		coin.position = map_to_local(cell)
		coin.diamond = lucky()
		coin.show_behind_parent = true # comes out from behind the block
		add_child(coin)
		coin.pop_out()
	var source: TileSetAtlasSource = tile_set.get_source(get_cell_source_id(cell))
	var copy := Sprite2D.new()
	copy.texture = source.texture
	copy.region_enabled = true
	copy.region_rect = source.get_tile_texture_region(kind)
	copy.position = map_to_local(cell)
	add_child(copy)
	bouncing[cell] = copy
	notify_runtime_tile_data_update()
	var home := copy.position.y
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(copy, "position:y", home - BOUNCE, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(copy, "position:y", home, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		bouncing.erase(cell)
		notify_runtime_tile_data_update()
		copy.queue_free())


func _use_tile_data_runtime_update(cell: Vector2i) -> bool:
	return get_cell_atlas_coords(cell) in [BLOCK, EMPTY]


func _tile_data_runtime_update(cell: Vector2i, tile: TileData) -> void:
	tile.modulate.a = 0.0 if bouncing.has(cell) else 1.0 # invisible but still solid
