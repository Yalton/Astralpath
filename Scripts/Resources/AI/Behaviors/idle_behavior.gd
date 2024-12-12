class_name IdleBehavior extends AIBehavior

@export var min_idle_time: float = 5.0
@export var max_idle_time: float = 10.0

var idle_timer: Timer
var current_idle_time: float = 0.0

func _init() -> void:
	name = "idle"
	#base_priority = 0.5 # Lowest base priority

func initialize(component: AIComponent) -> void:
	super.initialize(component)
	setup_idle_timer()

func setup_idle_timer() -> void:
	idle_timer = Timer.new()
	idle_timer.one_shot = true
	ai_component.add_child(idle_timer)
	start_idle_timer()

func get_states() -> Array[String]:
	return ["idle"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new(
			"patrol",
			func(): return idle_timer.is_stopped(),
			"Idle timer (" + str(min_idle_time) + "-" + str(max_idle_time) + "s) completed, starting patrol"
		),
		BehaviorTransition.new(
			"chase",
			func(): return detection_response == DetectionResponse.AGGRESSIVE and ai_component.detection_component.has_target(),
			"Target detected with AGGRESSIVE response, initiating chase"
		),
		BehaviorTransition.new(
			"alert",
			func(): return detection_response == DetectionResponse.CAUTIOUS and ai_component.detection_component.has_target(),
			"Target detected with CAUTIOUS response, entering alert state"
		),
		BehaviorTransition.new(
			"investigate",
			func(): return ai_component.detection_component.investigation_target != Vector3.ZERO,
			"Sound detected at investigation point, going to investigate"
		)
	]

func enter() -> void:
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["idle"]
	)
	ai_component.detection_component.drop_target()
	ai_component.movement_component.set_movement_state(false, false, false)
	start_idle_timer()

func exit() -> void:
	if idle_timer:
		idle_timer.stop()

func execute(delta: float) -> void:
	current_idle_time += delta

func start_idle_timer() -> void:
	current_idle_time = 0.0
	idle_timer.start(randf_range(min_idle_time, max_idle_time))

#func evaluate_priority(delta: float) -> float:
	#var base = super.evaluate_priority(delta)
	## Increase priority if we've been active for too long
	#if ai_component.current_behavior != self and current_idle_time > max_idle_time:
		#return base * 1.5
	#return base
