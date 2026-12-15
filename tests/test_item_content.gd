extends GutTest
## Checks the content in res://data/ loads and is consistent.


func test_items_load_and_cover_every_category() -> void:
	var catalog: ItemCatalog = ItemDB.catalog
	# Phase 6 asks for around 100 items.
	assert_between(catalog.size(), 90, 150)
	var categories: Dictionary[int, bool] = {}
	for id: StringName in catalog.ids():
		var item: ItemData = catalog.get_item(id)
		categories[item.category] = true
		assert_ne(item.display_name, "", "%s has a name" % id)
		assert_not_null(item.icon, "%s has an icon" % id)
	for category: int in ItemData.Category.values():
		assert_true(categories.has(category), "an item has category %s" % ItemData.Category.keys()[category])


func test_item_modifiers_use_known_stats() -> void:
	for id: StringName in ItemDB.catalog.ids():
		for modifier: StatModifier in ItemDB.get_item(id).modifiers:
			assert_has(Stats.STAT_NAMES, modifier.stat, "%s modifies a known stat" % id)


func test_recipes_reference_known_items() -> void:
	assert_gt(RecipeBook.recipes.size(), 0)
	for recipe: Recipe in RecipeBook.recipes:
		assert_eq(recipe.pattern.size(), 9, "%s has 9 cells" % recipe.id)
		assert_true(ItemDB.has_item(recipe.output_id), "%s output exists" % recipe.id)
		for cell: Dictionary in recipe.ingredients():
			assert_true(ItemDB.has_item(StringName(cell["item_id"])), "%s input %s exists" % [recipe.id, cell["item_id"]])


func test_recipe_book_finds_iron_ingot() -> void:
	var grid := Inventory.new(ItemDB.catalog, 9)
	grid.set_stack(4, ItemStack.new(&"iron_ore", 7))
	var recipe: Recipe = RecipeBook.find_match(grid)
	assert_not_null(recipe)
	assert_eq(recipe.output_id, &"iron_ingot")
