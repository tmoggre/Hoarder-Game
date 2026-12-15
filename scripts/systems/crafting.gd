class_name Crafting
extends RefCounted
## Recipe matching and crafting on a 3x3 grid (an Inventory with 9 slots, row order).
##
## Shaped: empty rows and columns are trimmed from the recipe and the grid, the sizes must be
## equal, and each grid cell must hold the same item as the recipe cell, with at least its count.
## Shapeless: every recipe ingredient must be covered by its own grid cell (same item, enough
## count), and the grid may hold nothing else.
## Crafting removes exactly the required count from each matched cell.

const GRID: int = Recipe.GRID_SIZE


## Which grid cells a recipe uses: {grid_index: count_to_remove}. Empty if it does not match.
static func match_recipe(recipe: Recipe, grid: Inventory) -> Dictionary[int, int]:
	if recipe.shaped:
		return _match_shaped(recipe, grid)
	return _match_shapeless(recipe, grid)


static func matches(recipe: Recipe, grid: Inventory) -> bool:
	return not match_recipe(recipe, grid).is_empty()


## The first recipe that matches the grid, or null.
static func find_match(recipes: Array[Recipe], grid: Inventory) -> Recipe:
	if grid.is_empty():
		return null
	for recipe: Recipe in recipes:
		if matches(recipe, grid):
			return recipe
	return null


## Crafts once: removes the inputs from the grid. Returns false (and changes nothing) if the
## recipe does not match. The caller places the output.
static func consume(recipe: Recipe, grid: Inventory) -> bool:
	var used: Dictionary[int, int] = match_recipe(recipe, grid)
	if used.is_empty():
		return false
	for index: int in used:
		grid.take(index, used[index])
	return true


## Crafts once and adds the output to `target`, if the output fits. Returns true on success.
static func craft_into(recipe: Recipe, grid: Inventory, target: PlayerInventory) -> bool:
	if target.space_for(recipe.output_id) < recipe.output_count:
		return false
	if not consume(recipe, grid):
		return false
	target.add(recipe.output_id, recipe.output_count)
	return true


## Crafts repeatedly while the recipe still matches and the output fits. Returns the craft count.
static func craft_max(recipe: Recipe, grid: Inventory, target: PlayerInventory) -> int:
	var crafted: int = 0
	while craft_into(recipe, grid, target):
		crafted += 1
	return crafted


static func _match_shaped(recipe: Recipe, grid: Inventory) -> Dictionary[int, int]:
	var none: Dictionary[int, int] = {}
	var recipe_filled: Array[bool] = []
	for i: int in GRID * GRID:
		recipe_filled.append(i < recipe.pattern.size() and Recipe.is_cell_filled(recipe.pattern[i]))
	var grid_filled: Array[bool] = []
	for i: int in GRID * GRID:
		grid_filled.append(i < grid.size() and not grid.is_empty_slot(i))
	var r_box: Rect2i = _bounds(recipe_filled)
	var g_box: Rect2i = _bounds(grid_filled)
	if r_box.size == Vector2i.ZERO or r_box.size != g_box.size:
		return none
	var used: Dictionary[int, int] = {}
	for y: int in r_box.size.y:
		for x: int in r_box.size.x:
			var r_index: int = (r_box.position.y + y) * GRID + r_box.position.x + x
			var g_index: int = (g_box.position.y + y) * GRID + g_box.position.x + x
			var stack: ItemStack = grid.stack_at(g_index)
			if not recipe_filled[r_index]:
				if stack != null:
					return none
				continue
			var cell: Dictionary = recipe.pattern[r_index]
			var need: int = int(cell["count"])
			if stack == null or stack.item_id != StringName(cell["item_id"]) or stack.count < need:
				return none
			used[g_index] = need
	return used


static func _match_shapeless(recipe: Recipe, grid: Inventory) -> Dictionary[int, int]:
	var none: Dictionary[int, int] = {}
	var needs: Array[Dictionary] = recipe.ingredients()
	var filled: Array[int] = []
	for i: int in mini(grid.size(), GRID * GRID):
		if not grid.is_empty_slot(i):
			filled.append(i)
	if needs.is_empty() or filled.size() != needs.size():
		return none
	# Per item: pair the largest requirement with the largest stack. If that fails, nothing works.
	var item_ids: Dictionary[StringName, bool] = {}
	for cell: Dictionary in needs:
		item_ids[StringName(cell["item_id"])] = true
	var used: Dictionary[int, int] = {}
	for item_id: StringName in item_ids:
		var counts: Array[int] = []
		for cell: Dictionary in needs:
			if StringName(cell["item_id"]) == item_id:
				counts.append(int(cell["count"]))
		var cells: Array[int] = []
		for i: int in filled:
			if grid.stack_at(i).item_id == item_id:
				cells.append(i)
		if cells.size() != counts.size():
			return none
		counts.sort()
		counts.reverse()
		cells.sort_custom(func(a: int, b: int) -> bool: return grid.stack_at(a).count > grid.stack_at(b).count)
		for k: int in counts.size():
			if grid.stack_at(cells[k]).count < counts[k]:
				return none
			used[cells[k]] = counts[k]
	return used


## Bounding box (in cells) of the filled cells of a 3x3 grid.
static func _bounds(filled: Array[bool]) -> Rect2i:
	var min_x: int = GRID
	var min_y: int = GRID
	var max_x: int = -1
	var max_y: int = -1
	for i: int in filled.size():
		if not filled[i]:
			continue
		@warning_ignore("integer_division")
		var y: int = i / GRID
		var x: int = i % GRID
		min_x = mini(min_x, x)
		min_y = mini(min_y, y)
		max_x = maxi(max_x, x)
		max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
