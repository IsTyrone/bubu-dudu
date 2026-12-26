extends SceneTree
# Checks walking, stomping and being punched:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_enemy.gd

const TILE := 96.0
var p: Node
var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_enemy.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	_run()


func _run() -> void:
	var level: Node = load("res://scenes/levels/level_1.tscn").instantiate()
	level.get_node("Goal").free() # tested in test_levels.gd
	root.add_child(level)
	p = level.get_node("Player")
	await ticks(5)
	var enemies := level.get_node("Enemies").get_children()

	# Nobody near: each one stays on its own stretch of ground. Tiles they may stand on:
	var limits := [[25, 32], [42, 56], [60, 68], [71, 88], [19, 23], [34, 39]]
	var turns := [0, 0, 0, 0, 0, 0]
	var dirs := enemies.map(func(e: Node) -> float: return e.dir)
	var stayed := true
	for i in 60 * 25:
		await ticks(1)
		for n in 6:
			var x: float = enemies[n].position.x / TILE
			stayed = stayed and x > limits[n][0] and x < limits[n][1] and enemies[n].position.y == 12 * TILE
			turns[n] += int(enemies[n].dir != dirs[n])
			dirs[n] = enemies[n].dir
	check(stayed, "enemies never walk off a ledge or into a wall")
	check(turns.min() >= 2 and turns.max() < 30, "enemies turn round at both ends %s" % [turns])

	# Jumped on, with the jump button held and not held, for both bears
	var heights := []
	for hold: bool in [false, true]:
		var enemy: Node2D = enemies[int(hold)]
		enemy.position.x = [30, 51][int(hold)] * TILE # clear of the floating blocks
		await over(enemy)
		if hold:
			Input.action_press("jump")
		await fall_on(enemy)
		check(p.velocity.y < 0 and p.hurt == 0.0, "stomping bounces the player")
		var from: float = p.position.y
		while p.velocity.y < 0:
			await ticks(1)
		heights.append((from - p.position.y) / TILE)
		Input.action_release("jump")
		await ticks(50)
		check(not is_instance_valid(enemy), "stomped enemy disappears")
	check(heights[0] > 0.4 and heights[1] > 2.5, "bounce is %.1f tiles, or %.1f holding jump" % heights)

	# Falling at top speed must still count as a stomp
	await over(enemies[2], 7.0)
	await fall_on(enemies[2])
	check(p.velocity.y < 0 and p.hurt == 0.0, "stomp works at full falling speed")
	await ticks(60)

	# Falling past him, too low for a stomp
	var kuku: Node2D = enemies[3]
	p.position = kuku.position + Vector2(0, -20)
	p.velocity = Vector2(0, 300)
	await ticks(3)
	check(is_instance_valid(kuku) and kuku.is_physics_processing(), "touching his feet while falling is not a stomp")
	while p.safe > 0.0:
		await ticks(1)

	# Febri: faster, and farts instead of punching
	var febri: Node2D = enemies[4]
	check(febri.speed > kuku.speed and febri.sprite.sprite_frames != kuku.sprite.sprite_frames, "Febri is a faster enemy with its own look")
	p.position = febri.position + Vector2(20, 0)
	p.velocity = Vector2.ZERO
	await ticks(4)
	check(p.hurt > 0.0 and p.velocity.x > 0 and febri.sprite.animation == "fart", "touching Febri knocks the player away with a fart")
	var gas: CPUParticles2D = febri.get_node("Gas")
	check(gas.emitting and gas.position.x > 0 and gas.direction.x > 0 and not febri.sprite.flip_h, "the gas goes towards the player")
	while p.safe > 0.0:
		await ticks(1)
	check(febri.sprite.animation == "walk", "then walks on")
	p.position = p.spawn # Febri may have walked into the waiting player again
	await ticks(2) # contact is noticed a tick late
	while p.hurt > 0.0 or p.safe > 0.0:
		await ticks(1)
	await over(febri)
	await fall_on(febri)
	await ticks(50)
	check(not is_instance_valid(febri), "Febri can be stomped too")

	# Boxing after beating an enemy
	p._use_character(1)
	await over(enemies[5])
	await fall_on(enemies[5])
	await ticks(2)
	check(p.velocity.y < 0 and p.sprite.animation == "fight", "Dudu boxes after stomping an enemy")
	await ticks(40)
	check(p.sprite.animation != "fight" and not is_instance_valid(enemies[5]), "then goes back to normal")

	# Walked into
	print("      kuku was at tile %.1f" % (kuku.position.x / TILE))
	kuku.position.x = 75 * TILE # away from the stairs, which would stop the player
	p.position = kuku.position + Vector2(-20, 0)
	p.velocity = Vector2.ZERO
	await ticks(1)
	while p.hurt == 0.0:
		await ticks(1)
	await ticks(2)
	check(p.velocity.x < 0 and p.sprite.animation == "hurt", "touching the side knocks the player away, crying")
	check(kuku.sprite.animation == "punch" and kuku.sprite.flip_h, "the enemy punches towards the player")
	while p.hurt > 0.0:
		await ticks(1)
	p.position = kuku.position
	await ticks(10)
	check(p.hurt == 0.0 and p.safe > 0.0, "cannot be hit again right away")
	while p.safe > 0.0:
		p.position = kuku.position
		await ticks(1)
	await ticks(2)
	check(p.hurt > 0.0, "but can be hit again later")

	# Punch button, for both bears and both directions
	while p.hurt > 0.0:
		await ticks(1)
	kuku.free()
	for who in 2:
		var name_of: String = ["Bubu", "Dudu"][who]
		p._use_character(who)
		for side: float in [1.0, -1.0]:
			var front: Node2D = await spawn(level, 48.5 + side)
			var back: Node2D = await spawn(level, 48.5 - 1.8 * side)
			p.position = Vector2(48.5, 12) * TILE
			p.velocity = Vector2.ZERO
			p.safe = 9.0
			p.sprite.flip_h = side < 0
			Input.action_press("punch")
			await ticks(3)
			Input.action_release("punch")
			check(p.sprite.animation == "fight" and not front.is_physics_processing(), "%s knocks out the enemy in front, facing %d" % [name_of, side])
			check(back.is_physics_processing(), "but not the one behind")
			await ticks(45)
			check(not is_instance_valid(front) and p.sprite.animation == "idle", "it flies off and the punch ends")
			back.free()
	# Running into an enemy while punching must beat it before it can hit
	for who in 2:
		p._use_character(who)
		var target: Node2D = await spawn(level, 50.5)
		target.speed = 2.6
		p.safe = 0.0
		p.hurt = 0.0
		p.position = Vector2(44.5, 12) * TILE
		p.velocity = Vector2.ZERO
		Input.action_press("move_right")
		Input.action_press("run")
		while target.position.x - p.position.x > 190:
			await ticks(1)
		Input.action_press("punch")
		await ticks(20)
		for a in ["punch", "move_right", "run"]:
			Input.action_release(a)
		check(p.hurt == 0.0 and (not is_instance_valid(target) or not target.is_physics_processing()), "a running punch wins")
		await ticks(50)

	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func over(enemy: Node2D, tiles := 3.0) -> void:
	p.position = enemy.position + Vector2(0, -tiles * TILE)
	p.velocity = Vector2.ZERO
	p.peak = p.position.y
	p.camera.snap()
	await ticks(8) # past the moment when a late jump off a ledge still works


func spawn(level: Node, tile_x: float) -> Node2D:
	var enemy: Node2D = load("res://scenes/characters/enemy.tscn").instantiate()
	enemy.position = Vector2(tile_x, 12) * TILE
	level.get_node("Enemies").add_child(enemy)
	await ticks(1)
	return enemy


# He keeps walking, so stay above him.
func fall_on(enemy: Node2D) -> void:
	while p.velocity.y >= 0 and not p.is_on_floor():
		p.position.x = enemy.position.x
		await ticks(1)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
