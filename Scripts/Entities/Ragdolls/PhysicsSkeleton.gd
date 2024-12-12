extends Skeleton3D

## This skeleton is used as a guide for the physics-based skeleton to follow.
@export var animated_skeleton: Skeleton3D
## Higher values make the ragdoll more rigid and quicker to react to position changes.
@export var linear_spring_stiffness: float = 1200.0
## Higher values reduce oscillation but can make movement appear more sluggish.
@export var linear_spring_damping: float = 40.0
## Limits how violently bones can be pulled towards their target positions.
@export var max_linear_force: float = 9999.0
## Higher values make the ragdoll's rotations more rigid and responsive.
@export var angular_spring_stiffness: float = 4000.0
## Higher values reduce rotational oscillation but can make rotation appear more sluggish.
@export var angular_spring_damping: float = 80.0
## Limits how violently bones can be rotated towards their target orientations.
@export var max_angular_force: float = 9999.0

@export var max_distance: float = 0.5  # Maximum allowed distance between physics and animated bones



var ragdolled : bool = false
var physics_bones : Array[Node]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	physical_bones_start_simulation()
	physics_bones = get_children().filter(func(x): return x is PhysicalBone3D)

func _physics_process(delta : float) -> void:
	#physics_tick_count += 1
	if ragdolled and GlobalVars.DEBUG:
		#process_ragdolled(delta)
		_log_ragdoll_state()
	else: 
		process_active_ragdoll(delta)
		#if (GlobalVars.DEBUG): 
			#_log_ragdoll_state()

func process_active_ragdoll(delta: float) -> void: 
	for b : PhysicalBone3D in physics_bones:
		var target_transform: Transform3D = animated_skeleton.global_transform * animated_skeleton.get_bone_global_pose(b.get_bone_id())
		var current_transform: Transform3D = global_transform * get_bone_global_pose(b.get_bone_id())
		var rotation_difference: Basis = (target_transform.basis * current_transform.basis.inverse())
	
		var position_difference:Vector3 = target_transform.origin - current_transform.origin
		
		## Handle Position 
		if position_difference.length_squared() > max_distance:
			b.global_position = target_transform.origin
		else:
			var force: Vector3 = hookes_law(position_difference, b.linear_velocity, linear_spring_stiffness, linear_spring_damping)
			force = force.limit_length(max_linear_force)
			b.linear_velocity += (force * delta)
		
		var torque : Vector3 = hookes_law(rotation_difference.get_euler(), b.angular_velocity, angular_spring_stiffness, angular_spring_damping)
		torque = torque.limit_length(max_angular_force)
		
		b.angular_velocity += torque * delta


func _log_ragdoll_state()  -> void:
	print("Ragdoll state: active")
	for b : PhysicalBone3D in physics_bones:
		#print("Bone: ", b.name)
		#print("  Position: ", b.global_position)
		#print("  Linear Velocity: ", b.linear_velocity)
		#print("  Angular Velocity: ", b.angular_velocity)
		#print("  Collision Layer: ", b.collision_layer)
		#print("  Collision Mask: ", b.collision_mask)
		#
		DebugDraw3D.draw_sphere(b.global_position, 0.05, Color.PURPLE)
		DebugDraw3D.draw_line(b.global_position, b.global_position + b.linear_velocity * 0.1, Color.PURPLE)
		
		# Check if the bone is colliding with anything
		#var colliding = false
		#for i in b.get_collision_exceptions().size():
			#var collision = b.get_colliding_bodies()[i]
			#if collision:
				#colliding = true
				#print("  Colliding with: ", collision.name)
		#
		#if not colliding:
			#print("  Not colliding with any bodies")
		
		# Log the distance to the ground
		#var space_state = get_world_3d().direct_space_state
		#var query = PhysicsRayQueryParameters3D.create(b.global_position, b.global_position + Vector3.DOWN * 100)
		#query.collision_mask = 1  # Assuming the ground is on layer 1
		#var result = space_state.intersect_ray(query)
		#if result:
			#print("  Distance to ground: ", b.global_position.distance_to(result.position))
		#else:
			#print("  No ground detected below bone")

	#print("---")

func hookes_law(displacement: Vector3, current_velocity: Vector3, stiffness: float, damping: float) -> Vector3:
	return (stiffness * displacement) - (damping * current_velocity)
