extends GutTest
## Phase 7 content: every region, shop, NPC and enemy belongs to a faction; faction, economy and
## world event data point at things that exist; quests' events and reputation rewards are valid.


func _region_ids() -> Array[StringName]:
	var catalog := ResourceCatalog.new("regions")
	catalog.load_folder("res://data/regions", RegionData)
	return catalog.ids()


func test_factions_exist_and_rules_load() -> void:
	assert_gte(FactionManager.book.factions().size(), 4)
	assert_true(ResourceLoader.exists(FactionManager.RULES_PATH))
	for faction: FactionData in FactionManager.book.factions():
		assert_ne(faction.display_name, "", String(faction.id))
		for other: StringName in faction.allies + faction.enemies:
			assert_true(FactionManager.book.has_faction(other), "%s names unknown faction %s" % [faction.id, other])


func test_every_region_has_exactly_one_faction() -> void:
	for region_id: StringName in _region_ids():
		var owners: int = 0
		for faction: FactionData in FactionManager.book.factions():
			if faction.regions.has(region_id):
				owners += 1
		assert_eq(owners, 1, "region %s" % region_id)
	for faction: FactionData in FactionManager.book.factions():
		for region_id: StringName in faction.regions:
			assert_has(_region_ids(), region_id, "%s lists unknown region" % faction.id)


func test_every_shop_has_exactly_one_faction() -> void:
	for shop_id: StringName in ShopDB.catalog.ids():
		var owners: int = 0
		for faction: FactionData in FactionManager.book.factions():
			if faction.shops.has(shop_id):
				owners += 1
		assert_eq(owners, 1, "shop %s" % shop_id)


func test_every_npc_and_enemy_has_a_faction() -> void:
	for resource: Resource in WorldDB.npcs.entries():
		var npc: NpcData = resource as NpcData
		assert_true(FactionManager.book.has_faction(npc.faction_id), "NPC %s" % npc.id)
	for file: String in ResourceLoader.list_directory("res://data/enemies"):
		if file.ends_with(".tres"):
			var enemy: EnemyData = load("res://data/enemies/" + file) as EnemyData
			assert_true(FactionManager.book.has_faction(enemy.faction_id), "enemy %s" % enemy.id)


func test_monopoly_items_exist_and_have_one_owner() -> void:
	var seen: Dictionary = {}
	for faction: FactionData in FactionManager.book.factions():
		for item_id: StringName in faction.monopoly_items:
			assert_not_null(ItemDB.get_item(item_id), "%s monopoly %s" % [faction.id, item_id])
			assert_false(seen.has(item_id), "%s has two owners" % item_id)
			seen[item_id] = true


func test_shop_stock_tiers_are_valid() -> void:
	for resource: Resource in ShopDB.catalog.entries():
		for entry: ShopStockEntry in (resource as ShopData).stock:
			assert_between(entry.min_tier, Reputation.Tier.HOSTILE, Reputation.Tier.HONORED)
	var locked: int = 0
	for shop_id: StringName in ShopDB.catalog.ids():
		locked += ShopDB.state(shop_id).locked_count()
	assert_gt(locked, 0, "some stock needs a better reputation")


func test_sources_and_sinks_name_real_items() -> void:
	assert_gt(Economy.market.sources.size(), 0)
	for source: SupplySource in Economy.market.sources.values():
		assert_not_null(ItemDB.get_item(source.item_id), "source %s" % source.id)
	for sink: SupplySink in Economy.market.sinks:
		assert_not_null(ItemDB.get_item(sink.item_id), "sink %s" % sink.id)
	assert_true(Economy.market.sources.has(&"iron_mine"))


func test_world_events_point_at_real_things() -> void:
	for resource: Resource in Economy.events.entries():
		var event: WorldEventData = resource as WorldEventData
		assert_gt(event.effects.size(), 0, String(event.id))
		for effect: WorldEventEffect in event.effects:
			if effect is DisableSourceEffect:
				assert_true(Economy.market.sources.has((effect as DisableSourceEffect).source_id), String(event.id))
			elif effect is ProductionMultiplierEffect:
				assert_not_null(ItemDB.get_item((effect as ProductionMultiplierEffect).item_id), String(event.id))
			elif effect is AddShopStockEffect:
				var add: AddShopStockEffect = effect as AddShopStockEffect
				assert_not_null(ShopDB.get_shop(add.shop_id), String(event.id))
				assert_not_null(ItemDB.get_item(add.item_id), String(event.id))


func test_quest_events_and_reputation_rewards_are_valid() -> void:
	var with_reputation: int = 0
	for resource: Resource in QuestManager.catalog.entries():
		var quest: QuestData = resource as QuestData
		if quest.world_event_id != &"":
			assert_not_null(Economy.get_event(quest.world_event_id), "quest %s" % quest.id)
		for faction_id: StringName in quest.reward_reputation:
			assert_true(FactionManager.book.has_faction(faction_id), "quest %s" % quest.id)
		if not quest.reward_reputation.is_empty():
			with_reputation += 1
	assert_gt(with_reputation, 3)
	assert_eq(QuestManager.get_quest(&"collapse_the_mine").world_event_id, &"iron_mine_collapse")


func test_quest_kill_targets_do_not_anger_the_quest_givers_allies() -> void:
	# Killing an enemy for a quest should never cost reputation with the quest giver's faction.
	var enemy_factions: Dictionary = {}
	for file: String in ResourceLoader.list_directory("res://data/enemies"):
		if file.ends_with(".tres"):
			var enemy: EnemyData = load("res://data/enemies/" + file) as EnemyData
			enemy_factions[enemy.id] = enemy.faction_id
	for resource: Resource in QuestManager.catalog.entries():
		var quest: QuestData = resource as QuestData
		var giver: NpcData = WorldDB.get_npc(quest.giver_npc_id)
		var giver_faction: FactionData = FactionManager.get_faction(giver.faction_id)
		for objective: QuestObjective in quest.objectives:
			if objective is KillObjective:
				for enemy_id: StringName in (objective as KillObjective).enemy_ids:
					var victim: StringName = enemy_factions.get(enemy_id, &"")
					assert_ne(victim, giver_faction.id, "%s targets its own faction" % quest.id)
					assert_false(giver_faction.allies.has(victim), "%s targets an ally" % quest.id)
