extends CanvasLayer
# In a race: how far both bears are, their hearts, the countdown, pause, and the touch buttons for one or two.

const SETTINGS := preload("res://scenes/ui/settings.tscn")
const PROGRESS := preload("res://scenes/ui/progress.tscn")
const HEART := preload("res://assets/effects/heart.png")

var bar: ProgressBar
var heads: Array[Sprite2D] = []
var meters: Array[HBoxContainer] = []
var buttons := {} # touch buttons, by their action

@onready var race: Race = owner


func _ready() -> void:
	$Pause.pressed.connect(pause)
	$Help.text = "Bubu:  W jump, D boost          Dudu:  ↑ jump, → boost          3 hearts = 1 boost" if Race.two_players else "Jump: Space     Boost: Shift (3 hearts = 1 boost)     Pause: P     Back: Esc"
	bar = PROGRESS.instantiate()
	bar.set_script(null) # the levels' bar follows only one bear
	bar.name = "Track"
	bar.get_node("Halfway").visible = false
	add_child(bar)
	for side in 2:
		heads.append(bar.get_node("Bear") if side == 0 else bar.get_node("Bear").duplicate())
		if side == 1:
			bar.add_child(heads[1])
			bar.move_child(heads[1], heads[0].get_index()) # behind the first
		if side == 0 or Race.two_players:
			var meter := HBoxContainer.new()
			meter.add_theme_constant_override("separation", 6)
			for i in Racer.HEARTS + 1: # the bear, then its hearts
				var icon := TextureRect.new()
				icon.texture = HEART
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(84, 84) if i == 0 else Vector2(58, 58)
				icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				icon.pivot_offset = Vector2(29, 29)
				meter.add_child(icon)
			add_child(meter)
			meters.append(meter)
			for what in ["boost", "jump"]:
				_button(side, what)
	place_touch(170.0, Vector2(1920, 1080), Vector2.ZERO)


func _button(side: int, what: String) -> void:
	var button := TouchScreenButton.new()
	var file := {"jump": "touch_jump", "boost": "touch_run"}[what] as String
	button.texture_normal = load("res://assets/ui/%s.png" % file)
	button.texture_pressed = load("res://assets/ui/%s_down.png" % file)
	button.shape = CircleShape2D.new()
	button.shape.radius = 108.0
	button.action = "p%d_%s" % [side + 1, what]
	add_child(button)
	buttons[button.action] = button


# Called by touch.gd with the size of a thumb, what is on the screen and the strips to keep clear of.
# Alone: a thumb for each button. With two: each has a side of the screen.
func place_touch(size: float, view: Vector2, safe: Vector2) -> void:
	var gap := size * 0.16
	var left := maxf(gap * 1.5, safe.x)
	var bottom := view.y - maxf(gap, safe.y / 2.0)
	var places := {"p1_boost": left, "p1_jump": view.x - left - size * 1.2}
	if Race.two_players:
		places = {"p1_jump": left, "p1_boost": left + size * 1.2 + gap, "p2_jump": view.x - left - size * 1.2, "p2_boost": view.x - left - size * 2.2 - gap}
	for action: String in places:
		var big := size * (1.2 if action.ends_with("jump") else 1.0)
		buttons[action].position = Vector2(places[action], bottom - big)
		buttons[action].scale = Vector2.ONE * big / 200.0
	bar.offset_left = 110.0 + safe.x
	bar.offset_right = -110.0 - safe.x
	$Pause.offset_right = -40.0 - safe.x
	$Pause.offset_left = $Pause.offset_right - 86.0
	meters[0].position = Vector2(60.0 + safe.x, 112)
	if Race.two_players:
		meters[1].position = Vector2(view.x - safe.x - 450.0, 112) # left of the pause button


func _process(_delta: float) -> void:
	$Count.visible = race.clock < 1.0
	$Count.text = "Go!" if race.clock >= 0.0 else str(ceili(-race.clock))
	$Count.pivot_offset = $Count.size / 2.0
	$Count.scale = Vector2.ONE * (1.25 - 0.25 * minf(fposmod(race.clock, 1.0) * 4.0, 1.0))
	$Help.visible = not Touch.on
	bar.get_node("Flag").position.x = bar.size.x
	var lead := 0.0
	for side in 2:
		var racer := race.racers[side]
		var part := clampf(racer.position.x / Track.FINISH, 0.0, 1.0)
		lead = maxf(lead, part)
		heads[side].position.x = part * bar.size.x
		var face := racer.sprite.sprite_frames.get_frame_texture("idle", 0)
		heads[side].texture = face
		if side < meters.size():
			meters[side].get_child(0).texture = face
			for i in Racer.HEARTS:
				var heart: TextureRect = meters[side].get_child(i + 1)
				heart.modulate = Color.WHITE if i < racer.hearts else Color(0.25, 0.15, 0.2, 0.45)
				heart.scale = Vector2.ONE * (1.0 + (0.14 * sin(race.clock * 9.0) if racer.hearts == Racer.HEARTS else 0.0)) # ready
	bar.value = lead
	for action: String in buttons:
		buttons[action].visible = Touch.on and not race.over and not get_tree().paused
		if action.ends_with("boost"):
			buttons[action].modulate.a = 1.0 if race.racers[int(action[1]) - 1].hearts == Racer.HEARTS else 0.45


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Levels.fade_to(race, Race.LEVELS)
	elif event.is_action_pressed("pause"):
		pause()


func pause() -> void:
	if get_tree().paused or race.has_node("Fade") or race.over:
		return
	var settings := SETTINGS.instantiate()
	settings.level = race
	settings.back = Race.LEVELS
	settings.closed.connect(func() -> void: get_tree().paused = false)
	race.add_child(settings)
	get_tree().paused = true
