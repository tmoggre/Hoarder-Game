extends GutTest
## Phase 7 in the game: FactionManager and Economy with the content factions, enemies attacking on
## sight, kill and trade reputation, the mine and supplier quests, shops, net worth, saving and the
## reputation and debug panels.

const ENEMY_SCENE := preload("res://scenes/enemies/enemy.tscn")
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const TILE: float = 16.0

var world: Node2D
var player: Player


func before_each() -> void:
	_reset_all()
	world = Node2D.new()
	add_child_autofree(world)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(200, 200)
	world.add_child(player)


func after_each() -> void:
	get_tree().paused = false
	_reset_all()


func _reset_all() -> void:
	FactionManager.use_regions = false
	FactionManager.reset()
	Economy.reset()
	ShopDB.reset()
	QuestManager.reset()


func _guard(at: Vector2) -> Enemy:
	var data: EnemyData = CombatFixtures.enemy_data()
	data.id = &"test_guard"
	data.faction_id = &"ironhand"
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.data = data
	enemy.position = at
	world.add_child(enemy)
	return enemy


func test_neutral_faction_members_leave_the_player_alone() -> void:
	assert_eq(FactionManager.tier_of(&"ironhand"), Reputation.Tier.NEUTRAL)
	var guard: Enemy = _guard(player.position + Vector2(40, 0))
	await wait_physics_frames(5)
	assert_null(guard.target)
	assert_false(guard.attacks(player))


func test_hostile_faction_members_attack_on_sight() -> void:
	FactionManager.book.set_value(&"ironhand", -60.0)
	var guard: Enemy = _guard(player.position + Vector2(40, 0))
	await wait_physics_frames(5)
	assert_eq(guard.target, player)


func test_provoked_members_fight_back() -> void:
	var guard: Enemy = _guard(player.position + Vector2(40, 0))
	await wait_physics_frames(2)
	guard.hurtbox.receive(HitInfo.create(1.0, 0.0, player, Vector2.RIGHT))
	await wait_physics_frames(3)
	assert_eq(guard.target, player)
	assert_true(guard.attacks(player))


func test_hostile_members_attack_only_in_their_territory_on_the_overworld() -> void:
	FactionManager.book.set_value(&"ironhand", -60.0)
	FactionManager.use_regions = true
	var hills := Vector2(200, 50) * TILE
	var town := Vector2(100, 100) * TILE
	assert_true(FactionManager.attacks_on_sight(&"ironhand", hills), "eastern hills are Ironhand land")
	assert_false(FactionManager.attacks_on_sight(&"ironhand", town))
	assert_true(FactionManager.attacks_on_sight(&"wild", town), "the wilds cover the whole map")
	assert_true(FactionManager.attacks_on_sight(&"bandits", town), "bandits roam everywhere")
	assert_true(FactionManager.attacks_on_sight(&"", town), "enemies with no faction always attack")


func test_kills_change_reputation() -> void:
	Events.enemy_killed.emit(player, &"tank_t1", &"ironhand")
	var rules: ReputationRules = FactionManager.book.rules
	assert_eq(FactionManager.value_of(&"ironhand"), -rules.kill_penalty)
	assert_eq(FactionManager.value_of(&"merchants"), -rules.ally_kill_penalty)
	Events.enemy_killed.emit(player, &"shooter_t1", &"bandits")
	assert_eq(FactionManager.value_of(&"merchants"), -rules.ally_kill_penalty + rules.enemy_kill_bonus)
	Events.enemy_killed.emit(null, &"tank_t1", &"ironhand")
	assert_eq(FactionManager.value_of(&"ironhand"), -rules.kill_penalty + rules.enemy_kill_bonus, "kills nobody made do not count")


func test_trading_raises_reputation_and_moves_supply() -> void:
	var shop: ShopState = ShopDB.state(&"general_store")
	player.inventory.add(&"gold_nugget", 3)
	var supply: float = Economy.market.supply_of(&"gold_nugget")
	assert_eq(shop.sell(&"gold_nugget", 3, player.inventory, GameState.money), ShopState.Result.OK)
	Events.item_sold.emit(player, &"gold_nugget", 3, &"general_store")
	assert_gt(FactionManager.value_of(&"merchants"), 0.0)
	assert_eq(Economy.market.supply_of(&"gold_nugget"), supply + 3.0)


func _complete(quest_id: StringName) -> void:
	assert_true(QuestManager.accept(quest_id))
	var quest: QuestData = QuestManager.get_quest(quest_id)
	var totals: Dictionary[StringName, int] = quest.gather_totals()
	for item_id: StringName in totals:
		player.inventory.add(item_id, totals[item_id])
	assert_true(QuestManager.turn_in(quest_id, player, Wallet.new()))


func test_mine_quest_collapses_the_mine_and_iron_climbs_at_every_shop() -> void:
	var sell_before: Dictionary = {}
	for shop_id: StringName in ShopDB.catalog.ids():
		sell_before[shop_id] = ShopDB.state(shop_id).sell_price(&"iron_ore")
	var ingot_before: int = ShopDB.state(&"smithy").buy_price(&"iron_ingot")
	watch_signals(Events)
	_complete(&"collapse_the_mine")
	assert_signal_emitted_with_parameters(Events, "world_event", [&"iron_mine_collapse"])
	assert_false(Economy.market.is_source_enabled(&"iron_mine"))
	assert_false(Economy.market.is_source_enabled(&"iron_smelter"))
	assert_eq(FactionManager.value_of(&"ironhand"), -25.0)
	assert_eq(FactionManager.value_of(&"merchants"), 10.0)
	Economy.fast_forward_hours(72)
	for shop_id: StringName in ShopDB.catalog.ids():
		assert_gt(ShopDB.state(shop_id).sell_price(&"iron_ore"), sell_before[shop_id], "iron ore pays more at %s" % shop_id)
	assert_gt(ShopDB.state(&"smithy").buy_price(&"iron_ingot"), ingot_before, "ingots cost more")


func test_supplier_quest_breaks_the_iron_monopoly() -> void:
	var general: ShopState = ShopDB.state(&"general_store")
	assert_false(general.is_stocked(&"iron_ingot"))
	_complete(&"a_new_supplier")
	assert_true(general.is_stocked(&"iron_ingot"))
	assert_lt(general.buy_price(&"iron_ingot"), ShopDB.state(&"smithy").buy_price(&"iron_ingot"), "no monopoly markup at Pip's")


func test_angry_ironhand_refuses_to_sell_its_monopoly_item() -> void:
	for i: int in 11:
		Events.enemy_killed.emit(player, &"tank_t2", &"ironhand")
	assert_eq(FactionManager.tier_of(&"ironhand"), Reputation.Tier.HOSTILE)
	var screen := ShopScreen.new()
	add_child_autofree(screen)
	assert_true(screen.open_shop(player, &"smithy", Wallet.new(10000)))
	assert_string_contains(screen.status_label.text, "refuse")
	assert_eq(screen.buy_list.get_child_count(), 1, "only the refusal line")
	screen.select(&"iron_ingot")
	assert_eq(screen.confirm(), ShopState.Result.REFUSED)
	screen.close_menu()


func test_honored_sees_cheaper_prices_and_new_stock() -> void:
	var shop: ShopState = ShopDB.state(&"curio_shop")
	var visible_before: int = shop.visible_entries().size()
	var price_before: int = shop.buy_price(&"resin")
	FactionManager.book.set_value(&"merchants", 75.0)
	assert_eq(FactionManager.tier_of(&"merchants"), Reputation.Tier.HONORED)
	assert_gt(shop.visible_entries().size(), visible_before)
	assert_lt(shop.buy_price(&"resin"), price_before)
	assert_eq(shop.locked_count(), 0)


func test_tier_changes_post_a_message() -> void:
	watch_signals(Events)
	FactionManager.change(&"merchants", 30.0)
	assert_signal_emitted_with_parameters(Events, "reputation_tier_changed", [&"merchants", Reputation.Tier.FRIENDLY])
	assert_signal_emitted(Events, "message_posted")


func test_net_worth_uses_the_three_day_average() -> void:
	var saved_base: Dictionary = BaseManager.to_save_dict()
	var saved_wallet: int = GameState.wallet
	BaseManager.reset()
	GameState.wallet = 0
	await wait_physics_frames(1)
	player.inventory.add(&"gold_nugget", 10)
	Economy.fast_forward_hours(48)
	var before: int = BaseManager.recalculate()
	var base: int = ItemDB.get_item(&"gold_nugget").base_value
	assert_eq(before, 10 * base)
	Economy.market.set_supply(&"gold_nugget", float(Economy.market.target_of(&"gold_nugget")) / 4.0)
	var spiked: int = BaseManager.recalculate()
	assert_eq(roundi(Economy.price(&"gold_nugget")), base * 2, "the price doubled")
	assert_eq(spiked, 10 * roundi((base + base + base * 2) / 3.0), "net worth moves by a third of the spike")
	BaseManager.load_save_dict(saved_base)
	GameState.wallet = saved_wallet


func test_save_data_holds_economy_and_factions() -> void:
	FactionManager.change(&"merchants", 33.0)
	Economy.market.set_source_enabled(&"iron_mine", false)
	ShopDB.state(&"general_store").add_extra_stock(ShopStockEntry.create(&"iron_ingot", 8, 24))
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveManager.build_save_data()))
	assert_true(data.has("economy"))
	assert_true(data.has("factions"))
	_reset_all()
	assert_eq(FactionManager.value_of(&"merchants"), 0.0)
	SaveManager.apply_save_data(data)
	assert_eq(FactionManager.value_of(&"merchants"), 33.0)
	assert_false(Economy.market.is_source_enabled(&"iron_mine"))
	assert_true(ShopDB.state(&"general_store").is_stocked(&"iron_ingot"))


func test_factions_panel_lists_every_faction() -> void:
	var panel := FactionsPanel.new()
	add_child_autofree(panel)
	FactionManager.change(&"merchants", 30.0)
	panel.refresh()
	var text: String = ""
	for node: Node in panel.find_children("*", "Label", true, false):
		text += (node as Label).text + "\n"
	for faction: FactionData in FactionManager.book.factions():
		assert_string_contains(text, faction.display_name)
	assert_string_contains(text, "Friendly 30, prices x0.90")
	assert_string_contains(text, "Hostile -80, attacks on sight")


func test_debug_panel_shows_the_market_and_fast_forwards() -> void:
	var text: String = EconomyDebugPanel.describe(Economy.market, "iron")
	assert_string_contains(text, "iron_ore")
	assert_false(text.contains("wood"), "filtered")
	var hours: int = WorldTime.total_hours()
	Economy.fast_forward_hours(24)
	assert_eq(WorldTime.total_hours(), hours + 24)
	assert_eq(Economy.market.days_recorded, 1)
	assert_not_null(Economy.debug_panel, "debug builds have the panel")


func test_price_graph_draws_history_and_today() -> void:
	var graph := PriceGraph.new()
	graph.size = Vector2(90, 30)
	graph.set_values([10.0, 20.0, 15.0], 30.0)
	assert_eq(graph.values.size(), 4)
	assert_eq(graph.low(), 10.0)
	assert_eq(graph.high(), 30.0)
	var points: PackedVector2Array = graph.points()
	assert_eq(points.size(), 4)
	assert_lt(points[3].y, points[0].y, "the highest price is drawn highest")
	graph.free()
