# ScatterPoint.gd
extends Node3D
class_name ArtifactScatterPoint

const SCATTER_POINT_GROUP = "artifact_scatter_points"

## The relative probability of this point being chosen compared to others
@export var spawn_weight: float = 1.0

## Optional area to randomize position within
@export var random_area: Area3D

func _ready() -> void:
	# Add this node to the scatter points group
	add_to_group(SCATTER_POINT_GROUP)
	
# Optional method to get a random position within the area if specified
func get_spawn_position() -> Vector3:
	if !random_area:
		return global_position
		
	var collision_shape = random_area.get_node("CollisionShape3D")
	if !collision_shape:
		return global_position
		
	var shape = collision_shape.shape
	var extents: Vector3
	
	# Handle different shape types
	if shape is BoxShape3D:
		extents = shape.size / 2
	elif shape is SphereShape3D:
		extents = Vector3.ONE * shape.radius
	else:
		return global_position
		
	# Generate random position within shape bounds
	var random_pos = Vector3(
		randf_range(-extents.x, extents.x),
		randf_range(-extents.y, extents.y),
		randf_range(-extents.z, extents.z)
	)
	
	return global_position + random_pos
