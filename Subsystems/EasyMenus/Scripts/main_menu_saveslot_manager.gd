extends Control

@onready var save_slot_a: SaveSlotButton = %SaveSlot_A
@onready var save_slot_b: SaveSlotButton = %SaveSlot_B
@onready var save_slot_c: SaveSlotButton = %SaveSlot_C

## Filepath to the scene the player should start in, when pressing "Start game" button.
@export_file("*.tscn") var start_game_scene : String

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	save_slot_a.set_data_from_state(load_slot_data(save_slot_a.manual_save_slot_name))
	save_slot_b.set_data_from_state(load_slot_data(save_slot_b.manual_save_slot_name))
	save_slot_c.set_data_from_state(load_slot_data(save_slot_c.manual_save_slot_name))


func load_slot_data(save_slot: String) -> PlayerState:
	# Set CSM active slot to slot to load
	SceneManager.switch_active_slot_to(save_slot)
	if SceneManager._player_state == null:
		return null
	else:
		return SceneManager._player_state
	

func start_new_game() -> void:
	if start_game_scene: 
		SceneManager.load_next_scene(start_game_scene, "", "temp", SceneManager.Scene.RESET) #Load_mode 2 means there's no attempt to load a state.
	else:
		print("No start game scene set.")
