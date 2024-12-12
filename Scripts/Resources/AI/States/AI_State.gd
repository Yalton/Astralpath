 #States represent immediate actions/transitions within a behavior
class_name AIState extends Resource

var state_name: String = "base_state"
var entity: AbstractNPC

func initialize(parent_entity: AbstractNPC) -> void:
	entity = parent_entity

func enter() -> void:
	pass

func exit() -> void:
	pass

func execute(_delta: float) -> void:
	pass
