extends Node

class_name TerrainWeatherHandler

@export var weather_controller: WeatherController
@export var terrain_node: Node3D

func _ready() -> void:
	weather_controller.on_season_change = on_season_change

func _process(_delta : float) -> void:
	pass

func on_season_change(season : SeasonResource) -> void:
	var ground_colour : Color = Color(0.314, 0.412, 0.011)
	if season.seasonId == "winter":
		ground_colour = Color(0.9, 0.9, 0.9)
	var node : Node = terrain_node.find_child("Sphere")
	if node is MeshInstance3D:
		var material : Material = node.mesh.surface_get_material(0)
		if material is StandardMaterial3D:
			material.albedo_color = ground_colour
