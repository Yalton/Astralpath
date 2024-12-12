extends Node3D
class_name HitboxComponent

# Attached to a RigidBody, this components will will damage a EntityAttribute when the rigidbody collides with something.

@onready var parent_node : Node = get_parent()

## This is what will take damage
@export var attribute : EntityAttribute

@export var carryable_component : CarryableComponent

## The minimum velocity at time of impact to take damage. This prevents light hits from damaging the attribute
@export var minimum_velocity : float = 5.0

## The maximum damage that can be dealt
@export var maximum_damage : float = 10.0

## The minimum damage that can be dealt
@export var minimum_damage : float = 1.0

## Forced delay between impact times (in seconds).
@export var next_impact_time : float = 0.2

var is_delaying : bool
@onready var minimum_velocity_squared : float = minimum_velocity * minimum_velocity

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if !parent_node.is_class("RigidBody3D"):
		print("ImpactDamage: ", parent_node, " needs to be RigidBody3D.")
	else:
		parent_node.body_entered.connect(_on_parent_node_collision)


func scale_damage(collision_velocity: float) -> float:
	var velocity_ratio : float = clamp((collision_velocity - minimum_velocity) / (maximum_damage - minimum_velocity), 0.0, 1.0)
	var scaled_damage : float = lerp(minimum_damage, maximum_damage, velocity_ratio)
	DebugLogging.log_message(["Scaled damage: ", scaled_damage])
	return scaled_damage

func _on_parent_node_collision(collided_node : Node3D) -> void:
	if(carryable_component && !carryable_component.is_being_carried):
		DebugLogging.log_message(["On Parent collision is_delaying, ", is_delaying, "parent_node.linear_velocity.length_squared() ", parent_node.linear_velocity.length_squared()])
		if get_parent() is RigidBody3D:
			var parent_rigidbody : RigidBody3D = get_parent() as RigidBody3D
			DebugLogging.log_message([parent_rigidbody, " parent_node.linear_velocity: ", parent_rigidbody.linear_velocity])
			DebugLogging.log_message([parent_rigidbody, "parent_node.linear_velocity.length_squared(): ", parent_rigidbody.linear_velocity.length_squared()])
		if !is_delaying and parent_node.linear_velocity.length_squared() >= minimum_velocity_squared:
			var collision_velocity : float = parent_node.linear_velocity.length()
			DebugLogging.log_message(["Collision velocity: ", collision_velocity])
			var scaled_damage : float = scale_damage(collision_velocity)
			DebugLogging.log_message(["Subtracting damage from attribute: ", scaled_damage])
			if attribute: 
				attribute.subtract(scaled_damage)
			DebugLogging.log_message(["Damaging collider: ", collided_node])
			damage_collider(collided_node, scaled_damage)
			impact_time_delay()
	else: 
		DebugLogging.log_message(["Object Is currently being carried, ignoring collision damage"])
		impact_time_delay()

func impact_time_delay() -> void:
	is_delaying = true
	DebugLogging.log_message(["Starting impact time delay"])
	await get_tree().create_timer(next_impact_time).timeout
	is_delaying = false
	DebugLogging.log_message(["Impact time delay ended"])

func damage_collider(collider: Node3D, damage: float) -> void:
	print(self, " Attempting to damage Collider ", collider)
	if collider.has_signal("damage_received"):
		var collider_properties : Properties = collider.get("properties")
		var parent_properties: Properties = parent_node.get("properties")

		if not collider_properties and not parent_properties:
			# Case where neither projectile nor the object hit have properties defined.
			DebugLogging.log_message(["Projectile: Collider nor projectile have Properties, damaging as usual."])
			deal_damage(collider, damage)
			return
		
		if not collider_properties and parent_properties:
			# Case where only the projectile has properties defined.
			match parent_properties.material_properties:
				Properties.MaterialProperties.SOFT:
					# Defining what happens if a soft project hits an object with no properties.
					DebugLogging.log_message(["Projectile: Soft projectile does no damage per default."])
					return
				_:
					deal_damage(collider, damage)
		
		if collider_properties and not parent_properties:
			# Case where only the collider has properties defined.
			DebugLogging.log_message(["Projectile: Collider nor projectile have Properties, damaging as usual."])
			deal_damage(collider, damage)
			return
		
		if collider_properties and parent_properties:
			# Case where both projectile and the object hit have properties defined.
			if parent_properties.material_properties == Properties.MaterialProperties.SOFT and collider_properties.material_properties == Properties.MaterialProperties.SOFT:
				# When both objects are soft, damage the hit object.
				DebugLogging.log_message(["Projectile: Soft object hit, dealing damage."])
				deal_damage(collider, damage)
				parent_properties.check_for_systemic_reactions(collider) # Handling elemental systemic reactions.

func deal_damage(collider: Node, damage: float) -> void:
	DebugLogging.log_message(["Dealing damage to collider: ", collider, " with damage: ", damage])
	var damage_info : Dictionary = {
		GlobalDamageTypes.DamageType.BLUDGEONING: damage,
	}
	collider.damage_received.emit(damage_info)
	if parent_node.has_signal("damage_received"):
		DebugLogging.log_message(["Dealing damage to parent node: ", parent_node, " with damage: ", damage])
		parent_node.damage_received.emit(damage_info)
