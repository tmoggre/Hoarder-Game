extends GutTest
## The living economy: price formula and clamps, supply ticks from sources and sinks, drift back to
## target, production multipliers, price history, the moving average and world events.

var market: Market


func before_each() -> void:
	market = FactionFixtures.market()


func test_price_formula() -> void:
	assert_almost_eq(EconomyMath.price(100.0, 100.0, 100.0), 100.0, 0.001, "at target: base value")
	assert_almost_eq(EconomyMath.price(100.0, 100.0, 25.0), 200.0, 0.001, "a quarter of the target: x2")
	assert_almost_eq(EconomyMath.price(100.0, 100.0, 400.0), 50.0, 0.001, "four times the target: x0.5")


func test_price_clamps_at_a_quarter_and_four_times() -> void:
	assert_almost_eq(EconomyMath.multiplier(100.0, 0.0), 4.0, 0.001, "no supply counts as 1, then clamps at 4")
	assert_almost_eq(EconomyMath.multiplier(100.0, 1.0), 4.0, 0.001, "sqrt(100) = 10, clamped to 4")
	assert_almost_eq(EconomyMath.multiplier(100.0, 6.25), 4.0, 0.001, "exactly 4")
	assert_almost_eq(EconomyMath.multiplier(100.0, 1600.0), 0.25, 0.001, "exactly 0.25")
	assert_almost_eq(EconomyMath.multiplier(100.0, 100000.0), 0.25, 0.001, "clamped to 0.25")


func test_market_prices_follow_supply() -> void:
	assert_almost_eq(market.price(&"gem"), 100.0, 0.001)
	market.set_supply(&"gem", 25.0)
	assert_almost_eq(market.price(&"gem"), 200.0, 0.001)
	market.set_supply(&"gem", 0.0)
	assert_almost_eq(market.price(&"gem"), 400.0, 0.001)
	market.set_supply(&"gem", 1000000.0)
	assert_almost_eq(market.price(&"gem"), 25.0, 0.001)
	assert_eq(market.price(&"nope"), 0.0, "unknown items cost nothing")


func test_items_start_at_their_target() -> void:
	assert_eq(market.supply_of(&"ore"), 200.0)
	assert_eq(market.supply_of(&"gem"), 100.0)


func test_balanced_sources_and_sinks_keep_supply_steady() -> void:
	for i: int in 48:
		market.tick_hour()
	assert_almost_eq(market.supply_of(&"ore"), 200.0, 0.001)


func test_sources_add_and_sinks_take_every_hour() -> void:
	market.add_source(FactionFixtures.source(&"gem_mine", &"gem", 2.0))
	market.add_sink(FactionFixtures.sink(&"potion_drinkers", &"potion", 3.0))
	market.tick_hour()
	assert_almost_eq(market.supply_of(&"gem"), 102.0, 0.001)
	assert_almost_eq(market.supply_of(&"potion"), 97.0, 0.001)
	for i: int in 100:
		market.tick_hour()
	assert_eq(market.supply_of(&"potion"), 0.0, "supply never goes below 0")


func test_disabled_sources_produce_nothing() -> void:
	market.set_source_enabled(&"mine", false)
	market.tick_hour()
	assert_almost_eq(market.supply_of(&"ore"), 196.0, 0.001, "only the sink works")
	assert_almost_eq(market.net_production(&"ore"), -4.0, 0.001)


func test_production_multiplier_lasts_its_hours() -> void:
	market.add_production_multiplier(&"ore", 2.0, 3)
	assert_almost_eq(market.net_production(&"ore"), 4.0, 0.001, "8 made, 4 used")
	for i: int in 3:
		market.tick_hour()
	assert_almost_eq(market.supply_of(&"ore"), 212.0, 0.001)
	assert_eq(market.production_multiplier(&"ore"), 1.0, "expired")
	market.tick_hour()
	assert_almost_eq(market.supply_of(&"ore"), 212.0, 0.001)


func test_trades_move_supply_and_unmanaged_items_drift_back() -> void:
	market.add_supply(&"gem", 60.0)
	assert_eq(market.supply_of(&"gem"), 160.0)
	assert_lt(market.price(&"gem"), 100.0, "players selling lowers the price")
	market.tick_hour()
	assert_almost_eq(market.supply_of(&"gem"), 160.0 - 60.0 * market.config.reversion_per_hour, 0.001)
	for i: int in 24 * 10:
		market.tick_hour()
	assert_almost_eq(market.supply_of(&"gem"), 100.0, 1.0, "back near the target after ten days")
	market.add_supply(&"ore", 50.0)
	market.tick_hour()
	assert_almost_eq(market.supply_of(&"ore"), 250.0, 0.001, "items with sources do not drift")


func test_history_records_a_price_every_24_ticks_and_keeps_30_days() -> void:
	for i: int in 23:
		market.tick_hour()
	assert_true(market.history_of(&"gem").is_empty())
	market.tick_hour()
	assert_eq(market.history_of(&"gem"), [100.0])
	assert_eq(market.days_recorded, 1)
	for i: int in 24 * 40:
		market.tick_hour()
	assert_eq(market.history_of(&"gem").size(), 30)


func test_smoothed_price_softens_a_spike() -> void:
	for i: int in 48:
		market.tick_hour()
	market.set_supply(&"gem", 25.0)
	assert_almost_eq(market.price(&"gem"), 200.0, 0.001)
	assert_almost_eq(market.smoothed_price(&"gem"), (100.0 + 100.0 + 200.0) / 3.0, 0.01, "two recorded days and today")
	var fresh: Market = FactionFixtures.market()
	assert_almost_eq(fresh.smoothed_price(&"gem"), 100.0, 0.001, "no history yet: the current price")


func test_disabling_a_source_raises_the_price_within_a_day() -> void:
	var event := WorldEventData.new()
	event.id = &"mine_blown"
	var effect := DisableSourceEffect.new()
	effect.source_id = &"mine"
	event.effects.append(effect)
	var before: float = market.price(&"ore")
	assert_true(market.fire_event(event))
	assert_false(market.is_source_enabled(&"mine"))
	var prices: Array[float] = []
	for day: int in 2:
		for hour: int in 24:
			market.tick_hour()
		prices.append(market.price(&"ore"))
	assert_gt(prices[0], before * 1.1, "more than 10% dearer after one day")
	assert_gt(prices[1], prices[0], "and dearer still the next day")
	assert_almost_eq(prices[1], 10.0 * 4.0, 0.001, "8 ore left of 200: clamped at 4x")


func test_one_time_events_fire_once_and_repeatable_ones_every_time() -> void:
	var event := WorldEventData.new()
	event.id = &"boom"
	var effect := ProductionMultiplierEffect.new()
	effect.item_id = &"ore"
	effect.multiplier = 2.0
	effect.days = 1.0
	event.effects.append(effect)
	assert_true(market.fire_event(event))
	assert_false(market.fire_event(event), "already fired")
	assert_eq(market.multipliers.size(), 1)
	assert_eq(int(market.multipliers[0]["hours_left"]), 24)
	event.repeatable = true
	assert_true(market.fire_event(event))
	assert_eq(market.production_multiplier(&"ore"), 4.0)


func test_add_shop_stock_effect_adds_to_a_shop() -> void:
	var shop := ShopState.new(WorldFixtures.jeweler(), WorldFixtures.catalog(), market)
	var event := WorldEventData.new()
	event.id = &"new_stock"
	var effect := AddShopStockEffect.new()
	effect.shop_id = &"jeweler"
	effect.item_id = &"ore"
	effect.count = 7
	event.effects.append(effect)
	market.fire_event(event, func(shop_id: StringName) -> ShopState: return shop if shop_id == &"jeweler" else null)
	assert_true(shop.is_stocked(&"ore"))
	assert_eq(shop.stock_of(&"ore"), 7)


func test_save_round_trip() -> void:
	market.set_source_enabled(&"mine", false)
	market.add_production_multiplier(&"gem", 1.5, 10)
	market.set_supply(&"gem", 42.0)
	for i: int in 30:
		market.tick_hour()
	market.fired_events.append(&"mine_blown")
	var data: Dictionary = JSON.parse_string(JSON.stringify(market.to_save_dict()))
	var loaded: Market = FactionFixtures.market()
	loaded.load_save_dict(data)
	assert_almost_eq(loaded.supply_of(&"gem"), market.supply_of(&"gem"), 0.01)
	assert_almost_eq(loaded.supply_of(&"ore"), market.supply_of(&"ore"), 0.01)
	assert_false(loaded.is_source_enabled(&"mine"))
	assert_eq(loaded.multipliers.size(), 0, "the 10 hour multiplier ran out during the 30 ticks")
	assert_eq(loaded.history_of(&"gem").size(), 1)
	assert_eq(loaded.hours_into_day, 6)
	assert_eq(loaded.fired_events, [&"mine_blown"] as Array[StringName])


func test_load_skips_unknown_ids() -> void:
	market.load_save_dict({"supply": {"nope": 5, "gem": 50}, "sources": {"ghost": false}, "history": {"nope": [1, 2]}})
	assert_eq(market.supply_of(&"gem"), 50.0)
	assert_false(market.supply.has(&"nope"))
	assert_true(market.is_source_enabled(&"mine"))


func test_reset_restores_targets_and_sources() -> void:
	var authored: Array[SupplySource] = [FactionFixtures.source(&"mine", &"ore", 4.0)]
	market.set_source_enabled(&"mine", false)
	market.set_supply(&"gem", 3.0)
	market.reset(authored)
	assert_true(market.is_source_enabled(&"mine"))
	assert_eq(market.supply_of(&"gem"), 100.0)
