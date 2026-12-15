extends GutTest
## Inventory screen: open/close, quick-move, crafting output and returning items on close.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const SCREEN_SCENE := preload("res://scenes/ui/inventory_screen.tscn")

var player: Player
var screen: InventoryScreen


func before_each() -> void:
	player = PLAYER_SCENE.instantiate()
	add_child_autofree(player)
	screen = SCREEN_SCENE.instantiate()
	add_child_autofree(screen)
	screen.bind_player(player)


func after_each() -> void:
	if screen.is_open:
		screen.close()
	get_tree().paused = false


func _view_for(inventory: Inventory, index: int) -> ItemSlotView:
	for view: ItemSlotView in screen._views:
		if view.inventory == inventory and view.index == index:
			return view
	return null


func test_open_pauses_and_close_unpauses() -> void:
	screen.open()
	assert_true(screen.visible)
	assert_true(get_tree().paused)
	assert_true(screen.is_in_group(InventoryScreen.OPEN_MENUS_GROUP))
	screen.close()
	assert_false(screen.visible)
	assert_false(get_tree().paused)


func test_has_a_view_for_every_slot() -> void:
	assert_not_null(_view_for(player.inventory.main, 26))
	assert_not_null(_view_for(player.inventory.hotbar, 8))
	assert_not_null(_view_for(player.inventory.ammo, 4))
	assert_not_null(_view_for(player.equipment, 7))
	assert_not_null(_view_for(screen.crafting_grid, 8))


func test_click_moves_items() -> void:
	player.inventory.hotbar.set_stack(0, ItemStack.new(&"wood", 10))
	screen.open()
	_view_for(player.inventory.hotbar, 0).primary_pressed.emit(_view_for(player.inventory.hotbar, 0))
	assert_true(screen.cursor.is_holding())
	var target: ItemSlotView = _view_for(player.inventory.main, 5)
	target.primary_pressed.emit(target)
	assert_eq(player.inventory.main.stack_at(5).count, 10)


func test_quick_move_armor_equips_it() -> void:
	player.inventory.main.set_stack(0, ItemStack.new(&"iron_helmet", 1))
	var view: ItemSlotView = _view_for(player.inventory.main, 0)
	view.quick_move_pressed.emit(view)
	assert_eq(player.equipment.item_in(player.equipment.slot_index(&"helmet")).id, &"iron_helmet")
	assert_eq(player.stats.get_stat(&"defense"), 3.0)


func test_quick_move_ammo_from_main_goes_to_ammo() -> void:
	player.inventory.main.set_stack(3, ItemStack.new(&"arrow", 50))
	var view: ItemSlotView = _view_for(player.inventory.main, 3)
	view.quick_move_pressed.emit(view)
	assert_eq(player.inventory.ammo.count_of(&"arrow"), 50)


func test_quick_move_hotbar_to_main() -> void:
	player.inventory.hotbar.set_stack(0, ItemStack.new(&"stone", 5))
	var view: ItemSlotView = _view_for(player.inventory.hotbar, 0)
	view.quick_move_pressed.emit(view)
	assert_eq(player.inventory.main.count_of(&"stone"), 5)
	assert_null(player.inventory.hotbar.stack_at(0))


func test_take_output_crafts_once() -> void:
	screen.crafting_grid.set_stack(4, ItemStack.new(&"iron_ore", 12))
	assert_eq(screen.current_recipe().output_id, &"iron_ingot")
	screen._output_view.primary_pressed.emit(screen._output_view)
	assert_eq(screen.cursor.held.item_id, &"iron_ingot")
	assert_eq(screen.cursor.held.count, 1)
	assert_eq(screen.crafting_grid.stack_at(4).count, 7)
	screen._output_view.primary_pressed.emit(screen._output_view)
	assert_eq(screen.cursor.held.count, 2, "stacks onto the held output")


func test_quick_move_output_crafts_max() -> void:
	screen.crafting_grid.set_stack(0, ItemStack.new(&"iron_ore", 23))
	screen._output_view.quick_move_pressed.emit(screen._output_view)
	assert_eq(player.inventory.count_of(&"iron_ingot"), 4)
	assert_eq(screen.crafting_grid.stack_at(0).count, 3)


func test_close_returns_grid_and_cursor_items() -> void:
	screen.open()
	screen.crafting_grid.set_stack(0, ItemStack.new(&"wood", 3))
	player.inventory.hotbar.set_stack(0, ItemStack.new(&"stone", 4))
	var view: ItemSlotView = _view_for(player.inventory.hotbar, 0)
	view.primary_pressed.emit(view)
	screen.close()
	assert_true(screen.crafting_grid.is_empty())
	assert_false(screen.cursor.is_holding())
	assert_eq(player.inventory.count_of(&"wood"), 3)
	assert_eq(player.inventory.count_of(&"stone"), 4)

