class_name DevConsole
extends Control

const DISALLOWED_CHAR = "`"  # Replace with the character you want to disallow
const AVAILABLE_COMMANDS = ["help", "clear", "close", "noclip", "heal", "toggle_debug", "toggle_debug_panel", "toggle_hud","toggle_cam_perspective","toggle_devmode"]
var command_dict = {}

signal console_closed
@export var player_ref: Player 
@onready var panel = $Panel
@onready var output = $MarginContainer/VBoxContainer/OutPut
@onready var input = $MarginContainer/VBoxContainer/HBoxContainer2/LineEdit
var is_console_open := false

func _ready():
	print("DevConsole _ready called")
	output.scroll_following = true
	input.text_submitted.connect(_on_input_entered)
	input.text_changed.connect(_on_input_text_changed)
	hide()

	# Set minimum size for output
	output.custom_minimum_size = Vector2(0, 100)

	# Register default commands
	register_command("help", cmd_help)
	register_command("clear", cmd_clear)
	register_command("close", cmd_close)
	register_command("noclip", cmd_noclip)
	register_command("heal", cmd_heal)
	register_command("toggle_debug", cmd_toggle_debug)
	register_command("toggle_hud", cmd_toggle_hud)
	register_command("toggle_cam_perspective", cmd_toggle_cam_perspective)
	register_command("toggle_debug_panel", cmd_toggle_debug_view)
	register_command("toggle_devmode", cmd_toggle_devmode)

func register_command(command_name: String, command_function: Callable):
	command_dict[command_name] = command_function
	if command_name not in AVAILABLE_COMMANDS:
		AVAILABLE_COMMANDS.append(command_name)
func _unhandled_input(event):
	if event.is_action_pressed("toggle_console"):
		print("Toggle console action detected")
		if is_console_open:
			close_console()
		else:
			open_console()
	elif is_console_open:
		if event.is_action_pressed("ui_cancel"):
			close_console()
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.keycode == KEY_TAB:
			autocomplete()
			get_viewport().set_input_as_handled()

func open_console():
	print("Opening console")
	if not is_console_open:
		is_console_open = true
		show()
		input.clear()
		input.grab_focus()
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		output.append_text("Console opened\n")
		queue_redraw()

func close_console():
	print("Closing console")
	if is_console_open:
		is_console_open = false
		hide()
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		emit_signal("console_closed")

func _on_input_entered(text):
	print("Input received: " + text)
	output.append_text("[color=#FFFF00]> " + text + "[/color]\n")
	process_command(text)
	input.clear()
	queue_redraw()

func _on_input_text_changed(new_text: String):
	if DISALLOWED_CHAR in new_text:
		var cursor_position = input.caret_column
		input.text = new_text.replace(DISALLOWED_CHAR, "")
		input.caret_column = cursor_position - 1  # Adjust cursor position

func autocomplete():
	var current_text = input.text
	var matching_commands = []
	
	for command in AVAILABLE_COMMANDS:
		if command.begins_with(current_text):
			matching_commands.append(command)
	
	if matching_commands.size() == 1:
		input.text = matching_commands[0]
		input.caret_column = input.text.length()
	elif matching_commands.size() > 1:
		var common_prefix = matching_commands[0]
		for cmd in matching_commands:
			while not cmd.begins_with(common_prefix):
				common_prefix = common_prefix.substr(0, common_prefix.length() - 1)
		input.text = common_prefix
		input.caret_column = input.text.length()
		
		# Display matching commands
		output.append_text("Matching commands: " + ", ".join(matching_commands) + "\n")

func process_command(command):
	print("Processing command: " + command)
	var parts = command.split(" ", false)
	var cmd = parts[0].to_lower()
	var args = parts.slice(1)
	
	if cmd in command_dict:
		command_dict[cmd].call(args)
	else:
		output.append_text("Unknown command: " + command + "\n")
	
	queue_redraw()

func log(message):
	print("Logging: " + message)
	output.append_text(message + "\n")
	queue_redraw()

# Command functions
func cmd_help(_args):
	output.append_text("Available commands: " + ", ".join(AVAILABLE_COMMANDS) + "\n")

func cmd_clear(_args):
	output.clear()

func cmd_close(_args):
	close_console()

func cmd_noclip(_args):
	if player_ref:
		player_ref.toggle_noclip()
		output.append_text("Noclip toggled\n")
	else:
		output.append_text("Error: Player reference not set\n")


func cmd_toggle_cam_perspective(_args):
	if player_ref:
		player_ref.toggle_cam_perspective()
		output.append_text("Camera Perspective toggled\n")
	else:
		output.append_text("Error: Player reference not set\n")


func cmd_toggle_debug_view(_args) -> void: 
	if player_ref:
		player_ref.toggle_debug_panel()
		output.append_text("Debug Panel Toggled\n")
	else:
		output.append_text("Error: Player reference not set\n")

func cmd_toggle_hud(_args) -> void: 
	if player_ref:
		player_ref.toggle_hud()
		output.append_text("Hud Panel Toggled\n")
	else:
		output.append_text("Error: Player reference not set\n")


func cmd_heal(_args):
	if player_ref:
		player_ref.increase_attribute("health", 100, 0)
		output.append_text("Player healed\n")
	else:
		output.append_text("Error: Player reference not set\n")

func cmd_toggle_debug(_args):
	GlobalVars.DEBUG = !GlobalVars.DEBUG
	output.append_text("Debug mode toggled: " + str(GlobalVars.DEBUG) + "\n")

func cmd_toggle_devmode(_args):
	GlobalVars.DevMode = !GlobalVars.DevMode
	output.append_text("Dev mode toggled: " + str(GlobalVars.DevMode) + "\n")
