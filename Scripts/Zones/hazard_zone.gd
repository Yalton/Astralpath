extends Area3D

@export var hazard_damage : float = 100
@export var remove_all_nodes : bool = false


func _on_body_entered(body : Node3D) -> void:
	if body.has_signal("damage_received"):
		var damage_info : Dictionary = {
		GlobalDamageTypes.DamageType.BLUDGEONING: hazard_damage
		}
		# body.damage_received.emit(damage_info)
		body.damage_received.emit(damage_info)
		#body.damage_received.emit(damage_info)
	elif remove_all_nodes: 
		body.queue_free()
	else:
		print(self," ", body, " : Collider does not have a 'damage' method")

