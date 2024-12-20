# GlobalDamageTypes.gd
extends Node

enum DamageType {
	SLASHING,
	BLUDGEONING,
	FORCE,
	PIERCING,
	COLD,
	FIRE,
	LIGHTNING,
	HOLY
}

func apply_knockback_to_entity(entity: Node, knockback_force: Vector3) -> void:
	if entity.has_signal("knockback_received"):
		entity.knockback_received.emit(knockback_force)
	else:
		print("Entity does not have a knockback_received signal")
