extends Node3D
class_name SoundDetection

signal sound_detected(sound_position: Vector3, distance: float, volume: float)

var listener_position: Vector3 = Vector3.ZERO
var detection_cooldown: float = 0.5
var cooldown_timer: float = 0.0
var last_detected_volume: float = -80.0

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	update_listener_position()
	detect_playing_sounds(delta)

func update_listener_position() -> void:
	# Update the listener position to match the entity's position
	listener_position = global_position

func detect_playing_sounds(delta: float) -> void:
	var playing_sounds: Array = get_tree().get_nodes_in_group("playing_sounds")
	
	cooldown_timer += delta
	var max_volume: float = last_detected_volume
	
	for sound_source : AudioStreamPlayer3D in playing_sounds:
		if sound_source is AudioStreamPlayer3D:
			var sound_position: Vector3 = sound_source.global_position
			var distance: float = listener_position.distance_to(sound_position)
			var volume: float = calculate_sound_volume(sound_source, distance)
			
			if volume > max_volume:
				max_volume = volume
				
			if cooldown_timer >= detection_cooldown and volume > last_detected_volume:
				DebugLogging.log_message(["Sound detected at position: ", sound_position])
				DebugLogging.log_message(["Distance to listener: ", distance])
				DebugLogging.log_message(["Volume: ", volume])
				sound_detected.emit(sound_position, distance, volume)
				last_detected_volume = volume
				cooldown_timer = 0.0
	
	if cooldown_timer >= detection_cooldown:
		last_detected_volume = -80.0

func calculate_sound_volume(sound_source: AudioStreamPlayer3D, distance: float) -> float:
	var volume_db: float = sound_source.volume_db
	var attenuation: int = sound_source.attenuation_model
	var unit_size: float = sound_source.unit_size
	var max_db: float = sound_source.max_db
	
	var att: float = 0.0
	
	match attenuation:
		AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE:
			att = linear_to_db(1.0 / ((distance / unit_size) + 0.00001))
		AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE:
			var d: float = distance / unit_size
			d *= d
			att = linear_to_db(1.0 / (d + 0.00001))
		AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC:
			att = -20 * log(distance / unit_size + 0.00001)
		AudioStreamPlayer3D.ATTENUATION_DISABLED:
			pass
		_:
			push_error("Unknown attenuation type")
	
	att += volume_db
	if att > max_db:
		att = max_db
	
	return att
