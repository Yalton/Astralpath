# Updated base behavior class
class_name AIBehavior extends Resource

enum DetectionResponse {
	AGGRESSIVE,  # Immediately chase/attack
	CAUTIOUS     # Go to alert state first
}

@export var enabled: bool = true
#@export var base_priority: float = 1.0  # Changed to float for better priority scaling
@export var detection_response: DetectionResponse = DetectionResponse.AGGRESSIVE

var ai_component: AIComponent
var transitions: Array[BehaviorTransition] = []
var name: String = "base_behavior"

var last_transition_reason: String = ""

func initialize(component: AIComponent) -> void:
	ai_component = component
	setup_transitions()

func setup_transitions() -> void:
	pass

func get_states() -> Array[String]:
	return []

func enter() -> void:
	pass

func exit() -> void:
	pass

func execute(delta: float) -> void:
	pass

# Add these two functions
func check_transitions() -> String:
	for transition in transitions:
		if transition.condition_met():
			last_transition_reason = transition.reason
			return transition.target_behavior
	return ""

func get_transition_reason() -> String:
	return last_transition_reason
	
# Signal handlers that behaviors can override
func on_target_detected(_target: Node3D) -> void:
	pass

func on_target_lost() -> void:
	pass

func on_navigation_target_reached() -> void:
	pass

func on_movement_state_changed(_state: Dictionary) -> void:
	pass
	
#func evaluate_priority(delta: float) -> float:
	#return base_priority
