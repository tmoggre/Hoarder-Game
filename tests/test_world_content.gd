extends GutTest
## Phase 5 content: shops, NPCs, quests, activities, the overworld chunks and map, and the underwater level.

const ENEMIES_DIR := "res://data/enemies"
const LOOT_DIR := "res://data/loot_tables"
const MAP: WorldMapData = preload("res://data/world/overworld_map.tres")


func _enemy_exists(enemy_id: StringName) -> bool:
	return ResourceLoader.exists("%s/%s.tres" % [ENEMIES_DIR, enemy_id])


func test_three_shops_with_known_stock_and_a_specialty_each() -> void:
	assert_gte(ShopDB.catalog.size(), 3)
	for resource: Resource in ShopDB.catalog.entries():
		var shop: ShopData = resource
		assert_ne(shop.display_name, "", "%s has a name" % shop.id)
		assert_gt(shop.stock.size(), 0, "%s sells something" % shop.id)
		for entry: ShopStockEntry in shop.stock:
			assert_true(ItemDB.has_item(entry.item_id), "%s stocks known item %s" % [shop.id, entry.item_id])
			assert_gt(entry.count, 0)
			assert_gt(entry.restock_hours, 0)
		var best: float = 1.0
		for category: int in shop.category_multipliers:
			best = maxf(best, shop.category_multipliers[category])
		assert_gt(best, 1.0, "%s pays more for some category" % shop.id)


func test_npcs_reference_known_shops_and_activities() -> void:
	for resource: Resource in WorldDB.npcs.entries():
		var npc: NpcData = resource
		assert_ne(npc.display_name, "", "%s has a name" % npc.id)
		assert_not_null(npc.dialogue, "%s has dialogue" % npc.id)
		if npc.shop_id != &"":
			assert_true(ShopDB.catalog.has_id(npc.shop_id), "%s runs known shop %s" % [npc.id, npc.shop_id])
		if npc.activity_id != &"":
			assert_true(WorldDB.activities.has_id(npc.activity_id), "%s offers known activity %s" % [npc.id, npc.activity_id])


func test_quests_reference_known_npcs_items_and_enemies() -> void:
	var givers: Dictionary[StringName, bool] = {}
	var has_gather: bool = false
	var has_kill: bool = false
	for resource: Resource in QuestManager.catalog.entries():
		var quest: QuestData = resource
		assert_true(WorldDB.npcs.has_id(quest.giver_npc_id), "%s giver exists" % quest.id)
		givers[quest.giver_npc_id] = true
		assert_gt(quest.objectives.size(), 0, "%s has objectives" % quest.id)
		for objective: QuestObjective in quest.objectives:
			assert_gt(objective.count, 0)
			if objective is GatherObjective:
				has_gather = true
				assert_true(ItemDB.has_item((objective as GatherObjective).item_id), "%s gathers a known item" % quest.id)
			elif objective is KillObjective:
				has_kill = true
				for enemy_id: StringName in (objective as KillObjective).enemy_ids:
					assert_true(_enemy_exists(enemy_id), "%s targets known enemy %s" % [quest.id, enemy_id])
		for stack: ItemStack in quest.reward_stacks():
			assert_true(ItemDB.has_item(stack.item_id), "%s rewards a known item" % quest.id)
		if quest.requires_quest_id != &"":
			assert_true(QuestManager.catalog.has_id(quest.requires_quest_id), "%s requirement exists" % quest.id)
	assert_true(has_gather and has_kill, "content has gather and kill quests")
	assert_gte(givers.size(), 3, "at least 3 quest NPCs")


func test_quest_only_items_come_only_from_quests() -> void:
	var quest_only: Array[StringName] = []
	for id: StringName in ItemDB.catalog.ids():
		if ItemDB.get_item(id).quest_only:
			quest_only.append(id)
	assert_gte(quest_only.size(), 3, "special quest loot exists")
	var rewarded: Dictionary[StringName, bool] = {}
	for resource: Resource in QuestManager.catalog.entries():
		for stack: ItemStack in (resource as QuestData).reward_stacks():
			rewarded[stack.item_id] = true
	for id: StringName in quest_only:
		assert_true(rewarded.has(id), "%s is a quest reward" % id)
	for file: String in ResourceLoader.list_directory(LOOT_DIR):
		var table: LootTable = load(LOOT_DIR.path_join(file)) as LootTable
		if table == null:
			continue
		for entry: LootEntry in table.entries + table.guaranteed:
			assert_false(entry.item_id in quest_only, "%s does not drop quest item %s" % [file, entry.item_id])
	for resource: Resource in ShopDB.catalog.entries():
		for entry: ShopStockEntry in (resource as ShopData).stock:
			assert_false(entry.item_id in quest_only, "%s does not sell quest item %s" % [resource.get(&"id"), entry.item_id])


func test_activities_have_scenes() -> void:
	assert_gte(WorldDB.activities.size(), 2)
	for resource: Resource in WorldDB.activities.entries():
		var activity: ActivityData = resource
		var scene: PackedScene = load(activity.scene_path) as PackedScene
		assert_not_null(scene, "%s scene loads" % activity.id)
		if scene != null:
			var node: Node = scene.instantiate()
			assert_true(node is Minigame, "%s is a Minigame" % activity.id)
			node.free()
	var fishing: FishingActivity = WorldDB.get_activity(&"fishing") as FishingActivity
	assert_not_null(fishing.loot_table)
	var delivery: DeliveryActivity = WorldDB.get_activity(&"delivery_run") as DeliveryActivity
	assert_not_null(MAP.marker(delivery.destination_marker_id), "delivery destination is on the map")


func test_underwater_enemies_exist_with_loot() -> void:
	for type: String in ["crab", "eel", "puffer"]:
		for tier: int in [1, 2]:
			var data: EnemyData = load("%s/%s_t%d.tres" % [ENEMIES_DIR, type, tier])
			assert_not_null(data)
			assert_eq(data.faction_id, &"sea")
			assert_not_null(data.loot_table)


func test_map_markers_reference_known_ids() -> void:
	assert_gt(MAP.size_pixels.x, 0.0)
	assert_not_null(MAP.texture)
	var kinds: Dictionary[int, bool] = {}
	for marker: MapMarkerData in MAP.markers:
		kinds[marker.kind] = true
		assert_true(Rect2(Vector2.ZERO, MAP.size_pixels).has_point(marker.position), "%s is on the map" % marker.id)
		match marker.kind:
			MapMarkerData.Kind.SHOP:
				assert_true(ShopDB.catalog.has_id(marker.ref_id), "%s shop exists" % marker.id)
			MapMarkerData.Kind.NPC:
				assert_true(WorldDB.npcs.has_id(marker.ref_id), "%s NPC exists" % marker.id)
			MapMarkerData.Kind.ENEMY_AREA:
				for enemy_id: StringName in marker.enemy_ids:
					assert_true(_enemy_exists(enemy_id), "%s enemy %s exists" % [marker.id, enemy_id])
	for kind: int in [MapMarkerData.Kind.SHOP, MapMarkerData.Kind.WHIRLPOOL, MapMarkerData.Kind.ENEMY_AREA, MapMarkerData.Kind.TOWN]:
		assert_true(kinds.has(kind), "the map has a %s marker" % MapMarkerData.Kind.keys()[kind])


## Loads every chunk scene and counts what the content pass asks for.
func test_overworld_chunks_hold_the_content_pass() -> void:
	var counts: Dictionary[String, int] = {}
	var tiers: Dictionary[int, bool] = {}
	var npcs: Dictionary[StringName, bool] = {}
	var whirlpool_on_deep_water: bool = false
	var holder := Node2D.new()
	add_child_autofree(holder)
	for cy: int in 3:
		for cx: int in 4:
			var path: String = "res://scenes/world/chunks/chunk_%d_%d.tscn" % [cx, cy]
			assert_true(ResourceLoader.exists(path), "%s exists" % path)
			var chunk: Node2D = (load(path) as PackedScene).instantiate()
			holder.add_child(chunk)
			var ground: TileMapLayer = chunk.get_node(^"Ground")
			assert_eq(ground.get_used_rect().size, Vector2i(64, 64), "%s is 64x64 tiles" % path)
			for child: Node in chunk.get_children():
				if child is Building:
					counts["building"] = counts.get("building", 0) + 1
				elif child is Npc:
					npcs[(child as Npc).data.id] = true
				elif child is EnemySpawner:
					tiers[(child as EnemySpawner).enemy_data.tier] = true
					counts["spawner"] = counts.get("spawner", 0) + 1
				elif child is Whirlpool:
					var whirlpool: Whirlpool = child
					assert_true(ResourceLoader.exists(whirlpool.level_scene), "whirlpool leads to a level")
					var cell: Vector2i = ground.local_to_map(whirlpool.position)
					var data: TileData = ground.get_cell_tile_data(cell)
					whirlpool_on_deep_water = data != null and bool(data.get_custom_data(&"is_deep"))
				elif child is Chest:
					counts["chest"] = counts.get("chest", 0) + 1
				elif child is ActivitySpot:
					counts["activity"] = counts.get("activity", 0) + 1
			chunk.free()
	assert_gte(counts.get("building", 0), 4, "town buildings")
	assert_true(whirlpool_on_deep_water, "the whirlpool is in deep water")
	assert_true(tiers.has(1) and tiers.has(2), "enemy tiers 1 and 2")
	assert_gte(counts.get("chest", 0), 3)
	assert_gte(counts.get("activity", 0), 1)
	for resource: Resource in WorldDB.npcs.entries():
		assert_true(npcs.has(resource.get(&"id")), "%s is placed in the world" % resource.get(&"id"))
