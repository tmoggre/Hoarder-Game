extends Node
## Writes the phase 6 content once: base config, base upgrade tracks, leaderboard rules, regions
## with forage loot tables, and new raw materials in enemy loot, chests and shops.
## Like the other build_* tools this only bootstraps content: edit the .tres files afterwards.
## Re-running rewrites the base, region and forage files, and adds the loot and shop entries
## again only where they are missing.
##   godot --headless --path . res://tools/build_base_content.tscn

## id, name, sort, description, levels: [money, [[item, count]...], slots, containers, station]
var base_upgrades: Array = [
	["workbench", "Workbench", 0, "A sturdy table for leather, cloth, frames and furniture.",
		[[0, [["wood", 20]], 0, 0, "workbench"]]],
	["forge", "Forge", 1, "Smelt ores into ingots, and hammer steel into plates, weapons and armor.",
		[[250, [["stone", 40], ["iron_ingot", 3]], 0, 0, "forge"]]],
	["alchemy_table", "Alchemy Table", 2, "Glue, pastes and stronger potions.",
		[[300, [["glass", 4], ["herb", 10]], 0, 0, "alchemy_table"]]],
	["workshop", "Workshop", 3, "Gears, springs, circuits, lenses and fine machines.",
		[[600, [["plank", 30], ["iron_ingot", 6], ["copper_ingot", 4]], 0, 0, "workshop"]]],
	["storage_space", "Bigger Chests", 4, "More slots in every storage chest.",
		[
			[150, [["plank", 20]], 9, 0, ""],
			[400, [["plank", 30], ["nails", 24]], 9, 0, ""],
			[900, [["iron_plate", 6]], 9, 0, ""],
			[2000, [["steel_plate", 4]], 9, 0, ""],
		]],
	["extra_chests", "More Chests", 5, "Another storage chest in the base.",
		[
			[300, [["wood", 40], ["iron_ingot", 4]], 0, 1, ""],
			[800, [["plank", 40], ["nails", 32]], 0, 1, ""],
			[1800, [["iron_plate", 8], ["brick", 20]], 0, 1, ""],
		]],
]

## id, name, rect (tiles), forage max, interval, tiers, forage entries [item, weight, min, max]
var regions: Array = [
	["wilds", "The Wilds", Rect2i(0, 0, 256, 192), 4, 10.0, Vector2i(1, 2),
		[["wood", 4, 1, 3], ["stone", 4, 1, 3], ["plant_fiber", 4, 1, 3], ["herb", 2, 1, 2]]],
	["town_meadow", "Town Meadow", Rect2i(56, 72, 80, 56), 5, 9.0, Vector2i(1, 1),
		[["plant_fiber", 5, 1, 3], ["herb", 3, 1, 2], ["wood", 3, 1, 2], ["stone", 3, 1, 2],
		["mushroom", 2, 1, 2], ["clay", 2, 1, 2], ["feather", 2, 1, 2], ["flint", 1, 1, 1]]],
	["northern_farmland", "Northern Farmland", Rect2i(0, 0, 150, 40), 5, 9.0, Vector2i(1, 1),
		[["plant_fiber", 5, 2, 4], ["wood", 3, 1, 3], ["clay", 3, 1, 2], ["feather", 3, 1, 3],
		["herb", 2, 1, 2], ["copper_ore", 2, 1, 2], ["ancient_coin", 0.3, 1, 1]]],
	["western_woods", "Western Woods", Rect2i(0, 40, 64, 152), 6, 8.0, Vector2i(1, 1),
		[["wood", 5, 2, 4], ["resin", 3, 1, 2], ["mushroom", 3, 1, 3], ["plant_fiber", 2, 1, 3],
		["raw_hide", 2, 1, 1], ["coal", 2, 1, 2], ["copper_ore", 2, 1, 2], ["bone", 2, 1, 2],
		["slime_gel", 2, 1, 2], ["amber", 0.4, 1, 1], ["ancient_coin", 0.4, 1, 1]]],
	["lake_shore", "Lake Shore", Rect2i(130, 105, 72, 56), 5, 9.0, Vector2i(1, 1),
		[["sand", 5, 2, 4], ["clay", 3, 1, 3], ["sea_glass", 2, 1, 2], ["plant_fiber", 2, 1, 2],
		["slime_gel", 1, 1, 1], ["amber", 0.3, 1, 1]]],
	["eastern_hills", "Eastern Hills", Rect2i(190, 0, 66, 192), 6, 7.0, Vector2i(2, 2),
		[["iron_ore", 5, 1, 3], ["copper_ore", 4, 1, 3], ["coal", 4, 1, 3], ["silver_ore", 3, 1, 2],
		["crystal_shard", 2, 1, 1], ["flint", 2, 1, 2], ["gold_nugget", 0.6, 1, 1], ["fossil", 0.6, 1, 1],
		["silver_goblet", 0.3, 1, 1], ["jade_figurine", 0.2, 1, 1], ["meteorite_fragment", 0.08, 1, 1]]],
]

## loot table id -> entries [item, weight, min, max]
var loot_additions: Dictionary = {
	"brute": [["bone", 3, 1, 2], ["raw_hide", 2, 1, 2]],
	"runner": [["feather", 3, 1, 3], ["raw_hide", 2, 1, 1]],
	"shooter": [["feather", 2, 1, 3], ["flint", 2, 1, 2], ["slime_gel", 2, 1, 2]],
	"tank": [["bone", 3, 1, 3], ["slime_gel", 2, 1, 3], ["silver_ore", 1, 1, 2]],
	"sea_creature": [["sand", 3, 1, 3], ["slime_gel", 2, 1, 2]],
	"chest_common": [["ancient_coin", 2, 1, 2], ["copper_ore", 3, 2, 5], ["coal", 3, 2, 5]],
	"chest_rare": [["silver_goblet", 2, 1, 1], ["jade_figurine", 1, 1, 1], ["crystal_shard", 3, 1, 3], ["meteorite_fragment", 0.3, 1, 1]],
	"chest_sunken": [["amber", 2, 1, 1], ["silver_goblet", 1, 1, 1]],
}
## shop id -> stock [item, count, restock hours]
var shop_additions: Dictionary = {
	"general_store": [["plant_fiber", 40, 6], ["coal", 30, 6], ["sand", 30, 6], ["clay", 30, 6]],
	"smithy": [["coal", 40, 6], ["copper_ore", 20, 8], ["silver_ore", 6, 12]],
	"curio_shop": [["resin", 12, 8], ["crystal_shard", 4, 24]],
}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/base")
	DirAccess.make_dir_recursive_absolute("res://data/base_upgrades")
	DirAccess.make_dir_recursive_absolute("res://data/regions")
	var config := BaseConfig.new()
	_save(config, "res://data/base/base_config.tres")
	_save(LeaderboardRules.new(), "res://data/base/leaderboard_rules.tres")
	for entry: Array in base_upgrades:
		var track := BaseUpgradeData.new()
		track.id = StringName(entry[0])
		track.display_name = entry[1]
		track.sort_order = entry[2]
		track.description = entry[3]
		var levels: Array[BaseUpgradeLevel] = []
		for level: Array in entry[4]:
			var materials: Array[Dictionary] = []
			for material: Array in level[1]:
				materials.append(UpgradeCost.material(StringName(material[0]), material[1]))
			levels.append(BaseUpgradeLevel.create(UpgradeCost.create(level[0], materials), level[2], level[3], StringName(level[4])))
		track.levels = levels
		_save(track, "res://data/base_upgrades/%s.tres" % track.id)
	for entry: Array in regions:
		var table := LootTable.new()
		table.id = StringName("forage_%s" % entry[0])
		table.entries = _entries(entry[6])
		_save(table, "res://data/loot_tables/%s.tres" % table.id)
		var region := RegionData.new()
		region.id = StringName(entry[0])
		region.display_name = entry[1]
		region.rect_tiles = entry[2]
		region.forage_max = entry[3]
		region.forage_interval = entry[4]
		region.enemy_min_tier = (entry[5] as Vector2i).x
		region.enemy_max_tier = (entry[5] as Vector2i).y
		region.forage_table = load("res://data/loot_tables/%s.tres" % table.id)
		_save(region, "res://data/regions/%s.tres" % region.id)
	for table_id: String in loot_additions:
		var path: String = "res://data/loot_tables/%s.tres" % table_id
		var table: LootTable = load(path) as LootTable
		var have: Array[StringName] = []
		for existing: LootEntry in table.entries:
			have.append(existing.item_id)
		for added: LootEntry in _entries(loot_additions[table_id]):
			if not have.has(added.item_id):
				table.entries.append(added)
		_save(table, path)
	for shop_id: String in shop_additions:
		var path: String = "res://data/shops/%s.tres" % shop_id
		var shop: ShopData = load(path) as ShopData
		var have: Array[StringName] = []
		for existing: ShopStockEntry in shop.stock:
			have.append(existing.item_id)
		for stock: Array in shop_additions[shop_id]:
			if have.has(StringName(stock[0])):
				continue
			var entry := ShopStockEntry.new()
			entry.item_id = StringName(stock[0])
			entry.count = stock[1]
			entry.restock_hours = stock[2]
			shop.stock.append(entry)
		_save(shop, path)
	get_tree().quit(0)


func _entries(list: Array) -> Array[LootEntry]:
	var result: Array[LootEntry] = []
	for values: Array in list:
		var entry := LootEntry.new()
		entry.item_id = StringName(values[0])
		entry.weight = float(values[1])
		entry.min_count = values[2]
		entry.max_count = values[3]
		result.append(entry)
	return result


func _save(resource: Resource, path: String) -> void:
	print("%s: %s" % [path, error_string(ResourceSaver.save(resource, path))])
