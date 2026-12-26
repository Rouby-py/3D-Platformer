extends RefCounted

# Shared menu juice: buttons grow when hovered / focused and make a sound when pressed.
# Usage:  const MenuFX = preload("res://Scripts/UI/MenuFX.gd")
#         MenuFX.hook_buttons(self)

static func hook_buttons(root: Node):
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		button.mouse_entered.connect(func(): _highlight(button, true))
		button.mouse_exited.connect(func(): _highlight(button, button.has_focus()))
		button.focus_entered.connect(func(): _highlight(button, true))
		button.focus_exited.connect(func(): _highlight(button, false))
		button.pressed.connect(func(): AudioManager.play("click"))

static func _highlight(button: Button, on: bool):
	button.pivot_offset = button.size / 2
	var tween := button.create_tween()
	tween.tween_property(button, "scale", Vector2.ONE * (1.08 if on else 1.0), 0.1)
	if on:
		AudioManager.play("blip", 1.5, -10.0)

# Pop-in animation for a menu panel
static func pop_in(control: Control):
	control.pivot_offset = control.size / 2
	control.scale = Vector2.ONE * 0.85
	control.modulate.a = 0.0
	var tween := control.create_tween().set_parallel()
	tween.tween_property(control, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, 0.2)
