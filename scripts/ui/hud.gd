extends CanvasLayer

const SETTINGS := preload("res://scenes/ui/settings.tscn")
const GAME_OVER := preload("res://scenes/ui/game_over.tscn")

var coins := 0
var lives := 3 # only count in insane mode
var bump: Tween
var diamonds: Control
var hearts: Control

@onready var counter: Control = $Coins


func _ready() -> void:
	$Pause.pressed.connect(pause)
	diamonds = counter.duplicate() # the same look, on the other side, under the progress bar
	diamonds.name = "Diamonds"
	diamonds.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	diamonds.position = Vector2(110, 124)
	diamonds.get_node("Icon").texture = preload("res://assets/world/diamond.png")
	add_child(diamonds)
	var box: StyleBoxFlat = $Coins/Panel.get_theme_stylebox("panel").duplicate()
	box.bg_color = Color(0.36, 0.27, 0.25, 0.92) # the Christmas lights don't shine through
	hearts = diamonds.duplicate() # and one more below
	hearts.name = "Lives"
	hearts.position.y = 220.0
	hearts.get_node("Icon").texture = preload("res://assets/effects/heart.png")
	hearts.visible = Levels.mode() == 2
	add_child(hearts)
	for what: Control in [counter, diamonds, hearts]:
		what.get_node("Panel").add_theme_stylebox_override("panel", box)
	_show_count(counter, 0)
	_show_count(diamonds, Skins.diamonds())
	_show_count(hearts, lives)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Levels.fade_to(owner, Levels.SELECT)
	elif event.is_action_pressed("pause"):
		pause()


# Stops the level and opens the settings on top. Not after the flag, or while the screen is fading.
func pause() -> void:
	if get_tree().paused or owner.has_node("Fade") or owner.get_node("Player").done:
		return
	var settings := SETTINGS.instantiate()
	settings.level = owner
	settings.closed.connect(func() -> void: get_tree().paused = false)
	owner.add_child(settings)
	get_tree().paused = true


func add_coin() -> void:
	coins += 1
	_show_count(counter, coins)
	_bump(counter)


# Saved straight away, so it is kept even if the level isn't finished.
func add_diamond() -> void:
	Skins.earn(1)
	_show_count(diamonds, Skins.diamonds())
	_bump(diamonds)


# Called by the player after a hit or a fall. Without lives it is game over.
func lose_life() -> void:
	if not hearts.visible or lives == 0:
		return
	lives -= 1
	_show_count(hearts, lives)
	_bump(hearts)
	if lives == 0:
		var player: Player = owner.get_node("Player")
		player.done = true # no more moving, hits or pausing
		player.get_node("HurtSound").stop() # the game over sound plays instead
		owner.add_child(GAME_OVER.instantiate())


# The box is as wide as the number needs. The coins grow to the left, as they are at the right edge.
func _show_count(what: Control, count: int) -> void:
	var number: Label = what.get_node("Count")
	number.text = "x %d" % count
	var width := 78.0 + number.get_minimum_size().x
	var left := 176.0 - width if what == counter else 0.0
	what.get_node("Icon").position.x = left
	number.position.x = left + 78.0
	what.get_node("Panel").position.x = left - 14.0
	what.get_node("Panel").size.x = width + 38.0
	what.pivot_offset.x = left + width / 2.0


func _bump(what: Control) -> void:
	if bump:
		bump.kill()
		counter.scale = Vector2.ONE
		diamonds.scale = Vector2.ONE
		hearts.scale = Vector2.ONE
	what.scale = Vector2.ONE * 1.3
	bump = create_tween()
	bump.tween_property(what, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
