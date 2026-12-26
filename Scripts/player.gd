extends CharacterBody3D

# ---------- VARIABLES ---------- #

@export_category("Player Properties")
@export var move_speed : float = 7
@export var jump_force : float = 5
@export var follow_lerp_factor : float = 4
@export var jump_limit : int = 2

@export_group("Game Juice")
@export var jumpStretchSize := Vector3(0.8, 1.2, 0.8)
@export var coyote_time := 0.12      # can still jump this long after walking off a ledge
@export var jump_buffer_time := 0.12 # a jump pressed this long before landing still happens

# Booleans
var is_grounded = false
var can_double_jump = false
var was_grounded := true
var flipping := false
var is_hurt := false        # playing the hurt / respawn effect
var celebrating := false    # reached the goal

var coyote_timer := 0.0
var jump_buffer := 0.0

# Onready Variables
@onready var model = $gobot
@onready var animation = $gobot/AnimationPlayer
@onready var spring_arm = %Gimbal
@onready var camera: Camera3D = $Gimbal/Camera3D

@onready var particle_trail = $ParticleTrail
@onready var footsteps = $Footsteps

var dust_burst: CPUParticles3D
var hurt_burst: CPUParticles3D

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity") * 2

# ---------- FUNCTIONS ---------- #

func _ready():
	# Landing dust uses the same cloud puff as the running trail
	dust_burst = _make_burst(particle_trail.mesh, particle_trail.material_override, 14, 1.5, 3.0, Vector3(0, 0.5, 0), 0.5, 0.0)
	# Orange sparks when hurt
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.07
	spark_mesh.height = 0.14
	var spark_material := StandardMaterial3D.new()
	spark_material.albedo_color = Color(1, 0.5, 0.15)
	spark_material.emission_enabled = true
	spark_material.emission = Color(1, 0.4, 0.1)
	spark_material.emission_energy_multiplier = 3.0
	hurt_burst = _make_burst(spark_mesh, spark_material, 24, 4.0, 8.0, Vector3(0, -12, 0), 0.7, 0.7)

func _process(delta):
	# Visuals only (animations, camera, model rotation). Movement is in _physics_process.
	player_animations()

	# Smoothly follow player's position
	spring_arm.position = lerp(spring_arm.position, position, delta * follow_lerp_factor)

	# Player Rotation
	if is_moving() and not celebrating:
		var look_direction = Vector2(velocity.z, velocity.x)
		model.rotation.y = lerp_angle(model.rotation.y, look_direction.angle(), delta * 12)
		if spring_arm.auto_rotate:
			spring_arm.rotation.y = lerp_angle(spring_arm.rotation.y, look_direction.angle()-deg_to_rad(180), delta*0.4)
			spring_arm.rotation.x = lerp_angle(spring_arm.rotation.x, deg_to_rad(0), delta*0.4)

func _physics_process(delta):
	if is_hurt:
		velocity = Vector3.ZERO
		return

	# Movement runs on the physics tick so moving / falling platforms carry the player smoothly
	var fall_speed = -velocity.y
	get_input(delta)

	# Check if player is grounded or not
	is_grounded = is_on_floor()
	if is_grounded and not was_grounded and fall_speed > 4.0:
		land(fall_speed)
	was_grounded = is_grounded

	# Coyote time + jump buffer make jumps feel fair
	if is_grounded:
		can_double_jump = true
		coyote_timer = coyote_time
	else:
		coyote_timer -= delta
	jump_buffer -= delta

	# No jumping while talking (the same key advances the dialogue) or celebrating
	var can_act = not Dialogue.is_blocking() and not celebrating
	if Input.is_action_just_pressed("jump") and can_act:
		if coyote_timer > 0.0:
			perform_jump()
		elif can_double_jump and is_moving():
			perform_flip_jump()
		else:
			jump_buffer = jump_buffer_time
	elif jump_buffer > 0.0 and is_grounded and can_act:
		perform_jump()

	velocity.y -= gravity * delta

func perform_jump():
	coyote_timer = 0.0
	jump_buffer = 0.0
	AudioManager.jump_sfx.pitch_scale = 1.12
	AudioManager.jump_sfx.play()

	jumpTween()
	animation.play("Jump")
	velocity.y = jump_force

func perform_flip_jump():
	can_double_jump = false # Use up the double jump immediately so it can't be spammed mid-flip
	flipping = true
	AudioManager.jump_sfx.pitch_scale = 0.8
	AudioManager.jump_sfx.play()
	animation.play("Flip", -1, 2)
	velocity.y = jump_force
	# Flip is 0.53s long, played at double speed
	get_tree().create_timer(0.27).timeout.connect(func(): flipping = false)

# Launch the player upwards (jump pads, stomping enemies). Refills the double jump.
func bounce(force: float):
	velocity.y = force
	can_double_jump = true
	coyote_timer = 0.0
	jumpTween()
	animation.play("Jump")

func land(fall_speed: float):
	AudioManager.play("land", randf_range(0.9, 1.1), linear_to_db(clampf(fall_speed / 14.0, 0.3, 1.0)))
	dust_burst.restart()
	# Squash on landing
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(1.25, 0.75, 1.25), 0.06)
	tween.tween_property(model, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Called by GameManager.respawn_player(): sparks, shrink, move to the checkpoint, pop back in
func hurt(respawn_position: Vector3):
	is_hurt = true
	velocity = Vector3.ZERO
	hurt_burst.restart()
	AudioManager.play("hurt")
	shake_camera(0.35, 0.3)
	var tween := create_tween()
	tween.tween_property(model, "scale", Vector3(1.4, 0.3, 1.4), 0.1)
	tween.tween_property(model, "scale", Vector3.ONE * 0.01, 0.12)
	tween.tween_interval(0.25)
	tween.tween_callback(_teleport.bind(respawn_position))
	tween.tween_property(model, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): is_hurt = false)

func _teleport(target: Vector3):
	global_position = target
	velocity = Vector3.ZERO
	was_grounded = true
	AudioManager.play("respawn")
	dust_burst.restart()

# Called when the goal is reached: victory pose and a happy spin
func celebrate():
	celebrating = true
	velocity.x = 0
	velocity.z = 0
	particle_trail.emitting = false
	footsteps.stream_paused = true
	animation.play("VictorySign", 0.2)
	var tween := create_tween()
	tween.tween_property(model, "rotation:y", model.rotation.y + TAU, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	jumpTween()

func shake_camera(strength: float, duration: float):
	var tween := create_tween()
	var steps := maxi(int(duration / 0.04), 1)
	for i in steps:
		var k := 1.0 - float(i) / steps
		tween.tween_property(camera, "h_offset", randf_range(-1.0, 1.0) * strength * k, 0.04)
		tween.parallel().tween_property(camera, "v_offset", randf_range(-1.0, 1.0) * strength * k, 0.04)
	tween.tween_property(camera, "h_offset", 0.0, 0.04)
	tween.parallel().tween_property(camera, "v_offset", 0.0, 0.04)

func is_moving():
	return abs(velocity.z) > 0 || abs(velocity.x) > 0

func jumpTween():
	var tween = get_tree().create_tween()
	tween.tween_property(self, "scale", jumpStretchSize, 0.1)
	tween.tween_property(self, "scale", Vector3(1,1,1), 0.1)

# Get Player Input
func get_input(_delta):
	var move_direction := Vector3.ZERO
	move_direction.x = Input.get_axis("move_left", "move_right")
	move_direction.z = Input.get_axis("move_forward", "move_back")
	if Dialogue.is_blocking() or celebrating:
		move_direction = Vector3.ZERO   # stand still while talking / celebrating

	# Move The player Towards Spring Arm/Camera Rotation
	move_direction = move_direction.rotated(Vector3.UP, spring_arm.rotation.y).normalized()
	velocity = Vector3(move_direction.x * move_speed, velocity.y, move_direction.z * move_speed)

	move_and_slide()

# Handle Player Animations
func player_animations():
	if celebrating:
		return
	particle_trail.emitting = false
	footsteps.stream_paused = true

	if is_on_floor():
		if is_moving(): # Checks if player is moving
			animation.play("Run", 0.5)
			particle_trail.emitting = true
			footsteps.stream_paused = false
		else:
			animation.play("Idle", 0.5)
	elif not flipping:
		# Rising = jump pose, falling = fall pose
		var wanted = "Jump" if velocity.y > -2.0 else "Fall"
		if animation.assigned_animation != wanted:
			animation.play(wanted, 0.25)

# One-shot particle burst that stays in the world (local_coords off)
func _make_burst(mesh: Mesh, material: Material, amount: int, speed_min: float, speed_max: float,
		burst_gravity: Vector3, lifetime: float, height: float) -> CPUParticles3D:
	var burst := CPUParticles3D.new()
	burst.position = Vector3(0, height, 0)
	burst.emitting = false
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = amount
	burst.lifetime = lifetime
	burst.local_coords = false
	burst.mesh = mesh
	burst.material_override = material
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 85.0
	burst.initial_velocity_min = speed_min
	burst.initial_velocity_max = speed_max
	burst.gravity = burst_gravity
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.2
	add_child(burst)
	return burst
