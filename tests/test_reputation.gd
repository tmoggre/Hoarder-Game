extends GutTest
## Reputation: tiers and their thresholds, clamping, kills, trading, quest rewards and saving.

var book: FactionBook
var rules: ReputationRules


func before_each() -> void:
	book = FactionFixtures.book()
	rules = book.rules


func test_tier_thresholds() -> void:
	assert_eq(Reputation.tier_for(-100.0, rules), Reputation.Tier.HOSTILE)
	assert_eq(Reputation.tier_for(-50.01, rules), Reputation.Tier.HOSTILE)
	assert_eq(Reputation.tier_for(-50.0, rules), Reputation.Tier.UNFRIENDLY, "Hostile is below -50")
	assert_eq(Reputation.tier_for(-10.01, rules), Reputation.Tier.UNFRIENDLY)
	assert_eq(Reputation.tier_for(-10.0, rules), Reputation.Tier.NEUTRAL, "Unfriendly is below -10")
	assert_eq(Reputation.tier_for(0.0, rules), Reputation.Tier.NEUTRAL)
	assert_eq(Reputation.tier_for(25.0, rules), Reputation.Tier.NEUTRAL, "Friendly is above 25")
	assert_eq(Reputation.tier_for(25.01, rules), Reputation.Tier.FRIENDLY)
	assert_eq(Reputation.tier_for(70.0, rules), Reputation.Tier.FRIENDLY, "Honored is above 70")
	assert_eq(Reputation.tier_for(70.01, rules), Reputation.Tier.HONORED)
	assert_eq(Reputation.tier_for(100.0, rules), Reputation.Tier.HONORED)


func test_price_multipliers_by_tier() -> void:
	assert_eq(Reputation.price_multiplier(Reputation.Tier.UNFRIENDLY, rules), 1.3)
	assert_eq(Reputation.price_multiplier(Reputation.Tier.NEUTRAL, rules), 1.0)
	assert_eq(Reputation.price_multiplier(Reputation.Tier.FRIENDLY, rules), 0.9)
	assert_eq(Reputation.price_multiplier(Reputation.Tier.HONORED, rules), 0.8)
	assert_false(Reputation.can_trade(Reputation.Tier.HOSTILE))
	assert_true(Reputation.can_trade(Reputation.Tier.UNFRIENDLY))


func test_starting_values_and_unknown_factions() -> void:
	assert_eq(book.value_of(&"guild"), 0.0)
	assert_eq(book.value_of(&"bandits"), -80.0)
	assert_eq(book.tier_of(&"bandits"), Reputation.Tier.HOSTILE)
	assert_eq(book.tier_of(&"nobody"), Reputation.Tier.NEUTRAL, "things with no faction are neutral")
	book.change(&"nobody", 50.0)
	assert_false(book.values.has(&"nobody"))


func test_changes_clamp_to_the_range() -> void:
	book.change(&"guild", 250.0)
	assert_eq(book.value_of(&"guild"), 100.0)
	book.change(&"guild", -500.0)
	assert_eq(book.value_of(&"guild"), -100.0)


func test_locked_factions_never_change() -> void:
	book.change(&"beasts", 50.0)
	book.record_kill(&"beasts")
	assert_eq(book.value_of(&"beasts"), -100.0)


func test_change_reports_tier_changes() -> void:
	watch_signals(book)
	book.change(&"guild", 30.0)
	assert_signal_emitted_with_parameters(book, "reputation_changed", [&"guild", 30.0, Reputation.Tier.NEUTRAL, Reputation.Tier.FRIENDLY])


func test_killing_members_lowers_them_and_allies_and_raises_their_enemies() -> void:
	book.record_kill(&"miners")
	assert_eq(book.value_of(&"miners"), -rules.kill_penalty)
	assert_eq(book.value_of(&"guild"), -rules.ally_kill_penalty, "the miners' ally")
	assert_eq(book.value_of(&"bandits"), -80.0 + rules.enemy_kill_bonus, "bandits count the miners as an enemy")
	book.record_kill(&"bandits")
	assert_eq(book.value_of(&"bandits"), -80.0 + rules.enemy_kill_bonus - rules.kill_penalty)
	assert_eq(book.value_of(&"guild"), -rules.ally_kill_penalty + rules.enemy_kill_bonus, "the guild hates bandits")
	assert_eq(book.value_of(&"miners"), -rules.kill_penalty + rules.enemy_kill_bonus)


func test_killing_enough_members_makes_a_faction_hostile() -> void:
	var kills: int = 0
	while book.tier_of(&"miners") != Reputation.Tier.HOSTILE:
		book.record_kill(&"miners")
		kills += 1
	assert_eq(kills, ceili(-rules.hostile_below / rules.kill_penalty) + 1)
	assert_false(book.can_trade(&"miners"))


func test_trading_gives_a_small_capped_gain() -> void:
	book.record_trade(&"guild", 50.0)
	assert_almost_eq(book.value_of(&"guild"), 0.5, 0.001)
	book.record_trade(&"guild", 100000.0)
	assert_almost_eq(book.value_of(&"guild"), 0.5 + rules.trade_max_points, 0.001)
	book.record_trade(&"guild", 0.0)
	assert_almost_eq(book.value_of(&"guild"), 0.5 + rules.trade_max_points, 0.001)


func test_quest_rewards() -> void:
	book.apply_rewards({&"guild": 20.0, &"miners": -15.0, &"nobody": 5.0})
	assert_eq(book.value_of(&"guild"), 20.0)
	assert_eq(book.value_of(&"miners"), -15.0)
	assert_eq(book.tier_of(&"miners"), Reputation.Tier.UNFRIENDLY)


func test_lookups() -> void:
	assert_eq(book.faction_of_shop(&"general").id, &"guild")
	assert_null(book.faction_of_shop(&"nowhere"))
	assert_eq(book.monopoly_owner(&"ore").id, &"miners")
	assert_null(book.monopoly_owner(&"potion"))
	var region := RegionData.new()
	region.id = &"hills"
	book.get_faction(&"miners").regions = [&"hills"]
	var here: Array[RegionData] = [region]
	var nowhere: Array[RegionData] = []
	assert_true(book.is_territory(&"miners", here))
	assert_false(book.is_territory(&"miners", nowhere))
	assert_true(book.is_territory(&"bandits", nowhere), "factions with no regions roam everywhere")


func test_save_round_trip_skips_unknown_and_clamps() -> void:
	book.change(&"guild", 42.0)
	book.change(&"bandits", 30.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(book.to_save_dict()))
	var loaded: FactionBook = FactionFixtures.book()
	loaded.load_save_dict(data)
	assert_eq(loaded.value_of(&"guild"), 42.0)
	assert_eq(loaded.value_of(&"bandits"), -50.0)
	loaded.load_save_dict({"reputation": {"ghosts": 10, "miners": 900}})
	assert_eq(loaded.value_of(&"miners"), 100.0)
	assert_eq(loaded.value_of(&"guild"), 0.0, "missing factions are back at their start")
	assert_false(loaded.values.has(&"ghosts"))
