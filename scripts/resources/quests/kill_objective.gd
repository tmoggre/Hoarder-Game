class_name KillObjective
extends QuestObjective
## Kill `count` enemies whose EnemyData id is in `enemy_ids` (counted from Events.enemy_killed
## after the quest is accepted). List every tier that should count, for example brute_t1 and brute_t2.

@export var enemy_ids: Array[StringName] = []
## Shown in the quest log, for example "Brutes".
@export var target_name: String = ""


static func create(p_enemy_ids: Array[StringName], p_count: int, p_target_name: String) -> KillObjective:
	var objective := KillObjective.new()
	objective.enemy_ids = p_enemy_ids
	objective.count = p_count
	objective.target_name = p_target_name
	return objective


func matches(enemy_id: StringName) -> bool:
	return enemy_id in enemy_ids


func describe(_catalog: ItemCatalog) -> String:
	return "Defeat %s" % (target_name if target_name != "" else ", ".join(enemy_ids))


func counts_kills() -> bool:
	return true
