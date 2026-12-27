extends "res://scripts/ui/level_select.gd"
# Before a race: who drives.


func _init() -> void:
	back = Levels.GAMES
	biggest = 1.35


func _add_cards() -> void:
	$Ui/Mode.visible = false
	var titles := ["Play as Bubu", "Play as Dudu", "2 players"]
	for i in titles.size():
		var card := _card(titles[i], "res://assets/levels/race_%d.png" % i)
		card.pressed.connect(_choose.bind(i))
		cards.add_child(card)


func _choose(choice: int) -> void:
	Race.two_players = choice == 2
	Race.first = choice % 2
	Levels.fade_to(self, Race.LEVELS)
