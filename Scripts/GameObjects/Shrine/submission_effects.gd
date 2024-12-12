extends Node3D

@onready var submission_sound: AudioStreamPlayer3D = $SubmissionSound
@onready var submission_particles : GPUParticles3D = $SubmissionParticles
@onready var submission_flash : GPUParticles3D = $SubmissionFlash

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func do_effects() -> void: 
	submission_sound.play() 
	submission_particles.emitting = true
	submission_flash.emitting = true
