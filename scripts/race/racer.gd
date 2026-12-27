class_name Racer
extends Node2D

signal noise(what: String)
# A bear in a kart. It drives by itself; the player, or the computer, jumps and boosts.

const SPEED := 900.0 # px per second
const BOOST := 1400.0
const CRASHED := 260.0
const ACCEL := 800.0
const BRAKE := 1100.0
const HILL := 0.3 # how much a slope matters
const GRAVITY := 3200.0
const JUMP := 1100.0
const BUFFER := 0.12 # remembers a jump pressed just before landing
const COYOTE := 0.1 # can still jump just after flying off the top of a hill
const STUN := 0.8 # seconds
const SAFE := 1.8 # no second crash this soon
const CHARGE := 4.0 # seconds until the next boost is ready
const CARRY := 0.9 # seconds to come back after a fall
const SIZE := 0.46 # the bears' size in the levels

var bear := 0 # 0 Bubu, 1 Dudu
var side := 0 # 0 the front lane, 1 the lane behind
var y := 0.0 # of the wheels
var speed := 0.0
var fall := 0.0 # px per second, down
var on_road := true
var charge := 0.0 # 1 is ready
var stun := 0.0
var safe := 0.0
var boost := 0.0
var buffer := 0.0
var coyote := 0.0
var time := -1.0 # when it finished
var carry := 0.0 # being brought back to the road
var fell_from := Vector2.ZERO # x and up
var spot := Vector2.ZERO # x and up of where it comes back

var sprite := AnimatedSprite2D.new()
var body := Node2D.new() # everything that tilts
var wheels: Array[Sprite2D] = []
var flame := Sprite2D.new()
var shadow := Sprite2D.new()
var dust := CPUParticles2D.new()


func _ready() -> void:
	z_index = 2 - side
	shadow.texture = preload("res://assets/race/shadow.png")
	shadow.scale = Vector2(0.85, 0.7)
	add_child(shadow)
	dust.texture = preload("res://assets/effects/puff.png")
	dust.position = Vector2(-60, -8)
	dust.amount = 10
	dust.lifetime = 0.4
	dust.direction = Vector2(-1, -0.4)
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 40.0
	dust.initial_velocity_max = 120.0
	dust.scale_amount_min = 0.2
	dust.scale_amount_max = 0.45
	dust.color = Color(1, 1, 1, 0.6)
	add_child(dust)
	body.scale = Vector2(SIZE, SIZE)
	add_child(body)
	flame.texture = preload("res://assets/effects/fireball.png")
	flame.position = Vector2(-215, -74)
	body.add_child(flame)
	sprite.sprite_frames = Skins.dress(load("res://characters/%s_frames.tres" % ["bubu", "dudu"][bear]))
	sprite.position = Vector2(-22, -178)
	sprite.add_child(Hat.new())
	sprite.play("idle")
	body.add_child(sprite)
	var kart := Sprite2D.new()
	kart.texture = load("res://assets/race/kart_%s.png" % ["bubu", "dudu"][bear])
	kart.position = Vector2(0, -115)
	body.add_child(kart)
	for x: float in [-92, 88]:
		var wheel := Sprite2D.new()
		wheel.texture = preload("res://assets/race/wheel.png")
		wheel.position = Vector2(x, -37)
		body.add_child(wheel)
		wheels.append(wheel)
	y = Track.height(position.x)
	_show(0.0)


# push: over 1 to catch up. go: false before the start and after the finish.
func drive(delta: float, go: bool, jump: bool, use_boost: bool, push: float) -> void:
	stun = maxf(stun - delta, 0.0)
	safe = maxf(safe - delta, 0.0)
	boost = maxf(boost - delta, 0.0)
	if go and boost == 0.0:
		charge = minf(charge + delta / CHARGE, 1.0)
	coyote = COYOTE if on_road else coyote - delta
	buffer = BUFFER if jump else buffer - delta
	if carry > 0.0:
		_come_back(delta)
		return
	var can_act := go and stun == 0.0
	if can_act and use_boost and charge == 1.0:
		charge = 0.0
		start_boost(1.5)

	var target := 0.0
	if go:
		target = CRASHED if stun > 0.0 else (BOOST if boost > 0.0 else SPEED) * push * (1.0 + HILL * Track.slope(position.x))
	speed = move_toward(speed, target, (ACCEL if target > speed else BRAKE) * (2.0 if boost > 0.0 else 1.0) * delta)
	var was_up := up()
	position.x += speed * delta

	var road := Track.height(position.x) - Track.road(position.x, was_up) # INF over a hole
	var along := Track.slope(position.x) * speed # how fast the road itself goes down
	if can_act and buffer > 0.0 and coyote > 0.0:
		fall = minf(along, 0.0) - JUMP
		on_road = false
		buffer = 0.0
		coyote = 0.0
		noise.emit("jump")
	elif on_road and y + fall * delta + 2.0 < road: # flies off the top of a hill
		on_road = false
	if on_road:
		y = road
		fall = along
	else:
		fall += GRAVITY * delta
		y += fall * delta
		if y >= road:
			y = road
			fall = along
			on_road = true
	if Track.inside(position.x, up()) or y > Track.LOW + 700.0:
		fell_from = Vector2(position.x, up())
		spot = Track.safe_spot(position.x)
		carry = CARRY
		boost = 0.0
		noise.emit("hit")
	_show(delta)


# After hitting a ledge or falling into a hole: in an arc to the next good place, and on from there.
func _come_back(delta: float) -> void:
	carry = maxf(carry - delta, 0.0)
	var part := smoothstep(0.0, 1.0, 1.0 - carry / CARRY)
	var at := fell_from.lerp(spot, part)
	position.x = at.x
	y = Track.height(at.x) - at.y - 170.0 * sin(PI * part)
	on_road = carry == 0.0
	speed = SPEED * 0.4 if on_road else 0.0
	fall = 0.0
	safe = 0.9
	_show(delta)


# px above the hills
func up() -> float:
	return Track.height(position.x) - y


# px between the wheels and the road, INF over a hole
func air() -> float:
	return up() - Track.road(position.x, up())


# With two players: along with the leader, at the same height above the hills.
func pull(x: float) -> void:
	if carry > 0.0:
		if spot.x < x:
			spot = Track.safe_spot(x)
	elif position.x < x:
		var high := up()
		position.x = x
		y = Track.height(x) - high


func start_boost(seconds: float) -> void:
	boost = maxf(boost, seconds)


func crash() -> void:
	stun = STUN
	safe = SAFE
	boost = 0.0
	speed *= 0.35


func _show(delta: float) -> void:
	position.y = y - side * 30.0
	if carry > 0.0:
		body.rotation = TAU * smoothstep(0.0, 1.0, 1.0 - carry / CARRY) # head over heels
	var tilt := body.rotation if carry > 0.0 else atan(Track.slope(position.x)) if on_road else atan2(fall, maxf(speed, 1.0)) * 0.5
	body.rotation = lerp_angle(body.rotation, tilt, 1.0 - exp(-14.0 * delta))
	body.position.x = 5.0 * sin(stun * 45.0) if stun > 0.0 else 0.0
	body.modulate.a = 0.5 if stun == 0.0 and fmod(safe, 0.2) > 0.1 else 1.0
	for wheel in wheels:
		wheel.rotation += speed * delta / (38.0 * SIZE)
	flame.visible = boost > 0.0
	flame.scale = Vector2(1.0 + 0.2 * sin(boost * 40.0), 0.85)
	shadow.visible = air() < 900.0 and carry == 0.0
	shadow.position.y = air() if shadow.visible else 0.0
	shadow.rotation = atan(Track.slope(position.x))
	dust.emitting = on_road and speed > SPEED * 0.5
	sprite.play("hurt" if stun > 0.0 or carry > 0.0 else "idle" if on_road else "jump")
