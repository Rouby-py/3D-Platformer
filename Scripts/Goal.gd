extends Area3D

# End-of-level beacon flag. Locked until every coin in the level is collected,
# then touching it plays the victory celebration and completes the level.

const LOCKED_COLOR := Color(1, 0.45, 0.4)
const UNLOCKED_COLOR := Color(1, 0.85, 0.3)
const CONFETTI_COLORS := [Color(1, 0.8, 0.2), Color(0.3, 0.9, 1), Color(1, 0.4, 0.7), Color(0.5, 1, 0.4)]

@onready var beam: CPUParticles3D = $Beam
@onready var hint: Label3D = $HintLabel
@onready var flag: Node3D = $FlagModel

var unlocked := false
var used := false
var time := 0.0
var confetti: Array[CPUParticles3D] = []

func _ready():
	for color in CONFETTI_COLORS:
		confetti.append(_make_confetti(color))

func _process(delta):
	time += delta
	hint.position.y = 3.5 + sin(time * 2.5) * 0.12
	if unlocked:
		# Proud wobble once it's active
		flag.rotation.y = sin(time * 1.5) * 0.15
		return
	if GameManager.all_coins_collected():
		unlock()
	else:
		hint.text = "%d coins left" % GameManager.coins_remaining()

func unlock():
	unlocked = true
	beam.emitting = true
	hint.text = "BEACON READY!"
	hint.modulate = UNLOCKED_COLOR
	AudioManager.play("unlock")
	_pop(hint, 1.6)

func _on_body_entered(body):
	if used or not body.is_in_group("Player"):
		return
	if unlocked:
		used = true
		hint.text = "DELIVERED!"
		_pop(hint, 2.0)
		beam.amount = 80
		for c in confetti:
			c.restart()
		AudioManager.play("victory")
		if body.has_method("celebrate"):
			body.celebrate()
		GameManager.finish_level()
	else:
		# Little shake so the player notices why nothing happened
		_pop(hint, 1.4)

func _pop(node: Node3D, size: float):
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * size, 0.1)
	tween.tween_property(node, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _make_confetti(color: Color) -> CPUParticles3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.02, 0.2)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var particles := CPUParticles3D.new()
	particles.position = Vector3(0, 2.5, 0)
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = 30
	particles.lifetime = 2.5
	particles.mesh = mesh
	particles.material_override = material
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 60.0
	particles.initial_velocity_min = 5.0
	particles.initial_velocity_max = 9.0
	particles.gravity = Vector3(0, -6, 0)
	particles.damping_min = 1.0
	particles.damping_max = 2.0
	particles.angular_velocity_min = -360.0
	particles.angular_velocity_max = 360.0
	particles.particle_flag_rotate_y = true
	add_child(particles)
	return particles
