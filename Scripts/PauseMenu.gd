extends Control

const MenuFX = preload("res://Scripts/UI/MenuFX.gd")

@onready var panel: Control = $Center/Panel
@onready var level_label: Label = $Center/Panel/Margin/VBox/LevelLabel
@onready var resume_button: Button = $Center/Panel/Margin/VBox/ResumeButton

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	MenuFX.hook_buttons(self)

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func toggle_pause():
	# No pausing during the goal celebration or a scene fade
	if not get_tree().paused and not GameManager.level_active:
		return
	get_tree().paused = !get_tree().paused
	visible = get_tree().paused
	if visible:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		level_label.text = "Level %d: %s   ·   Coins %d / %d" % [GameManager.level_number(), GameManager.level_name,
				GameManager.level_coins, GameManager.level_coins_total]
		MenuFX.pop_in(panel)
		resume_button.grab_focus()
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_resume_pressed():
	toggle_pause()

func _on_restart_pressed():
	visible = false
	GameManager.restart_level()

func _on_quit_pressed():
	GameManager.go_to_main_menu()
