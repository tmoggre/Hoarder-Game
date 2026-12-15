class_name Equipment
extends Inventory
## Equipment slots: helmet, chest, legs, boots and 4 accessories. Each slot takes only its category.
## Weapons are not equipped here; the selected hotbar item is the weapon (locked decision).

const SLOT_NAMES: Array[StringName] = [
	&"helmet", &"chest", &"legs", &"boots",
	&"accessory_1", &"accessory_2", &"accessory_3", &"accessory_4",
]
const SLOT_CATEGORIES: Array[int] = [
	ItemData.Category.HELMET, ItemData.Category.CHEST, ItemData.Category.LEGS, ItemData.Category.BOOTS,
	ItemData.Category.ACCESSORY, ItemData.Category.ACCESSORY, ItemData.Category.ACCESSORY, ItemData.Category.ACCESSORY,
]


func _init(p_catalog: ItemCatalog) -> void:
	super(p_catalog, SLOT_NAMES.size())
	for i: int in SLOT_NAMES.size():
		set_filter(i, SLOT_CATEGORIES[i])


## The modifier source used for a slot, for example `equip_helmet`.
static func source_for(index: int) -> StringName:
	return StringName("equip_%s" % SLOT_NAMES[index])


func slot_index(slot_name: StringName) -> int:
	return SLOT_NAMES.find(slot_name)


func item_in(index: int) -> ItemData:
	var stack: ItemStack = stack_at(index)
	return null if stack == null else catalog.get_item(stack.item_id)


## The first slot that accepts this item: an empty matching slot, else the first matching slot.
## Returns -1 if the item cannot be equipped.
func slot_for(item_id: StringName) -> int:
	var first_match: int = -1
	for i: int in size():
		if not accepts_item(i, item_id):
			continue
		if is_empty_slot(i):
			return i
		if first_match == -1:
			first_match = i
	return first_match
