extends AnimationTree

@export var player: CharacterBody3D  # Reference to the player node
@export var blend_speed: float = 5.0  # Speed of blending between states
@export var landing_duration: float = 0.3  # Duration of landing animation

var current_blend_position: Vector2 = Vector2(-1, 0)  # Start at Idle position
var current_air_state: String = "grounded"
var landing_timer: float = 0.0
var current_crouch_state: String = "un_crouch"

"parameters/LowUpBodBlend/blend_amount"
"parameters/Movement/Air/AirState/current_state"
"parameters/Movement/Air/AirState/transition_request"
"parameters/Movement/Ground/CrouchingBlendspace/blend_position"
"parameters/Movement/Ground/Stance/current_state"
"parameters/Movement/Ground/Stance/transition_request"
"parameters/Movement/Ground/Standing/SprintingBlendSpace/blend_position"
"parameters/Movement/Ground/Standing/StandingTransitions/transition_request"
"parameters/Movement/Ground/Standing/WalkingBlendSpace/blend_position"
"parameters/Movement/GroundAirBlend/blend_amount"
"parameters/Movement/KickOneshot/request"
"parameters/Movement/Transition/transition_request"


# Local variables for animation states
var is_grounded: bool = false
var is_idle: bool = false
var is_walking: bool = false
var is_sprinting: bool = false
var is_jumping: bool = false
var is_falling: bool = false
var is_crouching: bool = false
var is_sliding: bool = false
var has_kicked: bool = false
var is_holding_item: bool = false

func _ready():
	player.animation_state_changed.connect(_on_animation_state_changed)

func _on_animation_state_changed(animation_state: Dictionary):
	# Update local variables
	is_grounded = animation_state["is_grounded"]
	is_idle = animation_state["is_idle"]
	is_walking = animation_state["is_walking"]
	is_sprinting = animation_state["is_sprinting"]
	is_jumping = animation_state["is_jumping"]
	is_falling = animation_state["is_falling"]
	is_crouching = animation_state["is_crouching"]
	is_sliding = animation_state["is_sliding"]
	has_kicked = animation_state["has_kicked"]
	is_holding_item = animation_state["is_holding_item"]

	update_animation_state()
	#print_animation_parameters()

func update_animation_state():
	# Main state machine
	set("parameters/MainStateMachine/conditions/no_item_equipped", !is_holding_item)

	# Force transition to grounded if the player is on the ground
	if is_grounded and current_air_state != "grounded":
		transition_to_ground()
		print("Forced transition to ground")
		return


	# Air Movement Logic
	var just_jumped = is_jumping and current_air_state == "grounded"
	var just_landed = is_grounded and current_air_state != "grounded"

	if just_jumped:
		transition_to_air("jump")
	elif is_jumping and current_air_state == "jump":
		transition_to_air("in_air")
	elif just_landed:
		start_landing()
	elif is_grounded and current_air_state == "landing":
		update_landing(get_process_delta_time())
	elif is_grounded and current_air_state != "grounded":
		transition_to_ground()

	# Update ground movement
	if current_air_state == "grounded":
		update_ground_movement(get_process_delta_time())

	# Update crouching
	update_crouching()

	
	# Set other conditions
	set("parameters/MainStateMachine/NoItem/conditions/has_kicked", has_kicked)
	set("parameters/MainStateMachine/NoItem/conditions/sliding", is_sliding)
	set("parameters/MainStateMachine/NoItem/conditions/not_sliding", !is_sliding)
	if is_sliding: 
		set("parameters/MainStateMachine/NoItem/SlideBlendTree/Transition/transition_request", "sliding")
	else: 
		set("parameters/MainStateMachine/NoItem/SlideBlendTree/Transition/transition_request", "slide_getup")

func transition_to_air(state: String):
	set("parameters/MainStateMachine/NoItem/conditions/in_air", true)
	set("parameters/MainStateMachine/NoItem/conditions/grounded", false)
	set("parameters/MainStateMachine/NoItem/InAirBlendTree/Transition/transition_request", state)
	current_air_state = state
	print("Transitioning to air state: ", state)  # Debug print

func start_landing():
	set("parameters/MainStateMachine/NoItem/InAirBlendTree/Transition/transition_request", "landing")
	current_air_state = "landing"
	landing_timer = landing_duration
	print("Starting landing")
	# Immediately transition to ground after starting the landing animation
	transition_to_ground()

func update_landing(delta):
	landing_timer -= delta
	if landing_timer <= 0:
		transition_to_ground()

func transition_to_ground():
	set("parameters/MainStateMachine/NoItem/conditions/in_air", false)
	set("parameters/MainStateMachine/NoItem/conditions/grounded", true)
	current_air_state = "grounded"
	print("Transitioned to ground")

func update_ground_movement(delta: float):
	var target_blend_position: Vector2
	if is_idle:
		target_blend_position = Vector2(-1, 0)
	elif is_sprinting:
		target_blend_position = Vector2(0, -1)
	elif is_walking:
		target_blend_position = Vector2(0, 1)
	else:
		# This shouldn't happen, but just in case
		target_blend_position = Vector2(-1, 0)

	current_blend_position = current_blend_position.move_toward(target_blend_position, delta * blend_speed)
	set("parameters/MainStateMachine/NoItem/GroundMovement/StandingMovement/blend_position", current_blend_position)

func update_crouching():
	set("parameters/MainStateMachine/NoItem/GroundMovement/conditions/is_crouched", is_crouching)
	set("parameters/MainStateMachine/NoItem/GroundMovement/conditions/un_crouched", !is_crouching)

	var is_moving = is_walking or is_sprinting
	if is_crouching:
		if is_moving and current_crouch_state != "crouch_walk":
			transition_to_crouch_state("crouch_walk")
		elif !is_moving and current_crouch_state != "crouch":
			transition_to_crouch_state("crouch")
	else:
		transition_to_crouch_state("un_crouch")

func transition_to_crouch_state(state: String):
	set("parameters/MainStateMachine/NoItem/GroundMovement/CrouchBlendTree/CrouchTransitions/transition_request", state)
	current_crouch_state = state


func print_animation_parameters():
	var table = "[table=2]"
	table += "[cell][b]Parameter[/b][/cell][cell][b]Value[/b][/cell]"
	
	table += add_parameter_row("parameters/MainStateMachine/conditions/no_item_equipped")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/conditions/grounded")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/conditions/has_kicked")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/conditions/in_air")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/conditions/not_sliding")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/conditions/sliding")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/GroundMovement/conditions/is_crouched")
	table += add_parameter_row("parameters/MainStateMachine/NoItem/GroundMovement/conditions/is_crouched")
	var air_state = get("parameters/MainStateMachine/NoItem/InAirBlendTree/Transition/un_crouched")
	
	table += "[cell]Current Air State[/cell][cell]" + str(current_air_state) + " (" + str(air_state) + ")[/cell]"
	
	var blend_pos = get("parameters/MainStateMachine/NoItem/GroundMovement/StandingMovement/blend_position")
	table += "[cell]Standing Movement Blend Position[/cell][cell]" + str(blend_pos) + "[/cell]"
	
	table += "[/table]"
	print_rich("\n[center][b]Animation tree Update[/b][/center]\n" + table)

func add_parameter_row(parameter: String) -> String:
	var value = get(parameter)
	var color = "[color=green]" if value else "[color=red]"
	return "[cell]" + parameter + "[/cell][cell]" + color + str(value) + "[/color][/cell]"



#func update_animation_state(delta):
	## Main state machine
	#set("parameters/MainStateMachine/conditions/no_item_equipped", true)
#
	## Ground and Air Movement
	#var is_grounded = player.is_on_floor()
	#var is_idle = player.velocity.length() < 0.1
	#var is_running = player.velocity.length() > 6.5
#
	## Air Movement Logic
	#var just_jumped = player.is_jumping and was_grounded
	#var just_landed = is_grounded and not was_grounded
#
	#if just_jumped:
		#transition_to_air("jump")
	#elif not is_grounded and current_air_state == "jump":
		#transition_to_air("in_air")
	#elif just_landed:
		#start_landing()
	#elif is_grounded and current_air_state == "landing":
		#update_landing(delta)
	#elif is_grounded and current_air_state != "grounded":
		#transition_to_ground()
#
	## Update ground movement
	#if current_air_state == "grounded":
		#update_ground_movement(is_idle, is_running, delta)
#
	## Set other conditions
	#set("parameters/MainStateMachine/NoItem/conditions/has_kicked", player.has_kicked)
	#set("parameters/MainStateMachine/NoItem/conditions/sliding", player.is_sliding)
	#set("parameters/MainStateMachine/NoItem/conditions/not_sliding", !player.is_sliding)
#
	## Update was_grounded for next frame
	#was_grounded = is_grounded
	
