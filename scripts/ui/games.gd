extends "res://scripts/ui/level_select.gd"
# The first choice after Play: which game. A locked one is bought with coins.

var games := [
	{name = "Adventure", picture = "res://assets/levels/1.png", scene = Levels.SELECT, price = 0},
	{name = "Racing", picture = "res://assets/levels/race_2.png", scene = Race.MENU, price = Race.PRICE},
]
var purse: Control


func _init() -> void:
	back = Levels.MENU
	biggest = 1.35


func _ready() -> void:
	purse = $Ui/Diamonds.duplicate() # the same look, beside Back. touch.gd puts it in its place
	purse.name = "Coins"
	purse.set_anchors_preset(Control.PRESET_TOP_LEFT)
	purse.grow_horizontal = Control.GROW_DIRECTION_END
	purse.offset_left = 290.0
	purse.get_node("Row/Icon").texture = preload("res://assets/world/coin.png")
	$Ui.add_child(purse)
	super()


func _show_values() -> void:
	super()
	purse.get_node("Row/Count").text = "x %d" % Levels.coins()


func _add_cards() -> void:
	$Ui/Mode.visible = false
	for game: Dictionary in games:
		var card := _card(game.name, game.picture)
		cards.add_child(card)
		if game.price == 0 or Levels.owns(game.name):
			card.pressed.connect(Levels.fade_to.bind(self, game.scene))
			continue
		card.pressed.connect(_buy.bind(card, game))
		card.get_child(0).modulate = Color(0.45, 0.4, 0.5)
		var lock := _icon("res://assets/ui/padlock.png", Vector2(160, 40), 110)
		lock.name = "Locked"
		card.add_child(lock)
		var enough: bool = Levels.coins() >= game.price
		card.add_child(_icon("res://assets/world/coin.png", Vector2(110 if enough else 148, 164), 48))
		card.add_child(_label(("Buy: %d" if enough else "%d") % game.price, 159))
		card.get_child(-1).position.x = 170 if enough else 208


# The first press buys it, the next one opens it.
func _buy(card: Button, game: Dictionary) -> void:
	if not Levels.buy(game.name, game.price):
		var tween := card.create_tween()
		for tilt: float in [2.5, -2.5, 1.5, 0.0]:
			tween.tween_property(card, "rotation_degrees", tilt, 0.06)
		return
	var at := card.get_index()
	for old in cards.get_children():
		cards.remove_child(old)
		old.queue_free()
	_add_cards()
	_show_values()
	cards.get_child(at).grab_focus()
	$Bought.play()
