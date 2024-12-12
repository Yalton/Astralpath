# FresnoAnimationTree.gd
class_name FresnoAnimationTree extends AnimationTree

@export var fresno_crawler: FresnoNightcrawler

func _process(_delta: float) -> void:
	if !fresno_crawler:
		return
	
	# Update movement state
	match fresno_crawler.current_movement_state:
		"running":
			set("parameters/MovementState/transition_request", "running")
		"walking":
			set("parameters/MovementState/transition_request", "walking")
		"idle":
			set("parameters/MovementState/transition_request", "idle")
	
	# Handle attack animation
	if fresno_crawler.is_attacking:
		set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
