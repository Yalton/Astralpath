class_name AlertBehavior extends AIBehavior

enum AlertResponse {
	IDLE_UNTIL_CLOSE,
	BACK_AWAY_UNTIL_CLOSE,
	FLEE
}

@export_group("Alert Settings")
@export var alert_radius: float = 15.0
@export var chase_trigger_radius: float = 5.0
@export var safe_radius: float = 20.0
@export var alert_movement_speed: float = 2.0
@export var alert_response: AlertResponse = AlertResponse.IDLE_UNTIL_CLOSE
@export var minimum_alert_duration: float = 20.0

var detected_target: Node3D = null
var alert_position: Vector3
var initial_detection_position: Vector3
var alert_timer: Timer
var can_exit_alert: bool = false

func _init() -> void:
	name = "alert"

func initialize(component: AIComponent) -> void:
	super.initialize(component)
	setup_alert_timer()

func setup_alert_timer() -> void:
	alert_timer = Timer.new()
	alert_timer.one_shot = true
	alert_timer.wait_time = minimum_alert_duration
	alert_timer.timeout.connect(_on_alert_timer_timeout)
	ai_component.add_child(alert_timer)

func get_states() -> Array[String]:
	return ["alert_idle", "alert_walk"]

func setup_transitions() -> void:
	transitions = [
		BehaviorTransition.new(
			"timed_chase",
			func(): return should_chase(),
			"Target within chase trigger radius (" + str(chase_trigger_radius) + "m), initiating timed chase"
		),
		BehaviorTransition.new(
			"flee",
			func(): return should_flee(),
			"Alert response set to FLEE and target detected, initiating flee behavior"
		),
		BehaviorTransition.new(
			"patrol",
			func(): return can_exit_alert and is_target_safe_distance(),
			"Alert duration elapsed and target beyond safe radius (" + str(safe_radius) + "m), returning to patrol"
		),
		BehaviorTransition.new(
			"idle",
			func(): return can_exit_alert and !ai_component.detection_component.get_target(),
			"Alert duration elapsed and no detected target, returning to idle"
		)
	]

func enter() -> void:
	detected_target = ai_component.detection_component.get_target()
	if detected_target:
		initial_detection_position = detected_target.global_position
		alert_position = ai_component.entity.global_position
		
		# Reset and start alert timer
		can_exit_alert = false
		alert_timer.start()
		print("AlertBehavior: Starting minimum alert duration timer")
		
		match alert_response:
			AlertResponse.IDLE_UNTIL_CLOSE:
				handle_idle_response()
			AlertResponse.BACK_AWAY_UNTIL_CLOSE:
				handle_back_away_response()
			AlertResponse.FLEE:
				ai_component.change_behavior("flee")

func exit() -> void:
	detected_target = null
	can_exit_alert = false
	alert_timer.stop()
	ai_component.movement_component.set_movement_state(false, false, false)

func _on_alert_timer_timeout() -> void:
	print("AlertBehavior: Minimum alert duration reached, can now exit alert state")
	can_exit_alert = true
	print("AlertBehavior: Target present: ", ai_component.detection_component.get_target() != null)
	print("AlertBehavior: Distance to target: ", get_target_distance() if ai_component.detection_component.get_target() else "No target")

func handle_idle_response() -> void:
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["alert_idle"]
	)
	ai_component.movement_component.set_movement_state(false, false, false)
	
	detected_target = ai_component.detection_component.get_target()
	if detected_target:
		var direction = (detected_target.global_position -
			ai_component.entity.global_position).normalized()
		ai_component.movement_component.rotate_to_face(direction)

func handle_back_away_response() -> void:
	ai_component.state_machine.set_state(
		ai_component.state_machine.states["alert_walk"]
	)
	ai_component.movement_component.set_movement_state(true, false, true)

func execute(delta: float) -> void:
	detected_target = ai_component.detection_component.get_target()
	if !detected_target:
		return

	var direction_to_target = (detected_target.global_position -
		ai_component.entity.global_position).normalized()
	
	match alert_response:
		AlertResponse.IDLE_UNTIL_CLOSE:
			ai_component.movement_component.rotate_to_face(direction_to_target)
		
		AlertResponse.BACK_AWAY_UNTIL_CLOSE:
			var retreat_direction = -direction_to_target
			var retreat_position = ai_component.entity.global_position + (retreat_direction * 5.0)
			ai_component.navigation_component.set_target_position(retreat_position)
			ai_component.movement_component.rotate_to_face(direction_to_target)

func get_target_distance() -> float:
	detected_target = ai_component.detection_component.get_target()
	if !detected_target:
		return INF
	return ai_component.entity.global_position.distance_to(detected_target.global_position)

func should_chase() -> bool:
	detected_target = ai_component.detection_component.get_target()
	if !detected_target or alert_response == AlertResponse.FLEE:
		return false
	var distance = get_target_distance()
	print("AlertBehavior: Chase check - Distance to target: ", distance, " Chase trigger radius: ", chase_trigger_radius)
	return distance < chase_trigger_radius

func should_flee() -> bool:
	detected_target = ai_component.detection_component.get_target()
	return alert_response == AlertResponse.FLEE and detected_target != null

func is_target_safe_distance() -> bool:
	detected_target = ai_component.detection_component.get_target()
	if !detected_target:
		return true
	var distance = get_target_distance()
	print("AlertBehavior: Safe distance check - Distance to target: ", distance, " Safe radius: ", safe_radius)
	return distance > safe_radius

func on_target_detected(target: Node3D) -> void:
	if detected_target != target:
		detected_target = target
		initial_detection_position = target.global_position
		# Reset timer if detecting new target
		can_exit_alert = false
		alert_timer.start()
		print("AlertBehavior: New target detected, resetting alert timer")

func on_target_lost() -> void:
	# Only clear detected_target if we're allowed to exit alert state
	if can_exit_alert and is_target_safe_distance():
		detected_target = null
		print("AlertBehavior: Target lost and safe distance reached, clearing target")
