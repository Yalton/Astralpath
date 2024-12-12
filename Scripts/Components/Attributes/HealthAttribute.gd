extends EntityAttribute
class_name HealthAttribute

## Emitted when health is reduced.
signal damage_taken()
## Emitted when health reaches zeor.
signal death()

## Amount of damage received per second if sanity is zero. Usually only used for Players.
@export var no_sanity_damage : float
## Sound that plays when taking damage
@export var sound_on_damage_taken : AudioStream
## Sound that plays on death.
@export var sound_on_death : AudioStream
## Nodepaths to nodes that get destroyed on death.
@export var destroy_on_death : Array[NodePath]
## PackedScene that will get spawned on parent position on death.
@export var spawn_on_death : PackedScene
## Physics skeleton for ragdoll to copy
@export var skeleton : Skeleton3D

var parent_position : Vector3
var parent_rotation : Vector3
var parent_velocity : Vector3

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	value_current = value_start
	attribute_reached_zero.connect(on_death)
	attribute_changed.connect(on_health_change)
	attribute_changed.emit(attribute_name,value_current,value_max,true)


func on_health_change(_health_name:String, _health_current:float, _health_max:float, has_increased:bool) -> void:
	if !has_increased:
		damage_taken.emit()
		if sound_on_damage_taken:
			Audio.play_sound_3d(sound_on_death).global_position = get_parent().global_position


func on_death(_attribute_name:String, _value_current:float, _value_max:float) -> void:
	death.emit()

	
	if sound_on_death:
		Audio.play_sound_3d(sound_on_death).position = parent_position
	
	if spawn_on_death:
		var spawned_object : Node = spawn_on_death.instantiate()
		
		if get_parent() is RigidBody3D:
			var parent_rigidbody : RigidBody3D = get_parent() as RigidBody3D
			parent_position = parent_rigidbody.global_position
			parent_rotation = parent_rigidbody.global_rotation
			parent_velocity = parent_rigidbody.linear_velocity
		if get_parent() is AbstractEntity:
			print("Parent is Abstract entity")
			var parent_characterbody : AbstractEntity = get_parent() as AbstractEntity
			parent_position = parent_characterbody.global_position
			parent_rotation = parent_characterbody.global_rotation
			parent_velocity = parent_characterbody.velocity +  parent_characterbody.knockback_velocity
			if skeleton: 
				print("Parent had physical skeleton")
				spawned_object.initial_skeleton = skeleton
		else:
			parent_position = get_parent().global_position
			parent_rotation = get_parent().global_rotation
			parent_velocity = Vector3.ZERO
		
		spawned_object.position = parent_position
		spawned_object.rotation = parent_rotation
		# Check if the spawned_object has an initial_velocity property
		if spawned_object.has_method("set"):
			if spawned_object.has_method("get"):
				if spawned_object.get("initial_velocity") != null:
					spawned_object.initial_velocity = parent_velocity
					
					# Check if the parent's velocity in the x or y direction is zero
					if parent_velocity.x == 0:
						spawned_object.initial_velocity.x = randf_range(0.5, 1.5) * sign(randf() - 0.5)
					if parent_velocity.y == 0:
						spawned_object.initial_velocity.y = randf_range(0.5, 1.5) * sign(randf() - 0.5)
						
		get_tree().current_scene.add_child(spawned_object)
	
	for nodepath : NodePath in destroy_on_death:
		print("Destroying ", get_node(nodepath))
		get_node(nodepath).queue_free()
