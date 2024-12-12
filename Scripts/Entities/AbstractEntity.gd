extends GameEntity
class_name AbstractEntity

## Damage Variables
#signal damage_received(damage_info: Dictionary)
#signal knockback_received(knockback_force: Vector3)

var damage_amount: int = 0

@export_group("Fall Damage")
## Fall velocity at which fall damage is triggered. This is negative y-Axis. -5 is a good starting point but might be a bit too sensitive.
@export var fall_damage: int
@export var fall_damage_threshold: float = -5
#var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


@export_group("Audio")
@export var audio_stream_player_3d: AudioStreamPlayer3D
## AudioStream that gets played when the entity jumps.
@export var jump_sound: AudioStream
## AudioStream that gets played when the entity slides (sprint + crouch).
@export var walk_volume_db: float = -38.0
@export var sprint_volume_db: float = -30.0
@export var crouch_volume_db: float = -60.0
## the time between footstep sounds when walking
@export var walk_footstep_interval: float = 0.6
## the time between footstep sounds when sprinting
@export var sprint_footstep_interval: float = 0.3
## the speed at which the entity must be moving before the footsteps change from walk to sprint.
@export var footstep_interval_change_velocity: float = 5.2

@export_group("Movement Properties")
@export var JUMP_VELOCITY: float = 4.5
@export var WALKING_SPEED: float = 5.0
@export var SPRINTING_SPEED: float = 8.0
@export var LERP_SPEED: float = 10.0
@export var BODY_PUSH_FORCE: float = 1.3

@export_group("ActiveRagdoll Settings")
@export var physics_skeleton : Skeleton3D
@export var interp_skeleton : Skeleton3D
@export var tracking_bone : PhysicalBone3D
@export var base_collision : CollisionShape3D

@onready var jump_timer: Timer = $JumpCooldownTimer

@onready var footstep_player : AudioStreamPlayer3D = $FootstepPlayer
@onready var footstep_surface_detector: FootstepSurfaceDetector = $FootstepPlayer
@onready var head_node: Node3D = $Head
@onready var ground_check: Node3D = $GroundCheck

var is_walking: bool = false
var is_sprinting: bool = false
var is_crouching: bool = false
var current_speed: float = WALKING_SPEED
var is_moving: bool = false
var is_running: bool = false
var entity_attributes: Dictionary
var is_dead: bool = false
var can_play_footstep: bool = true
var updating_anim_allowed : bool = true
var direction: Vector3 = Vector3.ZERO



func _ready() -> void:
	abs_instantiate()

func abs_instantiate() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist") # Adding object to group for persistence
	find_properties()
	find_interaction_nodes()

# Future method to set object state when a scene state file is loaded.
func set_state() -> void:
	#TODO: Find a way to possibly save health of health attribute.
	find_properties()
	pass

func find_properties() -> void:
	var property_nodes : Array = find_children("", "Properties", true) # Grabs all attached property components
	if property_nodes:
		properties = property_nodes[0]
		print(name, ": properties set to ", properties)

func find_interaction_nodes() -> void:
	interaction_nodes = find_children("", "InteractionComponent", true) # Grabs all attached interaction components

# Function to handle persistence and saving
func save() -> Dictionary:
	var node_data: Dictionary = {
		"filename": get_scene_file_path(),
		"parent": get_parent().get_path(),
		#"interaction_nodes" : interaction_nodes,
		"pos_x": position.x,
		"pos_y": position.y,
		"pos_z": position.z,
		"rot_x": rotation.x,
		"rot_y": rotation.y,
		"rot_z": rotation.z,
		
	}
	return node_data

func apply_knockback(knockback_force: Vector3) -> void:
	is_knocked_back = true
	knockback_velocity = knockback_force
	knockback_timer = 0.0
	if knockback_force.length() > ragdoll_threshold: 
		if physics_skeleton: 
			print("Knockback was significant enough to ragdoll")
			knockback_force.y = 0.0
			knockback_ragdolled = true
			ragdoll_duration = 2.0
			#animation_player.play(anim_ragdoll)
			physics_skeleton.ragdolled = true
			interp_skeleton.ragdolled = true
			base_collision.disabled = true
			set_ragdoll_collision(true)
		else: 
			pass
			#print("Stop fucking lying")
		
		if physics_skeleton: 
			# Apply the knockback force to all physics bones
			for bone in physics_skeleton.physics_bones:
				bone.apply_central_impulse(knockback_force / 2)

func process_knockback(delta: float) -> void:

	if knockback_ragdolled: 
		velocity.y = 0.0
		pass
	elif knockback_velocity.length() > 0:
		velocity += knockback_velocity * delta
		knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)
		
	knockback_timer += delta
	if knockback_ragdolled: 
		if knockback_timer >= ragdoll_duration:
			end_ragdoll()
			#knockback_ragdolled = false
			#is_knocked_back = false
			#physics_skeleton.ragdolled = false
			#interp_skeleton.ragdolled = false
			#set_ragdoll_collision(false)
			#knockback_timer = 0.0
	else:
		if knockback_timer >= knockback_duration:
			is_knocked_back = false
			knockback_timer = 0.0
			
func end_ragdoll() -> void:
	base_collision.disabled = false
	knockback_ragdolled = false
	is_knocked_back = false
	physics_skeleton.ragdolled = false
	interp_skeleton.ragdolled = false
	set_ragdoll_collision(false)
	knockback_timer = 0.0

	# Reposition the CharacterBody3D based on the tracking bone
	if tracking_bone:
		var new_position = tracking_bone.global_position
		new_position.y = global_position.y  # Maintain the original y position
		global_position = new_position
		
func set_ragdoll_collision(enable: bool) -> void:
	for bone in physics_skeleton.get_children():
		if bone is PhysicalBone3D:
			if enable:
				# Enable collision layer 1 and mask 1
				bone.collision_mask |= 1
			else:
				# Disable collision layer 1 and mask 1
				bone.collision_mask &= ~1
	# Reset the physics skeleton to match the animated skeleton
	#reset_skeleton_pose()
	
func push_rigid_bodies() -> void:
	# Pushing RigidBody3Ds
	for col_idx : int in get_slide_collision_count():
		var col : KinematicCollision3D = get_slide_collision(col_idx)
		if col.get_collider() is RigidBody3D:
			col.get_collider().apply_central_impulse( - col.get_normal() * BODY_PUSH_FORCE)
			
func weight_speed_multiplier() -> float:
	# Parent implementation
	return 1.0
	
func _on_death() -> void:
	print(self, " just died... ")
	is_dead = true

#func _on_body_entered(body: Node3D) -> void:
	## Using this check to only call interactions on other Cogito Objects. #TODO: could be a better check...
	#if body.get("properties"):
		#properties.check_for_systemic_reactions(body)
