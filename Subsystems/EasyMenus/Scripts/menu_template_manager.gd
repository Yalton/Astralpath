extends Node
const OptionConstants = preload("res://Subsystems/EasyMenus/Scripts/options_constants.gd")
const InputMapUpdater = preload("res://Subsystems/EasyMenus/Scripts/input_map_updater.gd")

@onready var ControllerEchoInputGenerator = $ControllerEchoInputGenerator
@onready var startup_loader = $StartupLoader

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	InputMapUpdater.new()._ready()
