extends Node
# Thins out the snow, leaves and petals for the rest of the visit if the device can't keep up (this is the "LightMode" autoload).

const SMOOTH := 40 # pictures per second
const PATIENCE := 4.0 # seconds in a row below that, so a short hiccup doesn't count
const SHARE := 3 # keep one in three

var on := false
var slow := 0.0


func _process(delta: float) -> void:
	if not on:
		slow = slow + minf(delta, 0.1) if Engine.get_frames_per_second() < SMOOTH else 0.0
		on = slow > PATIENCE
	var scene := get_tree().current_scene
	if not on or scene == null:
		return
	for path in ["Christmas/Snow", "Falling/Bits"]:
		var bits := scene.get_node_or_null(path) as CPUParticles2D
		if bits and not bits.has_meta("thin"):
			bits.set_meta("thin", true)
			bits.amount = ceili(bits.amount / float(SHARE))
