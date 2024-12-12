extends EntityAttribute

@export var stamina_regen_speed_moving : float = 3.0
@export var stamina_regen_speed_idle : float = 5.0
@export var run_exhaustion_speed : float = 1
@export var jump_exhaustion : float = 1
@export var regenerate_delay : float = 1.0
@export var auto_regenerate : bool = true

var regen_timer : Timer
var is_regenerating : bool
var player : Node3D

func _ready() -> void:
	value_current = value_start
	player = get_parent()
	
	regen_timer = Timer.new()
	regen_timer.wait_time = regenerate_delay
	regen_timer.one_shot = true
	add_child(regen_timer)
	regen_timer.timeout.connect(_on_regen_timer_timeout)

func _process(delta : float) -> void:
	if is_regenerating:
		var regen_speed : float = stamina_regen_speed_idle if player.velocity.length() < 0.1 else stamina_regen_speed_moving
		add(regen_speed * delta)
		if value_current >= value_max:
			is_regenerating = false
	
	# Decreases stamina during sprinting
	if player.is_sprinting and player.current_speed > player.WALKING_SPEED and player.velocity.length() > 0.1:
		regen_timer.stop()
		is_regenerating = false
		subtract(run_exhaustion_speed * delta)
		
	if !is_regenerating and regen_timer.is_stopped() and value_current < value_max and !player.is_sprinting:
		regen_timer.start()

func _on_regen_timer_timeout() -> void:
	if !is_regenerating:
		is_regenerating = true
