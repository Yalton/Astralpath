extends Node3D


@onready var animater = $AnimationPlayer

# Called when the node enters the scene tree for the first time.
func _ready():
	animater.play("TestBox")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
