extends PanelContainer

# References to the text labels in the UI
@onready var fps_label: Label = $MarginContainer/VBoxContainer/HBoxFPS/TextFPS
@onready var memory_label: Label = $MarginContainer/VBoxContainer/HBoxMemory/TextMemory
@onready var physics_process_time_label: Label = $MarginContainer/VBoxContainer/HBoxPhysicsTime/PhysicsTime
@onready var object_count_label: Label = $MarginContainer/VBoxContainer/HBoxObjectCount/TextObjectCount
@onready var render_objects_label: Label = $MarginContainer/VBoxContainer/HBoxRenderObjects/RenderObjects
@onready var draw_calls_label: Label = $MarginContainer/VBoxContainer/HBoxDrawCalls/DrawCalls
@onready var video_memory_label: Label = $MarginContainer/VBoxContainer/HBoxVideoMemory/VideoMemory

# Variables to store the performance data
var fps: float = 0
var physics_process_time: float = 0.0
var memory_usage: int = 0
var object_count: float = 0
var render_objects: float = 0
var draw_calls: float = 0
var video_driver: String = ""
var video_memory: float = 0

func _ready() -> void:
    # Start updating the performance data every second
    var timer: Timer = Timer.new()
    timer.timeout.connect(_update_performance_data)
    timer.set_wait_time(1.0)
    timer.set_one_shot(false)
    add_child(timer)
    timer.start()

func _process(_delta: float) -> void:
    # Update the FPS every frame
    fps = Engine.get_frames_per_second()
    fps_label.text = "FPS: " + str(fps)

func _update_performance_data() -> void:
    # Update physics process time
    physics_process_time = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
    physics_process_time_label.text = "Physics Process Time: " + str(physics_process_time)

    # Update memory usage
    memory_usage = OS.get_static_memory_usage()
    memory_label.text = "Memory Usage: " + format_memory(memory_usage)

    # Update object count
    object_count = Performance.get_monitor(Performance.OBJECT_COUNT)
    object_count_label.text = "Object Count: " + str(object_count)

    # Update render objects
    render_objects = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
    render_objects_label.text = "Render Objects: " + str(render_objects)

    # Update draw calls
    draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
    draw_calls_label.text = "Draw Calls: " + str(draw_calls)

    # Update video memory
    video_memory = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
    video_memory_label.text = "Video Memory: " + str(format_memory(video_memory))

func format_memory(bytes: float) -> String:
    # Helper function to format memory in a readable format (e.g., MB, GB)
    var sizes: Array[String] = ["B", "KB", "MB", "GB"]
    var size_index: int = 0
    var formatted_size: float = float(bytes)

    while formatted_size >= 1024 and size_index < sizes.size() - 1:
        formatted_size /= 1024
        size_index += 1

    return str(round(formatted_size)) + " " + sizes[size_index]