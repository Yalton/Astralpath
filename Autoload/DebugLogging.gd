extends Node


const LOG_FILE_PATH : String = "user://debug_log.txt"

var log_file : FileAccess = null
var start_time : Dictionary = Time.get_datetime_dict_from_system()
var debug: bool = true

func _ready() -> void:
	if debug:
		open_log_file()
		log_message(["Debug logging started."])

func open_log_file() -> void:
	log_file = FileAccess.open(LOG_FILE_PATH, FileAccess.WRITE)
	print("Opening Logfile from ",log_file, " " ,LOG_FILE_PATH)
	
func close_log_file() -> void:
	if log_file:
		log_file.close()

func log_message(log_args: Array) -> void:
	if debug:
		var timestamp : String = Time.get_datetime_string_from_system()
		var log_entry: String = "[%s | " % [timestamp]
		
		for arg in log_args:
			log_entry += " " + str(arg)
		
		var caller = get_caller_info()
		if caller:
			log_entry += " | Caller: %s" % caller
		
		#print(log_entry)
		
		if log_file:
			log_file.store_line(log_entry)

func get_caller_info():
	var stack = get_stack()
	if stack.size() > 2:
		var caller = stack[2]
		return "%s:%s:%d" % [caller["source"], caller["function"], caller["line"]]
	return null

func _exit_tree() -> void:
	log_message(["Debug logging finished."])
	close_log_file()
