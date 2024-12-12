extends GPUParticles3D
class_name SparkEffect

@onready var bullet_point: Marker3D = $BulletPoint

func set_collision_normal(normal: Vector3) -> void:
	# Calculate the rotation to align the bullet point with the collision normal
	var up_vector: Vector3 = Vector3.UP
	if normal.is_equal_approx(up_vector) or normal.is_equal_approx(-up_vector):
		up_vector = Vector3.FORWARD
	
	var rotation_basis: Basis = Basis.looking_at(-normal, up_vector)
	global_transform.basis = rotation_basis

	# Start emitting particles
	emitting = true

func _on_lifetime_timer_timeout() -> void:
	queue_free()
