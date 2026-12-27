extends SceneTree
# Checks the choice of games, the unlocking, and the races against the computer and for two:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . --script res://tests/test_race.gd
# Add "-- 0", "-- 1" or "-- 2" for only the races in easy, hard or insane, or "-- rules" for only the rest.

var failed := 0
var race: Race


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var only := "" if args.is_empty() else args[0]
	Levels.save_path = "user://test_race_%s.cfg" % only # never the real progress
	DirAccess.remove_absolute(Levels.save_path)
	seed(4) # the computer's luck
	await ticks(2)
	root.get_node("Touch").pause_when_away = false
	if only in ["", "rules"]:
		await menus()
		track()
		await rules()
	var titles := ["easy", "hard", "insane"]
	for mode in 3:
		if only not in ["", str(mode)]:
			continue
		Track.level = mode
		await clean(titles[mode])
		await start(0, false)
		await drive([true, false])
		check(race.winner() == race.racers[0], "%s: a careful player wins (%.1f s, the computer %.0f px behind)" % [titles[mode], race.racers[0].time, race.racers[0].position.x - race.racers[1].position.x])
		check(race.racers[0].time > 30.0 and race.racers[0].time < 65.0, "%s: it takes between half a minute and a minute" % titles[mode])
		await start(1, false)
		await drive([false, false])
		check(race.winner() == race.racers[1], "%s: the computer beats someone who presses nothing (%.1f s)" % [titles[mode], race.racers[1].time])
	if only in ["", "rules"]:
		await result()
		await two()
		await falls()
	DirAccess.remove_absolute(Levels.save_path)
	print("FAILED: %d" % failed if failed else "ALL PASSED")
	quit(1 if failed else 0)


func menus() -> void:
	Levels.save_score(0, 100)
	Levels.save_score(1, 49)
	check(Levels.coins() == 149 and not Levels.buy("Racing", Race.PRICE) and not Levels.owns("Racing"), "149 coins are not enough, on this computer too")
	await open(Levels.GAMES)
	var racing: Button = current_scene.cards.get_child(1)
	check(racing.has_node("Locked") and not current_scene.cards.get_child(0).has_node("Locked"), "Racing is locked, Adventure is not")
	racing.pressed.emit()
	await ticks(60)
	check(current_scene.name == "Games" and Levels.coins() == 149, "a locked game doesn't open")
	Levels.save_score(2, 1)
	await open(Levels.GAMES)
	var ui := current_scene.get_node("Ui")
	check(ui.get_node("Coins/Row/Count").text == "x 150" and current_scene.cards.get_child(1).has_node("Locked"), "with 150 coins it is still locked")
	var middles: Array = ["Back", "Coins", "Title", "Diamonds", "Skins"].map(func(what: String) -> float: return ui.get_node(what).get_global_rect().get_center().y)
	check(middles.max() - middles.min() < 1.0, "everything at the top is on one line")
	current_scene.cards.get_child(1).pressed.emit()
	await ticks(60)
	check(current_scene.name == "Games" and not current_scene.cards.get_child(1).has_node("Locked") and Levels.owns("Racing"), "one press buys it")
	check(Levels.coins() == 0 and ui.get_node("Coins/Row/Count").text == "x 0" and Levels.best(0) == 100, "that takes 150 coins, and the best scores stay")
	check(not Levels.buy("Racing", 0) and Levels.coins() == 0, "it is only paid for once")
	current_scene.cards.get_child(0).pressed.emit()
	await ticks(60)
	check(current_scene.name == "LevelSelect", "Adventure goes to the levels")
	current_scene.get_node("Ui/Back").pressed.emit()
	await ticks(60)
	check(current_scene.name == "Games", "and Back goes to the games")
	current_scene.cards.get_child(1).pressed.emit()
	await ticks(60)
	check(current_scene.name == "RaceMenu" and current_scene.cards.get_child_count() == 3 and not current_scene.get_node("Ui/Mode").visible, "Racing asks who drives")
	current_scene.cards.get_child(1).pressed.emit()
	await ticks(60)
	check(current_scene.name == "RaceLevels" and current_scene.cards.get_child_count() == 3, "then which road")
	current_scene.cards.get_child(0).pressed.emit()
	await ticks(60)
	race = current_scene as Race
	check(race != null and race.racers[0].bear == 1 and race.racers[1].bear == 0 and not Race.two_players, "playing as Dudu starts a race against Bubu")


func track() -> void:
	var items: Array = race.track.items
	var counts := {}
	for item: Dictionary in items:
		counts[item.kind] = counts.get(item.kind, 0) + 1
	check(counts.rock > 15 and not counts.has("heart") and counts.boost > 4, "the road has rocks and boosts, and no hearts: %s" % counts)
	var steepest := 0.0
	for x in range(0, int(Track.LENGTH), 40):
		steepest = maxf(steepest, absf(Track.slope(x)))
	check(steepest < 0.8, "no hill is too steep (%.2f)" % steepest)


func rules() -> void:
	await start(0, false)
	var me := race.racers[0]
	press("jump")
	await ticks(60)
	check(me.position.x < 2.0 * Track.TILE and me.on_road, "nobody drives before the start")
	while race.clock < 0.0:
		await ticks(1)
	await ticks(90)
	check(me.speed > Racer.SPEED * 0.8, "then they drive by themselves")
	press("jump")
	await ticks(8)
	check(me.air() > 60.0, "Space jumps")
	press("run")
	await ticks(2)
	check(me.boost == 0.0 and me.charge > 0.1 and me.charge < 1.0, "no boost before the bar is full")
	await ticks(int(Racer.CHARGE * 60))
	check(me.charge == 1.0, "it fills by itself")
	me.carry = 0.0
	me.stun = 0.0
	press("run")
	await ticks(2)
	check(me.boost > 1.0 and me.charge < 0.1, "a full bar gives a boost")
	race.get_node("Hud").pause()
	var at := me.position.x
	await ticks(20)
	check(paused and me.position.x == at, "the race can be paused")
	race.get_node("Settings/Panel/Exit").pressed.emit()
	await ticks(60)
	check(not paused and current_scene.name == "RaceLevels", "and left, to choose again")


# Every hurdle of a road can be jumped, by someone who jumps a little earlier or later where that is needed.
func clean(title: String) -> void:
	await start(0, false)
	var me := race.racers[0]
	race.clock = 0.0
	var tries := [0.0, 0.05, -0.05, 0.1, -0.09]
	var last := {} # the last quiet moment, to try again from
	var attempt := 0
	var stuck := false
	while me.time < 0.0 and not stuck:
		var next := race.track.next_hurdle(me.position.x, me.up())
		if me.on_road and (next.is_empty() or next.x - me.position.x > 420.0) and me.speed > 800.0 and me.position.x > last.get("x", 0.0) + 900.0:
			last = {x = me.position.x, y = me.y, speed = me.speed, fall = me.fall}
			attempt = 0
		me.charge = 0.0 # without boosts
		play(0, tries[attempt])
		await ticks(1)
		if me.carry > 0.0 or me.stun > 0.0:
			attempt += 1
			stuck = attempt == tries.size() or last.is_empty()
			if stuck:
				print("      stuck at tile %.1f" % (me.position.x / Track.TILE))
				break
			me.position.x = last.x
			for part: String in ["y", "speed", "fall"]:
				me.set(part, last[part])
			for part: String in ["carry", "stun", "safe", "boost", "buffer"]:
				me.set(part, 0.0)
			me.on_road = true
	check(not stuck, "%s: every one of the %d rocks, holes and ledges can be jumped" % [title, race.track.hurdles.size()])
	check((title == "easy") == (Track.pieces.size() == 1), "%s: %d pieces of road" % [title, Track.pieces.size()])


# Off the road and back, and up to a high road.
func falls() -> void:
	Track.level = 1
	await start(0, false)
	var me := race.racers[0]
	race.clock = 0.0
	for what: String in ["o", "u"]:
		var x: float = race.track.marks[what]
		me.position.x = x - 200.0
		me.y = Track.height(me.position.x)
		me.on_road = true
		me.speed = Racer.SPEED
		await ticks(40)
		check(me.carry > 0.0 and me.sprite.animation == "hurt", "%s hurts" % {"o": "falling into a hole", "u": "driving into a ledge"}[what])
		while me.carry > 0.0:
			await ticks(1)
		check(me.on_road and me.position.x > x and Track.road(me.position.x, me.up()) == me.up(), "and it goes on behind it")
	var x: float = race.track.marks.p
	me.position.x = x - 250.0
	me.y = Track.height(me.position.x)
	me.on_road = true
	me.speed = Racer.SPEED
	press("jump")
	while me.position.x < x + 3.0 * Track.TILE:
		await ticks(1)
	check(me.on_road and absf(me.up() - Track.STAIR * Track.TILE) < 1.0, "a jump goes up to the first shelf")
	press("jump")
	await ticks(50)
	check(me.on_road and absf(me.up() - 2.0 * Track.STAIR * Track.TILE) < 1.0, "a second one to the high road")
	Track.level = 0


func result() -> void:
	await start(1, false)
	race.clock = 40.0
	race.racers[1].position.x = Track.FINISH + 2.0 * Race.AHEAD
	await ticks(130)
	var panel := race.get_node("Finish/Panel")
	check(panel.get_node("Title").text == "Bubu wins!" and panel.get_node("Next").text == "Again", "the winner is shown") # the player was Dudu
	check(Levels.best(0) == 100 and Levels.coins() == 0, "a race changes no coins")
	panel.get_node("Next").pressed.emit()
	await ticks(60)
	check(current_scene is Race and current_scene != race, "Again starts a new race")


func two() -> void:
	await start(0, true)
	var apart := 0.0
	var ahead := race.racers[1]
	while race.clock < 0.0:
		await ticks(1)
	await ticks(60)
	press("p1_jump")
	await ticks(6)
	check(race.racers[0].air() > 40.0 and race.racers[1].air() < 40.0, "each player has their own jump")
	while not race.over:
		play(1)
		await ticks(1)
		apart = maxf(apart, absf(race.racers[0].position.x - ahead.position.x))
		var view := root.get_visible_rect().size.x
		for racer in race.racers:
			var on_screen := racer.position.x - race.camera.position.x + view / 2.0
			if on_screen < 60.0 or on_screen > view * 0.75:
				check(false, "both stay on the screen (%.0f of %.0f)" % [on_screen, view])
				return
	check(apart > 200.0 and apart <= Race.LEASH + 30.0, "both stay on the screen, at most %.0f px apart" % apart)
	check(race.winner() == ahead, "the better player wins")
	Race.two_players = false


# Races until someone is over the line. careful: who avoids the rocks and boosts.
func drive(careful: Array) -> void:
	while not race.over:
		if careful[0]:
			play(0)
		await ticks(1)


func play(side: int, earlier := 0.0) -> void:
	var racer := race.racers[side]
	var next := race.track.next_hurdle(racer.position.x, racer.up())
	if not next.is_empty() and racer.on_road and next.x - racer.position.x < racer.speed * (next.lead + earlier) + 10.0:
		press("p%d_jump" % (side + 1))
	if racer.charge == 1.0 and racer.on_road and (next.is_empty() or next.x - racer.position.x > 500.0):
		press("p%d_boost" % (side + 1))


func start(first: int, both: bool) -> void:
	Race.first = first
	Race.two_players = both
	await open(Race.SCENE)
	race = current_scene


func press(action: String) -> void:
	if Input.is_action_pressed(action):
		return
	Input.action_press(action)
	create_timer(0.03).timeout.connect(Input.action_release.bind(action))


func open(scene: String) -> void:
	change_scene_to_file(scene)
	await ticks(20)


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func check(ok: bool, what: String) -> void:
	print("ok    " if ok else "FAIL  ", what)
	failed += int(not ok)
