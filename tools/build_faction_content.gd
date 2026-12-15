extends Node
## Writes the phase 7 content once: factions and reputation rules, the economy config with supply
## sources and sinks, world events, the mine and supplier quests, faction ids on NPCs and enemies,
## reputation rewards on the phase 5 quests, and reputation-locked shop stock.
## Like the other build_* tools this only bootstraps content: edit the .tres files afterwards.
## Re-running rewrites the faction, economy, world event and new quest files, and changes the
## existing NPCs, enemies, quests and shops in place.
##   godot --headless --path . res://tools/build_faction_content.tscn

const T := Reputation.Tier

## id, name, description, regions, shops, allies, enemies, monopoly items, start, locked, color
var factions: Array = [
	["merchants", "Meadow Merchants' Guild", "Runs the town's general store and curio shop. Likes trade and safe roads.",
		["town_meadow", "lake_shore", "northern_farmland"], ["general_store", "curio_shop"], ["ironhand"], ["bandits", "wild"],
		["crystal_shard"], 0.0, false, Color("8fd8d0")],
	["ironhand", "Ironhand Miners", "Work the iron mine in the eastern hills and run the smithy. Their guards leave you alone unless you cross them.",
		["eastern_hills"], ["smithy"], ["merchants"], ["bandits"],
		["iron_ingot", "steel_ingot"], 0.0, false, Color("c9a07a")],
	["bandits", "Dust Road Bandits", "Shooters who rob travellers on every road.",
		[], [], [], ["merchants", "ironhand"], [], -80.0, false, Color("e07a6a")],
	["wild", "The Wild", "Beasts of the woods and hills. They never make peace.",
		["western_woods", "wilds"], [], [], [], [], -100.0, true, Color("7ac97a")],
	["sea", "The Deep", "Creatures under the lake. They never make peace.",
		[], [], [], [], [], -100.0, true, Color("6a9ae0")],
]

var npc_factions: Dictionary = {
	"pip": "merchants", "marina": "merchants", "mayor_odette": "merchants", "courier_tamsin": "merchants",
	"fisher_wen": "merchants", "ranger_hale": "merchants", "brann": "ironhand",
}

## Enemy id prefix -> faction.
var enemy_factions: Dictionary = {
	"brute": "wild", "runner": "wild", "shooter": "bandits", "tank": "ironhand",
	"crab": "sea", "eel": "sea", "puffer": "sea",
}

## item -> target supply (others use the default 100).
var targets: Dictionary = {
	"iron_ore": 240, "iron_ingot": 80, "copper_ore": 150, "wood": 300, "herb": 120, "minnow": 120, "bass": 60,
}

## id, name, item, per hour
var sources: Array = [
	["iron_mine", "Ironhand iron mine", "iron_ore", 2.5],
	["iron_smelter", "Ironhand smelter", "iron_ingot", 0.8],
	["copper_mine", "Hill copper diggings", "copper_ore", 2.0],
	["lumber_camp", "Woodcutters' camp", "wood", 4.0],
	["herb_farm", "Farmland herb gardens", "herb", 2.0],
	["lake_fishery", "Lake fishery (minnows)", "minnow", 3.0],
	["lake_fishery_bass", "Lake fishery (bass)", "bass", 1.0],
]

## id, name, item, per hour (NPC crafting, consumption and shop sales to NPCs)
var sinks: Array = [
	["town_smiths_ore", "Smiths smelting ore", "iron_ore", 2.5],
	["town_tools", "Tools and nails for the town", "iron_ingot", 0.8],
	["wiring", "Copper wiring", "copper_ore", 2.0],
	["firewood", "Firewood and building", "wood", 4.0],
	["remedies", "Remedies", "herb", 2.0],
	["fish_suppers", "Fish suppers (minnows)", "minnow", 3.0],
	["fish_suppers_bass", "Fish suppers (bass)", "bass", 1.0],
]

## shop -> [item, count, restock hours, min tier]
var locked_stock: Dictionary = {
	"general_store": [["greater_health_potion", 4, 24, T.FRIENDLY], ["old_map", 1, 72, T.HONORED]],
	"curio_shop": [["pearl_necklace", 1, 48, T.FRIENDLY], ["crystal_amulet", 1, 72, T.HONORED]],
	"smithy": [["steel_ingot", 6, 24, T.FRIENDLY], ["steel_sword", 1, 48, T.HONORED]],
}

## quest -> reputation rewards
var quest_reputation: Dictionary = {
	"stock_the_storehouse": {"merchants": 10.0},
	"clear_the_east_road": {"merchants": 15.0, "ironhand": 10.0, "bandits": -10.0},
	"thin_the_woods": {"merchants": 5.0},
	"pest_control": {"merchants": 5.0},
	"fresh_fish": {"merchants": 3.0},
	"pearls_from_the_deep": {"merchants": 10.0},
}


func _ready() -> void:
	_write_factions()
	_write_economy()
	_write_world_events()
	_write_quests()
	_update_npcs()
	_update_enemies()
	_update_shops()
	print("Faction content written")
	get_tree().quit()


func _save(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("Saving %s failed: %s" % [path, error_string(err)])


static func _names(list: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for entry: Variant in list:
		result.append(StringName(entry))
	return result


func _write_factions() -> void:
	_save(ReputationRules.new(), "res://data/factions/reputation_rules.tres")
	for row: Array in factions:
		var faction := FactionData.new()
		faction.id = StringName(row[0])
		faction.display_name = row[1]
		faction.description = row[2]
		faction.regions = _names(row[3])
		faction.shops = _names(row[4])
		faction.allies = _names(row[5])
		faction.enemies = _names(row[6])
		faction.monopoly_items = _names(row[7])
		faction.starting_reputation = row[8]
		faction.locked_reputation = row[9]
		faction.color = row[10]
		_save(faction, "res://data/factions/%s.tres" % row[0])


func _write_economy() -> void:
	var config := EconomyConfig.new()
	for item_id: String in targets:
		config.target_supply[StringName(item_id)] = targets[item_id]
	_save(config, "res://data/economy/economy_config.tres")
	for row: Array in sources:
		var source := SupplySource.new()
		source.id = StringName(row[0])
		source.display_name = row[1]
		source.item_id = StringName(row[2])
		source.per_hour = row[3]
		_save(source, "res://data/economy/sources/%s.tres" % row[0])
	for row: Array in sinks:
		var sink := SupplySink.new()
		sink.id = StringName(row[0])
		sink.display_name = row[1]
		sink.item_id = StringName(row[2])
		sink.per_hour = row[3]
		_save(sink, "res://data/economy/sinks/%s.tres" % row[0])


func _write_world_events() -> void:
	var collapse := WorldEventData.new()
	collapse.id = &"iron_mine_collapse"
	collapse.display_name = "The iron mine collapses"
	collapse.message = "A blast shakes the eastern hills. The iron mine has collapsed: iron will get scarce."
	for source_id: StringName in [&"iron_mine", &"iron_smelter"]:
		var effect := DisableSourceEffect.new()
		effect.source_id = source_id
		collapse.effects.append(effect)
	_save(collapse, "res://data/world_events/iron_mine_collapse.tres")

	var supplier := WorldEventData.new()
	supplier.id = &"general_store_iron"
	supplier.display_name = "Pip finds an iron supplier"
	supplier.message = "Pip's General Store now sells iron ingots. The Ironhand monopoly is broken."
	var stock := AddShopStockEffect.new()
	stock.shop_id = &"general_store"
	stock.item_id = &"iron_ingot"
	stock.count = 8
	stock.restock_hours = 24
	supplier.effects.append(stock)
	_save(supplier, "res://data/world_events/general_store_iron.tres")

	var fishing := WorldEventData.new()
	fishing.id = &"good_fishing_season"
	fishing.display_name = "Good fishing season"
	fishing.message = "The fish are biting: the lake fishery catches twice as much for two days."
	fishing.repeatable = true
	for item_id: StringName in [&"minnow", &"bass"]:
		var boost := ProductionMultiplierEffect.new()
		boost.item_id = item_id
		boost.multiplier = 2.0
		boost.days = 2.0
		fishing.effects.append(boost)
	_save(fishing, "res://data/world_events/good_fishing_season.tres")


func _gather(item_id: String, count: int) -> GatherObjective:
	var objective := GatherObjective.new()
	objective.item_id = StringName(item_id)
	objective.count = count
	return objective


func _write_quests() -> void:
	var mine := QuestData.new()
	mine.id = &"collapse_the_mine"
	mine.display_name = "Collapse the Old Mine"
	mine.description = "The Ironhand mine is poisoning the woods' streams. Bring me what I need for a blasting charge and I will bring the tunnels down."
	mine.giver_npc_id = &"ranger_hale"
	mine.objectives.assign([_gather("coal", 6), _gather("flint", 3), _gather("rope", 2)])
	mine.reward_money = 250
	mine.reward_reputation = {&"merchants": 10.0, &"ironhand": -25.0}
	mine.world_event_id = &"iron_mine_collapse"
	mine.completion_text = "Stand back... There. That mine will not dig again. Iron will be dear for a while."
	_save(mine, "res://data/quests/collapse_the_mine.tres")

	var supplier := QuestData.new()
	supplier.id = &"a_new_supplier"
	supplier.display_name = "A New Supplier"
	supplier.description = "The Ironhand charge what they like for iron. Bring me copper ore and coal to pay a supplier from the coast, and I will stock iron myself."
	supplier.giver_npc_id = &"pip"
	supplier.objectives.assign([_gather("copper_ore", 12), _gather("coal", 6)])
	supplier.reward_money = 120
	supplier.reward_reputation = {&"merchants": 5.0, &"ironhand": -10.0}
	supplier.world_event_id = &"general_store_iron"
	supplier.completion_text = "Iron ingots on my own shelves! The Ironhand won't like it."
	_save(supplier, "res://data/quests/a_new_supplier.tres")

	for quest_id: String in quest_reputation:
		var path: String = "res://data/quests/%s.tres" % quest_id
		var quest: QuestData = load(path) as QuestData
		var rewards: Dictionary[StringName, float] = {}
		for faction_id: String in quest_reputation[quest_id]:
			rewards[StringName(faction_id)] = quest_reputation[quest_id][faction_id]
		quest.reward_reputation = rewards
		if quest_id == "fresh_fish":
			quest.world_event_id = &"good_fishing_season"
		if quest_id == "clear_the_east_road":
			# Bandits only: killing Ironhand guards for the town would anger the miners.
			var kill: KillObjective = quest.objectives[0] as KillObjective
			kill.enemy_ids.assign([&"shooter_t2", &"brute_t2"])
			kill.target_name = "East road bandits or brutes"
			quest.description = "Bandit shooters and brutes block the east road. Defeat 4 of them. Leave the Ironhand guards alone."
		_save(quest, path)


func _update_npcs() -> void:
	for npc_id: String in npc_factions:
		var path: String = "res://data/npcs/%s.tres" % npc_id
		var npc: NpcData = load(path) as NpcData
		npc.faction_id = StringName(npc_factions[npc_id])
		_save(npc, path)


func _update_enemies() -> void:
	for file: String in ResourceLoader.list_directory("res://data/enemies"):
		if not file.ends_with(".tres"):
			continue
		var path: String = "res://data/enemies/" + file
		var enemy: EnemyData = load(path) as EnemyData
		var prefix: String = String(enemy.id).get_slice("_", 0)
		if enemy_factions.has(prefix):
			enemy.faction_id = StringName(enemy_factions[prefix])
			if prefix == "tank":
				enemy.display_name = "Ironhand Guard"
			elif prefix == "shooter":
				enemy.display_name = "Bandit Shooter"
			_save(enemy, path)


func _update_shops() -> void:
	for shop_id: String in locked_stock:
		var path: String = "res://data/shops/%s.tres" % shop_id
		var shop: ShopData = load(path) as ShopData
		for row: Array in locked_stock[shop_id]:
			var entry: ShopStockEntry = shop.stock_entry(StringName(row[0]))
			if entry == null:
				entry = ShopStockEntry.create(StringName(row[0]), row[1], row[2])
				shop.stock.append(entry)
			entry.min_tier = row[3]
		_save(shop, path)
