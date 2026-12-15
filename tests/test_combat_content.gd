extends GutTest
## Phase 3 content in res://data/: enemies, loot tables, weapons and accessories.

const TYPES: Array[String] = ["brute", "runner", "shooter", "tank"]


func _enemy(type: String, tier: int) -> EnemyData:
	return load("res://data/enemies/%s_t%d.tres" % [type, tier]) as EnemyData


func test_four_types_in_three_tiers_with_rising_hp_and_damage() -> void:
	for type: String in TYPES:
		var previous: EnemyData = null
		for tier: int in range(1, 4):
			var data: EnemyData = _enemy(type, tier)
			assert_not_null(data, "%s tier %d exists" % [type, tier])
			if data == null:
				continue
			assert_eq(data.tier, tier)
			assert_eq(data.id, StringName("%s_t%d" % [type, tier]))
			assert_not_null(data.loot_table, "%s has a loot table" % data.id)
			assert_not_null(data.texture, "%s has a sprite" % data.id)
			if previous != null:
				assert_gt(data.max_hp, previous.max_hp, "%s HP rises with tier" % data.id)
				assert_gt(data.damage, previous.damage, "%s damage rises with tier" % data.id)
			previous = data
	assert_true(_enemy("shooter", 1).is_ranged())


func test_loot_tables_reference_known_items() -> void:
	for file: String in ResourceLoader.list_directory("res://data/loot_tables"):
		var table: LootTable = load("res://data/loot_tables/" + file) as LootTable
		if table == null:
			continue
		for entry: LootEntry in table.entries + table.guaranteed:
			assert_true(ItemDB.has_item(entry.item_id), "%s drops known item %s" % [table.id, entry.item_id])
			assert_lte(entry.min_count, entry.max_count)


func test_weapons_have_attack_data() -> void:
	for id: StringName in ItemDB.catalog.ids():
		var item: ItemData = ItemDB.get_item(id)
		if not item.is_weapon():
			continue
		assert_not_null(item.weapon, "%s has weapon data" % id)
		if item.category == ItemData.Category.RANGED_WEAPON and item.weapon != null and item.weapon.ammo_id != &"":
			var ammo: ItemData = ItemDB.get_item(item.weapon.ammo_id)
			assert_not_null(ammo, "%s ammo exists" % id)
			assert_eq(ammo.category, ItemData.Category.AMMO)


func test_at_least_six_accessories_that_do_something() -> void:
	var count: int = 0
	var with_ability: int = 0
	for id: StringName in ItemDB.catalog.ids():
		var item: ItemData = ItemDB.get_item(id)
		if item.category != ItemData.Category.ACCESSORY:
			continue
		count += 1
		assert_true(not item.modifiers.is_empty() or item.ability != null, "%s does something" % id)
		if item.ability != null:
			with_ability += 1
	assert_gte(count, 6)
	assert_gte(with_ability, 3)
