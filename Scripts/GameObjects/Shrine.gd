extends GameObject
class_name Shrine

signal artifact_cashed_in(artifact_item: InventoryItemPD)
signal prayer_initiated()
signal object_state_updated(interaction_text: String)

@export var usable_interaction_text: String = "Interact with Shrine"
@export var artifact_interaction_text: String = "Cash in Artifact"
@export var prayer_interaction_text: String = "Pray at Shrine"
@export var interaction_component: InteractionComponent
@export var shop_menu: NodePath  # Path to your shop menu UI scene

@onready var shrine_shop : ShrineShop = $"../shrine_shop"
@onready var submission_effects : Node3D = $"../SubmissionEffects"

var interaction_text: String
var player_interaction_component: PlayerInteractionComponent
var current_interaction_mode: String = "pray"  # Can be "pray" or "cash_in"
var shop_menu_instance: Control

func _ready() -> void:
	self.add_to_group("interactable")
	self.add_to_group("Persist")
	find_interaction_nodes()
	interaction_text = usable_interaction_text
	object_state_updated.connect(_on_object_state_updated)
	object_state_updated.emit(interaction_text)
	
	# Setup shop menu if assigned
	if shop_menu:
		shop_menu_instance = get_node(shop_menu)
		if shop_menu_instance:
			shop_menu_instance.hide()
			# Connect to the close signal from your shop menu
			shop_menu_instance.close_requested.connect(_on_shop_menu_closed)

func _input(event: InputEvent) -> void:
	if shop_menu_instance and shop_menu_instance.visible:
		if event.is_action_pressed("menu") or event.is_action_pressed("interact"):
			close_shop_menu()
			get_viewport().set_input_as_handled()

func interact(player_interaction_component: PlayerInteractionComponent) -> void:
	self.player_interaction_component = player_interaction_component
	
	match current_interaction_mode:
		"cash_in":
			var artifact = player_interaction_component.equipped_wieldable_item
			if artifact and artifact.category == "artifact":
				cash_in_artifact(artifact)
		"pray":
			initiate_prayer()

func cash_in_artifact(artifact: InventoryItemPD) -> void:
	var inventory = player_interaction_component.get_parent().inventory_data
	player_interaction_component.drop_wieldable()
	
	# Find and remove the artifact from inventory slots
	for slot in inventory.inventory_slots:
		if slot and slot.inventory_item == artifact:
			inventory.remove_slot_data(slot)
			break
			
	artifact_cashed_in.emit(artifact)
	player_interaction_component.carrying_artifact = false
	
	# Force immediate update of interaction state and text
	current_interaction_mode = "pray"
	interaction_text = prayer_interaction_text
	object_state_updated.emit(interaction_text)
	
	# Force interaction component to rebuild prompts
	if player_interaction_component:
		player_interaction_component._rebuild_interaction_prompts()
	
	submission_effects.do_effects()
	shrine_shop.add_lira(artifact.price)
	player_interaction_component.send_hint(null, "Artifact cashed in: " + artifact.name)

func initiate_prayer() -> void:
	if shop_menu_instance:
		open_shop_menu()
	prayer_initiated.emit()
	interaction_text = prayer_interaction_text
	object_state_updated.emit(interaction_text)
	player_interaction_component.send_hint(null, "Prayer initiated")

func open_shop_menu() -> void:
	if shop_menu_instance:
		shop_menu_instance.show()
		player_interaction_component.get_parent()._on_pause_movement()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		
		# Optional: Emit signal to hide HUD elements
		player_interaction_component.get_parent().toggled_interface.emit(true)

func close_shop_menu() -> void:
	if shop_menu_instance:
		shop_menu_instance.hide()
		player_interaction_component.get_parent()._on_resume_movement()
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		
		# Optional: Emit signal to show HUD elements
		player_interaction_component.get_parent().toggled_interface.emit(false)

func _on_shop_menu_closed() -> void:
	close_shop_menu()

func _on_object_state_updated(new_text: String) -> void:
	interaction_component.interaction_text = new_text

func set_interaction(carrying_artifact: bool) -> void:
	print("Setting interaction at shrine, carrying_artifact: ", carrying_artifact)
	if carrying_artifact:
		current_interaction_mode = "cash_in"
		interaction_text = artifact_interaction_text
	else:
		current_interaction_mode = "pray"
		interaction_text = prayer_interaction_text
	
	object_state_updated.emit(interaction_text)

func set_state() -> void:
	interaction_text = usable_interaction_text
	object_state_updated.emit(interaction_text)

func save() -> Dictionary:
	var state_dict : Dictionary = {
		"node_path": self.get_path(),
		"pos_x": position.x,
		"pos_y": position.y,
		"pos_z": position.z,
		"rot_x": rotation.x,
		"rot_y": rotation.y,
		"rot_z": rotation.z,
	}
	return state_dict
