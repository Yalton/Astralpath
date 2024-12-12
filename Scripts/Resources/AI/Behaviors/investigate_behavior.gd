class_name InvestigateBehavior extends AIBehavior

@export_group("Investigation Settings")
@export var investigation_speed: float = 3.0
@export var investigation_radius: float = 2.0
@export var investigation_timeout: float = 5.0

var investigation_timer: Timer
var investigation_position: Vector3
var has_sound_to_investigate: bool = false

func _init() -> void:
	name = "investigate"
	#base_priority = 1.5

func initialize(component: AIComponent) -> void:
	super.initialize(component)
	setup_timer()

func setup_timer() -> void:
	investigation_timer = Timer.new()
	investigation_timer.one_shot = true
	investigation_timer.wait_time = investigation_timeout
	ai_component.add_child(investigation_timer)

func get_states() -> Array[String]:
	return ["investigate_walk"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new(
			"chase",
			func(): return detection_response == DetectionResponse.AGGRESSIVE and ai_component.detection_component.has_target(),
			"Target detected while investigating with AGGRESSIVE response, switching to chase"
		),
		BehaviorTransition.new(
			"alert",
			func(): return detection_response == DetectionResponse.CAUTIOUS and ai_component.detection_component.has_target(),
			"Target detected while investigating with CAUTIOUS response, switching to alert"
		),
		BehaviorTransition.new(
			"idle",
			func(): return investigation_timer.is_stopped() or ai_component.navigation_component.is_target_reached(),
			"Investigation complete - Point reached or timeout elapsed"
		)
	]

func enter() -> void:
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["investigate_walk"]
	)
	investigation_timer.start()
	
	if has_sound_to_investigate and investigation_position != Vector3.ZERO:
		ai_component.navigation_component.set_target_position(investigation_position)
	else:
		# Fallback to a point around current position
		var random_direction = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		investigation_position = ai_component.entity.global_position + random_direction * 5.0
		ai_component.navigation_component.set_target_position(investigation_position)
	
	ai_component.movement_component.set_movement_state(true, false, true)

func exit() -> void:
	investigation_timer.stop()
	has_sound_to_investigate = false
	investigation_position = Vector3.ZERO
	ai_component.movement_component.set_movement_state(false, false, false)

func execute(delta: float) -> void:
	# Just keep walking to the investigation point
	pass

#func evaluate_priority(delta: float) -> float:
	#var base = super.evaluate_priority(delta)
	#if has_sound_to_investigate:
		#return base * 1.5
	#return base * 0.8

# Handle sound detection signal
func on_sound_detected(sound_pos: Vector3) -> void:
	has_sound_to_investigate = true
	
	# Only update target if new sound is significantly different
	if investigation_position.distance_to(sound_pos) > investigation_radius * 2:
		investigation_position = sound_pos
		ai_component.navigation_component.set_target_position(investigation_position)
		investigation_timer.start()
