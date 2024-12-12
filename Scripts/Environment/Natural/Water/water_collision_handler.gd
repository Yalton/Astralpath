extends Area3D

#@onready var water_area: Area3D = $WaterArea
@onready var water_mesh: MeshInstance3D = $"../Water"

func _ready():
	pass

func _on_body_entered(body):
	print("Area has body entering")
	var water_surface_y = water_mesh.global_position.y
	if body.has_signal("on_water_enter"):
		body.on_water_enter.emit(water_surface_y)
		print("Emitted on_water_enter signal for ", body.name)

	else: 
		print(body, " Lacks on_water_enter")

func _on_body_exited(body):
	print("Area has body exiting")
	if body.has_signal("on_water_exit"):
		body.on_water_exit.emit()
	else: 
		print(body, " Lacks on_water_exit")

func get_water_height(world_position: Vector3) -> float:
	# Implement your water height calculation here
	# This could be a simple flat surface or a more complex wave function
	return water_mesh.global_position.y
