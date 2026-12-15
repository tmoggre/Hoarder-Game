class_name PlayerInventory
extends RefCounted
## The player's carried items in three sections: hotbar (9), main (27) and ammo (5, AMMO only).
## Also tracks which hotbar slot is selected; the selected item is the "held" item.

signal changed
signal selection_changed(index: int)

const HOTBAR_SIZE: int = 9
const MAIN_SIZE: int = 27
const AMMO_SIZE: int = 5

var catalog: ItemCatalog
var hotbar: Inventory
var main: Inventory
var ammo: Inventory
var selected: int = 0


func _init(p_catalog: ItemCatalog) -> void:
	catalog = p_catalog
	hotbar = Inventory.new(catalog, HOTBAR_SIZE)
	main = Inventory.new(catalog, MAIN_SIZE)
	ammo = Inventory.new(catalog, AMMO_SIZE, ItemData.Category.AMMO)
	for section: Inventory in sections():
		section.changed.connect(changed.emit)


func sections() -> Array[Inventory]:
	return [hotbar, main, ammo]


## The sections an item goes to when picked up, in order.
## Ammo goes to the ammo slots first, then main; everything else to the hotbar, then main.
func pickup_order(item_id: StringName) -> Array[Inventory]:
	var item: ItemData = catalog.get_item(item_id)
	if item != null and item.category == ItemData.Category.AMMO:
		return [ammo, main]
	return [hotbar, main]


## Adds items and returns the leftover count.
func add(item_id: StringName, count: int) -> int:
	if not catalog.has_item(item_id):
		push_warning("PlayerInventory: unknown item '%s'" % item_id)
		return count
	return Inventory.add_to_sections(pickup_order(item_id), item_id, count)


func space_for(item_id: StringName) -> int:
	var space: int = 0
	for section: Inventory in pickup_order(item_id):
		space += section.space_for(item_id)
	return space


func count_of(item_id: StringName) -> int:
	var total: int = 0
	for section: Inventory in sections():
		total += section.count_of(item_id)
	return total


## Removes items from main first, then ammo, then the hotbar. Removes nothing if there are not enough.
func remove(item_id: StringName, count: int) -> bool:
	if count_of(item_id) < count:
		return false
	var left: int = count
	for section: Inventory in [main, ammo, hotbar]:
		var taken: int = mini(left, section.count_of(item_id))
		if taken > 0:
			section.remove(item_id, taken)
			left -= taken
	return true


func select(index: int) -> void:
	var wrapped: int = posmod(index, HOTBAR_SIZE)
	if wrapped == selected:
		return
	selected = wrapped
	selection_changed.emit(selected)


func select_next() -> void:
	select(selected + 1)


func select_previous() -> void:
	select(selected - 1)


func held_stack() -> ItemStack:
	return hotbar.stack_at(selected)


func held_item() -> ItemData:
	var stack: ItemStack = held_stack()
	return null if stack == null else catalog.get_item(stack.item_id)


func to_save_dict() -> Dictionary:
	return {
		"hotbar": hotbar.to_save_dict(),
		"main": main.to_save_dict(),
		"ammo": ammo.to_save_dict(),
		"selected": selected,
	}


func load_save_dict(data: Dictionary) -> void:
	hotbar.load_save_dict(data.get("hotbar", {}))
	main.load_save_dict(data.get("main", {}))
	ammo.load_save_dict(data.get("ammo", {}))
	selected = -1
	select(int(data.get("selected", 0)))
