# ArtifactScatterManager.gd
extends Node
class_name ArtifactScatterManager

## The group name for scattered artifacts
const ARTIFACT_GROUP = "scattered_artifacts"

## Reference to the artifact registry
@export var artifact_registry: ItemRegistry

## Path to the artifact scene to spawn (temporary until random selection is implemented)
@export var temp_artifact_scene: PackedScene

## Container node for spawned artifacts
var artifact_container: Node3D

## Signal emitted when artifacts are scattered
signal artifacts_scattered(positions: Array[Vector3])

func _ready() -> void:
	# Ensure we have required dependencies
	if !artifact_registry:
		push_error("ArtifactScatterManager: No artifact registry assigned!")
	
	# Setup artifact container
	artifact_container = Node3D.new()
	artifact_container.name = "ArtifactContainer"
	add_child(artifact_container)

## Scatter N artifacts across available scatter points
func scatter_artifacts(count: int) -> void:
	# Ensure container exists
	if !artifact_container:
		push_error("ArtifactScatterManager: Container node not initialized!")
		return

	# First clean up any existing scattered artifacts
	cleanup_scattered_artifacts()
	
	# Get all scatter points
	var scatter_points = get_tree().get_nodes_in_group(ArtifactScatterPoint.SCATTER_POINT_GROUP)
	if scatter_points.is_empty():
		push_warning("No scatter points found in scene!")
		return
		
	# Calculate total weight for weighted random selection
	var total_weight := 0.0
	for point in scatter_points:
		total_weight += point.spawn_weight
		
	# Select N random points based on weights
	var selected_points: Array[ArtifactScatterPoint] = []
	var positions: Array[Vector3] = []
	
	for i in range(min(count, scatter_points.size())):
		var random_weight = randf() * total_weight
		var current_weight := 0.0
		
		for point in scatter_points:
			if point in selected_points:
				continue
				
			current_weight += point.spawn_weight
			if current_weight >= random_weight:
				selected_points.append(point)
				positions.append(point.get_spawn_position())
				total_weight -= point.spawn_weight
				break
	
	# Spawn artifacts at selected points
	for pos in positions:
		spawn_artifact(pos)
		
	artifacts_scattered.emit(positions)

## Spawn a single artifact at the given position
func spawn_artifact(pos: Vector3) -> void:
	# Safety checks
	if !is_instance_valid(artifact_container):
		push_error("ArtifactScatterManager: Invalid container node!")
		return
		
	if !temp_artifact_scene:
		push_error("No artifact scene assigned!")
		return
		
	var artifact = temp_artifact_scene.instantiate()
	
	# Add to container directly since we're managing our own container
	artifact_container.add_child(artifact)
	artifact.global_position = pos
	artifact.add_to_group(ARTIFACT_GROUP)

## Remove all currently scattered artifacts
func cleanup_scattered_artifacts() -> void:
	if !is_instance_valid(artifact_container):
		return
		
	for artifact in artifact_container.get_children():
		if is_instance_valid(artifact):
			artifact.queue_free()
