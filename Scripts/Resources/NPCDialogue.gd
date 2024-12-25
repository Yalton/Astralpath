class_name DialogueResource
extends Resource

@export var dialogue_lines: Array[DialogueLine] = []
@export var dialogue_id: String = ""

func add_line(npc_text: String, player_response: String = "Next") -> void:
	dialogue_lines.append(DialogueLine.new(npc_text, player_response))

func get_line(index: int) -> DialogueLine:
	if index >= 0 and index < dialogue_lines.size():
		return dialogue_lines[index]
	return null

func get_line_count() -> int:
	return dialogue_lines.size()
