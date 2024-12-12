extends GameObject
class_name Ragdoll_Rigid

@export_group("Ragdoll Settings")
@export var skeleton : Skeleton3D
@export var proto_collision : CollisionShape3D
@export var root_bone_collision : CollisionShape3D
@export var velocity_variation : float = 0.2  # Percentage of variation
@export var angular_velocity_max : float = 5.0  # Maximum angular velocity in rad/s
@export var max_velocity_magnitude : float = 15.0  # Maximum velocity magnitude
@export var max_angular_velocity_magnitude : float = 10.0  # Maximum angular velocity magnitude

var initial_velocity : Vector3
var rng = RandomNumberGenerator.new()

func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	
	find_interaction_nodes()
	find_properties()
	
	rng.randomize()
	
	initial_velocity = cap_velocity(initial_velocity)
	
	if skeleton != null: 
		enable_skeleton_collision() 
		if proto_collision == null: 
			print(self, " is attempting to use Physical bone simulation, no initial collision shape to disable.")
		else: 
			proto_collision.disabled = true
		
		# Apply velocity to bones after a short delay to ensure they're initialized
		get_tree().create_timer(0.01).connect("timeout", Callable(self, "apply_velocity_to_bones"))
	
	var self_rigid : Node3D = self
	if self_rigid is RigidBody3D: 
		print("Ragdoll spawned with initial_velocity ", initial_velocity)
		self_rigid.linear_velocity = initial_velocity
		self_rigid.angular_velocity = generate_random_angular_velocity()

func enable_skeleton_collision() -> void: 
	skeleton.physical_bones_start_simulation()

func cap_velocity(velocity: Vector3) -> Vector3:
	var magnitude = velocity.length()
	if magnitude > max_velocity_magnitude:
		return velocity.normalized() * max_velocity_magnitude
	return velocity
	
func cap_angular_velocity(angular_velocity: Vector3) -> Vector3:
	var magnitude = angular_velocity.length()
	if magnitude > max_angular_velocity_magnitude:
		return angular_velocity.normalized() * max_angular_velocity_magnitude
	return angular_velocity
	
func disable_skeleton_collision() -> void: 
	skeleton.physical_bones_stop_simulation()

func apply_velocity_to_bones() -> void:
	print("Applying varied velocity to bones based on: ", initial_velocity)
	for bone in skeleton.get_children():
		if bone is PhysicalBone3D:
			var varied_velocity = vary_velocity(initial_velocity)
			bone.linear_velocity = cap_velocity(varied_velocity)
			bone.angular_velocity = cap_angular_velocity(generate_random_angular_velocity())
			#print("Applied velocity to bone: ", bone.name, " - Linear: ", varied_velocity, " Angular: ", bone.angular_velocity)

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
		#cap_all_velocities(delta)


#func cap_all_velocities(delta) -> void: 
	#var self_rigid : Node3D = self
	#if self_rigid is RigidBody3D: 
		#self_rigid.linear_velocity = cap_velocity(self_rigid.linear_velocity)
	#
	#for bone in skeleton.get_children():
		#if bone is PhysicalBone3D:
			#bone.linear_velocity += cap_velocity(bone.linear_velocity)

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
