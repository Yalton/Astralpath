class_name BehaviorTransition extends Resource

var target_behavior: String
var condition: Callable
var reason: String

func _init(target: String, check_condition: Callable, transition_reason: String = "") -> void:
	target_behavior = target
	condition = check_condition
	reason = transition_reason

func condition_met() -> bool:
	return condition.call()


	
