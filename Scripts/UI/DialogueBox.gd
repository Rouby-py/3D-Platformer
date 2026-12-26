extends CanvasLayer

# Autoload "Dialogue". Shows a speech box at the bottom of the screen.
#   Dialogue.start("Mayor Moss", ["Hello!", "Second line"])
# E / Space skips the typing effect, then moves to the next line.
# While a dialogue is open the player can't move or jump (see player.gd).

signal finished

const CHARS_PER_SECOND := 45.0

@onready var panel: Control = $Panel
@onready var name_label: Label = $Panel/Margin/VBox/Name
@onready var text_label: Label = $Panel/Margin/VBox/Text
@onready var hint_label: Label = $Panel/Margin/VBox/Hint

var active := false
var lines: PackedStringArray = []
var index := 0
var typing := false
var type_tween: Tween
var closed_frame := -10

var last_visible_chars := 0

func _ready():
	panel.visible = false

func _process(_delta):
	# Soft "voice" blip every couple of letters while typing
	if typing:
		var shown := text_label.visible_characters
		if shown != last_visible_chars and shown % 3 == 0:
			AudioManager.play("blip", randf_range(0.9, 1.15), -6.0)
		last_visible_chars = shown

func start(speaker: String, new_lines: PackedStringArray):
	if not can_start() or new_lines.is_empty():
		return
	active = true
	lines = new_lines
	index = 0
	name_label.text = speaker
	panel.visible = true
	# Pop-in
	panel.pivot_offset = panel.size / 2
	panel.scale = Vector2(0.9, 0.9)
	panel.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, 0.15)
	show_line()

func show_line():
	text_label.text = lines[index]
	text_label.visible_ratio = 0.0
	hint_label.text = "E / Space  >" if index < lines.size() - 1 else "E / Space  (close)"
	typing = true
	if type_tween:
		type_tween.kill()
	type_tween = create_tween()
	type_tween.tween_property(text_label, "visible_ratio", 1.0, max(lines[index].length() / CHARS_PER_SECOND, 0.1))
	type_tween.finished.connect(func(): typing = false)

func _unhandled_input(event):
	if not active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		if typing:
			# Finish the line instantly
			type_tween.kill()
			text_label.visible_ratio = 1.0
			typing = false
		else:
			index += 1
			if index >= lines.size():
				close()
			else:
				show_line()

func close():
	if not active:
		return
	active = false
	panel.visible = false
	closed_frame = Engine.get_process_frames()
	finished.emit()

# True while talking, and for a frame after closing, so the key press that
# closes the box doesn't also make the player jump or re-open the dialogue.
func is_blocking() -> bool:
	return active or Engine.get_process_frames() - closed_frame <= 1

func can_start() -> bool:
	return not is_blocking()
