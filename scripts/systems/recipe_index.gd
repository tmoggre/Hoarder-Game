class_name RecipeIndex
extends RefCounted
## Answers recipe browser questions (docs/BUILD_GUIDE.md phase 6, step 6): how to make an item,
## what it is used in, item search, and how deep an item's crafting chain goes.

var catalog: ItemCatalog
var recipes: Array[Recipe] = []
var _makes: Dictionary[StringName, Array] = {}
var _uses: Dictionary[StringName, Array] = {}


func _init(p_catalog: ItemCatalog, p_recipes: Array[Recipe]) -> void:
	catalog = p_catalog
	recipes = p_recipes
	for recipe: Recipe in recipes:
		if not _makes.has(recipe.output_id):
			_makes[recipe.output_id] = []
		_makes[recipe.output_id].append(recipe)
		for item_id: StringName in StationCrafting.ingredient_totals(recipe):
			if not _uses.has(item_id):
				_uses[item_id] = []
			if not _uses[item_id].has(recipe):
				_uses[item_id].append(recipe)


## Recipes that make the item.
func recipes_for(item_id: StringName) -> Array[Recipe]:
	var result: Array[Recipe] = []
	result.assign(_makes.get(item_id, []))
	return result


## Recipes that use the item as an ingredient.
func uses_of(item_id: StringName) -> Array[Recipe]:
	var result: Array[Recipe] = []
	result.assign(_uses.get(item_id, []))
	return result


func is_craftable(item_id: StringName) -> bool:
	return _makes.has(item_id)


## Item ids whose name or id contains `text` (case ignored), sorted by name. Empty text: all items.
func search(text: String) -> Array[StringName]:
	var needle: String = text.strip_edges().to_lower()
	var result: Array[StringName] = []
	for item_id: StringName in catalog.ids():
		var item: ItemData = catalog.get_item(item_id)
		if needle == "" or item.display_name.to_lower().contains(needle) or String(item_id).contains(needle):
			result.append(item_id)
	result.sort_custom(func(a: StringName, b: StringName) -> bool:
		return catalog.get_item(a).display_name < catalog.get_item(b).display_name)
	return result


## Crafting levels below an item: 0 for raw items, 1 + the deepest ingredient otherwise
## (using the item's shallowest recipe). Cycles count as raw.
func depth(item_id: StringName, _visiting: Dictionary = {}) -> int:
	if not _makes.has(item_id) or _visiting.has(item_id):
		return 0
	_visiting[item_id] = true
	var best: int = -1
	for recipe: Recipe in _makes[item_id]:
		var deepest: int = 0
		for ingredient: StringName in StationCrafting.ingredient_totals(recipe):
			deepest = maxi(deepest, depth(ingredient, _visiting))
		best = deepest + 1 if best < 0 else mini(best, deepest + 1)
	_visiting.erase(item_id)
	return best


## Items that cannot be obtained: not in `sources` (drops, shops, rewards) and not craftable from
## obtainable items. Repeats until nothing new becomes obtainable.
func unobtainable(sources: Dictionary[StringName, bool]) -> Array[StringName]:
	var have: Dictionary[StringName, bool] = sources.duplicate()
	var grew: bool = true
	while grew:
		grew = false
		for recipe: Recipe in recipes:
			if have.has(recipe.output_id):
				continue
			var ok: bool = true
			for ingredient: StringName in StationCrafting.ingredient_totals(recipe):
				if not have.has(ingredient):
					ok = false
					break
			if ok:
				have[recipe.output_id] = true
				grew = true
	var missing: Array[StringName] = []
	for recipe: Recipe in recipes:
		for ingredient: StringName in StationCrafting.ingredient_totals(recipe):
			if not have.has(ingredient) and not missing.has(ingredient):
				missing.append(ingredient)
		if not have.has(recipe.output_id) and not missing.has(recipe.output_id):
			missing.append(recipe.output_id)
	return missing
