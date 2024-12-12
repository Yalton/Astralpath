extends Node3D
class_name DamageApplicatorComponent

@export var damage_source : Node3D
@export var damage : DamageInfo
@export var attack_force: float
@export var properties : Properties
@export var y_knockback : bool

func handle_collision(collider: Node3D) -> void:
	print_collision_info(collider)
	check_systemic_reactions(collider)
	apply_damage(collider)
	apply_knockback_to_collider(collider)

func print_collision_info(collider: Node3D) -> void:
	print("Attack collision detected with collider: ", collider)
	print("Collider collision layers: ", collider.collision_layer)
	print("Collider collision mask: ", collider.collision_mask)

func check_systemic_reactions(collider: Node3D) -> void:
	if collider.get("properties"):
		properties.check_for_systemic_reactions(collider)

func apply_damage(collider: Node3D) -> void:
	if collider.has_signal("damage_received"):
		collider.damage_received.emit(damage.get_damage_dict())
	else:
		print(self, " ", collider, " : Collider does not have a 'damage' method")

func apply_knockback_to_collider(collider: Node3D) -> void:
	if collider is CharacterBody3D:
		var knockback_direction: Vector3 = get_knockback_direction(collider)
		var knockback_force: Vector3 = knockback_direction * attack_force
		#collider.apply_knockback(knockback_force)
		GlobalDamageTypes.apply_knockback_to_entity(collider, knockback_force)

		print("Applied knockback to ", collider, ". Force: ", knockback_force)
	elif collider is RigidBody3D:
		var attack_direction: Vector3 = (collider.global_transform.origin - damage_source.global_transform.origin).normalized()
		collider.apply_central_impulse(attack_direction * attack_force)
		print("Applied force to RigidBody3D. Force: ", attack_direction * attack_force)

func get_knockback_direction(collider: Node3D) -> Vector3:
	var knockback_direction: Vector3 = (collider.global_transform.origin - damage_source.global_transform.origin).normalized()
	if !y_knockback:
		knockback_direction.y = 0
	return knockback_direction.normalized()
