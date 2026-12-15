extends SceneTree
## Writes the placeholder items (data/items/*.tres) and recipes (data/recipes/*.tres).
## This only bootstraps phase 2 content: after it runs, edit the .tres files in the editor
## (or, from phase 6, generate them from CSV). Re-running overwrites them.
## Run after generate_item_icons.gd and an import:
##   godot --headless --path . --script res://tools/build_item_content.gd

const ICON_SHEET := "res://assets/sprites/items.png"
const ITEMS_DIR := "res://data/items"
const RECIPES_DIR := "res://data/recipes"
const C := ItemData.Category
const R := ItemData.Rarity
const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT

## id, name, category, rarity, base value, description, modifiers [stat, kind, value].
## The icon is the column of the id in generate_item_icons.gd.
var items: Array = [
	["wood", "Wood", C.MATERIAL, R.COMMON, 2, "A rough log. Burns, builds, crafts.", []],
	["stone", "Stone", C.MATERIAL, R.COMMON, 1, "Plain stone.", []],
	["iron_ore", "Iron Ore", C.MATERIAL, R.COMMON, 5, "Smelt 5 into an iron ingot.", []],
	["iron_ingot", "Iron Ingot", C.MATERIAL, R.UNCOMMON, 30, "A bar of iron.", []],
	["herb", "Herb", C.MATERIAL, R.COMMON, 3, "A healing herb.", []],
	["health_potion", "Health Potion", C.CONSUMABLE, R.UNCOMMON, 25, "Restores health (phase 3).", []],
	["arrow", "Arrow", C.AMMO, R.COMMON, 1, "Ammo for bows.", []],
	["bullet", "Bullet", C.AMMO, R.COMMON, 2, "Ammo for guns.", []],
	["iron_sword", "Iron Sword", C.MELEE_WEAPON, R.UNCOMMON, 120, "A sturdy blade.", [["melee_damage", FLAT, 8.0]]],
	["wooden_bow", "Wooden Bow", C.RANGED_WEAPON, R.COMMON, 60, "Shoots arrows.", [["ranged_damage", FLAT, 5.0]]],
	["iron_helmet", "Iron Helmet", C.HELMET, R.UNCOMMON, 90, "Keeps your head on.", [["defense", FLAT, 3.0]]],
	["leather_chest", "Leather Vest", C.CHEST, R.COMMON, 40, "Light chest armor.", [["defense", FLAT, 4.0]]],
	["leather_legs", "Leather Pants", C.LEGS, R.COMMON, 30, "Light leg armor.", [["defense", FLAT, 2.0]]],
	["leather_boots", "Leather Boots", C.BOOTS, R.COMMON, 30, "Light and quick.", [["defense", FLAT, 1.0], ["move_speed", PERCENT, 0.05]]],
	["lucky_charm", "Lucky Charm", C.ACCESSORY, R.RARE, 150, "Fortune favours the hoarder.", [["crit_chance", FLAT, 0.05]]],
	["old_map", "Old Map", C.QUEST, R.RARE, 0, "Someone in town may want this.", []],
	["gold_nugget", "Gold Nugget", C.VALUABLE, R.RARE, 200, "Worth a lot. Keep it.", []],
]

## id, shaped, pattern (9 cells, "" or [item_id, count]), output_id, output_count.
var recipes: Array = [
	["iron_ingot", true, [["iron_ore", 5], "", "", "", "", "", "", "", ""], "iron_ingot", 1],
	["iron_sword", true, ["", ["iron_ingot", 1], "", "", ["iron_ingot", 1], "", "", ["wood", 1], ""], "iron_sword", 1],
	["arrow", false, [["wood", 1], ["stone", 1], "", "", "", "", "", "", ""], "arrow", 20],
	["wooden_bow", true, ["", ["wood", 1], ["herb", 1], ["wood", 1], "", ["herb", 1], "", ["wood", 1], ["herb", 1]], "wooden_bow", 1],
	["health_potion", false, [["herb", 3], "", "", "", "", "", "", "", ""], "health_potion", 1],
	["iron_helmet", true, [["iron_ingot", 1], ["iron_ingot", 1], ["iron_ingot", 1], ["iron_ingot", 1], "", ["iron_ingot", 1], "", "", ""], "iron_helmet", 1],
]


func _init() -> void:
	var sheet: Texture2D = load(ICON_SHEET)
	var icon_names: Array[String] = load("res://tools/generate_item_icons.gd").ICONS
	for entry: Array in items:
		var item := ItemData.new()
		item.id = StringName(entry[0])
		item.display_name = entry[1]
		item.category = entry[2]
		item.rarity = entry[3]
		item.base_value = entry[4]
		item.description = entry[5]
		for m: Array in entry[6]:
			item.modifiers.append(StatModifier.create(StringName(m[0]), m[1], m[2]))
		var icon := AtlasTexture.new()
		icon.atlas = sheet
		icon.region = Rect2(icon_names.find(String(entry[0])) * 16, 0, 16, 16)
		item.icon = icon
		_save(item, ITEMS_DIR.path_join("%s.tres" % entry[0]))
	for entry: Array in recipes:
		var recipe := Recipe.new()
		recipe.id = StringName(entry[0])
		recipe.shaped = entry[1]
		for cell: Variant in entry[2]:
			recipe.pattern.append({} if cell is String else Recipe.cell(StringName(cell[0]), cell[1]))
		recipe.output_id = StringName(entry[3])
		recipe.output_count = entry[4]
		_save(recipe, RECIPES_DIR.path_join("%s.tres" % entry[0]))
	quit(0)


func _save(resource: Resource, path: String) -> void:
	print("%s: %s" % [path, error_string(ResourceSaver.save(resource, path))])
