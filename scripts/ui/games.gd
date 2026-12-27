extends "res://scripts/ui/level_select.gd"
# The first choice after Play: which game. A locked one shows how many coins it still needs.

var games := [
	{name = "Adventure", picture = "res://assets/levels/1.png", scene = Levels.SELECT, price = 0},
	{name = "Racing", picture = "res://assets/levels/race_2.png", scene = Race.MENU, price = Race.PRICE},
]


func _init() -> void:
	back = Levels.MENU
	biggest = 1.35


func _add_cards() -> void:
	$Ui/Mode.visible = false
	for game: Dictionary in games:
		var card := _card(game.name, game.picture)
		cards.add_child(card)
		if Levels.unlocked(game.price):
			card.pressed.connect(Levels.fade_to.bind(self, game.scene))
			continue
		card.pressed.connect(_shake.bind(card))
		card.get_child(0).modulate = Color(0.45, 0.4, 0.5)
		var lock := _icon("res://assets/ui/padlock.png", Vector2(160, 40), 110)
		lock.name = "Locked"
		card.add_child(lock)
		card.add_child(_icon("res://assets/world/coin.png", Vector2(105, 164), 48))
		card.add_child(_label("%d / %d" % [Levels.coins(), game.price], 159))
		card.get_child(-1).position.x = 165


func _shake(card: Button) -> void:
	var tween := card.create_tween()
	for tilt: float in [2.5, -2.5, 1.5, 0.0]:
		tween.tween_property(card, "rotation_degrees", tilt, 0.06)
