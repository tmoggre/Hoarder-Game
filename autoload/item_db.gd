extends Node
## Loads every ItemData from res://data/items/ and looks items up by id.

const ITEMS_PATH: String = "res://data/items"

var catalog: ItemCatalog = ItemCatalog.new()


func _init() -> void:
	catalog.load_folder(ITEMS_PATH)


func get_item(item_id: StringName) -> ItemData:
	return catalog.get_item(item_id)


func has_item(item_id: StringName) -> bool:
	return catalog.has_item(item_id)
