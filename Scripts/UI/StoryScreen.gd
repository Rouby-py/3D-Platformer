extends Control

# Story pages shown before the first level (Intro) and after the last one (Outro).
# Space / E / Enter / click = next page, Esc = skip.

@export var title := "Skyfall Courier"
@export_multiline var pages: PackedStringArray = []
@export_file("*.tscn") var next_scene := ""   # empty = start the first level
@export var music_track := "menu"

const CHARS_PER_SECOND := 40.0

@onready var title_label: Label = $Center/VBox/Title
@onready var text_label: Label = $Center/VBox/Text
@onready var hint_label: Label = $Center/VBox/Hint
@onready var fade: ColorRect = $Fade
@onready var glow: Control = $Glow

var index := 0
var typing := false
var leaving := false
var type_tween: Tween
var time := 0.0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.play_music(music_track)
	title_label.text = title
	fade.modulate.a = 1.0
	create_tween().tween_property(fade, "modulate:a", 0.0, 0.8)
	# Title drops in
	title_label.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(title_label, "modulate:a", 1.0, 1.0)
	show_page()

func _process(delta):
	time += delta
	glow.modulate.a = 0.75 + sin(time * 1.5) * 0.25
	hint_label.modulate.a = 0.55 + sin(time * 4.0) * 0.35

func show_page():
	text_label.text = pages[index] if index < pages.size() else ""
	text_label.visible_ratio = 0.0
	hint_label.text = "Space / E: continue      Esc: skip      (%d / %d)" % [index + 1, pages.size()]
	typing = true
	if type_tween:
		type_tween.kill()
	type_tween = create_tween()
	type_tween.tween_property(text_label, "visible_ratio", 1.0, max(text_label.text.length() / CHARS_PER_SECOND, 0.1))
	type_tween.finished.connect(func(): typing = false)

func _unhandled_input(event):
	if leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		finish()
	elif event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		advance()
	else:
		return
	get_viewport().set_input_as_handled()

func advance():
	if typing:
		type_tween.kill()
		text_label.visible_ratio = 1.0
		typing = false
		return
	index += 1
	if index >= pages.size():
		finish()
		return
	# Quick fade between pages
	var t := create_tween()
	t.tween_property(text_label, "modulate:a", 0.0, 0.15)
	t.tween_callback(show_page)
	t.tween_property(text_label, "modulate:a", 1.0, 0.15)

func finish():
	leaving = true
	var t := create_tween()
	t.tween_property(fade, "modulate:a", 1.0, 0.6)
	t.tween_callback(go_next)

func go_next():
	if next_scene == "":
		GameManager.load_level(0)
	else:
		GameManager.change_scene(next_scene)
