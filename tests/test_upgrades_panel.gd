extends GutTest
## The Upgrades tab: a row per track, cost colors, buying with the button, max level and controller focus.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const SCREEN_SCENE := preload("res://scenes/ui/inventory_screen.tscn")

var player: Player
var screen: InventoryScreen
var panel: UpgradesPanel
var wallet: Wallet


func before_each() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	screen = SCREEN_SCENE.instantiate()
	add_child_autofree(screen)
	screen.bind_player(player)
	panel = screen.upgrades_panel
	wallet = Wallet.new(0)
	panel.bind_player(player, wallet)


func after_each() -> void:
	if screen.is_open:
		screen.close()
	get_tree().paused = false


func _cost_texts(upgrade_id: StringName) -> Array[String]:
	var texts: Array[String] = []
	for child: Node in panel.row_for(upgrade_id).cost_box.get_children():
		if not child.is_queued_for_deletion():
			texts.append((child as Label).text)
	return texts


func _cost_color(upgrade_id: StringName, index: int) -> Color:
	var labels: Array[Node] = panel.row_for(upgrade_id).cost_box.get_children().filter(
		func(n: Node) -> bool: return not n.is_queued_for_deletion())
	return (labels[index] as Label).get_theme_color(&"font_color")


func test_has_a_row_per_track() -> void:
	for upgrade: UpgradeData in UpgradeDB.catalog.ordered():
		var row: UpgradesPanel.UpgradeRow = panel.row_for(upgrade.id)
		assert_not_null(row, "row for %s" % upgrade.id)
		assert_eq(row.level_label.text, "0/%d" % upgrade.max_level)
		assert_eq(row.now_label.text, "-")
		assert_eq(row.next_label.text, upgrade.describe_value(1))


func test_cost_is_red_without_money_and_green_with_it() -> void:
	var money: int = player.upgrades.next_cost(&"melee_damage").money
	assert_eq(_cost_texts(&"melee_damage"), ["%d money" % money] as Array[String])
	assert_eq(_cost_color(&"melee_damage", 0), panel.missing_color)
	assert_true(panel.row_for(&"melee_damage").buy_button.disabled)
	wallet.add(money)
	assert_eq(_cost_color(&"melee_damage", 0), panel.covered_color)
	assert_false(panel.row_for(&"melee_damage").buy_button.disabled)


func test_material_cost_shows_owned_counts() -> void:
	player.upgrades.set_level(&"melee_damage", 1)
	var totals: Dictionary[StringName, int] = player.upgrades.next_cost(&"melee_damage").material_totals()
	var item_id: StringName = totals.keys()[0]
	var needed: int = totals[item_id]
	player.inventory.add(item_id, needed - 1)
	var item_name: String = ItemDB.get_item(item_id).display_name
	assert_eq(_cost_texts(&"melee_damage"), ["%s %d/%d" % [item_name, needed - 1, needed]] as Array[String])
	assert_eq(_cost_color(&"melee_damage", 0), panel.missing_color)
	player.inventory.add(item_id, 1)
	assert_eq(_cost_color(&"melee_damage", 0), panel.covered_color)


func test_buy_button_buys_and_refreshes() -> void:
	wallet.add(100000)
	var row: UpgradesPanel.UpgradeRow = panel.row_for(&"armor")
	row.buy_button.pressed.emit()
	assert_eq(player.upgrades.level_of(&"armor"), 1)
	assert_eq(row.level_label.text, "1/10")
	assert_eq(row.now_label.text, UpgradeDB.get_upgrade(&"armor").describe_value(1))
	assert_lt(wallet.amount, 100000)


func test_max_level_shows_max_and_disables_the_button() -> void:
	player.upgrades.set_level(&"armor", 10)
	var row: UpgradesPanel.UpgradeRow = panel.row_for(&"armor")
	assert_eq(row.buy_button.text, "Max")
	assert_true(row.buy_button.disabled)
	assert_eq(row.next_label.text, "-")
	assert_eq(_cost_texts(&"armor"), ["Max level"] as Array[String])


func test_switching_to_the_tab_focuses_a_buy_button() -> void:
	screen.open()
	await wait_process_frames(1)
	screen.tabs.current_tab = 1
	await wait_process_frames(1)
	var focused: Control = screen.get_viewport().gui_get_focus_owner()
	assert_not_null(focused)
	assert_true(focused is Button and panel.is_ancestor_of(focused), "a Buy button has focus")
	screen.tabs.current_tab = 0
	await wait_process_frames(1)
	assert_true(screen.get_viewport().gui_get_focus_owner() is ItemSlotView, "back on the slots")


func test_controller_accept_buys_the_focused_upgrade() -> void:
	wallet.add(100000)
	screen.open()
	screen.tabs.current_tab = 1
	await wait_process_frames(1)
	var press := InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	Input.parse_input_event(press)
	var release := InputEventAction.new()
	release.action = &"ui_accept"
	release.pressed = false
	Input.parse_input_event(release)
	await wait_process_frames(2)
	var first: UpgradeData = UpgradeDB.catalog.ordered()[0]
	assert_eq(player.upgrades.level_of(first.id), 1)
