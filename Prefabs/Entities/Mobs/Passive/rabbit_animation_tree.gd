# RabbitAnimationTree.gd
class_name RabbitAnimationTree extends AnimationTree

@export var rabbit: Rabbit

func _ready() -> void:
	if rabbit:
		rabbit.animation_state_changed.connect(_on_animation_state_changed)
	else:
		# Try to find Rabbit parent if not explicitly set
		var parent = get_parent()
		while parent:
			if parent is Rabbit:
				rabbit = parent
				rabbit.animation_state_changed.connect(_on_animation_state_changed)
				break
			parent = parent.get_parent()
		
		if !rabbit:
			push_warning("RabbitAnimationTree: No Rabbit found!")

func _on_animation_state_changed(state: Dictionary) -> void:
	# Handle movement animations
	if state.is_fleeing:
		set("parameters/MovementTransition/transition_request", "run")
	elif state.is_patrolling and state.is_moving:
		set("parameters/MovementTransition/transition_request", "walk")
	else:
		set("parameters/MovementTransition/transition_request", "idle")
	
	# Optionally handle alert state transition if needed
	if state.is_alert:
		# You could trigger a one-shot alert animation here if desired
		pass
