extends RigidBody3D

class_name RigidGameObject

signal damage_received(damage_value: float)

@export var damage_amount: int = 0
var interaction_nodes: Array[Node]
var properties: Properties = null
#var properties : int

#var initial_velocity : Vector3

func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	
	find_interaction_nodes()
	find_properties()

func set_state()  -> void:
	find_properties()

func find_interaction_nodes() -> void:
	interaction_nodes = find_children("", "InteractionComponent", true)

func find_properties() -> void:
	var property_nodes : Array = find_children("", "Properties", true)
	if property_nodes:
		properties = property_nodes[0]
		print(name, ": properties set to ", properties)

func save() -> Dictionary:
	var node_data: Dictionary = {
		"filename": get_scene_file_path(),
		"parent": get_parent().get_path(),
		"interaction_nodes": interaction_nodes,
		"pos_x": position.x,
		"pos_y": position.y,
		"pos_z": position.z,
		"rot_x": rotation.x,
		"rot_y": rotation.y,
		"rot_z": rotation.z,
	}
	return node_data

func _on_body_entered(body: Node3D) -> void:
	if body.has_method("save"):
		properties.check_for_systemic_reactions(body)
	print("Cogito Rigid Body entered detected")
	emit_signal("body_entered", body) # Emit the body_entered signal
