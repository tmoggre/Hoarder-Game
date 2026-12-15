extends GutTest
## BaseStorage and BaseUpgrades: chests, resizing, deposits, upgrade costs and effects, saves.

var catalog: ItemCatalog


func before_each() -> void:
	catalog = BaseFixtures.catalog()


func test_add_fills_the_chosen_chest_first_then_the_others() -> void:
	var storage := BaseStorage.new(catalog, 2, 1)
	assert_eq(storage.add(&"wood", 150, 1), 0)
	assert_eq(storage.container(1).count_of(&"wood"), 99)
	assert_eq(storage.container(0).count_of(&"wood"), 51)
	assert_eq(storage.add(&"stone", 1), 1, "no room left")


func test_resize_adds_slots_and_chests_and_keeps_items() -> void:
	var storage := BaseStorage.new(catalog, 1, 2)
	storage.add(&"wood", 10)
	storage.resize(2, 5)
	assert_eq(storage.container_count(), 2)
	assert_eq(storage.container(0).size(), 5)
	assert_eq(storage.container(1).size(), 5)
	assert_eq(storage.count_of(&"wood"), 10)
	assert_true(storage.container(0).accepts_item(4, &"sword"), "new slots take any item")


func test_shrinking_never_drops_items() -> void:
	var storage := BaseStorage.new(catalog, 1, 4)
	storage.container(0).set_stack(3, ItemStack.new(&"gem", 2))
	storage.resize(1, 2)
	assert_eq(storage.container(0).size(), 4)
	assert_eq(storage.count_of(&"gem"), 2)


func test_deposit_materials_moves_only_those_categories() -> void:
	var storage := BaseStorage.new(catalog, 1, 9)
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 30)
	pinv.add(&"gem", 2)
	pinv.add(&"sword", 1)
	pinv.add(&"arrow", 50)
	var moved: int = storage.deposit_categories(pinv.sections(), [ItemData.Category.MATERIAL, ItemData.Category.VALUABLE])
	assert_eq(moved, 32)
	assert_eq(pinv.count_of(&"wood"), 0)
	assert_eq(pinv.count_of(&"gem"), 0)
	assert_eq(pinv.count_of(&"sword"), 1, "weapons stay")
	assert_eq(pinv.count_of(&"arrow"), 50, "ammo stays")
	assert_eq(storage.count_of(&"wood"), 30)


func test_deposit_leaves_what_does_not_fit() -> void:
	var storage := BaseStorage.new(catalog, 1, 1)
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 150)
	storage.deposit_categories(pinv.sections(), [ItemData.Category.MATERIAL])
	assert_eq(storage.count_of(&"wood"), 99)
	assert_eq(pinv.count_of(&"wood"), 51)


func test_storage_save_round_trip() -> void:
	var storage := BaseStorage.new(catalog, 2, 3)
	storage.add(&"wood", 5)
	storage.container(1).set_stack(2, ItemStack.new(&"gem", 1))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(storage.to_save_dict()))
	var loaded := BaseStorage.new(catalog, 1, 3)
	loaded.load_save_dict(saved)
	assert_eq(loaded.container_count(), 2, "saved chests are kept")
	assert_eq(loaded.count_of(&"wood"), 5)
	assert_eq(loaded.container(1).stack_at(2).item_id, &"gem")


func test_upgrade_takes_exact_cost_from_carried_then_storage() -> void:
	var upgrades := BaseUpgrades.new(BaseFixtures.config(), BaseFixtures.tracks())
	var storage := BaseStorage.new(catalog, 1, 9)
	var pinv := PlayerInventory.new(catalog)
	var wallet := Wallet.new(100)
	pinv.add(&"wood", 1)
	storage.add(&"wood", 5)
	var sources: Array[Inventory] = pinv.sections()
	sources.append_array(storage.containers)
	assert_true(upgrades.buy(&"chests", wallet, sources))
	assert_eq(wallet.amount, 80)
	assert_eq(pinv.count_of(&"wood"), 0, "carried wood is used first")
	assert_eq(storage.count_of(&"wood"), 3)
	assert_eq(upgrades.container_count(), 2)


func test_upgrade_takes_nothing_when_short() -> void:
	var upgrades := BaseUpgrades.new(BaseFixtures.config(), BaseFixtures.tracks())
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 2)
	var wallet := Wallet.new(100)
	assert_false(upgrades.buy(&"chests", wallet, pinv.sections()))
	assert_eq(wallet.amount, 100)
	assert_eq(pinv.count_of(&"wood"), 2)
	assert_eq(upgrades.level_of(&"chests"), 0)
	assert_false(upgrades.buy(&"storage", Wallet.new(5), pinv.sections()), "not enough money")


func test_storage_upgrades_add_slots_and_stop_at_max() -> void:
	var upgrades := BaseUpgrades.new(BaseFixtures.config(1, 4), BaseFixtures.tracks())
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"iron", 5)
	var wallet := Wallet.new(100)
	assert_eq(upgrades.slots_per_container(), 4)
	assert_true(upgrades.buy(&"storage", wallet, pinv.sections()))
	assert_eq(upgrades.slots_per_container(), 6)
	assert_true(upgrades.buy(&"storage", wallet, pinv.sections()))
	assert_eq(upgrades.slots_per_container(), 9)
	assert_true(upgrades.is_maxed(&"storage"))
	assert_false(upgrades.buy(&"storage", wallet, pinv.sections()))


func test_chest_count_is_capped_by_the_base() -> void:
	var upgrades := BaseUpgrades.new(BaseFixtures.config(1, 4, 3), BaseFixtures.tracks())
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 3)
	var wallet := Wallet.new(1000)
	assert_true(upgrades.buy(&"chests", wallet, pinv.sections()))
	assert_true(upgrades.buy(&"chests", wallet, pinv.sections()))
	assert_eq(upgrades.container_count(), 3)
	assert_false(upgrades.can_buy(&"chests", wallet, pinv.sections()), "the base has room for 3 chests")


func test_station_unlocks() -> void:
	var upgrades := BaseUpgrades.new(BaseFixtures.config(), BaseFixtures.tracks())
	assert_true(upgrades.is_station_unlocked(&""), "the inventory grid needs nothing")
	assert_false(upgrades.is_station_unlocked(&"forge"))
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"stone", 2)
	assert_true(upgrades.buy(&"forge", Wallet.new(0), pinv.sections()))
	assert_true(upgrades.is_station_unlocked(&"forge"))


func test_upgrade_save_round_trip_skips_unknown_ids() -> void:
	var upgrades := BaseUpgrades.new(BaseFixtures.config(), BaseFixtures.tracks())
	upgrades.set_level(&"storage", 2)
	upgrades.set_level(&"forge", 1)
	var saved: Dictionary = upgrades.to_save_dict()
	saved["levels"]["gone"] = 3
	var loaded := BaseUpgrades.new(BaseFixtures.config(), BaseFixtures.tracks())
	loaded.load_save_dict(saved)
	assert_eq(loaded.level_of(&"storage"), 2)
	assert_true(loaded.is_station_unlocked(&"forge"))
	assert_eq(loaded.level_of(&"gone"), 0)
