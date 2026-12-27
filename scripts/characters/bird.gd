class_name Bird
extends Enemy
# Flies back and forth around the place you put it, dipping low enough to hit a bear on the ground.
# Put its origin about 1.4 tiles above the ground. Like the others, it can be jumped on or punched.
# With some luck it leaves a diamond.

const REACH := 2.5 * TILE # to each side
const DIP := 55.0

var time := 0.0

@onready var home := position


func _physics_process(delta: float) -> void:
	time += delta
	position.y = home.y + DIP * sin(time * 2.2)
	super(delta)


func _blocked() -> bool:
	return (position.x - home.x) * dir > REACH


# Beaten, by a jump or a punch.
func _stop() -> void:
	super()
	if not Ground.lucky():
		return
	var diamond: Coin = Ground.COIN.instantiate()
	diamond.diamond = true
	diamond.position = ground.to_local(global_position)
	ground.add_child(diamond)
	diamond.pop_out()
