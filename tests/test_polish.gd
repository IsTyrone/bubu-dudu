extends SceneTree
# Checks the squash, particles, coins, camera and bouncing blocks:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_polish.gd

const TILE := 96.0
var p: Node
var level: Node
var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_polish.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	_run()


func _run() -> void:
	level = load("res://scenes/levels/level_1.tscn").instantiate()
	level.get_node("Enemies").free() # tested in test_enemy.gd
	level.get_node("Goal").free() # tested in test_levels.gd
	root.add_child(level)
	p = level.get_node("Player")
	await ticks(5)
	var normal: Vector2 = p.normal_scale

	# Squash and stretch
	await place(5)
	Input.action_press("jump")
	var most := await extremes(12)
	check(most.y_max > 1.15 and most.x_min < 0.9, "takeoff stretches to %.2f x %.2f" % [most.x_min, most.y_max])
	check(p.get_node("JumpDust").emitting, "takeoff kicks up dust")
	while not p.is_on_floor():
		await ticks(1)
	most = await extremes(10)
	check(most.x_max > 1.15 and most.y_min < 0.86, "landing squashes to %.2f x %.2f" % [most.x_max, most.y_min])
	check(p.get_node("LandDust").emitting, "landing kicks up dust")
	check(p.camera.trauma == 0.0, "an ordinary jump does not shake the screen")
	await ticks(30)
	check(p.sprite.scale.is_equal_approx(normal), "springs back to normal size")
	check(p.sprite.position == Vector2.ZERO, "sprite pivot stays at the feet")

	# Running
	await place(2)
	Input.action_press("move_right")
	await ticks(40)
	check(not p.get_node("RunDust").emitting, "no footstep dust at walking speed")
	check(p.sprite.animation == "walk", "Bubu uses the walk animation when walking")
	Input.action_press("run")
	await ticks(12)
	check(p.sprite.animation == "run", "Bubu switches to the run animation with Shift")
	await place(1)
	Input.action_press("move_right")
	Input.action_press("run")
	await ticks(38)
	check(p.sprite.rotation_degrees >= 5 and p.sprite.rotation_degrees <= 8, "leans %.1f degrees when running right" % p.sprite.rotation_degrees)
	check(p.get_node("RunDust").emitting, "footstep dust at full speed")
	var ahead: float = p.camera.position.x - p.position.x
	check(ahead > TILE, "camera looks %.1f tiles ahead" % (ahead / TILE))
	Input.action_release("move_right")
	Input.action_press("move_left")
	most = await extremes(8)
	check(most.x_max > 1.1 and most.y_min < 0.93, "turning round squashes to %.2f x %.2f" % [most.x_max, most.y_min])
	await ticks(45)
	check(p.sprite.rotation_degrees < -1, "leans the other way when running left")

	# Swap
	await place(9)
	await ticks(20)
	Input.action_press("swap")
	most = await extremes(26)
	check(p.current == 1 and most.x_min < 0.75 and most.x_max > 1.02, "swap pops between %.2f and %.2f" % [most.x_min, most.x_max])
	check(p.get_node("SwapHearts").emitting or p.get_node("SwapSparkles").emitting, "swap bursts hearts and sparkles")

	await place(2)
	Input.action_press("move_right")
	await ticks(40)
	check(p.current == 1 and p.sprite.animation == "walk", "Dudu uses the walk animation when walking")
	Input.action_press("run")
	await ticks(20)
	check(p.sprite.animation == "run", "Dudu switches to the run animation with Shift")
	await place(24, 12.2)
	while p.position.y < 13.3 * TILE:
		await ticks(1)
	await ticks(1)
	check(p.sprite.animation == "hurt", "Dudu cries while falling into a pit")
	while p.hurt == 0.0:
		await ticks(1)
	await place(9)
	for i in 2: # past the two together, back to Bubu
		Input.action_press("swap")
		await ticks(3)
		release()
		await ticks(3)
	await place(24, 12.2)
	while p.position.y < 13.3 * TILE:
		await ticks(1)
	await ticks(1)
	check(p.current == 0 and p.sprite.animation == "hurt", "Bubu cries while falling into a pit")
	while p.hurt == 0.0:
		await ticks(1)
	await ticks(60)
	check(p.sprite.animation == "hurt" and p.is_on_floor(), "and is still crying a second after respawning")
	await ticks(20)
	check(p.sprite.animation == "idle", "then goes back to normal")

	# Camera height and shake. Tile 8 is at the bottom limit, so use the raised steps near the end.
	await place(70.5, 9)
	await ticks(60)
	var y: float = p.camera.position.y
	Input.action_press("jump")
	await ticks(25)
	check(absf(p.camera.position.y - y) < 2.0, "camera height holds still during a jump")
	release()
	await ticks(60)
	await place(74, 4)
	while not p.is_on_floor():
		await ticks(1)
	await ticks(2)
	check(p.camera.trauma > 0.5 and p.camera.offset != Vector2.ZERO and p.camera.offset.length() < 13, "a long fall gives a small shake (%.1f px)" % p.camera.offset.length())
	await ticks(40)
	check(p.camera.offset.length() < 0.01, "shake settles")

	# Bouncing block: blocks sit at tiles 46-48, row 9
	var ground: Node = level.get_node("Ground")
	await place(47)
	Input.action_press("jump")
	for i in 40:
		await ticks(1)
		if ground.bouncing.size():
			break
	check(ground.bouncing.keys() == [Vector2i(47, 9)], "hitting a block from below bounces that block only: %s" % [ground.bouncing.keys()])
	await ticks(4)
	var copy: Node2D = ground.bouncing.values()[0]
	check(copy.position.y < 9.5 * TILE - 8, "block rises %.0f px" % (9.5 * TILE - copy.position.y))
	check(p.position.y > 10 * TILE + 100, "block stays solid while bouncing")
	release()
	await ticks(40)
	check(ground.bouncing.is_empty() and ground.get_child_count() == 0, "block settles back")
	await place(47, 9)
	await ticks(30)
	check(p.is_on_floor() and absf(p.position.y - 9 * TILE) < 1, "can stand on a block that has bounced")

	# Coins
	var hud: Node = level.get_node("Hud")
	var before: int = hud.coins
	var coin: Node2D = level.get_node("Coins/Coin1")
	var total: int = level.get_node("Coins").get_child_count()
	p.position = coin.position + Vector2(0, 40)
	p.velocity = Vector2.ZERO
	await ticks(4)
	check(hud.coins == before + 1 and hud.get_node("Coins/Count").text == "x %d" % hud.coins, "coin adds one: \"%s\"" % hud.get_node("Coins/Count").text)
	check(hud.counter.scale.x > 1.05, "counter bumps")
	await ticks(60)
	check(not is_instance_valid(coin) and hud.coins <= before + 3, "coin disappears after its sparkle")
	check(hud.counter.scale.is_equal_approx(Vector2.ONE), "counter settles")
	for c: Node2D in level.get_node("Coins").get_children():
		p.position = c.position + Vector2(0, 40)
		p.velocity = Vector2.ZERO
		await ticks(3)
	check(hud.coins == total, "all %d coins can be collected, once each (%d)" % [total, hud.coins])

	# Question block at tile 15, row 8
	var cell := Vector2i(15, 8)
	before = hud.coins
	check(ground.get_cell_atlas_coords(cell) == Ground.QUESTION, "question block starts full")
	for hit in 2:
		await place(15)
		Input.action_press("jump")
		await ticks(20)
		if hit == 0:
			check(ground.bouncing.has(cell), "question block bounces when hit from below")
		else:
			check(ground.bouncing.is_empty(), "empty block does not bounce")
		release()
		await ticks(80)
		check(hud.coins == before + 1, "coins from the question block after hit %d: %d" % [hit + 1, hud.coins - before])
	check(ground.get_cell_atlas_coords(cell) == Ground.EMPTY and ground.get_child_count() == 0, "it stays as an empty block, with nothing left behind")
	await place(15, 8)
	await ticks(30)
	check(p.is_on_floor() and absf(p.position.y - 8 * TILE) < 1, "can stand on the empty block")

	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func extremes(n: int) -> Dictionary:
	var e := {x_min = 9.0, x_max = 0.0, y_min = 9.0, y_max = 0.0}
	for i in n:
		await ticks(1)
		var s: Vector2 = p.sprite.scale / p.normal_scale
		e.x_min = minf(e.x_min, s.x)
		e.x_max = maxf(e.x_max, s.x)
		e.y_min = minf(e.y_min, s.y)
		e.y_max = maxf(e.y_max, s.y)
	return e


func place(tile_x: float, tile_y := 12.0) -> void:
	release()
	p.position = Vector2((tile_x + 0.5) * TILE, tile_y * TILE)
	p.velocity = Vector2.ZERO
	p.hurt = 0.0
	p.peak = p.position.y
	p.camera.snap()
	await ticks(12 if tile_y == 12.0 else 1)


func release() -> void:
	for a in ["move_left", "move_right", "run", "jump", "swap"]:
		Input.action_release(a)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
