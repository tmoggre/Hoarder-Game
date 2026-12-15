extends GutTest

var catalog: ItemCatalog
var grid: Inventory
var target: PlayerInventory


func before_each() -> void:
	catalog = ItemFixtures.catalog()
	grid = Inventory.new(catalog, 9)
	target = PlayerInventory.new(catalog)


## Pattern from a 3x3 list of "" or [item_id, count].
func _recipe(cells: Array, shaped: bool, output: StringName = &"sword", count: int = 1) -> Recipe:
	var recipe := Recipe.new()
	recipe.shaped = shaped
	for c: Variant in cells:
		recipe.pattern.append({} if c is String else Recipe.cell(c[0], c[1]))
	recipe.output_id = output
	recipe.output_count = count
	return recipe


func _put(index: int, item_id: StringName, count: int) -> void:
	grid.set_stack(index, ItemStack.new(item_id, count))


## 2x2: wood wood / iron stone, written in the top-left corner of the recipe.
func _square() -> Recipe:
	return _recipe([[&"wood", 1], [&"wood", 1], "", [&"iron", 1], [&"stone", 1], "", "", "", ""], true)


func test_shaped_2x2_matches_in_every_corner() -> void:
	var recipe: Recipe = _square()
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		grid.clear()
		var top_left: int = corner.y * 3 + corner.x
		_put(top_left, &"wood", 1)
		_put(top_left + 1, &"wood", 1)
		_put(top_left + 3, &"iron", 1)
		_put(top_left + 4, &"stone", 1)
		assert_true(Crafting.matches(recipe, grid), "corner %s" % corner)


func test_shaped_wrong_layout_fails() -> void:
	_put(0, &"wood", 1)
	_put(1, &"iron", 1)
	_put(3, &"wood", 1)
	_put(4, &"stone", 1)
	assert_false(Crafting.matches(_square(), grid))


func test_shaped_hole_must_stay_empty() -> void:
	var recipe: Recipe = _recipe([[&"wood", 1], "", [&"wood", 1], "", "", "", "", "", ""], true)
	_put(0, &"wood", 1)
	_put(2, &"wood", 1)
	assert_true(Crafting.matches(recipe, grid))
	_put(1, &"stone", 1)
	assert_false(Crafting.matches(recipe, grid))


func test_five_iron_in_one_cell() -> void:
	var recipe: Recipe = _recipe(["", "", "", "", [&"iron", 5], "", "", "", ""], true, &"helmet")
	_put(2, &"iron", 4)
	assert_false(Crafting.matches(recipe, grid), "4 is not enough")
	_put(2, &"iron", 7)
	assert_true(Crafting.matches(recipe, grid))
	assert_true(Crafting.craft_into(recipe, grid, target))
	assert_eq(grid.stack_at(2).count, 2, "7 - 5 leaves 2")
	assert_eq(target.count_of(&"helmet"), 1)
	assert_false(Crafting.matches(recipe, grid))


func test_crafting_removes_exact_counts_per_cell() -> void:
	var recipe: Recipe = _recipe([[&"wood", 2], [&"stone", 3], "", "", "", "", "", "", ""], true)
	_put(3, &"wood", 10)
	_put(4, &"stone", 3)
	assert_true(Crafting.consume(recipe, grid))
	assert_eq(grid.stack_at(3).count, 8)
	assert_null(grid.stack_at(4))


func test_shapeless_any_position() -> void:
	var recipe: Recipe = _recipe([[&"wood", 1], [&"stone", 2], "", "", "", "", "", "", ""], false, &"arrow", 20)
	_put(8, &"wood", 1)
	_put(0, &"stone", 2)
	assert_true(Crafting.matches(recipe, grid))
	grid.clear()
	_put(4, &"stone", 5)
	_put(6, &"wood", 3)
	assert_true(Crafting.matches(recipe, grid))
	assert_true(Crafting.craft_into(recipe, grid, target))
	assert_eq(grid.stack_at(4).count, 3)
	assert_eq(grid.stack_at(6).count, 2)
	assert_eq(target.ammo.count_of(&"arrow"), 20)


func test_shapeless_needs_enough_per_cell() -> void:
	var recipe: Recipe = _recipe([[&"wood", 3], [&"wood", 1], "", "", "", "", "", "", ""], false)
	_put(0, &"wood", 2)
	_put(1, &"wood", 2)
	assert_false(Crafting.matches(recipe, grid), "neither cell has 3")
	_put(1, &"wood", 3)
	assert_true(Crafting.matches(recipe, grid))
	Crafting.consume(recipe, grid)
	assert_eq(grid.stack_at(0).count, 1, "the small requirement uses the smaller stack")
	assert_null(grid.stack_at(1))


func test_stray_item_blocks_match() -> void:
	var shapeless: Recipe = _recipe([[&"wood", 1], [&"stone", 1], "", "", "", "", "", "", ""], false)
	var shaped: Recipe = _square()
	_put(0, &"wood", 1)
	_put(1, &"stone", 1)
	_put(8, &"iron", 1)
	assert_false(Crafting.matches(shapeless, grid))
	grid.clear()
	_put(0, &"wood", 1)
	_put(1, &"wood", 1)
	_put(3, &"iron", 1)
	_put(4, &"stone", 1)
	_put(8, &"stone", 1)
	assert_false(Crafting.matches(shaped, grid))


func test_missing_ingredient_fails() -> void:
	_put(0, &"wood", 1)
	assert_false(Crafting.matches(_recipe([[&"wood", 1], [&"stone", 1], "", "", "", "", "", "", ""], false), grid))
	assert_false(Crafting.consume(_square(), grid))
	assert_eq(grid.stack_at(0).count, 1, "a failed craft changes nothing")


func test_find_match_picks_matching_recipe() -> void:
	var a: Recipe = _recipe([[&"stone", 1], "", "", "", "", "", "", "", ""], true, &"wood")
	var b: Recipe = _square()
	var recipes: Array[Recipe] = [a, b]
	assert_null(Crafting.find_match(recipes, grid), "empty grid")
	_put(4, &"stone", 1)
	assert_eq(Crafting.find_match(recipes, grid), a)
	grid.clear()
	_put(0, &"wood", 1)
	_put(1, &"wood", 1)
	_put(3, &"iron", 1)
	_put(4, &"stone", 1)
	assert_eq(Crafting.find_match(recipes, grid), b)


func test_craft_max_repeats_while_it_matches() -> void:
	var recipe: Recipe = _recipe([[&"iron", 5], "", "", "", "", "", "", "", ""], true, &"stone", 2)
	_put(0, &"iron", 23)
	assert_eq(Crafting.craft_max(recipe, grid, target), 4)
	assert_eq(grid.stack_at(0).count, 3)
	assert_eq(target.count_of(&"stone"), 8)


func test_craft_max_stops_when_output_does_not_fit() -> void:
	var recipe: Recipe = _recipe([[&"iron", 1], "", "", "", "", "", "", "", ""], true, &"sword")
	_put(0, &"iron", 50)
	target.add(&"wood", 99 * 36 - 99 * 3)  # leaves 3 empty slots
	assert_eq(Crafting.craft_max(recipe, grid, target), 3)
	assert_eq(grid.stack_at(0).count, 47)
	assert_false(Crafting.craft_into(recipe, grid, target))
