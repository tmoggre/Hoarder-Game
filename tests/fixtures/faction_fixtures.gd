class_name FactionFixtures
extends RefCounted
## Builders for phase 7 tests (factions, reputation, economy) that do not depend on res://data/.


static func faction(id: StringName, shops: Array[StringName] = [], allies: Array[StringName] = [],
		enemies: Array[StringName] = [], monopoly: Array[StringName] = [], start: float = 0.0) -> FactionData:
	var data := FactionData.new()
	data.id = id
	data.display_name = String(id).capitalize()
	data.shops = shops
	data.allies = allies
	data.enemies = enemies
	data.monopoly_items = monopoly
	data.starting_reputation = start
	return data


## - guild: runs "general", allied with miners, enemy of bandits, monopoly on gems.
## - miners: runs "jeweler" (WorldFixtures), allied with guild, enemy of bandits, monopoly on ore.
## - bandits: no shops, enemy of guild and miners, starts at -80.
## - beasts: locked at -100.
static func catalog() -> ResourceCatalog:
	var result := ResourceCatalog.new("test factions")
	result.register(faction(&"guild", [&"general"], [&"miners"], [&"bandits"], [&"gem"]))
	result.register(faction(&"miners", [&"jeweler"], [&"guild"], [&"bandits"], [&"ore"]))
	result.register(faction(&"bandits", [], [], [&"guild", &"miners"], [], -80.0))
	var beasts: FactionData = faction(&"beasts", [], [], [], [], -100.0)
	beasts.locked_reputation = true
	result.register(beasts)
	return result


static func book() -> FactionBook:
	return FactionBook.new(catalog(), ReputationRules.new())


static func source(id: StringName, item_id: StringName, per_hour: float) -> SupplySource:
	var data := SupplySource.new()
	data.id = id
	data.item_id = item_id
	data.per_hour = per_hour
	return data


static func sink(id: StringName, item_id: StringName, per_hour: float) -> SupplySink:
	var data := SupplySink.new()
	data.id = id
	data.item_id = item_id
	data.per_hour = per_hour
	return data


## Market over WorldFixtures items, every target 100 (ore 200), with an ore mine (+4/h) and
## smelters (-4/h), so ore is balanced until the mine closes.
static func market() -> Market:
	var config := EconomyConfig.new()
	config.target_supply = {&"ore": 200}
	var result := Market.new(config)
	result.register_catalog(WorldFixtures.catalog())
	result.add_source(source(&"mine", &"ore", 4.0))
	result.add_sink(sink(&"smelters", &"ore", 4.0))
	return result
