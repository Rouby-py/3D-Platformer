extends Area3D

# Touch to make this the respawn point. Only the latest checkpoint glows.
# The player respawns at the SpawnPoint marker (move it in the editor if needed).

const INACTIVE_COLOR := Color(0.45, 0.45, 0.5)
const ACTIVE_COLOR := Color(0.4, 1.0, 0.65)

@onready var orb: MeshInstance3D = $Orb
@onready var spawn_point: Marker3D = $SpawnPoint
@onready var burst: CPUParticles3D = $Burst
@onready var popup: Label3D = $Popup

var orb_material := StandardMaterial3D.new()
var time_passed := 0.0

func _ready():
	orb_material.emission_enabled = true
	orb.material_override = orb_material
	_set_active(false)
	GameManager.checkpoint_changed.connect(_on_checkpoint_changed)
	body_entered.connect(_on_body_entered)

func _process(delta):
	# Gentle bob so it reads as interactive
	time_passed += delta
	orb.position.y = 2.25 + sin(time_passed * 3.0) * 0.1

func _on_body_entered(body):
	if not body.is_in_group("Player") or GameManager.current_checkpoint == spawn_point:
		return
	GameManager.set_checkpoint(spawn_point)
	burst.restart()
	AudioManager.play("checkpoint")
	_show_popup()

func _on_checkpoint_changed(checkpoint: Node3D):
	_set_active(checkpoint == spawn_point)

func _set_active(active: bool):
	orb_material.albedo_color = ACTIVE_COLOR if active else INACTIVE_COLOR
	orb_material.emission = ACTIVE_COLOR
	orb_material.emission_energy_multiplier = 2.0 if active else 0.0

func _show_popup():
	popup.visible = true
	popup.position.y = 3.0
	popup.modulate.a = 1.0
	var tween := create_tween().set_parallel()
	tween.tween_property(popup, "position:y", 4.0, 1.2)
	tween.tween_property(popup, "modulate:a", 0.0, 1.2).set_delay(0.4)
