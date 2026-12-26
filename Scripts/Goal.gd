extends Area3D

# End-of-level flag. Locked until every coin in the level is collected,
# then touching it completes the level (next level or end screen).

const LOCKED_COLOR := Color(1, 0.45, 0.4)
const UNLOCKED_COLOR := Color(1, 0.85, 0.3)

@onready var beam: CPUParticles3D = $Beam
@onready var hint: Label3D = $HintLabel

var unlocked := false
var used := false

func _process(_delta):
	if unlocked:
		return
	if GameManager.all_coins_collected():
		unlock()
	else:
		hint.text = "%d coins left" % GameManager.coins_remaining()

func unlock():
	unlocked = true
	beam.emitting = true
	hint.text = "GOAL!"
	hint.modulate = UNLOCKED_COLOR
	AudioManager.coin_sfx.play()

func _on_body_entered(body):
	if used or not body.is_in_group("Player"):
		return
	if unlocked:
		used = true
		GameManager.complete_level()
	else:
		# Little shake so the player notices why nothing happened
		var tween := create_tween()
		tween.tween_property(hint, "scale", Vector3.ONE * 1.4, 0.1)
		tween.tween_property(hint, "scale", Vector3.ONE, 0.15)
