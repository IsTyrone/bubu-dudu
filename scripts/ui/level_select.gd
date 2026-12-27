extends Node2D
# Makes one picture card for every level in Levels.LIST.

const SHOP := preload("res://scenes/ui/skins.tscn")

var back := Levels.GAMES
var biggest := 1.0 # the cards' size, where there is room

@onready var cards: GridContainer = $Ui/Cards


func _ready() -> void:
	$Ui/Back.pressed.connect(Levels.fade_to.bind(self, back))
	$Ui/Mode.pressed.connect(_change_mode)
	$Ui/Skins.pressed.connect(_open_shop)
	_show_values()
	_add_cards()
	cards.get_child(0).grab_focus()


func _add_cards() -> void:
	for i in Levels.LIST.size():
		cards.add_child(_level_card(i))


func _process(_delta: float) -> void:
	Levels.rest_camera($Camera)
	cards.pivot_offset = cards.size / 2.0
	cards.scale = Vector2.ONE * minf((get_viewport_rect().size.x - 60.0) / cards.size.x, biggest) # 4:3 iPads are narrower


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Levels.fade_to(self, back)


func _change_mode() -> void:
	Levels.store("mode", "hard", (Levels.mode() + 1) % Levels.MODES.size())
	_show_values()


func _show_values() -> void:
	$Ui/Mode.text = Levels.MODES[Levels.mode()]
	$Ui/Diamonds/Row/Count.text = "x %d" % Skins.diamonds()


# Hiding the buttons also keeps the arrow keys inside the shop.
func _open_shop() -> void:
	var shop := SHOP.instantiate()
	shop.closed.connect(func() -> void:
		$Ui.visible = true
		_show_values()
		$Ui/Skins.grab_focus())
	$Ui.visible = false
	add_child(shop)


func _level_card(index: int) -> Button:
	var level: Dictionary = Levels.LIST[index]
	var card := _card("%d. %s" % [index + 1, level.name], level.picture)
	card.name = "Level%d" % (index + 1)
	card.pressed.connect(Levels.fade_to.bind(self, level.scene))
	var best := Levels.best(index)
	if best >= 0:
		card.add_child(_label("x %d" % best, 168)) # on the picture
		card.get_child(-1).position.x += 48
		card.add_child(_icon("res://assets/world/coin.png", Vector2(26, 176), 42))
		var heart := _icon("res://assets/effects/heart.png", Vector2(350, -24), 92) # finished
		heart.name = "Finished"
		card.add_child(heart)
	return card


func _card(title: String, file: String) -> Button:
	var card := Button.new()
	card.theme_type_variation = "Card"
	card.custom_minimum_size = Vector2(430, 310)
	card.pivot_offset = card.custom_minimum_size / 2.0

	var picture := TextureRect.new()
	picture.texture = load(file)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.position = Vector2(16, 16)
	picture.size = Vector2(398, 211)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)

	card.add_child(_label(title, 236))
	for change: Signal in [card.mouse_entered, card.focus_entered]:
		change.connect(_grow.bind(card, 1.04))
	for change: Signal in [card.mouse_exited, card.focus_exited]:
		change.connect(_grow.bind(card, 1.0))
	return card


func _label(text: String, y: float) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(26, y)
	label.size = Vector2(378, 58)
	label.add_theme_font_size_override("font_size", 34)
	return label


func _icon(path: String, at: Vector2, size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load(path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = at
	icon.size = Vector2(size, size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _grow(card: Button, size: float) -> void:
	card.create_tween().tween_property(card, "scale", Vector2(size, size), 0.12)
