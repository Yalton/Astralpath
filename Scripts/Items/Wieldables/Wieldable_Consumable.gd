extends Wieldable_Base
class_name Wieldable_Consumable

func _ready() -> void:
	pass
		

func action_primary(_passed_item_reference : InventoryItemPD, _is_released: bool)  -> void:
	if _is_released:
		return
	
	if animation_player.is_playing():
		return
		
	if _passed_item_reference is ConsumableItemPD:
		print("Consuming item: ", _passed_item_reference.name)
		var consumed : bool = _passed_item_reference.consume(player_interaction_component.get_parent())
		if consumed:
			
			animation_player.play(anim_action_primary)
			var animation_length : float = animation_player.current_animation_length
			await get_tree().create_timer(animation_length).timeout
			
			if item_slot:
				item_slot.quantity -= 1
				if item_slot.quantity < 1:
					player_inventory.remove_slot_data(item_slot)
					item_reference.put_away()
				else:
					equip(player_interaction_component)
			player_inventory.inventory_updated.emit(player_inventory)
	else:
		print("Item is not a ConsumableItemPD")
