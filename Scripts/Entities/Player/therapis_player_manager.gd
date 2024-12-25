class_name PlayerManager
extends Node3D

# References to child nodes
@onready var player: TherapistPlayer = $Player
@onready var dialogue_controller: DialogueController = $DialogueController

func _ready() -> void:
	# Connect to root node's dialogue signal
	var root = get_tree().root.get_node("TherapyOffice")
	if root:
		root.start_dialogue.connect(_on_start_dialogue)

func _on_start_dialogue(dialogue_id: String) -> void:
	var dialogue = DialogueRegistry.get_dialogue(dialogue_id)
	if dialogue:
		dialogue_controller.start_dialogue(dialogue)
