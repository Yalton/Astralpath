extends Resource
class_name ContinentRegistry

@export var continents: Array[Continent]

var continent_dict: Dictionary = {}
var map_dict: Dictionary = {}
var mission_dict: Dictionary = {}

func _init():
	print("Initializing ContinentRegistry")
	print("Number of continents:", continents.size())
	for continent in continents:
		print("Continent:", continent.Name)
	populate_dictionaries()
	print("After population, continent_dict size:", continent_dict.size())
	print("continent_dict contents:", continent_dict)

func populate_dictionaries():
	continent_dict.clear()
	map_dict.clear()
	mission_dict.clear()
	
	for continent in continents:
		continent_dict[continent.Name] = continent
		for map in continent.Maps:
			map_dict[map.Name] = map
			for mission in map.Missions:
				mission_dict[mission.Name] = mission

# Continent-related methods
func get_continent(name: String) -> Continent:
	print ("In Content reg getting continent by name : ", name)
	print("continent_dict: ", continent_dict)
	return continent_dict.get(name)

func get_all_continents() -> Array[Continent]:
	return continents.duplicate()

func continent_exists(name: String) -> bool:
	return name in continent_dict

# Map-related methods
func get_map(name: String) -> Map:
	return map_dict.get(name)

func get_maps_for_continent(continent_name: String) -> Array[Map]:
	var continent = get_continent(continent_name)
	return continent.Maps if continent else []

func map_exists(name: String) -> bool:
	return name in map_dict

# Mission-related methods
func get_mission(name: String) -> Mission:
	return mission_dict.get(name)

func get_missions_for_map(map_name: String) -> Array[Mission]:
	var map = get_map(map_name)
	return map.Missions if map else []

func mission_exists(name: String) -> bool:
	return name in mission_dict

# Complex queries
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

# Utility methods
func get_random_continent() -> Continent:
	return continents[randi() % continents.size()] if not continents.is_empty() else null

func get_random_map() -> Map:
	var maps = map_dict.values()
	return maps[randi() % maps.size()] if not maps.is_empty() else null

func get_random_mission() -> Mission:
	var missions = mission_dict.values()
	return missions[randi() % missions.size()] if not missions.is_empty() else null

# Debug and validation methods
func validate_data() -> bool:
	var is_valid = true
	for continent in continents:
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

func print_statistics():
	print("Total Continents: ", continents.size())
	print("Total Maps: ", map_dict.size())
	print("Total Missions: ", mission_dict.size())
	for continent in continents:
		print("Continent: ", continent.Name, " - Maps: ", continent.Maps.size())
