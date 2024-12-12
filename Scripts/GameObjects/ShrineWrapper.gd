extends Node3D


@export var ui_component : Control 
@onready var submission_section : Shrine = $SubmissionSection

signal items_purchased_signal(items: Array[InventoryItemPD])
signal artifact_cashed_in(artifact_item: InventoryItemPD)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	ui_component.items_purchased_signal.connect(_on_items_purchased_signal)
	submission_section.artifact_cashed_in.connect(_on_artifact_cashed_in)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_items_purchased_signal(items: Array[InventoryItemPD]): 
	items_purchased_signal.emit(items)

func _on_artifact_cashed_in(artifact_item: InventoryItemPD): 
	artifact_cashed_in.emit(artifact_item)
