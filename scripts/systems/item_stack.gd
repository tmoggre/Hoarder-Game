class_name ItemStack
extends RefCounted
## A count of one item in a slot. Empty slots are null, never a stack with count 0.

var item_id: StringName
var count: int


func _init(p_item_id: StringName = &"", p_count: int = 0) -> void:
	item_id = p_item_id
	count = p_count


func duplicate_stack() -> ItemStack:
	return ItemStack.new(item_id, count)


func to_save_dict() -> Dictionary:
	return {"id": String(item_id), "count": count}
