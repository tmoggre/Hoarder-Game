class_name ContentCsv
extends RefCounted
## Items and recipes as CSV rows (docs/BUILD_GUIDE.md phase 6, step 4). The CSVs in
## res://data_source/ are the source of truth; tools/import_items.tscn turns them into the .tres
## files in res://data/items/ and res://data/recipes/, and the content tests check that the .tres
## files still match the CSVs.
##
## items.csv columns (ITEM_COLUMNS):
##   category / rarity  lower-case enum names: material, melee_weapon, common, rare, ...
##   icon               column in assets/sprites/items.png (16 px per icon)
##   modifiers          stat:flat|percent:value entries separated by ";"  (defense:flat:2;crit_chance:percent:0.15)
##   weapon             WeaponData property=value entries separated by ";"  (damage=8;cooldown=0.4)
##   ability            ability name, then optional property=value entries: thorns;reflect_fraction=0.4
##                      (the script is res://scripts/resources/abilities/<name>_ability.gd)
## recipes.csv columns (RECIPE_COLUMNS):
##   station            empty for the inventory grid, else a station id (workbench, forge, ...)
##   pattern            shaped: three rows split by "/", cells split by spaces, "." for empty:
##                        ". iron_ingot . / . iron_ingot . / . wood ."
##                      shapeless: the ingredients split by spaces: "iron_ore*3 coal"
##                      A cell is item_id or item_id*count.

const ITEM_COLUMNS: PackedStringArray = [
	"id", "display_name", "category", "rarity", "base_value", "icon", "description",
	"modifiers", "heal_amount", "quest_only", "weapon", "ability",
]
const RECIPE_COLUMNS: PackedStringArray = ["id", "output_id", "output_count", "station", "pattern"]
const ICON_ATLAS_PATH: String = "res://assets/sprites/items.png"
const ICON_SIZE: int = 16
const ABILITY_DIR: String = "res://scripts/resources/abilities"
const EMPTY_CELL: String = "."

var errors: PackedStringArray = []


# --- CSV text ---------------------------------------------------------------

## Splits CSV text into rows of fields. Handles quoted fields with commas, quotes ("") and newlines.
static func parse_csv(text: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var row: PackedStringArray = []
	var field: String = ""
	var quoted: bool = false
	var i: int = 0
	var length: int = text.length()
	while i < length:
		var c: String = text[i]
		if quoted:
			if c == "\"":
				if i + 1 < length and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					quoted = false
			else:
				field += c
		elif c == "\"":
			quoted = true
		elif c == ",":
			row.append(field)
			field = ""
		elif c == "\n" or c == "\r":
			if c == "\r" and i + 1 < length and text[i + 1] == "\n":
				i += 1
			row.append(field)
			field = ""
			if not (row.size() == 1 and row[0] == ""):
				rows.append(row)
			row = []
		else:
			field += c
		i += 1
	if field != "" or not row.is_empty():
		row.append(field)
		rows.append(row)
	return rows


static func to_csv(header: PackedStringArray, rows: Array[PackedStringArray]) -> String:
	var lines: PackedStringArray = [_csv_line(header)]
	for row: PackedStringArray in rows:
		lines.append(_csv_line(row))
	return "\n".join(lines) + "\n"


static func _csv_line(fields: PackedStringArray) -> String:
	var quoted: PackedStringArray = []
	for field: String in fields:
		if field.contains(",") or field.contains("\"") or field.contains("\n"):
			quoted.append("\"%s\"" % field.replace("\"", "\"\""))
		else:
			quoted.append(field)
	return ",".join(quoted)


## Rows as dictionaries keyed by the header. Reports rows with the wrong field count in `errors`.
func rows_as_dicts(text: String, expected: PackedStringArray) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rows: Array[PackedStringArray] = parse_csv(text)
	if rows.is_empty():
		errors.append("empty CSV")
		return result
	var header: PackedStringArray = rows[0]
	if header != expected:
		errors.append("header is %s, expected %s" % [",".join(header), ",".join(expected)])
		return result
	for r: int in range(1, rows.size()):
		if rows[r].size() != header.size():
			errors.append("row %d has %d fields, expected %d" % [r + 1, rows[r].size(), header.size()])
			continue
		var entry: Dictionary = {}
		for c: int in header.size():
			entry[header[c]] = rows[r][c].strip_edges()
		result.append(entry)
	return result


# --- Items -----------------------------------------------------------------

func parse_items(text: String) -> Array[ItemData]:
	var items: Array[ItemData] = []
	var seen: Dictionary[String, bool] = {}
	for row: Dictionary in rows_as_dicts(text, ITEM_COLUMNS):
		var item: ItemData = row_to_item(row)
		if item == null:
			continue
		if seen.has(String(item.id)):
			errors.append("duplicate item id '%s'" % item.id)
			continue
		seen[String(item.id)] = true
		items.append(item)
	return items


func row_to_item(row: Dictionary) -> ItemData:
	var id: String = row.get("id", "")
	if id == "" or id != id.to_snake_case() or id.contains(" "):
		errors.append("bad item id '%s'" % id)
		return null
	var item := ItemData.new()
	item.id = StringName(id)
	item.display_name = row.get("display_name", "")
	item.description = String(row.get("description", "")).replace("\\n", "\n")
	var category: int = _enum_value(ItemData.Category.keys(), row.get("category", "material"))
	var rarity: int = _enum_value(ItemData.Rarity.keys(), row.get("rarity", "common"))
	if category < 0 or rarity < 0:
		errors.append("%s: unknown category or rarity" % id)
		return null
	item.category = category as ItemData.Category
	item.rarity = rarity as ItemData.Rarity
	item.base_value = int(row.get("base_value", "0"))
	var icon_text: String = row.get("icon", "")
	if icon_text != "":
		item.icon = make_icon(int(icon_text))
	var modifiers: Array[StatModifier] = []
	for entry: String in _split_list(row.get("modifiers", "")):
		var parts: PackedStringArray = entry.split(":")
		var kind: int = _enum_value(StatModifier.Kind.keys(), parts[1] if parts.size() == 3 else "")
		if parts.size() != 3 or kind < 0 or not parts[2].is_valid_float():
			errors.append("%s: bad modifier '%s'" % [id, entry])
			continue
		modifiers.append(StatModifier.create(StringName(parts[0]), kind as StatModifier.Kind, parts[2].to_float()))
	item.modifiers = modifiers
	item.heal_amount = int(row.get("heal_amount", "0"))
	item.quest_only = _parse_bool(row.get("quest_only", ""))
	var weapon_text: String = row.get("weapon", "")
	if weapon_text != "":
		var weapon := WeaponData.new()
		_apply_properties(weapon, _split_list(weapon_text), id)
		item.weapon = weapon
	var ability_text: String = row.get("ability", "")
	if ability_text != "":
		var parts: PackedStringArray = _split_list(ability_text)
		var script_path: String = ABILITY_DIR.path_join("%s_ability.gd" % parts[0])
		if not ResourceLoader.exists(script_path):
			errors.append("%s: unknown ability '%s'" % [id, parts[0]])
		else:
			var ability: Resource = (load(script_path) as Script).call(&"new") as Resource
			parts.remove_at(0)
			_apply_properties(ability, parts, id)
			item.ability = ability
	return item


func item_to_row(item: ItemData) -> PackedStringArray:
	var modifiers: PackedStringArray = []
	for modifier: StatModifier in item.modifiers:
		modifiers.append("%s:%s:%s" % [modifier.stat, String(StatModifier.Kind.keys()[modifier.kind]).to_lower(), _num(modifier.value)])
	var ability: String = ""
	if item.ability != null:
		var script_file: String = (item.ability.get_script() as Script).resource_path.get_file()
		var parts: PackedStringArray = [script_file.trim_suffix("_ability.gd")]
		parts.append_array(_changed_properties(item.ability))
		ability = ";".join(parts)
	return [
		String(item.id),
		item.display_name,
		String(ItemData.Category.keys()[item.category]).to_lower(),
		String(ItemData.Rarity.keys()[item.rarity]).to_lower(),
		str(item.base_value),
		"" if item.icon == null else str(icon_index(item.icon)),
		item.description.replace("\n", "\\n"),
		";".join(modifiers),
		"" if item.heal_amount == 0 else str(item.heal_amount),
		"true" if item.quest_only else "",
		"" if item.weapon == null else ";".join(_changed_properties(item.weapon)),
		ability,
	]


static func make_icon(index: int) -> AtlasTexture:
	var icon := AtlasTexture.new()
	icon.atlas = load(ICON_ATLAS_PATH) as Texture2D
	icon.region = Rect2(index * ICON_SIZE, 0, ICON_SIZE, ICON_SIZE)
	return icon


static func icon_index(icon: Texture2D) -> int:
	var atlas: AtlasTexture = icon as AtlasTexture
	if atlas == null:
		return -1
	return roundi(atlas.region.position.x / ICON_SIZE)


# --- Recipes ---------------------------------------------------------------

func parse_recipes(text: String) -> Array[Recipe]:
	var recipes: Array[Recipe] = []
	var seen: Dictionary[String, bool] = {}
	for row: Dictionary in rows_as_dicts(text, RECIPE_COLUMNS):
		var recipe: Recipe = row_to_recipe(row)
		if recipe == null:
			continue
		if seen.has(String(recipe.id)):
			errors.append("duplicate recipe id '%s'" % recipe.id)
			continue
		seen[String(recipe.id)] = true
		recipes.append(recipe)
	return recipes


func row_to_recipe(row: Dictionary) -> Recipe:
	var id: String = row.get("id", "")
	var output: String = row.get("output_id", "")
	if id == "" or output == "":
		errors.append("recipe '%s' needs an id and an output" % id)
		return null
	var recipe := Recipe.new()
	recipe.id = StringName(id)
	recipe.output_id = StringName(output)
	recipe.output_count = maxi(1, int(row.get("output_count", "1")))
	recipe.required_station = StringName(row.get("station", ""))
	var pattern_text: String = row.get("pattern", "")
	var cells: Array[Dictionary] = []
	cells.resize(Recipe.GRID_SIZE * Recipe.GRID_SIZE)
	for i: int in cells.size():
		cells[i] = {}
	recipe.shaped = pattern_text.contains("/")
	if recipe.shaped:
		var rows: PackedStringArray = pattern_text.split("/")
		if rows.size() > Recipe.GRID_SIZE:
			errors.append("%s: more than 3 rows" % id)
			return null
		for r: int in rows.size():
			var row_cells: PackedStringArray = rows[r].strip_edges().split(" ", false)
			if row_cells.size() > Recipe.GRID_SIZE:
				errors.append("%s: more than 3 cells in a row" % id)
				return null
			for c: int in row_cells.size():
				cells[r * Recipe.GRID_SIZE + c] = _parse_cell(row_cells[c], id)
	else:
		var list: PackedStringArray = pattern_text.split(" ", false)
		if list.is_empty() or list.size() > cells.size():
			errors.append("%s: needs 1 to 9 ingredients" % id)
			return null
		for i: int in list.size():
			cells[i] = _parse_cell(list[i], id)
	recipe.pattern = cells
	if recipe.ingredients().is_empty():
		errors.append("%s: no ingredients" % id)
		return null
	return recipe


func recipe_to_row(recipe: Recipe) -> PackedStringArray:
	var pattern: String
	if recipe.shaped:
		var rows: PackedStringArray = []
		for r: int in Recipe.GRID_SIZE:
			var row_cells: PackedStringArray = []
			for c: int in Recipe.GRID_SIZE:
				var index: int = r * Recipe.GRID_SIZE + c
				row_cells.append(_cell_text(recipe.pattern[index] if index < recipe.pattern.size() else {}))
			rows.append(" ".join(row_cells))
		pattern = " / ".join(rows)
	else:
		var list: PackedStringArray = []
		for cell: Dictionary in recipe.ingredients():
			list.append(_cell_text(cell))
		pattern = " ".join(list)
	return [String(recipe.id), String(recipe.output_id), str(recipe.output_count), String(recipe.required_station), pattern]


func _parse_cell(text: String, recipe_id: String) -> Dictionary:
	if text == EMPTY_CELL:
		return {}
	var parts: PackedStringArray = text.split("*")
	var count: int = 1
	if parts.size() == 2:
		if not parts[1].is_valid_int() or int(parts[1]) <= 0:
			errors.append("%s: bad count in '%s'" % [recipe_id, text])
			return {}
		count = int(parts[1])
	elif parts.size() != 1:
		errors.append("%s: bad cell '%s'" % [recipe_id, text])
		return {}
	return Recipe.cell(StringName(parts[0]), count)


static func _cell_text(cell: Dictionary) -> String:
	if not Recipe.is_cell_filled(cell):
		return EMPTY_CELL
	var count: int = int(cell["count"])
	return String(cell["item_id"]) if count == 1 else "%s*%d" % [cell["item_id"], count]


# --- Helpers ---------------------------------------------------------------

static func _enum_value(keys: Array, text: String) -> int:
	var wanted: String = text.strip_edges().to_upper()
	for i: int in keys.size():
		if String(keys[i]) == wanted:
			return i
	return -1


static func _parse_bool(text: String) -> bool:
	return text.strip_edges().to_lower() in ["true", "yes", "1", "x"]


static func _split_list(text: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for part: String in text.split(";", false):
		if part.strip_edges() != "":
			result.append(part.strip_edges())
	return result


## A number without trailing zeros: 8, 0.15, 1.5.
static func _num(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return String.num(value, 4)


## Sets property=value entries on a resource (numbers, bools and StringNames).
func _apply_properties(resource: Resource, entries: PackedStringArray, item_id: String) -> void:
	var types: Dictionary[String, int] = {}
	for property: Dictionary in _script_properties(resource):
		types[String(property["name"])] = int(property["type"])
	for entry: String in entries:
		var parts: PackedStringArray = entry.split("=")
		if parts.size() != 2 or not types.has(parts[0]):
			errors.append("%s: unknown property '%s'" % [item_id, entry])
			continue
		match types[parts[0]]:
			TYPE_FLOAT:
				resource.set(parts[0], parts[1].to_float())
			TYPE_INT:
				resource.set(parts[0], parts[1].to_int())
			TYPE_BOOL:
				resource.set(parts[0], _parse_bool(parts[1]))
			TYPE_STRING_NAME:
				resource.set(parts[0], StringName(parts[1]))
			_:
				resource.set(parts[0], parts[1])


## property=value for every exported property that differs from the script's default.
static func _changed_properties(resource: Resource) -> PackedStringArray:
	var result: PackedStringArray = []
	var script: Script = resource.get_script()
	for property: Dictionary in _script_properties(resource):
		var name: StringName = property["name"]
		var value: Variant = resource.get(name)
		if value == script.get_property_default_value(name):
			continue
		match typeof(value):
			TYPE_FLOAT:
				result.append("%s=%s" % [name, _num(value)])
			TYPE_BOOL:
				result.append("%s=%s" % [name, "true" if value else "false"])
			_:
				result.append("%s=%s" % [name, value])
	return result


static func _script_properties(resource: Resource) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for property: Dictionary in resource.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			result.append(property)
	return result
