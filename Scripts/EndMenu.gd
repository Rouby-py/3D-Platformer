extends Control

@onready var score_label = $CenterContainer/VBoxContainer/ScoreLabel
@onready var time_label = $CenterContainer/VBoxContainer/TimeLabel

func _ready():
	score_label.text = "Score: %d" % GameManager.score
	var minutes = int(GameManager.time_taken) / 60
	var seconds = int(GameManager.time_taken) % 60
	time_label.text = "Time: %d:%02d" % [minutes, seconds]
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_play_again_pressed():
	GameManager.score = 0
	GameManager.time_taken = 0
	get_tree().change_scene_to_file("res://Scenes/demo_scene.tscn")

func _on_quit_pressed():
	get_tree().quit()
