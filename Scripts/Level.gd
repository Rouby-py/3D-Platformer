extends Node3D

# Put this script on the root of every level scene.
# A level needs: a Player, a %SpawnPosition marker, a "Coins" node and a Goal.

@export var level_name := "Green Isles"
@export_enum("green_isles", "rust_works", "storm_peak", "menu", "ending") var music_track := "green_isles"

@onready var player = $Player
@onready var spawn_position = %SpawnPosition
@onready var coins = $Coins

func _ready():
	GameManager.register_level(self, player, spawn_position, coins.get_child_count(), level_name)
	AudioManager.play_music(music_track)

func _exit_tree():
	GameManager.level_active = false
