class_name PlayerManager
extends Node3D

@export var player: TherapistPlayer
@export var dialogue_controller: DialogueController
@export var root_node: NodePath

func _ready() -> void:
	var root = get_node_or_null(root_node)
	if root:
		root.start_dialogue.connect(_on_start_dialogue)

func _on_start_dialogue(dialogue_id: int) -> void:
	var dialogue = DialogueRegistry.get_dialogue(dialogue_id)
	if dialogue:
		dialogue_controller.start_dialogue(dialogue)
