class_name CharacterStats
extends Resource
# One of these per character: open characters/bubu.tres, dudu.tres or duo.tres (both together) in the Inspector to tune.
# Distances are in tiles (96 px).

@export var frames: SpriteFrames
@export var can_punch := true
@export var walk_speed := 6.0
@export var run_speed := 9.5
@export var accel := 22.0
@export var friction := 28.0
@export var jump_height := 4.25
@export var time_to_apex := 0.42 ## Lower = snappier jump
@export var fall_multiplier := 1.5 ## Higher = faster fall
