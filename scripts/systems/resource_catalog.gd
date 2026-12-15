class_name ResourceCatalog
extends RefCounted
## Lookup of content resources by their `id` property: shops, quests, NPCs and activities.
## Autoloads own the game's catalogs; tests build their own so they do not depend on content files.

var _entries: Dictionary[StringName, Resource] = {}
var _label: String


func _init(label: String = "ResourceCatalog") -> void:
	_label = label


func register(resource: Resource) -> void:
	var id: StringName = StringName(resource.get(&"id"))
	if id == &"":
		push_error("%s: resource without id (%s)" % [_label, resource.resource_path])
		return
	if _entries.has(id) and _entries[id] != resource:
		push_error("%s: duplicate id '%s' (%s)" % [_label, id, resource.resource_path])
		return
	_entries[id] = resource


func has_id(id: StringName) -> bool:
	return _entries.has(id)


func get_entry(id: StringName) -> Resource:
	return _entries.get(id, null)


func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	result.assign(_entries.keys())
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


func entries() -> Array[Resource]:
	var result: Array[Resource] = []
	for id: StringName in ids():
		result.append(_entries[id])
	return result


func size() -> int:
	return _entries.size()


## Loads every resource of the given script class in a folder (and its subfolders).
func load_folder(path: String, script_class: Script) -> void:
	for file: String in ResourceLoader.list_directory(path):
		var full: String = path.path_join(file)
		if file.ends_with("/"):
			load_folder(full.trim_suffix("/"), script_class)
			continue
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var resource: Resource = load(full)
		if resource != null and _is_instance_of(resource, script_class):
			register(resource)


static func _is_instance_of(resource: Resource, script_class: Script) -> bool:
	var script: Script = resource.get_script()
	while script != null:
		if script == script_class:
			return true
		script = script.get_base_script()
	return false
