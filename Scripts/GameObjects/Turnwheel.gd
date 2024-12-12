extends AnimatableBody3D

signal object_state_updated(interaction_text: String)
signal interaction_completed

@onready var audio_stream_player_3d: AudioStreamPlayer3D = $AudioStreamPlayer3D

## AudioStream to play while holding.
@export var hold_audio_stream: AudioStream
## Drag the nodes you want to get triggered in here from your scene hierarchy. Their interact func will be called when hold is complete.
@export var nodes_to_trigger: Array[Node]

var is_being_held: bool = false
var interaction_nodes: Array[Node]

func _ready() -> void:
	self.add_to_group("save_object_state")
	self.add_to_group("interactable")
	
	interaction_nodes = find_children("", "InteractionComponent", true) # Grabs all attached interaction components
	audio_stream_player_3d.stream = hold_audio_stream
	
	for node: Node in interaction_nodes:
		if node and node.has_signal("is_being_held"):
			node.is_being_held.connect(_on_being_held)

func _on_being_held(_time_remaining: float) -> void:
	if !audio_stream_player_3d.playing:
		audio_stream_player_3d.play()

func interact(_player_interaction_component: PlayerInteractionComponent) -> void:
	audio_stream_player_3d.stop()
	print("Interaction completed")
	emit_signal("interaction_completed")
	for node: Node in nodes_to_trigger:
		node.interact(null)

func set_state() -> void:
	pass

func save() -> Dictionary:
	var state_dict: Dictionary = {
		"node_path": self.get_path(),
		"pos_x": position.x,
		"pos_y": position.y,
		"pos_z": position.z,
		"rot_x": rotation.x,
		"rot_y": rotation.y,
		"rot_z": rotation.z,
	}
	return state_dict
