class_name GroundedTransitionRule extends AnimationTransitionRule

var air_time: float = 0.0
var coyote_time: float = 0.15  # Small buffer for better feeling transitions

func should_transition() -> bool:
	var is_grounded = anim_component.parameters["grounded"]
	var is_falling = anim_component.parameters["falling"]
	var current = anim_component.current_state
	
	if !is_grounded:
		air_time += get_physics_process_delta_time()
	else:
		air_time = 0.0
	
	# Check if we need to transition based on current state and conditions
	return (is_falling and air_time > coyote_time and current != "fall") or \
		   (!is_grounded and current != "jump" and current != "fall") or \
		   (is_grounded and (current == "fall" or current == "jump"))

func get_target_state() -> String:
	var is_grounded = anim_component.parameters["grounded"]
	var is_falling = anim_component.parameters["falling"]
	
	if !is_grounded:
		if is_falling and air_time > coyote_time:
			return "fall"
		elif anim_component.current_state != "jump":
			return "fall"
	else:
		# Return to appropriate grounded state based on movement
		if anim_component.parameters["moving"]:
			return "walk" if !anim_component.parameters["sprinting"] else "sprint"
		return "idle"
	
	return anim_component.current_state
