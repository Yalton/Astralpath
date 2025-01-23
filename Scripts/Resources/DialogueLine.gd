class_name DialogueLine
extends Resource

@export var npc_text: String = ""
@export var player_response: String = "Next"

func _init(text: String = "", response: String = "Next") -> void:
	npc_text = text
	player_response = response
