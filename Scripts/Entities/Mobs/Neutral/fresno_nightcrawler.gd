class_name FresnoNightcrawler extends AbstractNPC

# States that our animation tree will read
var current_movement_state: String = "idle"
var current_behavior_state: String = "idle"
var is_attacking: bool = false
var can_play_attack_animation: bool = true

func _ready() -> void:
	super._ready()
	# Connect to AI component signals
	if ai_component:
		ai_component.state_changed.connect(_on_ai_state_changed)
		ai_component.behavior_changed.connect(_on_ai_behavior_changed)

func _physics_process(_delta: float) -> void:
	super._physics_process(_delta)
	update_movement_state()

func update_movement_state() -> void:
	# Update movement state based on current movement
	if movement_component.is_sprinting:
		current_movement_state = "running"
	elif movement_component.is_walking:
		current_movement_state = "walking"
	else:
		current_movement_state = "idle"

func _on_ai_state_changed(new_state: String) -> void:
	current_behavior_state = new_state
	
	# Handle any specific state changes
	if new_state == "attacking" and can_play_attack_animation:
		can_play_attack_animation = false
		is_attacking = true
		# Auto-reset attack state after animation plays
		await get_tree().create_timer(0.5).timeout
		is_attacking = false
		# Wait for attack cooldown before allowing next animation
		if ai_component and ai_component.current_behavior is AttackBehavior:
			var attack_behavior = ai_component.current_behavior as AttackBehavior
			if attack_behavior.cooldown_timer:
				await attack_behavior.cooldown_timer.timeout
		can_play_attack_animation = true

func _on_ai_behavior_changed(from: String, to: String) -> void:
	match to:
		"attack":
			current_behavior_state = "attacking"
		"patrol":
			current_behavior_state = "patrolling"
		"chase":
			current_behavior_state = "chasing"
