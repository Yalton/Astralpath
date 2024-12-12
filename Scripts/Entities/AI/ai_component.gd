class_name AIComponent extends Node

signal state_changed(new_state: String)
signal behavior_changed(from: String, to: String)

@export var debug_behavior_changes: bool = false

@export_group("Behaviors")
@export var behaviors: Array[AIBehavior]
@export var initial_behavior: String = "idle"

var current_behavior: AIBehavior = null
var behavior_map: Dictionary = {}  # name: behavior
var state_machine: StateMachineComponent

# Component references
var movement_component: MovementComponent
var navigation_component: NavigationComponent
var detection_component: DetectionComponent
var entity: GameEntity

var transition_reason: String = ""  # Store the reason for the last transition

func _ready() -> void:
	state_machine = StateMachineComponent.new()
	add_child(state_machine)
	state_machine.state_changed.connect(_on_state_machine_state_changed)

func initialize(parent_entity: GameEntity) -> void:
	entity = parent_entity
	# Get component references
	movement_component = entity.movement_component
	navigation_component = entity.navigation_component
	detection_component = entity.detection_component
	
	setup_behaviors()
	connect_component_signals()
	
	# Start with initial behavior if it exists in our behavior list
	if initial_behavior in behavior_map:
		change_behavior(initial_behavior)
	elif !behaviors.is_empty():
		# Otherwise start with first enabled behavior
		for behavior in behaviors:
			if behavior.enabled:
				change_behavior(behavior.name)
				break

func setup_behaviors() -> void:
	behavior_map.clear()
	var state_id = 0
	
	# Register and initialize each behavior
	for behavior in behaviors:
		if behavior && behavior.enabled:
			behavior_map[behavior.name] = behavior
			behavior.initialize(self)
			
			# Add behavior's states to state machine with incremental IDs
			for state in behavior.get_states():
				state_machine.add_state(state, state_id)
				state_id += 1

func connect_component_signals() -> void:
	if detection_component:
		detection_component.target_detected.connect(_on_target_detected)
		detection_component.target_lost.connect(_on_target_lost)
	
	if navigation_component:
		navigation_component.target_reached.connect(_on_navigation_target_reached)
	
	if movement_component:
		movement_component.movement_state_changed.connect(_on_movement_state_changed)

func change_behavior(new_behavior_name: String) -> void:
	if new_behavior_name in behavior_map:
		var old_behavior = current_behavior
		var reason = transition_reason  # Store reason before it gets cleared
		
		if current_behavior:
			current_behavior.exit()
			
			if debug_behavior_changes:
				var from_name = old_behavior.name if old_behavior else "none"
				print_debug_table("Behavior Change", [
					["From", from_name],
					["To", new_behavior_name],
					["Reason", reason if reason else "Direct transition"],
					["Target Present", str(detection_component.has_target())]
				])
		
		current_behavior = behavior_map[new_behavior_name]
		current_behavior.enter()
		
		emit_signal("behavior_changed", 
			old_behavior.name if old_behavior else "none", 
			current_behavior.name)
			
		transition_reason = ""  # Clear the reason after use

func _process(delta: float) -> void:
	if current_behavior:
		# Check transitions from current behavior
		var transition = current_behavior.check_transitions()
		if transition:
			change_behavior(transition)
		# Execute current behavior
		current_behavior.execute(delta)

# Signal handlers
func _on_state_machine_state_changed(new_state: int) -> void:
	emit_signal("state_changed", state_machine.get_state_name())

func _on_target_detected(target: Node3D) -> void:
	if current_behavior:
		current_behavior.on_target_detected(target)

func _on_target_lost() -> void:
	if current_behavior:
		current_behavior.on_target_lost()

func _on_navigation_target_reached() -> void:
	if current_behavior:
		current_behavior.on_navigation_target_reached()

func _on_movement_state_changed(state: Dictionary) -> void:
	if current_behavior:
		current_behavior.on_movement_state_changed(state)

func print_debug_table(title: String, rows: Array) -> void:
	if !debug_behavior_changes:
		return
		
	var output = "\n[table=2]"
	output += "\n[cell][b]" + title + "[/b][/cell][cell][/cell]"
	
	for row in rows:
		output += "\n[cell]" + str(row[0]) + "[/cell][cell]" + str(row[1]) + "[/cell]"
	
	output += "\n[/table]"
	print_rich(output)
