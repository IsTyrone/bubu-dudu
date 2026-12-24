class_name FairyLights
extends Node2D
# A string of blinking lights along the top of the screen.

const COLORS: Array[Color] = [Color("ff5c66"), Color("ffd35c"), Color("6fd66a"), Color("6cc4ff"), Color("ff9cc8")]
const LINE := Color("4a201c")
const SWAG := 320.0 # px between two hooks
const SAG := 46.0
const BULBS := 5 # on each swag
const BLINK := 0.6 # seconds

var step := 0


func _ready() -> void:
	create_tween().set_loops().tween_callback(_blink).set_delay(BLINK)


func _blink() -> void:
	step += 1
	queue_redraw()


func _draw() -> void:
	var swags := ceili(get_viewport_rect().size.x / SWAG) + 1
	var wire := PackedVector2Array()
	for i in swags * 20 + 1:
		wire.append(_at(i / 20.0))
	draw_polyline(wire, LINE, 5.0, true)
	for i in swags * BULBS:
		var at := _at((i + 0.5) / BULBS) + Vector2(0, 16)
		var color := COLORS[i % COLORS.size()]
		var lit := (i + step) % 2 == 0
		if lit:
			draw_circle(at, 30.0, Color(color, 0.18), true, -1.0, true)
			draw_circle(at, 21.0, Color(color, 0.3), true, -1.0, true)
		draw_rect(Rect2(at - Vector2(5, 18), Vector2(10, 9)), LINE)
		draw_circle(at, 13.0, LINE, true, -1.0, true)
		draw_circle(at, 9.5, color if lit else color.darkened(0.35), true, -1.0, true)
		draw_circle(at - Vector2(3, 3), 2.5, Color(1, 1, 1, 0.9 if lit else 0.4), true, -1.0, true)


func _at(swag: float) -> Vector2:
	var t := fposmod(swag, 1.0)
	return Vector2(swag * SWAG, SAG * 4.0 * t * (1.0 - t))
