extends Node3D
class_name PlayerKickComponent


# @onready var ExplosionScene = "res://Components/Explosion.tscn"

@export var PlayerBody: CharacterBody3D

@export_group("Kick Settings")
@export var damage_area : Area3D
@export var kick_force : float = 50.0
@export var kick_damage : int = 5

@export_group("Audio")
@export var kick_sound : AudioStream
@export var swing_sound : AudioStream

@export_group("Animations")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var audio_stream_player_3d : AudioStreamPlayer3D = $AudioStreamPlayer3D
@export var anim_kick: String = "Kick_Animations/Kick"



func _ready() -> void:
	damage_area.body_entered.connect(_on_body_entered)
	print("PlayerKickComponent ready. Damage area monitoring: ", damage_area.monitoring)
	print("PlayerKickComponent collision layers: ", damage_area.collision_layer)
	print("PlayerKickComponent collision mask: ", damage_area.collision_mask)

# Called when the node enters the scene tree for the first time.
func kick() -> void:
	print("Kick function called.")
	# Not swinging if animation player is playing. This enforces swing rate.
	if animation_player.is_playing():
		print("Animation player is currently playing. Skipping kick.")
		return
	else: 
		print("Playing kick animation: ", anim_kick)
		animation_player.play(anim_kick)
		audio_stream_player_3d.stream = swing_sound
		audio_stream_player_3d.play_sound()


func _on_body_entered(collider : Node3D) -> void:
	
	# Spawning Explosion
	# var explosion = instantiate_explosion()
	# $FootMesh.add_child(explosion)
	# explosion.reparent(get_tree().get_current_scene())
	
	if collider != PlayerBody:
		print("Kick collision detected with collider: ", collider)
		print("Collider collision layers: ", collider.collision_layer)
		print("Collider collision mask: ", collider.collision_mask)

		audio_stream_player_3d.stream = kick_sound
		audio_stream_player_3d.play_sound()
		if collider is CharacterBody3D:
			
			var knockback_direction : Vector3 = (collider.global_transform.origin - global_transform.origin).normalized()
			knockback_direction.y = 0  # Set the Y component to zero
			knockback_direction = knockback_direction.normalized()  # Normalize the direction again
			
			print("Applying knockback force to CharacterBody3D, knockback_direction: ", knockback_direction, " Collider velocity before hit ", collider.velocity)
			var knockback_force : Vector3 = knockback_direction * kick_force
			#collider.apply_knockback(knockback_force)
			GlobalDamageTypes.apply_knockback_to_entity(collider, knockback_force)
			print(" Collider velocity after hit ", collider.velocity)

		elif collider is RigidBody3D or collider is PhysicalBone3D:
			print("Kick raycast Is applying force")
			print(" Collider velocity before hit ", collider.linear_velocity)
			var kick_direction : Vector3 = (collider.global_transform.origin - global_transform.origin).normalized()
			collider.apply_central_impulse(kick_direction * kick_force)
			print("Kick applying force of ", kick_direction * kick_force, " to ", collider)
			print(" Collider velocity after hit ", collider.linear_velocity)

		else:
			print("Collider is not a RigidBody3D or PhysicalBone3D")

		if collider.has_signal("damage_received"):
			#collider.damage_received.emit(kick_damage)
			var damage_info : Dictionary = {
				GlobalDamageTypes.DamageType.BLUDGEONING: kick_damage,
			}
			collider.damage_received.emit(damage_info)
		else:
			print("Collider does not have a 'damage' method")
# func instantiate_explosion() -> Node3D:
# 	return load(ExplosionScene).instantiate()
