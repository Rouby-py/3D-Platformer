extends Control
# ---------- VARIABLES ---------- #

@onready var coinsLabel = $CoinsLabel
@onready var coinTexture = $CoinTexture
@onready var timerLabel = $TimerLabel
@onready var levelLabel = $LevelLabel

var shown_coins := 0
var all_coins_announced := false
var banner_tween: Tween

# ---------- FUNCTIONS ---------- #

func _ready():
	coinTexture.pivot_offset = coinTexture.size / 2
	# owner = the level root (Level.gd); its exports are ready before this runs
	show_banner("Level %d: %s" % [GameManager.level_number(), owner.level_name], Color.WHITE, 2.5)
	GameManager.level_cleared.connect(_on_level_cleared)

func _process(_delta):
	coinsLabel.text = "x %d / %d" % [GameManager.level_coins, GameManager.level_coins_total]
	var total := int(GameManager.time_taken)
	timerLabel.text = "%d:%02d" % [total / 60, total % 60]

	# Pop the coin icon whenever a coin is collected
	if GameManager.level_coins != shown_coins:
		shown_coins = GameManager.level_coins
		var tween := create_tween()
		tween.tween_property(coinTexture, "scale", Vector2.ONE * 1.3, 0.07)
		tween.tween_property(coinTexture, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if not all_coins_announced and GameManager.level_coins_total > 0 and GameManager.all_coins_collected():
		all_coins_announced = true
		coinsLabel.modulate = Color(0.6, 1, 0.6)
		show_banner("All coins found! Head to the beacon!", Color(1, 0.85, 0.3), 3.0)

func show_banner(text: String, color: Color, duration: float):
	levelLabel.text = text
	levelLabel.modulate = color
	levelLabel.pivot_offset = levelLabel.size / 2
	levelLabel.scale = Vector2.ONE * 0.6
	if banner_tween:
		banner_tween.kill()
	banner_tween = create_tween()
	banner_tween.tween_property(levelLabel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_interval(duration)
	banner_tween.tween_property(levelLabel, "modulate:a", 0.0, 0.8)

func _on_level_cleared():
	var result: Dictionary = GameManager.level_results.back()
	var t := int(result.time)
	show_banner("DELIVERED!   %d / %d coins   %d:%02d" % [result.coins, result.total, t / 60, t % 60], Color(1, 0.85, 0.3), 3.0)
