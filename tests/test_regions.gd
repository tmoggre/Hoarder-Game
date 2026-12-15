extends GutTest
## Regions and forage spawning: the smallest region wins, loot gets better away from the base,
## and the spawner drops region loot on open ground near players.

const TEST_MAP := preload("res://scenes/world/test_map.tscn")


func _region(id: StringName, rect: Rect2i, table: LootTable = null) -> RegionData:
	var region := RegionData.new()
	region.id = id
	region.rect_tiles = rect
	region.forage_table = table
	return region


func test_smallest_region_wins() -> void:
	var map := RegionMap.new([_region(&"world", Rect2i(0, 0, 100, 100)), _region(&"town", Rect2i(10, 10, 5, 5))], 16)
	assert_eq(map.region_at(Vector2(11 * 16 + 4, 12 * 16)).id, &"town")
	assert_eq(map.region_at(Vector2(50 * 16, 50 * 16)).id, &"world")
	assert_null(map.region_at(Vector2(-20, 0)))


func _average_value(table: LootTable) -> float:
	var total: float = 0.0
	var weights: float = 0.0
	for entry: LootEntry in table.entries:
		total += entry.weight * ItemDB.get_item(entry.item_id).base_value * (entry.min_count + entry.max_count) * 0.5
		weights += entry.weight
	return total / weights


func test_loot_is_better_further_from_the_base() -> void:
	var map: RegionMap = RegionMap.load_folder("res://data/regions")
	var town: RegionData = map.region_at(Vector2(92 * 16, 98 * 16))
	var hills: RegionData = map.region_at(Vector2(230 * 16, 100 * 16))
	assert_eq(town.id, &"town_meadow", "the base door is in the town meadow")
	assert_eq(hills.id, &"eastern_hills")
	assert_gt(_average_value(hills.forage_table), _average_value(town.forage_table) * 3.0)
	assert_gt(hills.enemy_min_tier, town.enemy_max_tier)
	for region: RegionData in map.regions:
		assert_not_null(region.forage_table, "%s has a forage table" % region.id)


func test_forager_spawns_region_loot_near_players() -> void:
	var level: Node2D = TEST_MAP.instantiate()
	add_child_autofree(level)
	var player: Player = get_tree().get_first_node_in_group(&"players") as Player
	var table := LootTable.new()
	var entry := LootEntry.new()
	entry.item_id = &"crystal_shard"
	table.entries = [entry]
	var region: RegionData = _region(&"test", Rect2i(-100, -100, 400, 400), table)
	region.forage_max = 3
	region.forage_interval = 0.05
	var spawner := ForageSpawner.new()
	spawner.region_map = RegionMap.new([region])
	spawner.entities = player.get_parent()
	spawner.spawn_radius_min = 32.0
	spawner.spawn_radius_max = 96.0
	add_child_autofree(spawner)
	await wait_physics_frames(60)
	var spawned: Array[Node] = get_tree().get_nodes_in_group(ForageSpawner.GROUP)
	assert_eq(spawned.size(), 3, "stops at forage_max")
	for node: Node in spawned:
		var pickup: Pickup = node as Pickup
		assert_eq(pickup.item_id, &"crystal_shard")
		assert_lte(pickup.global_position.distance_to(player.global_position), 140.0)
		assert_false(TerrainQuery.is_water_at(get_tree(), pickup.global_position), "not in water")
	player.global_position += Vector2(5000, 0)
	spawner.despawn_distance = 200.0
	await wait_physics_frames(2)
	for node: Node in spawned:
		assert_true(not is_instance_valid(node) or node.is_queued_for_deletion(), "far forage is removed")
