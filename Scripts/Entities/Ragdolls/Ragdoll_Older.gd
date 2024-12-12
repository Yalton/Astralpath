extends GameEntity
class_name Ragdoll_CharBody

@export_group("Ragdoll Settings")
@export var skeleton : Skeleton3D
@export var velocity_variation : float = 0.2  # Percentage of variation
@export var angular_velocity_max : float = 5.0  # Maximum angular velocity in rad/s
@export var max_velocity_magnitude : float = 15.0  # Maximum velocity magnitude
@export var max_angular_velocity_magnitude : float = 10.0  # Maximum angular velocity magnitude

var initial_velocity : Vector3
var rng = RandomNumberGenerator.new()
var current_angular_velocity : Vector3 = Vector3.ZERO
var self_charbody : Node3D 

func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	
	abs_instantiate()
	
	#find_interaction_nodes()
	#find_properties()
	
	rng.randomize()
	
	initial_velocity = cap_velocity(initial_velocity)
	
	if skeleton != null: 
		enable_skeleton_collision() 
		
		# Apply velocity to bones after a short delay to ensure they're initialized
		get_tree().create_timer(0.01).connect("timeout", Callable(self, "apply_velocity_to_bones"))
	
	print("Ragdoll spawned with initial_velocity ", initial_velocity)
	velocity = initial_velocity
	current_angular_velocity = generate_random_angular_velocity()

func enable_skeleton_collision() -> void: 
	skeleton.physical_bones_start_simulation()

func cap_velocity(velocity: Vector3) -> Vector3:
	return velocity.limit_length(max_velocity_magnitude)
	
func cap_angular_velocity(angular_velocity: Vector3) -> Vector3:
	return angular_velocity.limit_length(max_angular_velocity_magnitude)
	
func disable_skeleton_collision() -> void: 
	skeleton.physical_bones_stop_simulation()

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
