extends AnimatableBody3D

# Shakes when the player lands on it, then drops away and comes back later.
# Top surface is 0.25 above the node's origin.

@export var shake_time := 0.6
@export var fall_distance := 30.0
@export var fall_time := 1.2
@export var respawn_time := 3.0

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var shape: CollisionShape3D = $CollisionShape3D
@onready var detector: Area3D = $Detector

var start_position: Vector3
var triggered := false

func _ready():
	start_position = position
	detector.body_entered.connect(_on_detector_body_entered)

func _on_detector_body_entered(body):
	if triggered or not body.is_in_group("Player"):
		return
	triggered = true
	AudioManager.play("crack", randf_range(0.9, 1.1), -4.0)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# Warning shake (visual only, the collider stays still)
	var steps := 6
	for i in steps:
		var offset := Vector3(randf_range(-0.08, 0.08), 0, randf_range(-0.08, 0.08))
		tween.tween_property(mesh, "position", offset, shake_time / steps)
	tween.tween_property(mesh, "position", Vector3.ZERO, 0.0)
	# Drop
	tween.tween_property(self, "position", start_position + Vector3.DOWN * fall_distance, fall_time) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_hide_platform)
	tween.tween_interval(respawn_time)
	tween.tween_callback(_reset_platform)

func _hide_platform():
	visible = false
	shape.set_deferred("disabled", true)

func _reset_platform():
	position = start_position
	visible = true
	shape.set_deferred("disabled", false)
	mesh.scale = Vector3.ONE * 0.01
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	triggered = false
