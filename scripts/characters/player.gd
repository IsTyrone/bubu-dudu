class_name Player
extends CharacterBody2D

const TILE := 96.0
const COYOTE := 0.10 # can still jump just after leaving a ledge
const BUFFER := 0.12 # remembers a jump pressed just before landing
const MAX_FALL := 17.0 * TILE
const SHORT_HOP := 0.45 # upward speed kept when jump is released early
const HURT_TIME := 1.2 # how long the hurt (crying) animation plays after a fall
const SAFE_TIME := 2.4 # no hit this soon after being punched or coming back from a fall
const FIGHT_TIME := 0.55 # how long the fight animation plays after a punch or a stomp
const PUNCH_TIME := 0.45 # how long a punch can hit; also the wait before the next one
const PUNCH_REACH := 115.0 # px in front of the player's middle
const STOMP_BOUNCE := 0.85 # share of a full jump's speed, when jump is held
const LEAN := 7.0 # degrees at full speed
const HARD_LANDING := 5.0 # tiles fallen before the screen shakes

const CRY := "res://songs/effects/cry.wav" # not in the public repository; without it a simple sound plays

static var chosen := 0 # kept from level to level

@export var characters: Array[CharacterStats]
@export var only := -1 ## The bear this level is for: 0 Bubu, 1 Dudu, -1 any

var current := 0
var coyote := 0.0
var buffer := 0.0
var hurt := 0.0
var done := false # reached the flag, or game over
var safe := 0.0
var fight := 0.0
var punching := 0.0
var can_cut := false # true while a jump can still be shortened
var squash := Vector2.ONE # stretches the sprite around the feet
var squash_tween: Tween
var skidding := false
var peak := 0.0 # highest point of the current jump

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: GameCamera = $Camera
@onready var spawn := position # a checkpoint moves it
@onready var normal_scale := sprite.scale


func _ready() -> void:
	sprite.add_child(Hat.new())
	_use_character(chosen if only < 0 else only)
	if ResourceLoader.exists(CRY):
		$HurtSound.stream = load(CRY)
	peak = position.y
	camera.snap()


func _physics_process(delta: float) -> void:
	hurt = maxf(hurt - delta, 0.0)
	safe = maxf(safe - delta, 0.0)
	fight = maxf(fight - delta, 0.0)
	punching = maxf(punching - delta, 0.0)
	var stats := characters[current]
	var gravity := 2.0 * stats.jump_height * TILE / stats.time_to_apex ** 2
	var can_act := hurt == 0.0 and not done

	if not is_on_floor():
		var g := gravity * (stats.fall_multiplier if velocity.y > 0.0 else 1.0)
		velocity.y = minf(velocity.y + g * delta, MAX_FALL)

	coyote = COYOTE if is_on_floor() else coyote - delta
	buffer = BUFFER if can_act and Input.is_action_just_pressed("jump") else buffer - delta
	if buffer > 0.0 and coyote > 0.0:
		# The half step of gravity makes the peak land exactly on jump_height.
		velocity.y = -gravity * stats.time_to_apex + 0.5 * gravity * delta
		buffer = 0.0
		coyote = 0.0
		can_cut = true
		_squash_to(Vector2(0.85, 1.2), 0.24)
		$JumpDust.restart()
		$JumpSound.play()
	if velocity.y >= 0.0:
		can_cut = false
	elif can_cut and not Input.is_action_pressed("jump"):
		velocity.y *= SHORT_HOP
		can_cut = false

	var dir := Input.get_axis("move_left", "move_right") if can_act else 0.0
	var top := stats.run_speed if Input.is_action_pressed("run") else stats.walk_speed
	var rate := stats.accel if dir else stats.friction
	var turning := is_on_floor() and velocity.x * dir < -3.0 * TILE
	if turning and not skidding:
		_squash_to(Vector2(1.16, 0.88), 0.2)
		$JumpDust.restart()
	skidding = turning
	velocity.x = move_toward(velocity.x, dir * top * TILE, rate * TILE * delta)

	var was_airborne := not is_on_floor()
	var was_rising := velocity.y < 0.0
	move_and_slide()
	if was_rising and is_on_ceiling():
		_bump_block()
	if was_airborne and is_on_floor():
		_land((position.y - peak) / TILE)
	peak = position.y if is_on_floor() else minf(peak, position.y)

	if can_act and only < 0 and Input.is_action_just_pressed("swap"):
		_use_character((current + 1) % characters.size())
		chosen = current
		_squash_to(Vector2(0.55, 0.55), 0.34)
		$SwapHearts.restart()
		$SwapSparkles.restart()
	if can_act and characters[current].can_punch and punching == 0.0 and Input.is_action_just_pressed("punch"):
		punching = PUNCH_TIME
		fight = FIGHT_TIME
		sprite.play("fight")
		sprite.frame = 0
		_squash_to(Vector2(1.12, 0.94), 0.2)
	if position.y > camera.limit_bottom + 2.0 * TILE:
		respawn()
	_animate(dir, delta)
	if punching > 0.0:
		_punch()


func respawn() -> void:
	position = spawn
	velocity = Vector2.ZERO
	buffer = 0.0
	hurt = HURT_TIME
	safe = SAFE_TIME
	$HurtSound.play()
	get_tree().call_group("hud", "lose_life")
	peak = position.y
	reset_physics_interpolation()
	camera.snap()


# Knocks out every enemy just in front of the player.
func _punch() -> void:
	var facing := -1.0 if sprite.flip_h else 1.0
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		var to := enemy.global_position - global_position
		if to.x * facing > -10.0 and to.x * facing < PUNCH_REACH and absf(to.y) < 80.0:
			enemy.knock_out(facing)
			$HitSound.play()
			camera.shake(0.6)


# Called by an enemy the player landed on. Letting go of jump shortens the bounce, like any jump.
func stomp() -> void:
	var stats := characters[current]
	velocity.y = -2.0 * stats.jump_height * TILE / stats.time_to_apex * STOMP_BOUNCE
	can_cut = true
	fight = FIGHT_TIME
	peak = position.y
	_squash_to(Vector2(0.85, 1.2), 0.24)
	$LandDust.restart()
	$HitSound.play()


# Called by an enemy that hit the player.
func knock_back(dir: float) -> void:
	velocity = Vector2(dir * 7.0, -8.0) * TILE
	can_cut = false
	buffer = 0.0
	hurt = HURT_TIME
	punching = 0.0
	safe = SAFE_TIME
	$HurtSound.play()
	get_tree().call_group("hud", "lose_life")
	camera.shake(0.7)


# Falls longer than a short hop all reach top speed, so the height fallen decides how hard it looks.
func _land(tiles_fallen: float) -> void:
	if tiles_fallen < 0.3:
		return
	_squash_to(Vector2.ONE.lerp(Vector2(1.2, 0.82), clampf(tiles_fallen / 4.5, 0.35, 1.0)), 0.26)
	$LandDust.restart()
	if tiles_fallen >= HARD_LANDING:
		camera.shake(clampf(tiles_fallen / 8.0, 0.0, 1.0))


# Like Mario, one hit bumps one block: the one above the head, or else the one a shoulder touched.
func _bump_block() -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var ground := hit.get_collider() as Ground
		if ground == null or hit.get_normal().y < 0.5:
			continue
		var above := Vector2(global_position.x, hit.get_position().y - 8.0)
		var cell := ground.local_to_map(ground.to_local(above))
		if ground.get_cell_source_id(cell) == -1:
			above.x = hit.get_position().x + signf(hit.get_position().x - global_position.x) * 2.0
			cell = ground.local_to_map(ground.to_local(above))
		ground.bump(cell)
		return


# Called by the flag at the end of a level.
func cheer() -> void:
	done = true
	can_cut = false
	$SwapHearts.restart()
	$SwapSparkles.restart()


# The goal takes over from here, for the kiss or the toilet.
func rest() -> void:
	set_physics_process(false)
	velocity = Vector2.ZERO
	$RunDust.emitting = false
	sprite.modulate.a = 1.0
	sprite.speed_scale = 1.0
	sprite.scale = normal_scale
	sprite.rotation = 0.0
	sprite.play("idle")


# Snaps to a shape, then springs back to normal.
func _squash_to(shape: Vector2, spring_time: float) -> void:
	if squash_tween:
		squash_tween.kill()
	squash_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	squash_tween.tween_property(self, "squash", shape, 0.04)
	squash_tween.tween_property(self, "squash", Vector2.ONE, spring_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _use_character(index: int) -> void:
	current = index
	sprite.sprite_frames = Skins.dress(characters[index].frames)
	sprite.play("idle")


func _animate(dir: float, delta: float) -> void:
	if dir:
		sprite.flip_h = dir < 0.0
	var anim := "idle"
	var in_pit := position.y > camera.limit_bottom - TILE
	if hurt > 0.0 or in_pit:
		anim = "hurt"
	elif fight > 0.0 and sprite.sprite_frames.has_animation("fight"):
		anim = "fight"
	elif not is_on_floor():
		anim = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 0.3 * TILE:
		var running := absf(velocity.x) > characters[current].walk_speed * TILE * 1.15
		# A character without a walk animation uses the run for both.
		anim = "run" if running or not sprite.sprite_frames.has_animation("walk") else "walk"
	var moving := anim == "run" or anim == "walk"
	sprite.speed_scale = clampf(absf(velocity.x) / (6.0 * TILE), 0.5, 1.7) if moving else 1.0
	sprite.play(anim)

	var pace := velocity.x / (characters[current].run_speed * TILE) # -1 to 1
	sprite.rotation_degrees = move_toward(sprite.rotation_degrees, pace * LEAN if moving else 0.0, 70.0 * delta)
	sprite.scale = normal_scale * squash # the sprite's origin is at the feet, so they stay planted
	sprite.modulate.a = 0.45 if fmod(safe, 0.2) > 0.1 else 1.0 # blinks while safe
	$RunDust.emitting = anim == "run" and absf(pace) > 0.85
