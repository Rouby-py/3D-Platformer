extends Node3D
@export var deadzone_path: NodePath
@onready var deadzone = get_node(deadzone_path)
# ---------- VARIABLES ---------- #
var score = 0
var time_taken = 0.0

# ---------- FUNCTIONS ---------- #
func _process(_delta):
	show_mouse_cursor()

# Making Cursor visible using "mouse_visible" key which is assigned in Project Settings > Input Map
func show_mouse_cursor():
	if Input.is_action_just_pressed("mouse_visible"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func add_score():
	score += 1

func respawn_player():
	if current_checkpoint and player:
		player.global_position = current_checkpoint.global_position

var current_checkpoint : Node3D
var player : Node3D
