extends GutTest

var catalog: ItemCatalog
var inv: Inventory


func before_each() -> void:
	catalog = ItemFixtures.catalog()
	inv = Inventory.new(catalog, 5)


func _counts() -> Array:
	var result: Array = []
	for stack: ItemStack in inv.slots:
		result.append(0 if stack == null else stack.count)
	return result


func test_max_stack_by_category() -> void:
	assert_eq(catalog.max_stack(&"wood"), 99)
	assert_eq(catalog.max_stack(&"arrow"), 5000)
	assert_eq(catalog.max_stack(&"sword"), 1)
	assert_eq(catalog.max_stack(&"helmet"), 1)
	assert_eq(catalog.max_stack(&"ring"), 1)
	assert_eq(ItemData.max_stack_for(ItemData.Category.QUEST), 99)
	assert_eq(ItemData.max_stack_for(ItemData.Category.RANGED_WEAPON), 1)


func test_add_splits_into_stacks_of_99() -> void:
	assert_eq(inv.add(&"wood", 150), 0)
	assert_eq(_counts(), [99, 51, 0, 0, 0])
	assert_eq(inv.count_of(&"wood"), 150)


func test_add_fills_existing_stacks_first() -> void:
	inv.set_stack(3, ItemStack.new(&"wood", 90))
	assert_eq(inv.add(&"wood", 20), 0)
	assert_eq(_counts(), [11, 0, 0, 99, 0])


func test_add_ammo_stacks_to_5000() -> void:
	assert_eq(inv.add(&"arrow", 6000), 0)
	assert_eq(_counts(), [5000, 1000, 0, 0, 0])


func test_add_weapons_one_per_slot() -> void:
	assert_eq(inv.add(&"sword", 3), 0)
	assert_eq(_counts(), [1, 1, 1, 0, 0])


func test_add_returns_leftover_when_full() -> void:
	assert_eq(inv.add(&"wood", 600), 600 - 5 * 99)
	assert_eq(inv.count_of(&"wood"), 5 * 99)
	assert_eq(inv.add(&"sword", 1), 1)


func test_add_unknown_item_is_rejected() -> void:
	assert_eq(inv.add(&"nope", 4), 4)
	assert_true(inv.is_empty())


func test_changed_signal() -> void:
	watch_signals(inv)
	inv.add(&"wood", 1)
	assert_signal_emitted(inv, "changed")


func test_remove() -> void:
	inv.add(&"wood", 150)
	assert_true(inv.remove(&"wood", 60))
	assert_eq(inv.count_of(&"wood"), 90)
	assert_false(inv.remove(&"wood", 91), "not enough: removes nothing")
	assert_eq(inv.count_of(&"wood"), 90)
	assert_true(inv.remove(&"wood", 90))
	assert_true(inv.is_empty(), "empty stacks become empty slots")


func test_count_of() -> void:
	inv.add(&"wood", 10)
	inv.add(&"stone", 5)
	inv.add(&"wood", 100)
	assert_eq(inv.count_of(&"wood"), 110)
	assert_eq(inv.count_of(&"stone"), 5)
	assert_eq(inv.count_of(&"iron"), 0)


func test_move_to_empty_slot() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 10))
	assert_true(inv.move(0, 4))
	assert_eq(_counts(), [0, 0, 0, 0, 10])


func test_move_merges_up_to_stack_limit() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 50))
	inv.set_stack(1, ItemStack.new(&"wood", 70))
	assert_true(inv.move(0, 1))
	assert_eq(_counts(), [21, 99, 0, 0, 0])
	assert_false(inv.move(0, 1), "target full")


func test_move_different_items_swaps() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 5))
	inv.set_stack(1, ItemStack.new(&"stone", 7))
	assert_true(inv.move(0, 1))
	assert_eq(inv.stack_at(0).item_id, &"stone")
	assert_eq(inv.stack_at(1).item_id, &"wood")


func test_swap() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 5))
	assert_true(inv.swap(0, 2))
	assert_null(inv.stack_at(0))
	assert_eq(inv.stack_at(2).count, 5)


func test_split() -> void:
	inv.set_stack(2, ItemStack.new(&"wood", 9))
	assert_eq(inv.split(2), 0, "goes to the first empty slot")
	assert_eq(inv.stack_at(2).count, 5)
	assert_eq(inv.stack_at(0).count, 4)
	inv.set_stack(4, ItemStack.new(&"sword", 1))
	assert_eq(inv.split(4), -1, "a single item cannot split")


func test_split_needs_room() -> void:
	for i: int in 5:
		inv.set_stack(i, ItemStack.new(&"wood", 10))
	assert_eq(inv.split(0), -1)


func test_can_accept_and_filters() -> void:
	var ammo := Inventory.new(catalog, 2, ItemData.Category.AMMO)
	assert_true(ammo.can_accept(0, &"arrow"))
	assert_false(ammo.can_accept(0, &"wood"))
	assert_eq(ammo.add(&"wood", 5), 5, "filtered slots refuse other categories")
	ammo.add(&"arrow", 10)
	assert_false(ammo.can_accept(0, &"bullet"), "occupied by another item")
	assert_true(ammo.can_accept(0, &"arrow"))


func test_filtered_swap_is_refused() -> void:
	var mixed := Inventory.new(catalog, 2)
	mixed.set_filter(1, ItemData.Category.AMMO)
	mixed.set_stack(0, ItemStack.new(&"wood", 1))
	mixed.set_stack(1, ItemStack.new(&"arrow", 1))
	assert_false(mixed.swap(0, 1))
	assert_false(mixed.move(0, 1))


func test_take_and_put() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 10))
	var taken: ItemStack = inv.take(0, 4)
	assert_eq(taken.count, 4)
	assert_eq(inv.stack_at(0).count, 6)
	inv.set_stack(1, ItemStack.new(&"wood", 97))
	assert_eq(inv.put(1, taken), 2, "only up to the stack limit")
	assert_eq(inv.put(0, ItemStack.new(&"stone", 1)), 0, "different item")


func test_space_for() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 90))
	inv.set_stack(1, ItemStack.new(&"stone", 1))
	assert_eq(inv.space_for(&"wood"), 9 + 3 * 99)
	assert_eq(inv.space_for(&"sword"), 3)
