extends Area3D

# "Rust Mite": patrols between its start position and start + patrol_offset.
# Jump on its head to destroy it (and bounce). Touching it from the side respawns the player.

@export var patrol_offset := Vector3(4, 0, 0)
@export var speed := 2.0           # units per second
@export var stomp_bounce := 9.0
@export var stomp_height := 0.7    # player's feet must be this far above the enemy origin

@onready var model: Node3D = $Model
@onready var shape: CollisionShape3D = $CollisionShape3D
@onready var burst: CPUParticles3D = $Burst

var start_position: Vector3
var travel := 0.0
var waddle := 0.0
var dead := false

func _ready():
	start_position = position
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	if dead:
		return
	var length := patrol_offset.length()
	if length > 0.01:
		travel += delta * speed / length
		var k := (1.0 - cos(travel * PI)) * 0.5   # smooth 0 -> 1 -> 0
		var new_position := start_position + patrol_offset * k
		var direction := new_position - position
		position = new_position
		if direction.length() > 0.0001:
			model.rotation.y = lerp_angle(model.rotation.y, atan2(direction.x, direction.z), delta * 10)
	# Waddle animation
	waddle += delta
	model.scale = Vector3(1.0, 1.0 + sin(waddle * 14.0) * 0.08, 1.0)

func _on_body_entered(body):
	if dead or not body.is_in_group("Player"):
		return
	if body.global_position.y > global_position.y + stomp_height:
		_stomp(body)
	else:
		GameManager.respawn_player()

func _stomp(player):
	dead = true
	shape.set_deferred("disabled", true)
	player.bounce(stomp_bounce)
	burst.restart()
	AudioManager.play("stomp", randf_range(0.95, 1.1))
	if player.has_method("shake_camera"):
		player.shake_camera(0.12, 0.12)
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(1.5, 0.15, 1.5), 0.1)
	tween.tween_interval(0.4)
	tween.tween_property(model, "scale", Vector3.ZERO, 0.15)
	tween.tween_callback(queue_free)
