extends Node
## Loads every UpgradeData from res://data/upgrades/ and looks upgrades up by id.

const UPGRADES_PATH: String = "res://data/upgrades"

var catalog: UpgradeCatalog = UpgradeCatalog.new()


func _init() -> void:
	catalog.load_folder(UPGRADES_PATH)


func get_upgrade(upgrade_id: StringName) -> UpgradeData:
	return catalog.get_upgrade(upgrade_id)
