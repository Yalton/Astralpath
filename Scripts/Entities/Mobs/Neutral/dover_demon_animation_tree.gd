class_name DoverDemonAnimationTree extends AnimationTree

@export var dover_demon: DoverDemon
@export var debug_mode: bool = false

var use_left_attack: bool = true

func _ready() -> void:
	if debug_mode:
		print_debug_table("Initialization", [
			["Status", "Initializing AnimationTree"],
		])
	
	if dover_demon:
		dover_demon.animation_state_changed.connect(_on_animation_state_changed)
		debug_log("Connection", "Connected to provided DoverDemon")
	else:
		debug_log("Search", "Searching for DoverDemon parent...")
		var parent = get_parent()
		while parent:
			if parent is DoverDemon:
				dover_demon = parent
				dover_demon.animation_state_changed.connect(_on_animation_state_changed)
				debug_log("Found", "Connected to DoverDemon parent")
				break
			parent = parent.get_parent()
		
		if !dover_demon:
			push_warning("DoverDemonAnimationTree: No DoverDemon found!")

func _on_animation_state_changed(state: Dictionary) -> void:
	debug_log("State Change", str(state))
	
	# Handle Alert State Changes
	if state.is_alert:
		debug_log("State", "Entering Alert State")
		set("parameters/IsAlert/transition_request", "true")
		
		if state.just_became_alert:
			debug_log("Animation", "Triggering standup animation")
			set("parameters/StandupOneshot/request", 
				AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		
		if state.is_chasing:
			debug_log("Animation", "Setting sprint animation")
			set("parameters/Alert/transition_request", "sprinting")
		else:
			debug_log("Animation", "Setting standing animation")
			set("parameters/Alert/transition_request", "standing")
		
		if state.is_attacking:
			debug_log("Animation", "Triggering attack animation")
			set("parameters/Attack/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
			var attack_side = "left" if use_left_attack else "right"
			debug_log("Attack", "Using " + attack_side + " arm")
			set("parameters/AttackTransition/transition_request", attack_side)
			use_left_attack = !use_left_attack
	else:
		debug_log("State", "Entering Non-Alert State")
		set("parameters/IsAlert/transition_request", "false")
		
		if state.is_moving:
			debug_log("Animation", "Setting crawling animation")
			set("parameters/NotAlert/transition_request", "crawling")
		else:
			debug_log("Animation", "Setting crawling idle animation")
			set("parameters/NotAlert/transition_request", "crawling_idle")
	
	print_current_parameters()

func print_current_parameters() -> void:
	if debug_mode:
		print_debug_table("Current Animation Parameters", [
			["Parameter", "Value"],
			["IsAlert", get("parameters/IsAlert/transition_request")],
			["Alert State", get("parameters/Alert/transition_request")],
			["NotAlert State", get("parameters/NotAlert/transition_request")]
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
		print_debug_table("Animation Tree Event", [
			["Category", category],
			["Message", message]
		])
