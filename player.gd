extends CharacterBody3D

const WALK_SPEED = 8.0
const SPRINT_SPEED = 14.0
const JUMP_VELOCITY = 4.5

const MOUSE_SENSITIVITY = 0.2

const NORMAL_FOV = 75.0
const SPRINT_FOV = 90.0
const FOV_LERP_SPEED = 10.0

const NORMAL_HEAD_HEIGHT = 1.6
const SLIDE_HEAD_HEIGHT = 0.9

const SLIDE_FRICTION = 10.0
const MIN_SLIDE_SPEED = 3.0

const HEAD_LERP_SPEED = 10.0

const WALL_RUN_SPEED = 12.0
const WALL_JUMP_FORCE = 10.0

var current_speed = WALK_SPEED

var sliding = false
var wall_running = false

var slide_velocity = Vector3.ZERO

var target_head_height = NORMAL_HEAD_HEIGHT
var target_tilt = 0.0

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var spawn_position = Vector3.ZERO

@onready var head = $Head
@onready var camera = $Head/Camera3D

@onready var wall_left = $WallLeft
@onready var wall_right = $WallRight

func _ready():

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	spawn_position = global_position

func _input(event):

	if event is InputEventMouseMotion:

		rotate_y(deg_to_rad(-event.relative.x * MOUSE_SENSITIVITY))

		head.rotate_x(deg_to_rad(-event.relative.y * MOUSE_SENSITIVITY))

		head.rotation.x = clamp(
			head.rotation.x,
			deg_to_rad(-90),
			deg_to_rad(90)
		)

func _physics_process(delta):

	# WALL RUN
	wall_running = false

	if not is_on_floor():

		if wall_left.is_colliding() or wall_right.is_colliding():

			wall_running = true

			# GRIPPY SHOES 😭
			velocity.y = 1

			var wall_direction = -transform.basis.z

			velocity.x = wall_direction.x * WALL_RUN_SPEED
			velocity.z = wall_direction.z * WALL_RUN_SPEED

	# NORMAL GRAVITY
	if not is_on_floor() and not wall_running:
		velocity.y -= gravity * delta

	# JUMP
	if Input.is_action_just_pressed("jump"):

		# NORMAL JUMP
		if is_on_floor() and not sliding:
			velocity.y = JUMP_VELOCITY

		# WALL JUMP
		elif wall_running:

			velocity.y = JUMP_VELOCITY

			if wall_left.is_colliding():
				velocity.x += WALL_JUMP_FORCE

			if wall_right.is_colliding():
				velocity.x -= WALL_JUMP_FORCE

	# FOV
	if Input.is_action_pressed("sprint") and not sliding:
		camera.fov = lerp(
			camera.fov,
			SPRINT_FOV,
			delta * FOV_LERP_SPEED
		)
	else:
		camera.fov = lerp(
			camera.fov,
			NORMAL_FOV,
			delta * FOV_LERP_SPEED
		)

	# START SLIDE
	if Input.is_action_just_pressed("slide") and is_on_floor():

		sliding = true

		slide_velocity = -transform.basis.z * (velocity.length() + 10)

	# STOP SLIDE
	if Input.is_action_just_released("slide"):

		sliding = false

	# SMOOTH HEAD MOVEMENT
	if sliding:
		target_head_height = SLIDE_HEAD_HEIGHT
	else:
		target_head_height = NORMAL_HEAD_HEIGHT

	head.position.y = lerp(
		head.position.y,
		target_head_height,
		delta * HEAD_LERP_SPEED
	)

	# WALLRUN CAMERA TILT
	if wall_running:

		if wall_left.is_colliding():
			target_tilt = 25.0

		elif wall_right.is_colliding():
			target_tilt = -25.0

	else:
		target_tilt = 0.0

	camera.rotation.z = lerp(
		camera.rotation.z,
		deg_to_rad(target_tilt),
		delta * 10.0
	)

	# SLIDE MOVEMENT
	if sliding:

		slide_velocity = slide_velocity.move_toward(
			Vector3.ZERO,
			SLIDE_FRICTION * delta
		)

		velocity.x = slide_velocity.x
		velocity.z = slide_velocity.z

		# AUTO STOP IF TOO SLOW
		if slide_velocity.length() < MIN_SLIDE_SPEED:
			velocity.x = 0
			velocity.z = 0

	# NORMAL MOVEMENT
	elif not wall_running:

		if Input.is_action_pressed("sprint"):
			current_speed = SPRINT_SPEED
		else:
			current_speed = WALK_SPEED

		var input_dir = Input.get_vector(
			"left",
			"right",
			"forward",
			"back"
		)

		var direction = (
			transform.basis *
			Vector3(input_dir.x, 0, input_dir.y)
		).normalized()

		if direction:
			velocity.x = direction.x * current_speed
			velocity.z = direction.z * current_speed
		else:
			velocity.x = move_toward(
				velocity.x,
				0,
				current_speed
			)

			velocity.z = move_toward(
				velocity.z,
				0,
				current_speed
			)

	# VOID RESET
	if global_position.y < -20:

		global_position = spawn_position

		velocity = Vector3.ZERO

	move_and_slide()
