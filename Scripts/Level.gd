extends Node3D

@onready var player = $Player
@onready var spawn_position = %SpawnPosition

func _ready():
	GameManager.player = player
	GameManager.current_checkpoint = spawn_position
