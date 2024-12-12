extends GameEntity
class_name Ragdoll

@export_group("Ragdoll Settings")
@export var skeleton : Skeleton3D
@export var velocity_variation : float = 0.2  # Percentage of variation
## Maximum angular velocity in rad/s
@export var angular_velocity_max : float = 5.0  
## Maximum velocity magnitude
@export var max_velocity_magnitude : float = 15.0  
## Maximum angular velocity magnitude
@export var max_angular_velocity_magnitude : float = 10.0  
## Factor to slightly amplify inherited velocity
@export var velocity_inheritance_factor: float = 1.2  

@export_group("Stability Settings")
@export var stability_check_interval : float = 0.1
@export var max_bone_movement : float = 1.0  # Maximum movement per check
@export var max_bone_velocity : float = 15.0
@export var max_instability_count : int = 3
@export var history_length : int = 4  # Number of recent positions to store

var initial_velocity : Vector3
var initial_skeleton : Skeleton3D
var rng = RandomNumberGenerator.new()
var current_angular_velocity : Vector3 = Vector3.ZERO

var stability_timer : float = 0.0
var instability_count : int = 0
var bone_position_history : Dictionary = {}

func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	
	abs_instantiate()

	rng.randomize()
	
	initial_velocity = cap_velocity(initial_velocity)
	
	if skeleton != null: 
		enable_skeleton_collision()
		copy_parent_bones()
		#if initial_skeleton != null: 
			
		initialize_bone_history()

		# Apply velocity to bones after a short delay to ensure they're initialized
		get_tree().create_timer(0.01).connect("timeout", Callable(self, "apply_velocity_to_bones"))
	
	print("Ragdoll spawned with initial_velocity ", initial_velocity)
	velocity = initial_velocity
	current_angular_velocity = generate_random_angular_velocity()

func enable_skeleton_collision() -> void: 
	skeleton.physical_bones_start_simulation()

func disable_skeleton_collision() -> void: 
	skeleton.physical_bones_stop_simulation()

func copy_parent_bones() -> void:
	if not initial_skeleton or not skeleton:
		print("Error: initial_skeleton or skeleton is null")
		return
	print("Copying parents bone layout")
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			var bone_name = bone.name
			var parent_bone = initial_skeleton.find_bone(bone_name)
			
			if parent_bone != -1:
				# Copy position and rotation
				var parent_transform = initial_skeleton.get_bone_global_pose(parent_bone)
				bone.global_transform = parent_transform

				# Inherit and amplify velocity
				var parent_velocity = initial_skeleton.get_bone_global_pose_override(parent_bone).origin - initial_skeleton.get_bone_global_pose(parent_bone).origin
				parent_velocity /= get_physics_process_delta_time()  # Convert displacement to velocity
				var inherited_velocity = parent_velocity * velocity_inheritance_factor + initial_velocity
				bone.linear_velocity = cap_velocity(inherited_velocity)

				# Set angular velocity
				var parent_rotation = Quaternion(initial_skeleton.get_bone_global_pose(parent_bone).basis)
				var bone_rotation = Quaternion(bone.global_transform.basis)
				var rotation_difference = parent_rotation * bone_rotation.inverse()
				var angular_velocity = rotation_difference.get_euler() / get_physics_process_delta_time()
				bone.angular_velocity = cap_angular_velocity(angular_velocity)

				print("Copied bone: ", bone_name, " Position: ", bone.global_transform.origin, " Velocity: ", bone.linear_velocity)


# Add this new function
func initialize_bone_history() -> void:
	bone_position_history.clear()  # Clear any existing data
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			bone_position_history[bone] = []
			for i in range(history_length):
				bone_position_history[bone].append(bone.global_transform.origin)
				
func cap_velocity(var_velocity: Vector3) -> Vector3:
	return var_velocity.limit_length(max_velocity_magnitude)
	
func cap_angular_velocity(angular_velocity: Vector3) -> Vector3:
	return angular_velocity.limit_length(max_angular_velocity_magnitude)
				
func apply_velocity_to_bones() -> void:
	print("Applying varied velocity to bones based on: ", initial_velocity)
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			var varied_velocity = vary_velocity(initial_velocity)
			bone.linear_velocity = cap_velocity(varied_velocity)
			bone.angular_velocity = cap_angular_velocity(generate_random_angular_velocity())

func vary_velocity(base_velocity: Vector3) -> Vector3:
	var variation = Vector3(
		rng.randf_range(-velocity_variation, velocity_variation),
		rng.randf_range(-velocity_variation, velocity_variation),
		rng.randf_range(-velocity_variation, velocity_variation)
	)
	return cap_velocity(base_velocity * (Vector3.ONE + variation))

func generate_random_angular_velocity() -> Vector3:
	return Vector3(
		rng.randf_range(-angular_velocity_max, angular_velocity_max),
		rng.randf_range(-angular_velocity_max, angular_velocity_max),
		rng.randf_range(-angular_velocity_max, angular_velocity_max)
	)

func _physics_process(delta: float) -> void:
	if skeleton: 
		update_bone_velocities(delta)
		check_stability(delta)

	
	# Apply gravity
	velocity.y -= 9.8 * delta
	
	# Apply angular velocity to rotation
	rotate_x(current_angular_velocity.x * delta)
	rotate_y(current_angular_velocity.y * delta)
	rotate_z(current_angular_velocity.z * delta)
	
	# Move the character body
	move_and_slide()
	
	# Handle collisions
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		handle_collision(collision, delta)

func handle_collision(collision: KinematicCollision3D, delta: float) -> void:
	# Absorb some of the impact
	velocity = velocity.bounce(collision.get_normal()) * 0.8
	
	# Adjust angular velocity based on the collision
	var impact = collision.get_normal() * velocity.length() * 0.2
	current_angular_velocity += Vector3(impact.z, -impact.x, impact.y)
	current_angular_velocity = cap_angular_velocity(current_angular_velocity)

func update_bone_velocities(delta: float) -> void:
	var root_velocity = Vector3.ZERO
	var root_angular_velocity = Vector3.ZERO
	var bone_count = 0
	
	# Calculate average velocity of all bones
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			root_velocity += bone.linear_velocity
			root_angular_velocity += bone.angular_velocity
			bone_count += 1
	
	if bone_count > 0:
		root_velocity /= bone_count
		root_angular_velocity /= bone_count
	
	# Apply varied velocities to bones based on the average
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			var target_velocity = vary_velocity(root_velocity)
			var target_angular_velocity = cap_angular_velocity(root_angular_velocity + generate_random_angular_velocity() * delta)
			
			# Interpolate current velocities towards target velocities
			bone.linear_velocity = cap_velocity(bone.linear_velocity.lerp(target_velocity, delta * 2))
			bone.angular_velocity = cap_angular_velocity(bone.angular_velocity.lerp(target_angular_velocity, delta * 2))

			# Apply some damping to prevent excessive movement
			bone.linear_velocity *= 0.99
			bone.angular_velocity *= 0.99

			# Final cap to ensure no velocity exceeds the maximum
			bone.linear_velocity = cap_velocity(bone.linear_velocity)
			bone.angular_velocity = cap_angular_velocity(bone.angular_velocity)
	
	# Update the CharacterBody3D's velocity based on the average bone velocity
	velocity = velocity.lerp(root_velocity, delta * 2)
	current_angular_velocity = current_angular_velocity.lerp(root_angular_velocity, delta * 2)

func apply_knockback(knockback_force: Vector3) -> void:
	is_knocked_back = true
	knockback_velocity = cap_velocity(knockback_force)
	knockback_timer = 0.0

	# Apply knockback to all bones
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			var varied_force = vary_velocity(knockback_force)
			bone.apply_central_impulse(varied_force)
			bone.apply_torque_impulse(generate_random_angular_velocity() * knockback_force.length())

	# Apply knockback to the main body
	velocity += knockback_velocity

func process_knockback(delta: float) -> void:
	if is_knocked_back:
		if knockback_velocity.length() > 0:
			velocity += knockback_velocity * delta
			knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)

		knockback_timer += delta

		if knockback_timer >= knockback_duration:
			is_knocked_back = false
			knockback_timer = 0.0

		# Apply ongoing knockback effect to bones
		for bone in skeleton.get_children():
			if bone is PhysicalBone3D:
				bone.linear_velocity += knockback_velocity * delta
				bone.linear_velocity = cap_velocity(bone.linear_velocity)
				
func check_stability(delta: float) -> void:
	stability_timer += delta
	if stability_timer >= stability_check_interval:
		stability_timer = 0
		var is_unstable = false
		
		for bone in skeleton.get_children():
			if bone is PhysicalBone3D:
				var current_position = bone.global_transform.origin
				var previous_position = bone_position_history[bone][0]
				var movement = current_position.distance_to(previous_position)
				
				if movement > max_bone_movement or bone.linear_velocity.length() > max_bone_velocity:
					is_unstable = true
					break
				
				# Update position history
				bone_position_history[bone].pop_back()
				bone_position_history[bone].push_front(current_position)
		
		if is_unstable:
			instability_count += 1
			if instability_count >= max_instability_count:
				stabilize_ragdoll()
		else:
			instability_count = 0

func stabilize_ragdoll() -> void:
	print("Stabilizing ragdoll...")
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			var target_position = bone_position_history[bone][history_length - 1]  # Use oldest stored position
			bone.global_transform.origin = bone.global_transform.origin.lerp(target_position, 0.5)
			bone.linear_velocity = bone.linear_velocity * 0.5  # Reduce velocity instead of zeroing
			bone.angular_velocity = bone.angular_velocity * 0.5
	
	velocity *= 0.5  # Reduce main body velocity
	current_angular_velocity *= 0.5
	instability_count = 0
