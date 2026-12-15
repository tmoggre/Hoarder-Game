extends Node
## Loads every Recipe from res://data/recipes/ and finds the recipe matching a crafting grid.

const RECIPES_PATH: String = "res://data/recipes"

var recipes: Array[Recipe] = []
var _index: RecipeIndex


func _init() -> void:
	_load_folder(RECIPES_PATH)


## The recipe matching a 3x3 grid, or null. Phase 6 adds station filtering.
func find_match(grid: Inventory, station: StringName = &"") -> Recipe:
	var available: Array[Recipe] = []
	for recipe: Recipe in recipes:
		if recipe.required_station == station:
			available.append(recipe)
	return Crafting.find_match(available, grid)


## How to make and what uses each item (built on first use).
func index() -> RecipeIndex:
	if _index == null:
		_index = RecipeIndex.new(ItemDB.catalog, recipes)
	return _index


func _load_folder(path: String) -> void:
	for file: String in ResourceLoader.list_directory(path):
		var full: String = path.path_join(file)
		if file.ends_with("/"):
			_load_folder(full.trim_suffix("/"))
		elif file.ends_with(".tres") or file.ends_with(".res"):
			var recipe: Recipe = load(full) as Recipe
			if recipe != null:
				recipes.append(recipe)
