extends GutTest

var pinv: PlayerInventory


func before_each() -> void:
	pinv = PlayerInventory.new(ItemFixtures.catalog())


func test_sections_sizes() -> void:
	assert_eq(pinv.hotbar.size(), 9)
	assert_eq(pinv.main.size(), 27)
	assert_eq(pinv.ammo.size(), 5)


func test_items_go_to_hotbar_then_main() -> void:
	assert_eq(pinv.add(&"wood", 99 * 10), 0)
	assert_eq(pinv.hotbar.count_of(&"wood"), 99 * 9)
	assert_eq(pinv.main.count_of(&"wood"), 99)


func test_150_items_make_99_and_51() -> void:
	pinv.add(&"wood", 150)
	assert_eq(pinv.hotbar.stack_at(0).count, 99)
	assert_eq(pinv.hotbar.stack_at(1).count, 51)


func test_ammo_goes_to_ammo_slots_first() -> void:
	pinv.add(&"arrow", 6000)
	assert_eq(pinv.ammo.stack_at(0).count, 5000)
	assert_eq(pinv.ammo.stack_at(1).count, 1000)
	assert_eq(pinv.hotbar.count_of(&"arrow"), 0)
	assert_eq(pinv.main.count_of(&"arrow"), 0)


func test_ammo_overflows_into_main() -> void:
	pinv.add(&"arrow", 5000 * 5 + 300)
	assert_eq(pinv.ammo.count_of(&"arrow"), 25000)
	assert_eq(pinv.main.count_of(&"arrow"), 300)
	assert_eq(pinv.hotbar.count_of(&"arrow"), 0)


func test_ammo_slots_refuse_other_items() -> void:
	pinv.add(&"wood", 99 * 36)
	assert_eq(pinv.add(&"wood", 5), 5, "full: ammo slots do not take wood")
	assert_true(pinv.ammo.is_empty())


func test_remove_across_sections() -> void:
	pinv.add(&"wood", 99 * 10)
	assert_true(pinv.remove(&"wood", 150))
	assert_eq(pinv.count_of(&"wood"), 99 * 10 - 150)
	assert_eq(pinv.main.count_of(&"wood"), 0, "main is emptied first")
	assert_false(pinv.remove(&"wood", 10000))


func test_selection_wraps() -> void:
	watch_signals(pinv)
	pinv.select_previous()
	assert_eq(pinv.selected, 8)
	pinv.select_next()
	assert_eq(pinv.selected, 0)
	pinv.select(4)
	assert_eq(pinv.selected, 4)
	assert_signal_emit_count(pinv, "selection_changed", 3)


func test_held_item() -> void:
	pinv.hotbar.set_stack(2, ItemStack.new(&"sword", 1))
	assert_null(pinv.held_item())
	pinv.select(2)
	assert_eq(pinv.held_item().id, &"sword")


func test_space_for_uses_pickup_order() -> void:
	assert_eq(pinv.space_for(&"wood"), 99 * 36)
	assert_eq(pinv.space_for(&"arrow"), 5000 * 5 + 5000 * 27)
