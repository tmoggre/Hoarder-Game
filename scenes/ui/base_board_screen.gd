class_name BaseBoardScreen
extends MenuScreen
## The base board (Events.board_requested). Tabs: base upgrades (cost parts green when covered by
## the carried inventory plus storage, red when not), the net worth breakdown, and the leaderboard
## with the player's rank. `hotbar_next` / `hotbar_prev` switch tabs.

@export var covered_color: Color = Color("6abe30")
@export var missing_color: Color = Color("d0453f")
@export var highlight_color: Color = Color("f2c23d")

var player: Player
var wallet: Wallet
var tabs: TabContainer
var money_label: Label
var upgrades_box: VBoxContainer
var worth_label: Label
var leaderboard_box: VBoxContainer
var leaderboard_status: Label
var _first_buy: Button


func _init() -> void:
	super()
	var panel: PanelContainer = make_panel(Vector2(420, 270))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var title: Label = make_label("Base board", highlight_color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	money_label = make_label()
	header.add_child(money_label)
	var close_button: Button = make_button(" Close ")
	close_button.pressed.connect(close_menu)
	header.add_child(close_button)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(tabs)
	var upgrades_scroll := ScrollContainer.new()
	upgrades_scroll.name = "Upgrades"
	upgrades_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(upgrades_scroll)
	upgrades_box = VBoxContainer.new()
	upgrades_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrades_scroll.add_child(upgrades_box)
	var worth_box := VBoxContainer.new()
	worth_box.name = "Net worth"
	tabs.add_child(worth_box)
	worth_label = make_label()
	worth_box.add_child(worth_label)
	var board := VBoxContainer.new()
	board.name = "Leaderboard"
	tabs.add_child(board)
	var board_header := HBoxContainer.new()
	board.add_child(board_header)
	var submit: Button = make_button(" Submit my net worth ")
	submit.pressed.connect(submit_score)
	board_header.add_child(submit)
	leaderboard_status = make_label("", Color("9fd8a0"))
	board_header.add_child(leaderboard_status)
	leaderboard_box = VBoxContainer.new()
	board.add_child(leaderboard_box)
	tabs.tab_changed.connect(func(_tab: int) -> void: refresh())


func _ready() -> void:
	super()
	Events.board_requested.connect(func(p: Node) -> void: open_board(p as Player))
	BaseManager.upgrades.changed.connect(refresh)


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed(&"hotbar_next"):
		tabs.current_tab = posmod(tabs.current_tab + 1, tabs.get_tab_count())
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"hotbar_prev"):
		tabs.current_tab = posmod(tabs.current_tab - 1, tabs.get_tab_count())
		get_viewport().set_input_as_handled()
	else:
		super(event)


func open_board(p_player: Player, p_wallet: Wallet = GameState.money) -> bool:
	if p_player == null or not open_menu():
		return false
	player = p_player
	wallet = p_wallet
	tabs.current_tab = 0
	refresh()
	if _first_buy != null:
		focus_later(_first_buy)
	return true


func refresh() -> void:
	if not is_open or player == null:
		return
	money_label.text = "Money %d" % wallet.amount
	match tabs.current_tab:
		0:
			_build_upgrades()
		1:
			_show_worth()
		2:
			_show_leaderboard()


func buy(track_id: StringName) -> bool:
	var ok: bool = BaseManager.buy_upgrade(track_id, player, wallet)
	if ok:
		var track: BaseUpgradeData = BaseManager.upgrades.get_track(track_id)
		Events.message_posted.emit("%s level %d built." % [track.display_name, BaseManager.upgrades.level_of(track_id)])
	refresh()
	return ok


func submit_score() -> void:
	var result: Dictionary = await Leaderboard.submit_current()
	leaderboard_status.text = "Submitted." if result.get("ok", false) else "Refused: %s" % result.get("reason", "")
	_show_leaderboard()


func _build_upgrades() -> void:
	for child: Node in upgrades_box.get_children():
		upgrades_box.remove_child(child)
		child.queue_free()
	_first_buy = null
	var upgrades: BaseUpgrades = BaseManager.upgrades
	var sources: Array[Inventory] = BaseManager.sources_for(player)
	upgrades_box.add_child(make_label("Chests: %d, %d slots each. Stations: %s" % [
		upgrades.container_count(), upgrades.slots_per_container(),
		", ".join(upgrades.unlocked_stations().map(func(s: StringName) -> String: return String(s).capitalize())) if not upgrades.unlocked_stations().is_empty() else "none"]))
	for track: BaseUpgradeData in upgrades.tracks():
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		upgrades_box.add_child(row)
		var name_label: Label = make_label("%s %d/%d" % [track.display_name, upgrades.level_of(track.id), track.max_level()])
		name_label.custom_minimum_size = Vector2(110, 0)
		row.add_child(name_label)
		var level: BaseUpgradeLevel = upgrades.next_level(track.id)
		var button: Button = make_button(" Build " if level != null else " Done ")
		button.disabled = level == null or not upgrades.can_buy(track.id, wallet, sources)
		button.pressed.connect(func() -> void: buy(track.id))
		row.add_child(button)
		if _first_buy == null:
			_first_buy = button
		if level == null:
			row.add_child(make_label("Fully built", highlight_color))
			continue
		var cost: UpgradeCost = level.cost if level.cost != null else UpgradeCost.new()
		if cost.money > 0:
			row.add_child(make_label("%d money" % cost.money, covered_color if wallet.can_afford(cost.money) else missing_color))
		var totals: Dictionary[StringName, int] = cost.material_totals()
		for item_id: StringName in totals:
			var have: int = ItemSources.count_of(sources, item_id)
			var item: ItemData = ItemDB.get_item(item_id)
			row.add_child(make_label("%s %d/%d" % [item.display_name if item != null else String(item_id), have, totals[item_id]],
				covered_color if have >= totals[item_id] else missing_color))
		var effect: Label = make_label("    " + level.describe() + ". " + track.description, Color("c9ccd6"))
		effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		upgrades_box.add_child(effect)


func _show_worth() -> void:
	var parts: Dictionary = BaseManager.breakdown()
	worth_label.text = "\n".join([
		"Net worth: %d" % parts["total"],
		"",
		"Wallet: %d" % parts["wallet"],
		"Carried items: %d" % parts["carried"],
		"Worn equipment: %d" % parts["equipped"],
		"Base storage: %d" % parts["stored"],
		"",
		"Net worth is the value of everything you own plus your wallet.",
		"Store loot in the base: it is safe when you die.",
	])


func _show_leaderboard() -> void:
	for child: Node in leaderboard_box.get_children():
		leaderboard_box.remove_child(child)
		child.queue_free()
	var service: LeaderboardService = Leaderboard.service
	leaderboard_box.add_child(make_label(service.display_name(), highlight_color))
	var top: Array[LeaderboardEntry] = await Leaderboard.fetch_top()
	if top.is_empty():
		leaderboard_box.add_child(make_label("No scores yet. Submit yours."))
	for i: int in top.size():
		var entry: LeaderboardEntry = top[i]
		var mine: bool = entry.save_id == GameState.save_id
		leaderboard_box.add_child(make_label("%2d. %s  %d" % [i + 1, entry.player_name, entry.net_worth], highlight_color if mine else Color.WHITE))
	var rank: int = await Leaderboard.current_rank()
	leaderboard_box.add_child(make_label("Your rank: %s" % (str(rank) if rank > 0 else "not ranked yet")))
	leaderboard_box.add_child(make_label("Rules: net worth may rise at most %d per hour of play." % Leaderboard.rules.max_rise_per_hour, Color("c9ccd6")))
	leaderboard_box.add_child(make_label("Items count at their %d-day average price, so one price spike does not swing the board." % Economy.config.average_days, Color("c9ccd6")))
