extends Node

@export var gameItems: Array[InventoryItemPD]
@export var gamePrefabs: Array[Prefab]
@export var gameEntities: Array[Entity]
@export var gameContinents: Array[Continent]

var item_dict: Dictionary = {}
var prefab_dict: Dictionary = {}
var entity_dict: Dictionary = {}
var continent_dict: Dictionary = {}
var map_dict: Dictionary = {}
var mission_dict: Dictionary = {}

func _ready():
	populate_dictionaries()
	#print_statistics()

func populate_dictionaries():
	# Populate item dictionary
	for item in gameItems:
		item_dict[item.id] = item
	
	# Populate prefab dictionary
	for prefab in gamePrefabs:
		prefab_dict[prefab.id] = prefab
	
	# Populate entity dictionary
	for entity in gameEntities:
		entity_dict[entity.id] = entity
	
	# Populate continent, map, and mission dictionaries
	for continent in gameContinents:
		continent_dict[continent.Name] = continent
		for map in continent.Maps:
			map_dict[map.Name] = map
			for mission in map.Missions:
				mission_dict[mission.Name] = mission

func print_statistics():
	print("Item Registry loaded with ", gameItems.size(), " items.")
	print("Prefab Registry loaded with ", gamePrefabs.size(), " prefabs.")
	print("Entity Registry loaded with ", gameEntities.size(), " entities.")
	print("Total Continents: ", gameContinents.size())
	print("Total Maps: ", map_dict.size())
	print("Total Missions: ", mission_dict.size())
	for continent in gameContinents:
		print("Continent: ", continent.Name, " - Maps: ", continent.Maps.size())

# Item Registry Methods
func get_item(id: int) -> InventoryItemPD:
	return item_dict.get(id)

func get_all_items() -> Array[InventoryItemPD]:
	return gameItems.duplicate()

func item_exists(id: int) -> bool:
	return id in item_dict

func get_items_by_property(property: String, value) -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.get(property) == value)

func get_stackable_items() -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.stackable)

func get_items_by_category(category: String) -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.category == category)

func get_wieldable_items() -> Array[InventoryItemPD]:
	return gameItems.filter(func(item): return item.wieldable)

func get_item_by_name(name: String) -> InventoryItemPD:
	return gameItems.filter(func(item): return item.name == name).front()

func get_item_count() -> int:
	return gameItems.size()

func get_random_item() -> InventoryItemPD:
	return gameItems[randi() % gameItems.size()] if not gameItems.is_empty() else null

# Prefab Registry Methods
func get_prefab(id: int) -> Prefab:
	return prefab_dict.get(id)

func get_all_prefabs() -> Array[Prefab]:
	return gamePrefabs.duplicate()

func prefab_exists(id: int) -> bool:
	return id in prefab_dict

func get_prefab_by_name(name: String) -> Prefab:
	return gamePrefabs.filter(func(prefab): return prefab.name == name).front()

func get_prefab_count() -> int:
	return gamePrefabs.size()

func get_random_prefab() -> Prefab:
	return gamePrefabs[randi() % gamePrefabs.size()] if not gamePrefabs.is_empty() else null

func instantiate_prefab(id: int) -> Node:
	var prefab = get_prefab(id)
	return load(prefab.scene_path).instantiate() if prefab else null

# Entity Registry Methods
func get_entity(id: int) -> Entity:
	return entity_dict.get(id)

func get_all_entities() -> Array[Entity]:
	return gameEntities.duplicate()

func entity_exists(id: int) -> bool:
	return id in entity_dict

func get_entities_by_type(type: int) -> Array[Entity]:
	return gameEntities.filter(func(entity): return entity.type == type)

func get_entities_by_difficulty(difficulty_id: int) -> Array[Entity]:
	return gameEntities.filter(func(entity): return entity.difficulty_id == difficulty_id)

func get_entity_by_name(name: String) -> Entity:
	return gameEntities.filter(func(entity): return entity.name == name).front()

func get_entity_count() -> int:
	return gameEntities.size()

func get_random_entity() -> Entity:
	return gameEntities[randi() % gameEntities.size()] if not gameEntities.is_empty() else null

func instantiate_entity(id: int) -> Node:
	var entity = get_entity(id)
	return load(entity.entity_scene).instantiate() if entity else null

# Continent Methods
func get_continent(name: String) -> Continent:
	return continent_dict.get(name)

func get_all_continents() -> Array[Continent]:
	return gameContinents.duplicate()

func continent_exists(name: String) -> bool:
	return name in continent_dict

func get_map(name: String) -> Map:
	return map_dict.get(name)

func get_maps_for_continent(continent_name: String) -> Array[Map]:
	var continent = get_continent(continent_name)
	return continent.Maps if continent else []

func map_exists(name: String) -> bool:
	return name in map_dict

func get_mission(name: String) -> Mission:
	return mission_dict.get(name)

func get_missions_for_map(map_name: String) -> Array[Mission]:
	var map = get_map(map_name)
	return map.Missions if map else []

func mission_exists(name: String) -> bool:
	return name in mission_dict

func get_missions_by_difficulty(difficulty: int) -> Array[Mission]:
	return mission_dict.values().filter(func(mission): return mission.Difficulty == difficulty)

func get_maps_with_entity(entity_id: int) -> Array[Map]:
	return map_dict.values().filter(func(map): return map.Entities.any(func(entity): return entity.id == entity_id))

func get_total_faith_reward_for_continent(continent_name: String) -> int:
	var continent = get_continent(continent_name)
	if not continent:
		return 0
	return continent.Maps.reduce(func(acc, map): 
		return acc + map.Missions.reduce(func(map_acc, mission): return map_acc + mission.FaithReward, 0)
	, 0)

func get_random_continent() -> Continent:
	return gameContinents[randi() % gameContinents.size()] if not gameContinents.is_empty() else null

func get_random_map() -> Map:
	var maps = map_dict.values()
	return maps[randi() % maps.size()] if not maps.is_empty() else null

func get_random_mission() -> Mission:
	var missions = mission_dict.values()
	return missions[randi() % missions.size()] if not missions.is_empty() else null

func get_random_mission_by_type(map: Map, mission_type: bool) -> Mission:
	var missions_of_type = get_missions_for_map(map.Name).filter(func(m): return m.Type == mission_type)
	return missions_of_type[randi() % missions_of_type.size()] if not missions_of_type.is_empty() else null

func validate_continent_data() -> bool:
	var is_valid = true
	for continent in gameContinents:
		if continent.Name.is_empty():
			push_error("Continent found with empty name")
			is_valid = false
		for map in continent.Maps:
			if map.Name.is_empty():
				push_error("Map found with empty name in continent: " + continent.Name)
				is_valid = false
			for mission in map.Missions:
				if mission.Name.is_empty():
					push_error("Mission found with empty name in map: " + map.Name)
					is_valid = false
	return is_valid
