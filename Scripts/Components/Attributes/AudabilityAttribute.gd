extends EntityAttribute
class_name AudabilityAttribute

@export var sound_detection: SoundDetection
@export var max_audibility: float = 100.0
@export var min_audibility: float = 0.0
@export var volume_threshold: float = -20.0

@onready var audability_timer: Timer = $AudabilityReset

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if sound_detection:
		sound_detection.sound_detected.connect(_on_sound_detection_sound_detected)

func _process(_delta: float) -> void:
	if audability_timer.is_stopped(): 
		set_attribute(0, max_audibility)

func calculate_audibility(_sound_position: Vector3, distance: float, volume: float) -> void:
	if distance < 1:
		var mapped_audibility: float = map_range_exponential(volume, -80.0, 20.0, min_audibility, max_audibility, volume_threshold)
		DebugLogging.log_message(["Volume: ", volume])
		DebugLogging.log_message(["Distance: ", distance])
		DebugLogging.log_message(["Max Audibility: ", max_audibility])
		DebugLogging.log_message(["Min Audibility: ", min_audibility])
		DebugLogging.log_message(["Volume Threshold: ", volume_threshold])
		DebugLogging.log_message(["Mapped Audibility: ", mapped_audibility])
		set_attribute(mapped_audibility, max_audibility)
		audability_timer.start()

func map_range_exponential(value: float, old_min: float, old_max: float, new_min: float, new_max: float, threshold: float) -> float:
	var old_range: float = old_max - old_min
	var new_range: float = new_max - new_min
	var normalized_value: float = (value - old_min) / old_range
	var exp_value: float = exp(normalized_value * log(new_range + 1))
	var mapped_value: float = (exp_value - 1) * (new_max - new_min) / new_range + new_min
	
	if value < threshold:
		mapped_value = lerp(new_min, mapped_value, (value - old_min) / (threshold - old_min))
	
	DebugLogging.log_message(["Normalized Value: ", normalized_value])
	DebugLogging.log_message(["Exp Value: ", exp_value])
	DebugLogging.log_message(["Mapped Value: ", mapped_value])
	return mapped_value

func check_current_audability() -> void:
	attribute_changed.emit(attribute_name, value_current, value_max, true)

func _on_sound_detection_sound_detected(sound_position: Vector3, distance: float, volume: float) -> void:
	calculate_audibility(sound_position, distance, volume)
