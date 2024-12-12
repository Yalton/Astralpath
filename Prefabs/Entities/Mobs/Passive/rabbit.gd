# Rabbit.gd
class_name Rabbit extends AbstractNPC

signal animation_state_changed(state_data: Dictionary)

var is_idle: bool = false
var is_patrolling: bool = false
var is_alert: bool = false
var is_fleeing: bool = false

func _ready() -> void:
	super._ready()
	
	if ai_component:
		ai_component.state_changed.connect(_on_ai_state_changed)
		ai_component.behavior_changed.connect(_on_behavior_changed)
	else:
		push_warning("Rabbit: No AI component found!")

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	# Update movement state based on velocity
	var horizontal_velocity = Vector2(velocity.x, velocity.z)
	var is_currently_moving = horizontal_velocity.length() > 0.1
	
	if is_currently_moving != is_moving:
		is_moving = is_currently_moving
		emit_animation_state_signal()

func _on_ai_state_changed(new_state: String) -> void:
	update_animation_states(new_state)
	emit_animation_state_signal()

func _on_behavior_changed(from: String, to: String) -> void:
	update_animation_states_from_behavior(to)
	emit_animation_state_signal()

func update_animation_states(state: String) -> void:
	match state:
		"idle":
			is_idle = true
			is_patrolling = false
			is_alert = false
			is_fleeing = false
			
		"patrol_walk":
			is_idle = false
			is_patrolling = true
			is_alert = false
			is_fleeing = false
			
		"alert":
			is_idle = false
			is_patrolling = false
			is_alert = true
			is_fleeing = false
			
		"flee":
			is_idle = false
			is_patrolling = false
			is_alert = false
			is_fleeing = true

func update_animation_states_from_behavior(behavior: String) -> void:
	match behavior:
		"idle":
			is_idle = true
			is_patrolling = false
			is_alert = false
			is_fleeing = false
			
		"patrol":
			is_idle = false
			is_patrolling = true
			is_alert = false
			is_fleeing = false
			
		"alert":
			is_idle = false
			is_patrolling = false
			is_alert = true
			is_fleeing = false
			
		"flee":
			is_idle = false
			is_patrolling = false
			is_alert = false
			is_fleeing = true

func emit_animation_state_signal() -> void:
	var state_data = {
		"is_idle": is_idle,
		"is_patrolling": is_patrolling,
		"is_alert": is_alert,
		"is_fleeing": is_fleeing,
		"is_moving": is_moving
	}
	animation_state_changed.emit(state_data)
