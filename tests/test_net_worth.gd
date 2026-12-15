extends GutTest
## Net worth: count x value over storage, carried items and equipment, plus the wallet.

var catalog: ItemCatalog


func before_each() -> void:
	catalog = BaseFixtures.catalog()


func test_calculate_sums_inventories_and_wallet() -> void:
	var a := Inventory.new(catalog, 3)
	a.add(&"wood", 10)
	a.add(&"gem", 2)
	var b := Inventory.new(catalog, 1)
	b.add(&"sword", 1)
	var inventories: Array[Inventory] = [a, b]
	assert_eq(NetWorth.calculate(inventories, 50, catalog), 10 * 2 + 2 * 200 + 100 + 50)


func test_calculate_uses_a_price_source() -> void:
	var a := Inventory.new(catalog, 1)
	a.add(&"wood", 10)
	var inventories: Array[Inventory] = [a]
	assert_eq(NetWorth.calculate(inventories, 0, catalog, func(_id: StringName) -> int: return 7), 70)


func test_unknown_items_are_worth_nothing() -> void:
	assert_eq(NetWorth.value_of(&"nope", catalog), 0)


func test_breakdown_parts_add_up() -> void:
	var pinv := PlayerInventory.new(catalog)
	pinv.add(&"wood", 5)
	var equipment := Equipment.new(catalog)
	equipment.set_stack(0, ItemStack.new(&"helmet", 1))
	var storage := BaseStorage.new(catalog, 1, 9)
	storage.add(&"gem", 1)
	var equipped: Array[Inventory] = [equipment]
	var parts: Dictionary = NetWorth.breakdown(pinv.sections(), equipped, storage.containers, 30, catalog)
	assert_eq(parts["carried"], 10)
	assert_eq(parts["equipped"], 50)
	assert_eq(parts["stored"], 200)
	assert_eq(parts["wallet"], 30)
	assert_eq(parts["total"], 290)


func test_base_manager_counts_storage_players_and_wallet_and_signals_changes() -> void:
	var saved_base: Dictionary = BaseManager.to_save_dict()
	var saved_wallet: int = GameState.wallet
	BaseManager.reset()
	Economy.reset()
	GameState.wallet = 0
	var player: Player = preload("res://scenes/player/player.tscn").instantiate()
	add_child_autofree(player)
	await wait_physics_frames(1)
	watch_signals(Events)
	var before: int = BaseManager.recalculate()
	BaseManager.storage.add(&"automaton", 1)
	player.inventory.add(&"wood", 10)
	GameState.wallet = 25
	var after: int = BaseManager.recalculate()
	var automaton: int = ItemDB.get_item(&"automaton").base_value
	assert_eq(after - before, automaton + 10 * ItemDB.get_item(&"wood").base_value + 25)
	assert_signal_emitted(Events, "net_worth_changed")
	BaseManager.load_save_dict(saved_base)
	GameState.wallet = saved_wallet
