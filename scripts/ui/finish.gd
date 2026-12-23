extends CanvasLayer
# Shown after a level: the hug, the coins, and where to go next.

var level := 0
var coins := 0
var time := 0.0


func _ready() -> void:
	var is_last := level == Levels.LIST.size() - 1
	if level >= 0:
		Levels.save_score(level, coins)
	$Panel/Coins.text = "x %d" % coins
	$Panel/Next.visible = level >= 0 and not is_last
	$Panel/Next.pressed.connect(func() -> void: Levels.fade_to(self, Levels.LIST[level + 1].scene))
	$Panel/All.pressed.connect(Levels.fade_to.bind(self, Levels.SELECT))
	if is_last:
		$Panel/Title.text = "You did it!"

	var tween := create_tween()
	$Shade.modulate.a = 0.0
	$Panel.scale = Vector2(0.6, 0.6)
	$Panel.modulate.a = 0.0
	tween.set_parallel()
	tween.tween_property($Shade, "modulate:a", 1.0, 0.3)
	tween.tween_property($Panel, "modulate:a", 1.0, 0.2)
	var full := Vector2.ONE * minf(get_viewport().get_visible_rect().size.y / 1000.0, 1.0) # phones see less
	tween.tween_property($Panel, "scale", full, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Wait a moment, so a jump pressed at the flag doesn't press a button.
	tween.chain().tween_interval(0.4)
	tween.chain().tween_callback(($Panel/Next if $Panel/Next.visible else $Panel/All).grab_focus)


func _process(delta: float) -> void:
	time += delta
	$Panel/Hug.frame = int(time * 20.0) % 7 # the speed of the GIF
