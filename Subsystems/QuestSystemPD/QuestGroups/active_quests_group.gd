extends QuestGroup
class_name ActiveQuestsGroup

func update_quest(quest_id: int) -> void:
	var quest: Quest = get_quest_from_id(quest_id)

	quest.update()
