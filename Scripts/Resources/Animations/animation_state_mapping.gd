# Animation state mapping resource that defines how entity states map to animation parameters
class_name AnimationStateMapping extends Resource

enum ValueType {
	BOOL,
	FLOAT,
	INT,
	TRIGGER,
	ONE_SHOT,
	TRANSITION
}

@export var parameter_path: String = ""  # Path in animation tree
@export var property_name: String = ""   # Property to read from entity
@export var value_type: ValueType = ValueType.BOOL  # Using enum for type checking
@export var default_bool: bool
@export var default_float: float
@export var default_int: int
@export var default_string: String
@export var invert_value: bool = false
@export var transition_states: Dictionary = {} # For transition nodes: {"property_value": "transition_state"}
@export var input_action: String = "" # Optional: Input action to trigger oneshot
@export var conditions: Array[String] = [] # Optional: Additional property conditions that must be true

func get_default_value() -> Variant:
	match value_type:
		ValueType.BOOL:
			return default_bool
		ValueType.FLOAT:
			return default_float
		ValueType.INT:
			return default_int
		ValueType.TRIGGER, ValueType.ONE_SHOT, ValueType.TRANSITION:
			return default_bool
	return null
