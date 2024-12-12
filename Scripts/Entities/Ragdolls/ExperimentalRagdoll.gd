extends GameObject

@export_group("Ragdoll Settings")
@export var skeleton : Skeleton3D 





func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	
	find_interaction_nodes()
	find_properties()
	
	if skeleton != null: 
		enable_skeleton_collision() 


func enable_skeleton_collision() -> void: 
	skeleton.physical_bones_start_simulation()

func disable_skeleton_collision() -> void: 
	skeleton.physical_bones_stop_simulation()

