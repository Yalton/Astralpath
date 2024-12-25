extends Node

@export var game_dialogues: Array[DialogueResource]

var dialogue_dict: Dictionary = {}

func _ready() -> void:
	populate_dictionary()

func populate_dictionary() -> void:
	for dialogue in game_dialogues:
		dialogue_dict[dialogue.dialogue_id] = dialogue

func get_dialogue(dialogue_id: int) -> DialogueResource:
	return dialogue_dict.get(dialogue_id)

func dialogue_exists(dialogue_id: int) -> bool:
	return dialogue_id in dialogue_dict

func get_all_dialogues() -> Array[DialogueResource]:
	return game_dialogues.duplicate()

func get_random_dialogue() -> DialogueResource:
	return game_dialogues[randi() % game_dialogues.size()] if not game_dialogues.is_empty() else null
