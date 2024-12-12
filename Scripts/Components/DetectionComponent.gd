class_name DetectionComponent
extends Node

signal target_detected(target)
signal target_lost
signal sound_detected(sound_position)

@export var detection_range: float = 15.0
@export var detection_angle: float = 45.0
@export var detection_cooldown: float = 0.5
@export var target_memory_duration: float = 3.0  # How long to remember target after losing sight
@export var raycast: ShapeCast3D
@export var sound_detection: SoundDetection

var parent: Node3D
var target: Node3D = null
var last_known_target: Node3D = null
var last_known_position: Vector3
var target_memory_timer: Timer
var detection_cooldown_timer: float = 0.0
var investigation_target: Vector3 = Vector3.ZERO

#@onready var raycast: ShapeCast3D = get_node(raycast_path)
@onready var detection_timer: Timer = Timer.new()

func _ready():
	parent = get_parent()
	setup_timers()
	
	if sound_detection:
		sound_detection.connect("sound_detected", Callable(self, "_on_sound_detection_sound_detected"))

func setup_timers() -> void:
	# Detection timer setup
	add_child(detection_timer)
	detection_timer.one_shot = true
	detection_timer.connect("timeout", Callable(self, "_on_detection_timer_timeout"))
	
	# Memory timer setup
	target_memory_timer = Timer.new()
	add_child(target_memory_timer)
	target_memory_timer.one_shot = true
	target_memory_timer.timeout.connect(_on_memory_timer_timeout)

func _physics_process(delta: float) -> void:
	detection_cooldown_timer += delta
	if detection_cooldown_timer >= detection_cooldown:
		detect_target()

func detect_target() -> void:
	if raycast.is_colliding():
		for collision_index in raycast.get_collision_count():
			var collider = raycast.get_collider(collision_index)
			if collider and collider.is_in_group("player"):
				process_player_detection(collider)
	else:
		check_nearby_players()

func process_player_detection(player: Node) -> void:
	if target == player: 
		set_target(player)
	else: 
		var visibility_value = player.get_node("VisibilityAttribute").value_current
		var detection_chance = visibility_value * 10 # Convert visibility value to percentage
		
		var distance = parent.global_position.distance_to(player.global_position)
		var distance_modifier = int(distance / 5) * 5 # Calculate the distance modifier
		var modified_detection_chance = detection_chance - distance_modifier
		
		var random_number = (randi() % 101) + 5 # Generate a random number between 0 and 100
		if random_number <= modified_detection_chance and target == null:
			if detection_cooldown_timer >= detection_cooldown:
				detection_cooldown_timer = 0.0
				set_target(player)

func check_nearby_players() -> void:
	if detection_timer.is_stopped():
		lose_target()
		
		var players = get_tree().get_nodes_in_group("player")
		for player in players:
			var distance = parent.global_position.distance_to(player.global_position)
			if distance <= 8:
				set_target(player)
				break

func set_target(new_target: Node3D) -> void:
	var is_new_target = (target != new_target)
	target = new_target
	
	if is_new_target:
		if target:
			last_known_target = target
			last_known_position = target.global_position
			target_memory_timer.stop()  # Stop any existing memory timer
			emit_signal("target_detected", target)
		detection_timer.start()

func has_target() -> bool:
	return target != null or (last_known_target != null and !target_memory_timer.is_stopped())
	
func lose_target() -> void:
	if target:
		last_known_target = null
		target_memory_timer.stop()
		last_known_position = target.global_position
		target = null
		
		# Start memory timer instead of immediately emitting target_lost
		target_memory_timer.start(target_memory_duration)
		print("DetectionComponent: Target lost, starting memory timer")

func drop_target() -> void:
	if target:
		last_known_position = Vector3.ZERO
		target = null
		last_known_target = null
		target_memory_timer.stop()
		print("DetectionComponent: Target dropped")
		
func _on_memory_timer_timeout() -> void:
	if !target:  # Only if we haven't regained the target
		last_known_target = null
		last_known_position = Vector3.ZERO
		emit_signal("target_lost")
		print("DetectionComponent: Target memory expired, emitting target_lost")
		
func _on_detection_timer_timeout() -> void:
	if not is_target_detectable(target):
		lose_target()

func is_target_detectable(potential_target: Node3D) -> bool:
	if not potential_target:
		return false
	
	var to_target = potential_target.global_position - parent.global_position
	var distance = to_target.length()
	
	if distance > detection_range:
		return false
	
	var forward = -parent.global_transform.basis.z
	var angle = rad_to_deg(forward.angle_to(to_target))
	
	return angle <= detection_angle

func _on_sound_detection_sound_detected(sound_position: Vector3, distance: float, volume: float) -> void:
	var max_distance: float = 75.0
	var min_volume: float = -20.0
	
	var volume_threshold = lerp(min_volume, 0.0, distance / max_distance)
	
	if distance < max_distance and volume > volume_threshold:
		investigation_target = sound_position
		emit_signal("sound_detected", investigation_target)

func get_target_position() -> Vector3:
	if target:
		return target.global_position
	elif last_known_target:
		return last_known_position
	return Vector3.ZERO


func get_target() -> Node3D:
	if target:
		return target
	elif last_known_target:
		return last_known_target
	return null
