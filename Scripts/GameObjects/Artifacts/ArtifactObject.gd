extends GameObject


@export var artifact_particles : GPUParticles3D
@export var artifact_audio : AudioStreamPlayer3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	super._ready()
	add_to_group(ArtifactScatterManager.ARTIFACT_GROUP)
	artifact_particles.emitting = true
	artifact_audio.play()

## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#pass
