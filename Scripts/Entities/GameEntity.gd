@icon("res://COGITO/Assets/Graphics/Editor/CogitoNodeIcon.svg")
extends CharacterBody3D
class_name GameEntity

signal damage_received(damage_info: Dictionary)
signal knockback_received(knockback_force: Vector3)
signal on_water_enter(surface_y: float)
signal on_water_exit

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


var interaction_nodes: Array[Node]
var properties: Properties = null

@export_group("Knockback Settings")
## How long should knockback last
@export var knockback_duration: float = 0.5 # Adjust the duration as needed
## How long should ragdolling last
@export var ragdoll_duration: float = 2.0 # Adjust the duration as needed
## Friction applied to knockback (How fast it slows down)
@export var knockback_friction: float = 10.0
## What Magnitude of knockback velocity should ragdoll the entity
@export var ragdoll_threshold: float = 5.0

@export_group("Water Settings")
@export var water_drag: float = 0.5
@export var swim_speed: float = 5.0
@export var float_force: float = 9.8  # Counteracts gravity

var is_knocked_back: bool = false
var knockback_ragdolled : bool = false
var knockback_velocity: Vector3 = Vector3.ZERO
var knockback_timer: float = 0.0

var in_water: bool = false
var water_surface_y: float = 0.0
var underwater_effect_transition_time: float = 0.5  # Adjust this value to control the transition speed


func _ready() -> void:
	abs_instantiate()

func abs_instantiate() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	find_properties()
	find_interaction_nodes()
	connect("on_water_enter", Callable(self, "_on_water_enter"))
	connect("on_water_exit", Callable(self, "_on_water_exit"))

func set_state() -> void:
	find_properties()

func find_properties() -> void:
	var property_nodes: Array = find_children("", "Properties", true)
	if property_nodes:
		properties = property_nodes[0]
		print(name, ": properties set to ", properties)

func find_interaction_nodes() -> void:
	interaction_nodes = find_children("", "InteractionComponent", true)

func save() -> Dictionary:
	return {
		"filename": get_scene_file_path(),
		"parent": get_parent().get_path(),
		"pos_x": position.x,
		"pos_y": position.y,
		"pos_z": position.z,
		"rot_x": rotation.x,
		"rot_y": rotation.y,
		"rot_z": rotation.z,
	}

func apply_knockback(knockback_force: Vector3) -> void:
	velocity += knockback_force

func weight_speed_multiplier() -> float:
	# Parent implementation
	return 1.0
	
func _on_body_entered(body: Node3D) -> void:
	if body.get("properties"):
		properties.check_for_systemic_reactions(body)

func _on_water_enter(surface_y: float) -> void:
	print(self, " Has entered the water")
	in_water = true
	water_surface_y = surface_y

func _on_water_exit() -> void:
	print(self, " Has left the water")
	in_water = false

#func process_water_movement(delta: float) -> void:
	#var water_depth = water_surface_y - global_position.y
	#
	## Apply buoyancy
	#if water_depth > 0:
		#velocity.y += float_force * delta
	#
	## Apply water drag
	#velocity *= (1.0 - water_drag * delta)
	#
	## Modify gravity effect
	#velocity.y -= gravity * delta * 0.3  # Reduced gravity effect in water
	
