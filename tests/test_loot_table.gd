extends GutTest
## Loot tables: weighted picks, counts, guaranteed drops, and the distribution over 10,000 rolls.

const ROLLS: int = 10000
const TOLERANCE: float = 0.02


func _table() -> LootTable:
	var table := LootTable.new()
	table.entries = [
		LootEntry.create(&"wood", 5.0, 1, 1),
		LootEntry.create(&"stone", 3.0, 1, 1),
		LootEntry.create(&"iron", 1.5, 1, 1),
		LootEntry.create(&"gold", 0.5, 1, 1),
	]
	table.nothing_weight = 2.0
	return table


func test_distribution_matches_weights_over_10000_rolls() -> void:
	var table: LootTable = _table()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var counts: Dictionary[StringName, int] = {&"wood": 0, &"stone": 0, &"iron": 0, &"gold": 0, &"nothing": 0}
	for i: int in ROLLS:
		var drops: Array[ItemStack] = table.roll(rng, 1)
		if drops.is_empty():
			counts[&"nothing"] += 1
		else:
			counts[drops[0].item_id] += 1
	var total: float = table.total_weight()
	var expected: Dictionary[StringName, float] = {
		&"wood": 5.0 / total, &"stone": 3.0 / total, &"iron": 1.5 / total, &"gold": 0.5 / total, &"nothing": 2.0 / total,
	}
	for key: StringName in expected:
		var share: float = float(counts[key]) / ROLLS
		assert_almost_eq(share, expected[key], TOLERANCE, "%s dropped %.3f, expected %.3f" % [key, share, expected[key]])


func test_pick_boundaries() -> void:
	var table: LootTable = _table()
	assert_eq(table.pick(0.0).item_id, &"wood")
	assert_eq(table.pick(4.99 / 12.0).item_id, &"wood")
	assert_eq(table.pick(5.01 / 12.0).item_id, &"stone")
	assert_null(table.pick(0.999), "the last part of the range is nothing")


func test_counts_stay_within_min_and_max() -> void:
	var table := LootTable.new()
	table.entries = [LootEntry.create(&"arrow", 1.0, 5, 15)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen_min: int = 1000
	var seen_max: int = 0
	for i: int in 500:
		var count: int = table.roll(rng, 1)[0].count
		seen_min = mini(seen_min, count)
		seen_max = maxi(seen_max, count)
	assert_eq(seen_min, 5)
	assert_eq(seen_max, 15)


func test_guaranteed_drops_always_come_and_stacks_merge() -> void:
	var table := LootTable.new()
	table.entries = [LootEntry.create(&"iron", 1.0, 1, 1)]
	table.guaranteed = [LootEntry.create(&"iron", 1.0, 2, 2), LootEntry.create(&"gold", 1.0, 1, 1)]
	var rng := RandomNumberGenerator.new()
	var drops: Array[ItemStack] = table.roll(rng, 3)
	assert_eq(drops.size(), 2)
	var by_id: Dictionary[StringName, int] = {}
	for stack: ItemStack in drops:
		by_id[stack.item_id] = stack.count
	assert_eq(by_id[&"iron"], 5, "2 guaranteed + 3 rolls")
	assert_eq(by_id[&"gold"], 1)


func test_empty_table_drops_nothing() -> void:
	var table := LootTable.new()
	assert_eq(table.roll(RandomNumberGenerator.new(), 5).size(), 0)
