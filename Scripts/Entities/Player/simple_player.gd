extends CharacterBody3D
class_name SimplePlayer

@export var WALK_SPEED: float = 5.0
@export var RUN_SPEED: float = 8.0
@export var CROUCH_SPEED: float = 3.0
@export var JUMP_VELOCITY: float = 4.5
@export var MOUSE_SENSITIVITY: float = 0.05

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var is_idle: bool = false
var is_walking: bool = false
var is_running: bool = false
var is_jumping: bool = false
var has_jumped: bool = false
var is_sprinting: bool = false
var is_crouching: bool = false
var is_sliding: bool = false
var has_kicked: bool = false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Eyes/Camera

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _input(event):
	if event is InputEventMouseMotion:
		rotate_y(deg_to_rad(-event.relative.x * MOUSE_SENSITIVITY))
		head.rotate_x(deg_to_rad(-event.relative.y * MOUSE_SENSITIVITY))
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-89), deg_to_rad(89))

func _physics_process(delta):
	has_kicked = false
	# Add gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		# Reset vertical velocity when on floor
		velocity.y = 0

	if Input.is_action_just_pressed("player_kick"): 
		has_kicked = true

	# Handle Jump
	if Input.is_action_just_pressed("jump") and is_on_floor() and !is_crouching:
		velocity.y = JUMP_VELOCITY
		is_jumping = true
	elif is_on_floor():
		is_jumping = false

	# Handle Crouching
	if Input.is_action_pressed("crouch"):
		is_crouching = true
	elif !is_ceiling_above():
		is_crouching = false

	# Get the input direction and handle the movement
	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		var speed
		if is_crouching:
			speed = CROUCH_SPEED
		elif Input.is_action_pressed("sprint") and !is_crouching:
			speed = RUN_SPEED
		else:
			speed = WALK_SPEED
		
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		is_walking = speed == WALK_SPEED
		is_running = speed == RUN_SPEED
	else:
		# If no input, stop horizontal movement immediately
		velocity.x = 0
		velocity.z = 0
		is_walking = false
		is_running = false

	move_and_slide()
	
	# Print collision information
	#print_collision_info()

func is_ceiling_above() -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.UP * 2.0)
	var result = space_state.intersect_ray(query)
	return !result.is_empty()

# ... (rest of the existing functions remain unchanged)
func print_collision_info():
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		var collider_name = collider.name if collider else "Unknown"
		var collider_type = collider.get_class() if collider else "Unknown"
		
		print("Collision %d:" % i)
		print("  Collided with: %s (Type: %s)" % [collider_name, collider_type])
		print("  Collision point: %s" % collision.get_position())
		print("  Collision normal: %s" % collision.get_normal())
		
	## Debug output
	#print("Player State:")
	#print("Position:", global_position)
	#print("Velocity:", velocity)
	#print("Is on floor:", is_on_floor())
	#print("Is walking:", is_walking)
	#print("Is running:", is_running)
	#print("Is jumping:", is_jumping)
