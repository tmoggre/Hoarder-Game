class_name Recipe
extends Resource
## A crafting recipe for the 3x3 grid. Content lives in res://data/recipes/*.tres.
##
## `pattern` has 9 cells in row order (top left to bottom right). Each cell is an empty
## Dictionary or {"item_id": &"iron_ore", "count": 5}. A cell needs at least `count` of the item.
## Shaped recipes may sit anywhere in the grid (empty rows and columns are trimmed).
## Shapeless recipes only use the cells' contents, not their positions.

const GRID_SIZE: int = 3

@export var id: StringName = &""
@export var pattern: Array[Dictionary] = []
@export var shaped: bool = true
@export var output_id: StringName = &""
@export var output_count: int = 1
## Crafting station needed (phase 6). Empty means the inventory grid.
@export var required_station: StringName = &""


## The non-empty cells as {"item_id", "count"} dictionaries.
func ingredients() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for cell: Dictionary in pattern:
		if is_cell_filled(cell):
			result.append(cell)
	return result


static func is_cell_filled(cell: Dictionary) -> bool:
	return not cell.is_empty() and StringName(cell.get("item_id", &"")) != &"" and int(cell.get("count", 0)) > 0


static func cell(item_id: StringName, count: int = 1) -> Dictionary:
	return {"item_id": item_id, "count": count}
