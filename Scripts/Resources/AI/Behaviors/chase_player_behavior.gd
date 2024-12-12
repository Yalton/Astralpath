class_name ChasePlayerBehavior extends AIBehavior

@export var detection_range: float = 10.0
@export var attack_range: float = 2.0
@export var min_chase_distance: float = 1.0 # How close to get while chasing

var target: Node3D = null

func _init() -> void:
	name = "chase"
	#base_priority = 2.0

func get_states() -> Array[String]:
	return ["chase_run", "chase_walk", "chase_idle"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new(
			"attack", 
			func(): return target != null and \
				ai_component.navigation_component.is_close_to_target(target.global_position, attack_range),
			"Target in attack range, initiating attack"
		),
		BehaviorTransition.new(
			"patrol", 
			func(): return target == null,
			"Lost target completely, returning to patrol"
		),
		BehaviorTransition.new(
			"investigate", 
			func(): return target == null and ai_component.detection_component.heard_sound,
			"Lost target but detected sound, investigating"
		)
	]

#func evaluate_priority(_delta: float) -> float:
	#if target != null:
		#var distance = ai_component.navigation_component.distance_to_target()
		## Higher priority the closer we are to target
		#return base_priority * (1.0 + (detection_range - distance) / detection_range)
	#return 0.0

func enter() -> void:
	target = ai_component.detection_component.target
	if target:
		# Set navigation speed to entity's sprint speed
		var entity_speed = ai_component.entity.SPRINTING_SPEED
		ai_component.navigation_component.set_max_speed(entity_speed)
		ai_component.state_machine.set_state(ai_component.state_machine.states["chase_run"])
		ai_component.movement_component.set_movement_state(false, true, true) # walking=false, sprinting=true, moving=true

func exit() -> void:
	target = null
	ai_component.movement_component.set_movement_state(false, false, false)

func execute(delta: float) -> void:
	if target:
		# Update navigation target
		ai_component.navigation_component.set_target_position(target.global_position)
		
		var distance = ai_component.navigation_component.distance_to_target()
		
		# Adjust state based on distance
		if distance <= min_chase_distance:
			ai_component.state_machine.set_state(ai_component.state_machine.states["chase_idle"])
			ai_component.movement_component.set_movement_state(false, false, false)
		else:
			ai_component.state_machine.set_state(ai_component.state_machine.states["chase_run"])
			ai_component.movement_component.set_movement_state(false, true, true)

# Handle component signals
func on_target_detected(target: Node3D) -> void:
	target = target
	enter() # Reinitialize chase behavior

func on_target_lost() -> void:
	target = null
	# Will transition to patrol on next behavior check

func on_navigation_target_reached() -> void:
	# Maybe play an animation or adjust state
	if target:
		ai_component.state_machine.set_state(ai_component.state_machine.states["chase_idle"])

func on_movement_state_changed(state: Dictionary) -> void:
	if target:
		# Update animation state based on movement
		if state.is_moving:
			if state.is_sprinting:
				ai_component.state_machine.set_state(ai_component.state_machine.states["chase_run"])
			else:
				ai_component.state_machine.set_state(ai_component.state_machine.states["chase_walk"])
		else:
			ai_component.state_machine.set_state(ai_component.state_machine.states["chase_idle"])
