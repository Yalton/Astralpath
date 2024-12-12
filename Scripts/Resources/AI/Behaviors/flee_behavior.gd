class_name FleeBehavior extends AIBehavior

@export_group("Flee Settings")
@export var flee_radius: float = 20.0  # Distance to maintain from threat
@export var update_path_interval: float = 0.5  # How often to update escape path

var threat: Node3D = null
var path_update_timer: float = 0.0

func _init() -> void:
	name = "flee"
	#base_priority = 2.0

func get_states() -> Array[String]:
	return ["flee_run"]

func setup_transitions() -> void:
	transitions = [
	BehaviorTransition.new(
		   "patrol", 
		   func(): return is_safe_distance(),
		   "Reached safe distance (" + str(flee_radius) + "m) from threat, returning to patrol"
	   ),
	   BehaviorTransition.new(
		   "idle", 
		   func(): return !threat,
		   "Threat no longer detected, returning to idle state"
	   )
   ]

func enter() -> void:
	threat = ai_component.detection_component.target
	if threat:
		ai_component.state_machine.set_state(
			ai_component.state_machine.states["flee_run"]
		)
		# Use entity's sprint speed for fleeing
		ai_component.navigation_component.set_max_speed(ai_component.entity.SPRINTING_SPEED)
		ai_component.movement_component.set_movement_state(false, true, true)
		update_flee_path()

func exit() -> void:
	threat = null
	ai_component.movement_component.set_movement_state(false, false, false)

func execute(delta: float) -> void:
	if !threat:
		return
		
	path_update_timer += delta
	if path_update_timer >= update_path_interval:
		path_update_timer = 0.0
		update_flee_path()

func update_flee_path() -> void:
	if !threat:
		return
		
	# Calculate flee direction (opposite of threat direction)
	var flee_direction = (ai_component.entity.global_position - 
		threat.global_position).normalized()
	
	# Set flee target point
	var flee_target = ai_component.entity.global_position + (flee_direction * flee_radius)
	ai_component.navigation_component.set_target_position(flee_target)

func is_safe_distance() -> bool:
	if !threat:
		return true
	return ai_component.entity.global_position.distance_to(
		threat.global_position
	) > flee_radius

#func evaluate_priority(delta: float) -> float:
	#var base = super.evaluate_priority(delta)
	#if threat and !is_safe_distance():
		#return base * 2.0
	#return 0.0

func on_target_detected(target: Node3D) -> void:
	threat = target
	path_update_timer = update_path_interval  # Force immediate path update

func on_target_lost() -> void:
	threat = null
