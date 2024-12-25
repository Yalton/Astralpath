class_name DialogueRegistry
extends Node

# Dictionary to store all loaded dialogue sequences
# Key: dialogue_id, Value: DialogueResource
var dialogue_sequences: Dictionary = {}

func _ready() -> void:
	load_all_dialogues()

func load_all_dialogues() -> void:
	var dir = DirAccess.open("res://Resources/Dialogues")
	if not dir:
		push_error("Failed to open dialogue directory")
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".tres"):
			var dialogue = load("res://Resources/Dialogues/" + file_name) as DialogueResource
			if dialogue:
				dialogue_sequences[dialogue.dialogue_id] = dialogue
		file_name = dir.get_next()
	
	dir.list_dir_end()

func get_dialogue(dialogue_id: String) -> DialogueResource:
	if dialogue_sequences.has(dialogue_id):
		return dialogue_sequences[dialogue_id]
	push_error("Dialogue sequence not found: " + dialogue_id)
	return null
