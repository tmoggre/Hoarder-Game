class_name UpgradesPanel
extends VBoxContainer
## The Upgrades tab of the inventory screen. One row per upgrade track: name, level, current bonus,
## next level's bonus, the cost (each part green when covered, red when not, with owned counts)
## and a Buy button. Buttons stay focusable when they cannot buy, so a controller can move over
## every row; ui_accept presses the focused one.

@export var covered_color: Color = Color("6abe30")
@export var missing_color: Color = Color("d0453f")
@export var maxed_color: Color = Color("f2c94c")
@export var name_width: float = 92.0
@export var level_width: float = 40.0
@export var bonus_width: float = 44.0
@export var button_width: float = 40.0

var player: Player
## Where money comes from. The save's wallet unless a test sets another.
var wallet: Wallet

var _rows: Dictionary[StringName, UpgradeRow] = {}
var _first_button: Button
var _money_label: Label
var _details_label: Label
var _rows_box: VBoxContainer


## One track's controls.
class UpgradeRow:
	var upgrade: UpgradeData
	var level_label: Label
	var now_label: Label
	var next_label: Label
	var cost_box: HBoxContainer
	var buy_button: Button


func bind_player(p_player: Player, p_wallet: Wallet = GameState.money) -> void:
	_unbind()
	player = p_player
	wallet = p_wallet
	_build()
	player.inventory.changed.connect(refresh)
	player.upgrades.level_changed.connect(_on_level_changed)
	wallet.changed.connect(_on_wallet_changed)
	refresh()


func _unbind() -> void:
	if player != null and is_instance_valid(player):
		player.inventory.changed.disconnect(refresh)
		player.upgrades.level_changed.disconnect(_on_level_changed)
	if wallet != null:
		wallet.changed.disconnect(_on_wallet_changed)


func _on_level_changed(_upgrade_id: StringName, _level: int) -> void:
	refresh()


func _on_wallet_changed(_amount: int) -> void:
	refresh()


## Gives the first Buy button focus (for the controller cursor).
func focus_first() -> void:
	if _first_button != null:
		_first_button.grab_focus()


func row_for(upgrade_id: StringName) -> UpgradeRow:
	return _rows.get(upgrade_id, null)


func _build() -> void:
	for child: Node in get_children():
		child.free()
	_rows.clear()
	_first_button = null
	add_theme_constant_override(&"separation", 4)

	var header := HBoxContainer.new()
	_money_label = _label("", 0.0)
	_money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_money_label)
	var hint: Label = _label("Upgrades are permanent and stack on top of your gear.", 0.0)
	hint.add_theme_color_override(&"font_color", Color(0.7, 0.7, 0.8))
	header.add_child(hint)
	add_child(header)

	var titles := HBoxContainer.new()
	titles.add_child(_label("Upgrade", name_width))
	titles.add_child(_label("Level", level_width))
	titles.add_child(_label("Now", bonus_width))
	titles.add_child(_label("Next", bonus_width))
	var cost_title: Label = _label("Cost of next level", 0.0)
	cost_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(cost_title)
	titles.modulate = Color(0.7, 0.7, 0.8)
	add_child(titles)

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override(&"separation", 2)
	_rows_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_rows_box)
	for upgrade: UpgradeData in player.upgrades.catalog.ordered():
		_add_row(upgrade)

	_details_label = _label("", 0.0)
	_details_label.custom_minimum_size = Vector2(0, 22)
	_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_details_label)


func _add_row(upgrade: UpgradeData) -> void:
	var row := UpgradeRow.new()
	row.upgrade = upgrade
	var box := HBoxContainer.new()
	box.add_child(_label(upgrade.display_name, name_width))
	row.level_label = _label("", level_width)
	box.add_child(row.level_label)
	row.now_label = _label("", bonus_width)
	box.add_child(row.now_label)
	row.next_label = _label("", bonus_width)
	box.add_child(row.next_label)
	row.cost_box = HBoxContainer.new()
	row.cost_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.cost_box.add_theme_constant_override(&"separation", 8)
	box.add_child(row.cost_box)
	row.buy_button = Button.new()
	row.buy_button.custom_minimum_size = Vector2(button_width, 0)
	row.buy_button.focus_mode = Control.FOCUS_ALL
	row.buy_button.pressed.connect(_on_buy_pressed.bind(upgrade.id))
	row.buy_button.focus_entered.connect(_show_details.bind(upgrade))
	row.buy_button.mouse_entered.connect(_show_details.bind(upgrade))
	box.add_child(row.buy_button)
	_rows_box.add_child(box)
	_rows[upgrade.id] = row
	if _first_button == null:
		_first_button = row.buy_button


func refresh() -> void:
	if player == null or _money_label == null:
		return
	_money_label.text = "Money: %d" % wallet.amount
	for upgrade_id: StringName in _rows:
		_refresh_row(_rows[upgrade_id])


func _refresh_row(row: UpgradeRow) -> void:
	var upgrade: UpgradeData = row.upgrade
	var level: int = player.upgrades.level_of(upgrade.id)
	row.level_label.text = "%d/%d" % [level, upgrade.max_level]
	row.now_label.text = upgrade.describe_value(level)
	for child: Node in row.cost_box.get_children():
		child.free()
	var cost: UpgradeCost = player.upgrades.next_cost(upgrade.id)
	if cost == null:
		row.next_label.text = "-"
		var maxed: Label = _label("Max level" if level >= upgrade.max_level else "No cost set", 0.0)
		maxed.add_theme_color_override(&"font_color", maxed_color)
		row.cost_box.add_child(maxed)
		row.buy_button.text = "Max"
		row.buy_button.disabled = true
		return
	row.next_label.text = upgrade.describe_value(level + 1)
	for part: Array in cost_parts(cost):
		var part_label: Label = _label(part[0], 0.0)
		part_label.add_theme_color_override(&"font_color", covered_color if part[1] else missing_color)
		row.cost_box.add_child(part_label)
	row.buy_button.text = "Buy"
	row.buy_button.disabled = not player.can_buy_upgrade(upgrade.id, wallet)


## The cost as [text, covered] pairs: "120 money", then "Iron Ingot 1/2" (owned/needed) per material.
func cost_parts(cost: UpgradeCost) -> Array[Array]:
	var parts: Array[Array] = []
	if cost.money > 0:
		parts.append(["%d money" % cost.money, wallet.can_afford(cost.money)])
	var totals: Dictionary[StringName, int] = cost.material_totals()
	for item_id: StringName in totals:
		var owned: int = player.inventory.count_of(item_id)
		var item: ItemData = player.inventory.catalog.get_item(item_id)
		var item_name: String = String(item_id) if item == null else item.display_name
		parts.append(["%s %d/%d" % [item_name, owned, totals[item_id]], owned >= totals[item_id]])
	if parts.is_empty():
		parts.append(["Free", true])
	return parts


func _on_buy_pressed(upgrade_id: StringName) -> void:
	player.buy_upgrade(upgrade_id, wallet)
	_show_details(row_for(upgrade_id).upgrade)


func _show_details(upgrade: UpgradeData) -> void:
	var level: int = player.upgrades.level_of(upgrade.id)
	var text: String = "%s: %s Now %s." % [upgrade.display_name, upgrade.description, upgrade.describe_bonus(level)]
	if level < upgrade.max_level:
		text += " Next %s." % upgrade.describe_bonus(level + 1)
	_details_label.text = text


func _label(text: String, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(width, 0)
	label.clip_text = width > 0.0
	return label
