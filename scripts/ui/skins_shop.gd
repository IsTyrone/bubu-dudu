extends CanvasLayer
# The skin shop, opened from the level screen: choose a bear, then buy a skin with diamonds or put one on.

signal closed

const DIAMOND := preload("res://assets/world/diamond.png")
const PROMO := preload("res://scenes/ui/promo.tscn")

var who := "bubu"

@onready var cards: GridContainer = $Panel/Cards


func _ready() -> void:
	$Panel/Bubu.pressed.connect(_show_bear.bind("bubu"))
	$Panel/Dudu.pressed.connect(_show_bear.bind("dudu"))
	$Panel/Close.pressed.connect(_close)
	$Panel/Promo.pressed.connect(_open_promo)
	$Panel/Promo.visible = Promo.server != ""
	var view := get_viewport().get_visible_rect().size
	$Panel.scale = Vector2.ONE * minf(view.y / 1040.0, 1.0)
	_show_bear(who)
	cards.get_child(0).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled() # or Esc would also leave the level screen
		_close()


func _card(skin: String) -> Button:
	var card := Button.new()
	card.name = skin
	card.theme_type_variation = "Card"
	card.custom_minimum_size = Vector2(340, 335)
	card.pressed.connect(_on_card.bind(skin))
	var bear := AnimatedSprite2D.new()
	bear.name = "Bear"
	bear.position = Vector2(170, 222)
	bear.scale = Vector2.ONE * 0.68
	bear.offset.y = -142.0
	bear.sprite_frames = load("res://characters/%s_frames.tres" % who) if skin == Skins.NONE else Skins.picture(skin)
	bear.play("idle")
	card.add_child(bear)
	card.add_child(_label("Title", "Plain" if skin == Skins.NONE else Skins.LIST[skin].name, 226, 36))
	card.add_child(_label("State", "", 272, 36))
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = DIAMOND
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(102, 280)
	icon.size = Vector2(44, 44)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	return card


func _label(title: String, text: String, y: float, size: int) -> Label:
	var label := Label.new()
	label.name = title
	label.text = text
	label.position = Vector2(10, y)
	label.size = Vector2(320, 56)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	return label


func _show_bear(which: String) -> void:
	who = which
	for card in cards.get_children():
		cards.remove_child(card)
		card.queue_free()
	for skin: String in [Skins.NONE] + Skins.LIST.keys():
		if skin == Skins.NONE or Skins.LIST[skin].who == who:
			cards.add_child(_card(skin))
	_show_values()


func _show_values() -> void:
	$Panel/Bubu.modulate = Color.WHITE if who == "bubu" else Color(1, 1, 1, 0.55)
	$Panel/Dudu.modulate = Color.WHITE if who == "dudu" else Color(1, 1, 1, 0.55)
	$Panel/Diamonds.text = "x %d" % Skins.diamonds()
	for card in cards.get_children():
		var skin := String(card.name)
		var owned := Skins.owns(skin)
		var state: Label = card.get_node("State")
		card.get_node("Icon").visible = not owned
		if owned:
			state.text = "Wearing" if Skins.wearing(who) == skin else "Wear"
		else:
			state.text = "   x %d" % Skins.LIST[skin].price
		state.modulate.a = 1.0 if owned or Skins.diamonds() >= Skins.LIST[skin].price else 0.5


func _on_card(skin: String) -> void:
	if Skins.choose(who, skin):
		$Panel/Hint.text = "Find diamonds in ? blocks and birds"
	else:
		$Panel/Hint.text = "%d more diamonds needed. Look in ? blocks and birds!" % (Skins.LIST[skin].price - Skins.diamonds())
	_show_values()


# Hiding the shop also keeps the arrow keys inside the window.
func _open_promo() -> void:
	var window := PROMO.instantiate()
	window.closed.connect(func() -> void:
		$Panel.visible = true
		_show_values()
		$Panel/Promo.grab_focus())
	$Panel.visible = false
	add_child(window)


func _close() -> void:
	closed.emit()
	queue_free()
