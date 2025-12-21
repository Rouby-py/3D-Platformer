extends Node
# ---------- VARIABLES ---------- #

@onready var coinsLabel = $CoinsLabel
@onready var timerLabel = $TimerLabel

# ---------- FUNCTIONS ---------- #

func _process(_delta):
	coinsLabel.text = "x %d" % GameManager.score # Set the coin label text to the score variable


func _ready():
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
