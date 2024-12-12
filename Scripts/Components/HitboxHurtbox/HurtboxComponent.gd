extends Node
class_name HurtboxComponent

@export var health_attribute: HealthAttribute
@export var debug_mode: bool = false

@export_group("Damage Modifiers")
@export var slashing_modifier: float = 1.0
@export var bludgeoning_modifier: float = 1.0
@export var force_modifier: float = 1.0
@export var piercing_modifier: float = 1.0
@export var cold_modifier: float = 1.0
@export var fire_modifier: float = 1.0
@export var lightning_modifier: float = 1.0
@export var holy_modifier: float = 1.0

var damage_modifiers: Dictionary
	
func _ready() -> void:
	if get_parent().has_signal("damage_received"):
		if !get_parent().damage_received.is_connected(process_damage):
			get_parent().damage_received.connect(process_damage)
	else:
		push_warning("HurtboxComponent: Parent " + get_parent().name + " is missing a damage_received() signal.")
	
	if get_parent().has_signal("knockback_received"):
		if !get_parent().knockback_received.is_connected(relay_knockback):
			get_parent().knockback_received.connect(relay_knockback)
	else:
		push_warning("HurtboxComponent: Parent " + get_parent().name + " is missing a knockback_received() signal.")
	
	update_damage_modifiers()

func update_damage_modifiers() -> void:
	damage_modifiers = {
		GlobalDamageTypes.DamageType.SLASHING: slashing_modifier,
		GlobalDamageTypes.DamageType.BLUDGEONING: bludgeoning_modifier,
		GlobalDamageTypes.DamageType.FORCE: force_modifier,
		GlobalDamageTypes.DamageType.PIERCING: piercing_modifier,
		GlobalDamageTypes.DamageType.COLD: cold_modifier,
		GlobalDamageTypes.DamageType.FIRE: fire_modifier,
		GlobalDamageTypes.DamageType.LIGHTNING: lightning_modifier,
		GlobalDamageTypes.DamageType.HOLY: holy_modifier
	}
	debug_log("Modifiers", "Updated damage modifiers")

func process_damage(damage_info: Dictionary) -> void:
	var total_damage: float = 0.0
	var damage_calculations: Array = []
	
	for damage_type: int in damage_info:
		var base_damage: float = damage_info[damage_type]
		if base_damage > 0:
			var modifier: float = damage_modifiers.get(damage_type, 1.0)
			var modified_damage: float = base_damage * modifier
			total_damage += modified_damage
			
			damage_calculations.append([
				GlobalDamageTypes.DamageType.keys()[damage_type],
				str(base_damage),
				str(modifier),
				str(modified_damage)
			])
	
	print_damage_calculations(damage_calculations, total_damage)
	
	if health_attribute:
		health_attribute.subtract(total_damage)
		debug_log("Health", "Damage applied: " + str(total_damage))
	else:
		debug_log("Error", "No health attribute found to apply damage")

func relay_knockback(knockback_force: Vector3) -> void:
	var entity: Node = get_parent()
	if entity.has_method("apply_knockback"):
		debug_log("Knockback", "Relaying force " + str(knockback_force) + " to " + entity.name)
		entity.apply_knockback(knockback_force)
	else:
		debug_log("Error", "Parent entity missing apply_knockback method")

func print_damage_calculations(calculations: Array, total: float) -> void:
	if !debug_mode:
		return
		
	print_debug_table("Damage Calculations", [
		["Type", "Base", "Modifier", "Final"]
	] + calculations)
	
	print_debug_table("Total Damage", [
		["Total", str(total)]
	])

func print_debug_table(title: String, rows: Array) -> void:
	if !debug_mode:
		return
		
	var output: String = "\n[table=4]"
	output += "\n[cell][b]" + title + "[/b][/cell][cell][/cell][cell][/cell][cell][/cell]"
	
	for row in rows:
		for cell in row:
			output += "\n[cell]" + str(cell) + "[/cell]"
	
	output += "\n[/table]"
	print_rich(output)

func debug_log(category: String, message: String) -> void:
	if debug_mode:
		print_debug_table("Hurtbox Event", [
			["Category", category],
			["Message", message]
		])
