extends GutTest
## Phase 6 content: around 100 items and 60 recipes, chains at least 3 levels deep, crafted items
## worth more than their inputs, every recipe input obtainable, stations and base upgrades.


func _recipes() -> Array[Recipe]:
	return RecipeBook.recipes


func test_content_size() -> void:
	assert_between(ItemDB.catalog.ids().size(), 90, 150)
	assert_gte(_recipes().size(), 60)


func test_chains_are_at_least_three_levels_deep() -> void:
	var index: RecipeIndex = RecipeBook.index()
	var deep: Array[StringName] = []
	for item_id: StringName in ItemDB.catalog.ids():
		if index.depth(item_id) >= 3:
			deep.append(item_id)
	assert_gte(deep.size(), 10, "items 3 or more crafting levels deep: %s" % [deep])
	assert_gte(index.depth(&"automaton"), 4)
	assert_gte(index.depth(&"steel_sword"), 3)


func test_every_crafted_item_is_worth_more_than_its_inputs() -> void:
	for recipe: Recipe in _recipes():
		var inputs: int = 0
		var totals: Dictionary[StringName, int] = StationCrafting.ingredient_totals(recipe)
		for item_id: StringName in totals:
			inputs += totals[item_id] * ItemDB.get_item(item_id).base_value
		var output: int = recipe.output_count * ItemDB.get_item(recipe.output_id).base_value
		assert_gt(output, inputs, "%s: output %d > inputs %d" % [recipe.id, output, inputs])


## Every recipe input comes from drops (enemy, chest, forage and fishing loot tables), shops,
## quest rewards or another recipe.
func test_every_recipe_input_is_obtainable() -> void:
	var sources: Dictionary[StringName, bool] = {}
	for file: String in ResourceLoader.list_directory("res://data/loot_tables"):
		var table: LootTable = load("res://data/loot_tables/" + file) as LootTable
		for entry: LootEntry in table.entries + table.guaranteed:
			sources[entry.item_id] = true
	for shop_id: StringName in ShopDB.catalog.ids():
		for stock: ShopStockEntry in (ShopDB.get_shop(shop_id)).stock:
			sources[stock.item_id] = true
	for quest_id: StringName in QuestManager.catalog.ids():
		for stack: ItemStack in QuestManager.get_quest(quest_id).reward_stacks():
			sources[stack.item_id] = true
	assert_eq(RecipeBook.index().unobtainable(sources), [], "items no drop, shop, reward or recipe gives")


func test_recipes_reference_known_items_and_stations() -> void:
	var stations: Array[StringName] = BaseManager.config.start_stations.duplicate()
	for track: BaseUpgradeData in BaseManager.upgrades.tracks():
		for level: BaseUpgradeLevel in track.levels:
			if level.unlock_station != &"":
				stations.append(level.unlock_station)
	var used: Dictionary[StringName, bool] = {}
	for recipe: Recipe in _recipes():
		assert_true(ItemDB.has_item(recipe.output_id), "%s output" % recipe.id)
		for item_id: StringName in StationCrafting.ingredient_totals(recipe):
			assert_true(ItemDB.has_item(item_id), "%s input %s" % [recipe.id, item_id])
		if recipe.required_station != &"":
			assert_true(stations.has(recipe.required_station), "%s: station %s can be built" % [recipe.id, recipe.required_station])
			used[recipe.required_station] = true
	assert_gte(used.size(), 3, "workbench, forge, workshop and more are used")


func test_base_upgrade_content() -> void:
	var tracks: Array[BaseUpgradeData] = BaseManager.upgrades.tracks()
	assert_gte(tracks.size(), 4)
	var adds_slots: bool = false
	var adds_chests: bool = false
	for track: BaseUpgradeData in tracks:
		assert_ne(track.display_name, "")
		assert_gt(track.max_level(), 0)
		for level: BaseUpgradeLevel in track.levels:
			assert_false(level.cost.is_free(), "%s costs something" % track.id)
			for item_id: StringName in level.cost.material_totals():
				assert_true(ItemDB.has_item(item_id), "%s cost item %s" % [track.id, item_id])
			adds_slots = adds_slots or level.storage_slots > 0
			adds_chests = adds_chests or level.containers > 0
	assert_true(adds_slots and adds_chests)
