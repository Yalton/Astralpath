extends Node3D
class_name GameObject

signal damage_received(damage_value:float)
signal on_water_enter(surface_y: float)
signal on_water_exit

@export var damage_amount : DamageInfo 
@export var float_force := 1.0
@export var water_drag := 0.05
@export var water_angular_drag := 0.05

var interaction_nodes : Array[Node]
var properties : Properties = null
var in_water := false
var water_surface_y := 0.0

@onready var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
@onready var rigid_body: RigidBody3D = get_node_or_null(".") as RigidBody3D

func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist") #Adding object to group for persistence
	find_interaction_nodes()
	find_properties()


# Future method to set object state when a scene state file is loaded.
func set_state() -> void:
	#TODO: Find a way to possibly save health of health attribute.
	find_properties()
	pass

func find_interaction_nodes() -> void:
	interaction_nodes = find_children("","InteractionComponent",true) #Grabs all attached interaction components

func find_properties() -> void:
	var property_nodes : Array = find_children("","Properties",true) #Grabs all attached property components
	if property_nodes:
		properties = property_nodes[0]
		print(name, ": properties set to ", properties)

# Function to handle persistence and saving
func save() -> Dictionary:
	var node_data : Dictionary = {
		"filename" : get_scene_file_path(),
		"parent" : get_parent().get_path(),
		#"slot_data" : slot_data,
		#"item_charge" : slot_data.inventory_item.charge_current,
		"interaction_nodes" : interaction_nodes,
		"pos_x" : position.x,
		"pos_y" : position.y,
		"pos_z" : position.z,
		"rot_x" : rotation.x,
		"rot_y" : rotation.y,
		"rot_z" : rotation.z,
		
	}
	return node_data

func _on_body_entered(body: Node3D) -> void:
	# Using this check to only call interactions on other Cogito Objects. #TODO: could be a better check...
	if body.has_method("save"):
		properties.check_for_systemic_reactions(body)

func _on_water_enter(surface_y: float):
	in_water = true
	water_surface_y = surface_y

func _on_water_exit():
	in_water = false

func _physics_process(delta):
	if in_water and rigid_body != null:
		var depth = water_surface_y - global_position.y
		if depth > 0:
			var buoyancy_force = Vector3.UP * float_force * gravity * depth
			rigid_body.apply_central_force(buoyancy_force)

func _integrate_forces(state: PhysicsDirectBodyState3D):
	if in_water and rigid_body != null:
		state.linear_velocity *= 1 - water_drag
		state.angular_velocity *= 1 - water_angular_drag
