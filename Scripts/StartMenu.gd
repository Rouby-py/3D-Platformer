extends Control

func _ready():
	# Coming back from the pause menu leaves the mouse captured
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_start_button_pressed():
	GameManager.start_new_game()

func _on_quit_button_pressed():
	get_tree().quit()
