class_name Inventory
extends RefCounted
## A fixed number of slots, each empty (null) or an ItemStack.
## A slot may have a category filter (ammo slots, equipment slots); -1 means any item.
## Stack limits come from ItemData.max_stack via the ItemCatalog.

signal changed

const ANY: int = -1

var catalog: ItemCatalog
var slots: Array[ItemStack] = []
var filters: Array[int] = []


func _init(p_catalog: ItemCatalog, size: int, filter: int = ANY) -> void:
	catalog = p_catalog
	slots.resize(size)
	filters.resize(size)
	filters.fill(filter)


func size() -> int:
	return slots.size()


func stack_at(index: int) -> ItemStack:
	return slots[index]


func is_empty_slot(index: int) -> bool:
	return slots[index] == null


func set_filter(index: int, category: int) -> void:
	filters[index] = category


## True if `item_id` may go in this slot: known item, passes the slot's filter,
## and the slot is empty or holds the same item.
func can_accept(index: int, item_id: StringName) -> bool:
	if not accepts_item(index, item_id):
		return false
	var stack: ItemStack = slots[index]
	return stack == null or stack.item_id == item_id


## Adds items, filling existing stacks first, then empty slots. Returns the leftover count.
func add(item_id: StringName, count: int) -> int:
	return Inventory.add_to_sections([self], item_id, count)


## Adds across several inventories in order: existing stacks in all of them first,
## then empty slots in order. Returns the leftover count.
static func add_to_sections(sections: Array[Inventory], item_id: StringName, count: int) -> int:
	var left: int = count
	for section: Inventory in sections:
		if left <= 0:
			break
		left = section._fill_existing(item_id, left)
	for section: Inventory in sections:
		if left <= 0:
			break
		left = section._fill_empty(item_id, left)
	return left


## How many more of `item_id` this inventory can take.
func space_for(item_id: StringName) -> int:
	var max_size: int = catalog.max_stack(item_id)
	var space: int = 0
	for i: int in slots.size():
		if not accepts_item(i, item_id):
			continue
		var stack: ItemStack = slots[i]
		if stack == null:
			space += max_size
		elif stack.item_id == item_id:
			space += max_size - stack.count
	return space


## Removes `count` of an item from anywhere in the inventory, last slots first.
## Removes nothing and returns false if there are not enough.
func remove(item_id: StringName, count: int) -> bool:
	if count <= 0:
		return true
	if count_of(item_id) < count:
		return false
	var left: int = count
	for i: int in range(slots.size() - 1, -1, -1):
		var stack: ItemStack = slots[i]
		if stack == null or stack.item_id != item_id:
			continue
		var taken: int = mini(left, stack.count)
		stack.count -= taken
		left -= taken
		if stack.count == 0:
			slots[i] = null
		if left == 0:
			break
	changed.emit()
	return true


func count_of(item_id: StringName) -> int:
	var total: int = 0
	for stack: ItemStack in slots:
		if stack != null and stack.item_id == item_id:
			total += stack.count
	return total


## Moves the stack at `from` onto `to`: into an empty slot, merged into the same item
## (as much as fits), or swapped with a different item. Returns false if nothing moved.
func move(from: int, to: int) -> bool:
	if from == to or slots[from] == null:
		return false
	var source: ItemStack = slots[from]
	var target: ItemStack = slots[to]
	if target == null:
		if not accepts_item(to, source.item_id):
			return false
		slots[to] = source
		slots[from] = null
	elif target.item_id == source.item_id:
		var room: int = catalog.max_stack(source.item_id) - target.count
		if room <= 0:
			return false
		var moved: int = mini(room, source.count)
		target.count += moved
		source.count -= moved
		if source.count == 0:
			slots[from] = null
	else:
		return swap(from, to)
	changed.emit()
	return true


## Swaps two slots if both items pass the other slot's filter.
func swap(a: int, b: int) -> bool:
	if a == b:
		return false
	if slots[a] != null and not accepts_item(b, slots[a].item_id):
		return false
	if slots[b] != null and not accepts_item(a, slots[b].item_id):
		return false
	var temp: ItemStack = slots[a]
	slots[a] = slots[b]
	slots[b] = temp
	changed.emit()
	return true


## Moves half of a stack (rounded down) to the first empty slot that accepts it.
## Returns the new slot's index, or -1 if the stack has 1 item or there is no room.
func split(index: int) -> int:
	var stack: ItemStack = slots[index]
	if stack == null or stack.count < 2:
		return -1
	for i: int in slots.size():
		if slots[i] == null and accepts_item(i, stack.item_id):
			var half: int = floori(stack.count / 2.0)
			stack.count -= half
			slots[i] = ItemStack.new(stack.item_id, half)
			changed.emit()
			return i
	return -1


## Takes up to `count` items out of a slot and returns them as a new stack (or null).
func take(index: int, count: int) -> ItemStack:
	var stack: ItemStack = slots[index]
	if stack == null or count <= 0:
		return null
	var taken: int = mini(count, stack.count)
	stack.count -= taken
	if stack.count == 0:
		slots[index] = null
	changed.emit()
	return ItemStack.new(stack.item_id, taken)


## Puts up to `stack.count` items into a slot (empty or same item). Returns how many were placed.
func put(index: int, stack: ItemStack) -> int:
	if stack == null or not can_accept(index, stack.item_id):
		return 0
	var current: ItemStack = slots[index]
	var have: int = 0 if current == null else current.count
	var placed: int = mini(stack.count, catalog.max_stack(stack.item_id) - have)
	if placed <= 0:
		return 0
	if current == null:
		slots[index] = ItemStack.new(stack.item_id, placed)
	else:
		current.count += placed
	changed.emit()
	return placed


## Replaces a slot's content without checks (loading, and swaps done by the UI after checking).
func set_stack(index: int, stack: ItemStack) -> void:
	slots[index] = stack
	changed.emit()


func clear() -> void:
	slots.fill(null)
	changed.emit()


func is_empty() -> bool:
	for stack: ItemStack in slots:
		if stack != null:
			return false
	return true


func to_save_dict() -> Dictionary:
	var saved: Array = []
	for stack: ItemStack in slots:
		saved.append(null if stack == null else stack.to_save_dict())
	return {"slots": saved}


## Loads slots saved by to_save_dict(). Unknown ids are logged and skipped.
func load_save_dict(data: Dictionary) -> void:
	slots.fill(null)
	var saved: Array = data.get("slots", [])
	for i: int in mini(saved.size(), slots.size()):
		var entry: Variant = saved[i]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var item_id := StringName(str((entry as Dictionary).get("id", "")))
		var count: int = int((entry as Dictionary).get("count", 0))
		if not catalog.has_item(item_id):
			push_warning("Inventory: unknown item id '%s' in save, skipped" % item_id)
			continue
		if count <= 0 or not accepts_item(i, item_id):
			continue
		slots[i] = ItemStack.new(item_id, mini(count, catalog.max_stack(item_id)))
	changed.emit()


## True if the item passes the slot's category filter (ignores what the slot holds).
func accepts_item(index: int, item_id: StringName) -> bool:
	var item: ItemData = catalog.get_item(item_id)
	if item == null:
		return false
	return filters[index] == ANY or filters[index] == item.category


func _fill_existing(item_id: StringName, count: int) -> int:
	var max_size: int = catalog.max_stack(item_id)
	var left: int = count
	var touched: bool = false
	for i: int in slots.size():
		var stack: ItemStack = slots[i]
		if stack == null or stack.item_id != item_id or stack.count >= max_size:
			continue
		var moved: int = mini(left, max_size - stack.count)
		stack.count += moved
		left -= moved
		touched = true
		if left == 0:
			break
	if touched:
		changed.emit()
	return left


func _fill_empty(item_id: StringName, count: int) -> int:
	var max_size: int = catalog.max_stack(item_id)
	if max_size <= 0:
		return count
	var left: int = count
	var touched: bool = false
	for i: int in slots.size():
		if left == 0:
			break
		if slots[i] != null or not accepts_item(i, item_id):
			continue
		var moved: int = mini(left, max_size)
		slots[i] = ItemStack.new(item_id, moved)
		left -= moved
		touched = true
	if touched:
		changed.emit()
	return left
