extends Node
# ---------- VARIABLES ---------- #

@onready var coinsLabel = $CoinsLabel
@onready var timerLabel = $TimerLabel
@onready var deadzone = get_node("../../DeadZone")
# ---------- FUNCTIONS ---------- #

@onready var coins_parent = get_node("../../Coins")
var total_coins = 0

func _process(_delta):
	coinsLabel.text = "x %d" % GameManager.score # Set the coin label text to the score variable
	if GameManager.score >= total_coins: # change to number of coins required to win 
		GameManager.time_taken = seconds_passed
		get_tree().change_scene_to_file("res://Scenes/EndMenu.tscn")


func _ready():
	# Reset score at start of level
	GameManager.score = 0
	
	# Calculate total coins
	total_coins = coins_parent.get_child_count()
	print("Total coins: ", total_coins)

	
	# Start the Timer node
	$Timer.start()
	update_label()	

var seconds_passed: int = 0
func _on_timer_timeout():
	seconds_passed += 1      
	update_label()

func update_label():
	var minutes = seconds_passed / 60
	var seconds = seconds_passed % 60
	timerLabel.text = str(minutes) + ":" + str(seconds).pad_zeros(2)

func reset_timer():
	seconds_passed = 0
	update_label()
