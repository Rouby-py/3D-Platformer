extends Node3D

# Weather effects that follow the player (rain, embers...).
# Put CPUParticles3D children under this node with local_coords = false so the
# particles stay in the world while the emitter follows the player.
# Optional lightning: flashes the given DirectionalLight3D at random intervals.

@export var height_offset := 12.0
@export var lightning := false
@export var light: DirectionalLight3D
@export var min_flash_delay := 4.0
@export var max_flash_delay := 10.0

var base_energy := 1.0
var next_flash := 0.0

func _ready():
	if light:
		base_energy = light.light_energy
	next_flash = randf_range(min_flash_delay, max_flash_delay)

func _process(delta):
	var player = GameManager.player
	if is_instance_valid(player):
		global_position = player.global_position + Vector3(0, height_offset, 0)

	if lightning and light:
		next_flash -= delta
		if next_flash <= 0.0:
			flash()
			next_flash = randf_range(min_flash_delay, max_flash_delay)

func flash():
	var tween := create_tween()
	tween.tween_property(light, "light_energy", base_energy * 6.0, 0.05)
	tween.tween_property(light, "light_energy", base_energy, 0.08)
	tween.tween_property(light, "light_energy", base_energy * 4.0, 0.05)
	tween.tween_property(light, "light_energy", base_energy, 0.5)
