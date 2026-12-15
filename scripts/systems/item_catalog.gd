class_name ItemCatalog
extends RefCounted
## Lookup of ItemData by id. The ItemDB autoload owns the game's catalog;
## tests build their own so they do not depend on content files.

var _items: Dictionary[StringName, ItemData] = {}


func register(item: ItemData) -> void:
	if item.id == &"":
		push_error("ItemCatalog: item without id (%s)" % item.resource_path)
		return
	if _items.has(item.id) and _items[item.id] != item:
		push_error("ItemCatalog: duplicate item id '%s' (%s)" % [item.id, item.resource_path])
		return
	_items[item.id] = item


func has_item(item_id: StringName) -> bool:
	return _items.has(item_id)


func get_item(item_id: StringName) -> ItemData:
	return _items.get(item_id, null)


func max_stack(item_id: StringName) -> int:
	var item: ItemData = get_item(item_id)
	return item.max_stack if item != null else 0


func ids() -> Array[StringName]:
	return _items.keys()


func size() -> int:
	return _items.size()


## Loads every ItemData resource in a folder (and its subfolders).
func load_folder(path: String) -> void:
	for file: String in ResourceLoader.list_directory(path):
		var full: String = path.path_join(file)
		if file.ends_with("/"):
			load_folder(full.trim_suffix("/"))
			continue
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var item: ItemData = load(full) as ItemData
		if item != null:
			register(item)
