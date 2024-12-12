extends Enemy

var spawn_point: Vector3
var patrol_target: Vector3
var debug_point: PackedScene = preload ("res://Prefabs/Entities/AISystem/DebugBall.tscn")

var max_rotation_attempts : int = 10
var current_rotation_attempts : int  = 0

func _ready() -> void:
	setup()
	initialize_attributes()

func setup()  -> void:
	print(self, "In Setup")
	abs_instantiate()
	ready_nav_agent()
	instantiate_timers()
	randomize()
	spawn_point = global_position
	print(self, " spawned at ", spawn_point)
	is_moving = false
	is_walking = false
	is_sprinting= false
	animation_player.play(anim_idle)

#func connect_signals() -> void:
	#if sound_detection:
		#sound_detection.sound_detected.connect(_on_sound_detection_sound_detected)
	#else:
		#print("Sound Detection does not exist")
	#if (damage_area):
		#damage_area.body_entered.connect(_on_body_entered)
	#else:
		#print("Damage Area does not exist")

func initialize_attributes() -> void:
	for attribute: EntityAttribute in find_children("", "EntityAttribute", false):
		entity_attributes[attribute.attribute_name] = attribute
		print("Entity Attribute found: ", attribute.attribute_name)
	
	var health_attribute: HealthAttribute = entity_attributes.get("health")
	if health_attribute:
		health_attribute.death.connect(_on_death)
