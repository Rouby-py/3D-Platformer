extends AnimatableBody3D

# Moves back and forth between its start position and start + move_offset.
# Top surface is 0.25 above the node's origin.

@export var move_offset := Vector3(0, 0, 8)
@export var travel_time := 3.0
@export var wait_time := 0.5

func _ready():
	var start := position
	# Physics-tick tween so the player standing on it is carried smoothly
	var tween := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", start + move_offset, travel_time)
	tween.tween_interval(wait_time)
	tween.tween_property(self, "position", start, travel_time)
	tween.tween_interval(wait_time)
