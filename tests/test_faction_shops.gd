extends GutTest
## Shops with factions and the economy: reputation prices, Hostile refusal, reputation-locked stock,
## monopolies, stock added by world events and economy prices.

var catalog: ItemCatalog
var book: FactionBook
var market: Market
var inventory: PlayerInventory
var wallet: Wallet
var general: ShopState
var jeweler: ShopState


func before_each() -> void:
	catalog = WorldFixtures.catalog()
	book = FactionFixtures.book()
	market = FactionFixtures.market()
	inventory = PlayerInventory.new(catalog)
	wallet = Wallet.new(5000)
	var general_data: ShopData = WorldFixtures.general_store()
	var locked := ShopStockEntry.create(&"odd", 3, 6)
	locked.min_tier = Reputation.Tier.HONORED
	general_data.stock.append(locked)
	general_data.stock.append(ShopStockEntry.create(&"ore", 10, 6))
	general = ShopState.new(general_data, catalog, market, book)
	var jeweler_data: ShopData = WorldFixtures.jeweler()
	jeweler_data.stock = [ShopStockEntry.create(&"ore", 20, 6)]
	jeweler = ShopState.new(jeweler_data, catalog, market, book)


func test_shops_know_their_faction() -> void:
	assert_eq(general.faction_id(), &"guild")
	assert_eq(jeweler.faction_id(), &"miners")


func test_buy_price_uses_the_reputation_multiplier() -> void:
	assert_eq(general.buy_price(&"potion"), 32, "Neutral: 25 * 1.25 * 1.0 = 31.25 -> 32")
	book.set_value(&"guild", 30.0)
	assert_eq(general.buy_price(&"potion"), 29, "Friendly: 25 * 1.25 * 0.9 = 28.1 -> 29")
	book.set_value(&"guild", 80.0)
	assert_eq(general.buy_price(&"potion"), 25, "Honored: 25 * 1.25 * 0.8 = 25")
	book.set_value(&"guild", -20.0)
	assert_eq(general.buy_price(&"potion"), 41, "Unfriendly: 25 * 1.25 * 1.3 = 40.6 -> 41")


func test_hostile_factions_refuse_to_trade() -> void:
	inventory.add(&"potion", 2)
	book.set_value(&"guild", -60.0)
	assert_false(general.can_trade())
	assert_eq(general.buy(&"potion", 1, inventory, wallet), ShopState.Result.REFUSED)
	assert_eq(general.sell(&"potion", 1, inventory, wallet), ShopState.Result.REFUSED)
	assert_eq(wallet.amount, 5000)
	assert_eq(inventory.count_of(&"potion"), 2)


func test_stock_needs_the_entry_tier() -> void:
	assert_eq(general.locked_count(), 1)
	assert_false(general.visible_entries().any(func(e: ShopStockEntry) -> bool: return e.item_id == &"odd"))
	assert_eq(general.buy(&"odd", 1, inventory, wallet), ShopState.Result.LOCKED)
	book.set_value(&"guild", 75.0)
	assert_eq(general.locked_count(), 0)
	assert_eq(general.buy(&"odd", 1, inventory, wallet), ShopState.Result.OK)


func test_monopoly_items_are_only_stocked_by_the_owner_at_a_markup() -> void:
	assert_false(general.is_stocked(&"ore"), "ore is a miners' monopoly, so the guild's store drops it")
	assert_eq(general.buy(&"ore", 1, inventory, wallet), ShopState.Result.NOT_STOCKED)
	assert_true(jeweler.is_stocked(&"ore"))
	assert_true(jeweler.has_monopoly(&"ore"))
	assert_eq(jeweler.buy_price(&"ore"), 19, "10 * 1.25 * 1.5 = 18.75 -> 19")
	inventory.add(&"ore", 5)
	assert_eq(general.sell(&"ore", 5, inventory, wallet), ShopState.Result.OK, "other shops still buy it")


func test_angry_owner_refuses_its_monopoly_item() -> void:
	for i: int in 11:
		book.record_kill(&"miners")
	assert_eq(book.tier_of(&"miners"), Reputation.Tier.HOSTILE)
	assert_eq(jeweler.buy(&"ore", 1, inventory, wallet), ShopState.Result.REFUSED)
	assert_false(general.is_stocked(&"ore"), "and nobody else sells it")


func test_world_event_stock_breaks_a_monopoly_and_is_saved() -> void:
	general.add_extra_stock(ShopStockEntry.create(&"ore", 8, 24))
	assert_true(general.is_stocked(&"ore"))
	assert_eq(general.stock_of(&"ore"), 8)
	assert_false(general.has_monopoly(&"ore"))
	assert_eq(general.buy_price(&"ore"), 13, "no monopoly markup: 10 * 1.25 = 12.5 -> 13")
	assert_eq(general.buy(&"ore", 3, inventory, wallet), ShopState.Result.OK)
	var data: Dictionary = JSON.parse_string(JSON.stringify(general.to_save_dict()))
	var loaded := ShopState.new(general.data, catalog, market, book)
	loaded.load_save_dict(data)
	assert_true(loaded.is_stocked(&"ore"))
	assert_eq(loaded.stock_of(&"ore"), 5)
	assert_eq(loaded.restock_in.get(&"ore", 0), 24)


func test_prices_follow_the_economy() -> void:
	market.set_supply(&"potion", 25.0)
	assert_eq(general.buy_price(&"potion"), 63, "50 * 1.25 = 62.5 -> 63")
	assert_eq(general.sell_price(&"potion"), 25, "50 * 0.5")
	market.set_supply(&"gem", 0.0)
	assert_eq(jeweler.sell_price(&"gem"), 320, "400 * 1.6 * 0.5")


func test_selling_never_pays_more_than_buying_at_any_tier() -> void:
	for value: float in [-40.0, 0.0, 40.0, 100.0]:
		book.set_value(&"guild", value)
		for item_id: StringName in catalog.ids():
			assert_lte(general.sell_price(item_id), general.buy_price(item_id), "%s at %d" % [item_id, value])
