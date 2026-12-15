extends GutTest
## PlayerUpgrades, UpgradeData, UpgradeCost and Wallet without a scene: exact costs, failures,
## max level, stacking with gear (formula in guide section 5.3) and saving.

const FLAT := StatModifier.Kind.FLAT
const PERCENT := StatModifier.Kind.PERCENT

var catalog: UpgradeCatalog
var items: ItemCatalog
var upgrades: PlayerUpgrades
var wallet: Wallet
var inventory: PlayerInventory
var stats: StatBlock


func before_each() -> void:
	catalog = UpgradeFixtures.catalog()
	items = ItemFixtures.catalog()
	upgrades = PlayerUpgrades.new(catalog)
	wallet = Wallet.new(1000)
	inventory = PlayerInventory.new(items)
	var base: Dictionary[StringName, float] = {&"melee_damage": 0.0, &"defense": 0.0, &"max_stamina": 100.0}
	stats = StatBlock.new(base)
	upgrades.bind_stats(stats)


# --- buying ---

func test_money_only_level_deducts_exact_money() -> void:
	inventory.add(&"iron", 20)
	assert_true(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(upgrades.level_of(&"melee"), 1)
	assert_eq(wallet.amount, 900)
	assert_eq(inventory.count_of(&"iron"), 20, "no materials taken")


func test_materials_only_level_takes_exact_materials() -> void:
	upgrades.set_level(&"melee", 1)
	inventory.add(&"iron", 7)
	assert_true(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(upgrades.level_of(&"melee"), 2)
	assert_eq(inventory.count_of(&"iron"), 2)
	assert_eq(wallet.amount, 1000, "no money taken")


func test_money_and_materials_level_takes_both() -> void:
	upgrades.set_level(&"melee", 2)
	inventory.add(&"stone", 3)
	assert_true(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(wallet.amount, 950)
	assert_eq(inventory.count_of(&"stone"), 1)


func test_materials_come_from_every_section() -> void:
	upgrades.set_level(&"melee", 1)
	inventory.hotbar.set_stack(0, ItemStack.new(&"iron", 2))
	inventory.main.set_stack(5, ItemStack.new(&"iron", 3))
	assert_true(upgrades.can_buy(&"melee", wallet, inventory))
	assert_true(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(inventory.count_of(&"iron"), 0)


func test_repeated_material_ids_add_up() -> void:
	inventory.add(&"wood", 4)
	assert_false(upgrades.can_buy(&"stamina", wallet, inventory), "needs 3 + 2 wood")
	inventory.add(&"wood", 1)
	assert_true(upgrades.buy(&"stamina", wallet, inventory))
	assert_eq(inventory.count_of(&"wood"), 0)


func test_fails_without_enough_money_and_takes_nothing() -> void:
	wallet = Wallet.new(99)
	assert_false(upgrades.can_buy(&"melee", wallet, inventory))
	assert_false(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(wallet.amount, 99)
	assert_eq(upgrades.level_of(&"melee"), 0)


func test_fails_without_enough_materials_and_takes_nothing() -> void:
	upgrades.set_level(&"melee", 1)
	inventory.add(&"iron", 4)
	assert_false(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(inventory.count_of(&"iron"), 4)
	assert_eq(upgrades.level_of(&"melee"), 1)


func test_fails_when_money_is_there_but_materials_are_not() -> void:
	upgrades.set_level(&"melee", 2)
	inventory.add(&"stone", 1)
	assert_false(upgrades.buy(&"melee", wallet, inventory))
	assert_eq(wallet.amount, 1000, "money is not taken when materials are missing")
	assert_eq(inventory.count_of(&"stone"), 1)


func test_stops_at_max_level() -> void:
	assert_true(upgrades.buy(&"armor", wallet, inventory))
	assert_true(upgrades.buy(&"armor", wallet, inventory))
	assert_true(upgrades.is_maxed(&"armor"))
	assert_null(upgrades.next_cost(&"armor"))
	assert_false(upgrades.can_buy(&"armor", wallet, inventory))
	assert_false(upgrades.buy(&"armor", wallet, inventory))
	assert_eq(upgrades.level_of(&"armor"), 2)
	assert_eq(wallet.amount, 980)
	assert_eq(stats.get_stat(&"defense"), 2.0)


func test_unknown_upgrade_cannot_be_bought() -> void:
	assert_false(upgrades.can_buy(&"nope", wallet, inventory))
	assert_false(upgrades.buy(&"nope", wallet, inventory))


func test_level_changed_signal() -> void:
	watch_signals(upgrades)
	upgrades.buy(&"armor", wallet, inventory)
	assert_signal_emitted_with_parameters(upgrades, "level_changed", [&"armor", 1])


# --- stats ---

func test_modifier_uses_upgrade_source_and_level() -> void:
	upgrades.set_level(&"melee", 3)
	var modifiers: Array[StatModifier] = stats.modifiers_from(&"upgrade_melee")
	assert_eq(modifiers.size(), 1, "one modifier per track, replaced on each level")
	assert_eq(modifiers[0].kind, PERCENT)
	assert_almost_eq(modifiers[0].value, 0.3, 0.0001)


func test_percent_upgrade_scales_held_weapon_and_survives_swaps() -> void:
	upgrades.set_level(&"melee", 2)
	stats.replace_source(&"held", [StatModifier.create(&"melee_damage", FLAT, 8.0)])
	# (0 + 8) * (1 + 0.2) = 9.6
	assert_almost_eq(stats.get_stat(&"melee_damage"), 9.6, 0.0001)
	stats.replace_source(&"held", [StatModifier.create(&"melee_damage", FLAT, 20.0)])
	assert_almost_eq(stats.get_stat(&"melee_damage"), 24.0, 0.0001, "swapping weapons keeps the bonus")
	stats.replace_source(&"held", [])
	assert_eq(stats.modifiers_from(&"upgrade_melee").size(), 1)


func test_flat_upgrade_combines_with_armor_and_percent_gear() -> void:
	upgrades.set_level(&"armor", 2)
	stats.replace_source(&"equip_helmet", [StatModifier.create(&"defense", FLAT, 3.0)])
	stats.replace_source(&"equip_accessory_1", [StatModifier.create(&"defense", PERCENT, 0.1)])
	# (0 + 3 helmet + 2 upgrade) * (1 + 0.1) = 5.5
	assert_almost_eq(stats.get_stat(&"defense"), 5.5, 0.0001)


func test_level_zero_removes_modifiers() -> void:
	upgrades.set_level(&"stamina", 2)
	assert_eq(stats.get_stat(&"max_stamina"), 120.0)
	upgrades.set_level(&"stamina", 0)
	assert_eq(stats.get_stat(&"max_stamina"), 100.0)
	assert_eq(stats.modifiers_from(&"upgrade_stamina").size(), 0)


func test_binding_late_applies_existing_levels() -> void:
	var fresh := PlayerUpgrades.new(catalog)
	fresh.set_level(&"armor", 2)
	var base: Dictionary[StringName, float] = {&"defense": 1.0}
	var block := StatBlock.new(base)
	fresh.bind_stats(block)
	assert_eq(block.get_stat(&"defense"), 3.0)


# --- saving ---

func test_save_round_trip() -> void:
	upgrades.set_level(&"melee", 2)
	upgrades.set_level(&"armor", 1)
	var data: Dictionary = JSON.parse_string(JSON.stringify(upgrades.to_save_dict()))
	var loaded := PlayerUpgrades.new(catalog)
	var base: Dictionary[StringName, float] = {&"defense": 0.0}
	var block := StatBlock.new(base)
	loaded.bind_stats(block)
	loaded.load_save_dict(data)
	assert_eq(loaded.level_of(&"melee"), 2)
	assert_eq(loaded.level_of(&"armor"), 1)
	assert_eq(loaded.level_of(&"stamina"), 0)
	assert_eq(block.get_stat(&"defense"), 1.0)


func test_save_stores_ids_and_levels_only() -> void:
	upgrades.set_level(&"armor", 1)
	assert_eq(upgrades.to_save_dict(), {"levels": {"armor": 1}})


func test_load_skips_unknown_ids_and_clamps_levels() -> void:
	upgrades.load_save_dict({"levels": {"armor": 99, "removed_upgrade": 3, "melee": -2}})
	assert_push_warning("unknown upgrade")
	assert_eq(upgrades.level_of(&"armor"), 2)
	assert_eq(upgrades.level_of(&"melee"), 0)


func test_load_replaces_previous_levels() -> void:
	upgrades.set_level(&"melee", 3)
	upgrades.load_save_dict({"levels": {"armor": 1}})
	assert_eq(upgrades.level_of(&"melee"), 0)
	assert_eq(stats.get_stat(&"melee_damage"), 0.0)


func test_load_of_old_save_without_upgrades() -> void:
	upgrades.set_level(&"melee", 1)
	upgrades.load_save_dict({})
	assert_eq(upgrades.level_of(&"melee"), 0)


# --- data ---

func test_cost_for_next_and_bonus_text() -> void:
	var melee: UpgradeData = catalog.get_upgrade(&"melee")
	assert_eq(melee.cost_for_next(0).money, 100)
	assert_eq(melee.cost_for_next(1).material_totals(), {&"iron": 5} as Dictionary[StringName, int])
	assert_null(melee.cost_for_next(3))
	assert_eq(melee.describe_value(0), "-")
	assert_eq(melee.describe_value(2), "+20%")
	assert_eq(melee.describe_bonus(2), "+20% melee damage")
	assert_eq(catalog.get_upgrade(&"armor").describe_value(2), "+2")
	assert_eq(melee.source(), &"upgrade_melee")


func test_missing_cost_entry_blocks_buying() -> void:
	var short: UpgradeData = UpgradeFixtures.upgrade(&"short", &"defense", FLAT, 1.0,
		[UpgradeCost.create(1)] as Array[UpgradeCost], 5)
	var local := UpgradeCatalog.new()
	local.register(short)
	var p := PlayerUpgrades.new(local)
	assert_true(p.buy(&"short", wallet, inventory))
	assert_false(p.buy(&"short", wallet, inventory), "level 2 has no cost entry")


func test_catalog_orders_by_sort_order() -> void:
	var ids: Array[StringName] = []
	for upgrade: UpgradeData in catalog.ordered():
		ids.append(upgrade.id)
	assert_eq(ids, [&"melee", &"armor", &"stamina"] as Array[StringName])


func test_wallet() -> void:
	var w := Wallet.new(50)
	watch_signals(w)
	assert_false(w.spend(51))
	assert_eq(w.amount, 50)
	assert_true(w.spend(50))
	assert_eq(w.amount, 0)
	w.add(30)
	assert_eq(w.amount, 30)
	assert_false(w.spend(-5))
	assert_signal_emit_count(w, "changed", 2)
