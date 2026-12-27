extends "res://scripts/ui/level_select.gd"
# Before a race: which road. The harder ones also have a better computer.


func _init() -> void:
	back = Race.MENU
	biggest = 1.35


func _add_cards() -> void:
	$Ui/Mode.visible = false
	for i in Track.LEVELS.size():
		var card := _card(Track.LEVELS[i].name, "res://assets/levels/race_level_%d.png" % i)
		card.pressed.connect(_start.bind(i))
		cards.add_child(card)


func _start(level: int) -> void:
	Track.level = level
	Levels.fade_to(self, Race.SCENE)
