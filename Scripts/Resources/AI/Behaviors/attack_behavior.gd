class_name AttackBehavior extends AIBehavior

# Define possible behaviors after completing an attack
enum PostAttackBehavior {
	RETURN_TO_CHASE,     # Return to chase behavior (continues timer/stamina)
	RETURN_TO_TIMED_CHASE, # Return to timed chase (continues timer/stamina)
	RETURN_TO_PATROL,    # Go back to patrol
	MAINTAIN_POSITION    # Stay in attack until target leaves range
}

@export_group("Attack Settings")
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 1.0
@export var attack_stall_movement_duration: float = 1
@export var max_rotation_attempts: int = 10
@export var post_attack_behavior: PostAttackBehavior = PostAttackBehavior.MAINTAIN_POSITION

var cooldown_timer: Timer
var current_target: Node3D
var current_rotation_attempts: int = 0
var can_attack: bool = true
var previous_chase_state: Dictionary = {}  # Store chase behavior state

func _init() -> void:
	name = "attack"
	#base_priority = 3.0

func initialize(component: AIComponent) -> void:
	super.initialize(component)
	setup_timer()

func setup_timer() -> void:
	cooldown_timer = Timer.new()
	cooldown_timer.one_shot = true
	cooldown_timer.wait_time = attack_cooldown
	ai_component.add_child(cooldown_timer)

func get_states() -> Array[String]:
	return ["attacking"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new(
			"chase", 
			func(): return should_return_to_chase(),
			"Target out of attack range, returning to chase"
		),
		BehaviorTransition.new(
			"timed_chase", 
			func(): return should_return_to_timed_chase(),
			"Returning to timed chase with preserved stamina state"
		),
		BehaviorTransition.new(
			"patrol", 
			func(): return should_return_to_patrol(),
			"Target lost or out of range, returning to patrol"
		),
	]

# Transition check methods for each post-attack behavior
func should_return_to_chase() -> bool:
	if post_attack_behavior != PostAttackBehavior.RETURN_TO_CHASE:
		return false
	# Use has_target() instead of direct target check
	return !is_target_in_range() or !ai_component.detection_component.has_target()

func should_return_to_timed_chase() -> bool:
	if post_attack_behavior != PostAttackBehavior.RETURN_TO_TIMED_CHASE:
		return false
	# Use has_target() instead of direct target check
	return !is_target_in_range() or !ai_component.detection_component.has_target()

func should_return_to_patrol() -> bool:
	if post_attack_behavior != PostAttackBehavior.RETURN_TO_PATROL:
		return false
	return !is_target_in_range() or !ai_component.detection_component.has_target()

func enter() -> void:
	current_target = ai_component.detection_component.target
	
	# Store the state of the TimedChaseBehavior if it exists
	var timed_chase = get_timed_chase_behavior()
	if timed_chase:
		previous_chase_state = {
			"timer_time_left": timed_chase.chase_timer.time_left,
			"current_stamina": timed_chase.current_stamina,
			"is_exhausted": timed_chase.is_exhausted
		}
	
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["attacking"]
	)
	ai_component.movement_component.set_movement_state(false, false, false)

func exit() -> void:
	if post_attack_behavior == PostAttackBehavior.RETURN_TO_TIMED_CHASE:
		restore_timed_chase_state()
	
	current_target = null
	current_rotation_attempts = 0
	if cooldown_timer:
		cooldown_timer.stop()

func get_timed_chase_behavior() -> TimedChaseBehavior:
	for behavior in ai_component.behaviors:
		if behavior is TimedChaseBehavior:
			return behavior
	return null

func restore_timed_chase_state() -> void:
	var timed_chase = get_timed_chase_behavior()
	if timed_chase and !previous_chase_state.is_empty():
		timed_chase.chase_timer.start(previous_chase_state["timer_time_left"])
		timed_chase.current_stamina = previous_chase_state["current_stamina"]
		timed_chase.is_exhausted = previous_chase_state["is_exhausted"]

func execute(delta: float) -> void:
	if !current_target:
		return
		
	if can_attack and cooldown_timer.is_stopped():
		if is_facing_target():
			perform_attack()
		else:
			rotate_to_face_target()

func is_target_in_range() -> bool:
	if !current_target:
		return false
	return ai_component.navigation_component.is_close_to_target(
		current_target.global_position, 
		attack_range
	)

func is_facing_target() -> bool:
	if !current_target:
		return false
	var to_target = (current_target.global_position - ai_component.entity.global_position).normalized()
	to_target.y = 0
	var forward = -ai_component.entity.global_transform.basis.z.normalized()
	forward.y = 0
	return forward.dot(to_target) > 0.99

func rotate_to_face_target() -> void:
	if !current_target:
		return
		
	current_rotation_attempts += 1
	if current_rotation_attempts >= max_rotation_attempts:
		perform_attack()  # Force attack after too many rotation attempts
		return
		
	var direction = (current_target.global_position - ai_component.entity.global_position).normalized()
	ai_component.movement_component.rotate_to_face(direction)

func perform_attack() -> void:
	if !can_attack or !cooldown_timer.is_stopped():
		return
		
	can_attack = false
	current_rotation_attempts = 0
	
	# Pause movement for the duration of the attack animation
	ai_component.movement_component.pause_movement(1.0)  # Adjust duration to match animation
	
	cooldown_timer.start()
	
	# Wait for attack animation and movement pause to finish
	await ai_component.movement_component.movement_paused_signal
	if ai_component.current_behavior == self:  # Check if we're still in attack behavior
		can_attack = true

#func evaluate_priority(delta: float) -> float:
	#var base = super.evaluate_priority(delta)
	#if current_target and is_target_in_range():
		#return base * 2.0
	#return 0.0

func on_target_detected(target: Node3D) -> void:
	current_target = target

func on_target_lost() -> void:
	current_target = null
