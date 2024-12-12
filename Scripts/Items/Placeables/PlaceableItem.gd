extends Wieldable_Base
class_name PlaceableWieldable

@export_group("Placeable Settings")
@export var preview_mesh: MeshInstance3D
@export var raycast: RayCast3D

func _process(_delta : float) -> void:
	update_preview()

func update_preview() -> void:
	if raycast.is_colliding():
		var collision_point : Vector3 = raycast.get_collision_point()
		preview_mesh.global_transform.origin = collision_point
		preview_mesh.visible = true
	else:
		preview_mesh.visible = false

func action_primary(_passed_item_reference: InventoryItemPD, _is_released: bool) -> void:
	if _is_released:
		return
	
	if raycast.is_colliding():
		remove_item_from_slot()
		var collision_point  : Vector3 = raycast.get_collision_point()
		
		var placed_object: Node3D = load(str(item_reference.placed_scene)).instantiate()
		get_tree().get_current_scene().add_child(placed_object)
		placed_object.global_transform.origin = collision_point
		
		player_interaction_component.drop_wieldable()
