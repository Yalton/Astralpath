extends Node3D
class_name QuestUpdater

@export var quest_to_update : Quest
enum UpdateType {Start, Complete, Fail, ChangeCounter}
@export var update_type: UpdateType
## Amount by which the quest counter changes. Can be positive or negative.
@export var counter_change: int = 0

var has_been_triggered : bool = false #Used to avoid double-triggering.


func _ready() -> void:
	#add_to_group("save_object_state")
	pass


# Called when the node enters the scene tree for the first time.
func update_quest():
	match update_type:
		UpdateType.Start:
			QuestManager.start_quest(quest_to_update)
		UpdateType.Complete:
			quest_to_update.update()
			QuestManager.complete_quest(quest_to_update)
		UpdateType.Fail:
			print("Failing quest ", quest_to_update)
			QuestManager.fail_quest(quest_to_update)
		UpdateType.ChangeCounter:
			if has_been_triggered:
				return
			if !QuestManager.is_quest_active(quest_to_update):
				QuestManager.start_quest(quest_to_update)
			QuestManager.change_quest_counter(quest_to_update, counter_change)
			has_been_triggered = true


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("Player"):
		update_quest()


func _on_pickup_component_was_interacted_with(_interaction_text: Variant, _input_map_action: Variant) -> void:
	update_quest()


func set_state():
	pass
	
func save() -> Dictionary:
	var state_dict = {
		"node_path" : self.get_path(),
		"has_been_triggered" : has_been_triggered,
		"pos_x" : position.x,
		"pos_y" : position.y,
		"pos_z" : position.z,
		"rot_x" : rotation.x,
		"rot_y" : rotation.y,
		"rot_z" : rotation.z,
		
	}
	return state_dict
