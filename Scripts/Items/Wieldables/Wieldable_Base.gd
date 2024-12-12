extends WieldableItem
class_name Wieldable_Base

@export_group("Throwable Settings")
@export var projectile_override: PackedScene
@export var projectile_velocity: float
@onready var bullet_point: Node3D = %Bullet_Point

@export_group("Audio")
@export var sound_primary_use: AudioStream
@export var sound_reload: AudioStream

# var player_inventory: InventoryPD
# var item_slot: InventorySlotPD

func _ready() -> void:
	pass
		
func equip(_player_interaction_component: PlayerInteractionComponent) -> void:
	print("Equipping ConsumableWieldable, playing animation, ", anim_equip)
	animation_player.play(anim_equip)
	player_interaction_component = _player_interaction_component
	player_inventory = player_interaction_component.get_parent().inventory_data
	item_slot = get_slot_reference()
	
	# Check if the necessary components are assigned
	if not animation_player:
		print("Animation Player is not assigned")
	if not player_interaction_component:
		print("Player Interaction Component is not assigned")
	if not player_inventory:
		print("Player Inventory is not assigned")
	if not item_slot:
		print("Item Slot is not assigned")

func get_slot_reference() -> InventorySlotPD:
	var slot_reference: InventorySlotPD
	if player_inventory != null:
		for slot : InventorySlotPD in player_inventory.inventory_slots:
			if slot != null and slot.inventory_item.name == item_reference.name:
				slot_reference = slot
				print("Found slot reference for item: ", item_reference.name)
				break
	else:
		print("Player Inventory is null")
	return slot_reference

func action_secondary(_passed_item_reference: InventoryItemPD, is_released: bool) -> void:
	if is_released:
		return
	
	if animation_player.is_playing():
		print("Animation is already playing")
		return
	
	audio_stream_player_3d.stream = sound_primary_use
	audio_stream_player_3d.play()
	
	animation_player.play(anim_action_secondary)
	
	unequip()
	
	if item_slot:
		item_slot.quantity -= 1
		if item_slot.quantity < 1:
			player_inventory.remove_slot_data(item_slot)
			item_reference.put_away()
		else:
			equip(player_interaction_component)
	
	player_inventory.inventory_updated.emit(player_inventory)
	
	var _camera_collision: Vector3 = player_interaction_component.Get_Camera_Collision()
	var Direction: Vector3 = (_camera_collision - bullet_point.get_global_transform().origin).normalized()
	
	var projectile: Node3D = instantiate_projectile()
	bullet_point.add_child(projectile)
	projectile.damage_amount = _passed_item_reference.base_thrown_damage_info
	projectile.set_linear_velocity(Direction * projectile_velocity)
	projectile.reparent(get_tree().get_current_scene())
	print("Projectile instantiated and thrown")

func instantiate_projectile() -> Node3D:
	if projectile_override != null:
		print("Using projectile override")
		return projectile_override.instantiate()
	else:
		print("Using drop scene as projectile")
		return load(str(item_reference.drop_scene)).instantiate()
