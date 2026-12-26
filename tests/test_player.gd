extends SceneTree
# Plays the test level with simulated input:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_player.gd

const TILE := 96.0
var p: Node
var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_player.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	Ground.diamond_chance = 0.0 # tested in test_extras.gd
	_run()


func _run() -> void:
	var level: Node = load("res://scenes/levels/level_1.tscn").instantiate()
	level.get_node("Enemies").free() # tested in test_enemy.gd
	level.get_node("Goal").free() # tested in test_levels.gd
	root.add_child(level)
	p = level.get_node("Player")
	await ticks(5)
	check(p.is_on_floor() and p.sprite.animation == "idle", "starts idle on the ground")

	for who in 3:
		var stats: Resource = p.characters[who]
		var label: String = ["Bubu", "Dudu", "Both together"][who]
		await place(3)
		if p.current != who:
			await tap("swap")
		check(p.current == who, label + " is active")
		var full := await jump_height(60)
		check(absf(full - stats.jump_height) < 0.05, "%s full jump %.2f tiles (want %.2f)" % [label, full, stats.jump_height])
		var hop := await jump_height(4)
		check(hop < full * 0.6, "%s short hop %.2f tiles" % [label, hop])
		await place(1)
		Input.action_press("move_right")
		Input.action_press("run")
		await ticks(45)
		check(absf(p.velocity.x / TILE - stats.run_speed) < 0.01, "%s runs at %.1f tiles/s" % [label, p.velocity.x / TILE])
		check(p.sprite.animation == "run", label + " shows the run animation")
		release()

	for late: Array in [[4, true], [9, false]]:
		await place(21)
		Input.action_press("move_right")
		while p.is_on_floor():
			await ticks(1)
		await ticks(late[0] - 1)
		Input.action_press("jump")
		await ticks(2)
		check((p.velocity.y < 0) == late[1], "jump %d ticks after a ledge %s" % [late[0], "works" if late[1] else "is refused"])
		release()

	await place(3)
	await tap("jump")
	while p.velocity.y <= 0 or p.position.y < 12 * TILE - 70:
		await ticks(1)
	check(not p.is_on_floor(), "still airborne for the buffer test")
	await tap("jump")
	await ticks(6)
	check(p.velocity.y < 0, "jump pressed just before landing is remembered")

	await place(3)
	Input.action_press("jump")
	await ticks(2)
	Input.action_release("jump")
	await ticks(1)
	p.position.y = 12 * TILE
	p.velocity = Vector2.ZERO
	await ticks(1)
	Input.action_release("jump")
	await ticks(1)
	Input.action_press("jump")
	await ticks(2)
	check(p.velocity.y < -15 * TILE, "releasing and re-pressing quickly still gives a full jump")
	release()

	await place(24, 13)
	while p.hurt == 0.0:
		await ticks(1)
	await ticks(1)
	var cry: AudioStreamPlayer = p.get_node("HurtSound")
	check(cry.playing and cry.stream.get_length() < p.HURT_TIME + 0.3, "and cries out loud, about as long as on screen")
	check(not ResourceLoader.exists(p.CRY) or cry.stream.resource_path == p.CRY, "with the real cry, if it is there")
	check(p.position.distance_to(p.spawn) < 5 and p.sprite.animation == "hurt", "falling in a pit respawns with the hurt animation")

	for who in 3:
		await place(2)
		if p.current != who:
			await tap("swap")
		check(await bot(), "%s can finish the course (reached tile %.1f)" % [["Bubu", "Dudu", "Both together"][who], p.position.x / TILE])
		release()

	await place(2)
	while p.current != 2:
		await tap("swap")
	await ticks(30)
	Input.action_press("punch")
	await ticks(3)
	Input.action_release("punch")
	check(p.punching == 0.0 and p.fight == 0.0, "the two together can't punch")
	check(Player.chosen == 2, "the choice is kept for the next level")
	Player.chosen = 0
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


# Runs right, jumping at gaps and walls.
func bot() -> bool:
	var ground: TileMapLayer = p.get_parent().get_node("Ground")
	Input.action_press("move_right")
	Input.action_press("run")
	var hopping := false
	for i in 60 * 30:
		var cell := Vector2i(int(p.position.x / TILE), int((p.position.y - 5) / TILE))
		var wall := ground.get_cell_source_id(cell + Vector2i(1, 0)) != -1 or ground.get_cell_source_id(cell + Vector2i(2, 0)) != -1
		var gap := true # a pit has no floor all the way down; a step does
		for y in range(cell.y + 1, 14):
			gap = gap and ground.get_cell_source_id(Vector2i(cell.x + 1, y)) == -1
		if p.is_on_floor() and (wall or gap):
			Input.action_release("jump")
			await ticks(1)
			Input.action_press("jump")
			hopping = wall and not gap
			await ticks(2) # simulated input lands a frame late; wait until airborne
		elif hopping and not wall: # cleared the step: let go for a short hop
			Input.action_release("jump")
			hopping = false
		await ticks(1)
		if p.position.y > 14.2 * TILE:
			print("      fell at tile %.1f" % (p.position.x / TILE))
			return false
		if p.position.x > 78 * TILE:
			return true
	return false


func jump_height(hold: int) -> float:
	await place(3)
	var top: float = p.position.y
	var start := top
	Input.action_press("jump")
	for i in 70:
		await ticks(1)
		if i == hold:
			Input.action_release("jump")
		top = minf(top, p.position.y)
	release()
	return (start - top) / TILE


func place(tile_x: float, tile_y := 12.0) -> void:
	release()
	p.position = Vector2((tile_x + 0.5) * TILE, tile_y * TILE)
	p.velocity = Vector2.ZERO
	p.hurt = 0.0
	await ticks(12 if tile_y == 12.0 else 1)


func tap(action: String) -> void:
	Input.action_press(action)
	await ticks(1)
	Input.action_release(action)
	await ticks(1)


func release() -> void:
	for a in ["move_left", "move_right", "run", "jump", "swap"]:
		Input.action_release(a)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
