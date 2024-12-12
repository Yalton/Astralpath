# Director node that manages entities in the current scene/area
class_name Director extends Node3D

signal request_player_encounter
signal request_entity_scatter
signal request_hide_and_ambush
signal request_investigate_location(position: Vector3)
signal request_change_aggression(new_level: float)
signal request_formation(formation_type: String)

# Timing and pacing variables
@export var min_time_between_encounters: float = 180.0  # 3 minutes
@export var max_entities_per_encounter: int = 3
@export var encounter_range: float = 50.0  # How far to look for entities

var time_since_last_encounter: float = 0
var registered_entities: Array[AbstractNPC] = []
var active_entities: Array[AbstractNPC] = []
var player: Node3D

func _ready() -> void:
	# Find player in scene - could also be passed in by the scene manager
	player = get_tree().get_first_node_in_group("player")

func _process(delta: float) -> void:
	update_timing(delta)
	check_encounter_conditions()

func register_entity(entity: AbstractNPC) -> void:
	if !registered_entities.has(entity):
		registered_entities.append(entity)
		print("Director: Registered entity ", entity.name)
		# Connect to entity's lifecycle signals
		entity.tree_exiting.connect(_on_entity_exiting.bind(entity))

func unregister_entity(entity: AbstractNPC) -> void:
	registered_entities.erase(entity)
	active_entities.erase(entity)
	print("Director: Unregistered entity ", entity.name)

func _on_entity_exiting(entity: AbstractNPC) -> void:
	unregister_entity(entity)

func update_timing(delta: float) -> void:
	time_since_last_encounter += delta

func check_encounter_conditions() -> void:
	if time_since_last_encounter >= min_time_between_encounters:
		var available_entities = get_available_entities()
		if !available_entities.is_empty():
			request_encounter(available_entities)

func get_available_entities() -> Array[AbstractNPC]:
	return registered_entities.filter(func(entity): 
		return !active_entities.has(entity) and \
			   entity.global_position.distance_to(player.global_position) <= encounter_range
	)

func request_encounter(available_entities: Array[AbstractNPC]) -> void:
	var num_entities = mini(available_entities.size(), max_entities_per_encounter)
	var selected_entities = available_entities.slice(0, num_entities)
	
	emit_signal("request_player_encounter")
	time_since_last_encounter = 0
	
	for entity in selected_entities:
		active_entities.append(entity)
