class_name InventoryCursor
extends RefCounted
## The stack "on the cursor" in the inventory screen, and the click rules for slots.
## Used the same way by mouse (left/right/shift-click) and controller (accept/split/quick-move).

signal changed

var held: ItemStack


func is_holding() -> bool:
	return held != null


## Left click / accept: pick up the whole stack, place the held stack, merge, or swap.
func primary(inventory: Inventory, index: int) -> void:
	var slot: ItemStack = inventory.stack_at(index)
	if held == null:
		if slot != null:
			_set_held(inventory.take(index, slot.count))
		return
	if slot == null or slot.item_id == held.item_id:
		var placed: int = inventory.put(index, held)
		_reduce_held(placed)
		return
	# Different item: swap if the held item may go in this slot.
	if inventory.accepts_item(index, held.item_id):
		var previous: ItemStack = slot
		inventory.set_stack(index, held)
		_set_held(previous)


## Right click / split: with an empty cursor take half (rounded up); otherwise place one item.
func secondary(inventory: Inventory, index: int) -> void:
	var slot: ItemStack = inventory.stack_at(index)
	if held == null:
		if slot != null:
			_set_held(inventory.take(index, ceili(slot.count / 2.0)))
		return
	var placed: int = inventory.put(index, ItemStack.new(held.item_id, 1))
	_reduce_held(placed)


## Shift click / quick-move: moves the slot's stack into `targets` (stacks first, then empty slots).
## Returns how many items moved.
static func quick_move(inventory: Inventory, index: int, targets: Array[Inventory]) -> int:
	var slot: ItemStack = inventory.stack_at(index)
	if slot == null:
		return 0
	var left: int = Inventory.add_to_sections(targets, slot.item_id, slot.count)
	var moved: int = slot.count - left
	if moved > 0:
		inventory.take(index, moved)
	return moved


## Puts the held stack back into the player's inventory. Returns what did not fit (or null).
func return_to(target: PlayerInventory) -> ItemStack:
	if held == null:
		return null
	var left: int = target.add(held.item_id, held.count)
	var rest: ItemStack = null if left == 0 else ItemStack.new(held.item_id, left)
	_set_held(null)
	return rest


func _set_held(stack: ItemStack) -> void:
	held = stack
	changed.emit()


func _reduce_held(count: int) -> void:
	if count <= 0:
		return
	held.count -= count
	if held.count <= 0:
		held = null
	changed.emit()
