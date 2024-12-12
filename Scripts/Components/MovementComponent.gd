class_name MovementComponent
extends Node

signal movement_state_changed(state: Dictionary)
signal movement_paused_signal
signal movement_resumed_signal

@export var rotation_speed: float = 1.5

var parent: AbstractNPC


var gravity: float = 9.8

var current_speed: float = 0
var is_walking: bool = false
var is_sprinting: bool = false
var is_moving: bool = false
var movement_paused: bool = false
var movement_pause_timer: Timer

func _ready():
	parent = get_parent()
	if not parent:
		push_error("MovementComponent must be a child of a GameEntity")
	gravity = parent.gravity

	# Setup pause timer
	movement_pause_timer = Timer.new()
	movement_pause_timer.one_shot = true
	movement_pause_timer.timeout.connect(_on_movement_pause_timeout)
	add_child(movement_pause_timer)

func move_towards_target(navigation_agent, target_position: Vector3, delta: float, _should_roate: bool = true) -> void:
	#print("Movement Component move_towards_target...")
	if movement_paused: 
		parent.velocity.x = 0
		parent.velocity.z = 0
	if not navigation_agent.is_navigation_finished() and parent.is_on_floor() and is_moving:
		var direction = (target_position - parent.global_position).normalized()
		var new_velocity = direction * current_speed
		parent.velocity.x = new_velocity.x
		parent.velocity.z = new_velocity.z
		if _should_roate: 
			rotate_to_face(direction)
	else:
		parent.velocity.x = 0
		parent.velocity.z = 0
	pass
	#parent.velocity.y -= gravity * delta
	#parent.move_and_slide()
	
func rotate_to_face(target_direction: Vector3) -> bool:
	var current_direction = parent.global_transform.basis.z
	target_direction = target_direction.normalized()
	target_direction.y = 0 # Ensure we're only rotating on the y-axis

	var rotation_axis = current_direction.cross(target_direction)
	var dot_product = current_direction.dot(target_direction)

	var angle = atan2(rotation_axis.length(), dot_product)
	
	if rotation_axis.length() > 0.001: # Avoid division by zero
		rotation_axis = rotation_axis.normalized()
		parent.rotate(rotation_axis, angle * rotation_speed * get_physics_process_delta_time())
	
	return true

func process_water_movement(delta: float, water_surface_y: float, float_force: float, water_drag: float) -> void:
	var water_depth = water_surface_y - parent.global_position.y
	
	if water_depth > 0:
		parent.velocity.y += float_force * delta
	
	parent.velocity *= (1.0 - water_drag * delta)
	parent.velocity.y -= gravity * delta * 0.3

func set_movement_state(walking: bool, sprinting: bool, moving: bool) -> void:
	var old_walking = is_walking
	var old_sprinting = is_sprinting
	var old_moving = is_moving
	
	is_walking = walking
	is_sprinting = sprinting
	is_moving = moving
	current_speed = parent.SPRINTING_SPEED if is_sprinting else parent.WALKING_SPEED
	
	# Only emit if there was a change
	if old_walking != walking or old_sprinting != sprinting or old_moving != moving:
		emit_signal("movement_state_changed", {
			"is_walking": is_walking,
			"is_sprinting": is_sprinting,
			"is_moving": is_moving,
			"current_speed": current_speed
		})

func pause_movement(duration: float) -> void:
	#if !movement_paused:
	movement_paused = true
	is_moving = false
	# Immediately stop movement
	parent.velocity.x = 0
	parent.velocity.z = 0
	#movement_pause_timer.start(duration)
	print("[Movement Component] Pausing movement for ", duration, " seconds")
	emit_signal("movement_paused_signal")

func resume_movement() -> void:
	if movement_paused:
		movement_paused = false
		#movement_pause_timer.stop()
		emit_signal("movement_resumed_signal")


func _on_movement_pause_timeout() -> void:
	resume_movement()
	
func update_current_speed() -> void:
	if parent.is_sprinting:
		current_speed = parent.SPRINTING_SPEED
	elif parent.is_walking:
		current_speed = parent.WALKING_SPEED
	else:
		current_speed = 0.0
	
	# Apply weight multiplier
	current_speed *= parent.weight_speed_multiplier()
