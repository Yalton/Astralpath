extends Node3D
class_name WieldableItem

@export_group("General Wieldable Settings")
## Item resource that this wieldable refers to.
var item_reference: InventoryItemPD
## Visible parts of the wieldable. Used to hide/show on equip/unequip.
@export var wieldable_mesh: Node3D

@export_group("Animations")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var audio_stream_player_3d: AudioStreamPlayer3D = $AudioStreamPlayer3D

@export_group("IKSettings")
@export var twoHanded: bool = false
@export var rightHandAttachment: Node3D
@export var leftHandAttachment: Node3D

@export_group("Audio")
@export var sound_drop: AudioStream

var player_interaction_component: PlayerInteractionComponent

var player_inventory: InventoryPD
var item_slot: InventorySlotPD

var rightHandAttachmentPath: NodePath
var leftHandAttachmentPath: NodePath

var anim_equip: String
var anim_unequip: String
var anim_action_primary: String
var anim_action_secondary: String
var anim_reload: String

### Every wieldable needs the following functions:
### equip(_player_interaction_component), unequip(), action_primary(), action_secondary(), reload()

func _ready() -> void:
	if wieldable_mesh:
		wieldable_mesh.hide()
		
	# Set up the NodePaths
	if rightHandAttachment:
		rightHandAttachmentPath = get_path_to(rightHandAttachment)
	if leftHandAttachment:
		leftHandAttachmentPath = get_path_to(leftHandAttachment)

func instantiate_animations() -> void:
	anim_equip = item_reference.wieldable_animations.item_anim_equip
	anim_unequip = item_reference.wieldable_animations.item_anim_equip
	anim_action_primary = item_reference.wieldable_animations.item_anim_action_primary
	anim_action_secondary = item_reference.wieldable_animations.item_anim_action_secondary
	anim_reload = item_reference.wieldable_animations.item_anim_reload

# Function called when wieldable is unequipped.
func equip(_player_interaction_component: PlayerInteractionComponent) -> void:
	animation_player.play(anim_equip)
	player_interaction_component = _player_interaction_component
	player_inventory = player_interaction_component.get_parent().inventory_data
	if player_inventory == null:
		print("Warning: player_inventory is null in equip function for item: ", item_reference.name)
	item_slot = get_slot_reference()

# Function called when wieldable is unequipped.
func unequip() -> void:
	animation_player.play(anim_unequip)

# Primary action called by the Player Interaction Component when flashlight is wielded.
func action_primary(_passed_item_reference: InventoryItemPD, _is_released: bool) -> void:
	pass

# Secondary action called by the Player Interaction Component when flashlight is wielded.
func action_secondary(_passed_item_reference: InventoryItemPD, _is_released: bool) -> void:
	pass

func action_drop(_passed_item_reference: InventoryItemPD) -> void:
	if animation_player.is_playing():
		print("Animation is already playing")
		return
	
	if sound_drop: 
		audio_stream_player_3d.stream = sound_drop
		audio_stream_player_3d.play()

	if wieldable_mesh:
		wieldable_mesh.hide()

	## Stop the animation player
	#animation_player.stop()
	## Reset the animation player to its initial state
	#animation_player.seek(0, true)
	
	item_reference.drop()
	
	if player_inventory == null:
		print("Error: player_inventory is null for item: ", item_reference.name)
		return
		
	if item_slot:
		if item_slot.inventory_item.is_stackable:
			item_slot.quantity -= 1
			if item_slot.quantity < 1:
				player_inventory.remove_slot_data(item_slot)
		else:
			player_inventory.remove_slot_data(item_slot)
	
	player_inventory.inventory_updated.emit(player_inventory)

	var _camera_collision: Vector3 = player_interaction_component.Get_Camera_Collision()
	var Direction: Vector3 = (_camera_collision - global_transform.origin).normalized()

	var projectile: Node3D = instantiate_projectile()
	get_tree().get_current_scene().add_child(projectile)
	projectile.global_transform.origin = global_transform.origin
	projectile.damage_amount = _passed_item_reference.wieldable_damage_info
	projectile.set_linear_velocity(Direction * 5)

	print("Projectile instantiated and thrown")

# Function called when wieldable reload is attempted
func reload() -> void:
	pass

func instantiate_projectile() -> Node3D:
	print("Using drop scene as projectile")
	return load(str(item_reference.drop_scene)).instantiate()

func get_slot_reference() -> InventorySlotPD:
	var slot_reference: InventorySlotPD
	if player_inventory != null:
		for slot: InventorySlotPD in player_inventory.inventory_slots:
			if slot != null and slot.inventory_item.name == item_reference.name:
				slot_reference = slot
				print("Found slot reference for item: ", item_reference.name)
				break
	else:
		print("Player Inventory is null")
	return slot_reference

func remove_item_from_slot() -> void:
	### Reduce the stack of the dart items:
	if item_slot:
		item_slot.quantity -= 1
		if item_slot.quantity < 1:
			player_inventory.remove_slot_data(item_slot)
			item_reference.put_away()
		else:
			equip(player_interaction_component)
	
	player_inventory.inventory_updated.emit(player_inventory)
