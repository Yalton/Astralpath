class_name TherapyOffice
extends Node3D

signal start_dialogue(dialogue_id: int)

# Example function that could be called by an interactable object
func trigger_npc_dialogue(dialogue_id: int) -> void:
	start_dialogue.emit(dialogue_id)
