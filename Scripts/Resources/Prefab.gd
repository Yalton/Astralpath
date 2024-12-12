extends Resource
class_name Prefab 

@export var id : int 
@export var name : String 
@export var category: String
@export var tags: Array[String]
@export_file("*.tscn") var prefab_scene : String 
