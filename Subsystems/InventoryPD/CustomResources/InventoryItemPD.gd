extends Resource
class_name InventoryItemPD

signal charge_changed()
## Id of Item as it appears in game.
@export var id: int
## Name of Item as it appears in game.
@export var name: String = ""
## Category of Item as it appears in game.
@export var category: String = ""
## Description of Item as it'll appear in the HUD / Inventory menu
@export_multiline var description: String = ""
## Determines if the Item should appear in the shop 
@export var in_shop: bool
## Price of the item in the shop
@export var price: int

## Icon of Item for HUD / Inventory
@export var icon: Texture2D
## Sets if an item can be stackable or not. Usually used for consumables or ammo.
@export var is_stackable: bool = false
@export_range(1, 99) var stack_size: int
## Path to Scene that will be spawned when item is removed from inventory to be dropped into the world.
@export_file("*.tscn") var drop_scene: String
## Icon that is displayed with the hint that pops up when used. If left blank, the default hint icon is shown.
@export var hint_icon_on_use: Texture2D
## Hint that is displayed when used. For example "Potion replenished 10 HP!"
@export var hint_text_on_use: String
@export var base_thrown_damage_info: DamageInfo

		
@export_subgroup("Audio")
## Audio that plays when item is used.
@export var sound_use: AudioStream
@export var sound_pickup: AudioStream
@export var sound_drop: AudioStream

@export_group("Wieldable settings")
@export var is_wieldable: bool = true
@export var wieldable_scene: PackedScene
@export var wieldable_data_icon: Texture2D
@export var no_reload: bool = false
@export var charge_max: float = 0
@export var ammo_item_name: String = ""
@export var charge_current: float = 0
@export var wieldable_range: float = 10
@export var wieldable_animations: WieldableAnimations
@export var wieldable_damage_info: DamageInfo


var player_interaction_component: PlayerInteractionComponent
var is_being_wielded: bool = false
var wielded_item: InventoryItemPD
var wieldable_data_text: String = ""

func _init() -> void:
	if not base_thrown_damage_info:
		base_thrown_damage_info = DamageInfo.new()
		base_thrown_damage_info.bludgeoning = 1.0

func use(target: Node3D) -> bool:
	# Target should always be player? Null check to override using the SceneManager, which stores a reference to current player node
	if target == null or target.is_in_group("external_inventory"):
		print("Bad target pass. Setting target to: ", SceneManager._current_player_node)
		target = SceneManager._current_player_node
		
	player_interaction_component = target.player_interaction_component
	if player_interaction_component.carried_object != null:
		player_interaction_component.send_hint(null, "Can't equip item while carrying.")
		return false
	if is_being_wielded:
		print("Inventory item: ", player_interaction_component, " is putting away wieldable ", name)
		put_away()
		return true
	else:
		print("Inventory item: ", player_interaction_component, " is taking out wieldable ", name)
		take_out()
		return true


# Functions for WIELDABLES
func take_out() -> void:
	if player_interaction_component.is_changing_wieldables:
		return
		
	print("Taking out ", name)
	is_being_wielded = true
	update_wieldable_data(player_interaction_component)
	player_interaction_component.change_wieldable_to(self)


func put_away() -> void:
	if player_interaction_component.is_changing_wieldables:
		return
		
	print("Putting away ", name)
	is_being_wielded = false
	update_wieldable_data(player_interaction_component)
	player_interaction_component.change_wieldable_to(null)

func drop() -> void:
	if player_interaction_component.is_changing_wieldables:
		return
		
	print("Dropping ", name)
	is_being_wielded = false
	update_wieldable_data(player_interaction_component)
	player_interaction_component.drop_wieldable()

func update_wieldable_data(_player_interaction_component: PlayerInteractionComponent) -> void:
	if _player_interaction_component: # Only update if something get's passed
		if is_being_wielded:
			if !no_reload:
				_player_interaction_component.updated_wieldable_data.emit(self, get_item_amount_in_inventory(ammo_item_name), get_ammo_item(ammo_item_name))
			else:
				_player_interaction_component.updated_wieldable_data.emit(self, 0, null)
		else:
			_player_interaction_component.updated_wieldable_data.emit(null, 0, null)


func subtract(amount: float) -> void:
	charge_current -= amount
	if charge_current < 0:
		charge_current = 0
		player_interaction_component.send_hint(null, name + " is out of battery.")
	
	if is_being_wielded:
		update_wieldable_data(player_interaction_component)
	
	charge_changed.emit()
	

func add(amount: float) -> void:
	charge_current += amount
	if charge_current > charge_max:
		charge_current = charge_max
	
	if is_being_wielded:
		update_wieldable_data(player_interaction_component)
	charge_changed.emit()


# Function to get the AmmoItemPD
func get_ammo_item(item_name_to_check_for: String) -> InventoryItemPD:
	var ammo_item: InventoryItemPD
	if player_interaction_component.get_parent().inventory_data != null:
		var inventory_to_check: InventoryPD = player_interaction_component.get_parent().inventory_data
		for slot: InventorySlotPD in inventory_to_check.inventory_slots:
			if slot != null and slot.inventory_item.name == item_name_to_check_for:
				ammo_item = slot.inventory_item
				
	return ammo_item


# Function to get the amount of ammo in the player inventory
func get_item_amount_in_inventory(item_name_to_check_for: String) -> int:
	var item_count: int = 0
	if player_interaction_component.get_parent().inventory_data != null:
		var inventory_to_check: InventoryPD = player_interaction_component.get_parent().inventory_data
		for slot: InventorySlotPD in inventory_to_check.inventory_slots:
			if slot != null and slot.inventory_item.name == item_name_to_check_for:
				item_count += slot.quantity
				
	return item_count
	
func save() -> Dictionary:
	var saved_item_data: Dictionary = {
		"resource": self,
		"charge_current": charge_current
	}
	return saved_item_data


func build_wieldable_scene() -> Node:
	var scene: WieldableItem = wieldable_scene.instantiate()
	scene.item_reference = self
	scene.instantiate_animations()
	print("Building scene, scene is: ", scene)
	return scene


func is_consumable() -> bool:
	return false
