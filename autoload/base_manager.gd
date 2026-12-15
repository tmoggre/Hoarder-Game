extends Node
## The player's base (docs/BUILD_GUIDE.md phase 6): base upgrades, the storage chests and net
## worth. Lives as an autoload because storage and net worth matter in every scene, not just the
## base scene. Saved under the "base" key.

const UPGRADES_PATH: String = "res://data/base_upgrades"
const CONFIG_PATH: String = "res://data/base/base_config.tres"

## Seconds between net worth checks; Events.net_worth_changed fires only when it changes.
@export var recalc_interval: float = 0.25

var config: BaseConfig
var upgrades: BaseUpgrades
var storage: BaseStorage
## Last calculated net worth (see recalculate()).
var net_worth: int = 0

var _recalc_left: float = 0.0


func _init() -> void:
	config = load(CONFIG_PATH) as BaseConfig
	if config == null:
		config = BaseConfig.new()
	var catalog := ResourceCatalog.new("BaseUpgrades")
	catalog.load_folder(UPGRADES_PATH, BaseUpgradeData)
	var tracks: Array[BaseUpgradeData] = []
	for resource: Resource in catalog.entries():
		tracks.append(resource as BaseUpgradeData)
	upgrades = BaseUpgrades.new(config, tracks)
	storage = BaseStorage.new(ItemDB.catalog, upgrades.container_count(), upgrades.slots_per_container())
	upgrades.changed.connect(_apply_upgrades)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_recalc_left -= delta
	if _recalc_left <= 0.0:
		_recalc_left = recalc_interval
		recalculate()


func _apply_upgrades() -> void:
	storage.resize(upgrades.container_count(), upgrades.slots_per_container())


## Inventories a player pays and crafts from: carried first, then the storage chests.
func sources_for(player: Player) -> Array[Inventory]:
	var result: Array[Inventory] = []
	if player != null:
		result.append_array(player.inventory.sections())
	result.append_array(storage.containers)
	return result


func buy_upgrade(track_id: StringName, player: Player, wallet: Wallet = GameState.money) -> bool:
	if not upgrades.buy(track_id, wallet, sources_for(player)):
		return false
	Events.base_upgrade_bought.emit(track_id, upgrades.level_of(track_id))
	recalculate()
	return true


## Net worth parts for every player together, valued at the economy's 3-day average prices
## (docs/BUILD_GUIDE.md phase 7, step 8): {"wallet", "carried", "equipped", "stored", "total"}.
func breakdown() -> Dictionary:
	var carried: Array[Inventory] = []
	var equipped: Array[Inventory] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.inventory != null:
			carried.append_array(player.inventory.sections())
			equipped.append(player.equipment)
	return NetWorth.breakdown(carried, equipped, storage.containers, GameState.wallet, ItemDB.catalog, Economy.net_worth_value)


## Recalculates net worth and fires Events.net_worth_changed if it changed. Returns it.
func recalculate() -> int:
	var value: int = int(breakdown()["total"])
	if value != net_worth:
		net_worth = value
		Events.net_worth_changed.emit(net_worth)
	return net_worth


func reset() -> void:
	upgrades.load_save_dict({})
	storage.load_save_dict({})
	recalculate()


func to_save_dict() -> Dictionary:
	return {"upgrades": upgrades.to_save_dict(), "storage": storage.to_save_dict()}


func load_save_dict(data: Dictionary) -> void:
	upgrades.load_save_dict(data.get("upgrades", {}))
	storage.load_save_dict(data.get("storage", {}))
	recalculate()
