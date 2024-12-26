class_name TherapyOffice
extends Node3D

signal start_dialogue(dialogue_id: int)

@export var current_dialogue_id: int = 1
@onready var dialogue_timer: Timer = $DialogueTimer

func _ready() -> void:
	print("TherapyOffice: _ready called")
	print("TherapyOffice: Current dialogue ID:", current_dialogue_id)
	
	# Use existing timer instead of creating new one
	dialogue_timer = $DialogueTimer
	dialogue_timer.timeout.connect(_on_dialogue_timer_timeout)
	dialogue_timer.start()
	print("TherapyOffice: Timer started")

func _on_dialogue_timer_timeout() -> void:
	print("TherapyOffice: Timer timeout - triggering dialogue:", current_dialogue_id)
	trigger_npc_dialogue(current_dialogue_id)

func trigger_npc_dialogue(dialogue_id: int) -> void:
	print("TherapyOffice: Emitting start_dialogue with ID:", dialogue_id)
	start_dialogue.emit(dialogue_id)
