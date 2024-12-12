extends InventoryItemPD
class_name PlaceableItemPD


@export_file("*.tscn") var placed_scene : String

func use(target : Node3D) -> bool:
	if target == null or target.is_in_group("external_inventory"):
		target = SceneManager._current_player_node
	
	player_interaction_component = target.player_interaction_component
	if player_interaction_component.carried_object != null:
		player_interaction_component.send_hint(null, "Can't equip item while carrying.")
		return false
	
	if is_being_wielded:
		put_away()
	else:
		take_out()
	
	return true
