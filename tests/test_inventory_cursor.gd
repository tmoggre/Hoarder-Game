extends GutTest

var catalog: ItemCatalog
var inv: Inventory
var cursor: InventoryCursor


func before_each() -> void:
	catalog = ItemFixtures.catalog()
	inv = Inventory.new(catalog, 4)
	cursor = InventoryCursor.new()


func test_pick_up_and_place() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 10))
	cursor.primary(inv, 0)
	assert_eq(cursor.held.count, 10)
	assert_null(inv.stack_at(0))
	cursor.primary(inv, 3)
	assert_false(cursor.is_holding())
	assert_eq(inv.stack_at(3).count, 10)


func test_place_merges_and_keeps_rest() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 60))
	inv.set_stack(1, ItemStack.new(&"wood", 60))
	cursor.primary(inv, 0)
	cursor.primary(inv, 1)
	assert_eq(inv.stack_at(1).count, 99)
	assert_eq(cursor.held.count, 21)


func test_place_on_other_item_swaps() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 5))
	inv.set_stack(1, ItemStack.new(&"stone", 7))
	cursor.primary(inv, 0)
	cursor.primary(inv, 1)
	assert_eq(inv.stack_at(1).item_id, &"wood")
	assert_eq(cursor.held.item_id, &"stone")


func test_filtered_slot_refuses_held_item() -> void:
	var ammo := Inventory.new(catalog, 1, ItemData.Category.AMMO)
	inv.set_stack(0, ItemStack.new(&"wood", 5))
	cursor.primary(inv, 0)
	cursor.primary(ammo, 0)
	assert_true(ammo.is_empty())
	assert_eq(cursor.held.count, 5)


func test_split_takes_half_rounded_up() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 9))
	cursor.secondary(inv, 0)
	assert_eq(cursor.held.count, 5)
	assert_eq(inv.stack_at(0).count, 4)


func test_secondary_places_one() -> void:
	inv.set_stack(0, ItemStack.new(&"wood", 3))
	cursor.primary(inv, 0)
	cursor.secondary(inv, 1)
	cursor.secondary(inv, 2)
	assert_eq(inv.stack_at(1).count, 1)
	assert_eq(inv.stack_at(2).count, 1)
	assert_eq(cursor.held.count, 1)
	cursor.secondary(inv, 1)
	assert_false(cursor.is_holding())
	assert_eq(inv.stack_at(1).count, 2)


func test_quick_move_between_sections() -> void:
	var other := Inventory.new(catalog, 2)
	other.set_stack(1, ItemStack.new(&"wood", 90))
	inv.set_stack(0, ItemStack.new(&"wood", 50))
	var targets: Array[Inventory] = [other]
	assert_eq(InventoryCursor.quick_move(inv, 0, targets), 50)
	assert_eq(other.stack_at(1).count, 99, "fills the existing stack first")
	assert_eq(other.stack_at(0).count, 41)
	assert_null(inv.stack_at(0))


func test_quick_move_keeps_what_does_not_fit() -> void:
	var other := Inventory.new(catalog, 1)
	other.set_stack(0, ItemStack.new(&"wood", 95))
	inv.set_stack(0, ItemStack.new(&"wood", 10))
	var targets: Array[Inventory] = [other]
	assert_eq(InventoryCursor.quick_move(inv, 0, targets), 4)
	assert_eq(inv.stack_at(0).count, 6)


func test_return_to_player_inventory() -> void:
	var pinv := PlayerInventory.new(catalog)
	inv.set_stack(0, ItemStack.new(&"arrow", 100))
	cursor.primary(inv, 0)
	assert_null(cursor.return_to(pinv))
	assert_eq(pinv.ammo.count_of(&"arrow"), 100)
	assert_false(cursor.is_holding())
