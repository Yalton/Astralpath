extends Node3D
## This class handles systeminc properties. Needs to be attached to a GameObject to work properly. For proper processing, said Object needs to have a signal hooked up to call check_for_systemic_interactions(collider).
class_name Properties

signal has_ignited()
signal has_been_extinguished()
signal has_become_wet()
signal has_become_dry()
signal has_become_electrified()

var rng: RandomNumberGenerator

@export var health_attribute: HealthAttribute

enum ElementalProperties {
	CONDUCTIVE = 1,
	FLAMMABLE = 2,
	WET = 4,
	BLEEDABLE = 8,
	TOXIC = 16,
	CORRODABLE = 32,
	FREEZABLE = 64,
	RADIOACTABLE = 128,
}

enum MaterialProperties {
	SOFT = 1,
	ELASTIC = 2,
	HARD = 4,
	NORMAL = 8,
	SHARP = 16,
}

#@onready var audio_stream_player_3d: AudioStreamPlayer3D = $AudioStreamPlayer3D

@onready var fire_timer: Timer = $FireTimer
@onready var wet_timer: Timer = $WetTimer
@onready var bleeding_timer: Timer = $BleedingTimer
@onready var toxic_timer: Timer = $ToxicTimer
@onready var corrosion_timer: Timer = $CorrosionTimer
@onready var frozen_timer: Timer = $FrozenTimer
@onready var radioactive_timer: Timer = $RadioactiveTimer

@onready var fire_audio_player: AudioStreamPlayer3D = $FireAudioPlayer
@onready var wet_audio_player: AudioStreamPlayer3D = $WetAudioPlayer
@onready var toxic_audio_player: AudioStreamPlayer3D = $ToxicAudioPlayer
@onready var corrosion_audio_player: AudioStreamPlayer3D = $CorrosionAudioPlayer
@onready var freeze_audio_player: AudioStreamPlayer3D = $FreezeAudioPlayer
@onready var radiation_audio_player: AudioStreamPlayer3D = $RadiationAudioPlayer

@export_group("Effects OnReady")
@export var ignite_on_ready: bool
@export var toxic_on_ready: bool
@export var corrosive_on_ready: bool
@export var freeze_on_ready: bool
@export var irridiate_on_ready: bool

@export_group("Damage Over Time")
@export var bleed_damage: int = 2
@export var fire_damage: int = 10
@export var toxic_damage: int = 3
@export var corrosion_damage: int = 4
@export var freeze_damage: int = 5
@export var radiation_damage: int = 6

@export_group("Status Effect Durations")
@export var fire_duration: float = 5.0
@export var bleed_duration: float = 5.0
@export var toxic_duration: float = 8.0
@export var corrosion_duration: float = 6.0
@export var freeze_duration: float = 4.0
@export var radiation_duration: float = 10.0

@export_group("Material Properties")
## Bitflag for elemental properties. Gets handled when a collision calls "check_for_systemic_interactions(collider)".
@export_flags("CONDUCTIVE", "FLAMABLE", "WET", "BLEEDABLE", "TOXIC", "CORRODABLE", "RADIOACTABLE") var elemental_properties: int = 0
## Bitflag for material properites. Gets handled when a projectile or similar damage call applies. SOFT materials can get damaged by SOFT projectiles.
@export_flags("SOFT", "ELASTIC", "HARD", "NORMAL", "SHARP") var material_properties: int = 0

@export_group("Material Damage Multipliers")
@export var soft_damage_multiplier: float = 1.5 # Damage multiplier for soft materials
@export var hard_damage_multiplier: float = 1.5 # Damage multiplier for soft materials
@export var elastic_restitution: float = 0.8 # Bounciness of elastic materials

@export_group("Effect Nodes")
@export var spawn_on_ignite_node: Node
@export var spawn_on_wet_node: Node
@export var spawn_on_bleeding_node: Node
@export var spawn_on_toxic_node: Node
@export var spawn_on_corrosion_node: Node
@export var spawn_on_freeze_node: Node
@export var spawn_on_radiation_node: Node

@export_group("Audio")
@export var audio_igniting: AudioStream
@export var audio_burning: AudioStream
@export var audio_extinguishing: AudioStream
@export var audio_toxic_start: AudioStream
@export var audio_toxic_stop: AudioStream
@export var audio_corrosive_start: AudioStream
@export var audio_corrosive_stop: AudioStream
@export var audio_freeze_start: AudioStream
@export var audio_freeze_stop: AudioStream
@export var audio_irridate_start: AudioStream
@export var audio_irridate_stop: AudioStream

#var spawned_effects : Array[Node] # Used to store and clear out spawned effects

var is_on_fire: bool = false
var is_electrified: bool = false
var is_bleeding: bool = false
var is_toxic: bool = false
var is_corrosive: bool = false
var is_frozen: bool = false
var is_radioactive: bool = false

func _ready() -> void:
	
	rng = RandomNumberGenerator.new()
	rng.randomize()
	
	fire_timer.timeout.connect(_on_fire_timer_timeout)
	wet_timer.timeout.connect(_on_wet_timer_timeout)
	bleeding_timer.timeout.connect(_on_bleed_timer_timeout)
	toxic_timer.timeout.connect(_on_toxic_timer_timeout)
	corrosion_timer.timeout.connect(_on_corrosion_timer_timeout)
	frozen_timer.timeout.connect(_on_freeze_timer_timeout)
	radioactive_timer.timeout.connect(_on_radiation_timer_timeout)
	
	if ignite_on_ready:
		set_on_fire()
	if toxic_on_ready:
		become_toxic()
	if toxic_on_ready:
		become_toxic()
	if corrosive_on_ready:
		become_toxic()
	if freeze_on_ready:
		become_toxic()
	if irridiate_on_ready:
		become_toxic()
	if elemental_properties == ElementalProperties.WET:
		make_wet()

func check_for_systemic_reactions(collider: Node3D) -> void:
	if (!collider.properties):
		# Case where the object has no properties defined.
		print("Collider ", collider.name, " has no properties.")
		return

	var collider_properties : Properties = collider.properties
	print("Collider ", collider.name, " elemental properties: ", collider.properties.elemental_properties)
	match collider.properties.elemental_properties:
		
		ElementalProperties.FLAMMABLE:
			if collider_properties.is_on_fire:
				if elemental_properties&ElementalProperties.FLAMMABLE:
					print(get_parent().name, ": Touched burning collider ", collider.name, ". I'm flammable, igniting self.")
					set_on_fire()
				else:
					print(get_parent().name, ": Touched collider ", collider.name, " which is on fire, but I'm not flammable, so nothing happens.")
				if elemental_properties&ElementalProperties.WET:
					print(get_parent().name, ": Touched burning collider ", collider.name, ". I'm wet so I'll extinguish the collider.")
					collider_properties.extinguish()
		ElementalProperties.WET:
			if collider_properties.is_wet:
				if is_on_fire:
					print(get_parent().name, ": Touched by wet collider ", collider.name, " while on fire. Extinguishing self.")
					extinguish()
					make_wet()
				else:
					print(get_parent().name, ": Touched by wet collider ", collider.name, " but wasn't on fire. Getting wet.")
					make_wet()
		#ElementalProperties.BLEEDABLE:
			#if !is_bleeding:
				# DebugLogging.log_message(get_parent().name, ": Touched by bleeding collider ", collider.name, ". Starting to bleed.")
				#start_bleeding()
		ElementalProperties.TOXIC:
			if !is_toxic:
				print(get_parent().name, ": Touched by toxic collider ", collider.name, ". Becoming toxic.")
				become_toxic()
		ElementalProperties.CORRODABLE:
			if !is_corrosive:
				print(get_parent().name, ": Touched by corrosive collider ", collider.name, ". Becoming corrosive.")
				become_corrosive()
		ElementalProperties.FREEZABLE:
			if !is_frozen:
				print(get_parent().name, ": Touched by frozen collider ", collider.name, ". Becoming corrosive.")
				free()
		ElementalProperties.RADIOACTABLE:
			if !is_radioactive:
				print(get_parent().name, ": Touched by radioactive collider ", collider.name, ". Becoming radioactive.")
				become_radioactive()
		_:
			print(get_parent().name, ": No property match found for ", collider.name)

func make_conductive() -> void:
	elemental_properties = elemental_properties^ElementalProperties.CONDUCTIVE

func make_flammable() -> void:
	elemental_properties = elemental_properties^ElementalProperties.FLAMMABLE

func make_wet() -> void:
	if elemental_properties&ElementalProperties.WET:
		pass
	else:
		elemental_properties = elemental_properties^ElementalProperties.WET
		
	if is_on_fire:
		extinguish()
	if spawn_on_wet_node:
		spawn_on_wet_node.visible = true
	has_become_wet.emit()

func start_bleeding() -> void:
	if !(elemental_properties&ElementalProperties.BLEEDABLE):
		elemental_properties |= ElementalProperties.BLEEDABLE
		is_bleeding = true
		# Implement bleeding effects and damage over time
		
func set_on_fire() -> void:
	if elemental_properties&ElementalProperties.FLAMMABLE:
		if is_frozen:
			remove_freeze()
			make_wet()
		else:
			is_on_fire = true
			fire_duration = rng.randf_range(fire_duration, fire_duration * 2.5)
			fire_timer.start(fire_duration)

			if spawn_on_ignite_node:
				spawn_on_ignite_node.visible = true
			fire_audio_player.stream = audio_igniting
			fire_audio_player.play()
			fire_audio_player.stream = audio_burning
			fire_audio_player.play()
			has_ignited.emit()

	else:
		print(get_parent().name, " is not FLAMMABLE.")
		
func become_toxic() -> void:
	if elemental_properties&ElementalProperties.TOXIC:
		is_toxic = true
		var toxic_effect_duration : float = rng.randf_range(toxic_duration, toxic_duration * 2.5)
		toxic_timer.start(toxic_effect_duration)

		if spawn_on_toxic_node:
			spawn_on_toxic_node.visible = true
		toxic_audio_player.stream = audio_toxic_start
		toxic_audio_player.play()
		
		# Implement toxic effects and damage over time
	else:
		print(get_parent().name, " is not TOXIC.")

func become_corrosive() -> void:
	if elemental_properties&ElementalProperties.CORRODABLE:
		is_corrosive = true
		var corrosion_effect_duration : float = rng.randf_range(corrosion_duration, corrosion_duration * 2.5)
		corrosion_timer.start(corrosion_effect_duration)

		if spawn_on_corrosion_node:
			spawn_on_corrosion_node.visible = true
		corrosion_audio_player.stream = audio_corrosive_start
		corrosion_audio_player.play()
		
		# Implement corrosive effects and damage over time
	else:
		print(get_parent().name, " is not CORRODABLE.")
		
func become_frozen() -> void:
	if elemental_properties&ElementalProperties.FREEZABLE:
		if is_on_fire:
			extinguish()
			make_wet()
		else:
			is_frozen = true
			var freeze_effect_duration : float = rng.randf_range(freeze_duration, freeze_duration * 2.5)
			frozen_timer.start(freeze_effect_duration)

			if spawn_on_freeze_node:
				spawn_on_freeze_node.visible = true
			freeze_audio_player.stream = audio_freeze_start
			freeze_audio_player.play()
			
			# Implement freeze effects and damage over time
	else:
		print(get_parent().name, " is not FREEZABLE.")

func become_radioactive() -> void:
	if elemental_properties&ElementalProperties.RADIOACTABLE:
		is_radioactive = true
		var radiation_effect_duration : float = rng.randf_range(radiation_duration, radiation_duration * 2.5)
		radioactive_timer.start(radiation_effect_duration)

		if spawn_on_radiation_node:
			spawn_on_radiation_node.visible = true
		radiation_audio_player.stream = audio_irridate_start
		radiation_audio_player.play()
		
		# Implement radioactive effects and damage over time
	else:
		print(get_parent().name, " is not RADIOACTABLE.")
		
func extinguish() -> void:
	is_on_fire = false
	fire_audio_player.stop()
	fire_audio_player.stream = audio_extinguishing
	fire_audio_player.play()
	if spawn_on_ignite_node:
		spawn_on_ignite_node.visible = false
	has_been_extinguished.emit()

func electrify() -> void:
	match elemental_properties:
		ElementalProperties.CONDUCTIVE:
			is_electrified = true
			has_become_electrified.emit()
		_:
			print(name, " is not CONDUCTIVE.")

func make_dry() -> void:
	elemental_properties = elemental_properties^ElementalProperties.WET
	if spawn_on_wet_node:
		spawn_on_wet_node.visible = false
	has_become_dry.emit()
	
func stop_bleeding() -> void:
	elemental_properties &= ~ElementalProperties.BLEEDABLE
	is_bleeding = false
	# Remove bleeding effects and damage over time

func remove_toxicity() -> void:
	is_toxic = false
	if spawn_on_toxic_node:
		spawn_on_toxic_node.visible = false
	toxic_audio_player.stream = audio_toxic_stop
	toxic_audio_player.play()

func remove_corrosion() -> void:
	is_corrosive = false
	if spawn_on_corrosion_node:
		spawn_on_corrosion_node.visible = false
	corrosion_audio_player.stream = audio_corrosive_stop
	corrosion_audio_player.play()

func remove_freeze() -> void:
	is_frozen = false
	if spawn_on_freeze_node:
		spawn_on_freeze_node.visible = false
	freeze_audio_player.stream = audio_freeze_stop
	freeze_audio_player.play()

func remove_radioactivity() -> void:
	is_radioactive = false
	if spawn_on_radiation_node:
		spawn_on_radiation_node.visible = false
	radiation_audio_player.stream = audio_irridate_stop
	radiation_audio_player.play()

func apply_status_effect_damage(delta: float) -> void:
	if is_on_fire and health_attribute:
		health_attribute.subtract(fire_damage * delta)
	if is_bleeding and health_attribute:
		health_attribute.subtract(bleed_damage * delta)
	if is_toxic and health_attribute:
		health_attribute.subtract(toxic_damage * delta)
	if is_corrosive and health_attribute:
		health_attribute.subtract(corrosion_damage * delta)
	if is_frozen and health_attribute:
		health_attribute.subtract(freeze_damage * delta)
	if is_radioactive and health_attribute:
		health_attribute.subtract(radiation_damage * delta)
		
func _process(delta: float) -> void:
	apply_status_effect_damage(delta)

func _on_fire_timer_timeout() -> void:
	extinguish()

func _on_wet_timer_timeout() -> void:
	stop_bleeding()

func _on_bleed_timer_timeout() -> void:
	stop_bleeding()

func _on_toxic_timer_timeout() -> void:
	remove_toxicity()

func _on_corrosion_timer_timeout() -> void:
	remove_corrosion()

func _on_freeze_timer_timeout() -> void:
	remove_freeze()

func _on_radiation_timer_timeout() -> void:
	remove_radioactivity()
