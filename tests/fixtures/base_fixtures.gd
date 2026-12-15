class_name BaseFixtures
extends RefCounted
## Small catalogs, recipes and base upgrades for the phase 6 tests (no content files).


## ItemFixtures.catalog() with values: wood 2, stone 1, iron 5, arrow 1, sword 100, helmet 50, ring 80,
## plus plank (MATERIAL, 1), gem (VALUABLE, 200).
static func catalog() -> ItemCatalog:
	var result: ItemCatalog = ItemFixtures.catalog()
	var values: Dictionary = {&"wood": 2, &"stone": 1, &"iron": 5, &"arrow": 1, &"bullet": 2, &"sword": 100, &"helmet": 50, &"ring": 80}
	for item_id: StringName in values:
		result.get_item(item_id).base_value = values[item_id]
	var plank: ItemData = ItemFixtures.item(&"plank", ItemData.Category.MATERIAL)
	plank.base_value = 1
	result.register(plank)
	var gem: ItemData = ItemFixtures.item(&"gem", ItemData.Category.VALUABLE)
	gem.base_value = 200
	result.register(gem)
	return result


static func recipe(id: StringName, output: StringName, count: int, station: StringName, ingredients: Dictionary) -> Recipe:
	var result := Recipe.new()
	result.id = id
	result.output_id = output
	result.output_count = count
	result.required_station = station
	result.shaped = false
	var cells: Array[Dictionary] = []
	for item_id: StringName in ingredients:
		cells.append(Recipe.cell(item_id, ingredients[item_id]))
	while cells.size() < 9:
		cells.append({})
	result.pattern = cells
	return result


static func config(containers: int = 1, slots: int = 4, max_containers: int = 3) -> BaseConfig:
	var result := BaseConfig.new()
	result.start_containers = containers
	result.start_slots_per_container = slots
	result.max_containers = max_containers
	return result


## storage (+2 slots for 10 money, +3 slots for 5 iron), chests (+1 chest for 3 wood and 20 money),
## forge (unlocks forge for 2 stone).
static func tracks() -> Array[BaseUpgradeData]:
	var storage := BaseUpgradeData.new()
	storage.id = &"storage"
	storage.levels = [
		BaseUpgradeLevel.create(UpgradeCost.create(10), 2),
		BaseUpgradeLevel.create(UpgradeCost.create(0, [UpgradeCost.material(&"iron", 5)]), 3),
	]
	var chests := BaseUpgradeData.new()
	chests.id = &"chests"
	chests.levels = [
		BaseUpgradeLevel.create(UpgradeCost.create(20, [UpgradeCost.material(&"wood", 3)]), 0, 1),
		BaseUpgradeLevel.create(UpgradeCost.create(20), 0, 1),
		BaseUpgradeLevel.create(UpgradeCost.create(20), 0, 1),
	]
	var forge := BaseUpgradeData.new()
	forge.id = &"forge"
	forge.levels = [BaseUpgradeLevel.create(UpgradeCost.create(0, [UpgradeCost.material(&"stone", 2)]), 0, 0, &"forge")]
	return [storage, chests, forge]
