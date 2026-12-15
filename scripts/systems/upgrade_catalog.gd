class_name UpgradeCatalog
extends RefCounted
## Lookup of UpgradeData by id. The UpgradeDB autoload owns the game's catalog;
## tests build their own so they do not depend on content files.

var _upgrades: Dictionary[StringName, UpgradeData] = {}


func register(upgrade: UpgradeData) -> void:
	if upgrade.id == &"":
		push_error("UpgradeCatalog: upgrade without id (%s)" % upgrade.resource_path)
		return
	if _upgrades.has(upgrade.id) and _upgrades[upgrade.id] != upgrade:
		push_error("UpgradeCatalog: duplicate upgrade id '%s' (%s)" % [upgrade.id, upgrade.resource_path])
		return
	_upgrades[upgrade.id] = upgrade


func has_upgrade(upgrade_id: StringName) -> bool:
	return _upgrades.has(upgrade_id)


func get_upgrade(upgrade_id: StringName) -> UpgradeData:
	return _upgrades.get(upgrade_id, null)


func size() -> int:
	return _upgrades.size()


## Every upgrade, by sort_order and then id.
func ordered() -> Array[UpgradeData]:
	var result: Array[UpgradeData] = []
	result.assign(_upgrades.values())
	result.sort_custom(func(a: UpgradeData, b: UpgradeData) -> bool:
		return a.id < b.id if a.sort_order == b.sort_order else a.sort_order < b.sort_order)
	return result


## Loads every UpgradeData resource in a folder (and its subfolders).
func load_folder(path: String) -> void:
	for file: String in ResourceLoader.list_directory(path):
		var full: String = path.path_join(file)
		if file.ends_with("/"):
			load_folder(full.trim_suffix("/"))
			continue
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var upgrade: UpgradeData = load(full) as UpgradeData
		if upgrade != null:
			register(upgrade)
