extends EntityAttribute

var visibility_map: Dictionary = {}
var visibility_update_timer: Timer = Timer.new()
var visibility_modification_map: Dictionary = {
	"is_standing": 2,
	"is_illuminated": 2,
	"has_kicked": 2,
	"is_sliding": 2,
	"is_walking": 3,
	"is_running": 4,
	"is_jumping": 4,
	"is_crouching": -2,
	"is_standing_still": -1,
	"is_in_shadow": -3
}

#func _ready() -> void:
	#value_current = value_start
	#if(get_parent().visibility_change): 
		#get_parent().visibility_change.connect(_on_visibility_changed)
		#add_child(visibility_update_timer)
		#visibility_update_timer.one_shot = true
		#visibility_update_timer.timeout.connect(_on_visibility_update_timer_timeout)
func _ready() -> void:
	value_current = value_start
	var parent = get_parent()
	if parent.has_signal("visibility_change"):
		parent.connect("visibility_change", Callable(self, "_on_visibility_changed"))
		add_child(visibility_update_timer)
		visibility_update_timer.one_shot = true
		visibility_update_timer.timeout.connect(_on_visibility_update_timer_timeout)
		
func calculate_visibility() -> void:
	var visibility: int = 0
	for key : String in visibility_map.keys():
		if visibility_map[key]:
			visibility += visibility_modification_map[key]
	
	var clamped_visibility: int = clamp(visibility, 0, value_max)
	set_attribute(clamped_visibility, value_max)

func check_current_visibility() -> void:
	attribute_changed.emit(attribute_name, value_current, value_max, true)

func _on_visibility_changed(new_visibility_map: Dictionary) -> void:
	visibility_map = new_visibility_map
	if visibility_update_timer.is_stopped():
		calculate_visibility()
		visibility_update_timer.start(1.0)

func _on_visibility_update_timer_timeout() -> void:
	calculate_visibility()
