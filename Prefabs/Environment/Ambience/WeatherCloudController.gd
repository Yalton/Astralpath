extends Node

class_name WeatherCloudsBridge

@export var weather_controller: WeatherController
@export var clouds_controller: CloudsController

func _ready():
	if weather_controller:
		weather_controller.connect("weather_changed", _on_weather_changed)
		weather_controller.connect("time_of_day_changed", _on_time_of_day_changed)
	else:
		push_error("WeatherCloudsBridge: WeatherController not assigned!")

	if not clouds_controller:
		push_error("WeatherCloudsBridge: CloudsController not assigned!")

func _on_weather_changed(weather_params, season_params):
	if clouds_controller:
		# Update cloud parameters based on weather
		clouds_controller.cloudsCutoff = weather_params.largeCloudCover
		clouds_controller.windDirection = weather_params.cloudSpeed * Vector2(1, 0)  # Assuming wind direction is always along X-axis
		clouds_controller.windSpeed = weather_params.cloudSpeed
		
		# You might want to map these parameters differently based on your specific needs
		clouds_controller.baseNoiseScale = lerp(1.0, 2.5, weather_params.smallCloudCover)
		clouds_controller.detailNoiseScale = lerp(4.0, 8.0, weather_params.smallCloudCover)
		
		# Update colors
		clouds_controller.sunColorDefault = weather_params.cloudInnerColour
		clouds_controller.fogColorDefault = weather_params.cloudOuterColour

func _on_time_of_day_changed(t_time_of_day, season_params):
	if clouds_controller:
		# Adjust cloud parameters based on time of day
		var day_night_factor = 1.0 - t_time_of_day  # 1 for day, 0 for night
		
		clouds_controller.cloudsFloor = lerp(50.0, 200.0, day_night_factor)
		clouds_controller.cloudsCeiling = lerp(1500.0, 3000.0, day_night_factor)
		
		# Adjust ambient light based on time of day
		var ambient_color = season_params.skyColourDaytime.groundColour.lerp(season_params.skyColourNight.groundColour, t_time_of_day)
		clouds_controller.ambientColorDefault = ambient_color

	# Make sure to call UpdateGlobalVariables to apply changes
	clouds_controller.UpdateGlobalVariables()
