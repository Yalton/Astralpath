extends GameObject
## Derived from GameObject, this class handles additional information for projectiles like lifespan, damage, destroy_on_impact. Some of these are inherited from the Wieldable that spawns this projectile.
class_name Projectile

# Lifespan is being set by the Lifespan timer.
@onready var lifespan: Timer = $Lifespan
## Determine what happens if the projectile hits something. Keep this false for stuff like Arrows. True for stuff like bullets or rockets.
@export var destroy_on_impact: bool = false
## Effect to spawn the Impact Particle Effect
@export var spark_effect_scene: PackedScene  # Reference to the spark effect scene
## Effect to spawn Blood
@export var blood_effect_scene: PackedScene

var has_impacted: bool = false

func _ready() -> void:
	add_to_group("interactable")
	find_interaction_nodes()
	find_properties()
	
	if lifespan:
		lifespan.timeout.connect(on_timeout)

func on_timeout() -> void:
	queue_free()

## Checking collision event for property tags.
func _on_body_entered(collider: Node3D) -> void:
	print("Collision detected with ", collider)
	
	if not has_impacted:
		has_impacted = true
		spawn_appropriate_effect(collider)

	if collider.has_signal("damage_received"):
		process_collision(collider)

func spawn_appropriate_effect(collider: Node3D) -> void:
	var effect_scene: PackedScene
	
	if collider is CharacterBody3D and collider.has_node("HurtboxComponent"):
		var hurtbox = collider.get_node("HurtboxComponent")
		if hurtbox.piercing_modifier >= 1.0 or hurtbox.slashing_modifier >= 1.0:
			effect_scene = blood_effect_scene
		else:
			effect_scene = spark_effect_scene
	else:
		effect_scene = spark_effect_scene
	
	if effect_scene:
		var effect = effect_scene.instantiate()
		get_tree().current_scene.add_child(effect)
		effect.global_position = global_position
		
		var collision_normal = (collider.global_position - global_position).normalized()
		if effect.has_method("set_collision_normal"):
			effect.set_collision_normal(collision_normal)

func process_collision(collider : Node3D) -> void: 
	if collider.has_signal("damage_received"):
		var collider_properties: Properties = collider.get("properties")
		var parent_properties: Properties = get_parent().get("properties")

		if not collider_properties and not parent_properties:
			# Case where neither projectile nor the object hit have properties defined.
			DebugLogging.log_message(["Projectile: Collider nor projectile have Properties, damaging as usual."])
			deal_damage(collider)
			return
			
		elif (!collider.properties&&!properties): # Case where neither projectile nor the object hit have properties defined.
			print("Projectile: Collider nor projecte have Properties, damaging as usual.")
			deal_damage(collider)
			return
		
		elif (!collider.properties&&properties): # Case where only the projectile has properties defined.
			match properties.material_properties:
				Properties.MaterialProperties.SOFT:
					# Defining what happens if a soft project hits an object with no properties.
					print("Projectile: Soft projectile does no damage per default.")
					return
			deal_damage(collider)
		
		elif (collider.properties&&!properties): # Case Where projecticle has properties defined but not the collider
			print("Projectile: Collider nor projecte have Properties, damaging as usual.")
			deal_damage(collider)
			return
			
		elif (collider.properties&&properties): # Case where both projectile and the object hit have properties defined.
			if (properties.material_properties == Properties.MaterialProperties.SOFT&&collider.properties.material_properties == Properties.MaterialProperties.SOFT):
				# When both objects are soft, damage the hit object.
				print("Projectile: Soft object hit, dealing damage.")
				deal_damage(collider)
				
			properties.check_for_systemic_reactions(collider) # Handling elemental systemic reactions.


func deal_damage(collider: Node) -> void:
	collider.damage_received.emit(damage_amount.get_damage_dict())
	if destroy_on_impact:
		queue_free()
