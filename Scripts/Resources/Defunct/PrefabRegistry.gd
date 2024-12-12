extends Resource
class_name PrefabRegistry

@export var prefabs: Array[Prefab]
var prefab_dict: Dictionary = {}

func _init():
	_populate_prefab_dictionary()

func _populate_prefab_dictionary():
	prefab_dict.clear()
	for prefab : Prefab in prefabs:
		if str(prefab.id) in prefab_dict:
			push_warning("Duplicate prefab ID found: " + str(prefab.id))
		else:
			prefab_dict[str(prefab.id)] = prefab

func get_prefab(id: int) -> Prefab:
	if str(id) in prefab_dict:
		return prefab_dict[str(id)]
	else:
		push_warning("Prefab not found: " + str(id))
		return null

func get_all_prefabs() -> Array[Prefab]:
	return prefabs.duplicate()

func prefab_exists(id: int) -> bool:
	return str(id) in prefab_dict

func get_prefabs_by_category(category: String) -> Array[Prefab]:
	return prefabs.filter(func(prefab): return prefab.category == category)

func get_prefabs_by_tag(tag: String) -> Array[Prefab]:
	return prefabs.filter(func(prefab): return tag in prefab.tags)

func get_prefab_by_name(name: String) -> Prefab:
	for prefab : Prefab in prefabs:
		if prefab.name == name:
			return prefab
	push_warning("Prefab not found: " + name)
	return null

func get_prefab_count() -> int:
	return prefabs.size()
func get_random_prefab() -> Prefab:
	if prefabs.is_empty():
		return null
	return prefabs[randi() % prefabs.size()]

func instantiate_prefab(id: int) -> Node:
	var prefab : Prefab = get_prefab(id)
	if prefab:
		var scene = load(prefab.prefab_scene)
		if scene:
			return scene.instantiate()
		else:
			push_error("Failed to load scene for prefab: " + str(id))
	return null
