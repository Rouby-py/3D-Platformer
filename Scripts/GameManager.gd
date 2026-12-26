extends Node

# Autoload (Project Settings > Autoload). Holds the state of the whole run
# and handles moving between levels (with a fade to black).

signal checkpoint_changed(checkpoint: Node3D)
signal level_cleared                       # goal reached, celebration starts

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

const CELEBRATION_TIME := 2.5   # seconds between touching the goal and loading the next level
const FADE_TIME := 0.35

# ---------- VARIABLES ---------- #
# Whole run
var score := 0          # coins collected across all levels
var deaths := 0
var time_taken := 0.0   # seconds, only counts while a level is being played
var level_results := [] # one Dictionary per finished level (for the results screen)

# Current level
var current_level := 0
var level_name := ""
var level_coins := 0
var level_coins_total := 0
var level_active := false
var level_start_time := 0.0
var level_start_deaths := 0

var current_checkpoint: Node3D
var player: CharacterBody3D

# Screen fade
var fade_layer: CanvasLayer
var fade_rect: ColorRect
var changing_scene := false

# ---------- FUNCTIONS ---------- #
# Note: Esc (show cursor) is handled by the pause menu.

func _ready():
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 100
	fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.modulate.a = 0.0
	fade_layer.add_child(fade_rect)

func _process(delta):
	# Autoload pauses with the tree, so the pause menu stops the clock too
	if level_active:
		time_taken += delta

# ----- Scene changes ----- #
func change_scene(path: String):
	if changing_scene:
		return
	changing_scene = true
	Dialogue.close()
	var tween := fade_layer.create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, FADE_TIME)
	tween.tween_callback(func(): get_tree().change_scene_to_file(path))
	tween.tween_interval(0.1)
	tween.tween_property(fade_rect, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(func(): changing_scene = false)

# ----- Run flow ----- #
func reset_run():
	score = 0
	deaths = 0
	time_taken = 0.0
	current_level = 0
	level_results.clear()

func start_new_game():
	reset_run()
	change_scene(INTRO)

func load_level(index: int):
	level_active = false
	current_level = index
	change_scene(LEVELS[index])

func restart_level():
	get_tree().paused = false
	# Undo this attempt's coins so the results stay correct
	score -= level_coins
	load_level(current_level)

# Called by the Goal: stop the clock, record the results, celebrate, then move on
func finish_level():
	if not level_active:
		return
	level_active = false
	level_results.append({
		"name": level_name,
		"coins": level_coins,
		"total": level_coins_total,
		"time": time_taken - level_start_time,
		"deaths": deaths - level_start_deaths,
	})
	level_cleared.emit()
	# Only move on if the player is still in this level (they may have quit / restarted meanwhile)
	var scene := get_tree().current_scene
	await get_tree().create_timer(CELEBRATION_TIME, false).timeout
	if get_tree().current_scene == scene and not changing_scene:
		complete_level()

func complete_level():
	level_active = false
	if current_level + 1 < LEVELS.size():
		load_level(current_level + 1)
	else:
		change_scene(OUTRO)

func go_to_main_menu():
	level_active = false
	get_tree().paused = false
	change_scene(MAIN_MENU)

func level_number() -> int:
	return current_level + 1

func total_coins_available() -> int:
	var total := 0
	for result in level_results:
		total += result.total
	return total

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
	level_start_time = time_taken
	level_start_deaths = deaths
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
# Shared by every hazard (dead zone, spikes, enemies) so they all behave the same.
# The player plays a short hurt effect, then is moved back to the checkpoint.
func respawn_player():
	if not current_checkpoint or not player or not level_active:
		return
	if player.has_method("hurt"):
		if player.get("is_hurt"):
			return
		deaths += 1
		player.call("hurt", current_checkpoint.global_position)
	else:
		deaths += 1
		player.global_position = current_checkpoint.global_position
		player.velocity = Vector3.ZERO
