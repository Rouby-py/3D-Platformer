extends Area3D

# ---------- VARIABLES ---------- #

# You can change these values from inspector!
@export_category("Properties")
@export var amplitude := 0.2
@export var frequency := 4

var time_passed = 0
var collected := false

# Vector
var initial_position := Vector3.ZERO

# Coins picked up in quick succession play higher and higher notes
static var combo := 0
static var last_pickup_time := -10.0
const COMBO_WINDOW := 1.2

# ---------- FUNCTIONS ---------- #

func _ready():
	initial_position = position

func _process(delta):
	if collected:
		return
	coin_hover(delta) # Call the coin_hover function
	rotate_y(deg_to_rad(3))

# Coin Hover Animation
func coin_hover(delta):
	time_passed += delta

	var new_y = initial_position.y + amplitude * sin(frequency * time_passed)
	position.y = new_y

# ---------- SIGNALS ---------- #

func _on_body_entered(body):
	# Add score, then a quick spin-up-and-vanish before the coin is deleted
	if collected or not body.is_in_group("Player"):
		return
	collected = true
	set_deferred("monitoring", false)
	GameManager.add_score()

	var now := Time.get_ticks_msec() / 1000.0
	combo = combo + 1 if now - last_pickup_time < COMBO_WINDOW else 0
	last_pickup_time = now
	AudioManager.coin_sfx.pitch_scale = 1.0 + mini(combo, 8) * 0.07
	AudioManager.coin_sfx.play()

	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + 1.0, 0.25).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3.ONE * 1.5, 0.12)
	tween.tween_property(self, "rotation:y", rotation.y + TAU * 2, 0.3)
	tween.chain().tween_property(self, "scale", Vector3.ONE * 0.01, 0.12)
	tween.chain().tween_callback(queue_free)
