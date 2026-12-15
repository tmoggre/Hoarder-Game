extends GutTest
## The shop screen with the content shops: buying, selling, drag-to-sell and specialty prices.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var player: Player
var screen: ShopScreen
var wallet: Wallet


func before_each() -> void:
	Economy.reset()
	FactionManager.reset()
	ShopDB.reset()
	player = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	screen = ShopScreen.new()
	add_child_autofree(screen)
	wallet = Wallet.new(1000)


func after_each() -> void:
	screen.close_menu()
	get_tree().paused = false
	ShopDB.reset()
	Economy.reset()
	FactionManager.reset()


func test_shop_requested_opens_the_screen() -> void:
	Events.shop_requested.emit(player, &"general_store")
	assert_true(screen.is_open)
	assert_eq(screen.title_label.text, "Pip's General Store")
	# One row per item a Neutral player can buy, then a line counting the reputation-locked items.
	var shop: ShopState = ShopDB.state(&"general_store")
	assert_gt(shop.locked_count(), 0)
	assert_eq(screen.buy_list.get_child_count(), shop.visible_entries().size() + 1)


func test_buy_through_the_screen() -> void:
	screen.open_shop(player, &"general_store", wallet)
	screen.select(&"arrow")
	screen.set_quantity(10)
	watch_signals(Events)
	assert_eq(screen.confirm(), ShopState.Result.OK)
	var price: int = ShopPricing.buy_price(ItemDB.get_item(&"arrow"), ShopDB.get_shop(&"general_store"))
	assert_eq(wallet.amount, 1000 - price * 10)
	assert_eq(player.inventory.count_of(&"arrow"), 10)
	assert_signal_emitted_with_parameters(Events, "item_bought", [player, &"arrow", 10, &"general_store"])


func test_quantity_is_capped_by_money() -> void:
	screen.open_shop(player, &"smithy", Wallet.new(100))
	screen.select(&"iron_ingot")
	screen.set_quantity(99)
	# Iron ingots are an Ironhand monopoly, so the smithy charges the monopoly markup.
	var price: int = screen.shop.buy_price(&"iron_ingot")
	assert_gt(price, ShopPricing.buy_price(ItemDB.get_item(&"iron_ingot"), ShopDB.get_shop(&"smithy")))
	assert_eq(screen.quantity, 100 / price)


func test_sell_at_two_shops_and_the_specialist_pays_more() -> void:
	player.inventory.add(&"gold_nugget", 2)
	screen.open_shop(player, &"general_store", wallet)
	screen.tabs.current_tab = 1
	screen.select(&"gold_nugget")
	assert_eq(screen.confirm(), ShopState.Result.OK)
	var general_gain: int = wallet.amount - 1000
	screen.close_menu()
	var before: int = wallet.amount
	screen.open_shop(player, &"curio_shop", wallet)
	screen.tabs.current_tab = 1
	screen.select(&"gold_nugget")
	assert_string_contains(screen.detail_label.text, "specialty")
	# The first sale added one nugget to the economy's supply, so the price dipped a little.
	var price_now: float = Economy.price(&"gold_nugget")
	assert_lt(price_now, 200.0, "selling raised supply and lowered the price")
	assert_eq(screen.confirm(), ShopState.Result.OK)
	var curio_gain: int = wallet.amount - before
	assert_eq(general_gain, 100, "200 * 1.0 * 0.5")
	assert_eq(curio_gain, floori(price_now * 1.6 * 0.5 + 0.0001), "price * 1.6 * 0.5")
	assert_gt(curio_gain, general_gain)


func test_drag_a_stack_onto_the_sell_area() -> void:
	player.inventory.add(&"iron_sword", 1)
	screen.open_shop(player, &"smithy", wallet)
	screen.tabs.current_tab = 1
	var slot: ItemSlotView = null
	for view: ItemSlotView in screen._sell_views:
		if view.inventory.stack_at(view.index) != null:
			slot = view
	var data: Variant = slot.call(&"drag_data")
	assert_true(screen.sell_area._can_drop_data(Vector2.ZERO, data))
	watch_signals(Events)
	screen.sell_area._drop_data(Vector2.ZERO, data)
	assert_eq(player.inventory.count_of(&"iron_sword"), 0)
	assert_eq(wallet.amount, 1000 + 96, "120 * 1.6 * 0.5")
	assert_signal_emitted(Events, "item_sold")


func test_tabs_switch_with_hotbar_actions() -> void:
	screen.open_shop(player, &"general_store", wallet)
	var event := InputEventAction.new()
	event.action = &"hotbar_next"
	event.pressed = true
	screen._unhandled_input(event)
	assert_false(screen.is_buying())
	assert_eq(screen.action_button.text, " Sell ")
