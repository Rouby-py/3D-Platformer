extends Node

# Autoload (Project Settings > Autoload). Holds the state of the whole run
# and handles moving between levels.

signal checkpoint_changed(checkpoint: Node3D)

# ---------- LEVELS ---------- #
# To add a level: duplicate Scenes/Levels/Level1.tscn, change it, add its path here.
const LEVELS := [
	"res://Scenes/Levels/Level1.tscn",
	"res://Scenes/Levels/Level2.tscn",
	"res://Scenes/Levels/Level3.tscn",
]
const MAIN_MENU := "res://Scenes/StartMenu.tscn"
const END_MENU := "res://Scenes/EndMenu.tscn"
const INTRO := "res://Scenes/UI/Intro.tscn"   # story before level 1
const OUTRO := "res://Scenes/UI/Outro.tscn"   # story ending, then the results screen

# ---------- VARIABLES ---------- #
# Whole run
var score := 0          # coins collected across all levels
var deaths := 0
var time_taken := 0.0   # seconds, only counts while a level is being played

# Current level
var current_level := 0
var level_name := ""
var level_coins := 0
var level_coins_total := 0
var level_active := false

var current_checkpoint: Node3D
var player: CharacterBody3D

# ---------- FUNCTIONS ---------- #
# Note: Esc (show cursor) is handled by the pause menu.

func _process(delta):
	# Autoload pauses with the tree, so the pause menu stops the clock too
	if level_active:
		time_taken += delta

# ----- Run flow ----- #
func reset_run():
	score = 0
	deaths = 0
	time_taken = 0.0
	current_level = 0

func start_new_game():
	reset_run()
	Dialogue.close()
	get_tree().change_scene_to_file.call_deferred(INTRO)

func load_level(index: int):
	level_active = false
	Dialogue.close()
	current_level = index
	get_tree().change_scene_to_file.call_deferred(LEVELS[index])

func complete_level():
	level_active = false
	if current_level + 1 < LEVELS.size():
		load_level(current_level + 1)
	else:
		Dialogue.close()
		get_tree().change_scene_to_file.call_deferred(OUTRO)

func go_to_main_menu():
	level_active = false
	get_tree().paused = false
	Dialogue.close()
	get_tree().change_scene_to_file.call_deferred(MAIN_MENU)

func level_number() -> int:
	return current_level + 1

# Called by Level.gd when a level finishes loading
func register_level(level: Node, level_player: CharacterBody3D, spawn: Node3D, coin_count: int, display_name: String):
	# Keeps the index right even when a level is run directly from the editor (F6)
	var index := LEVELS.find(level.scene_file_path)
	if index != -1:
		current_level = index
	player = level_player
	set_checkpoint(spawn)
	level_name = display_name
	level_coins = 0
	level_coins_total = coin_count
	level_active = true

# ----- Coins ----- #
func add_score():
	score += 1
	level_coins += 1

func coins_remaining() -> int:
	return max(level_coins_total - level_coins, 0)

func all_coins_collected() -> bool:
	return level_coins >= level_coins_total

# ----- Checkpoints ----- #
# Checkpoint.gd passes its SpawnPoint marker; checkpoints listen to the signal to light up / dim
func set_checkpoint(checkpoint: Node3D):
	current_checkpoint = checkpoint
	checkpoint_changed.emit(checkpoint)

# ----- Hazards ----- #
# Shared by every hazard (dead zone, spikes, ...) so they all behave the same
func respawn_player():
	if current_checkpoint and player:
		deaths += 1
		player.global_position = current_checkpoint.global_position
		player.velocity = Vector3.ZERO
