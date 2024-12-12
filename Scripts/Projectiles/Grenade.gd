extends Projectile
class_name Grenade 

@export_group("Grenade Settings")
@export_file("*.tscn") var ExplosionScene : String
@onready var FuseTimer : Timer = $FuseTimer

#var FuseLit : bool

func _ready() -> void:
	add_to_group("interactable")
	find_interaction_nodes()
	find_properties()
	
	if lifespan:
		lifespan.timeout.connect(on_timeout)


func _on_fuse_timer_timeout() -> void:
	# Spawning Explosion
	var explosion : Node = instantiate_explosion()
	$CollisionShape3D.add_child(explosion)
	explosion.reparent(get_tree().get_current_scene())
	queue_free()


func instantiate_explosion() -> Node3D:
	return load(ExplosionScene).instantiate()
	
