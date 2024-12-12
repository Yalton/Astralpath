extends Node3D
class_name Hurtbox

## The minimum velocity at time of impact to take damage. This prevents light hits from damaging the attribute
@export var minimum_velocity: float = 1.0

## The maximum damage that can be dealt
@export var maximum_damage: float = 10.0

## The minimum damage that can be dealt
@export var minimum_damage: float = 1.0

## Forced delay between impact times (in seconds).
@export var next_impact_time: float = 0.3

var is_delaying: bool
@onready var minimum_velocity_squared: float = minimum_velocity * minimum_velocity

func _ready() -> void:
	if get_parent() is RigidBody3D:
		get_parent().body_entered.connect(_on_body_entered)
	elif get_parent() is Area3D:
		get_parent().body_entered.connect(_on_body_entered)
	elif get_parent() is StaticBody3D:
		# If the parent is a StaticBody3D, you'll need to manually add an Area3D as a child and connect its body_entered signal
		var area : Area3D = Area3D.new()
		add_child(area)
		area.body_entered.connect(_on_body_entered)

func scale_damage(collision_velocity: float) -> float:
	var velocity_ratio: float = clamp((collision_velocity - minimum_velocity) / (maximum_damage - minimum_velocity), 0.0, 1.0)
	var scaled_damage: float = lerp(minimum_damage, maximum_damage, velocity_ratio)
	return scaled_damage

func _on_body_entered(collider: Node3D) -> void:
	if !is_delaying and (get_parent() is RigidBody3D and get_parent().linear_velocity.length_squared() >= minimum_velocity_squared):
		var collision_velocity: float = get_parent().linear_velocity.length()
		var scaled_damage: float = scale_damage(collision_velocity)
		damage_collider(collider, scaled_damage)
		impact_time_delay()

func impact_time_delay() -> void:
	is_delaying = true
	await get_tree().create_timer(next_impact_time).timeout
	is_delaying = false

func damage_collider(collider: Node3D, damage: float) -> void:
	if collider.has_signal("damage_received"):
		var collider_properties : Properties = collider.get("properties")
		var parent_properties : Properties = get_parent().get("properties")

		if not collider_properties and not parent_properties:
			deal_damage(collider, damage)
			return
		
		if not collider_properties and parent_properties:
			match parent_properties.material_properties:
				Properties.MaterialProperties.SOFT:
					return
				_:
					deal_damage(collider, damage)
		
		if collider_properties and not parent_properties:
			deal_damage(collider, damage)
			return
		
		if collider_properties and parent_properties:
			if parent_properties.material_properties == Properties.MaterialProperties.SOFT and collider_properties.material_properties == Properties.MaterialProperties.SOFT:
				deal_damage(collider, damage)
				parent_properties.check_for_systemic_reactions(collider)

func deal_damage(collider: Node, damage: float) -> void:
	var damage_info: Dictionary = {
		GlobalDamageTypes.DamageType.BLUDGEONING: damage
	}
	collider.damage_received.emit(damage_info)
	if get_parent().has_signal("damage_received"):
		get_parent().damage_received.emit(damage_info)
