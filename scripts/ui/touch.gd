extends CanvasLayer
# Fits the game to the screen and, on tablets and phones, shows buttons (this is the "Touch" autoload).
# Safari never tells which iPad it is, and even calls itself a Mac, so this goes by the touch screen and its size.

const WIDTH := 1920.0
const SMALL_WIDTH := 1600.0 # in a level on a small screen, so the bears aren't tiny on an iPhone SE or a folded iPhone Duo
const SMALL := 760.0 # CSS pixels: narrower than this is a small screen
const SQUAREST := 1792.0 # the oldest and the biggest iPads are 4:3, and at the full height of a level this fills them
const WIDEST := 2900.0
const TALLEST := 1344.0 # the whole height of a level
const NORMAL := 1080.0
const PHONE := 864.0 # nine blocks: closer, so the bears aren't tiny on a phone
const BUTTON := 0.8 # inches: the arrows, about a thumb wide
const BIGGEST := 180.0 # game pixels, so they stay on the soil and don't cover the bears

var on := false # true when playing by touch
var playing := false # in a level or a race, not in a menu
var pause_when_away := true # off in tests, where the window often isn't in front
var page_hidden: JavaScriptObject # keeps the callback alive

@onready var hint: Label = $TurnHint


func _ready() -> void:
	on = OS.has_feature("web") and _ask("navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches")
	$Run.pressed.connect(func() -> void: _set_run(not Input.is_action_pressed("run")))
	get_window().size_changed.connect(fit)
	if OS.has_feature("web"):
		page_hidden = JavaScriptBridge.create_callback(_on_page_hidden)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", page_hidden)
	fit()


# Switching to another app or window pauses the level.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_when_away:
		_leave()


# A phone that shows another app or tab doesn't always tell the game, but it does hide the page. The music stops until it is back.
func _on_page_hidden(_event: Array) -> void:
	Music.stream_paused = JavaScriptBridge.eval("document.hidden")
	if Music.stream_paused:
		_leave()


func _leave() -> void:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene and scene.has_node("Hud"):
		scene.get_node("Hud").pause()


# A real key or a touch decides, so an iPad with a keyboard works both ways.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not on:
		on = true
		fit()
	elif event is InputEventKey and on:
		on = false
		_set_run(false)
		fit()


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player: Player = scene.get_node_or_null("Player") as Player
	if playing != scene.has_node("Hud") or not scene.has_meta("fitted"):
		playing = scene.has_node("Hud")
		scene.set_meta("fitted", true)
		fit()
	visible = on
	for button: Node in get_children():
		if button is TouchScreenButton:
			button.visible = player != null and not player.done and not get_tree().paused
	if player:
		$Swap.visible = $Swap.visible and player.only < 0
		$Punch.visible = $Punch.visible and player.characters[player.current].can_punch
		scene.get_node("Hud/Help").visible = not on
		scene.get_node("Hud/Pause").visible = not on


func fit() -> void:
	var window := get_window()
	var screen := Vector2(window.size)
	if screen.x < 1.0 or screen.y < 1.0:
		return
	var web := OS.has_feature("web")
	var points := float(_ask("innerWidth")) if web else INF # CSS pixels across
	var view := view_for(screen, PHONE, least_width(points)) if on and playing else view_for(screen, NORMAL)
	if window.content_scale_size != Vector2i(view):
		window.content_scale_size = Vector2i(view)
	hint.visible = screen.y > screen.x
	var size := 172.0 # an iPad 10
	var safe := Vector2.ZERO
	if web:
		var point := screen.x / points / minf(screen.x / view.x, screen.y / view.y) # one CSS pixel, in game pixels
		size = button_size(point, _ask("Math.min(screen.width, screen.height)"), _ask("Math.max(screen.width, screen.height)"))
		safe = Vector2(maxf(_edge("left"), _edge("right")), _edge("bottom")) * point
	_place(size, view, safe)


# How much of the game to show. Taller screens (iPads) see more sky and wider ones (phones) more to the sides,
# instead of black bars.
static func view_for(screen: Vector2, least: float, width := WIDTH) -> Vector2:
	var shape := screen.x / screen.y
	var height := clampf(roundf(width / shape), least, TALLEST)
	return Vector2(clampf(roundf(height * shape), minf(width, SQUAREST), WIDEST), height)


static func least_width(points: float) -> float:
	return SMALL_WIDTH if points < SMALL else WIDTH


# The arrows' size in game pixels, so they are as big in your hand on every model.
static func button_size(point: float, short_side: float, long_side: float) -> float:
	if short_side < 600.0: # phones: as big as the view allows
		return minf(BUTTON * 160.0 * point, 170.0)
	var per_inch := 132.0 # iPad 10 and every other iPad of 9.7" to 13"
	if short_side < 760.0: # iPad mini 8.3" and newer
		per_inch = 163.0
	elif long_side <= 1024.0: # iPad mini 7.9" and iPad 9.7" look the same from here: in between
		per_inch = 147.0
	return minf(BUTTON * per_inch * point, BIGGEST)


# safe: the strips at the sides and the bottom to keep clear of, for the camera cut-out and the iPhone's home bar.
func _place(size: float, view: Vector2, safe: Vector2) -> void:
	var gap := size * 0.16
	var bottom := view.y - maxf(gap, safe.y / 2.0) # beside the home bar, so they stay on the soil
	var left := maxf(gap * 1.5, safe.x)
	var right := view.x - left
	_put($Left, left, bottom, size)
	_put($Right, left + size + gap, bottom, size)
	_put($Run, left + size * 2.0 + gap * 2.5, bottom, size * 0.75)
	_put($Jump, right - size * 1.2, bottom, size * 1.2)
	_put($Punch, right - size * 2.2 - gap, bottom, size)
	_put($Swap, right - size * 2.95 - gap * 2.0, bottom, size * 0.75)
	var edge := view.x - maxf(40.0, safe.x) - size * 0.6
	_put($Pause, edge, 120.0 + size * 0.6, size * 0.6) # under the coins
	_put($Levels, edge - size * 0.6 - gap, 120.0 + size * 0.6, size * 0.6)

	var scene := get_tree().current_scene
	for corner: Array in [["Ui/Settings", -150.0, -36.0, -1.0], ["Ui/Back", 50.0, 260.0, 1.0], ["Ui/Mode", 290.0, 530.0, 1.0], ["Ui/Skins", -280.0, -50.0, -1.0], ["Ui/Diamonds", -310.0, -310.0, -1.0], ["Ui/Coins", 290.0, 290.0, 1.0], ["Hud/Diamonds", 110.0, 300.0, 1.0], ["Hud/Lives", 110.0, 300.0, 1.0], ["Hud/Coins", -230.0, -40.0, -1.0], ["Hud/Progress", 110.0, -380.0, 1.0]]:
		var control: Control = scene.get_node_or_null(corner[0]) if scene else null
		if control:
			control.offset_left = corner[1] + safe.x * corner[3]
			control.offset_right = corner[2] + safe.x * (-1.0 if control.name == "Progress" else corner[3])
	if scene is Race:
		scene.get_node("Hud").place_touch(size, view, safe)


func _put(button: TouchScreenButton, left: float, bottom: float, size: float) -> void:
	button.position = Vector2(left, bottom - size)
	button.scale = Vector2.ONE * size / button.texture_normal.get_width()


func _set_run(run: bool) -> void:
	if run:
		Input.action_press("run")
	else:
		Input.action_release("run")
	$Run.modulate = Color("ffe169") if run else Color.WHITE


# Android can fill the screen and turn itself sideways, but only right after a tap. iPhones allow neither.
func fill_screen() -> void:
	if on and OS.has_feature("web"):
		_ask("if (/Android/.test(navigator.userAgent) && document.documentElement.requestFullscreen) document.documentElement.requestFullscreen({navigationUI: 'hide'}).then(() => screen.orientation.lock('landscape')).catch(() => {}); 0")


func _edge(side: String) -> float:
	return _ask("(() => { const d = document.createElement('div'); d.style.cssText = 'position:fixed;visibility:hidden;padding-left:env(safe-area-inset-%s,0px)'; document.body.append(d); const w = parseFloat(getComputedStyle(d).paddingLeft) || 0; d.remove(); return w })()" % side)


func _ask(script: String) -> Variant:
	return JavaScriptBridge.eval(script, true)
