# DeerAnimationTree.gd
class_name DeerAnimationTree extends AnimationTree

@export var deer: Deer

func _ready() -> void:
	if deer:
		deer.animation_state_changed.connect(_on_animation_state_changed)
	else:
		# Try to find Deer parent if not explicitly set
		var parent = get_parent()
		while parent:
			if parent is Deer:
				deer = parent
				deer.animation_state_changed.connect(_on_animation_state_changed)
				break
			parent = parent.get_parent()
		
		if !deer:
			push_warning("DeerAnimationTree: No Deer found!")

func _on_animation_state_changed(state: Dictionary) -> void:
	# Handle movement animations
	if state.is_fleeing:
		set("parameters/Transition/transition_request", "run")
	elif state.is_patrolling and state.is_moving:
		set("parameters/Transition/transition_request", "walk")
	else:
		set("parameters/Transition/transition_request", "idle")
	
	# Optionally handle alert state transition if needed
	if state.is_alert:
		# You could trigger a one-shot alert animation here if desired
		pass
