extends Control
# ---------- VARIABLES ---------- #

@onready var coinsLabel = $CoinsLabel
@onready var timerLabel = $TimerLabel
@onready var levelLabel = $LevelLabel

# ---------- FUNCTIONS ---------- #

func _ready():
	# owner = the level root (Level.gd); its exports are ready before this runs
	levelLabel.text = "Level %d: %s" % [GameManager.level_number(), owner.level_name]
	var tween := create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(levelLabel, "modulate:a", 0.0, 1.0)

func _process(_delta):
	coinsLabel.text = "x %d / %d" % [GameManager.level_coins, GameManager.level_coins_total]
	var total := int(GameManager.time_taken)
	timerLabel.text = "%d:%02d" % [total / 60, total % 60]
