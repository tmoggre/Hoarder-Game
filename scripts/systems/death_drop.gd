class_name DeathDrop
extends RefCounted
## What happens to carried items on death (locked decision "Death"): weapons, armor and accessories
## are kept where they are; everything else in the hotbar, main and ammo sections goes into the bag.
## Equipment slots are never touched.


static func is_kept(item: ItemData) -> bool:
	return item != null and (item.is_weapon() or item.is_equipment())


## Removes every dropped stack from the inventory and returns them, in slot order.
static func take_dropped_items(inventory: PlayerInventory) -> Array[ItemStack]:
	var dropped: Array[ItemStack] = []
	for section: Inventory in inventory.sections():
		for i: int in section.size():
			var stack: ItemStack = section.stack_at(i)
			if stack == null or is_kept(inventory.catalog.get_item(stack.item_id)):
				continue
			dropped.append(stack.duplicate_stack())
			section.set_stack(i, null)
	return dropped


## Gives stacks back to an inventory. Returns what did not fit.
static func return_items(stacks: Array[ItemStack], inventory: PlayerInventory) -> Array[ItemStack]:
	var leftovers: Array[ItemStack] = []
	for stack: ItemStack in stacks:
		var left: int = inventory.add(stack.item_id, stack.count)
		if left > 0:
			leftovers.append(ItemStack.new(stack.item_id, left))
	return leftovers


static func stacks_to_save(stacks: Array[ItemStack]) -> Array:
	var result: Array = []
	for stack: ItemStack in stacks:
		result.append(stack.to_save_dict())
	return result


## Reads stacks saved by stacks_to_save(). Unknown ids are logged and skipped.
static func stacks_from_save(data: Array, catalog: ItemCatalog) -> Array[ItemStack]:
	var result: Array[ItemStack] = []
	for entry: Variant in data:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item_id := StringName(str((entry as Dictionary).get("id", "")))
		var count: int = int((entry as Dictionary).get("count", 0))
		if not catalog.has_item(item_id):
			push_warning("DeathDrop: unknown item '%s' in save, skipped" % item_id)
			continue
		if count > 0:
			result.append(ItemStack.new(item_id, count))
	return result
