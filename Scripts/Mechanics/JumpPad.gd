extends Area3D

# Launches the player high into the air (and refills the double jump).

@export var launch_force := 16.0

@onready var pad: MeshInstance3D = $Pad

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if not body.is_in_group("Player"):
		return
	body.bounce(launch_force)
	AudioManager.jump_sfx.pitch_scale = 0.6
	AudioManager.jump_sfx.play()
	var tween := create_tween()
	tween.tween_property(pad, "scale", Vector3(1.2, 0.3, 1.2), 0.05)
	tween.tween_property(pad, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
