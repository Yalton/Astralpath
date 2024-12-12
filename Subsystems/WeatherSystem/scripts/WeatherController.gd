extends Node

class_name WeatherController

signal weather_changed(weather_params, season_params)
signal time_of_day_changed(t_time_of_day, season_params)


class SkyColourParams:
	var skyColour: Color
	var horizonColour: Color
	var groundColour: Color
	var cloudBrightness: float

class SeasonParams:
	var durationInDays: float
	var skyColourDaytime: SkyColourParams
	var skyColourNight: SkyColourParams
	var dayNightCycleCurve: Curve

class WeatherParams:
	var cloudSpeed: float
	var smallCloudCover: float
	var largeCloudCover: float
	var cloudInnerColour: Color
	var cloudOuterColour: Color
	var fogDensity: float
	var particleAmountRatio: float

@export var world_environment: WorldEnvironment
@export var directional_light: DirectionalLight3D
@export var seasons: Array[SeasonResource]
@export var day_duration: float = 86400.0
@export var time_speed_multiplier: float = 100.0
@export var start_time: float = 40000.0
@export var start_season: int = 0
@export var start_weather: int = 0

@export var sunrise_start: float = 0.2  # 20% of the day
@export var sunrise_peak: float = 0.25  # 25% of the day
@export var sunset_start: float = 0.75  # 75% of the day
@export var sunset_end: float = 0.8     # 80% of the day

@export var sunrise_sunset_color: Color = Color(1.0, 0.6, 0.3)  # Warm orange
@export var midday_color: Color = Color(1.0, 1.0, 1.0)  # White
@export var night_color: Color = Color(0.05, 0.05, 0.1)  # Dark blue

var ambience_day_player: AudioStreamPlayer
var ambience_night_player: AudioStreamPlayer

var on_season_change: Callable
var on_weather_change: Callable

var time_of_day: float = 0.0
var current_season_index: int = 0
var current_weather_index: int = 0
var next_weather_index: int = 0
var current_weather_length: float = 0.0
var current_weather_time: float = 0.0
var current_season_length: float = 0.0
var current_season_time: float = 0.0
var particle_system: GPUParticles3D

func set_season(season_index: int, weather_index: int=- 1) -> void:
	#print("Setting season to index:", season_index)
	if seasons.is_empty():
		#print("No seasons available. Skipping season change.")
		return
	current_season_index = season_index
	current_season_length = seasons[season_index].durationInDays * day_duration
	current_season_time = 0.0

	if weather_index != - 1:
		#print("Setting weather to index:", weather_index)
		set_weather(weather_index)
	else:
		#print("Setting random weather for the season.")
		set_random_weather()

	if on_season_change:
		on_season_change.call(seasons[current_season_index])

func set_random_weather() -> void:
	var season: SeasonResource = seasons[current_season_index]
	var total: float = 0.0
	for weather: WeatherOccurrenceResource in season.weathers:
		total += weather.probability_ratio
	var rand: float = randf() * total
	total = 0.0
	var weather_index: int = 0
	for weather: WeatherOccurrenceResource in season.weathers:
		total += weather.probability_ratio
		if rand <= total:
			break
		weather_index += 1
	#print("Setting random weather to index:", weather_index)
	set_weather(weather_index)

func set_weather(weather_index: int) -> void:
	#print("Setting weather to index:", weather_index)

	if seasons.is_empty():
		#print("No seasons available. Skipping weather change.")
		return

	var season: SeasonResource = seasons[current_season_index]
	if season.weathers.is_empty():
		#print("No weathers available for the current season. Skipping weather change.")
		return

	if ambience_day_player:
		remove_child(ambience_day_player)
	if ambience_night_player:
		remove_child(ambience_night_player)

	current_weather_index = weather_index
	next_weather_index = randi() % season.weathers.size()
	var weather: WeatherResource = season.weathers[current_weather_index].weather
	current_weather_length = lerp(weather.minDuration, weather.maxDuration, randf())
	current_weather_time = 0.0

	if weather.ambienceDay and weather.ambienceDay.ambientAudio:
		#print("Instantiating daytime ambience player.")
		ambience_day_player = weather.ambienceDay.ambientAudio.instantiate()
		ambience_day_player.volume_db = linear_to_db(weather.ambienceDay.volume)
		add_child(ambience_day_player)
	else:
		print("No daytime ambience available for the current weather.")

	if weather.ambienceNight and weather.ambienceNight.ambientAudio:
		#print("Instantiating nighttime ambience player.")
		ambience_night_player = weather.ambienceNight.ambientAudio.instantiate()
		ambience_night_player.volume_db = linear_to_db(weather.ambienceNight.volume)
		add_child(ambience_night_player)
	else:
		print("No nighttime ambience available for the current weather.")
	




	if particle_system:
		remove_child(particle_system)
		particle_system = null
	if weather.precipitation and weather.precipitation.particles:
		particle_system = weather.precipitation.particles.instantiate()
		#print(particle_system)
		#print("Particle system instantiated:", particle_system)
		add_child(particle_system)
	#else:
		#print("No precipitation particles available for the current weather.")
	

func _ready() -> void:
	if world_environment == null:
		push_error("WeatherController.world_environment is null! Please assign it.")
	if directional_light == null:
		push_error("WeatherController.directional_light is null! Please assign it.")

	set_season(start_season, start_weather)
	current_season_time += start_time
	time_of_day += start_time


func calculate_sun_color(t_time_of_day: float) -> Color:
	if t_time_of_day < sunrise_start or t_time_of_day > sunset_end:
		return night_color
	elif t_time_of_day < sunrise_peak:
		return sunrise_sunset_color.lerp(midday_color, inverse_lerp(sunrise_start, sunrise_peak, t_time_of_day))
	elif t_time_of_day < sunset_start:
		return midday_color
	else:
		return midday_color.lerp(sunrise_sunset_color, inverse_lerp(sunset_start, sunset_end, t_time_of_day))
		
func _process(delta: float) -> void:
	if world_environment == null:
		#print("World environment is null")
		return

	if seasons.is_empty():
		#print("Seasons IS empty")
		return

	time_of_day = fmod(time_of_day + delta * time_speed_multiplier, day_duration)
	current_weather_time += delta * time_speed_multiplier
	current_season_time += delta * time_speed_multiplier
	
	if current_weather_time >= current_weather_length:
		#print("Weather duration exceeded. Changing weather.")
		set_weather(next_weather_index)
	
	var season: SeasonResource = seasons[current_season_index]
	var next_season: SeasonResource = seasons[(current_season_index + 1) % seasons.size()]
	if season.weathers.is_empty():
		return
	
	if current_season_time >= current_season_length:
		#print("Season duration exceeded. Changing season.")
		set_season((current_season_index + 1) % seasons.size())

	var season_params: SeasonParams = interpolate_seasons(season, next_season, current_season_time / current_season_length)
	var weather_params: WeatherParams = interpolate_weathers(season.weathers[current_weather_index].weather, season.weathers[next_weather_index].weather, current_weather_time / current_weather_length)

	var t_time_of_day: float = time_of_day / day_duration
	t_time_of_day = clamp(1.0 - season_params.dayNightCycleCurve.sample(t_time_of_day), 0.0, 1.0)

	#emit_signal("time_of_day_changed", t_time_of_day, season_params)
	#emit_signal("weather_changed", weather_params, season_params)
	
	# Change sun Color based on time of day 
	if directional_light:
		var t_sun_angle : float = time_of_day / day_duration
		directional_light.global_rotation = Vector3(t_sun_angle * 2.0 * PI + PI * 0.5, 0.0, 0.0)
		directional_light.light_energy = 1.0 - t_time_of_day
		
		# Set the sun color based on time of day
		var sun_color = calculate_sun_color(t_sun_angle)
		directional_light.light_color = sun_color
		
		# Adjust sky and ambient light based on sun color
		world_environment.environment.ambient_light_color = sun_color
		world_environment.environment.ambient_light_sky_contribution = t_time_of_day
		world_environment.environment.background_energy_multiplier = 1.0 - (t_time_of_day * 0.9)

	#if directional_light:
		#var t_sun_angle : float = time_of_day / day_duration
		#directional_light.global_rotation = Vector3(t_sun_angle * 2.0 * PI + PI * 0.5, 0.0, 0.0)
		#directional_light.light_energy = 1.0 - t_time_of_day
		
	#world_environment.environment.ambient_light_sky_contribution = t_time_of_day
	#world_environment.environment.background_energy_multiplier = 1.0 - ( t_time_of_day * 0.9)

	
	var day_threshold: float = 0.3
	var night_threshold: float = 0.7

	var day_volume: float = clamp(1.0 - (t_time_of_day - day_threshold) / (night_threshold - day_threshold), 0.0, 1.0)
	var night_volume: float = clamp((t_time_of_day - day_threshold) / (night_threshold - day_threshold), 0.0, 1.0)

	#print("day_volume: ", day_volume)
	#print("night_volume: ", night_volume)

	if ambience_day_player:
		if not ambience_day_player.playing and day_volume > 0.0:
			#print("Playing Daytime Ambience")
			ambience_day_player.play()
		#elif ambience_day_player.playing: 
			#print("Ambience Day player volume is: ", ambience_day_player.volume_db)
		ambience_day_player.volume_db = linear_to_db(day_volume)
	#else:
		#print("No daytime ambience player available.")
		
	if ambience_night_player:
		if not ambience_night_player.playing and night_volume > 0.0:
			#print("Playing NightTime Ambience")
			ambience_night_player.play()
		#elif ambience_night_player.playing: 
			#print("Ambience Night player volume is: ", ambience_night_player.volume_db)
		ambience_night_player.volume_db = linear_to_db(night_volume)
	#else:
		#print("No nighttime ambience player available.")
		
	var skyColourDaytime : SkyColourParams = season_params.skyColourDaytime
	var skyColourNight : SkyColourParams = season_params.skyColourNight
	var skyColour : Color = skyColourDaytime.skyColour.lerp(skyColourNight.skyColour, t_time_of_day)
	var horizonColour : Color = skyColourDaytime.horizonColour.lerp(skyColourNight.horizonColour, t_time_of_day)
	var groundColour : Color = skyColourDaytime.groundColour.lerp(skyColourNight.groundColour, t_time_of_day)
	var cloudBrightness : float = lerp(skyColourDaytime.cloudBrightness, skyColourNight.cloudBrightness, t_time_of_day)
	var cloudInnerColour : Color = weather_params.cloudInnerColour * cloudBrightness
	var cloudOuterColour : Color = weather_params.cloudOuterColour * cloudBrightness

	var sky_material: Material = world_environment.environment.sky.sky_material
	sky_material.set_shader_parameter("smallCloudCover", weather_params.smallCloudCover)
	sky_material.set_shader_parameter("largeCloudCover", weather_params.largeCloudCover)
	sky_material.set_shader_parameter("cloudSpeed", weather_params.cloudSpeed)
	sky_material.set_shader_parameter("cloud_shape_change_speed", weather_params.cloudSpeed)
	sky_material.set_shader_parameter("cloudInnerColour", cloudInnerColour)
	sky_material.set_shader_parameter("cloudOuterColour", cloudOuterColour)
	sky_material.set_shader_parameter("sky_top_color", skyColour)
	sky_material.set_shader_parameter("sky_horizon_color", horizonColour)
	sky_material.set_shader_parameter("ground_horizon_color", horizonColour)
	sky_material.set_shader_parameter("ground_bottom_color", groundColour)
	
	world_environment.environment.volumetric_fog_enabled = true
	world_environment.environment.volumetric_fog_density = weather_params.fogDensity

	if particle_system:
		particle_system.amount_ratio = weather_params.particleAmountRatio
		particle_system.transparency = sqrt(sqrt(sqrt(t_time_of_day))) # TODO: Do something smart (this is just silly)
		particle_system.global_position = get_viewport().get_camera_3d().global_position + Vector3.UP * 10.0
	
	emit_signal("weather_changed", weather_params, season_params)
	emit_signal("time_of_day_changed", t_time_of_day, season_params)




func interpolate_seasons(season_a: SeasonResource, season_b: SeasonResource, t: float) -> SeasonParams:
	var season_params : SeasonParams = SeasonParams.new()
	
	# Initialize skyColourDaytime and skyColourNight properties
	season_params.skyColourDaytime = SkyColourParams.new()
	season_params.skyColourNight = SkyColourParams.new()
#
	##print("Season A - skyColourDaytime:", season_a.skyColourDaytime)
#
	##print("Season B - skyColourDaytime:", season_b.skyColourDaytime)
	##print("Season A - skyColourNight:", season_a.skyColourNight)
	##print("Season B - skyColourNight:", season_b.skyColourNight)
	##print("Season A - id:", season_a.seasonId)
	##print("Season B - id:", season_b.seasonId)
	
	season_params.skyColourDaytime.skyColour = season_a.skyColourDaytime.skyColour.lerp(season_b.skyColourDaytime.skyColour, t)
	season_params.skyColourDaytime.horizonColour = season_a.skyColourDaytime.horizonColour.lerp(season_b.skyColourDaytime.horizonColour, t)
	season_params.skyColourDaytime.groundColour = season_a.skyColourDaytime.groundColour.lerp(season_b.skyColourDaytime.groundColour, t)
	season_params.skyColourDaytime.cloudBrightness = lerp(season_a.skyColourDaytime.cloudBrightness, season_b.skyColourDaytime.cloudBrightness, t)
	season_params.skyColourNight.skyColour = season_a.skyColourNight.skyColour.lerp(season_b.skyColourNight.skyColour, t)
	season_params.skyColourNight.horizonColour = season_a.skyColourNight.horizonColour.lerp(season_b.skyColourNight.horizonColour, t)
	season_params.skyColourNight.groundColour = season_a.skyColourNight.groundColour.lerp(season_b.skyColourNight.groundColour, t)
	season_params.skyColourNight.cloudBrightness = lerp(season_a.skyColourNight.cloudBrightness, season_b.skyColourNight.cloudBrightness, t)
	season_params.durationInDays = lerp(season_a.durationInDays, season_b.durationInDays, t)
	season_params.dayNightCycleCurve = season_a.dayNightCycleCurve # TODO: Interpolate curves?
	return season_params

func interpolate_weathers(weather_a: WeatherResource, weather_b: WeatherResource, t: float) -> WeatherParams:
	var weather_params: WeatherParams = WeatherParams.new()
	weather_params.fogDensity = lerp(weather_a.fogDensity, weather_b.fogDensity, t)
	weather_params.cloudSpeed = lerp(weather_a.cloudSpeed, weather_b.cloudSpeed, t)
	weather_params.smallCloudCover = lerp(weather_a.smallCloudCover, weather_b.smallCloudCover, t)
	weather_params.largeCloudCover = lerp(weather_a.largeCloudCover, weather_b.largeCloudCover, t)
	weather_params.cloudInnerColour = weather_a.cloudInnerColour.lerp(weather_b.cloudInnerColour, t)
	weather_params.cloudOuterColour = weather_a.cloudOuterColour.lerp(weather_b.cloudOuterColour, t)
	weather_params.cloudSpeed = lerp(weather_a.cloudSpeed, weather_b.cloudSpeed, t)
	weather_params.particleAmountRatio = lerp(
		weather_a.precipitation.amountRatio if weather_a.precipitation else 0.0,
		weather_b.precipitation.amountRatio if weather_b.precipitation else 0.0,
		t
	)
	return weather_params
