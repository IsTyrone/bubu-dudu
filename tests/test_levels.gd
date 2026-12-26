extends SceneTree
# Plays every level from start to flag with each bear and the two together (enemies removed), then checks the level pictures, the hug
# screen and the saved scores. Add "-- 2" to play only level 2.
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_levels.gd

var failed := 0


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	Levels.save_path = "user://test_progress_%s.cfg" % ("all" if only.is_empty() else only[0]) # never the real scores
	DirAccess.remove_absolute(Levels.save_path)
	if only.is_empty() or int(only[0]) == 5:
		await climb()
	for i in Levels.LIST.size():
		if only.is_empty() or int(only[0]) == i + 1:
			await play_level(i)
			await halfway(i)
	if only.is_empty() or int(only[0]) == 1:
		await screens()
	DirAccess.remove_absolute(Levels.save_path)
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func play_level(index: int) -> void:
	var title: String = Levels.LIST[index].name
	await open(Levels.LIST[index].scene)
	var hit := false
	for i in 60 * 15:
		await physics_frame
		hit = hit or current_scene.get_node("Player").safe > 0.0
	check(not hit, "%s: no enemy reaches a player waiting at the start" % title)
	for bear in 3:
		await open(Levels.LIST[index].scene)
		var level := current_scene
		var floating := 0
		for enemy: Node2D in level.get_node("Enemies").get_children():
			var ground: Ground = level.get_node("Ground")
			if enemy is Bird:
				continue
			var cell := ground.local_to_map(ground.to_local(enemy.global_position + Vector2(0, 20)))
			floating += int(ground.get_cell_source_id(cell) == -1)
		check(floating == 0, "%s: every enemy but the birds stands on the ground" % title)
		for enemy in level.get_node("Enemies").get_children():
			enemy.free()
		var player: Player = level.get_node("Player")
		player._use_character(bear)
		var time := await run(player, level.get_node("Ground"), true)
		if not player.done: # overshot a landing at full speed; a careful player slows down
			release()
			await ticks(120)
			time = await run(player, level.get_node("Ground"), false)
		release()
		check(player.done, "%s: %s reaches the flag (%.0f s, tile %.0f)" % [title, ["Bubu", "Dudu", "Both together"][bear], time, player.position.x / 96.0])
		await finished()
		check(level.has_node("Finish"), "%s: the hug appears" % title)
		check(Levels.best(index) >= level.get_node("Hud").coins, "%s: the coins are saved" % title)


# Until the ending is over, or something is wrong with it.
func finished() -> void:
	for i in 700:
		if current_scene.has_node("Finish"):
			break
		await ticks(1)
	await ticks(100) # its buttons come last


# The flag halfway: a fall brings the player back to it, unhurt by enemies, and the rest can be finished from there.
func halfway(index: int) -> void:
	var title: String = Levels.LIST[index].name
	await open(Levels.LIST[index].scene)
	var player: Player = current_scene.get_node("Player")
	var flag: Node2D = current_scene.get_node("Checkpoint")
	var start := player.spawn
	player.respawn()
	check(player.position == start, "%s: a fall before the checkpoint goes back to the start" % title)
	player.position = flag.position - Vector2(0, 200)
	await ticks(60)
	check(flag.get_node("Flag").modulate == Color.WHITE, "%s: the checkpoint lights up" % title)
	current_scene.get_node("Hud").add_coin()
	player.position.y = 16 * 96.0
	await ticks(3)
	check(player.position.distance_to(flag.position) < 5.0 and player.hurt > 0.0, "%s: a fall after it goes back to the checkpoint" % title)
	check(current_scene.get_node("Hud").coins > 0, "%s: and keeps the coins" % title)
	var hit := false
	for i in 60 * 10:
		await physics_frame
		hit = hit or (player.hurt > 0.0 and i > 80)
	check(player.is_on_floor() and not hit, "%s: standing there is safe" % title)
	current_scene.get_node("Enemies").free()
	await run(player, current_scene.get_node("Ground"), false)
	release()
	check(player.done, "%s: the flag can be reached from the checkpoint" % title)


# Everyone can jump from the ground onto the first blocks of Maple Woods, which are as high as blocks get.
func climb() -> void:
	for bear in 3:
		await open(Levels.LIST[4].scene)
		var player: Player = current_scene.get_node("Player")
		player._use_character(bear)
		player.position = Vector2(4.3, 12) * 96.0
		await ticks(10)
		Input.action_press("jump")
		await ticks(12)
		Input.action_press("move_right")
		await ticks(25)
		release()
		await ticks(40)
		check(player.is_on_floor() and absf(player.position.y - 8 * 96.0) < 3.0, "%s can jump onto the blocks (feet at row %.2f)" % [["Bubu", "Dudu", "Both together"][bear], player.position.y / 96.0])


# Runs right, jumping at gaps and walls, until the flag, a fall or 40 seconds. Returns the seconds it took.
func run(player: Player, ground: Ground, fast: bool) -> float:
	var start := Engine.get_physics_frames()
	var hopping := false
	Input.action_press("move_right")
	if fast:
		Input.action_press("run")
	while not player.done and Engine.get_physics_frames() - start < 60 * 40:
		var cell := Vector2i(int(player.position.x / 96.0), int((player.position.y - 5) / 96.0))
		var wall := solid(ground, cell + Vector2i(1, 0)) or solid(ground, cell + Vector2i(2, 0))
		var gap := true # a pit or a high ledge; small steps down are fine
		for y in range(cell.y, mini(cell.y + 4, 14)):
			gap = gap and not solid(ground, Vector2i(cell.x + 1, y))
		if player.is_on_floor() and (wall or gap):
			Input.action_release("jump")
			await ticks(1)
			Input.action_press("jump")
			hopping = wall and not gap
			await ticks(2) # simulated input lands a frame late; wait until airborne
		elif hopping and not wall: # cleared the step: let go for a short hop
			Input.action_release("jump")
			hopping = false
		await ticks(1)
		if player.position.y > 14.2 * 96.0:
			print("      fell at tile %.1f, %s" % [player.position.x / 96.0, "running" if fast else "walking"])
			break
	return (Engine.get_physics_frames() - start) / 60.0


func solid(ground: Ground, cell: Vector2i) -> bool:
	return ground.get_cell_source_id(cell) != -1


func screens() -> void:
	DirAccess.remove_absolute(Levels.save_path)
	Levels.save_score(1, 12)
	Levels.save_score(1, 5)
	check(Levels.best(1) == 12, "a worse run keeps the best score")
	await open(Levels.SELECT)
	var cards := current_scene.get_node("Ui/Cards")
	check(cards.get_child_count() == Levels.LIST.size(), "one picture for every level")
	check(cards.get_child(1).has_node("Finished") and not cards.get_child(0).has_node("Finished"), "only finished levels have a heart")
	cards.get_child(2).pressed.emit()
	await ticks(60)
	check(current_scene.scene_file_path == Levels.LIST[2].scene, "a picture opens its level")
	for i in [2, Levels.LIST.size() - 1]:
		await open(Levels.LIST[i].scene)
		var player: Player = current_scene.get_node("Player")
		player.position = current_scene.get_node("Goal").position - Vector2(0, 10)
		await finished()
		var panel := current_scene.get_node("Finish/Panel")
		var last: bool = i == Levels.LIST.size() - 1
		check(panel.get_node("Next").visible != last, "Next level shows only when there is one")
		check(panel.get_node("All" if last else "Next").has_focus(), "a button is selected for keyboard and gamepad")
		panel.get_node("All" if last else "Next").pressed.emit()
		await ticks(60)
		check(current_scene.scene_file_path == (Levels.SELECT if last else Levels.LIST[i + 1].scene), "the button goes to the right place")
	await open(Levels.LIST[0].scene)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await ticks(60)
	check(current_scene.name == "LevelSelect", "Esc goes back to the pictures")


func open(scene: String) -> void:
	change_scene_to_file(scene)
	await ticks(20)


func release() -> void:
	for a in ["move_right", "run", "jump"]:
		Input.action_release(a)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
