extends AudioStreamPlayer3D
class_name DetectableSound

func _ready() -> void:
	finished.connect(_on_finished)

func play_sound() -> void:
	add_to_group("playing_sounds")
	play()

func stop_sound() -> void:
	remove_from_group("playing_sounds")
	stop()

func _on_finished() -> void:
	remove_from_group("playing_sounds")
