extends Node3D
class_name ItemSpawner

@export var spawn_radius: float = 5.0
@export var spawn_height: float = 1.0
@export var signal_emitter: Node

func _ready():
	if signal_emitter == null:
		push_error("Signal emitter not set for ItemSpawner")
		return
	
	if signal_emitter.has_signal("items_purchased_signal"):
		signal_emitter.connect("items_purchased_signal", _on_items_purchased)
	else:
		push_error("Signal emitter does not have items_purchased_signal")

func _on_items_purchased(items: Array[InventoryItemPD]):
	for item in items:
		spawn_item(item)

func spawn_item(item: InventoryItemPD):
	if item.drop_scene.is_empty():
		push_error("Item " + item.name + " does not have a drop scene")
		return

	var scene = load(item.drop_scene)
	if scene == null:
		push_error("Could not load drop scene for item " + item.name)
		return

	var instance = scene.instantiate()
	
	# Set random position within radius
	var spawn_position = Vector3(
		randf_range(-spawn_radius, spawn_radius),
		spawn_height,
		randf_range(-spawn_radius, spawn_radius)
	)
	
	instance.global_transform.origin = global_transform.origin + spawn_position

	# Add the instance to the scene
	get_tree().current_scene.add_child(instance)

	print("Spawned item: " + item.name + " at position: " + str(instance.global_transform.origin))
