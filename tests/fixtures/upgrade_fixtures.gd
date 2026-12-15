class_name UpgradeFixtures
extends RefCounted
## Builds small upgrade catalogs for tests, so tests do not depend on content in res://data/upgrades/.

const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT


static func upgrade(id: StringName, stat: StringName, kind: StatModifier.Kind, per_level: float,
		costs: Array[UpgradeCost], max_level: int = -1) -> UpgradeData:
	var data := UpgradeData.new()
	data.id = id
	data.display_name = String(id).capitalize()
	data.stat = stat
	data.kind = kind
	data.value_per_level = per_level
	data.costs = costs
	data.max_level = costs.size() if max_level < 0 else max_level
	return data


static func mats(item_id: StringName, count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = [UpgradeCost.material(item_id, count)]
	return result


## Uses the item ids of ItemFixtures.catalog():
## - melee: +10% melee_damage per level, 3 levels: 100 money / 5 iron / 50 money + 2 stone.
## - armor: +1 defense per level, 2 levels: 10 money each.
## - stamina: +10 max_stamina per level, 2 levels: 3 wood + 2 wood (same id twice) / 20 money.
static func catalog() -> UpgradeCatalog:
	var result := UpgradeCatalog.new()
	var melee_costs: Array[UpgradeCost] = [
		UpgradeCost.create(100), UpgradeCost.create(0, mats(&"iron", 5)), UpgradeCost.create(50, mats(&"stone", 2)),
	]
	result.register(upgrade(&"melee", &"melee_damage", PERCENT, 0.1, melee_costs))
	var armor_costs: Array[UpgradeCost] = [UpgradeCost.create(10), UpgradeCost.create(10)]
	var armor: UpgradeData = upgrade(&"armor", &"defense", FLAT, 1.0, armor_costs)
	armor.sort_order = 1
	result.register(armor)
	var twice: Array[Dictionary] = [UpgradeCost.material(&"wood", 3), UpgradeCost.material(&"wood", 2)]
	var stamina_costs: Array[UpgradeCost] = [UpgradeCost.create(0, twice), UpgradeCost.create(20)]
	var stamina: UpgradeData = upgrade(&"stamina", &"max_stamina", FLAT, 10.0, stamina_costs)
	stamina.sort_order = 2
	result.register(stamina)
	return result
