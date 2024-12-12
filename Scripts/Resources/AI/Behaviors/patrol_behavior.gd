# Patrol behavior with complete implementation
class_name PatrolBehavior extends AIBehavior

@export var patrol_range: float = 10.0
@export var patrol_speed: float = 3.0
@export var min_patrol_distance: float = 2.0

var current_patrol_point: Vector3
var patrol_timer: Timer

func _init() -> void:
	name = "patrol"
	#base_priority = 1.0

func initialize(component: AIComponent) -> void:
	super.initialize(component)
	setup_patrol_timer()

func setup_patrol_timer() -> void:
	patrol_timer = Timer.new()
	patrol_timer.one_shot = true
	patrol_timer.wait_time = 20.0 # Max patrol time
	ai_component.add_child(patrol_timer)

func get_states() -> Array[String]:
	return ["patrol_walk", "patrol_idle"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new(
			"chase",
			func(): return detection_response == DetectionResponse.AGGRESSIVE and ai_component.detection_component.has_target(),
			"Target detected during patrol with AGGRESSIVE response, initiating chase"
		),
		BehaviorTransition.new(
			"alert",
			func(): return detection_response == DetectionResponse.CAUTIOUS and ai_component.detection_component.has_target(),
			"Target detected during patrol with CAUTIOUS response, entering alert state"
		),
		BehaviorTransition.new(
			"idle",
			func(): return ai_component.navigation_component.is_target_reached() \
				or (patrol_timer != null and patrol_timer.is_stopped()),
			"Patrol ended - " +
			(("reached patrol point within " + str(min_patrol_distance) + "m")
			if ai_component.navigation_component.is_target_reached()
			else "patrol timer elapsed (20s)")
		)
	]

func enter() -> void:
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["patrol_walk"]
	)
	set_patrol_target()
	if patrol_timer:
		patrol_timer.start()

func exit() -> void:
	if patrol_timer:
		patrol_timer.stop()

func execute(delta: float) -> void:
	if ai_component.navigation_component.is_target_reached():
		# If we reached our target, set a new one
		set_patrol_target()
	
	# Update movement state based on distance to target
	if ai_component.navigation_component.distance_to_target() > min_patrol_distance:
		ai_component.movement_component.set_movement_state(true, false, true) # walk
	else:
		ai_component.movement_component.set_movement_state(false, false, false) # idle

func set_patrol_target() -> void:
	var random_direction = Vector3(
		randf_range(-1, 1),
		0,
		randf_range(-1, 1)
	).normalized()
	
	current_patrol_point = ai_component.entity.global_position + \
						  random_direction * randf_range(0.5, patrol_range)
	
	ai_component.navigation_component.set_target_position(current_patrol_point)

#func evaluate_priority(delta: float) -> float:
	#var base = super.evaluate_priority(delta)
	#
	## Lower priority if there's a target or investigation point
	#if ai_component.detection_component.has_target():
		#return base * 0.5
	#
	## Normal priority for patrolling
	#return base * 0.8

func on_navigation_target_reached() -> void:
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["patrol_idle"]
	)
	# Wait a bit before setting new patrol point
	await ai_component.get_tree().create_timer(2.0).timeout
	if ai_component.current_behavior == self: # Make sure we're still in patrol
		set_patrol_target()
