class_name StationCrafting
extends RefCounted
## Crafting at a station (docs/BUILD_GUIDE.md phase 6, step 3): pick a recipe, and its ingredient
## totals are taken from the sources (carried inventory first, then base storage). Positions in the
## grid do not matter at a station. The output goes into the targets; crafting is all or nothing.


static func ingredient_totals(recipe: Recipe) -> Dictionary[StringName, int]:
	var totals: Dictionary[StringName, int] = {}
	for cell: Dictionary in recipe.ingredients():
		var item_id := StringName(cell["item_id"])
		totals[item_id] = totals.get(item_id, 0) + int(cell["count"])
	return totals


## How many times the recipe can be crafted from the sources (ignores room for the output).
static func max_crafts(recipe: Recipe, sources: Array[Inventory]) -> int:
	var best: int = -1
	var totals: Dictionary[StringName, int] = ingredient_totals(recipe)
	for item_id: StringName in totals:
		var possible: int = floori(ItemSources.count_of(sources, item_id) / float(totals[item_id]))
		best = possible if best < 0 else mini(best, possible)
	return maxi(best, 0)


static func can_craft(recipe: Recipe, sources: Array[Inventory], targets: Array[Inventory], times: int = 1) -> bool:
	return times > 0 and max_crafts(recipe, sources) >= times \
		and ItemSources.space_for(targets, recipe.output_id) >= recipe.output_count * times


## Crafts `times` times. Returns false and changes nothing if the ingredients or the room are missing.
## Room is checked before taking ingredients, so a full inventory never eats them.
static func craft(recipe: Recipe, sources: Array[Inventory], targets: Array[Inventory], times: int = 1) -> bool:
	if not can_craft(recipe, sources, targets, times):
		return false
	var totals: Dictionary[StringName, int] = ingredient_totals(recipe)
	for item_id: StringName in totals:
		totals[item_id] *= times
	ItemSources.take_all(sources, totals)
	Inventory.add_to_sections(targets, recipe.output_id, recipe.output_count * times)
	return true
