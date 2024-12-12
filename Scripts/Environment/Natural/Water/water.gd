extends Node3D

@onready var cr = $Simulation/ColorRect
@onready var water = $Water
@onready var sim_tex = $Simulation.get_texture()
@onready var col_tex = $Collision.get_texture()
@onready var water_cam = $Collision/WaterCam

func _ready():
	water.mesh.surface_get_material(0).set_shader_parameter('simulation', sim_tex)
	water.mesh.surface_get_material(0).set_shader_parameter('simulation2', sim_tex)
	
	water_cam.size = scale.x * 10
	print(" water_cam.size ", water_cam.size)
	print(" water_cam.position ", water_cam.position)

func _process(delta):
	pass

#func update_water_cam_position():
	#var parent_global_transform = global_transform
	#var new_cam_transform = parent_global_transform
	#new_cam_transform.origin.y -= 5
	#water_cam.global_transform = new_cam_transform
	#print(water_cam.position)
