extends GutTest
## Checks the upgrade tracks in res://data/upgrades/ load and are consistent.

const TRACKS: Dictionary[StringName, StringName] = {
	&"melee_damage": &"melee_damage",
	&"ranged_damage": &"ranged_damage",
	&"armor": &"defense",
	&"max_hp": &"max_hp",
	&"max_stamina": &"max_stamina",
}


func test_five_tracks_with_ten_levels() -> void:
	var catalog: UpgradeCatalog = UpgradeDB.catalog
	assert_eq(catalog.size(), TRACKS.size())
	for upgrade_id: StringName in TRACKS:
		var upgrade: UpgradeData = catalog.get_upgrade(upgrade_id)
		assert_not_null(upgrade, "%s exists" % upgrade_id)
		if upgrade == null:
			continue
		assert_eq(upgrade.stat, TRACKS[upgrade_id], "%s raises %s" % [upgrade_id, TRACKS[upgrade_id]])
		assert_eq(upgrade.max_level, 10)
		assert_eq(upgrade.costs.size(), upgrade.max_level, "%s has one cost per level" % upgrade_id)
		assert_gt(upgrade.value_per_level, 0.0)
		assert_ne(upgrade.display_name, "")


func test_costs_are_valid_and_mix_money_and_materials() -> void:
	for upgrade: UpgradeData in UpgradeDB.catalog.ordered():
		var kinds: Dictionary[String, bool] = {}
		for i: int in upgrade.costs.size():
			var cost: UpgradeCost = upgrade.costs[i]
			assert_not_null(cost, "%s level %d has a cost" % [upgrade.id, i + 1])
			if cost == null:
				continue
			assert_false(cost.is_free(), "%s level %d is not free" % [upgrade.id, i + 1])
			assert_gte(cost.money, 0)
			for item_id: StringName in cost.material_totals():
				assert_true(ItemDB.has_item(item_id), "%s level %d needs known item %s" % [upgrade.id, i + 1, item_id])
			var has_money: bool = cost.money > 0
			var has_materials: bool = not cost.material_totals().is_empty()
			kinds["both" if has_money and has_materials else ("money" if has_money else "materials")] = true
		assert_eq(kinds.size(), 3, "%s has money-only, materials-only and mixed levels" % upgrade.id)


func test_stats_are_known() -> void:
	for upgrade: UpgradeData in UpgradeDB.catalog.ordered():
		assert_has(Stats.STAT_NAMES, upgrade.stat, "%s raises a known stat" % upgrade.id)


func test_file_names_match_ids() -> void:
	for upgrade: UpgradeData in UpgradeDB.catalog.ordered():
		assert_eq(upgrade.resource_path.get_file().get_basename(), String(upgrade.id))
