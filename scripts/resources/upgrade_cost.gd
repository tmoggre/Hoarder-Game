class_name UpgradeCost
extends Resource
## The price of one upgrade level (locked decision "Upgrade costs"): money, materials, or both.
## `materials` holds {"item_id": &"iron_ingot", "count": 2} entries. Either part may be empty.

@export var money: int = 0
@export var materials: Array[Dictionary] = []


static func create(p_money: int, p_materials: Array[Dictionary] = []) -> UpgradeCost:
	var cost := UpgradeCost.new()
	cost.money = p_money
	cost.materials = p_materials
	return cost


static func material(item_id: StringName, count: int) -> Dictionary:
	return {"item_id": item_id, "count": count}


## Needed count per item id, with repeated ids added together and empty entries skipped.
func material_totals() -> Dictionary[StringName, int]:
	var totals: Dictionary[StringName, int] = {}
	for entry: Dictionary in materials:
		var item_id: StringName = StringName(entry.get("item_id", &""))
		var count: int = int(entry.get("count", 0))
		if item_id == &"" or count <= 0:
			continue
		totals[item_id] = totals.get(item_id, 0) + count
	return totals


func is_free() -> bool:
	return money <= 0 and material_totals().is_empty()
