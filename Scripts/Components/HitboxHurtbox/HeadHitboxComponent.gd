extends Area3D
class_name HeadHitboxComponent

signal damage_received(damage_info: Dictionary)

@export var main_hurtbox: HurtboxComponent
@export var damage_multiplier: float = 2.0

func _ready() -> void:
	if not main_hurtbox:
		push_error("HeadHitboxComponent: No main HurtboxComponent assigned.")
	
	damage_received.connect(_on_damage_received)

func _on_damage_received(damage_info: Dictionary) -> void:
	var multiplied_damage_info = {}
	for damage_type in damage_info:
		multiplied_damage_info[damage_type] = damage_info[damage_type] * damage_multiplier
	
	print("HeadHitboxComponent: Received damage ", damage_info)
	print("HeadHitboxComponent: Forwarding multiplied damage ", multiplied_damage_info)
	
	main_hurtbox.process_damage(multiplied_damage_info)
