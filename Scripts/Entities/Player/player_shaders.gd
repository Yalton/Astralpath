extends Control
class_name PlayerShaderController 
@onready var UnderwaterVision = $UnderwaterVision

@onready var underwater_effect_active = false

var tween: Tween

func _ready():
	if UnderwaterVision: 
		UnderwaterVision.visible = false

# Function to enable the underwater effect
func enable_underwater_effect():
	if UnderwaterVision: 
		UnderwaterVision.visible = true
		underwater_effect_active = true

# Function to disable the underwater effect
func disable_underwater_effect():
	if UnderwaterVision: 
		UnderwaterVision.visible = false
		underwater_effect_active = false

func fade_in_underwater_effect(duration: float = 0.5):
	if tween:
		tween.kill()
	UnderwaterVision.visible = true
	tween = create_tween()
	tween.tween_property(UnderwaterVision, "modulate:a", 1.0, duration).from(0.0)
	tween.tween_callback(func(): underwater_effect_active = true)

func fade_out_underwater_effect(duration: float = 0.5):
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(UnderwaterVision, "modulate:a", 0.0, duration)
	tween.tween_callback(func():
		UnderwaterVision.visible = false
		underwater_effect_active = false
	)
