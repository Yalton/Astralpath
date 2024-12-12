extends Resource
class_name DamageInfo

@export var slashing: float = 0.0
@export var bludgeoning: float = 0.0
@export var force: float = 0.0
@export var piercing: float = 0.0
@export var cold: float = 0.0
@export var fire: float = 0.0
@export var lightning: float = 0.0
@export var holy: float = 0.0


func get_damage_dict() -> Dictionary:
	return {
		GlobalDamageTypes.DamageType.SLASHING: slashing,
		GlobalDamageTypes.DamageType.BLUDGEONING: bludgeoning,
		GlobalDamageTypes.DamageType.FORCE: force,
		GlobalDamageTypes.DamageType.PIERCING: piercing,
		GlobalDamageTypes.DamageType.COLD: cold,
		GlobalDamageTypes.DamageType.FIRE: fire,
		GlobalDamageTypes.DamageType.LIGHTNING: lightning, 
		GlobalDamageTypes.DamageType.HOLY: holy
	}

func get_total_damage() -> float:
	return slashing + bludgeoning + force + piercing + cold + fire + lightning
