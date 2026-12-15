class_name BaseStorage
extends RefCounted
## The storage chests in the base (docs/BUILD_GUIDE.md phase 6, step 2): one Inventory per
## container, all the same size. Base upgrades add containers and slots; items are never lost
## when resizing. Saved by item id. Storage is safe on death (locked decision "Death").

signal changed

var catalog: ItemCatalog
var containers: Array[Inventory] = []
var slots_per_container: int = 0


func _init(p_catalog: ItemCatalog, count: int = 1, slots: int = 18) -> void:
	catalog = p_catalog
	resize(count, slots)


## Sets the number of containers and slots each. Never removes slots that hold items.
func resize(count: int, slots: int) -> void:
	slots_per_container = maxi(slots, 1)
	while containers.size() < count:
		var inventory := Inventory.new(catalog, slots_per_container)
		inventory.changed.connect(changed.emit)
		containers.append(inventory)
	for container: Inventory in containers:
		_resize_inventory(container, slots_per_container)
	changed.emit()


func container_count() -> int:
	return containers.size()


func container(index: int) -> Inventory:
	return containers[index] if index >= 0 and index < containers.size() else null


func count_of(item_id: StringName) -> int:
	return ItemSources.count_of(containers, item_id)


func total_slots() -> int:
	var total: int = 0
	for container: Inventory in containers:
		total += container.size()
	return total


## Adds items across the containers, `first` container first. Returns the leftover count.
func add(item_id: StringName, count: int, first: int = 0) -> int:
	return Inventory.add_to_sections(ordered_from(first), item_id, count)


## The containers starting with `first`, then the rest in order.
func ordered_from(first: int) -> Array[Inventory]:
	var result: Array[Inventory] = []
	if first >= 0 and first < containers.size():
		result.append(containers[first])
	for i: int in containers.size():
		if i != first:
			result.append(containers[i])
	return result


## Moves every stack of the given categories from `from` into storage (`first` container first).
## Returns how many items moved. What does not fit stays where it was.
func deposit_categories(from: Array[Inventory], categories: Array[int], first: int = 0) -> int:
	var moved: int = 0
	for source: Inventory in from:
		for i: int in source.size():
			var stack: ItemStack = source.stack_at(i)
			if stack == null:
				continue
			var item: ItemData = catalog.get_item(stack.item_id)
			if item == null or not (item.category in categories):
				continue
			var left: int = add(stack.item_id, stack.count, first)
			var placed: int = stack.count - left
			if placed > 0:
				source.take(i, placed)
				moved += placed
	return moved


func to_save_dict() -> Dictionary:
	var saved: Array = []
	for container: Inventory in containers:
		saved.append(container.to_save_dict())
	return {"containers": saved}


## Loads saved containers. Call resize() for the current upgrades first; a saved container that
## holds more slots than that grows to keep its items.
func load_save_dict(data: Dictionary) -> void:
	var saved: Array = data.get("containers", [])
	for i: int in containers.size():
		containers[i].clear()
	for i: int in saved.size():
		if typeof(saved[i]) != TYPE_DICTIONARY:
			continue
		if i >= containers.size():
			resize(i + 1, slots_per_container)
		var slots: Array = (saved[i] as Dictionary).get("slots", [])
		if slots.size() > containers[i].size():
			_resize_inventory(containers[i], slots.size())
		containers[i].load_save_dict(saved[i])
	changed.emit()


## Grows an inventory, or shrinks it only down to its last used slot.
static func _resize_inventory(inventory: Inventory, size: int) -> void:
	var last_used: int = -1
	for i: int in inventory.size():
		if inventory.stack_at(i) != null:
			last_used = i
	var target: int = maxi(size, last_used + 1)
	if target == inventory.size():
		return
	var old_size: int = inventory.size()
	inventory.slots.resize(target)
	inventory.filters.resize(target)
	for i: int in range(old_size, target):
		inventory.filters[i] = Inventory.ANY
	inventory.changed.emit()
