extends Resource
class_name ItemRegistry

@export var gameItems: Array[InventoryItemPD]
var item_dict: Dictionary = {}

func _ready():
	_populate_item_dictionary()

func _populate_item_dictionary():
	item_dict.clear()
	for item in gameItems:
		if str(item.id) in item_dict:
			push_warning("Duplicate item ID found: " + str(item.id))
		else:
			item_dict[str(item.id)] = item

func get_item(id: int) -> InventoryItemPD:
	if str(id) in item_dict:
		return item_dict[str(id)]
	else:
		push_warning("Item not found: " + str(id))
		return null

func get_all_items() -> Array[InventoryItemPD]:
	return gameItems.duplicate()

func item_exists(id: int) -> bool:
	return str(id) in item_dict

func get_items_by_property(property: String, value) -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.get(property) == value)

func get_stackable_items() -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.is_stackable)

func get_items_by_category(category: String) -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.category == category)
	
func get_wieldable_items() -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.is_wieldable)

func get_item_by_name(name: String) -> InventoryItemPD:
	for item in gameItems:
		if item.name == name:
			return item
	push_warning("Item not found: " + name)
	return null

func get_item_count() -> int:
	return gameItems.size()

func get_random_item() -> InventoryItemPD:
	if gameItems.is_empty():
		return null
	return gameItems[randi() % gameItems.size()]
