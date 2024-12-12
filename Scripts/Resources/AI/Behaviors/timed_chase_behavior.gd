class_name TimedChaseBehavior extends AIBehavior

@export_group("Chase Settings")
@export var chase_duration: float = 30.0
@export var stamina_drain_rate: float = 1.0
@export var max_stamina: float = 100.0
@export var attack_range: float = 2.0
@export var max_chase_distance: float = 30.0  # Maximum distance to chase target

var chase_timer: Timer
var current_target: Node3D = null
var last_known_position: Vector3
var current_stamina: float
var is_exhausted: bool = false
var is_pursuing: bool = false

func _init() -> void:
	name = "timed_chase"
	#base_priority = 2.0

func initialize(component: AIComponent) -> void:
	super.initialize(component)
	setup_chase_timer()
	current_stamina = max_stamina

func setup_chase_timer() -> void:
	chase_timer = Timer.new()
	chase_timer.one_shot = true
	chase_timer.wait_time = chase_duration
	ai_component.add_child(chase_timer)

func get_states() -> Array[String]:
	return ["chase_run"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new("alert", func():
			return should_return_to_alert()),
		BehaviorTransition.new("attack", func():
			return can_attack()),
		BehaviorTransition.new("patrol", func():
			return should_stop_chase())
	]

func should_return_to_alert() -> bool:
	return (chase_timer.is_stopped() or is_exhausted or is_target_too_far()) and !can_attack()

func should_stop_chase() -> bool:
	return (!ai_component.detection_component.has_target() and chase_timer.is_stopped()) or is_target_too_far()

func is_target_too_far() -> bool:
	if !current_target:
		return false
	
	var distance = ai_component.entity.global_position.distance_to(current_target.global_position)
	return distance > max_chase_distance
	
func enter() -> void:
	current_target = ai_component.detection_component.get_target()
	if current_target:
		start_pursuit()

func start_pursuit() -> void:
	is_pursuing = true
	last_known_position = current_target.global_position
	chase_timer.start()
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["chase_run"]
	)
	ai_component.movement_component.set_movement_state(false, true, true)

func exit() -> void:
	#chase_timer.stop()
	current_target = null
	last_known_position = Vector3.ZERO
	is_exhausted = false
	is_pursuing = false
	ai_component.movement_component.set_movement_state(false, false, false)

func execute(delta: float) -> void:
	if is_exhausted or chase_timer.is_stopped():
		return

	update_stamina(delta)
	
	if !is_pursuing:
		return
		
	# Get current target or last known position
	var chase_position: Vector3
	
	if current_target:
		chase_position = current_target.global_position
		last_known_position = chase_position
	else:
		# Use detection component's last known position
		chase_position = ai_component.detection_component.get_target_position()
		
	if chase_position != Vector3.ZERO:
		ai_component.navigation_component.set_target_position(chase_position)
		
		# Keep movement enabled while pursuing
		if !ai_component.movement_component.is_moving:
			ai_component.movement_component.set_movement_state(false, true, true)

func update_stamina(delta: float) -> void:
	current_stamina -= stamina_drain_rate * delta
	current_stamina = clamp(current_stamina, 0, max_stamina)
	
	if current_stamina <= 0:
		is_exhausted = true
		chase_timer.stop()

func can_attack() -> bool:
	var target_pos: Vector3
	if current_target:
		target_pos = current_target.global_position
	else:
		target_pos = last_known_position
		
	if target_pos == Vector3.ZERO or is_exhausted:
		return false
		
	return ai_component.navigation_component.is_close_to_target(
		target_pos,
		attack_range
	)

#func evaluate_priority(delta: float) -> float:
	#var base = super.evaluate_priority(delta)
	#if is_exhausted:
		#return 0.0
	#if ai_component.detection_component.has_target() and chase_timer.time_left > 0:
		#return base * 1.5
	#return 0.0

func on_target_detected(target: Node3D) -> void:
	current_target = target
	if !is_pursuing:
		start_pursuit()
	last_known_position = target.global_position

func on_target_lost() -> void:
	current_target = null
	# Don't stop pursuing - continue to last known position
