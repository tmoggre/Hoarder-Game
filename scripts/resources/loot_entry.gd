class_name LootEntry
extends Resource
## One possible drop in a LootTable.

@export var item_id: StringName = &""
## Relative chance among the table's entries. Ignored for guaranteed drops.
@export var weight: float = 1.0
@export var min_count: int = 1
@export var max_count: int = 1


static func create(p_item_id: StringName, p_weight: float, p_min: int, p_max: int) -> LootEntry:
	var entry := LootEntry.new()
	entry.item_id = p_item_id
	entry.weight = p_weight
	entry.min_count = p_min
	entry.max_count = p_max
	return entry
