extends Node
class_name GameDirector

## Reference to the artifact scatter manager
@export var artifact_manager: ArtifactScatterManager

## Number of artifacts to scatter in the level
@export var artifact_count: int = 3

func _ready() -> void:
	# Wait a frame to ensure everything is properly initialized
	await get_tree().process_frame
	
	# Validate required dependencies
	if !is_instance_valid(artifact_manager):
		push_error("GameDirector: No ArtifactScatterManager assigned!")
		return
		
	# Initial artifact scatter
	scatter_artifacts()

## Scatter artifacts using the artifact manager
func scatter_artifacts() -> void:
	if !is_instance_valid(artifact_manager):
		push_error("GameDirector: Invalid ArtifactScatterManager reference!")
		return
		
	artifact_manager.scatter_artifacts(artifact_count)

## Force a new scatter of artifacts
func force_rescatter() -> void:
	scatter_artifacts()
