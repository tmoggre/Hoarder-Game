class_name QuestObjective
extends Resource
## One goal of a quest. Subclasses: GatherObjective (have N of an item) and KillObjective (kill N enemies).

@export var count: int = 1


## Text for the quest log, for example "Bring Iron Ore".
func describe(_catalog: ItemCatalog) -> String:
	return ""


## True if this objective counts kills (QuestLog stores a counter for it).
func counts_kills() -> bool:
	return false
