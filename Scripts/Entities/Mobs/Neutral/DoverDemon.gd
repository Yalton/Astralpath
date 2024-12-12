class_name DoverDemon extends AbstractNPC

signal animation_state_changed(state_data: Dictionary)

@export var minimum_movement_threshold: float = 0.1
@export var attack_cooldown_duration: float = 1.5 # Time between allowed attacks
@export var debug_mode: bool = false

var is_alert: bool = false
var is_chasing: bool = false
var is_attacking: bool = false
var is_crawling: bool = false
var just_became_alert: bool = false

var attack_cooldown_timer: Timer
var can_attack: bool = true
	
func _ready() -> void:
	super._ready()
	debug_log("Initialization", "DoverDemon initializing")
	
	setup_attack_cooldown()
	
	if ai_component:
		ai_component.state_changed.connect(_on_ai_state_changed)
		ai_component.behavior_changed.connect(_on_behavior_changed)
		debug_log("Connection", "Connected to AI component signals")
	else:
		push_warning("DoverDemon: No AI component found!")

func setup_attack_cooldown() -> void:
	attack_cooldown_timer = Timer.new()
	attack_cooldown_timer.one_shot = true
	attack_cooldown_timer.wait_time = attack_cooldown_duration
	add_child(attack_cooldown_timer)
	attack_cooldown_timer.timeout.connect(_on_attack_cooldown_timeout)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	var horizontal_velocity = Vector2(velocity.x, velocity.z)
	var current_speed = horizontal_velocity.length()
	
	if current_speed > minimum_movement_threshold:
		if !is_moving:
			is_moving = true
			emit_animation_state_signal()
	else:
		if is_moving:
			is_moving = false
			emit_animation_state_signal()

func _on_ai_state_changed(new_state: String) -> void:
	debug_log("State Change", "AI State changed to: " + new_state)
	update_animation_states(new_state)
	emit_animation_state_signal()

func _on_behavior_changed(from: String, to: String) -> void:
	debug_log("Behavior Change", "From '" + from + "' to '" + to + "'")
	update_animation_states_from_behavior(to)
	emit_animation_state_signal()
	
func _on_attack_cooldown_timeout() -> void:
	movement_component.resume_movement()
	can_attack = true
	debug_log("Attack", "Cooldown finished, can attack again")

func update_animation_states(state: String) -> void:
	debug_log("Animation Update", "Updating states for: " + state)
	
	match state:
		"alert_idle", "alert_walk":
			if !is_alert:
				debug_log("Alert Status", "Just became alert!")
				just_became_alert = true
			is_alert = true
			is_chasing = false
			is_attacking = false
			is_crawling = false
			
		"chase_run":
			is_alert = true
			is_chasing = true
			is_attacking = false
			is_crawling = false
			
		"attacking":
			if can_attack:
				is_alert = true
				is_chasing = false
				is_attacking = true
				is_crawling = false
				can_attack = false
				attack_cooldown_timer.start()
				debug_log("Attack", "Starting attack cooldown")
			
		"patrol_walk", "investigate_walk", "patrol_idle", "idle":
			is_alert = false
			is_chasing = false
			is_attacking = false
			is_crawling = true

	print_current_states()

func update_animation_states_from_behavior(behavior: String) -> void:
	debug_log("Behavior Update", "Updating states for behavior: " + behavior)
	
	match behavior:
		"alert":
			if !is_alert:
				debug_log("Alert Status", "Just became alert from behavior change!")
				just_became_alert = true
			is_alert = true
			is_chasing = false
			is_attacking = false
			is_crawling = false
			
		"timed_chase", "chase":
			is_alert = true
			is_chasing = true
			is_attacking = false
			is_crawling = false
			
		"attack":
			if can_attack:
				is_alert = true
				is_chasing = false
				is_attacking = true
				is_crawling = false
				movement_component.pause_movement(1.4) # Adjust to match animation length
				can_attack = false
				attack_cooldown_timer.start()
				debug_log("Attack", "Starting attack cooldown")
			
		"patrol", "investigate", "idle":
			is_alert = false
			is_chasing = false
			is_attacking = false
			is_crawling = true

	print_current_states()

func emit_animation_state_signal() -> void:
	var state_data = {
		"is_alert": is_alert,
		"is_chasing": is_chasing,
		"is_attacking": is_attacking,
		"is_crawling": is_crawling,
		"is_moving": is_moving,
		"just_became_alert": just_became_alert
	}
	debug_log("Animation State", str(state_data))
	animation_state_changed.emit(state_data)
	just_became_alert = false

func print_current_states() -> void:
	if debug_mode:
		print_debug_table("Current States", [
			["State", "Value"],
			["Alert", str(is_alert)],
			["Chasing", str(is_chasing)],
			["Attacking", str(is_attacking)],
			["Crawling", str(is_crawling)],
			["Moving", str(is_moving)],
			["Can Attack", str(can_attack)]
		])

func print_debug_table(title: String, rows: Array) -> void:
	if !debug_mode:
		return
		
	var output = "\n[table=2]"
	output += "\n[cell][b]" + title + "[/b][/cell][cell][/cell]"
	
	for row in rows:
		output += "\n[cell]" + str(row[0]) + "[/cell][cell]" + str(row[1]) + "[/cell]"
	
	output += "\n[/table]"
	print_rich(output)

func debug_log(category: String, message: String) -> void:
	if debug_mode:
		print_debug_table("Dover Demon Event", [
			["Category", category],
			["Message", message]
		])
