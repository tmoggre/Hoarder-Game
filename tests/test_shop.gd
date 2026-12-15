extends GutTest
## Shop prices (buy markup, sell multipliers), buying and selling all-or-nothing, and restocking.

var catalog: ItemCatalog
var inventory: PlayerInventory
var wallet: Wallet
var general: ShopState
var jeweler: ShopState


func before_each() -> void:
	catalog = WorldFixtures.catalog()
	inventory = PlayerInventory.new(catalog)
	wallet = Wallet.new(1000)
	general = ShopState.new(WorldFixtures.general_store(), catalog)
	jeweler = ShopState.new(WorldFixtures.jeweler(), catalog)


func test_buy_price_is_base_value_times_markup() -> void:
	assert_eq(ShopPricing.buy_price(catalog.get_item(&"potion"), general.data), 32, "25 * 1.25 = 31.25, rounded up")
	assert_eq(ShopPricing.buy_price(catalog.get_item(&"sword"), general.data), 150)
	var shop: ShopData = WorldFixtures.general_store()
	shop.buy_markup = 2.0
	assert_eq(ShopPricing.buy_price(catalog.get_item(&"ore"), shop), 20)


func test_sell_price_is_base_value_times_category_multiplier_times_half() -> void:
	assert_eq(ShopPricing.sell_price(catalog.get_item(&"gem"), general.data), 50, "100 * 1.0 * 0.5")
	assert_eq(ShopPricing.sell_price(catalog.get_item(&"gem"), jeweler.data), 80, "100 * 1.6 * 0.5")
	assert_eq(ShopPricing.sell_price(catalog.get_item(&"ore"), jeweler.data), 5, "categories not listed use 1.0")
	assert_eq(ShopPricing.sell_price(catalog.get_item(&"odd"), general.data), 1, "3 * 0.5 = 1.5, rounded down")


func test_selling_never_pays_more_than_buying() -> void:
	for item_id: StringName in catalog.ids():
		var item: ItemData = catalog.get_item(item_id)
		assert_lte(ShopPricing.sell_price(item, general.data), ShopPricing.buy_price(item, general.data), String(item_id))


func test_specialist_pays_more_for_its_category() -> void:
	inventory.add(&"gem", 2)
	assert_eq(general.sell(&"gem", 1, inventory, wallet), ShopState.Result.OK)
	var after_general: int = wallet.amount
	assert_eq(jeweler.sell(&"gem", 1, inventory, wallet), ShopState.Result.OK)
	assert_eq(after_general, 1050)
	assert_eq(wallet.amount, 1130)
	assert_gt(wallet.amount - after_general, after_general - 1000)


func test_buy_takes_money_adds_items_and_lowers_stock() -> void:
	assert_eq(general.buy(&"potion", 2, inventory, wallet), ShopState.Result.OK)
	assert_eq(wallet.amount, 1000 - 64)
	assert_eq(inventory.count_of(&"potion"), 2)
	assert_eq(general.stock_of(&"potion"), 3)


func test_buy_fails_without_taking_anything() -> void:
	wallet = Wallet.new(40)
	assert_eq(general.buy(&"potion", 2, inventory, wallet), ShopState.Result.NOT_ENOUGH_MONEY)
	assert_eq(general.buy(&"potion", 6, inventory, Wallet.new(9999)), ShopState.Result.OUT_OF_STOCK)
	assert_eq(general.buy(&"gem", 1, inventory, wallet), ShopState.Result.NOT_STOCKED)
	assert_eq(general.buy(&"nope", 1, inventory, wallet), ShopState.Result.UNKNOWN_ITEM)
	assert_eq(general.buy(&"potion", 0, inventory, wallet), ShopState.Result.BAD_COUNT)
	assert_eq(wallet.amount, 40)
	assert_eq(inventory.count_of(&"potion"), 0)
	assert_eq(general.stock_of(&"potion"), 5)


func test_buy_fails_when_the_bag_is_full() -> void:
	for i: int in PlayerInventory.HOTBAR_SIZE + PlayerInventory.MAIN_SIZE:
		inventory.add(&"gem", 99)
	assert_eq(general.buy(&"sword", 1, inventory, wallet), ShopState.Result.NO_ROOM)
	assert_eq(wallet.amount, 1000)
	assert_eq(general.stock_of(&"sword"), 2)


func test_any_shop_buys_any_item_with_value() -> void:
	inventory.add(&"ore", 10)
	assert_eq(jeweler.sell(&"ore", 10, inventory, wallet), ShopState.Result.OK, "the jeweler stocks nothing but buys ore")
	assert_eq(wallet.amount, 1050)
	assert_eq(inventory.count_of(&"ore"), 0)


func test_sell_fails_without_taking_anything() -> void:
	inventory.add(&"ore", 2)
	inventory.add(&"rock", 5)
	assert_eq(general.sell(&"ore", 3, inventory, wallet), ShopState.Result.NOT_ENOUGH_ITEMS)
	assert_eq(general.sell(&"rock", 1, inventory, wallet), ShopState.Result.WORTHLESS)
	assert_eq(inventory.count_of(&"ore"), 2)
	assert_eq(inventory.count_of(&"rock"), 5)
	assert_eq(wallet.amount, 1000)


func test_buy_and_sell_emit_changed() -> void:
	watch_signals(general)
	general.buy(&"potion", 1, inventory, wallet)
	general.sell(&"potion", 1, inventory, wallet)
	assert_signal_emit_count(general, "changed", 2)


func test_restock_after_restock_hours() -> void:
	general.buy(&"potion", 5, inventory, wallet)
	assert_eq(general.stock_of(&"potion"), 0)
	general.tick_hour()
	general.tick_hour()
	assert_eq(general.stock_of(&"potion"), 0, "2 of 3 hours")
	general.tick_hour()
	assert_eq(general.stock_of(&"potion"), 5, "full after 3 hours")
	assert_false(general.restock_in.has(&"potion"))


func test_restock_timer_starts_at_the_first_sale() -> void:
	general.buy(&"potion", 1, inventory, wallet)
	general.tick_hour()
	general.tick_hour()
	general.buy(&"potion", 1, inventory, wallet)
	general.tick_hour()
	assert_eq(general.stock_of(&"potion"), 5)


func test_save_round_trip() -> void:
	general.buy(&"potion", 4, inventory, wallet)
	general.tick_hour()
	var data: Dictionary = JSON.parse_string(JSON.stringify(general.to_save_dict()))
	var loaded := ShopState.new(WorldFixtures.general_store(), catalog)
	loaded.load_save_dict(data)
	assert_eq(loaded.stock_of(&"potion"), 1)
	assert_eq(loaded.stock_of(&"sword"), 2)
	assert_eq(loaded.restock_in.get(&"potion", 0), 2)


func test_load_skips_items_no_longer_stocked_and_clamps() -> void:
	general.load_save_dict({"stock": {"potion": 99, "gem": 3}, "restock_in": {"gem": 4}})
	assert_eq(general.stock_of(&"potion"), 5)
	assert_false(general.stock_left.has(&"gem"))
	assert_true(general.restock_in.is_empty())


func test_world_time_restocks_shops_through_shop_db() -> void:
	var shop_id: StringName = ShopDB.catalog.ids()[0]
	var shop: ShopState = ShopDB.state(shop_id)
	var entry: ShopStockEntry = shop.data.stock[0]
	var rich := Wallet.new(1000000)
	var bag := PlayerInventory.new(ItemDB.catalog)
	assert_eq(shop.buy(entry.item_id, 1, bag, rich), ShopState.Result.OK)
	for i: int in entry.restock_hours:
		WorldTime.clock.advance_minutes(60.0)
	assert_eq(shop.stock_of(entry.item_id), entry.count)
	ShopDB.reset()
	Economy.reset()
	FactionManager.reset()
