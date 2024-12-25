class_name TherapistPlayer
extends Node3D

signal menu_pressed()
signal toggled_interface(is_showing_ui: bool)

@export var pause_menu: NodePath
@export var player_shader_controller: PlayerShaderController
@export var MOUSE_SENS: float = 0.25
@export var JOY_DEADZONE: float = 0.25
@export var JOY_V_SENS: float = 2
@export var JOY_H_SENS: float = 2
@export var INVERT_Y_AXIS: bool = true

var is_movement_paused: bool = false
var is_showing_ui: bool = false
var config: ConfigFile = ConfigFile.new()

# Node caching
@onready var neck: Node3D = $Neck
@onready var head: Node3D = $Neck/Head
@onready var eyes: Node3D = $Neck/Head/Eyes
@onready var camera: Camera3D = $Neck/Head/Eyes/Camera

var joystick_h_event: InputEvent
var joystick_v_event: InputEvent

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_reload_options()

func _reload_options() -> void:
	var err: int = config.load("user://options.cfg")
	if err == 0:
		MOUSE_SENS = config.get_value("options", "mouse_sens", 0.25)
		INVERT_Y_AXIS = config.get_value("options", "invert_vertical_axis", true)
		JOY_H_SENS = config.get_value("options", "gp_looksens", 2)
		JOY_V_SENS = config.get_value("options", "gp_looksens", 2)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and !is_movement_paused:
		rotate_y(deg_to_rad(-event.relative.x * MOUSE_SENS))
		
		if INVERT_Y_AXIS:
			head.rotate_x(-deg_to_rad(-event.relative.y * MOUSE_SENS))
		else:
			head.rotate_x(deg_to_rad(-event.relative.y * MOUSE_SENS))
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-90), deg_to_rad(90))
	
	# Gamepad camera control
	if event is InputEventJoypadMotion and !is_movement_paused:
		if event.get_axis() == 2:
			joystick_v_event = event
		if event.get_axis() == 3:
			joystick_h_event = event
	
	# Menu handling
	if event.is_action_pressed("menu"):
		if is_showing_ui:
			menu_pressed.emit()
		elif !is_movement_paused:
			_on_pause_movement()
			get_node(pause_menu).open_pause_menu()

func _process(_delta: float) -> void:
	# Process gamepad camera movement
	if joystick_h_event and !is_movement_paused:
		if abs(joystick_h_event.get_axis_value()) > JOY_DEADZONE:
			if INVERT_Y_AXIS:
				head.rotate_x(deg_to_rad(joystick_h_event.get_axis_value() * JOY_H_SENS))
			else:
				head.rotate_x(-deg_to_rad(joystick_h_event.get_axis_value() * JOY_H_SENS))
			head.rotation.x = clamp(head.rotation.x, deg_to_rad(-90), deg_to_rad(90))
	
	if joystick_v_event and !is_movement_paused:
		if abs(joystick_v_event.get_axis_value()) > JOY_DEADZONE:
			rotate_y(deg_to_rad(-joystick_v_event.get_axis_value() * JOY_V_SENS))

func _on_pause_movement() -> void:
	if !is_movement_paused:
		is_movement_paused = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_resume_movement() -> void:
	if is_movement_paused:
		is_movement_paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_pause_menu_resume() -> void:
	_reload_options()
	_on_resume_movement()
