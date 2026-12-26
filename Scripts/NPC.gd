extends Area3D

# A friendly robot the player can talk to. Walk close and press E.
# Set npc_name, lines and body_color in the Inspector for each instance.

@export var npc_name := "Mayor Moss"
@export_multiline var lines: PackedStringArray = ["Hello, courier!"]
@export var body_color := Color(0.35, 0.75, 0.4)

@onready var model: Node3D = $Model
@onready var body_mesh: MeshInstance3D = $Model/Body
@onready var antenna_tip: MeshInstance3D = $Model/AntennaTip
@onready var prompt: Label3D = $Prompt
@onready var alert: Label3D = $Alert

var player_near: Node3D = null
var talked := false
var time := 0.0
var tip_material := StandardMaterial3D.new()

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	prompt.visible = false

	# Per-instance materials so each NPC can have its own colour
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = body_color
	body_material.metallic = 0.3
	body_material.roughness = 0.4
	body_mesh.material_override = body_material

	tip_material.albedo_color = body_color.lightened(0.4)
	tip_material.emission_enabled = true
	tip_material.emission = body_color.lightened(0.3)
	antenna_tip.material_override = tip_material

func _process(delta):
	time += delta
	# Idle hover + blinking antenna
	model.position.y = sin(time * 2.0) * 0.08
	tip_material.emission_energy_multiplier = 1.0 + (sin(time * 5.0) + 1.0) * 1.5
	alert.position.y = 2.9 + sin(time * 4.0) * 0.1

	var talking := Dialogue.active
	if player_near:
		# Turn to face the player
		var to_player := player_near.global_position - global_position
		model.rotation.y = lerp_angle(model.rotation.y, atan2(to_player.x, to_player.z), delta * 6.0)
		if Input.is_action_just_pressed("interact") and Dialogue.can_start():
			talk()
	prompt.visible = player_near != null and not talking
	alert.visible = not talked and not talking and player_near == null

func talk():
	talked = true
	Dialogue.start(npc_name, lines)
	# Little hop of excitement
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(1.1, 0.85, 1.1), 0.08)
	tween.tween_property(model, "scale", Vector3(0.95, 1.15, 0.95), 0.1)
	tween.tween_property(model, "scale", Vector3.ONE, 0.1)

func _on_body_entered(body):
	if body.is_in_group("Player"):
		player_near = body

func _on_body_exited(body):
	if body == player_near:
		player_near = null
		if Dialogue.active:
			Dialogue.close()
