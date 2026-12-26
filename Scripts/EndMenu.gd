extends Control

@onready var score_label = $CenterContainer/VBoxContainer/ScoreLabel
@onready var time_label = $CenterContainer/VBoxContainer/TimeLabel
@onready var deaths_label = $CenterContainer/VBoxContainer/DeathsLabel

func _ready():
	score_label.text = "Coins: %d" % GameManager.score
	var minutes = int(GameManager.time_taken) / 60
	var seconds = int(GameManager.time_taken) % 60
	time_label.text = "Time: %d:%02d" % [minutes, seconds]
	deaths_label.text = "Deaths: %d" % GameManager.deaths
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_play_again_pressed():
	GameManager.start_new_game()

func _on_quit_pressed():
	get_tree().quit()
