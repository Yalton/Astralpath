extends Label

var frame_times = []
var frame_time_window = 60  # Number of frames to average
var last_update_time = 0
var update_interval = 1.0  # Update every 1 second
var delta_step_count = 0
var delta_step_threshold = 10  # Print to terminal every 10 delta steps

func _ready():
	# Set up custom monitors if needed
	# Performance.add_custom_monitor("MyCustomMonitor", Callable(self, "get_custom_monitor_value"))
	pass

func _process(delta):
	# Record frame time
	var frame_time = Performance.get_monitor(Performance.TIME_PROCESS) * 1000
	frame_times.append(frame_time)
	if frame_times.size() > frame_time_window:
		frame_times.pop_front()

	# Update display and print to terminal at regular intervals
	delta_step_count += 1
	if Time.get_ticks_msec() - last_update_time > update_interval * 1000:
		update_debug_text()
		last_update_time = Time.get_ticks_msec()
		delta_step_count = 0

func update_debug_text():
	var debug_string = get_performance_info()
	set_text(debug_string)
	print_performance_info(debug_string)

func get_performance_info() -> String:
	var debug_string = "Performance Metrics:\n"

	# Time-related metrics
	debug_string += "Time:\n"
	debug_string += "  FPS: %.2f\n" % Performance.get_monitor(Performance.TIME_FPS)
	debug_string += "  Process Time: %.2f ms\n" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
	debug_string += "  Physics Process Time: %.2f ms\n" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
	debug_string += "  Navigation Process Time: %.2f ms\n" % (Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000)

	# Memory-related metrics
	debug_string += "Memory:\n"
	debug_string += "  Static Memory: %.2f MB\n" % (Performance.get_monitor(Performance.MEMORY_STATIC) / (1024 * 1024))
	debug_string += "  Max Static Memory: %.2f MB\n" % (Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / (1024 * 1024))
	debug_string += "  Message Buffer Max: %.2f MB\n" % (Performance.get_monitor(Performance.MEMORY_MESSAGE_BUFFER_MAX) / (1024 * 1024))

	# Object-related metrics
	debug_string += "Objects:\n"
	debug_string += "  Object Count: %d\n" % Performance.get_monitor(Performance.OBJECT_COUNT)
	debug_string += "  Resource Count: %d\n" % Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	debug_string += "  Node Count: %d\n" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	debug_string += "  Orphan Node Count: %d\n" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	# Render-related metrics
	debug_string += "Rendering:\n"
	debug_string += "  Objects in Frame: %d\n" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	debug_string += "  Primitives in Frame: %d\n" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	debug_string += "  Draw Calls in Frame: %d\n" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	debug_string += "  Video Memory Used: %.2f MB\n" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024 * 1024))
	debug_string += "  Texture Memory Used: %.2f MB\n" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / (1024 * 1024))
	debug_string += "  Buffer Memory Used: %.2f MB\n" % (Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / (1024 * 1024))

	# Physics-related metrics
	debug_string += "Physics:\n"
	debug_string += "  2D Active Objects: %d\n" % Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)
	debug_string += "  2D Collision Pairs: %d\n" % Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)
	debug_string += "  2D Island Count: %d\n" % Performance.get_monitor(Performance.PHYSICS_2D_ISLAND_COUNT)
	debug_string += "  3D Active Objects: %d\n" % Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)
	debug_string += "  3D Collision Pairs: %d\n" % Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)
	debug_string += "  3D Island Count: %d\n" % Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)

	# Audio-related metrics
	debug_string += "Audio:\n"
	debug_string += "  Output Latency: %.2f ms\n" % Performance.get_monitor(Performance.AUDIO_OUTPUT_LATENCY)

	# Navigation-related metrics
	debug_string += "Navigation:\n"
	debug_string += "  Active Maps: %d\n" % Performance.get_monitor(Performance.NAVIGATION_ACTIVE_MAPS)
	debug_string += "  Region Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_REGION_COUNT)
	debug_string += "  Agent Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_AGENT_COUNT)
	debug_string += "  Link Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_LINK_COUNT)
	debug_string += "  Polygon Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_POLYGON_COUNT)
	debug_string += "  Edge Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_EDGE_COUNT)
	debug_string += "  Edge Merge Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_EDGE_MERGE_COUNT)
	debug_string += "  Edge Connection Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_EDGE_CONNECTION_COUNT)
	debug_string += "  Edge Free Count: %d\n" % Performance.get_monitor(Performance.NAVIGATION_EDGE_FREE_COUNT)

	# Custom monitors
	var custom_monitor_names = Performance.get_custom_monitor_names()
	if custom_monitor_names.size() > 0:
		debug_string += "Custom Monitors:\n"
		for monitor_name in custom_monitor_names:
			var value = Performance.get_custom_monitor(monitor_name)
			debug_string += "  %s: %s\n" % [monitor_name, str(value)]

	return debug_string

func print_performance_info(info: String):
	print("\n--- Performance Information ---")
	print(info)
	print("--- End of Performance Information ---\n")
	print_bottleneck_analysis()

func calculate_avg_frame_time() -> float:
	var avg_frame_time = 0.0
	for time in frame_times:
		avg_frame_time += time
	return avg_frame_time / frame_times.size() if frame_times.size() > 0 else 0.0

func print_bottleneck_analysis():
	var bottlenecks = identify_bottlenecks()
	if bottlenecks.size() > 0:
		print("\n--- Potential Bottlenecks Detected ---")
		for bottleneck in bottlenecks:
			print("- " + bottleneck)
		print("--- End of Bottleneck Analysis ---\n")
	else:
		print("\nNo significant bottlenecks detected.\n")

func identify_bottlenecks() -> Array:
	var bottlenecks = []
	var fps = Performance.get_monitor(Performance.TIME_FPS)
	var process_time = Performance.get_monitor(Performance.TIME_PROCESS) * 1000
	var physics_process_time = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000
	var draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var objects_in_frame = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var video_mem = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024 * 1024)
	var static_mem = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024 * 1024)
	var physics_objects_2d = Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)
	var physics_objects_3d = Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)

	if fps < 30:
		bottlenecks.append("Low FPS (%.1f). Target is 60 FPS." % fps)

	if process_time > 16:
		bottlenecks.append("High process time (%.2f ms). Target is under 16.67 ms for 60 FPS." % process_time)

	if physics_process_time > 16:
		bottlenecks.append("High physics process time (%.2f ms). Consider optimizing physics or reducing physics objects." % physics_process_time)

	if draw_calls > 1000:
		bottlenecks.append("High number of draw calls (%d). Consider batching or optimizing geometry." % draw_calls)

	if objects_in_frame > 10000:
		bottlenecks.append("High number of objects in frame (%d). Consider object pooling or culling techniques." % objects_in_frame)

	if video_mem > 1000:
		bottlenecks.append("High video memory usage (%.2f MB). Check for large textures or inefficient use of render textures." % video_mem)

	if static_mem > 1000:
		bottlenecks.append("High static memory usage (%.2f MB). Check for large assets or memory leaks." % static_mem)

	if physics_objects_2d + physics_objects_3d > 1000:
		bottlenecks.append("High number of active physics objects (%d 2D + %d 3D). Consider optimizing physics interactions." % [physics_objects_2d, physics_objects_3d])

	return bottlenecks

# Uncomment and implement if you add custom monitors
# func get_custom_monitor_value():
#     return 0  # Replace with your custom logic
