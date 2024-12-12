extends Area3D


@export var Parent: CharacterBody3D
@export_group("Attack Settings")
@export var attack_force : float = 50.0
@export var base_damage_info: DamageInfo
@export var is_damaging : bool = false


@export_group("Audio")
@export var collision_sound : AudioStream
@export var audio_stream_player_3d : AudioStreamPlayer3D



func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(collider : Node3D) -> void:
	if not is_damaging or collider == Parent or collider is PhysicalBone3D:
		return

	if collider is CharacterBody3D or collider is RigidBody3D:
		print("Kick collision detected with collider: ", collider)
		play_collision_sound()
	
	if collider is CharacterBody3D:
		apply_knockback_to_character(collider)
	elif collider is RigidBody3D:
		apply_force_to_rigidbody(collider)
	
	apply_damage(collider)

func apply_knockback_to_character(collider: CharacterBody3D) -> void:
	var knockback_direction : Vector3 = (collider.global_transform.origin - global_transform.origin).normalized()
	knockback_direction.y = 0
	knockback_direction = knockback_direction.normalized()
	
	var knockback_force : Vector3 = knockback_direction * attack_force
	GlobalDamageTypes.apply_knockback_to_entity(collider, knockback_force)

func apply_force_to_rigidbody(collider: Node3D) -> void:
	var attack_direction : Vector3 = (collider.global_transform.origin - global_transform.origin).normalized()
	collider.apply_central_impulse(attack_direction * attack_force)

func apply_damage(collider: Node3D) -> void:
	if collider.has_signal("damage_received"):
		# Convert DamageInfo resource to dictionary
		var damage_info: Dictionary = {}
		if base_damage_info:
			damage_info = base_damage_info.get_damage_dict()
		else:
			# Fallback to just bludgeoning damage if no DamageInfo is set
			damage_info = {
				GlobalDamageTypes.DamageType.BLUDGEONING: attack_force * 0.1, # Convert force to damage
			}
		collider.damage_received.emit(damage_info)
	else:
		print("Collider does not have a 'damage_received' signal")

func set_damaging(value: bool) -> void:
	is_damaging = value
	print("Damaging state set to: ", is_damaging)
	#if is_damaging:
		#play_kick_sound()

func play_collision_sound() -> void:
	audio_stream_player_3d.stream = collision_sound
	audio_stream_player_3d.play()
