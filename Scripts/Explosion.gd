extends Node3D

@export var explosion_damage : float = 60
@export var explosion_force: float = 500
@export var explosion_duration: float = 0.3
@export var max_contacts: int = 10

@onready var particle_effect : Node = $Explosion_Particle_Effect
@onready var animation_player : AnimationPlayer = $AnimationPlayer
@onready var audio_player : AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var damage_sphere : Node3D = $DamageSphere
@onready var timer : Timer= $Timer


func _ready() -> void:
	# Connect the body_entered signal of the DamageSphere to the on_body_entered function
	damage_sphere.body_entered.connect(on_body_entered)
	#damage_sphere.body_entered.connect(on_body_entered)
	# Set the timer duration and connect the timeout signal
	timer.wait_time = explosion_duration
	timer.timeout.connect(_on_timer_timeout)
	# Set the maximum contacts for the DamageSphere
	#damage_sphere.collision_max_contacts = max_contacts
	explode()

func explode() -> void:
	# Play the explosion animation
	animation_player.play("Explosion/Explode")
	
	# Enable particle emitting
	particle_effect.enable_emitting()
	
	# Play the audio
	audio_player.play_sound()
	
	
	# Start the timer
	timer.start()

func on_body_entered(body: Node3D) -> void:
	DebugLogging.log_message(["EXPLOSION: Body ", body, " has entered "])

	if body is CharacterBody3D:
		var knockback_direction : Vector3 = (body.global_transform.origin - global_transform.origin).normalized()
		#knockback_direction.y = 0  # Set the Y component to zero
		knockback_direction = knockback_direction.normalized()  # Normalize the direction again
		
		DebugLogging.log_message(["EXPLOSION: Applying knockback force to CharacterBody3D, knockback_direction: ", knockback_direction, " Collider velocity before hit ", body.velocity])
		var knockback_force : Vector3 = knockback_direction * explosion_force
		#body.apply_knockback(knockback_force)
		GlobalDamageTypes.apply_knockback_to_entity(body, knockback_force)
		DebugLogging.log_message(["EXPLOSION: Collider velocity after hit ", body.velocity])
	
	elif body is RigidBody3D:
		DebugLogging.log_message(["EXPLOSION: Explosion is applying force"])
		var knockback_direction : Vector3 = (body.global_transform.origin - global_transform.origin).normalized()
		body.apply_central_impulse(knockback_direction * (explosion_force * body.mass))
	else:
		DebugLogging.log_message(["EXPLOSION: Collider is not a RigidBody3D or CharacterBody3D, collider is ", body])

	if body.has_signal("damage_received"):
		#body.damage_received.emit(explosion_damage)
		# In PlayerKickComponent or any other damage-dealing script
		var damage_info : Dictionary = {
			GlobalDamageTypes.DamageType.FORCE: explosion_damage
		}
		body.damage_received.emit(damage_info)
		DebugLogging.log_message(["EXPLOSION: Applying ", explosion_damage, " damage to ", body])
	else:
		DebugLogging.log_message(["EXPLOSION: Collider does not have a 'damage_received' signal"])

func _on_animation_player_animation_finished(anim_name : String) -> void:
	if anim_name == "explosion":
		# Disable particle emitting when the animation finishes
		particle_effect.disable_emitting()
		
		# Queue the explosion for deletion
		queue_free()

func _on_timer_timeout() -> void:
	# Disable particle emitting when the timer times out
	particle_effect.disable_emitting()
	
	# Remove the explosion object
	queue_free()
