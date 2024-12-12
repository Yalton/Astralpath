
extends Resource
class_name EntityRegistry

@export var entityRegistry: Array[Entity]
var entity_dict: Dictionary = {}

func _init():
	_populate_entity_dictionary()

func _populate_entity_dictionary():
	entity_dict.clear()
	for entity in entityRegistry:
		if str(entity.id) in entity_dict:
			push_warning("Duplicate entity ID found: " + str(entity.id))
		else:
			entity_dict[str(entity.id)] = entity

func get_entity(id: int) -> Entity:
	if str(id) in entity_dict:
		return entity_dict[str(id)]
	else:
		push_warning("Entity not found: " + str(id))
		return null

func get_all_entities() -> Array[Entity]:
	return entityRegistry.duplicate()

func entity_exists(id: int) -> bool:
	return str(id) in entity_dict

func get_entities_by_type(type: int) -> Array[Entity]:
	return entityRegistry.filter(func(entity): return entity.type == type)

func get_entities_by_difficulty(difficulty_id: int) -> Array[Entity]:
	return entityRegistry.filter(func(entity): return entity.difficulty_id == difficulty_id)

func get_entity_by_name(name: String) -> Entity:
	for entity in entityRegistry:
		if entity.name == name:
			return entity
	push_warning("Entity not found: " + name)
	return null

func get_entity_count() -> int:
	return entityRegistry.size()

func get_random_entity() -> Entity:
	if entityRegistry.is_empty():
		return null
	return entityRegistry[randi() % entityRegistry.size()]

func instantiate_entity(id: int) -> Node:
	var entity = get_entity(id)
	if entity:
		var scene = load(entity.entity_scene)
		if scene:
			return scene.instantiate()
		else:
			push_error("Failed to load scene for entity: " + str(id))
	return null
