class_name WorldFixtures
extends RefCounted
## Builders for phase 5 tests (shops and quests) that do not depend on content in res://data/.


static func valued(id: StringName, category: ItemData.Category, base_value: int) -> ItemData:
	var data: ItemData = ItemFixtures.item(id, category)
	data.base_value = base_value
	return data


## ore (MATERIAL, 10), gem (VALUABLE, 100), sword (MELEE_WEAPON, 120), potion (CONSUMABLE, 25),
## rock (MATERIAL, 0), odd (MATERIAL, 3), medal (ACCESSORY, 0, quest only).
static func catalog() -> ItemCatalog:
	var result := ItemCatalog.new()
	result.register(valued(&"ore", ItemData.Category.MATERIAL, 10))
	result.register(valued(&"gem", ItemData.Category.VALUABLE, 100))
	result.register(valued(&"sword", ItemData.Category.MELEE_WEAPON, 120))
	result.register(valued(&"potion", ItemData.Category.CONSUMABLE, 25))
	result.register(valued(&"rock", ItemData.Category.MATERIAL, 0))
	result.register(valued(&"odd", ItemData.Category.MATERIAL, 3))
	var medal: ItemData = valued(&"medal", ItemData.Category.ACCESSORY, 0)
	medal.quest_only = true
	result.register(medal)
	return result


## A general store (no specialties) selling 5 potions (restock 3 h) and 2 swords (restock 6 h).
static func general_store() -> ShopData:
	var shop := ShopData.new()
	shop.id = &"general"
	shop.display_name = "General"
	shop.stock = [ShopStockEntry.create(&"potion", 5, 3), ShopStockEntry.create(&"sword", 2, 6)]
	return shop


## A jeweler that pays 1.6x for valuables and sells nothing.
static func jeweler() -> ShopData:
	var shop := ShopData.new()
	shop.id = &"jeweler"
	shop.display_name = "Jeweler"
	shop.category_multipliers = {ItemData.Category.VALUABLE: 1.6}
	return shop


## - gather: bring 5 ore and 1 gem to "smith"; reward 50 money and 1 medal.
## - hunt: kill 3 of wolf_t1 / wolf_t2 for "ranger"; reward 30 money; repeatable.
## - mixed: kill 2 bear and bring 3 ore; requires gather; reward 2 potions.
static func quest_catalog() -> ResourceCatalog:
	var catalog := ResourceCatalog.new("test quests")
	var gather := QuestData.new()
	gather.id = &"gather"
	gather.giver_npc_id = &"smith"
	gather.objectives = [GatherObjective.create(&"ore", 5), GatherObjective.create(&"gem", 1)]
	gather.reward_money = 50
	gather.reward_items = [QuestData.reward(&"medal", 1)]
	catalog.register(gather)
	var hunt := QuestData.new()
	hunt.id = &"hunt"
	hunt.giver_npc_id = &"ranger"
	hunt.objectives = [KillObjective.create([&"wolf_t1", &"wolf_t2"], 3, "Wolves")]
	hunt.reward_money = 30
	hunt.repeatable = true
	catalog.register(hunt)
	var mixed := QuestData.new()
	mixed.id = &"mixed"
	mixed.giver_npc_id = &"smith"
	mixed.objectives = [KillObjective.create([&"bear"], 2, "Bears"), GatherObjective.create(&"ore", 3)]
	mixed.reward_items = [QuestData.reward(&"potion", 2)]
	mixed.requires_quest_id = &"gather"
	catalog.register(mixed)
	return catalog
