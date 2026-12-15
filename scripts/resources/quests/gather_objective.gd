class_name GatherObjective
extends QuestObjective
## Have `count` of `item_id` when turning the quest in. The items are taken on turn-in.

@export var item_id: StringName = &""


static func create(p_item_id: StringName, p_count: int) -> GatherObjective:
	var objective := GatherObjective.new()
	objective.item_id = p_item_id
	objective.count = p_count
	return objective


func describe(catalog: ItemCatalog) -> String:
	var item: ItemData = catalog.get_item(item_id) if catalog != null else null
	return "Bring %s" % (item.display_name if item != null else String(item_id))
