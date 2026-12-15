class_name ItemSources
extends RefCounted
## Counting and taking items across several inventories, for costs paid from the carried
## inventory and base storage together. The first inventories are used first.


static func count_of(sources: Array[Inventory], item_id: StringName) -> int:
	var total: int = 0
	for source: Inventory in sources:
		total += source.count_of(item_id)
	return total


static func has_all(sources: Array[Inventory], totals: Dictionary[StringName, int]) -> bool:
	for item_id: StringName in totals:
		if count_of(sources, item_id) < totals[item_id]:
			return false
	return true


## Takes `count` of an item, first inventories first. Takes nothing and returns false if short.
static func take(sources: Array[Inventory], item_id: StringName, count: int) -> bool:
	if count_of(sources, item_id) < count:
		return false
	var left: int = count
	for source: Inventory in sources:
		if left <= 0:
			break
		var taken: int = mini(left, source.count_of(item_id))
		if taken > 0:
			source.remove(item_id, taken)
			left -= taken
	return true


## Takes every listed amount, or nothing at all.
static func take_all(sources: Array[Inventory], totals: Dictionary[StringName, int]) -> bool:
	if not has_all(sources, totals):
		return false
	for item_id: StringName in totals:
		take(sources, item_id, totals[item_id])
	return true


static func space_for(targets: Array[Inventory], item_id: StringName) -> int:
	var space: int = 0
	for target: Inventory in targets:
		space += target.space_for(item_id)
	return space
