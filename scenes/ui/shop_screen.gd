class_name ShopScreen
extends MenuScreen
## A shop's buy and sell tabs (Events.shop_requested). Buy: pick a stocked item, choose a count, Buy.
## Sell: pick a stack from the inventory (or drag it onto the sell area), choose a count, Sell.
## `hotbar_next` / `hotbar_prev` switch tabs. Prices come from ShopState (ShopPricing).
## Phase 7: the header shows the player's standing with the shop's faction. Hostile factions refuse
## to trade; stock that needs a better reputation is hidden (with a count); monopoly items are
## marked. Hovering a row shows a price graph tooltip, and the selected item's graph is shown under
## the detail line, so controller players see it too.

var player: Player
var shop: ShopState
var wallet: Wallet
var selected_item: StringName = &""
var quantity: int = 1

var tabs: TabContainer
var title_label: Label
var money_label: Label
var reputation_label: Label
var price_graph: PriceGraph
var buy_list: VBoxContainer
var sell_grid: GridContainer
var sell_area: _SellArea
var detail_label: Label
var quantity_label: Label
var action_button: Button
var status_label: Label
var _sell_views: Array[ItemSlotView] = []


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(380, 250))
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	title_label = make_label("", Color("f2c23d"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	money_label = make_label()
	header.add_child(money_label)
	reputation_label = make_label("", Color("c9ccd6"))
	box.add_child(reputation_label)
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(0, 150)
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	var buy_scroll := ScrollContainer.new()
	buy_scroll.name = "Buy"
	buy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(buy_scroll)
	buy_list = VBoxContainer.new()
	buy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_scroll.add_child(buy_list)
	var sell_box := HBoxContainer.new()
	sell_box.name = "Sell"
	tabs.add_child(sell_box)
	sell_grid = GridContainer.new()
	sell_grid.columns = 9
	sell_grid.add_theme_constant_override(&"h_separation", 1)
	sell_grid.add_theme_constant_override(&"v_separation", 1)
	sell_box.add_child(sell_grid)
	sell_area = _SellArea.new()
	sell_area.screen = self
	sell_area.custom_minimum_size = Vector2(70, 60)
	sell_area.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sell_box.add_child(sell_area)
	var detail_row := HBoxContainer.new()
	detail_row.add_theme_constant_override(&"separation", 4)
	box.add_child(detail_row)
	detail_label = make_label()
	detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_row.add_child(detail_label)
	price_graph = PriceGraph.new()
	price_graph.custom_minimum_size = Vector2(90, 28)
	price_graph.visible = false
	detail_row.add_child(price_graph)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	box.add_child(row)
	var minus: Button = make_button(" - ")
	minus.pressed.connect(func() -> void: set_quantity(quantity - 1))
	row.add_child(minus)
	quantity_label = make_label("1")
	quantity_label.custom_minimum_size = Vector2(24, 0)
	quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(quantity_label)
	var plus: Button = make_button(" + ")
	plus.pressed.connect(func() -> void: set_quantity(quantity + 1))
	row.add_child(plus)
	var max_button: Button = make_button(" Max ")
	max_button.pressed.connect(func() -> void: set_quantity(max_quantity()))
	row.add_child(max_button)
	action_button = make_button(" Buy ")
	action_button.pressed.connect(confirm)
	row.add_child(action_button)
	var close_button: Button = make_button(" Leave ")
	close_button.pressed.connect(close_menu)
	row.add_child(close_button)
	status_label = make_label("", Color("9fd8a0"))
	box.add_child(status_label)
	tabs.tab_changed.connect(func(_tab: int) -> void: _on_tab_changed())


func _ready() -> void:
	super()
	Events.shop_requested.connect(func(p: Node, shop_id: StringName) -> void: open_shop(p as Player, shop_id))


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed(&"hotbar_next"):
		tabs.current_tab = posmod(tabs.current_tab + 1, tabs.get_tab_count())
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"hotbar_prev"):
		tabs.current_tab = posmod(tabs.current_tab - 1, tabs.get_tab_count())
		get_viewport().set_input_as_handled()
	else:
		super(event)


func open_shop(p_player: Player, shop_id: StringName, p_wallet: Wallet = GameState.money) -> bool:
	var state: ShopState = ShopDB.state(shop_id)
	if p_player == null or state == null or not open_menu():
		return false
	player = p_player
	shop = state
	wallet = p_wallet
	title_label.text = shop.data.display_name
	status_label.text = ""
	if not shop.can_trade():
		_show_status(ShopState.result_text(ShopState.Result.REFUSED), false)
	_build_sell_slots()
	tabs.current_tab = 0
	_on_tab_changed()
	return true


func is_buying() -> bool:
	return tabs.current_tab == 0


func select(item_id: StringName) -> void:
	selected_item = item_id
	set_quantity(1)


func set_quantity(value: int) -> void:
	quantity = clampi(value, 1, maxi(1, max_quantity()))
	_refresh_detail()


## The most that can be bought (stock, money, room) or sold (owned) of the selected item.
func max_quantity() -> int:
	if selected_item == &"" or shop == null:
		return 1
	if is_buying():
		var price: int = shop.buy_price(selected_item)
		@warning_ignore("integer_division")
		var affordable: int = wallet.amount / price if price > 0 else 9999
		return mini(mini(shop.stock_of(selected_item), affordable), player.inventory.space_for(selected_item))
	return player.inventory.count_of(selected_item)


## Buys or sells `quantity` of the selected item.
func confirm() -> ShopState.Result:
	if selected_item == &"":
		status_label.text = "Pick an item first"
		return ShopState.Result.BAD_COUNT
	var result: ShopState.Result
	if is_buying():
		result = shop.buy(selected_item, quantity, player.inventory, wallet)
		if result == ShopState.Result.OK:
			Events.item_bought.emit(player, selected_item, quantity, shop.id())
	else:
		result = shop.sell(selected_item, quantity, player.inventory, wallet)
		if result == ShopState.Result.OK:
			Events.item_sold.emit(player, selected_item, quantity, shop.id())
	_show_status(ShopState.result_text(result), result == ShopState.Result.OK)
	_refresh_all()
	return result


func _show_status(text: String, ok: bool) -> void:
	status_label.text = text
	status_label.add_theme_color_override(&"font_color", Color("9fd8a0") if ok else Color("e07a6a"))


## Sells a whole stack dropped on the sell area.
func sell_stack(item_id: StringName, count: int) -> ShopState.Result:
	tabs.current_tab = 1
	select(item_id)
	set_quantity(count)
	return confirm()


func _on_tab_changed() -> void:
	selected_item = &""
	quantity = 1
	action_button.text = " Buy " if is_buying() else " Sell "
	_refresh_all()
	if not is_open:
		return
	_focus_index.call_deferred(0)


func _refresh_all() -> void:
	if shop == null:
		return
	money_label.text = "Money: %d" % wallet.amount
	reputation_label.text = describe_standing(shop)
	reputation_label.add_theme_color_override(&"font_color", Reputation.tier_color(shop.tier()))
	_refresh_buy_list()
	for view: ItemSlotView in _sell_views:
		view.refresh()
		view.set_selected(not is_buying() and view.inventory.stack_at(view.index) != null \
			and view.inventory.stack_at(view.index).item_id == selected_item)
	if selected_item != &"" and not is_buying() and player.inventory.count_of(selected_item) == 0:
		selected_item = &""
	quantity = clampi(quantity, 1, maxi(1, max_quantity()))
	_refresh_detail()


func _refresh_buy_list() -> void:
	var focused_index: int = -1
	for i: int in buy_list.get_child_count():
		if buy_list.get_child(i).has_focus():
			focused_index = i
	for child: Node in buy_list.get_children():
		buy_list.remove_child(child)
		child.queue_free()
	if not shop.can_trade():
		buy_list.add_child(make_label("%s will not trade with you." % _faction_name(), Color("e07a6a")))
		return
	for entry: ShopStockEntry in shop.visible_entries():
		var item: ItemData = ItemDB.get_item(entry.item_id)
		if item == null:
			continue
		var monopoly: String = "  [monopoly]" if shop.has_monopoly(entry.item_id) else ""
		var button := _PriceButton.new()
		button.text = "%s   %d each   (%d left)%s" % [item.display_name, shop.buy_price(entry.item_id), shop.stock_of(entry.item_id), monopoly]
		button.custom_minimum_size = Vector2(0, 14)
		button.shop = shop
		button.item_id = entry.item_id
		button.tooltip_text = item.display_name
		button.icon = item.icon
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = shop.stock_of(entry.item_id) <= 0
		button.focus_mode = Control.FOCUS_ALL
		var item_id: StringName = entry.item_id
		button.pressed.connect(func() -> void: select(item_id))
		button.focus_entered.connect(func() -> void: if selected_item != item_id: select(item_id))
		if item_id == selected_item:
			button.modulate = Color(1.0, 0.95, 0.55)
		buy_list.add_child(button)
	var locked: int = shop.locked_count()
	if locked > 0:
		buy_list.add_child(make_label("%d more item%s for a better reputation with %s" % [locked, "" if locked == 1 else "s", _faction_name()], Color("8a8aa0")))
	if focused_index >= 0:
		_focus_index.call_deferred(focused_index)


## Focuses a buy row (or the first sell slot) once the lists are rebuilt.
func _focus_index(index: int) -> void:
	if not is_open:
		return
	if is_buying():
		if index < buy_list.get_child_count():
			(buy_list.get_child(index) as Control).grab_focus()
	elif not _sell_views.is_empty():
		_sell_views[0].grab_focus()


## "Ironhand Miners: Neutral (prices x1.00)", or "" for shops with no faction.
static func describe_standing(state: ShopState) -> String:
	if state.faction == null or state.factions == null:
		return ""
	var tier: Reputation.Tier = state.tier()
	var value: int = roundi(state.factions.value_of(state.faction.id))
	if not Reputation.can_trade(tier):
		return "%s: %s (%d). They refuse to trade." % [state.faction.display_name, Reputation.tier_name(tier), value]
	return "%s: %s (%d), prices x%.2f" % [state.faction.display_name, Reputation.tier_name(tier), value, Reputation.price_multiplier(tier, state.factions.rules)]


func _faction_name() -> String:
	return shop.faction.display_name if shop != null and shop.faction != null else shop.data.display_name


func _refresh_detail() -> void:
	quantity_label.text = str(quantity)
	price_graph.visible = selected_item != &"" and shop != null
	if price_graph.visible:
		price_graph.set_values(Economy.market.history_of(selected_item), shop.market_price(selected_item))
	if selected_item == &"" or shop == null:
		detail_label.text = "Pick an item to buy." if is_buying() else "Pick or drag an item to sell. Specialties pay more."
		return
	var item: ItemData = ItemDB.get_item(selected_item)
	if is_buying():
		var monopoly: String = "  (monopoly x%.1f)" % shop.factions.rules.monopoly_markup if shop.has_monopoly(selected_item) and shop.factions != null else ""
		detail_label.text = "%s: %d each, %d total%s" % [item.display_name, shop.buy_price(selected_item), shop.buy_price(selected_item) * quantity, monopoly]
	else:
		var multiplier: float = shop.data.category_multiplier(item.category)
		var bonus: String = "  (specialty x%.1f)" % multiplier if multiplier > 1.0 else ""
		detail_label.text = "%s: %d each, %d total%s" % [item.display_name, shop.sell_price(selected_item), shop.sell_price(selected_item) * quantity, bonus]


func _build_sell_slots() -> void:
	for view: ItemSlotView in _sell_views:
		view.queue_free()
	_sell_views.clear()
	for section: Inventory in [player.inventory.hotbar, player.inventory.main, player.inventory.ammo]:
		for i: int in section.size():
			var view := _ShopSlotView.new()
			view.setup(section, i)
			view.primary_pressed.connect(func(v: ItemSlotView) -> void:
				var stack: ItemStack = v.inventory.stack_at(v.index)
				if stack != null:
					select(stack.item_id)
					_refresh_all())
			sell_grid.add_child(view)
			_sell_views.append(view)


## A buy row whose tooltip is the item's price graph.
class _PriceButton:
	extends Button
	var shop: ShopState
	var item_id: StringName

	func _make_custom_tooltip(_for_text: String) -> Object:
		var box := VBoxContainer.new()
		var item: ItemData = ItemDB.get_item(item_id)
		box.add_child(MenuScreen.make_label(item.display_name if item != null else String(item_id)))
		var graph := PriceGraph.new()
		graph.custom_minimum_size = Vector2(110, 36)
		graph.set_values(Economy.market.history_of(item_id), shop.market_price(item_id) if shop != null else 0.0)
		box.add_child(graph)
		return box


## An inventory slot that can be dragged onto the sell area.
class _ShopSlotView:
	extends ItemSlotView

	func _get_drag_data(_at_position: Vector2) -> Variant:
		var data: Variant = drag_data()
		if data != null:
			var preview := TextureRect.new()
			var item: ItemData = inventory.catalog.get_item(StringName(data["shop_sell_item"]))
			preview.texture = item.icon if item != null else null
			set_drag_preview(preview)
		return data

	## What dragging this slot carries: the item id and the whole stack's count.
	func drag_data() -> Variant:
		var stack: ItemStack = inventory.stack_at(index) if inventory != null else null
		if stack == null:
			return null
		return {"shop_sell_item": stack.item_id, "count": stack.count}


## Drop an inventory stack here to sell all of it.
class _SellArea:
	extends Control
	var screen: ShopScreen

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.2, 0.1, 0.8))
		draw_rect(Rect2(Vector2.ZERO, size), Color("f2c23d"), false, 1.0)
		draw_string(get_theme_default_font(), Vector2(4, size.y * 0.5), "Drop to sell", HORIZONTAL_ALIGNMENT_LEFT, -1, 8)

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("shop_sell_item")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		screen.sell_stack(StringName(data["shop_sell_item"]), int(data["count"]))
