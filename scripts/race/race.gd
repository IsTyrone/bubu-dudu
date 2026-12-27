class_name Race
extends Node2D
# One race between Bubu and Dudu: the countdown, who presses what, the computer's driving, the camera and the result.

const FINISH := preload("res://scenes/ui/finish.tscn")
const SCENE := "res://scenes/race/race.tscn"
const MENU := "res://scenes/ui/race_menu.tscn"
const LEVELS := "res://scenes/ui/race_levels.tscn"
const PRICE := 150 # coins, see Levels.coins()
const AHEAD := 100.0 # px: the lane behind starts and ends this much further, so both bears can be seen at the start
const LEASH := 800.0 # px: with two players, how far the last can fall behind, so both stay on the screen
# The keys for two on one keyboard, and the button of each one's gamepad. Alone, all of them work, and the keys of the levels too.
const KEYS := {
	p1_jump = [KEY_W, 0, JOY_BUTTON_A], p1_boost = [KEY_D, 0, JOY_BUTTON_X],
	p2_jump = [KEY_UP, 1, JOY_BUTTON_A], p2_boost = [KEY_RIGHT, 1, JOY_BUTTON_X],
}
# The computer in easy, hard and insane: its speed, and how many rocks, holes and ledges it doesn't see
const SKILL := [[0.93, 0.35], [0.94, 0.2], [0.97, 0.1]]

static var two_players := false
static var first := 0 # the bear of the first player: 0 Bubu, 1 Dudu

var racers: Array[Racer] = []
var clock := -3.0 # seconds since the start
var over := false
var seen := {} # the hurdle the computer looks at, and whether it will jump
var skill: Array = SKILL[Track.level]
var high := 0.0 # px above the hills, where the camera looks
var follow := 0.0

@onready var track: Track = $Track
@onready var camera: Camera2D = $Camera


static func _static_init() -> void:
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = KEYS[action][0]
		InputMap.action_add_event(action, key)
		var button := InputEventJoypadButton.new()
		button.device = KEYS[action][1]
		button.button_index = KEYS[action][2]
		InputMap.action_add_event(action, button)


func _ready() -> void:
	_scenery(Track.LEVELS[Track.level])
	for side in 2:
		var racer := Racer.new()
		racer.side = side
		racer.bear = first if side == 0 else 1 - first
		racer.position.x = 1.0 * Track.TILE + side * AHEAD
		add_child(racer)
		racers.append(racer)
		if side == 0 or two_players:
			racer.noise.connect(sound)
	_look(0.0)
	camera.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var before := clock
	clock += delta
	if ceilf(before) != ceilf(clock) and clock < 1.0:
		sound("checkpoint" if clock >= 0.0 else "coin")
	for side in 2:
		var racer := racers[side]
		var jump := false
		var boost := false
		if side == 1 and not two_players:
			var wish := _computer(racer)
			jump = wish[0]
			boost = wish[1]
		else:
			jump = _pressed(side, "jump")
			boost = _pressed(side, "boost")
		var from := racer.position.x
		racer.drive(delta, clock >= 0.0 and racer.time < 0.0, jump, boost, _push(side))
		if racer.time < 0.0 and clock >= 0.0:
			_meet(racer, from)
			if racer.position.x >= Track.FINISH + side * AHEAD:
				racer.time = clock
				_arrived()
	if two_players and not over:
		var lead := maxf(racers[0].position.x, racers[1].position.x)
		for racer in racers:
			racer.pull(lead - LEASH)
	_look(delta)


func _pressed(side: int, what: String) -> bool:
	if two_players:
		return Input.is_action_just_pressed("p%d_%s" % [side + 1, what])
	return ["p1_" + what, "p2_" + what, {"jump": "jump", "boost": "run"}[what]].any(func(action: String) -> bool: return Input.is_action_just_pressed(action))


# Keeps it exciting: whoever is behind drives a little faster.
func _push(side: int) -> float:
	var behind := racers[1 - side].position.x - racers[side].position.x
	if two_players:
		return 1.0 + 0.2 * clampf(behind / LEASH, 0.0, 1.0)
	return 1.0 if side == 0 else skill[0] * (1.0 + clampf(behind / 20000.0, -0.04, 0.04))


# Whether the computer jumps and boosts now.
func _computer(racer: Racer) -> Array[bool]:
	var next := track.next_hurdle(racer.position.x, racer.up())
	if next.is_empty():
		return [false, true]
	if seen.get("x") != next.x:
		seen = {x = next.x, jumps = randf() >= skill[1]}
	var ahead: float = next.x - racer.position.x
	return [seen.jumps and racer.on_road and ahead < racer.speed * next.lead + 10.0, racer.on_road and ahead > 500.0]


# What the kart drove over since the last tick.
func _meet(racer: Racer, from: float) -> void:
	if racer.carry > 0.0:
		return
	var up := racer.up()
	for item in track.items:
		if item.x < from - 60.0 or item.x > racer.position.x + 60.0 or item.taken[racer.side]:
			continue
		match item.kind:
			"heart":
				if racer.hearts < Racer.HEARTS and absf(up + Track.HEART_LOW - item.up) < 85.0:
					item.taken[racer.side] = true
					racer.hearts += 1
					if racer.side == 0 or two_players:
						sound("coin")
					# Each bear has its own; the player's are gone, and in a race for two they fade first
					item.node.modulate.a = 0.35 if two_players and false in item.taken else 0.0 if two_players or racer.side == 0 else 1.0
			"rock":
				if racer.safe == 0.0 and absf(up - item.up) < 42.0 and absf(item.x - racer.position.x) < 60.0:
					racer.crash()
					if racer.side == 0 or two_players:
						sound("hit")
			"boost":
				if absf(up - item.up) < 20.0:
					item.taken[racer.side] = true
					racer.start_boost(0.8)
					if racer.side == 0 or two_players:
						sound("fire")


# The first one over the line wins. The result comes when the other is there too, or after a moment.
func _arrived() -> void:
	if over:
		return
	over = true
	sound("checkpoint")
	await get_tree().create_timer(1.8, false, true).timeout
	if not is_inside_tree():
		return
	var finish := FINISH.instantiate()
	var winner := winner()
	finish.race = {title = "%s wins!" % ["Bubu", "Dudu"][winner.bear], time = winner.time}
	add_child(finish)


func winner() -> Racer:
	if racers[1].time >= 0.0 and (racers[0].time < 0.0 or racers[1].time < racers[0].time):
		return racers[1]
	return racers[0]


func sound(what: String) -> void:
	$Sounds.get_node(what.to_pascal_case()).play()


# The colours of the level. The scene itself has those of Easy.
func _scenery(now: Dictionary) -> void:
	if not now.has("sky"):
		return
	$Background/Sky/Picture.texture = load("res://assets/world/sky_%s.png" % now.sky)
	for hills: String in ["hills_far", "hills_near"]:
		get_node("Background/%s/Picture" % hills.to_pascal_case()).texture = load("res://assets/world/%s%s.png" % [hills, now.plants])
	for part: String in now.tint:
		var node: CanvasItem = get_node("Background/" + part)
		node.modulate = Color(now.tint[part])
	var bits: CPUParticles2D = $Falling/Bits
	bits.texture = load("res://assets/effects/%s.png" % now.falling[0])
	bits.amount = now.falling[1]
	bits.scale_amount_min = now.falling[2] / 3.0
	bits.scale_amount_max = now.falling[2]
	var colors := Gradient.new()
	colors.set_color(0, Color(now.falling[3], 0.85))
	colors.set_color(1, Color(now.falling[4], 0.85))
	bits.color_initial_ramp = colors


# Jumps don't move the camera up, high roads do.
func _look(delta: float) -> void:
	var view := get_viewport_rect().size
	var lead := racers[0].position.x
	var part := 0.3 # where the leader is on the screen
	if two_players:
		var gap := absf(racers[0].position.x - racers[1].position.x)
		lead = maxf(lead, racers[1].position.x)
		part += 0.32 * gap / LEASH
	var x := minf(lead, Track.FINISH + 300.0) - part * view.x + view.x / 2.0
	var target := 0.0
	var watched := racers.slice(0, 2 if two_players else 1)
	for racer: Racer in watched:
		var up := maxf(racer.up(), 0.0)
		target += (up if racer.on_road else clampf(follow, up - 200.0, up)) / watched.size()
	follow = target
	high = lerpf(high, follow, 1.0 - exp(-5.0 * delta))
	var road := Track.height(x)
	camera.position = Vector2(maxf(x, view.x / 2.0 - 200.0), clampf(lerpf(road, Track.height(lead), 0.5) - high - view.y * 0.14, view.y / 2.0, 1344.0 - view.y / 2.0))
