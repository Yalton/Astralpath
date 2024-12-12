extends EntityAttribute
class_name AirAttribute

## The rate at which air depletes when underwater.
@export var depletion_rate: float = 0.5
## The rate at which air replenishes when above water.
@export var replenish_rate: float = 2.0
## Amount of damage the player gets when out of air.
@export var damage_when_zero: float = 5.0
## Maximum air value when fully replenished.
@export var max_air: float = 100.0

var is_underwater: bool = false
var player: Node3D

func _ready() -> void:
	value_current = max_air
	value_max = max_air
	player = get_parent()

func _process(delta: float) -> void:
	if is_underwater:
		subtract(depletion_rate * delta)
	else:
		add(replenish_rate * delta)
	
	value_current = clamp(value_current, 0, max_air)
	
	if value_current <= 0:
		print("Taking damage due to lack of air.")
		player.decrease_attribute("health", damage_when_zero * delta)

func set_underwater(underwater: bool) -> void:
	is_underwater = underwater
	if is_underwater:
		print("Player is underwater. Air depleting.")
	else:
		print("Player is above water. Air replenishing.")

# This function can be called from the player's script
func update_air_state(head_position: float, water_surface_y: float) -> void:
	set_underwater(head_position < water_surface_y)
