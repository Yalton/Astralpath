extends Area3D

@export var shrine_wrapper: Node3D  # Export variable for the ShrineWrapper

signal on_protection_enter(protection_level: int)
signal on_protection_exit()

@onready var sphere_mesh: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var protection_level: int = 0:
	set(value):
		protection_level = clamp(value, 0, 5)
		_update_shader_parameters()

# Dictionary mapping protection levels to opacity values
const PROTECTION_OPACITY_LEVELS = {
	0: 0.0,  # Invisible
	1: 0.1,
	2: 0.2,
	3: 0.3,
	4: 0.4,
	5: 0.5
}

func _ready() -> void:
	# Connect area signals
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	# Connect to shrine wrapper if assigned
	if shrine_wrapper:
		shrine_wrapper.artifact_cashed_in.connect(_on_artifact_cashed_in)
	else:
		push_warning("Protection Sphere: No ShrineWrapper assigned - protection level cannot be increased!")
	
	# Initialize shader parameters and visibility
	_update_shader_parameters()

# New function to modify protection level
func modify_protection_level(amount: int, relative: bool = true) -> int:
	"""
	Modifies the protection level of the sphere.
	
	Parameters:
		amount: int - The amount to change the protection level by (can be negative)
		relative: bool - If true, adds/subtracts from current level. If false, sets absolute level
	
	Examples:
		modify_protection_level(2, true)   # Increases current level by 2
		modify_protection_level(-1, true)  # Decreases current level by 1
		modify_protection_level(3, false)  # Sets level directly to 3
	"""
	if relative:
		protection_level += amount
	else:
		protection_level = amount
	
	return protection_level

func _update_shader_parameters() -> void:
	# Get the shader material
	var material: ShaderMaterial = sphere_mesh.get_surface_override_material(0)
	if not material:
		push_error("Protection sphere is missing shader material!")
		return
	
	# First, handle visibility
	if protection_level == 0:
		sphere_mesh.visible = false
	else:
		sphere_mesh.visible = true
		material.set_shader_parameter("protection_opacity", PROTECTION_OPACITY_LEVELS[protection_level])

func is_point_protected(point: Vector3) -> Dictionary:
	# Get the sphere's radius from the collision shape
	var sphere_shape: SphereShape3D = collision_shape.shape as SphereShape3D
	if not sphere_shape:
		push_error("Protection sphere requires a SphereShape3D collision shape!")
		return {"protected": false, "level": 0}
	
	# Calculate if point is within sphere
	var distance = global_position.distance_to(point)
	var is_protected = distance <= sphere_shape.radius
	
	return {
		"protected": is_protected,
		"level": protection_level if is_protected else 0
	}

func is_entity_protected(entity: Node3D) -> Dictionary:
	# Similar to is_point_protected but for entities
	return is_point_protected(entity.global_position)

func _on_body_entered(body: Node3D) -> void:
	if protection_level > 0 and body.has_signal("on_protection_enter"):
		body.on_protection_enter.emit(protection_level)
		print("Emitted on_protection_enter signal for ", body.name, " with level ", protection_level)
	else:
		print(body.name, " entered protection sphere but lacks on_protection_enter signal")

func _on_body_exited(body: Node3D) -> void:
	if body.has_signal("on_protection_exit"):
		body.on_protection_exit.emit()
		print("Emitted on_protection_exit signal for ", body.name)
	else:
		print(body.name, " exited protection sphere but lacks on_protection_exit signal")

func _on_artifact_cashed_in(_artifact_item: InventoryItemPD) -> void:
	if protection_level < 5:
		protection_level += 1
		print("Protection level increased to: ", protection_level)

# Optional debugging function
func _get_configuration_warnings() -> PackedStringArray:
	var warnings: PackedStringArray = []
	
	if not has_node("MeshInstance3D"):
		warnings.append("Protection sphere requires a MeshInstance3D child node!")
	
	if not has_node("CollisionShape3D"):
		warnings.append("Protection sphere requires a CollisionShape3D child node!")
	else:
		var shape = get_node("CollisionShape3D").shape
		if not shape is SphereShape3D:
			warnings.append("CollisionShape3D must use a SphereShape3D!")
	
	return warnings
