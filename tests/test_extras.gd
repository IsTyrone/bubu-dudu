extends SceneTree
# Checks diamonds, skins, birds, dragons, hard and insane mode, the kiss at the flag and the toilet level:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_extras.gd

const TILE := 96.0
var p: Player
var failed := 0


func _initialize() -> void:
	Levels.save_path = "user://test_extras.cfg" # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	check(Skins.diamonds() == 999 and Skins.unlimited, "unlimited diamonds while debugging")
	Skins.unlimited = false
	Promo.server = "http://127.0.0.1:1" # nobody answers there
	await ticks(2)
	root.get_node("Christmas").on = false
	root.get_node("Touch").pause_when_away = false
	await diamonds()
	await shop()
	await promo()
	await bird()
	await dragon()
	await modes()
	await kiss()
	await toilet()
	DirAccess.remove_absolute(Levels.save_path)
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func diamonds() -> void:
	Ground.diamond_chance = 1.0
	await open(0)
	var hud := current_scene.get_node("Hud")
	current_scene.get_node("Ground").bump(Vector2i(15, 8))
	await ticks(60)
	check(Skins.diamonds() == 1 and hud.coins == 0, "a lucky question block gives a diamond instead of a coin")
	check(hud.diamonds.get_node("Count").text == "x 1", "the counter shows it")
	Ground.diamond_chance = 0.0
	await open(0)
	check(current_scene.get_node("Hud").diamonds.get_node("Count").text == "x 1", "diamonds are kept, even though the level wasn't finished")
	current_scene.get_node("Ground").bump(Vector2i(15, 8))
	await ticks(60)
	check(Skins.diamonds() == 1 and current_scene.get_node("Hud").coins == 1, "without luck it is a coin")


func shop() -> void:
	Levels.save_score(0, 7)
	change_scene_to_file(Levels.SELECT)
	await ticks(20)
	var counter: Control = current_scene.get_node("Ui/Diamonds")
	check(not counter.get_global_rect().intersects(current_scene.get_node("Ui/Skins").get_global_rect()), "the diamonds are beside the Skins button, not on it")
	current_scene.get_node("Ui/Skins").pressed.emit()
	await ticks(3)
	var window := current_scene.get_node("Skins")
	var cards := window.get_node("Panel/Cards")
	check(not current_scene.get_node("Ui").visible and cards.get_child_count() == 7, "the shop opens with six outfits for Bubu")
	cards.get_node("bow").pressed.emit()
	check(Skins.diamonds() == 1 and not Skins.owns("bow"), "a skin that costs too much can't be bought")
	Skins.earn(5)
	cards.get_node("bow").pressed.emit()
	check(Skins.diamonds() == 3 and Skins.wearing("bubu") == "bow", "buying takes the diamonds and puts it on")
	cards.get_node("none").pressed.emit()
	cards.get_node("bow").pressed.emit()
	check(Skins.diamonds() == 3 and Skins.wearing("bubu") == "bow", "a skin is only paid for once")
	Skins.earn(15)
	window.get_node("Panel/Dudu").pressed.emit()
	check(cards.get_child_count() == 7 and not cards.has_node("bow") and cards.has_node("piggy"), "Dudu has six of his own")
	cards.get_node("piggy").pressed.emit()
	check(Skins.wearing("dudu") == "piggy" and Skins.wearing("bubu") == "bow" and Skins.diamonds() == 3, "and wears it")
	check(Levels.best(0) == 7, "the scores are still there")
	window.get_node("Panel/Close").pressed.emit()
	await ticks(3)
	check(current_scene.get_node("Ui").visible and current_scene.get_node("Ui/Skins").has_focus(), "closing goes back to the levels")

	await open(0)
	root.get_node("Christmas").on = true
	await ticks(2)
	check(p.sprite.sprite_frames == Skins.outfit("bow"), "Bubu wears it in a level")
	check(current_scene.get_node("Goal/Partner").sprite_frames == Skins.outfit("piggy"), "so does Dudu, waiting at the flag")
	check(not hat_of(p.sprite).visible, "without a Santa hat on top")
	for skin: String in Skins.LIST:
		var plain: SpriteFrames = load("res://characters/%s_frames.tres" % Skins.LIST[skin].who)
		var frames := Skins.outfit(skin)
		var fits := true
		var seen := {}
		for anim in Skins.ANIMS:
			fits = fits and frames.get_frame_count(anim) == plain.get_frame_count(anim) and frames.get_animation_speed(anim) == plain.get_animation_speed(anim)
			for i in frames.get_frame_count(anim):
				var part: AtlasTexture = frames.get_frame_texture(anim, i)
				var old: AtlasTexture = plain.get_frame_texture(anim, i)
				fits = fits and Rect2(Vector2.ZERO, part.atlas.get_size()).encloses(part.region)
				fits = fits and part.get_width() == 320 and part.margin.size.y == Skins.ROOM
				# the same picture of the bear always gives the same dressed picture, and no two share one
				var key := [anim, old.region.position.x]
				fits = fits and (seen[key] == part.region if seen.has(key) else not part.region in seen.values())
				seen[key] = part.region
		check(fits, "%s is worn on every normal move" % skin)
	Input.action_press("move_right")
	var steps := {}
	for i in 60:
		await ticks(1)
		if p.sprite.animation == "walk":
			steps[p.sprite.frame] = true
	Input.action_release("move_right")
	check(steps.size() >= 4, "the bear really walks in it")
	p.knock_back(1.0)
	await ticks(3)
	check(p.sprite.animation == "hurt", "and cries when hurt")
	await ticks(150)
	p._use_character(1)
	check(p.sprite.sprite_frames == Skins.outfit("piggy"), "swapping changes the outfit")
	p._use_character(2)
	check(p.sprite.sprite_frames == p.characters[2].frames, "together they have none")
	root.get_node("Christmas").on = false
	Skins.choose("bubu", Skins.NONE)
	Skins.choose("dudu", Skins.NONE)


func promo() -> void:
	change_scene_to_file(Levels.SELECT)
	await ticks(20)
	current_scene.get_node("Ui/Skins").pressed.emit()
	await ticks(3)
	var shop := current_scene.get_node("Skins")
	shop.get_node("Panel/Promo").pressed.emit()
	await ticks(3)
	var window: Promo = shop.get_node("Promo")
	var message: Label = window.get_node("Panel/Message")
	for key in "LOVEX":
		window.find_child(key, true, false).pressed.emit()
	window.find_child("Erase", true, false).pressed.emit()
	check(window.code.text == "LOVE", "a promo code can be typed with the buttons")
	var before := Skins.diamonds()
	window._redeem()
	check(window.asked == "LOVE", "it asks online")
	window.get_node("Request").cancel_request()
	for answer: Array in [[0, "", "No connection. Try again later"], [404, "{}", "This code doesn't exist"], [410, "{}", "This code is all used up"], [200, "<html>", "No connection. Try again later"]]:
		window.asked = "LOVE"
		window._on_answer(0, answer[0], [], answer[1].to_utf8_buffer())
		check(message.text == answer[2] and Skins.diamonds() == before, "answer %d gives no diamonds: %s" % [answer[0], answer[2]])
	window.asked = "LOVE"
	window._on_answer(0, 200, [], '{"diamonds":10}'.to_utf8_buffer())
	check(Skins.diamonds() == before + 10, "a good code gives its diamonds")
	window.code.text = "love"
	window._redeem()
	check(message.text == "You already used this code" and not window.asked, "only once on this device")
	window.code.text = "A&B"
	window._redeem()
	check(message.text == "This code doesn't exist" and not window.asked, "odd signs are never sent")
	window.get_node("Panel/Close").pressed.emit()
	await ticks(3)
	check(shop.get_node("Panel").visible and shop.get_node("Panel/Diamonds").text == "x %d" % (before + 10), "back in the shop, the new diamonds are there")
	Skins.earn(-10)


func bird() -> void:
	await open(0)
	var it: Bird = current_scene.get_node("Enemies/Bird1")
	var xs := []
	var ys := []
	for i in 60 * 12:
		await ticks(1)
		xs.append(it.position.x)
		ys.append(it.position.y)
	check(xs.max() - xs.min() > 4 * TILE and xs.max() - xs.min() < 6 * TILE and ys.max() - ys.min() > 90.0, "a bird flies back and forth, up and down")
	# A jumping bear clears it at its lowest, and can also land on it
	check(12 * TILE - ys.max() < 100.0 and 12 * TILE - ys.min() > 170.0, "it reaches a bear on the ground, but not all the time")
	p.position = it.position + Vector2(10, 0)
	p.velocity = Vector2.ZERO
	await ticks(4)
	check(p.hurt > 0.0, "touching it hurts")
	it = current_scene.get_node("Enemies/Bird2")
	for enemy in current_scene.get_node("Enemies").get_children():
		if enemy != it:
			enemy.free()
	it.home.x = 127 * TILE # clear of the blocks
	it.position.x = it.home.x
	p.safe = 0.0
	p.hurt = 0.0
	p.position = it.position - Vector2(0, 200)
	p.velocity = Vector2.ZERO
	while p.velocity.y >= 0.0 and not p.is_on_floor():
		p.position.x = it.position.x
		await ticks(1)
	check(p.velocity.y < 0.0 and p.hurt == 0.0, "it can be jumped on")
	await ticks(50)
	check(not is_instance_valid(it), "and is gone")
	var before := Skins.diamonds()
	for luck: float in [0.0, 1.0]:
		Ground.diamond_chance = luck
		await open(0)
		current_scene.get_node("Enemies/Bird1").knock_out(1.0)
		current_scene.get_node("Enemies/Kuku7").knock_out(1.0)
		await ticks(60)
		check(Skins.diamonds() == before + int(luck), "a beaten bird gives a diamond, other enemies don't" if luck else "without luck a bird gives nothing")
	Ground.diamond_chance = 0.0


func dragon() -> void:
	await open(1)
	var it: Dragon = current_scene.get_node("Enemies/Dragon1")
	for enemy in current_scene.get_node("Enemies").get_children():
		if enemy != it:
			enemy.free()
	await ticks(200)
	check(balls().is_empty(), "a dragon doesn't breathe fire while nobody is near")
	it.position.x = 80 * TILE
	p.position = Vector2(74, 12) * TILE
	var hit := false
	for i in 60 * 5:
		await ticks(1)
		hit = hit or p.hurt > 0.0
	check(hit and p.position.x < 74 * TILE, "its fireball hits a bear who stands still and pushes it away")
	# Jumping over the next ones
	check(not await dodge(it), "the fireballs can be jumped over")
	it.knock_out(1.0)
	await ticks(200)
	check(not is_instance_valid(it) and balls().is_empty(), "a beaten dragon stops, and the fire goes out")
	Levels.store("mode", "hard", 2)
	for bear in 3:
		await open(1)
		p._use_character(bear)
		it = current_scene.get_node("Enemies/Dragon1")
		for enemy in current_scene.get_node("Enemies").get_children():
			if enemy != it:
				enemy.free()
		check(not await dodge(it), "%s can jump over the faster fire of insane mode" % ["Bubu", "Dudu", "Both together"][bear])
	Levels.store("mode", "hard", 0)


# Jumps over every fireball for 8 seconds. True if one hit.
func dodge(it: Dragon) -> bool:
	p.hurt = 0.0
	p.safe = 0.0
	p.position = Vector2(74, 12) * TILE
	it.speed = 0.0
	it.position.x = 81 * TILE
	for ball in balls():
		ball.free()
	var hit := false
	var shots := {}
	for i in 60 * 8:
		for ball in balls():
			shots[ball.get_instance_id()] = true
		var near := balls().any(func(ball: Node2D) -> bool: return absf(ball.position.x - p.position.x) < 0.35 * ball.speed)
		if near and p.is_on_floor():
			Input.action_press("jump")
		elif not near:
			Input.action_release("jump")
		await ticks(1)
		hit = hit or p.hurt > 0.0
	Input.action_release("jump")
	print("      %d fireballs" % shots.size())
	return hit or shots.size() < 2


func modes() -> void:
	await open(0)
	var speed: float = current_scene.get_node("Enemies/Kuku7").speed
	check(current_scene.get_node("Checkpoint").visible, "easy mode has a checkpoint")
	change_scene_to_file(Levels.SELECT)
	await ticks(20)
	var button: Button = current_scene.get_node("Ui/Mode")
	check(button.text == "Easy", "the game starts in easy mode")
	button.pressed.emit()
	check(button.text == "Hard" and Levels.is_hard(), "the button changes it")
	await open(0)
	check(is_equal_approx(current_scene.get_node("Enemies/Kuku7").speed, speed * 1.5), "enemies are faster in hard mode")
	var flag: Node2D = current_scene.get_node("Checkpoint")
	var start := p.spawn
	p.position = flag.position - Vector2(0, 100)
	await ticks(20)
	check(p.spawn == start and not flag.visible and not current_scene.get_node("Hud/Progress/Halfway").visible, "and there is no checkpoint")
	p.knock_back(1.0)
	check(not current_scene.get_node("Hud/Lives").visible and current_scene.get_node("Hud").lives == 3, "lives don't count in hard mode")
	Levels.store("mode", "hard", true) # as older versions saved it
	check(Levels.mode() == 1, "hard mode from an older version is still hard")
	change_scene_to_file(Levels.SELECT)
	await ticks(20)
	button = current_scene.get_node("Ui/Mode")
	button.pressed.emit()
	check(button.text == "Insane" and Levels.is_hard(), "after hard comes insane, also without a checkpoint")
	await open(0)
	var level := current_scene
	check(is_equal_approx(level.get_node("Enemies/Kuku7").speed, speed * 2.0), "enemies are twice as fast as in easy mode")
	var hud := level.get_node("Hud")
	check(hud.get_node("Lives").visible and hud.lives == 3, "with three lives")
	hud.add_coin()
	p.position.y = p.camera.limit_bottom + 3.0 * TILE
	await ticks(5)
	check(hud.lives == 2, "a fall costs a life, once")
	p.knock_back(1.0)
	check(hud.lives == 1 and hud.get_node("Lives/Count").text == "x 1" and not level.has_node("Fade"), "and so does a hit")
	var music := root.get_node("Music")
	p.knock_back(1.0)
	p.knock_back(1.0)
	await ticks(60)
	check(hud.lives == 0 and level.find_children("GameOver*", "CanvasLayer", false, false).size() == 1, "the last one shows game over, once")
	var over := level.get_node("GameOver")
	check(over.get_node("Sound").playing == ResourceLoader.exists(over.SOUND) and music.stream_paused, "with its sound instead of the music")
	hud.pause()
	var at := p.position.x
	Input.action_press("move_right")
	await ticks(60)
	Input.action_release("move_right")
	check(not paused and absf(p.position.x - at) < 1.0, "and the bears can't go on")
	await ticks(120)
	check(not is_instance_valid(level) and current_scene.scene_file_path == Levels.SELECT and not music.stream_paused, "then the levels are back, and the music too")
	check(Levels.best(0) == 7, "and the coins don't count")
	button = current_scene.get_node("Ui/Mode")
	button.pressed.emit()
	check(button.text == "Easy" and not Levels.is_hard(), "and then easy again")


func kiss() -> void:
	for bear in 3:
		await open(0)
		p._use_character(bear)
		await ticks(2)
		var partner: AnimatedSprite2D = current_scene.get_node("Goal/Partner")
		if bear < 2:
			check(partner.visible and partner.sprite_frames == p.characters[1 - bear].frames, "%s waits at the flag for %s" % [["Dudu", "Bubu"][bear], ["Bubu", "Dudu"][bear]])
		else:
			check(not partner.visible, "nobody waits for the two together")
		p.position = Vector2(134, 12) * TILE
		Input.action_press("move_right")
		Input.action_press("run")
		while not p.done:
			await ticks(1)
		Input.action_release("move_right")
		Input.action_release("run")
		var kissed := false
		for i in 330:
			await ticks(1)
			if bear < 2 and current_scene.get_node("Goal/Kiss").emitting:
				kissed = kissed or (not partner.visible and p.sprite.sprite_frames.get_frame_count("idle") == 16 and p.position.x + 75 < p.camera.limit_right)
		check(kissed == (bear < 2), "they kiss" if bear < 2 else "so there is no kiss")
		check(current_scene.has_node("Finish"), "then the level is complete")


func toilet() -> void:
	Player.chosen = 0
	await open(8)
	check(p.current == 1, "the special level is for Dudu, whoever was chosen")
	Input.action_press("swap")
	await ticks(3)
	Input.action_release("swap")
	check(p.current == 1 and Player.chosen == 0, "without swapping, and the choice is kept for the other levels")
	check(p.has_node("Thought"), "he thinks of a toilet")
	await ticks(300)
	check(not p.has_node("Thought"), "for a moment")
	p.position = Vector2(130, 12) * TILE
	Input.action_press("move_right")
	while not p.done:
		await ticks(1)
	Input.action_release("move_right")
	await ticks(70)
	check(p.global_position.distance_to(current_scene.get_node("Goal/Seat").global_position) < 2.0, "he sits down on it")
	var bubu: Node2D = current_scene.get_node("Goal/Bubu")
	check(p.sprite.sprite_frames.get_frame_count("idle") == 1 and bubu.position.x > 300, "and waits, while Bubu is still far away")
	while not current_scene.get_node("Goal/Paper").visible:
		await ticks(1)
	check(bubu.position.x < 160, "she comes near and throws the paper")
	await ticks(60)
	check(p.sprite.sprite_frames.get_frame_count("idle") == 16 and not current_scene.get_node("Goal/Paper").visible, "he catches it, and poops")
	await ticks(240)
	check(current_scene.has_node("Finish"), "and the level is complete")


func open(index: int) -> void:
	change_scene_to_file(Levels.LIST[index].scene)
	await ticks(10)
	p = current_scene.get_node("Player")


func hat_of(bear: Node) -> Hat:
	return bear.find_children("*", "Hat", true, false)[0]


func balls() -> Array:
	return current_scene.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Fireball)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
