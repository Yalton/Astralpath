class_name MovementTransitionRule extends AnimationTransitionRule

func should_transition() -> bool:
	var is_moving = anim_component.parameters["moving"]
	var is_sprinting = anim_component.parameters["sprinting"]
	var current = anim_component.current_state
	
	return (is_moving and current == "idle") or \
		   (is_sprinting and current == "walk") or \
		   (!is_moving and (current == "walk" or current == "sprint"))

func get_target_state() -> String:
	if !anim_component.parameters["moving"]:
		return "idle"
	elif anim_component.parameters["sprinting"]:
		return "sprint"
	else:
		return "walk"
