extends GutTest
## Death drop: weapons, armor and accessories are kept; everything else goes into the bag.

var catalog: ItemCatalog
var inventory: PlayerInventory


func before_each() -> void:
	catalog = ItemFixtures.catalog()
	catalog.register(ItemFixtures.item(&"bow", ItemData.Category.RANGED_WEAPON))
	catalog.register(ItemFixtures.item(&"boots", ItemData.Category.BOOTS))
	catalog.register(ItemFixtures.item(&"potion", ItemData.Category.CONSUMABLE))
	catalog.register(ItemFixtures.item(&"gem", ItemData.Category.VALUABLE))
	inventory = PlayerInventory.new(catalog)


func test_weapons_armor_and_accessories_are_kept() -> void:
	inventory.hotbar.set_stack(0, ItemStack.new(&"sword", 1))
	inventory.hotbar.set_stack(1, ItemStack.new(&"bow", 1))
	inventory.hotbar.set_stack(2, ItemStack.new(&"wood", 40))
	inventory.main.set_stack(0, ItemStack.new(&"helmet", 1))
	inventory.main.set_stack(1, ItemStack.new(&"ring", 1))
	inventory.main.set_stack(2, ItemStack.new(&"boots", 1))
	inventory.main.set_stack(3, ItemStack.new(&"stone", 99))
	inventory.main.set_stack(4, ItemStack.new(&"potion", 3))
	inventory.main.set_stack(5, ItemStack.new(&"gem", 2))
	inventory.ammo.set_stack(0, ItemStack.new(&"arrow", 5000))
	inventory.ammo.set_stack(1, ItemStack.new(&"bullet", 12))

	var dropped: Array[ItemStack] = DeathDrop.take_dropped_items(inventory)

	assert_eq(inventory.count_of(&"sword"), 1)
	assert_eq(inventory.count_of(&"bow"), 1)
	assert_eq(inventory.count_of(&"helmet"), 1)
	assert_eq(inventory.count_of(&"ring"), 1)
	assert_eq(inventory.count_of(&"boots"), 1)
	assert_eq(inventory.hotbar.stack_at(0).item_id, &"sword", "kept items stay in their slots")
	for item_id: StringName in [&"wood", &"stone", &"potion", &"gem", &"arrow", &"bullet"]:
		assert_eq(inventory.count_of(item_id), 0, "%s left the inventory" % item_id)
	var bag: Dictionary[StringName, int] = {}
	for stack: ItemStack in dropped:
		bag[stack.item_id] = bag.get(stack.item_id, 0) + stack.count
	var expected: Dictionary = {&"wood": 40, &"stone": 99, &"potion": 3, &"gem": 2, &"arrow": 5000, &"bullet": 12}
	assert_eq(bag.size(), expected.size())
	for item_id: StringName in expected:
		assert_eq(bag.get(item_id, 0), expected[item_id], "%s is in the bag" % item_id)


func test_equipment_slots_are_untouched() -> void:
	var equipment := Equipment.new(catalog)
	equipment.set_stack(0, ItemStack.new(&"helmet", 1))
	equipment.set_stack(4, ItemStack.new(&"ring", 1))
	inventory.hotbar.set_stack(0, ItemStack.new(&"wood", 5))
	DeathDrop.take_dropped_items(inventory)
	assert_eq(equipment.count_of(&"helmet"), 1)
	assert_eq(equipment.count_of(&"ring"), 1)


func test_returning_items_fills_the_inventory_and_keeps_leftovers() -> void:
	var stacks: Array[ItemStack] = [ItemStack.new(&"wood", 50), ItemStack.new(&"arrow", 6000)]
	var leftovers: Array[ItemStack] = DeathDrop.return_items(stacks, inventory)
	assert_eq(leftovers.size(), 0)
	assert_eq(inventory.count_of(&"wood"), 50)
	assert_eq(inventory.ammo.count_of(&"arrow"), 6000)

	var small: PlayerInventory = PlayerInventory.new(catalog)
	for section: Inventory in small.sections():
		for i: int in section.size():
			section.set_stack(i, ItemStack.new(&"arrow" if section == small.ammo else &"stone", 1))
	leftovers = DeathDrop.return_items([ItemStack.new(&"wood", 10)] as Array[ItemStack], small)
	assert_eq(leftovers.size(), 1)
	assert_eq(leftovers[0].count, 10, "nothing fits in a full inventory")


func test_stacks_save_round_trip_skips_unknown_ids() -> void:
	var saved: Array = DeathDrop.stacks_to_save([ItemStack.new(&"wood", 3), ItemStack.new(&"gem", 1)] as Array[ItemStack])
	saved.append({"id": "removed_item", "count": 4})
	var loaded: Array[ItemStack] = DeathDrop.stacks_from_save(JSON.parse_string(JSON.stringify(saved)), catalog)
	assert_eq(loaded.size(), 2)
	assert_eq(loaded[0].item_id, &"wood")
	assert_eq(loaded[0].count, 3)
	assert_eq(loaded[1].item_id, &"gem")
