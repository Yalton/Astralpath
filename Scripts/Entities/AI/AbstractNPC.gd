extends AbstractEntity
class_name AbstractNPC

@onready var navigation_agent : NavigationAgent3D = $NavigationAgent3D

@export_group("Components")
@export var ai_component: AIComponent
@export var movement_component: MovementComponent
@export var navigation_component: NavigationComponent
@export var detection_component: DetectionComponent
#@export var animation_player: AnimationPlayer

signal director_instruction_received(instruction: String, data: Dictionary)

var director: Director

var path: PackedVector3Array

#var target : Node3D = null
#var investigation_target : Vector3 = Vector3.ZERO

var debug_intended_velocity: Vector3 = Vector3.ZERO
var debug_actual_velocity: Vector3 = Vector3.ZERO

@export_group("Debug")

@export var debug_draw: bool = true
@export var debug_draw_scale: float = 1.0

func _ready() -> void:
	super._ready()
	initialize_components()

func initialize_components() -> void:
	if navigation_component:
		navigation_component.initialize(self)
	#if movement_component:
		#movement_component.initialize(self)
	#if detection_component:
		#detection_component.initialize(self)
	if ai_component:
		ai_component.initialize(self)

func is_on_ground() -> bool:
	if ground_check.is_colliding():
		return true
	return false
	
func _physics_process(delta: float) -> void:
	if is_dead:
		return
		
	if movement_component:
		if knockback_ragdolled:
			process_knockback(delta)
		elif is_knocked_back:
			process_knockback(delta)
		elif movement_component.is_moving and is_on_ground():
			var next_position = navigation_component.get_next_path_position()
			movement_component.move_towards_target(navigation_component.navigation_agent, next_position, delta)
		else:
			velocity.x = 0
			velocity.z = 0
			
		if in_water:
			movement_component.process_water_movement(delta, water_surface_y, float_force, water_drag)
	
	if !knockback_ragdolled:
		velocity.y -= gravity * delta
		
	move_and_slide()
	push_rigid_bodies()
	draw_debug()
	#update_animation()



func draw_debug() -> void:
	if debug_draw:
		var current_position : Vector3 = global_transform.origin
		
		DebugDraw3D.clear_all()
		
		# Draw intended velocity vector
		var intended_end : Vector3 = current_position + debug_intended_velocity * debug_draw_scale
		DebugDraw3D.draw_line(current_position, intended_end, Color.GREEN)
		DebugDraw3D.draw_sphere(intended_end, 0.1, Color.GREEN)
		
		# Draw actual velocity vector
		var actual_end : Vector3 = current_position + velocity * debug_draw_scale
		DebugDraw3D.draw_line(current_position, actual_end, Color.BLUE)
		DebugDraw3D.draw_sphere(actual_end, 0.1, Color.BLUE)
		## Draw target position
		#var target_position = navigation_agent.get_target_position()
		#DebugDraw3D.draw_sphere(target_position, 0.2, Color.BLUE)

func foostep_sound_player() -> void: 
	# FOOTSTEP SOUNDS SYSTEM = CHECK IF ON GROUND AND MOVING
	if is_on_floor() and velocity.length() >= 0.2:
			
		if can_play_footstep && is_moving && is_on_ground():
			#dynamic volume for footsteps
			if is_walking:
				footstep_player.volume_db = walk_volume_db
			elif is_sprinting:
				footstep_player.volume_db = sprint_volume_db
			footstep_surface_detector.play_footstep()
				
			can_play_footstep = false

#func update_animation() -> void:
	#if updating_anim_allowed and !knockback_ragdolled and animation_player: 
		#var target_animation : String = anim_idle
		#
		#if movement_component.is_moving and velocity.length() > 1:
			#if movement_component.is_sprinting:
				#target_animation = anim_sprint
			#elif movement_component.is_walking:
				#target_animation = anim_walk
#
#
		## Check if the target animation is different from the current one
		#if target_animation != animation_player.current_animation:
			#animation_player.stop()
			#
			## If it's different, start the new animation and blend from the current one
			#animation_player.play(target_animation)
			#
			#animation_player.play()
		#elif !animation_player.is_playing():
			#animation_player.play(target_animation)
		#
		##animation_player.play()
	#
	#else: 
		#print ("Cannot update animation updating_anim_allowed: ", updating_anim_allowed, " knockback_ragdolled: ", knockback_ragdolled, " animation_player: " ,animation_player)
#



#######################
## Virtual Functions ##
#######################

func update_state(_delta : float)  -> void:
	pass

func execute_state(_delta : float)  -> void:
	pass

###################################
## Behavior Assistance Functions
##################################
