extends Control

# Results screen: per-level table, totals that count up, and a courier rank.

const MenuFX = preload("res://Scripts/UI/MenuFX.gd")

# Rank thresholds (total deaths over the whole run)
const RANKS := [
	{"rank": "S", "max_deaths": 0, "color": Color(1, 0.82, 0.25), "text": "Legendary Courier!"},
	{"rank": "A", "max_deaths": 3, "color": Color(0.45, 1, 0.55), "text": "Expert Courier"},
	{"rank": "B", "max_deaths": 8, "color": Color(0.4, 0.8, 1), "text": "Reliable Courier"},
	{"rank": "C", "max_deaths": 999999, "color": Color(0.85, 0.7, 1), "text": "Courier in Training"},
]

@onready var panel: Control = $Center/Panel
@onready var table: GridContainer = $Center/Panel/Margin/VBox/Table
@onready var score_label = $Center/Panel/Margin/VBox/Totals/ScoreLabel
@onready var time_label = $Center/Panel/Margin/VBox/Totals/TimeLabel
@onready var deaths_label = $Center/Panel/Margin/VBox/Totals/DeathsLabel
@onready var rank_label: Label = $Center/Panel/Margin/VBox/RankRow/Rank
@onready var rank_text: Label = $Center/Panel/Margin/VBox/RankRow/RankText
@onready var play_again_button: Button = $Center/Panel/Margin/VBox/Buttons/PlayAgainButton

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.play_music("ending")
	MenuFX.hook_buttons(self)
	play_again_button.grab_focus()

	_fill_table()
	var total_coins := GameManager.total_coins_available()

	# Count the totals up for a satisfying reveal
	score_label.text = "Coins: 0"
	time_label.text = "Time: 0:00"
	deaths_label.text = "Deaths: 0"
	rank_label.modulate.a = 0.0
	rank_text.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.4)
	tween.tween_method(func(v): score_label.text = "Coins: %d / %d" % [int(v), total_coins], 0.0, float(GameManager.score), 0.8)
	tween.tween_method(func(v): time_label.text = "Time: " + _format_time(v), 0.0, GameManager.time_taken, 0.8)
	tween.tween_method(func(v): deaths_label.text = "Deaths: %d" % int(v), 0.0, float(GameManager.deaths), 0.5)
	tween.tween_callback(_reveal_rank)

func _fill_table():
	for header in ["Level", "Coins", "Time", "Deaths"]:
		_add_cell(header, Color(1, 0.8, 0.3))
	for i in GameManager.level_results.size():
		var result: Dictionary = GameManager.level_results[i]
		_add_cell("%d. %s" % [i + 1, result.name], Color.WHITE)
		_add_cell("%d / %d" % [result.coins, result.total], Color.WHITE)
		_add_cell(_format_time(result.time), Color.WHITE)
		_add_cell(str(result.deaths), Color.WHITE)

func _add_cell(text: String, color: Color):
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 22)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	table.add_child(label)

func _reveal_rank():
	var info: Dictionary = RANKS[-1]
	for r in RANKS:
		if GameManager.deaths <= r.max_deaths:
			info = r
			break
	rank_label.text = info.rank
	rank_label.add_theme_color_override("font_color", info.color)
	rank_text.text = info.text
	# Stamp effect
	rank_label.pivot_offset = rank_label.size / 2
	rank_label.scale = Vector2.ONE * 3.0
	rank_label.rotation = -0.4
	var tween := create_tween().set_parallel()
	tween.tween_property(rank_label, "modulate:a", 1.0, 0.15)
	tween.tween_property(rank_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(rank_label, "rotation", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(rank_text, "modulate:a", 1.0, 0.4).set_delay(0.3)
	AudioManager.play("victory")

func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]

func _on_play_again_pressed():
	GameManager.start_new_game()

func _on_menu_pressed():
	GameManager.go_to_main_menu()

func _on_quit_pressed():
	get_tree().quit()
