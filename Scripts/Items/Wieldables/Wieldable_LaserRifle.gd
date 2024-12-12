extends WieldableItem

@export_group("Laser Rifle Settings")
## Determines delay between shots aka fire rate.
@export var firing_delay: float = 0.2
## Node for the laser origin
@onready var bullet_point: Node3D = %Bullet_Point
## Prefab of laser_ray
@export var laser_ray_prefab: PackedScene
## How long laser rays linger in the air
@export var ray_lifespan: float = 5.0
## The Field Of View change when aiming down sight. In degrees.
@export var ads_fov: int = 65
## Default position for tweening from ADS
@export var default_position: Vector3

@export_group("Audio")
@export var sound_primary_use: AudioStream
@export var sound_secondary_use: AudioStream
@export var sound_reload: AudioStream

var spawn_node: Node
var is_firing: bool = false
var firing_cooldown: float
var inventory_item_reference: InventoryItemPD

func _ready() -> void:
	wieldable_mesh.hide()
	firing_cooldown = 0

func _physics_process(delta: float) -> void:
	if firing_cooldown > 0:
		firing_cooldown -= delta
		
	if is_firing:
		if firing_cooldown <= 0:
			var _camera_collision: Vector3 = player_interaction_component.Get_Camera_Collision()
			hit_scan_collision(_camera_collision)
		
			animation_player.play(anim_action_primary)
			audio_stream_player_3d.stream = sound_primary_use
			audio_stream_player_3d.play()
			
			inventory_item_reference.subtract(1)
			
			if inventory_item_reference.charge_current <= 0:
				is_firing = false
			
			firing_cooldown = firing_delay

func action_primary(_passed_item_reference: InventoryItemPD, _is_released: bool) -> void:
	inventory_item_reference = _passed_item_reference
	
	if _is_released:
		is_firing = false
	else:
		is_firing = true

func action_secondary(_passed_item_reference: InventoryItemPD, is_released: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if is_released:
		var tween_cam: Tween = get_tree().create_tween()
		tween_cam.tween_property(camera, "fov", 75, .2)
		var tween_pistol: Tween = get_tree().create_tween()
		tween_pistol.tween_property(self, "position", default_position, .2)
	else:
		var tween_cam: Tween = get_tree().create_tween()
		tween_cam.tween_property(camera, "fov", ads_fov, .2)
		var tween_pistol: Tween = get_tree().create_tween()
		tween_pistol.tween_property(self, "position", Vector3(0, default_position.y, default_position.z), .2)

func hit_scan_collision(collision_point: Vector3) -> void:
	var bullet_direction: Vector3 = (collision_point - bullet_point.get_global_transform().origin).normalized()
	var new_intersection: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(bullet_point.get_global_transform().origin, collision_point + bullet_direction * 2)
	
	var bullet_collision: Dictionary = get_world_3d().direct_space_state.intersect_ray(new_intersection)
	
	var instantiated_ray: Node = laser_ray_prefab.instantiate()
	instantiated_ray.draw_ray(bullet_point.get_global_transform().origin, collision_point)
	spawn_node.add_child(instantiated_ray)
	
	if bullet_collision:
		hit_scan_damage(bullet_collision.collider)

# No changes needed in hit_scan_damage function
func hit_scan_damage(collider: Node3D) -> void:
	if collider.has_signal("damage_received"):
		collider.damage_received.emit(item_reference.wieldable_damage_info.get_damage_dict())
		if collider.properties:
			collider.properties.set_on_fire()
		else:
			print("Collider ", collider, " does not have Properties node")

func reload() -> void:
	animation_player.play(anim_reload)
	audio_stream_player_3d.stream = sound_reload
	audio_stream_player_3d.play()

func equip(_player_interaction_component: PlayerInteractionComponent) -> void:
	spawn_node = get_tree().get_current_scene()
	animation_player.play(anim_equip)
	player_interaction_component = _player_interaction_component
	player_inventory = player_interaction_component.get_parent().inventory_data
	if player_inventory == null:
		print("Warning: player_inventory is null in equip function for item: ", item_reference.name)
	item_slot = get_slot_reference()
