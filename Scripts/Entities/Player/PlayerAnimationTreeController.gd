extends AnimationTree

@export var player: CharacterBody3D
@export var blend_speed: float = 5.0
@export var enable_logging: bool = true  # Easy switch to enable/disable logging



var current_ground_blend_position: Vector2 = Vector2.ZERO
var current_crouch_blend_position: float = 0.0
var current_air_blend: float = 0.0
var current_stance: String = "standing"
var current_standing_state: String = "idle"


# Local variables for animation states
var is_grounded: bool = true
var is_idle: bool = true
var is_walking: bool = false
var is_sprinting: bool = false
var is_crouching: bool = false
var is_sliding: bool = false
var in_water: bool = false
var is_swimming: bool = false 
var has_kicked: bool = false
var is_holding_item: bool = false
var is_interacting_with_ui: bool = false

var log_counter: int = 0  # New variable to count log calls


func _ready():
	player.animation_state_changed.connect(_on_animation_state_changed)
	self.active = true


func _on_animation_state_changed(animation_state: Dictionary):
	update_local_variables(animation_state)
	update_animation_state()
	log_animation_state(animation_state)

func update_local_variables(animation_state: Dictionary):
	is_grounded = animation_state["is_grounded"]
	is_idle = animation_state["is_idle"]
	is_walking = animation_state["is_walking"]
	is_sprinting = animation_state["is_sprinting"]
	is_crouching = animation_state["is_crouching"]
	is_sliding = animation_state["is_sliding"]
	in_water = animation_state["in_water"]
	is_swimming = animation_state["is_swimming"]
	has_kicked = animation_state["has_kicked"]
	is_holding_item = animation_state["is_holding_item"]
	is_interacting_with_ui = animation_state["is_interacting_with_ui"]

#func update_animation_state():
	#var delta = get_process_delta_time()
#
	#set("parameters/LowUpBodBlend/blend_amount", 1.0 if is_holding_item or is_interacting_with_ui else 0.0)
#
	## Update water transition
	#var water_state = "in_water" if in_water else "not_in_water"
	#set("parameters/Movement/water_transition/transition_request", water_state)
#
  ## Update swimming/treading water state
	#var swim_tread_state = "swimming" if is_swimming else "tread_water"
	#set("parameters/Movement/SwimmingBlendTree/swim_tread_trans/transition_request", swim_tread_state)
#
  ## Gradual blending for air state (half speed)
	#var target_air_blend = 0.95 if not is_grounded else 0.0
	#current_air_blend = move_toward(current_air_blend, target_air_blend, blend_speed * 0.5 * delta)
	#set("parameters/Movement/GroundAirBlend/blend_amount", current_air_blend)
#
	#if not in_water:
		#update_ground_movement(delta)
	#else:
		#update_water_movement(delta)
#
	#update_kick_state()

func update_animation_state():
	var delta = get_process_delta_time()

	# Set the upper body blend for UI interaction or holding item
	set("parameters/LowUpBodBlend/blend_amount", 1.0 if is_holding_item or is_interacting_with_ui else 0.0)

	# Update UI interaction state
	if is_interacting_with_ui:
		set("parameters/UpperBody/upper_body_rootrans/transition_request", "ui_interact")
	#else:
		#set("parameters/UpperBody/upper_body_rootrans/transition_request", "idle")  # or whatever your default state is

	# Handle UI click animation
	if is_interacting_with_ui and Input.is_action_just_pressed("action_primary"):  # Assuming "action_primary" is your left-click action
		set("parameters/UpperBody/ui_interact_tree/ClickOnUI/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

	# Rest of your existing update_animation_state() code...
	# Update water transition
	var water_state = "in_water" if in_water else "not_in_water"
	set("parameters/Movement/water_transition/transition_request", water_state)

	# Update swimming/treading water state
	var swim_tread_state = "swimming" if is_swimming else "tread_water"
	set("parameters/Movement/SwimmingBlendTree/swim_tread_trans/transition_request", swim_tread_state)

	# Gradual blending for air state (half speed)
	var target_air_blend = 0.95 if not is_grounded else 0.0
	current_air_blend = move_toward(current_air_blend, target_air_blend, blend_speed * 0.5 * delta)
	set("parameters/Movement/GroundAirBlend/blend_amount", current_air_blend)

	if not in_water:
		update_ground_movement(delta)
	else:
		update_water_movement(delta)

	update_kick_state()


func update_ground_movement(delta: float):
	update_stance()
	update_standing_state()
	update_blend_spaces(delta)

func update_water_movement(delta: float):
	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var water_blend = Vector2(input_dir.x, -input_dir.y)  # Invert Y axis
	set("parameters/Movement/SwimmingBlendTree/SwimmingBlendSpace/blend_position", water_blend)


func update_crouch_state():
	var crouch_walking_state = "walking" if is_walking else "not_walking"
	set("parameters/Movement/Ground/CrouchBlendTree/Transition/transition_request", crouch_walking_state)

	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var crouch_blend_position = Vector2.ZERO

	if input_dir.length() > 0.1:
		if abs(input_dir.x) > abs(input_dir.y):
			# Prioritize left/right movement
			crouch_blend_position = Vector2(-sign(input_dir.x), 0)
		else:
			# Prioritize forward/backward movement
			crouch_blend_position = Vector2(0, -sign(input_dir.y))
	
	set("parameters/Movement/Ground/CrouchBlendTree/CrouchBlendSpace/blend_position", crouch_blend_position)


func update_stance():
	var new_stance = "standing"
	if is_sliding:
		new_stance = "sliding"
	elif is_crouching:
		new_stance = "crouching"
	
	if new_stance != current_stance:
		set("parameters/Movement/Ground/Stance/transition_request", new_stance)
		current_stance = new_stance

func update_standing_state():
	var new_standing_state = "sprinting" if is_sprinting else "walking" if is_walking else "idle"
	if new_standing_state != current_standing_state:
		set("parameters/Movement/Ground/Standing/StandingTransitions/transition_request", new_standing_state)
		current_standing_state = new_standing_state

func update_blend_spaces(delta: float):
	var target_blend_position = calculate_blend_position()

	if is_crouching:
		var crouch_walking_state = "walking" if is_walking else "not_walking"
		set("parameters/Movement/Ground/CrouchBlendTree/Transition/transition_request", crouch_walking_state)
		
		current_ground_blend_position = current_ground_blend_position.move_toward(target_blend_position, blend_speed * delta)
		set("parameters/Movement/Ground/CrouchBlendTree/CrouchBlendSpace/blend_position", current_ground_blend_position)
	elif is_sprinting:
		current_ground_blend_position = current_ground_blend_position.move_toward(target_blend_position, blend_speed * delta)
		set("parameters/Movement/Ground/Standing/SprintingBlendSpace/blend_position", current_ground_blend_position)
	elif is_walking:
		current_ground_blend_position = current_ground_blend_position.move_toward(target_blend_position, blend_speed * delta)
		set("parameters/Movement/Ground/Standing/WalkingBlendSpace/blend_position", current_ground_blend_position)
	else:  # idle
		current_ground_blend_position = current_ground_blend_position.move_toward(Vector2.ZERO, blend_speed * delta)
		set("parameters/Movement/Ground/Standing/WalkingBlendSpace/blend_position", current_ground_blend_position)
		set("parameters/Movement/Ground/Standing/SprintingBlendSpace/blend_position", current_ground_blend_position)

	# Always update crouch blend position to ensure smooth transitions
	if !is_crouching:
		current_crouch_blend_position = move_toward(current_crouch_blend_position, 0, blend_speed  * delta)
		set("parameters/Movement/Ground/CrouchingBlendspace/blend_position", current_crouch_blend_position)

func calculate_blend_position() -> Vector2:
	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var forward_amount = -input_dir.y  # Invert Y axis
	var right_amount = input_dir.x
	
	if is_sprinting or is_crouching:
		var scaled_right_amount = sign(right_amount) * pow(abs(right_amount), 0.5)
		var scaled_forward_amount = 1.0 - abs(scaled_right_amount)
		return Vector2(scaled_right_amount, scaled_forward_amount)
	#elif is_crouching:
		#return Vector2(0, forward_amount)  # Full range: -1 to 1
	elif is_walking:
		return Vector2(right_amount, forward_amount)
	else: 
		return Vector2.ZERO


func update_kick_state():
	#print("update_kick_state called. has_kicked:", has_kicked)  # Debug print
	if has_kicked:
		#print("Requesting kick animation at:", Time.get_ticks_msec())  # Debug print
		set("parameters/Movement/KickOneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		# Reset has_kicked immediately after requesting the animation
		has_kicked = false
		#print("has_kicked reset to false")  # Debug print

func _process(delta: float):
	update_animation_state()
	

# Logging functions
func log_animation_state(animation_state: Dictionary):
	log_counter += 1
	if log_counter % 10 != 0:  # Only log every 10th call
		return

	if log_counter >= 1000000:  # Reset counter after a million calls to prevent potential overflow
		log_counter = 0
	
	if not enable_logging:
		return

	print("\n-------- Animation State Log --------")
	log_received_state(animation_state)
	log_updated_variables()
	log_current_animation_states()
	log_swimming_state()
	print("--------------------------------------\n")

	if is_sprinting:
		log_sprint_blend_position()
	elif is_crouching:
		log_crouch_blend_position()

func log_received_state(animation_state: Dictionary):
	print("Received Animation State:")
	for key in animation_state:
		print("  %s: %s" % [key, str(animation_state[key])])

func log_updated_variables():
	print("Updated Local Variables:")
	print("  is_grounded: %s" % is_grounded)
	print("  is_idle: %s" % is_idle)
	print("  is_walking: %s" % is_walking)
	print("  is_sprinting: %s" % is_sprinting)
	print("  is_holding_item: %s" % is_holding_item)
	print("  is_interacting_with_ui: %s" % is_interacting_with_ui)


		
func log_current_animation_states():
	print("Current Animation States After Update:")
	print("  Current Stance: %s" % current_stance)
	print("  Current Standing State: %s" % current_standing_state)
	print("  Ground Blend Position: %s" % current_ground_blend_position)

func log_sprint_blend_position():
	var sprint_blend_position = get("parameters/Movement/Ground/Standing/SprintingBlendSpace/blend_position")
	print("\nSprint Blend Position Debug:")
	print("  Target Blend Position: %s" % calculate_blend_position())
	print("  Current Ground Blend Position: %s" % current_ground_blend_position)
	print("  Actual Sprint Blend Position: %s" % sprint_blend_position)

	if sprint_blend_position.x > 0:
		print("Sprinting Right")
	elif sprint_blend_position.x < 0:
		print("Sprinting Left")
	else:
		print("Sprinting Forward")
	print("  X amount: %s" % sprint_blend_position.x)
	print("  Y amount: %s" % sprint_blend_position.y)

func log_crouch_blend_position():
	var crouch_blend_position = get("parameters/Movement/Ground/CrouchBlendTree/CrouchBlendSpace/blend_position")
	var crouch_state = get("parameters/Movement/Ground/CrouchBlendTree/Transition/current_state")
	print("\nCrouch Blend Position Debug:")
	print("  Crouch Blend Position: %s" % crouch_blend_position)
	print("  Crouch State: %s" % crouch_state)

	if crouch_blend_position.x < 0:
		print("Crouching Left")
	elif crouch_blend_position.x > 0:
		print("Crouching Right")
	elif crouch_blend_position.y < 0:
		print("Crouching Backward")
	elif crouch_blend_position.y > 0:
		print("Crouching Forward")
	else:
		print("Crouching Idle")


func log_swimming_state():
	print("  Is Swimming: %s" % is_swimming)
	print("  Swimming State: %s" % get("parameters/Movement/swimming_transition/current_state"))

#func add_row(key: String, value) -> String:
	#var color = "[color=green]" if value else "[color=red]"
	#if value is Vector2:
		#color = "[color=yellow]"
	#return "[cell]" + key + "[/cell][cell]" + color + str(value) + "[/color][/cell]"
