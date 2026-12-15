class_name BaseUpgradeData
extends Resource
## A base upgrade track (docs/BUILD_GUIDE.md phase 6, step 3), bought at the board in the base.
## Content lives in res://data/base_upgrades/*.tres.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var sort_order: int = 0
@export var levels: Array[BaseUpgradeLevel] = []


func max_level() -> int:
	return levels.size()


## The level bought next from `current` (0 = nothing bought), or null when maxed.
func next_level(current: int) -> BaseUpgradeLevel:
	if current < 0 or current >= levels.size():
		return null
	return levels[current]
