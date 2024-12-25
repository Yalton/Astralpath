class_name DialogueController
extends Control

signal dialogue_finished

@export var player: TherapistPlayer
@export var dialogue_panel: PanelContainer
@export var text_label: RichTextLabel
@export var next_button: Button
@export var text_speed: float = 0.03
@export var sound_hover: AudioStream
@export var sound_click: AudioStream

@onready var text_timer: Timer = $TextTimer

var dialogue_resource: DialogueResource
var current_line_index: int = 0
var displayed_text: String = ""
var full_text: String = ""
var is_text_completed: bool = false
var playback: AudioStreamPlaybackPolyphonic

func _enter_tree() -> void:
	# Setup audio similar to pause menu
	var player_audio = AudioStreamPlayer.new()
	add_child(player_audio)
	
	var stream = AudioStreamPolyphonic.new()
	stream.polyphony = 32
	player_audio.stream = stream
	player_audio.play()
	playback = player_audio.get_stream_playback()
	
	# Connect button signals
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
	if not resource:
		push_error("No dialogue resource provided")
		return
		
	dialogue_resource = resource
	current_line_index = 0
	player.is_showing_ui = true
	player._on_pause_movement()
	show()
	dialogue_panel.show()
	display_current_line()
	next_button.grab_focus()

func display_current_line() -> void:
	if current_line_index >= dialogue_resource.get_line_count():
		end_dialogue()
		return
	
	var current_line = dialogue_resource.get_line(current_line_index)
	if not current_line:
		end_dialogue()
		return
		
	full_text = current_line.npc_text
	next_button.text = current_line.player_response
	displayed_text = ""
	is_text_completed = false
	text_timer.start()

func _on_text_timer_timeout() -> void:
	if displayed_text.length() < full_text.length():
		displayed_text += full_text[displayed_text.length()]
		text_label.text = displayed_text
	else:
		is_text_completed = true
		text_timer.stop()

func _on_next_pressed() -> void:
	if is_text_completed:
		current_line_index += 1
		display_current_line()
	else:
		# Show full text immediately if still typing
		displayed_text = full_text
		text_label.text = displayed_text
		is_text_completed = true
		text_timer.stop()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and visible:
		_on_next_pressed()

func close_dialogue() -> void:
	hide()
	dialogue_panel.hide()
	player.is_showing_ui = false
	player._on_resume_movement()

func end_dialogue() -> void:
	close_dialogue()
	dialogue_finished.emit()
