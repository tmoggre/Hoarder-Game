class_name ContentImport
extends RefCounted
## Writes the item and recipe .tres files from the CSVs, checks that they are up to date, and
## exports existing .tres files back to CSV. Used by tools/import_items.tscn and the content tests.

const ITEMS_CSV: String = "res://data_source/items.csv"
const RECIPES_CSV: String = "res://data_source/recipes.csv"
const ITEMS_DIR: String = "res://data/items"
const RECIPES_DIR: String = "res://data/recipes"


## Generates every item and recipe .tres. Returns the problems found (nothing is written if any).
static func import_all(items_csv: String = ITEMS_CSV, recipes_csv: String = RECIPES_CSV,
		items_dir: String = ITEMS_DIR, recipes_dir: String = RECIPES_DIR) -> PackedStringArray:
	var csv := ContentCsv.new()
	var items: Array[ItemData] = csv.parse_items(_read(items_csv))
	var recipes: Array[Recipe] = csv.parse_recipes(_read(recipes_csv))
	if not csv.errors.is_empty():
		return csv.errors
	DirAccess.make_dir_recursive_absolute(items_dir)
	DirAccess.make_dir_recursive_absolute(recipes_dir)
	var problems: PackedStringArray = []
	for item: ItemData in items:
		var err: Error = ResourceSaver.save(item, items_dir.path_join("%s.tres" % item.id))
		if err != OK:
			problems.append("saving item %s: %s" % [item.id, error_string(err)])
	for recipe: Recipe in recipes:
		var err: Error = ResourceSaver.save(recipe, recipes_dir.path_join("%s.tres" % recipe.id))
		if err != OK:
			problems.append("saving recipe %s: %s" % [recipe.id, error_string(err)])
	return problems


## Differences between the CSVs and the .tres files: missing, changed or extra files.
static func check(items_csv: String = ITEMS_CSV, recipes_csv: String = RECIPES_CSV,
		items_dir: String = ITEMS_DIR, recipes_dir: String = RECIPES_DIR) -> PackedStringArray:
	var csv := ContentCsv.new()
	var problems: PackedStringArray = []
	var expected_items: Dictionary[String, PackedStringArray] = {}
	for item: ItemData in csv.parse_items(_read(items_csv)):
		expected_items[String(item.id)] = csv.item_to_row(item)
	var expected_recipes: Dictionary[String, PackedStringArray] = {}
	for recipe: Recipe in csv.parse_recipes(_read(recipes_csv)):
		expected_recipes[String(recipe.id)] = csv.recipe_to_row(recipe)
	problems.append_array(csv.errors)
	for path: String in _tres_files(items_dir):
		var item: ItemData = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as ItemData
		var id: String = path.get_file().get_basename()
		if item == null or not expected_items.has(id):
			problems.append("%s is not in %s" % [path, items_csv])
			continue
		var row: PackedStringArray = csv.item_to_row(item)
		if row != expected_items[id]:
			problems.append("%s differs from the CSV:\n  csv:  %s\n  tres: %s" % [path, ",".join(expected_items[id]), ",".join(row)])
		expected_items.erase(id)
	for id: String in expected_items:
		problems.append("item %s has no .tres (run tools/import_items.tscn)" % id)
	for path: String in _tres_files(recipes_dir):
		var recipe: Recipe = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Recipe
		var id: String = path.get_file().get_basename()
		if recipe == null or not expected_recipes.has(id):
			problems.append("%s is not in %s" % [path, recipes_csv])
			continue
		var row: PackedStringArray = csv.recipe_to_row(recipe)
		if row != expected_recipes[id]:
			problems.append("%s differs from the CSV:\n  csv:  %s\n  tres: %s" % [path, ",".join(expected_recipes[id]), ",".join(row)])
		expected_recipes.erase(id)
	for id: String in expected_recipes:
		problems.append("recipe %s has no .tres (run tools/import_items.tscn)" % id)
	return problems


## [items CSV text, recipes CSV text] built from the .tres files, sorted by id.
static func export_csv(items_dir: String = ITEMS_DIR, recipes_dir: String = RECIPES_DIR) -> PackedStringArray:
	var csv := ContentCsv.new()
	var item_rows: Array[PackedStringArray] = []
	for path: String in _tres_files(items_dir):
		var item: ItemData = load(path) as ItemData
		if item != null:
			item_rows.append(csv.item_to_row(item))
	var recipe_rows: Array[PackedStringArray] = []
	for path: String in _tres_files(recipes_dir):
		var recipe: Recipe = load(path) as Recipe
		if recipe != null:
			recipe_rows.append(csv.recipe_to_row(recipe))
	return [ContentCsv.to_csv(ContentCsv.ITEM_COLUMNS, item_rows), ContentCsv.to_csv(ContentCsv.RECIPE_COLUMNS, recipe_rows)]


static func _read(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("ContentImport: cannot read %s" % path)
		return ""
	return file.get_as_text()


static func _tres_files(dir: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in ResourceLoader.list_directory(dir):
		if file.ends_with(".tres"):
			result.append(dir.path_join(file))
	result.sort()
	return result
