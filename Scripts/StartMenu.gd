extends Control

const MenuFX = preload("res://Scripts/UI/MenuFX.gd")

@onready var title: Label = $Center/VBox/Title
@onready var subtitle: Label = $Center/VBox/Subtitle
@onready var start_button: Button = $Center/VBox/StartButton
@onready var clouds: CPUParticles2D = $Clouds
@onready var sparkles: CPUParticles2D = $Sparkles

var time := 0.0

func _ready():
	# Coming back from the pause menu leaves the mouse captured
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.play_music("menu")
	MenuFX.hook_buttons(self)
	start_button.grab_focus()
	_place_particles()
	get_viewport().size_changed.connect(_place_particles)
	MenuFX.pop_in($Center/VBox)

func _process(delta):
	time += delta
	title.pivot_offset = title.size / 2
	title.rotation = sin(time * 1.2) * 0.02
	title.scale = Vector2.ONE * (1.0 + sin(time * 2.0) * 0.02)
	subtitle.modulate.a = 0.75 + sin(time * 2.5) * 0.25

func _place_particles():
	var size := get_viewport_rect().size
	# Clouds drift in from the left across the lower half, sparkles rise from the bottom
	clouds.position = Vector2(-150, size.y * 0.6)
	clouds.emission_rect_extents = Vector2(50, size.y * 0.35)
	sparkles.position = Vector2(size.x / 2, size.y + 20)
	sparkles.emission_rect_extents = Vector2(size.x / 2, 10)

func _on_start_button_pressed():
	GameManager.start_new_game()

func _on_quit_button_pressed():
	get_tree().quit()
