extends GutTest
## Crafting at stations from the carried inventory and base storage, and the recipe index.

var catalog: ItemCatalog
var plank_recipe: Recipe
var sword_recipe: Recipe


func before_each() -> void:
	catalog = BaseFixtures.catalog()
	plank_recipe = BaseFixtures.recipe(&"plank", &"plank", 4, &"", {&"wood": 1})
	sword_recipe = BaseFixtures.recipe(&"sword", &"sword", 1, &"forge", {&"iron": 3, &"plank": 2})


func test_crafts_from_carried_and_storage_together() -> void:
	var pinv := PlayerInventory.new(catalog)
	var storage := BaseStorage.new(catalog, 1, 9)
	pinv.add(&"iron", 1)
	storage.add(&"iron", 5)
	storage.add(&"plank", 2)
	var sources: Array[Inventory] = pinv.sections()
	sources.append_array(storage.containers)
	assert_eq(StationCrafting.max_crafts(sword_recipe, sources), 1)
	assert_true(StationCrafting.craft(sword_recipe, sources, pinv.pickup_order(&"sword")))
	assert_eq(pinv.count_of(&"sword"), 1)
	assert_eq(pinv.count_of(&"iron"), 0)
	assert_eq(storage.count_of(&"iron"), 3)
	assert_eq(storage.count_of(&"plank"), 0)


func test_missing_ingredients_take_nothing() -> void:
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"iron", 3)
	pinv.add(&"plank", 1)
	assert_false(StationCrafting.craft(sword_recipe, pinv.sections(), pinv.pickup_order(&"sword")))
	assert_eq(pinv.count_of(&"iron"), 3)
	assert_eq(pinv.count_of(&"plank"), 1)


func test_no_room_for_the_output_takes_nothing() -> void:
	var source := Inventory.new(catalog, 2)
	source.add(&"iron", 3)
	source.add(&"plank", 2)
	var full := Inventory.new(catalog, 1)
	full.add(&"gem", 1)
	var targets: Array[Inventory] = [full]
	var sources: Array[Inventory] = [source]
	assert_false(StationCrafting.craft(sword_recipe, sources, targets))
	assert_eq(source.count_of(&"iron"), 3)


func test_craft_several_times() -> void:
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 5)
	assert_true(StationCrafting.craft(plank_recipe, pinv.sections(), pinv.pickup_order(&"plank"), 5))
	assert_eq(pinv.count_of(&"plank"), 20)
	assert_false(StationCrafting.craft(plank_recipe, pinv.sections(), pinv.pickup_order(&"plank"), 1))


func test_recipe_index_how_to_make_used_in_search_and_depth() -> void:
	var index := RecipeIndex.new(catalog, [plank_recipe, sword_recipe])
	assert_eq(index.recipes_for(&"sword"), [sword_recipe])
	assert_eq(index.uses_of(&"plank"), [sword_recipe])
	assert_eq(index.uses_of(&"wood"), [plank_recipe])
	assert_true(index.search("PLA").has(&"plank"))
	assert_false(index.search("pla").has(&"wood"))
	assert_eq(index.search("").size(), catalog.ids().size())
	assert_eq(index.depth(&"wood"), 0)
	assert_eq(index.depth(&"plank"), 1)
	assert_eq(index.depth(&"sword"), 2)


func test_unobtainable_follows_recipe_chains() -> void:
	var index := RecipeIndex.new(catalog, [plank_recipe, sword_recipe])
	var sources: Dictionary[StringName, bool] = {&"wood": true, &"iron": true}
	assert_eq(index.unobtainable(sources), [])
	sources.erase(&"wood")
	var missing: Array[StringName] = index.unobtainable(sources)
	assert_true(missing.has(&"wood"))
	assert_true(missing.has(&"sword"), "the sword needs planks from wood")
