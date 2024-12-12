class_name Player
extends AbstractEntity


signal menu_pressed(player_interaction_component: PlayerInteractionComponent) # Used to exit out other interfaces when ESC/Menu is pressed.
signal toggle_inventory_interface()
signal player_state_loaded()
signal interacting_with_ui(is_interacting: bool)
signal toggled_interface(is_showing_ui: bool) # Used to hide UI elements like the crosshair when another interface is active (like a container or readable)
signal visibility_change(visibility_map: Dictionary)
signal animation_state_changed(animation_state: Dictionary)



@export var FREECAM_SPEED: float = 10.0
@export var FREECAM_MOUSE_SENSITIVITY: float = 0.05


#region Onready Node References
@onready var kick_timer: Timer = $Timers/KickTimer
@onready var audio_player: AudioStreamPlayer3D = $Audio/AudioPlayer
@onready var player_interaction_component: PlayerInteractionComponent = $PlayerInteractionComponent
@onready var head: Node3D = $BoneAttachments/HeadAttachment/Head
@onready var eyes: Node3D = $BoneAttachments/HeadAttachment/Head/Eyes
@onready var camera: Camera3D = $BoneAttachments/HeadAttachment/Head/Eyes/Camera
@onready var standing_collision_shape: CollisionShape3D = $StandingCollisionShape
@onready var crouching_collision_shape: CollisionShape3D = $CrouchingCollisionShape
@onready var crouch_raycast: RayCast3D = $RayCasts/CrouchRayCast
@onready var sliding_timer: Timer = $Timers/SlidingTimer
#endregion

@export var inventory_data: InventoryPD

@export_group("External Scene Setup")
@export var pause_menu: NodePath
@export var player_hud: NodePath
@export var player_shader_controller: PlayerShaderController
@export var dev_console: DevConsole


@export_group("IK Settings")
@export var upper_spine_rotation: SkeletonIK3D
@export var right_hand_ik: SkeletonIK3D
@export var left_hand_ik: SkeletonIK3D
@export var spine_ik3d_Tracker: Marker3D
@export var head_hitbox: HeadHitboxComponent


#region Audio
@export_group("Audio")
@export var slide_sound: AudioStream
var slide_audio_player: AudioStreamPlayer3D
#endregion

#region Movement Properties
@export_group("Movement Properties")
@export var CROUCH_JUMP_VELOCITY: float = 3.0
@export var CROUCHING_SPEED: float = 3.0
@export var CROUCHING_DEPTH: float = -0.9
@export var CAN_CROUCH_JUMP: bool = true
@export var MOUSE_SENS: float = 0.25
@export var AIR_LERP_SPEED: float = 6.0
@export var FREE_LOOK_TILT_AMOUNT: float = 5.0
@export var SLIDING_SPEED: float = 5.0
@export var SLIDE_JUMP_MOD: float = 1.5
@export var disable_roll_anim: bool = false
@export var CAN_BUNNYHOP: bool = true
@export var BUNNY_HOP_ACCELERATION: float = 0.1
@export var INVERT_Y_AXIS: bool = false
@export var PLAYER_PUSH_FORCE: float = 1.3
#endregion

#region Headbob Properties
@export_group("Headbob Properties")
@export_enum("Minimal:0.1", "Average:0.7", "Full:1") var HEADBOBBLE: int
@export var WIGGLE_ON_WALKING_INTENSITY: float = 0.03
@export var WIGGLE_ON_WALKING_SPEED: float = 12.0
@export var WIGGLE_ON_SPRINTING_INTENSITY: float = 0.05
@export var WIGGLE_ON_SPRINTING_SPEED: float = 16.0
@export var WIGGLE_ON_CROUCHING_INTENSITY: float = 0.08
@export var WIGGLE_ON_CROUCHING_SPEED: float = 8.0
#endregion

#region Stair Handling
@export_group("Stair Handling")
@export var step_height_camera_lerp: float = 2.5
@export var STEP_HEIGHT_DEFAULT: Vector3 = Vector3(0, 0.5, 0)
@export var STEP_MAX_SLOPE_DEGREE: float = 0.0
#endregion

#region Ladder Handling
@export_group("Ladder Handling")
@export var CAN_SPRINT_ON_LADDER: bool = false
@export var LADDER_SPEED: float = 2.0
@export var LADDER_SPRINT_SPEED: float = 3.3
@export var LADDER_COOLDOWN: float = 0.5
const LADDER_JUMP_SCALE: float = 0.5
#endregion

#region Gamepad Properties
#@export_group("Gamepad Properties")
#@export var JOY_DEADZONE: float = 0.25
#@export var JOY_V_SENS: float = 2
#@export var JOY_H_SENS: float = 2
#endregion

#region State Variables
@export_group("State Variables")
@export var has_kicked: bool = false
var is_showing_ui: bool = false
var on_ladder: bool = false
var ladder_on_cooldown: bool = false
var jumped: bool = false
var is_step: bool = false
var is_interacting_with_ui: bool = false
var is_free_looking: bool = false
var stand_after_roll: bool = false
var is_movement_paused: bool = false
var is_rotating_object: bool = false
var noclip_enabled: bool = false
var jumped_from_slide: bool = false
var is_idle: bool = false
var has_jumped: bool = false
var is_falling: bool = false
var is_sliding: bool = false
var is_on_ladder: bool = false
var is_jumping: bool = false
var holding_item: bool = false
#endregion

#region Movement Variables
var slide_vector: Vector2 = Vector2.ZERO
var wiggle_vector: Vector2 = Vector2.ZERO
var wiggle_index: float = 0.0
var wiggle_current_intensity: float = 0.0
var bunny_hop_speed: float = SPRINTING_SPEED
var last_velocity: Vector3 = Vector3.ZERO
var noclip_speed: float = 10.0
var movement_speed: float = 0.0
var vertical_velocity: float = 0.0
#endregion

#region Stair Handling Variables
var step_check_height: Vector3 = STEP_HEIGHT_DEFAULT / STEP_CHECK_COUNT
var gravity_vec: Vector3 = Vector3.ZERO
var head_offset: Vector3 = Vector3.ZERO
var snap: Vector3 = Vector3.ZERO
#endregion

#region Constants
const STEP_CHECK_COUNT: int = 2
const WALL_MARGIN: float = 0.001
#endregion

var freecam_enabled: bool = false
var original_camera_transform: Transform3D
var freecam_velocity: Vector3 = Vector3.ZERO
var original_player_rotation: Quaternion

##region Input Variables
#var joystick_h_event: InputEvent
#var joystick_v_event: InputEvent
##endregion

#region Configuration
var config: ConfigFile = ConfigFile.new()
#endregion

#region Player Attributes
var player_attributes: Dictionary
var stamina_attribute: EntityAttribute = null
var visibility_attribute: EntityAttribute
var air_attribute: EntityAttribute
#endregion

#region Visibility Map
var visibility_map: Dictionary = {
	"is_standing": 0,
	"is_illuminated": 0,
	"has_kicked": 0,
	"is_sliding": 0,
	"is_walking": 0,
	"is_running": 0,
	"is_jumping": 0,
	"is_crouching": 0,
	"is_standing_still": 0,
	"is_in_shadow": 0
}
#endregion

#region AnimationState Map
var animation_state: Dictionary = {
	"is_grounded": false,
	"is_idle": false,
	"is_walking": false,
	"is_sprinting": false,
	"is_jumping": false,
	"is_falling": false,
	"is_crouching": false,
	"is_sliding": false,
	"in_water": false,
	"is_swimming": false,
	"has_kicked": false,
	"is_interacting_with_ui": false,
	"is_holding_item": false
}
#endregion

#region Performance Optimization
@onready var footstep_interval_change_velocity_square: float = footstep_interval_change_velocity * footstep_interval_change_velocity
@onready var _params: PhysicsTestMotionParameters3D = PhysicsTestMotionParameters3D.new()
@onready var self_rid: RID = self.get_rid()
@onready var test_motion_result: PhysicsTestMotionResult3D = PhysicsTestMotionResult3D.new()
#endregion

@onready var head_collision_shape: CollisionShape3D = $HeadCollisionShape

@onready var first_person_cam_pos := Vector3(0, 0, 0);
@onready var third_person_cam_pos := Vector3(0, 0, -4);
@onready var first_person_active: bool = true
@onready var freecam_pivot: Node3D = $FreecamPivot

var target_spine_rotation: float = 0.0
var current_spine_rotation: float = 0.0

func _ready() -> void:
	super._ready()
	# Basic setup
	self.add_to_group("player")
	setup_water_signals()
	setup_node_references()
	setup_player_interaction()
	upper_spine_rotation.start()
	if camera.position == first_person_cam_pos:
		first_person_active = true
	else:
		first_person_active = false
	# Scene and input setup
	SceneManager._current_player_node = self
	randomize()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	# Developer console setup
	setup_dev_console()
	# Player attributes setup
	setup_player_attributes()
	# Pause menu setup
	setup_pause_menu()
	#kick_timer.timeout.connect(_on_kick_timer_timeout)
	#add_child(freecam_pivot)
	freecam_pivot.set_as_top_level(true)

	# Set up head collision shape
	if head_hitbox and head_hitbox.get_node("HeadCollisionShape"):
		var original_shape = head_hitbox.get_node("HeadCollisionShape")
		#head_collision_shape.shape = original_shape.shape.duplicate()
		update_head_collision_position()
	else:
		push_error("Player: HeadHitboxComponent or its CollisionShape3D not found")
		
	# Deferred audio setup
	call_deferred("slide_audio_init")

func setup_water_signals() -> void:
	if not is_connected("on_water_enter", Callable(self, "_on_water_enter")):
		connect("on_water_enter", Callable(self, "_on_water_enter"))
	if not is_connected("on_water_exit", Callable(self, "_on_water_exit")):
		connect("on_water_exit", Callable(self, "_on_water_exit"))

func setup_node_references() -> void:
	jump_timer = $Timers/JumpCooldownTimer
	footstep_player = $Audio/FootstepPlayer
	footstep_surface_detector = $Audio/FootstepPlayer
	#player_interaction_component.interaction_raycast = $BoneAttachments/HeadAttachment/Head/Eyes/Camera/InteractionRaycast

func setup_player_interaction() -> void:
	player_interaction_component.exclude_player(get_rid())
	player_interaction_component.is_rotating_object.connect(_on_is_rotating_object)
	find_properties()
	print("Player interaction setup complete. Interaction raycast: ", player_interaction_component.interaction_raycast)

func setup_dev_console() -> void:
	if dev_console:
		dev_console.console_closed.connect(_on_console_closed)

func setup_player_attributes() -> void:
	# Grab all attached player attributes
	for attribute in find_children("", "EntityAttribute", false):
		player_attributes[attribute.attribute_name] = attribute
		print("Attribute found: ", attribute.attribute_name)
	
	# Setup specific attributes
	setup_health_attribute()
	setup_stamina_attribute()
	setup_visibility_attribute()
	setup_air_attribute()
	setup_sanity_attribute()

func setup_health_attribute() -> void:
	var health_attribute: EntityAttribute = player_attributes.get("health")
	if health_attribute:
		health_attribute.death.connect(_on_death)

func setup_stamina_attribute() -> void:
	stamina_attribute = player_attributes.get("stamina")

func setup_visibility_attribute() -> void:
	visibility_attribute = player_attributes.get("visibility")

func setup_air_attribute() -> void:
	air_attribute = player_attributes.get("air")

func setup_sanity_attribute() -> void:
	var sanity_attribute: EntityAttribute = player_attributes.get("sanity")
	if sanity_attribute and visibility_attribute:
		visibility_attribute.attribute_changed.connect(sanity_attribute.on_visibility_changed)
		visibility_attribute.check_current_visibility()

func setup_pause_menu() -> void:
	if pause_menu:
		var pause_menu_node: Node = get_node(pause_menu)
		pause_menu_node.resume.connect(_on_pause_menu_resume)
		pause_menu_node.close_pause_menu()
	else:
		print("Player has no reference to pause menu.")
		
func slide_audio_init() -> void:
	#setup sound effect for sliding
	slide_audio_player = Audio.play_sound_3d(slide_sound, false)
	slide_audio_player.reparent(self, false)

# Use these functions to manipulate player attributes.
func increase_attribute(attribute_name: String, value: float, value_type: ConsumableItemPD.ValueType) -> bool:
	var attribute: EntityAttribute = player_attributes.get(attribute_name)
	if not attribute:
		print("Player.gd increase attribute: Attribute not found")
		return false
	if value_type == ConsumableItemPD.ValueType.CURRENT:
		if attribute.value_current == attribute.value_max:
			return false
		attribute.add(value)
		return true
	elif value_type == ConsumableItemPD.ValueType.MAX:
		attribute.value_max += value
		attribute.add(value)
		return true
	return false

func decrease_attribute(attribute_name: String, value: float) -> void:
	var attribute: EntityAttribute = player_attributes.get(attribute_name)
	if not attribute:
		print("Player.gd decrease attribute: Attribute not found")
		return
	attribute.subtract(value)

func _input(event: InputEvent) -> void:

	if event.is_action_pressed("toggle_freecam"):
		toggle_freecam()
	
	if freecam_enabled and event is InputEventMouseMotion:
		rotate_freecam(event.relative)
		
	if event is InputEventMouseMotion and !is_movement_paused and !is_rotating_object and !freecam_enabled:
		# Horizontal rotation
		rotate_y(deg_to_rad(-event.relative.x * MOUSE_SENS))

		# Vertical rotation (spine IK)
		var vertical_rotation = event.relative.y * MOUSE_SENS * 0.03
		if INVERT_Y_AXIS:
			vertical_rotation = -vertical_rotation

		# Calculate the ratio of vertical to horizontal movement
		var movement_ratio = abs(event.relative.y) / (abs(event.relative.x) + 0.001) # Adding 0.001 to avoid division by zero
		
		# Define a threshold for when we consider the movement to be primarily horizontal
		const HORIZONTAL_THRESHOLD = 0.5
		
		# Apply damping if the movement is primarily horizontal
		if movement_ratio < HORIZONTAL_THRESHOLD:
			vertical_rotation *= movement_ratio / HORIZONTAL_THRESHOLD

		# Apply a dead zone for very small vertical movements
		const VERTICAL_DEADZONE = 0.008
		if abs(vertical_rotation) < VERTICAL_DEADZONE:
			vertical_rotation = 0
		target_spine_rotation = clamp(target_spine_rotation + rad_to_deg(vertical_rotation), -100, 100)

		#var new_rotation = spine_ik3d_Tracker.rotation_degrees.x + rad_to_deg(vertical_rotation)
		#new_rotation = clamp(new_rotation, -100, 100)
		#spine_ik3d_Tracker.rotation_degrees.x = new_rotation
		
	# Handle opening the dev console
	if event.is_action_pressed("toggle_console") and !is_dead:
		if GlobalVars.DevMode:
			if !is_showing_ui:
				_on_pause_movement()
				dev_console.open_console()
			elif dev_console.is_console_open:
				dev_console.close_console()
		else:
			pass
				
	# Opens Pause Menu if Menu button is proessed.
	if event.is_action_pressed("menu"):
		if is_showing_ui: # Behaviour when pressing ESC/menu while external UI is open (Readables, Keypad, etc)
			menu_pressed.emit(player_interaction_component)
			if get_node(player_hud).inventory_interface.is_inventory_open: # Behaviour when pressing ESC/menu while Inventory is open
				toggle_inventory_interface.emit()
		elif !is_movement_paused and !is_dead:
			_on_pause_movement()
			get_node(pause_menu).open_pause_menu()

	if event.is_action_pressed("player_kick") and !is_dead and !is_crouching and !is_movement_paused:
		has_kicked = true
		kick_timer.start()
		
	# Open/closes Inventory if Inventory button is pressed
	if event.is_action_pressed("inventory") and !is_dead:
		if !is_showing_ui: # Making sure now external UI is open.
			toggle_inventory_interface.emit()
		elif is_showing_ui and get_node(player_hud).inventory_interface.is_inventory_open: # Making sure Inventory is open, and if yes, close it.
			toggle_inventory_interface.emit()

func params(transform3d, motion) -> PhysicsTestMotionParameters3D:
	@warning_ignore("shadowed_variable")
	var params: PhysicsTestMotionParameters3D = _params
	params.from = transform3d
	params.motion = motion
	params.recovery_as_collision = true
	return params

func test_motion(transform3d: Transform3D, motion: Vector3) -> bool:
	return PhysicsServer3D.body_test_motion(self_rid, params(transform3d, motion), test_motion_result)

func ladder_buffer_finished() -> void:
	ladder_on_cooldown = false

func _physics_process(delta: float) -> void:
	update_state_vars()
	update_visibility()
	update_head_collision_position()

	# Smooth spine rotation
	current_spine_rotation = lerp(current_spine_rotation, target_spine_rotation, delta * 15.0)  # Adjust 10.0 to change smoothing speed
	spine_ik3d_Tracker.rotation_degrees.x = current_spine_rotation
	
	if is_interacting_with_ui:
		return
	if GlobalVars.NoclipAllowed and Input.is_action_just_pressed("noclip"):
		toggle_noclip()
	if noclip_enabled:
		process_noclip(delta)
	if in_water:
		process_water_movement(delta)
		update_underwater_effect()
	elif player_shader_controller.underwater_effect_active:
		player_shader_controller.disable_underwater_effect()
	if dev_console.is_console_open:
		return # Skip movement processing when console is open
	if freecam_enabled:
		process_freecam(delta)
	elif !is_interacting_with_ui and !noclip_enabled and !in_water and !dev_console.is_console_open:
		var is_falling: bool = false
		
		# Getting input direction
		var input_dir: Vector2
		if !is_movement_paused:
			input_dir = Input.get_vector("left", "right", "forward", "back")
		else:
			input_dir = Vector2.ZERO
		
		var crouched_jump: bool = false
		if is_on_floor():
			# reset our slide-jump state
			jumped_from_slide = false
		else:
			# if we're jumping from a pure crouch (no slide), then we want to lock our crouch state
			crouched_jump = is_crouching and not jumped_from_slide
		
		if crouched_jump or (not jumped_from_slide and is_on_floor() and Input.is_action_pressed("crouch") and !is_movement_paused or crouch_raycast.is_colliding()):
			# should we be sliding?
			if is_sprinting and input_dir != Vector2.ZERO and is_on_floor():
				sliding_timer.start()
				slide_vector = input_dir
			elif !Input.is_action_pressed("sprint"):
				sliding_timer.stop()
			
			# are we sliding or slide-jumping? if so, don't adjust our speed
			if not jumped_from_slide and sliding_timer.is_stopped():
				current_speed = lerp(current_speed, CROUCHING_SPEED, delta * LERP_SPEED)
			
			#head.position.y = lerp(head.position.y, CROUCHING_DEPTH, delta * LERP_SPEED)
			standing_collision_shape.disabled = true
			crouching_collision_shape.disabled = false
			wiggle_current_intensity = WIGGLE_ON_CROUCHING_INTENSITY
			wiggle_index += WIGGLE_ON_CROUCHING_SPEED * delta
			is_walking = is_walking
			is_sprinting = false
			is_crouching = true
		else:
			#head.position.y = lerp(head.position.y, 0.0, delta * LERP_SPEED)
			if head.position.y < CROUCHING_DEPTH / 4:
				# still transitioning from state
				crouching_collision_shape.disabled = false
				standing_collision_shape.disabled = true
			else:
				standing_collision_shape.disabled = false
				crouching_collision_shape.disabled = true
			sliding_timer.stop()
			# Prevent sprinting if player is out of stamina.
			if Input.is_action_pressed("sprint") and stamina_attribute and stamina_attribute.value_current > 0:
				if !Input.is_action_pressed("jump") and CAN_BUNNYHOP:
					bunny_hop_speed = SPRINTING_SPEED
					current_speed = lerp(current_speed, bunny_hop_speed, delta * LERP_SPEED)
				elif !Input.is_action_pressed("jump") and !CAN_BUNNYHOP:
					current_speed = lerp(current_speed, SPRINTING_SPEED, delta * LERP_SPEED)
				wiggle_current_intensity = WIGGLE_ON_SPRINTING_INTENSITY * HEADBOBBLE
				wiggle_index += WIGGLE_ON_SPRINTING_SPEED * delta
				is_walking = false
				is_sprinting = true
				is_crouching = false
			elif Input.is_action_pressed("sprint") and !stamina_attribute:
				if !Input.is_action_pressed("jump") and CAN_BUNNYHOP:
					bunny_hop_speed = SPRINTING_SPEED
					current_speed = lerp(current_speed, bunny_hop_speed, delta * LERP_SPEED)
				elif !Input.is_action_pressed("jump") and !CAN_BUNNYHOP:
					current_speed = lerp(current_speed, SPRINTING_SPEED, delta * LERP_SPEED)
				wiggle_current_intensity = WIGGLE_ON_SPRINTING_INTENSITY * HEADBOBBLE
				wiggle_index += WIGGLE_ON_SPRINTING_SPEED * delta
				is_walking = false
				is_sprinting = true
				is_crouching = false
			else:
				current_speed = lerp(current_speed, WALKING_SPEED, delta * LERP_SPEED)
				wiggle_current_intensity = WIGGLE_ON_WALKING_INTENSITY * HEADBOBBLE
				wiggle_index += WIGGLE_ON_WALKING_SPEED * delta
				is_walking = true
				is_sprinting = false
				is_crouching = false
		
		###region STAIR FLOOR SNAP
		#jumping and gravity
		if is_on_floor():
			snap = -get_floor_normal()
			gravity_vec = Vector3.ZERO
		else:
			snap = Vector3.DOWN
			gravity_vec = Vector3.DOWN * gravity * delta
		###endregion
		
		if not is_on_floor():
			snap = Vector3.DOWN
			velocity.y -= gravity * delta
			pass
			
		if sliding_timer.is_stopped() and input_dir != Vector2.ZERO:
			wiggle_vector.y = sin(wiggle_index)
			wiggle_vector.x = sin(wiggle_index / 2) + 0.5
			eyes.position.y = lerp(
				eyes.position.y,
				wiggle_vector.y * (wiggle_current_intensity / 2.0),
				delta * LERP_SPEED
			)
			eyes.position.x = lerp(
				eyes.position.x,
				wiggle_vector.x * wiggle_current_intensity,
				delta * LERP_SPEED
			)
		else:
			snap = -get_floor_normal()
			eyes.position.y = lerp(eyes.position.y, 0.0, delta * LERP_SPEED)
			eyes.position.x = lerp(eyes.position.x, 0.0, delta * LERP_SPEED)
			if is_on_floor() and last_velocity.y <= -7.5:
				#head.position.y = lerp(head.position.y, CROUCHING_DEPTH, delta * LERP_SPEED)
				standing_collision_shape.disabled = false
				crouching_collision_shape.disabled = true
			
			# Taking fall damage
			if is_on_floor() and fall_damage > 0 and last_velocity.y <= fall_damage_threshold:
				#health_component.subtract(fall_damage)
				decrease_attribute("health", fall_damage)
		
		if Input.is_action_pressed("jump") and !is_movement_paused and is_on_floor() and jump_timer.is_stopped():
			jump_timer.start() # prevent spam
			var doesnt_need_stamina: bool = not stamina_attribute or stamina_attribute.value_current >= stamina_attribute.jump_exhaustion
			var crouch_jump: bool = not is_crouching or CAN_CROUCH_JUMP
			
			var jump_vel: float = CROUCH_JUMP_VELOCITY if is_crouching else JUMP_VELOCITY
			
			if doesnt_need_stamina and crouch_jump:
				# If Stamina Component is used, this checks if there's enough stamina to jump and denies it if not.
				if stamina_attribute:
					decrease_attribute("stamina", stamina_attribute.jump_exhaustion)
				snap = Vector3.ZERO
				is_falling = true
				
				audio_player.stream = jump_sound
				audio_player.play_sound()
				if !sliding_timer.is_stopped():
					# if we're doing a slide jump, use our standard JUMP_VELOCITY
					velocity.y = JUMP_VELOCITY * SLIDE_JUMP_MOD
					jumped_from_slide = true
					sliding_timer.stop()
					DebugLogging.log_message(["Jumping from slide; Y Velocity is: ", velocity.y])
				else:
					velocity.y = jump_vel
					DebugLogging.log_message(["Jumping; Y Velocity is: ", velocity.y])
				
				# Apply upward force to the player's position
			
				if platform_on_leave != PLATFORM_ON_LEAVE_DO_NOTHING:
					var platform_velocity: Vector3 = get_platform_velocity()
					# TODO: Make PLATFORM_ON_LEAVE_ADD_VELOCITY work... somehow. 
					# Velocity X and Z gets overridden later, so you immediately lose the velocity
					if PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY:
						platform_velocity.x = 0
						platform_velocity.z = 0
					velocity += platform_velocity
				
				if is_sprinting and CAN_BUNNYHOP:
					bunny_hop_speed += BUNNY_HOP_ACCELERATION
				elif is_sprinting and !CAN_BUNNYHOP:
					SPRINTING_SPEED += SPRINTING_SPEED
				
				if is_crouching:
					#temporarily switch colliders to process jump correctly
					standing_collision_shape.disabled = false
					crouching_collision_shape.disabled = true
			elif not doesnt_need_stamina:
				print("Not enough stamina to jump.")

		if sliding_timer.is_stopped():
			if is_on_floor():
				direction = lerp(
					direction,
					(transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(),
					delta * LERP_SPEED
				)
			elif input_dir != Vector2.ZERO:
				direction = lerp(
					direction,
					(transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized(),
					delta * AIR_LERP_SPEED
				)
		else:
			direction = (transform.basis * Vector3(slide_vector.x, 0.0, slide_vector.y)).normalized()
			current_speed = (sliding_timer.time_left / sliding_timer.wait_time + 0.5) * SLIDING_SPEED
		
		current_speed = clamp(current_speed, 0.5, 12.0)
		
		## KNOCKBACK Method
		if is_knocked_back:
			process_knockback(delta)
		else:
			if direction:
				velocity.x = direction.x * current_speed
				velocity.z = direction.z * current_speed
			else:
				velocity.x = move_toward(velocity.x, 0, current_speed)
				velocity.z = move_toward(velocity.z, 0, current_speed)
			
			last_velocity = velocity
			
		if on_ladder:
			_process_on_ladder(delta)
			return
		
		stair_handling(delta, is_falling)
		footstep_player_function()
		push_rigid_bodies()
		move_and_slide()

func process_water_movement(delta: float) -> void:
	# Implement your water-specific movement logic here
	var water_depth = water_surface_y - global_position.y
	print("Player is in water water_depth : ", water_depth)
	# Apply buoyancy
	if water_depth > 0:
		velocity.y += float_force * delta
		
	# Apply water drag
	velocity *= (1.0 - water_drag * delta)
	
	# Modify gravity effect
	velocity.y -= gravity * delta * 0.3 # Reduced gravity effect in water
	
	# Handle swimming movement
	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * swim_speed
		velocity.z = direction.z * swim_speed
	else:
		velocity.x = 0
		velocity.z = 0
	
	# Allow vertical movement while swimming
	if Input.is_action_pressed("jump"):
		if water_depth > 0:
			velocity.y = swim_speed
	elif Input.is_action_pressed("crouch"):
		velocity.y = -swim_speed
	
	move_and_slide()

func toggle_noclip() -> void:
	noclip_enabled = !noclip_enabled
	if noclip_enabled:
		# Disable collision shapes and gravity
		standing_collision_shape.disabled = true
		crouching_collision_shape.disabled = true
		set_collision_layer_value(1, false)
		set_collision_mask_value(1, false)
		gravity = 0
	else:
		# Re-enable collision shapes and gravity
		standing_collision_shape.disabled = false
		set_collision_layer_value(1, true)
		set_collision_mask_value(1, true)
		gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
		
func process_noclip(delta: float) -> void:
	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var vertical_input = Input.get_axis("crouch", "jump") # Use crouch and jump for up/down movement
	direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	direction.y = vertical_input
	if Input.is_action_pressed("sprint"):
		if direction:
			velocity = direction * noclip_speed * 2
		else:
			velocity = Vector3.ZERO
	else:
		if direction:
			velocity = direction * noclip_speed
		else:
			velocity = Vector3.ZERO

	# Move the player without doing collision checks
	global_translate(velocity * delta)
	
func stair_handling(delta: float, is_falling: bool) -> void:
	if jump_timer.is_stopped():
		# STAIR HANDLING
		is_step = false
		
		if gravity_vec.y >= 0:
			for i in range(STEP_CHECK_COUNT):
				var step_height: Vector3 = STEP_HEIGHT_DEFAULT - i * step_check_height
				var transform3d: Transform3D = global_transform
				var motion: Vector3 = step_height
				
				var is_player_collided: bool = test_motion(transform3d, motion)
				
				if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).y < 0:
					continue
				
				if not is_player_collided:
					transform3d.origin += step_height
					motion = velocity * delta
					is_player_collided = test_motion(transform3d, motion)
					if not is_player_collided:
						transform3d.origin += motion
						motion = -step_height
						is_player_collided = test_motion(transform3d, motion)
						if is_player_collided:
							if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).angle_to(Vector3.UP) <= deg_to_rad(STEP_MAX_SLOPE_DEGREE):
								head_offset = -test_motion_result.get_remainder()
								is_step = true
								global_transform.origin += -test_motion_result.get_remainder()
								break
					else:
						var wall_collision_normal: Vector3 = test_motion_result.get_collision_normal(0)

						transform3d.origin += test_motion_result.get_collision_normal(0) * WALL_MARGIN
						motion = (velocity * delta).slide(wall_collision_normal)
						is_player_collided = test_motion(transform3d, motion)
						if not is_player_collided:
							transform3d.origin += motion
							motion = -step_height
							is_player_collided = test_motion(transform3d, motion)
							if is_player_collided:
								if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).angle_to(Vector3.UP) <= deg_to_rad(STEP_MAX_SLOPE_DEGREE):
									head_offset = -test_motion_result.get_remainder()
									is_step = true
									global_transform.origin += -test_motion_result.get_remainder()
									break
				else:
					var wall_collision_normal: Vector3 = test_motion_result.get_collision_normal(0)
					transform3d.origin += test_motion_result.get_collision_normal(0) * WALL_MARGIN
					motion = step_height
					is_player_collided = test_motion(transform3d, motion)
					if not is_player_collided:
						transform3d.origin += step_height
						motion = (velocity * delta).slide(wall_collision_normal)
						is_player_collided = test_motion(transform3d, motion)
						if not is_player_collided:
							transform3d.origin += motion
							motion = -step_height
							is_player_collided = test_motion(transform3d, motion)
							if is_player_collided:
								if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).angle_to(Vector3.UP) <= deg_to_rad(STEP_MAX_SLOPE_DEGREE):
									head_offset = -test_motion_result.get_remainder()
									is_step = true
									global_transform.origin += -test_motion_result.get_remainder()
									break
		
		if not is_step and is_on_floor():
			var step_height: Vector3 = STEP_HEIGHT_DEFAULT
			var transform3d: Transform3D = global_transform
			var motion: Vector3 = velocity * delta
			var is_player_collided: bool = test_motion(transform3d, motion)
			
			if not is_player_collided:
				transform3d.origin += motion
				motion = -step_height
				is_player_collided = test_motion(transform3d, motion)
				if is_player_collided:
					if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).angle_to(Vector3.UP) <= deg_to_rad(STEP_MAX_SLOPE_DEGREE):
						head_offset = test_motion_result.get_travel()
						is_step = true
						global_transform.origin += test_motion_result.get_travel()
				else:
					is_falling = true
			else:
				if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).y == 0:
					var wall_collision_normal: Vector3 = test_motion_result.get_collision_normal(0)
					transform3d.origin += test_motion_result.get_collision_normal(0) * WALL_MARGIN
					motion = (velocity * delta).slide(wall_collision_normal)
					is_player_collided = test_motion(transform3d, motion)
					if not is_player_collided:
						transform3d.origin += motion
						motion = -step_height
						is_player_collided = test_motion(transform3d, motion)
						if is_player_collided:
							if test_motion_result.get_collision_count() > 0 and test_motion_result.get_collision_normal(0).angle_to(Vector3.UP) <= deg_to_rad(STEP_MAX_SLOPE_DEGREE):
								head_offset = test_motion_result.get_travel()
								is_step = true
								global_transform.origin += test_motion_result.get_travel()
						else:
							is_falling = true

func enter_ladder(ladder: CollisionShape3D, ladderDir: Vector3) -> void:
	# called by ladder_area.gd
	# try and capture player's intent based on where they're looking
	var look_vector: Basis = camera.get_camera_transform().basis
	var looking_away: bool = look_vector.z.dot(ladderDir) < 0.33
	var looking_down: bool = look_vector.z.dot(Vector3.UP) > 0.5
	if looking_down or not looking_away:
		var offset: Vector3 = (global_position - ladder.global_position)
		if offset.dot(ladderDir) < -0.1:
			global_translate(ladderDir * offset.length() / 4.0)
		var ladder_timer: SceneTreeTimer = get_tree().create_timer(LADDER_COOLDOWN)
		ladder_timer.timeout.connect(ladder_buffer_finished)
		ladder_on_cooldown = true
		on_ladder = true
		return

### LADDER MOVEMENT
func _process_on_ladder(_delta: float) -> void:
	print("Processing Ladder")
	var input_dir: Vector2
	if !is_movement_paused:
		input_dir = Input.get_vector("left", "right", "forward", "back")
	else:
		input_dir = Vector2.ZERO
	
	var ladder_speed: float = LADDER_SPEED
	
	if CAN_SPRINT_ON_LADDER and Input.is_action_pressed("sprint") and input_dir.length_squared() > 0.1:
		is_sprinting = true
		if stamina_attribute.value_current > 0:
			ladder_speed = LADDER_SPRINT_SPEED
	else:
		is_sprinting = false
		
	var jump: bool = Input.is_action_pressed("jump")

	var look_vector: Basis = camera.get_camera_transform().basis
	var looking_down: bool = look_vector.z.dot(Vector3.UP) > 0.5

	# Applying ladder input_dir to direction
	var y_dir: int = 1 if looking_down else -1
	direction = (transform.basis * Vector3(input_dir.x, input_dir.y * y_dir, 0)).normalized()
	velocity = direction * ladder_speed
	
	if jump:
		velocity += look_vector * Vector3(JUMP_VELOCITY * LADDER_JUMP_SCALE, JUMP_VELOCITY * LADDER_JUMP_SCALE, JUMP_VELOCITY * LADDER_JUMP_SCALE)
	
	# print("Input_dir:", input_dir, ". direction:", direction)
	move_and_slide()
	
	#Step off ladder when on ground
	if is_on_floor() and not ladder_on_cooldown:
		on_ladder = false

func footstep_player_function() -> void:
	if is_on_floor() and velocity.length() >= 0.2:
		if not sliding_timer.is_stopped():
			if !slide_audio_player.playing:
				slide_audio_player.play()

		else:
			if slide_audio_player:
				slide_audio_player.stop()
			
			if can_play_footstep && wiggle_vector.y > 0.9:
				#dynamic volume for footsteps
				if is_walking:
					footstep_player.volume_db = walk_volume_db
				elif is_crouching:
					footstep_player.volume_db = crouch_volume_db
				elif is_sprinting:
					footstep_player.volume_db = sprint_volume_db
				footstep_surface_detector.play_footstep()
					
				can_play_footstep = false
				
			if !can_play_footstep && wiggle_vector.y < 0.9:
				can_play_footstep = true
	elif slide_audio_player:
		slide_audio_player.stop()

func weight_speed_multiplier() -> float:
	# Child implementation
	if player_interaction_component and player_interaction_component.carried_object:
		#var rigid_carry = player_interaction_component.carried_object.get_mass() as RigidBody3D
		var mass: float = player_interaction_component.carried_object.get_mass()
		var max_mass: float = 50.0
		var min_multiplier: float = 0.5
		var multiplier: float = clamp(1 - (mass / max_mass), min_multiplier, 1.0)
		return multiplier
	else:
		return 1.0


func update_state_vars() -> void:
	holding_item = player_interaction_component.equipped_wieldable_item != null or player_interaction_component.is_carrying
	var is_idle = is_on_floor() and velocity.length() < 0.2
	# Update animation variables
	animation_state["is_grounded"] = is_on_floor()
	animation_state["is_idle"] = is_idle
	animation_state["is_walking"] = is_walking and not is_idle
	animation_state["is_sprinting"] = is_sprinting and not is_idle
	animation_state["is_jumping"] = not is_on_floor() and velocity.y > 0
	animation_state["is_falling"] = not is_on_floor() and velocity.y <= 0
	animation_state["is_crouching"] = is_crouching
	animation_state["is_sliding"] = not sliding_timer.is_stopped()
	animation_state["in_water"] =  in_water
	animation_state["is_swimming"] =  in_water and velocity.length() > 0.2
	animation_state["has_kicked"] = has_kicked
	animation_state["is_interacting_with_ui"] = is_interacting_with_ui
	animation_state["is_holding_item"] = holding_item

	# Emit the animation_state_changed signal with the updated animation state
	animation_state_changed.emit(animation_state)
	
	if has_kicked: 
		has_kicked = false
	
	## Debug information for crouch_raycast
	#if crouch_raycast.is_colliding():
		#var collider = crouch_raycast.get_collider()
		#var collision_point = crouch_raycast.get_collision_point()
		#print("Crouch raycast is colliding:")
		#print("  Collider: ", collider.name if collider else "Unknown")
		#print("  Collision point: ", collision_point)
		#print("  Collider type: ", collider.get_class() if collider else "Unknown")
		## If the collider has a parent, print its name too
		#if collider and collider.get_parent():
			#print("  Collider's parent: ", collider.get_parent().name)
	#else:
		#print("Crouch raycast is not colliding with anything.")
		
	# Optional: Print debug information
	#if GlobalVars.DEBUG:
		#print_player_state_table()
		

func update_visibility() -> void:
	# Update visibility map values based on player states and actions
	visibility_map["is_standing"] = is_on_floor() and not is_crouching
	visibility_map["is_illuminated"] = false # Update this based on your game's lighting conditions
	visibility_map["has_kicked"] = has_kicked
	visibility_map["is_sliding"] = is_sliding
	visibility_map["is_walking"] = is_walking
	visibility_map["is_running"] = is_sprinting
	visibility_map["is_jumping"] = not is_on_floor() and velocity.y > 0
	visibility_map["is_crouching"] = is_crouching and not is_sliding
	visibility_map["is_standing_still"] = is_idle
	visibility_map["is_in_shadow"] = false # Update this based on your game's lighting conditions

	# Emit the visibility_changed signal with the updated visibility map
	visibility_change.emit(visibility_map)

	# Emit the visibility_changed signal with the updated visibility map
	#visibility_change.emit(visibility_map)

func print_player_state_table() -> void:
	var table = "[table=2]"
	table += "[cell][b]State[/b][/cell][cell][b]Value[/b][/cell]"
	
	table += add_row("Is Idle", is_idle)
	table += add_row("Is Walking", is_walking)
	table += add_row("Is Sprinting", is_sprinting)
	table += add_row("Is Crouching", is_crouching)
	table += add_row("Is Sliding", is_sliding)
	table += add_row("Has Jumped", has_jumped)
	table += add_row("Is Falling", is_falling)
	table += add_row("Is On Floor", is_on_floor())
	table += add_row("Velocity", velocity)
	table += add_row("Velocity Length", velocity.length())
	table += add_row("Crouch Raycast Colliding", crouch_raycast.is_colliding())
	table += add_row("Sliding Timer Stopped", sliding_timer.is_stopped())
	
	table += "[/table]"
	
	print_rich("\n[center][b]Player State Update[/b][/center]\n" + table)

func add_row(state: String, value) -> String:
	var color = "[color=green]" if value else "[color=red]"
	if value is Vector3:
		color = "[color=yellow]"
	return "[cell]" + state + "[/cell][cell]" + color + str(value) + "[/color][/cell]"
	
func update_underwater_effect() -> void:
	var head_position = camera.global_position.y
	if head_position < water_surface_y and not player_shader_controller.underwater_effect_active:
		player_shader_controller.enable_underwater_effect()
		air_attribute.update_air_state(head_position, water_surface_y)
	elif head_position >= water_surface_y and player_shader_controller.underwater_effect_active:
		player_shader_controller.disable_underwater_effect()
		air_attribute.update_air_state(head_position, water_surface_y)
		
func start_ui_interaction() -> void:
	is_interacting_with_ui = true
	interacting_with_ui.emit(true)

func toggle_cam_perspective() -> void:
	if first_person_active:
		camera.position = third_person_cam_pos
		first_person_active = false
	else:
		camera.position = first_person_cam_pos
		first_person_active = true

func toggle_debug_panel() -> void:
	get_node(player_hud).toggle_debug_panel()

func toggle_hud() -> void:
	get_node(player_hud).toggle_ui_visible()

func _on_death() -> void:
	player_interaction_component.on_death()
	is_dead = true

# Methods to pause input (for Menu or Dialogues etc)
func _on_pause_movement() -> void:
	if !is_movement_paused:
		is_movement_paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_resume_movement() -> void:
	if is_movement_paused:
		is_movement_paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

# reload options user may have changed while paused.
func _reload_options() -> void:
	var err: int = config.load(OptionsConstants.config_file_name)
	if err == 0:
		print("Player.gd: Options reloaded.")
		
		HEADBOBBLE = config.get_value(OptionsConstants.section_name, OptionsConstants.head_bobble_key, 1)
		MOUSE_SENS = config.get_value(OptionsConstants.section_name, OptionsConstants.mouse_sens_key, 0.25)
		INVERT_Y_AXIS = config.get_value(OptionsConstants.section_name, OptionsConstants.invert_vertical_axis_key, true)

func toggle_freecam():
	freecam_enabled = !freecam_enabled
	if freecam_enabled:
		original_camera_transform = camera.global_transform
		original_player_rotation = global_transform.basis.get_rotation_quaternion()
		freecam_pivot.global_transform = camera.global_transform
		camera.reparent(freecam_pivot)
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		camera.global_transform = original_camera_transform
		camera.reparent(eyes)
		global_transform.basis = Basis(original_player_rotation)
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func process_freecam(delta):
	var input_dir = Input.get_vector("left", "right", "forward", "back")
	var vertical_input = Input.get_axis("crouch", "jump")
	
	# Get the camera's forward and right vectors
	var cam_basis = freecam_pivot.global_transform.basis
	var forward = -cam_basis.z
	var right = cam_basis.x
	
	# Remove any vertical component to keep movement horizontal
	forward = forward.slide(Vector3.UP).normalized()
	right = right.slide(Vector3.UP).normalized()
	
	# Calculate movement direction
	var move_direction = (forward * input_dir.y + right * input_dir.x).normalized()
	
	# Apply movement
	freecam_velocity = move_direction * FREECAM_SPEED
	freecam_velocity += Vector3.UP * vertical_input * FREECAM_SPEED
	
	freecam_pivot.global_translate(freecam_velocity * delta)

func rotate_freecam(mouse_motion: Vector2):
	freecam_pivot.rotate_y(deg_to_rad(-mouse_motion.x * FREECAM_MOUSE_SENSITIVITY))
	var change = -mouse_motion.y * FREECAM_MOUSE_SENSITIVITY
	change = clamp(change, -89 - camera.rotation_degrees.x, 89 - camera.rotation_degrees.x)
	camera.rotate_x(deg_to_rad(change))
	
func _on_console_closed():
	_on_resume_movement()
	
# Signal from Pause Menu
func _on_pause_menu_resume() -> void:
	_reload_options()
	_on_resume_movement()

func _on_head_collided(collision_normal: Vector3):
	print("Head has collided")
	# Adjust velocity to prevent head intersection
	var collision_plane = Plane(collision_normal, 0)
	velocity = collision_plane.project(velocity)

	# Optional: Add a small push-back force
	velocity += collision_normal * 0.5 # Adjust the multiplier as needed

func update_head_collision_position():
	if head_hitbox and head_collision_shape:
		head_collision_shape.global_transform = head_hitbox.global_transform
		#DebugDraw3D.draw_sphere(head_collision_shape.global_position, 0.1, Color.RED)

func _on_kick_timer_timeout() -> void:
	has_kicked = false

func end_ui_interaction() -> void:
	is_interacting_with_ui = false
	interacting_with_ui.emit(false)

func _on_sliding_timer_timeout() -> void:
	is_free_looking = false

func _on_is_rotating_object(is_rotating: bool) -> void:
	is_rotating_object = is_rotating

func _on_animation_player_animation_finished(anim_name: String) -> void:
	stand_after_roll = anim_name == 'roll' and !is_crouching
