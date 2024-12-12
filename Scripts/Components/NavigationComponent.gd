class_name NavigationComponent extends Node

signal target_reached
signal navigation_failed
signal speed_changed(new_speed: float)

@export var debug_draw: bool = false
@export var movement_threshold: float = 0.1
@export var rotation_threshold: float = 0.99  # For dot product comparison

var entity: AbstractNPC
var navigation_agent: NavigationAgent3D
var current_target: Vector3
var max_speed: float = 5.0

#var base_speed: float = 5.0
#var sprint_speed: float = 8.0

# Navigation settings that can be configured per entity
@export_group("Navigation Settings")
#@export var base_speed: float = 5.0
#@export var sprint_speed: float = 8.0
@export var path_height_offset: float = 0.5
@export var target_desired_distance: float = 1.0
@export var radius: float = 0.5
@export var neighbor_distance: float = 0.5
@export var max_neighbors: int = 10
@export var time_horizon: float = 1.0
@export var max_speed_override: float = -1.0

func _ready() -> void:
	setup_navigation_agent()

func initialize(parent_entity: AbstractNPC) -> void:
	entity = parent_entity
	#base_speed = entity.WALKING_SPEED
	#sprint_speed = entity.SPRINTING_SPEED
	configure_navigation_agent()

func setup_navigation_agent() -> void:
	navigation_agent = NavigationAgent3D.new()
	add_child(navigation_agent)
	
	# Connect signals
	navigation_agent.velocity_computed.connect(_on_velocity_computed)
	navigation_agent.target_reached.connect(_on_target_reached)
	navigation_agent.navigation_finished.connect(_on_navigation_finished)

func configure_navigation_agent() -> void:
	navigation_agent.path_height_offset = path_height_offset
	navigation_agent.target_desired_distance = target_desired_distance
	navigation_agent.radius = radius
	navigation_agent.neighbor_distance = neighbor_distance
	navigation_agent.max_neighbors = max_neighbors
	navigation_agent.time_horizon = time_horizon
	navigation_agent.max_speed = max_speed_override if max_speed_override > 0 else entity.WALKING_SPEED
	
	# Debug settings
	navigation_agent.debug_enabled = debug_draw
	navigation_agent.debug_use_custom = debug_draw
	navigation_agent.debug_path_custom_point_size = 50.0

func set_target_position(target_pos: Vector3) -> void:
	current_target = target_pos
	navigation_agent.set_target_position(target_pos)

func is_target_reached() -> bool:
	return navigation_agent.is_target_reached()

func is_navigation_finished() -> bool:
	return navigation_agent.is_navigation_finished()

func set_max_speed(speed: float) -> void:
	max_speed = speed
	navigation_agent.max_speed = speed
	emit_signal("speed_changed", speed)

func get_next_path_position() -> Vector3:
	return navigation_agent.get_next_path_position()

func distance_to_target() -> float:
	return entity.global_position.distance_to(current_target)

func is_path_valid() -> bool:
	return navigation_agent.is_target_reachable() and !navigation_agent.is_target_reached()

func calculate_velocity(delta: float) -> Vector3:
	if is_path_valid():
		var next_pos = get_next_path_position()
		var direction = (next_pos - entity.global_position).normalized()
		return direction * max_speed
	return Vector3.ZERO

func _on_velocity_computed(safe_velocity: Vector3) -> void:
	if entity and entity.has_method("set_velocity"):
		entity.set_velocity(safe_velocity)

func _on_target_reached() -> void:
	emit_signal("target_reached")

func _on_navigation_finished() -> void:
	emit_signal("target_reached")

# Utility functions from your monolith code
func is_close_to_target(target_pos: Vector3, distance: float) -> bool:
	return entity.global_position.distance_to(target_pos) <= distance

func is_facing_target(target_pos: Vector3) -> bool:
	var to_target = (target_pos - entity.global_position).normalized()
	to_target.y = 0  # We only care about horizontal rotation
	var forward = -entity.global_transform.basis.z.normalized()
	forward.y = 0
	return forward.dot(to_target) > rotation_threshold

func draw_debug() -> void:
	if debug_draw:
		DebugDraw3D.clear_all()
		var current_position = entity.global_transform.origin
		
		# Draw path
		if is_path_valid():
			var next_pos = get_next_path_position()
			DebugDraw3D.draw_line(current_position, next_pos, Color.GREEN)
			DebugDraw3D.draw_sphere(next_pos, 0.1, Color.GREEN)
		
		# Draw target
		if current_target:
			DebugDraw3D.draw_sphere(current_target, 0.2, Color.BLUE)

# Example usage of the navigation component:
# class_name PatrolBehavior extends AIBehavior
#
# func execute(delta: float) -> void:
#     var nav = ai_component.navigation_component
#     
#     if nav.is_target_reached():
#         set_new_patrol_point()
#     
#     if nav.is_path_valid():
#         var velocity = nav.calculate_velocity(delta)
#         entity.velocity = velocity
