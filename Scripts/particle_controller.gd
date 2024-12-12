extends GPUParticles3D

@export var self_destructs : bool

func _ready() -> void:
	restart()
	finished.connect(_on_finished)

func _on_finished() -> void:
	if self_destructs:
		queue_free()
