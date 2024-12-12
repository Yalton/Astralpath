# Base class for transition rules
class_name AnimationTransitionRule extends Resource

var anim_component: AnimationTreeComponent

func initialize(component: AnimationTreeComponent) -> void:
	anim_component = component

func should_transition() -> bool:
	return false

func get_target_state() -> String:
	return "idle"
