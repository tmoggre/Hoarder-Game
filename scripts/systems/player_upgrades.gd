class_name PlayerUpgrades
extends RefCounted
## A player's permanent upgrade levels (docs/BUILD_GUIDE.md phase 4).
## Buying a level takes its exact cost (money from a Wallet, materials from the carried inventory)
## and keeps the bound StatBlock's modifiers with source `upgrade_<id>` in sync, so upgrades stack
## on top of gear through the section 5.3 formula. Levels are saved by upgrade id and kept on death.

signal level_changed(upgrade_id: StringName, level: int)

var catalog: UpgradeCatalog
var _levels: Dictionary[StringName, int] = {}
var _stats: StatBlock


func _init(p_catalog: UpgradeCatalog) -> void:
	catalog = p_catalog


## From now on, upgrade modifiers are added to (and kept up to date in) `stats`.
func bind_stats(stats: StatBlock) -> void:
	_stats = stats
	for upgrade: UpgradeData in catalog.ordered():
		_apply(upgrade)


func level_of(upgrade_id: StringName) -> int:
	return _levels.get(upgrade_id, 0)


func is_maxed(upgrade_id: StringName) -> bool:
	var upgrade: UpgradeData = catalog.get_upgrade(upgrade_id)
	return upgrade == null or level_of(upgrade_id) >= upgrade.max_level


## The price of the next level, or null at max level (or for an unknown id).
func next_cost(upgrade_id: StringName) -> UpgradeCost:
	var upgrade: UpgradeData = catalog.get_upgrade(upgrade_id)
	if upgrade == null:
		return null
	return upgrade.cost_for_next(level_of(upgrade_id))


## True when the next level exists and the wallet and inventory hold its whole cost.
func can_buy(upgrade_id: StringName, wallet: Wallet, inventory: PlayerInventory) -> bool:
	var cost: UpgradeCost = next_cost(upgrade_id)
	if cost == null or not wallet.can_afford(cost.money):
		return false
	var totals: Dictionary[StringName, int] = cost.material_totals()
	for item_id: StringName in totals:
		if inventory.count_of(item_id) < totals[item_id]:
			return false
	return true


## Buys the next level: takes exactly its money and materials, raises the level and updates the
## bound stats. Takes nothing and returns false if the cost is not covered or the track is maxed.
func buy(upgrade_id: StringName, wallet: Wallet, inventory: PlayerInventory) -> bool:
	if not can_buy(upgrade_id, wallet, inventory):
		return false
	var cost: UpgradeCost = next_cost(upgrade_id)
	var totals: Dictionary[StringName, int] = cost.material_totals()
	wallet.spend(cost.money)
	for item_id: StringName in totals:
		inventory.remove(item_id, totals[item_id])
	set_level(upgrade_id, level_of(upgrade_id) + 1)
	return true


## Sets a level directly (clamped to 0..max_level), for loading and tests. Does not charge anything.
func set_level(upgrade_id: StringName, level: int) -> void:
	var upgrade: UpgradeData = catalog.get_upgrade(upgrade_id)
	if upgrade == null:
		push_warning("PlayerUpgrades: unknown upgrade '%s'" % upgrade_id)
		return
	var clamped: int = clampi(level, 0, upgrade.max_level)
	if clamped == 0:
		_levels.erase(upgrade_id)
	else:
		_levels[upgrade_id] = clamped
	_apply(upgrade)
	level_changed.emit(upgrade_id, clamped)


func reset() -> void:
	for upgrade_id: StringName in _levels.keys():
		set_level(upgrade_id, 0)


func _apply(upgrade: UpgradeData) -> void:
	if _stats != null:
		_stats.replace_source(upgrade.source(), upgrade.modifiers_at(level_of(upgrade.id)))


## {"levels": {"melee_damage": 3, ...}}. Only levels above 0 are stored.
func to_save_dict() -> Dictionary:
	var levels: Dictionary = {}
	for upgrade_id: StringName in _levels:
		levels[String(upgrade_id)] = _levels[upgrade_id]
	return {"levels": levels}


## Replaces every level with the saved ones. Unknown ids are logged and skipped.
func load_save_dict(data: Dictionary) -> void:
	reset()
	var levels: Variant = data.get("levels", {})
	if typeof(levels) != TYPE_DICTIONARY:
		return
	for key: Variant in levels:
		var upgrade_id := StringName(str(key))
		if not catalog.has_upgrade(upgrade_id):
			push_warning("PlayerUpgrades: skipping unknown upgrade '%s' in save" % upgrade_id)
			continue
		set_level(upgrade_id, int(levels[key]))
