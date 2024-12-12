extends Node

## Filepath to the main menu scene.
@export_file("*.tscn") var main_menu_scene : String
## Filepath to the scene the player should start in, when pressing "Start game" button.
@export_file("*.tscn") var start_game_scene : String

func _on_main_menu_start_game_pressed() -> void:
	if start_game_scene: 
		SceneManager.load_next_scene(start_game_scene, "", "temp", SceneManager.Scene.RESET) #Load_mode 2 means there's no attempt to load a state.
	else:
		print("No start game scene set in the Scene switcher.")

func _on_pause_menu_back_to_main_pressed() -> void:
	if main_menu_scene:
		SceneManager.load_next_scene(main_menu_scene, "", "temp", SceneManager.Scene.RESET) #Load_mode 2 means there's no attempt to load a state.
	else:
		print("No main menu scene set in the Scene switcher.")
