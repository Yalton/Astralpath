extends Node3D
class_name PlayerInteractionComponent

# Signals for UI/HUD use
signal interaction_prompt(interaction_text: String)
signal hint_prompt(hint_icon: Texture2D, hint_text: String)
signal updated_wieldable_data(wielded_item: InventoryItemPD, ammo_in_inventory: int, ammo_item: AmmoItemPD)
# Signals for Interaction raycast system
signal interactive_object_detected(interaction_nodes: Array[Node])
signal nothing_detected()
signal started_carrying(interaction_node: Node)
signal is_rotating_object(is_rotating: bool)
signal rotate_carried_object(rotation: Vector3)
signal item_action(action: String)

## Raycast3D for interaction check.
@export var interaction_raycast: InteractionRayCast
@export var ui_interaction_raycast: RayCast3D
## List of Wieldable nodes
@export var right_hand_ik: SkeletonIK3D
@export var left_hand_ik: SkeletonIK3D
@export var wieldable_container: Node3D
@export var player_animation_tree: AnimationTree
#@export var wieldable_nodes: Array[Node]

var interactable: Node3D: # Updated via signals from InteractionRayCast
	set = _set_interactable
var carried_object: Node3D = null: # Used for carryable handling.
	set = _set_carried_object
var is_carrying: bool:
	get: return carried_object != null
## Power with which object are thrown (opposed to being dropped)
@export var throw_power: float = 10
var is_changing_wieldables: bool = false # Used towieldables avoid any input acitons while wieldables are being swapped

# Various variables used for wieldable handling
var equipped_wieldable_item: InventoryItemPD = null
var equipped_wieldable_node: Node = null
var current_diegetic_ui: Node = null
var is_interacting_with_ui: bool = false

var var_is_rotating_object: bool = false
var mouse_motion: Vector2 = Vector2.ZERO
var look_vector: Vector3
var device_id: int = -1 # Used for displaying correct input prompts depending on input device.

var is_wielding: bool:
	get: return equipped_wieldable_item != null
var player_rid: RID

var hand_smoothing_speed: float = 10.0 # Adjust this value to change smoothing speed
var carrying_artifact: bool

func _ready() -> void:
	if not ui_interaction_raycast:
		push_error("UI Interaction RayCast not set in PlayerInteractionComponent")
	
	if not interaction_raycast:
		push_error("Interaction RayCast not set in PlayerInteractionComponent")
	else:
		print("Interaction RayCast set successfully: ", interaction_raycast)
		_setup_interaction_raycast_connections()

func _setup_interaction_raycast_connections() -> void:
	if interaction_raycast:
		if not interaction_raycast.is_connected("interactable_seen", Callable(self, "_on_interaction_raycast_interactable_seen")):
			interaction_raycast.connect("interactable_seen", Callable(self, "_on_interaction_raycast_interactable_seen"))
		if not interaction_raycast.is_connected("interactable_unseen", Callable(self, "_on_interaction_raycast_interactable_unseen")):
			interaction_raycast.connect("interactable_unseen", Callable(self, "_on_interaction_raycast_interactable_unseen"))
		print("Interaction raycast signals connected successfully")
	else:
		push_error("Cannot connect signals: Interaction RayCast is null")

func exclude_player(rid: RID) -> void:
	player_rid = rid
	interaction_raycast.add_exception_rid(rid)

func _process(_delta: float) -> void:
	if !carried_object:
		var_is_rotating_object = false
		is_rotating_object.emit(false)
	if is_interacting_with_ui and current_diegetic_ui:
		handle_ui_interaction()
	if is_wielding and equipped_wieldable_item.category == "artifact":
		carrying_artifact = true
	elif is_wielding and equipped_wieldable_item.category != "artifact":
		carrying_artifact = false
	interaction_raycast.carrying_artifact = carrying_artifact


#region 
####################################################################################
# DEBUG SHIT 
#
	#if equipped_wieldable_node: 
		#DebugDraw3D.draw_sphere(equipped_wieldable_node.global_position, 0.1, Color.GREEN)
		#print("Debug: Wieldable position: ", equipped_wieldable_node.global_position)
#
		## Check if rightHandAttachment exists and draw it
		#if equipped_wieldable_node.has_node("RightHandAttachment"):
			#var right_hand_attachment = equipped_wieldable_node.get_node("RightHandAttachment")
			#DebugDraw3D.draw_sphere(right_hand_attachment.global_position, 0.12, Color.RED)
			#print("Debug: Right hand attachment position: ", right_hand_attachment.global_position)
#
		## Visualize IK targets
		#if right_hand_ik and right_hand_ik.is_running():
			#var target_node = get_node_or_null(right_hand_ik.target_node)
			#if target_node:
				#DebugDraw3D.draw_sphere(target_node.global_position, 0.1, Color.BLUE)
				#DebugDraw3D.draw_line(right_hand_ik.get_parent().global_position, target_node.global_position, Color.YELLOW)
				#print("Debug: Right hand IK target position: ", target_node.global_position)
				#var skeleton = right_hand_ik.get_parent()
				#var bone_idx = skeleton.find_bone(right_hand_ik.tip_bone)
				#
				#while bone_idx != -1:
					#var parent_idx = skeleton.get_bone_parent(bone_idx)
					#if parent_idx != -1:
						#var start = skeleton.get_bone_global_pose(bone_idx).origin
						#var end = skeleton.get_bone_global_pose(parent_idx).origin
						#DebugDraw3D.draw_line(start, end, Color.YELLOW)
					#bone_idx = parent_idx
			#else:
				#print("Debug: Right hand IK target node not found")
#
		#if left_hand_ik and left_hand_ik.is_running():
			#var left_target_node = get_node_or_null(left_hand_ik.target_node)
			#if left_target_node:
				#DebugDraw3D.draw_sphere(left_target_node.global_position, 0.1, Color.CYAN)
				#DebugDraw3D.draw_line(left_hand_ik.get_parent().global_position, left_target_node.global_position, Color.MAGENTA)
				#print("Debug: Left hand IK target position: ", left_target_node.global_position)
			#else:
				#print("Debug: Left hand IK target node not found")
	#else: 
		#DebugDraw3D.draw_sphere(wieldable_container.global_position, 0.05, Color.RED)
		##print("Debug: wieldable_container position: ", wieldable_container.position)

#endregion 

	draw_interaction_raycast()

func draw_interaction_raycast() -> void:
	if interaction_raycast:
		var start_point = interaction_raycast.global_position
		var end_point = start_point + interaction_raycast.target_position
		
		# Draw the raycast beam
		#DebugDraw3D.draw_line(start_point, end_point, Color.YELLOW)
		
		# Draw a sphere at the collision point if the raycast is colliding
		if interaction_raycast.is_colliding():
			var collision_point = interaction_raycast.get_collision_point()
			DebugDraw3D.draw_sphere(collision_point, 0.05, Color.RED)
			

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("interact2"):
		var action: String = "interact" if event.is_action_pressed("interact") else "interact2"
		# if carrying an object, drop it.
		_handle_interaction(action)
		
	if is_carrying and !get_parent().is_movement_paused and is_instance_valid(carried_object):
		if Input.is_action_just_pressed("action_primary"):
			carried_object.throw(throw_power * carried_object.get_mass())
			print("carried_object.throw(throw_power)")

		# Capture the mouse motion while the right mouse button is held down
		if event is InputEventMouseMotion and var_is_rotating_object:
			var rotation_speed: float = 0.1 # Adjust the rotation speed as needed
			mouse_motion = event.relative
			#print("mouse_motion, ", mouse_motion)
			#print("Desired Y Rotation: ", deg_to_rad(mouse_motion.x * rotation_speed))
			#print("Desired X Rotation: ", deg_to_rad(mouse_motion.y * rotation_speed))

			var rotation_x: float = deg_to_rad(mouse_motion.y * rotation_speed)
			var rotation_y: float = deg_to_rad(mouse_motion.x * rotation_speed)
			var desired_rotation: Vector3 = Vector3(rotation_x, rotation_y, 0)
			rotate_carried_object.emit(desired_rotation)
			#
			#DebugLogging.log_message(["Carried object rotation: ", carried_object.parent_object.rotation])
		# Capture the mouse scroll wheel to control the Z rotation
		if event is InputEventMouseButton and var_is_rotating_object:
			var scroll_speed: float = 0.05 # Adjust the scroll speed as needed
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				var rotation_z: float = -scroll_speed
				var desired_rotation: Vector3 = Vector3(0, 0, rotation_z)
				rotate_carried_object.emit(desired_rotation)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				var rotation_z: float = scroll_speed
				var desired_rotation: Vector3 = Vector3(0, 0, rotation_z)
				rotate_carried_object.emit(desired_rotation)
		### Emit the signal when the right mouse button is pressed or released
		if Input.is_action_just_pressed("action_secondary"):
			print("is_rotating_object.emit(true)")
			is_rotating_object.emit(true)
		elif Input.is_action_just_released("action_secondary"):
			print("is_rotating_object.emit(false)")
			is_rotating_object.emit(false)
		
		## Capture the mouse motion when the right mouse button is pressed
		#if event is InputEventMouseMotion and Input.is_action_just_pressed("action_secondary"):
			#mouse_motion = event.relative

	else:
		mouse_motion = Vector2.ZERO
	
	# Wieldable primary Action Input
	if is_wielding and !get_parent().is_movement_paused:
		if Input.is_action_just_pressed("action_primary"):
			attempt_action_primary(false)
		if Input.is_action_just_released("action_primary"):
			attempt_action_primary(true)
		
		if Input.is_action_just_pressed("action_secondary"):
			attempt_action_secondary(false)
		if Input.is_action_just_released("action_secondary"):
			attempt_action_secondary(true)
		
		if event.is_action_pressed("reload"):
			attempt_reload()
			return
			
		if event.is_action_pressed("action_drop"):
			attempt_drop()
			return

func handle_ui_interaction() -> void:
	if ui_interaction_raycast.is_colliding():
		var collision_point = ui_interaction_raycast.get_collision_point()
		var local_point = current_diegetic_ui.area_3d.global_transform.affine_inverse() * collision_point
		print("UI Interaction raycast is colliding collision_point: ", collision_point)
		current_diegetic_ui.handle_interaction(local_point)
	# else: 
	# 	print ("ui_interaction_raycast.is_colliding():  " ,ui_interaction_raycast.is_colliding() ," ui_interaction_raycast.get_collider() == current_diegetic_ui.area_3d ", ui_interaction_raycast.get_collider()) 

func _handle_interaction(action: String) -> void:
	# if carrying an object, drop it.
	if is_carrying:
		if is_instance_valid(carried_object) and carried_object.input_map_action == action:
			carried_object.throw(1)
			return
		elif !is_instance_valid(carried_object):
			stop_carrying()
			return

	# Check if we have an interactable in view and are pressing the correct button
	if interactable != null and not is_carrying:
		for node: InteractionComponent in interactable.interaction_nodes:
			if node.input_map_action == action and not node.is_disabled:
				node.interact(self)
				# Update the prompts after an interaction. This is especially crucial for doors and switches.
				_rebuild_interaction_prompts()
				break

## Helper function to always get raycast destination point
func get_interaction_raycast_tip(distance_offset: float) -> Vector3:
	var destination_point: Vector3 = interaction_raycast.global_position + (interaction_raycast.target_position.z - distance_offset) * get_viewport().get_camera_3d().get_global_transform().basis.z
	if interaction_raycast.is_colliding():
		if destination_point == interaction_raycast.get_collision_point():
			print("Interaction raycast is colliding collision_point: ", destination_point)
			return interaction_raycast.get_collision_point()
		else:
			return destination_point
	else:
		return destination_point

### Carryable Management
func start_carrying(_carried_object: Node3D) -> void:
	carried_object = _carried_object

func stop_carrying() -> void:
	carried_object = null
	_rebuild_interaction_prompts() # Ensures the drop prompt gets deleted

func update_player_animations(wieldable_item: InventoryItemPD = null):
	if not player_animation_tree:
		print("Warning: player_animation_tree not set in PlayerInteractionComponent")
		return
	
	var animations = wieldable_item.wieldable_animations if wieldable_item else null
	
	var animation_nodes = {
		"take_out": "root/UpperBody/item_tree/standard_items/take_out",
		"hold": "root/UpperBody/item_tree/standard_items/hold",
		"put_away": "root/UpperBody/item_tree/standard_items/put_away",
		"primary": "root/UpperBody/item_tree/standard_items/primary",
		"secondary": "root/UpperBody/item_tree/standard_items/secondary",
		"reload": "root/UpperBody/item_tree/standard_items/reload",
		"drop": "root/UpperBody/item_tree/standard_items/drop"
	}
	
	for node_name in animation_nodes:
		var animation_name = ""
		if animations:
			match node_name:
				"take_out": animation_name = animations.player_anim_equip
				"hold": animation_name = animations.player_anim_hold
				"put_away": animation_name = animations.player_anim_unequip
				"primary": animation_name = animations.player_anim_action_primary
				"secondary": animation_name = animations.player_anim_action_secondary
				"reload": animation_name = animations.player_anim_reload
				"drop": animation_name = animations.player_anim_drop
		else:
			# Set default animations or clear the animation
			animation_name = "items_general_" + node_name if node_name in ["take_out", "put_away", "drop"] else ""
		
		var anim_node = player_animation_tree.get_node(animation_nodes[node_name])
		if anim_node and anim_node is AnimationNodeAnimation:
			anim_node.animation = animation_name
		else:
			print("Warning: Could not find animation node for ", node_name)
			
### Wieldable Management
func equip_wieldable(wieldable_item: InventoryItemPD) -> void:
	if wieldable_item != null:
		equipped_wieldable_item = wieldable_item
		update_player_animations(wieldable_item)
		item_action.emit("take_out")

		var wieldable_node: WieldableItem = wieldable_item.build_wieldable_scene()
		wieldable_container.add_child(wieldable_node)
		equipped_wieldable_node = wieldable_node
		equipped_wieldable_node.item_reference = wieldable_item
		
		print("PIC: Found ", equipped_wieldable_item.name, " in wieldable node array: ", wieldable_node.name)
		
		equipped_wieldable_node.equip(self)
		await get_tree().create_timer(equipped_wieldable_node.animation_player.current_animation_length).timeout
		is_changing_wieldables = false
	else:
		update_player_animations()
		item_action.emit("put_away")
		is_changing_wieldables = false

func change_wieldable_to(next_wieldable: InventoryItemPD) -> void:
	is_changing_wieldables = true
	if equipped_wieldable_item != null:
		equipped_wieldable_item.is_being_wielded = false
		if equipped_wieldable_node != null:
			equipped_wieldable_node.unequip()
			if equipped_wieldable_node.animation_player.is_playing():
				await get_tree().create_timer(equipped_wieldable_node.animation_player.current_animation_length).timeout
	equipped_wieldable_item = null
	if equipped_wieldable_node != null:
		equipped_wieldable_node.queue_free()
	equipped_wieldable_node = null
	if next_wieldable:
		item_action.emit("take_out")
		equip_wieldable(next_wieldable)
	else:
		update_player_animations()
		item_action.emit("hold")

func drop_wieldable() -> void:
	is_changing_wieldables = true
	if equipped_wieldable_item != null:
		equipped_wieldable_item.is_being_wielded = false
		equipped_wieldable_item = null
	if equipped_wieldable_node != null:
		item_action.emit("drop")
		equipped_wieldable_node.queue_free()
		equipped_wieldable_node = null
	is_changing_wieldables = false
	update_player_animations()


func attempt_action_primary(is_released: bool) -> void:
	if is_changing_wieldables: # Block action if currently in the process of changing wieldables
		return
	if equipped_wieldable_node == null:
		print("Nothing equipped, but is_wielding was true. This shouldn't happen!")
		return
	if equipped_wieldable_item.charge_current == 0:
		send_hint(null, equipped_wieldable_item.name + " is out of ammo.")
	else:
		item_action.emit("primary")
		equipped_wieldable_node.action_primary(equipped_wieldable_item, is_released)

func attempt_action_secondary(is_released: bool) -> void:
	if is_changing_wieldables: # Block action if currently in the process of changing wieldables
		return
	if equipped_wieldable_node == null:
		print("Nothing equipped, but is_wielding was true. This shouldn't happen!")
		return
	else:
		item_action.emit("secondary")
		equipped_wieldable_node.action_secondary(equipped_wieldable_item, is_released)

func attempt_reload() -> void:
	var inventory: InventoryPD = get_parent().inventory_data
	# Some safety checks if reload should even be triggered.
	if inventory == null:
		print("Player inventory was null!")
		return

	if equipped_wieldable_node.animation_player.is_playing():
		print("Can't interrupt current action / animation")
		return

	# If the item doesn't use reloading, return.
	if equipped_wieldable_item.no_reload:
		return

	var ammo_needed: float = abs(equipped_wieldable_item.charge_max - equipped_wieldable_item.charge_current)
	if ammo_needed <= 0:
		print("Wieldable is fully charged.")
		return

	if equipped_wieldable_item.get_item_amount_in_inventory(equipped_wieldable_item.ammo_item_name) <= 0:
		print("You have no ammo for this wieldable.")
		return

	if equipped_wieldable_node.animation_player.is_playing(): # Make sure reload isn't interrupting another animation.
		return
	
	item_action.emit("reload")
	equipped_wieldable_node.reload()

	for slot: InventorySlotPD in inventory.inventory_slots:
		if ammo_needed <= 0:
			break
		if slot == null or slot.inventory_item.name != equipped_wieldable_item.ammo_item_name:
			continue

		var ammo_used: float
		var slot_ammo: AmmoItemPD = slot.inventory_item
		var quantity_needed: int = ceili(float(ammo_needed) / slot_ammo.reload_amount)

		if slot.quantity <= quantity_needed:
			ammo_used = slot_ammo.reload_amount * slot.quantity
			inventory.remove_slot_data(slot)
		elif slot.quantity > quantity_needed:
			ammo_used = slot_ammo.reload_amount * quantity_needed
			slot.quantity -= quantity_needed

		equipped_wieldable_item.add(ammo_used)
		ammo_needed -= ammo_used

	inventory.inventory_updated.emit(inventory)
	equipped_wieldable_item.update_wieldable_data(self)

func attempt_drop() -> void:
	if is_changing_wieldables: # Block action if currently in the process of changing wieldables
		return
	if equipped_wieldable_node == null:
		print("Nothing equipped, but is_wielding was true. This shouldn't happen!")
		return
	else:
		equipped_wieldable_node.action_drop(equipped_wieldable_item)

func on_death() -> void:
	if equipped_wieldable_item:
		equipped_wieldable_item.is_being_wielded = false

	if current_diegetic_ui:
		current_diegetic_ui.force_end_interaction()
		
	if carried_object:
		carried_object = null

# Function called by interactables if they need to send a hint. The signal sent here gets picked up by the Player_Hud_Manager.
func send_hint(hint_icon: Texture2D, hint_text: String) -> void:
	hint_prompt.emit(hint_icon, hint_text)

# Function to get a normalised vector3 in direction the player is looking.
func Get_Look_Direction() -> Vector3:
	var viewport: Vector2 = get_viewport().get_visible_rect().size
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera.project_ray_normal(viewport / 2)

# This gets a world space collision point of whatever the camera is pointed at, depending on the equipped wieldable range.
func Get_Camera_Collision() -> Vector3:
	var viewport: Vector2 = get_viewport().get_visible_rect().size
	var camera: Camera3D = get_viewport().get_camera_3d()

	var Ray_Origin: Vector3 = camera.project_ray_origin(viewport / 2)
	
	# This should never happen
	var wieldable_range: float = 10 # Default range if no wieldable item is equipped
	if equipped_wieldable_item != null and "wieldable_range" in equipped_wieldable_item:
		wieldable_range = equipped_wieldable_item.wieldable_range
		
	var Ray_End: Vector3 = Ray_Origin + camera.project_ray_normal(viewport / 2) * wieldable_range
	
	var New_Intersection: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(Ray_Origin, Ray_End)
	New_Intersection.exclude = [player_rid]
	var Intersection: Dictionary = get_world_3d().direct_space_state.intersect_ray(New_Intersection)
	
	if not Intersection.is_empty():
		var Col_Point: Vector3 = Intersection.position
		return Col_Point
	else:
		return Ray_End

func save() -> Dictionary:
	var interaction_component_data: Dictionary = {
	"equipped_wieldable_item": equipped_wieldable_item,
	#"equipped_wieldable_node": equipped_wieldable_node,
	"is_wielding": is_wielding
		
	}
	return interaction_component_data

func set_state() -> void:
	### Clearing out data from previous player state
	
	updated_wieldable_data.emit(null, 0, null) # Clearing out wieldable HUD Data
	
	# Clearing out any instantiated wielable nodes
	var leftover_wieldable_nodes: Array[Node] = wieldable_container.get_children()
	for leftover_wieldable_node: Node in leftover_wieldable_nodes:
		leftover_wieldable_node.queue_free()

	# Clearing out equipped wieldable node and it's reference
	if equipped_wieldable_node != null:
		equipped_wieldable_node.queue_free()
	equipped_wieldable_node = null
	
	# Now equip saved wieldable item "from scratch"
	if is_wielding and equipped_wieldable_item:
		var temp_wieldable: InventoryItemPD = equipped_wieldable_item
		equipped_wieldable_item = null
		
		temp_wieldable.is_being_wielded = false
		temp_wieldable.use(get_parent() as Node3D)


func diegetic_ui_interaction_started(ui_node: Node3D) -> void:
	current_diegetic_ui = ui_node
	is_interacting_with_ui = true
	get_parent().start_ui_interaction()
	# Enable UI interaction raycast
	#ui_interaction_raycast.enabled = true

func diegetic_ui_interaction_ended() -> void:
	is_interacting_with_ui = false
	current_diegetic_ui = null
	get_parent().end_ui_interaction()
	# Disable UI interaction raycast
	#ui_interaction_raycast.enabled = false

func _on_interaction_raycast_interactable_seen(new_interactable: Node3D) -> void:
	interactable = new_interactable

func _on_interaction_raycast_interactable_unseen() -> void:
	interactable = null

func _set_interactable(new_interactable: Node3D) -> void:
	interactable = new_interactable
	#print("new interactable seen: it is ", new_interactable)
	# Ensure the drop prompt isn't cleared.
	if is_carrying:
		return
	if interactable == null:
		nothing_detected.emit()
	else:
		interactive_object_detected.emit(interactable.interaction_nodes)

func _set_carried_object(new_carried_object: Node3D) -> void:
	carried_object = new_carried_object
	if carried_object != null:
		started_carrying.emit(carried_object)

func _rebuild_interaction_prompts() -> void:
	# Ensure the drop prompt isn't cleared.
	if is_carrying:
		return
	nothing_detected.emit() # Clears the prompts
	if interactable != null:
		interactive_object_detected.emit(interactable.interaction_nodes) # Builds the prompts

func _on_is_rotating_object(is_rotating: bool) -> void:
	var_is_rotating_object = is_rotating
