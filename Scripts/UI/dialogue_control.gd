class_name DialogueController
extends Control

signal dialogue_finished

@export var player: TherapistPlayer
@export var dialogue_panel: PanelContainer
@export var text_label: RichTextLabel
@export var next_button: Button
@export var text_speed: float = 0.01 # Time per character
@export var sound_hover: AudioStream
@export var sound_click: AudioStream

var dialogue_resource: DialogueResource
var current_line_index: int = 0
var displayed_text: String = ""
var full_text: String = ""
var is_text_completed: bool = false
var playback: AudioStreamPlaybackPolyphonic
var text_tween: Tween

func _ready() -> void:
	text_label.text = ""
	hide()
	dialogue_panel.hide()

func _enter_tree() -> void:
	var player_audio = AudioStreamPlayer.new()
	add_child(player_audio)
	var stream = AudioStreamPolyphonic.new()
	stream.polyphony = 32
	player_audio.stream = stream
	player_audio.play()
	playback = player_audio.get_stream_playback()
	
	if next_button:
		next_button.mouse_entered.connect(_play_hover)
		next_button.focus_entered.connect(_play_hover)
		next_button.pressed.connect(_on_next_pressed)
		next_button.pressed.connect(_play_pressed)

func _play_hover() -> void:
	if playback and sound_hover:
		playback.play_stream(sound_hover, 0, 0, 1)

func _play_pressed() -> void:
	if playback and sound_click:
		playback.play_stream(sound_click, 0, 0, 1)

func start_dialogue(resource: DialogueResource) -> void:
	if not resource or not player:
		return
		
	dialogue_resource = resource
	current_line_index = 0
	player.is_showing_ui = true
	player.start_dialogue()  # Changed: Use new start_dialogue method
	show()
	dialogue_panel.show()
	display_current_line()
	next_button.grab_focus()

func display_current_line() -> void:
	var current_line = dialogue_resource.get_line(current_line_index)
	
	if not current_line:
		end_dialogue()
		return
		
	full_text = current_line.npc_text
	next_button.text = current_line.player_response
	displayed_text = ""
	text_label.text = ""
	is_text_completed = false
	
	if text_tween:
		text_tween.kill()
	
	text_tween = create_tween()
	text_tween.set_trans(Tween.TRANS_LINEAR)
	
	text_tween.tween_method(
		animate_text,
		0.0,
		float(full_text.length()),
		text_speed * full_text.length()
	)
	
	text_tween.finished.connect(_on_text_animation_complete)

func animate_text(visible_characters: float) -> void:
	var current_length = int(visible_characters)
	displayed_text = full_text.substr(0, current_length)
	text_label.text = displayed_text

func _on_text_animation_complete() -> void:
	is_text_completed = true
	displayed_text = full_text
	text_label.text = full_text

func _on_next_pressed() -> void:
	if not is_text_completed:
		if text_tween:
			text_tween.kill()
		displayed_text = full_text
		text_label.text = full_text
		is_text_completed = true
	else:
		current_line_index += 1
		if current_line_index >= dialogue_resource.get_line_count():
			end_dialogue()
		else:
			display_current_line()

func close_dialogue() -> void:
	if text_tween:
		text_tween.kill()
	hide()
	dialogue_panel.hide()
	text_label.text = ""
	if player:
		player.is_showing_ui = false
		player.end_dialogue()  # Changed: Use new end_dialogue method

func end_dialogue() -> void:
	close_dialogue()
	dialogue_finished.emit()
